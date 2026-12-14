// ============================================================================
// arb.sv
//
// 5-channel mixed-priority arbiter core with INLINE SystemVerilog Assertions.
// CSEE E6863 final project.
//
// The logic is arb.v of the earlier arbiter design that this project starts
// from. With the default parameter values the logic is identical to that
// file. Parameters
// were added so that one source file can serve every experiment.
//
//   FIX_RR     0 = original design: round-robin pointer follows the
//                  REGISTERED grant (one cycle late)
//              1 = fixed design: pointer follows gnt_nxt (the decision)
//   ASSUME_ENV 0 = no environment assumptions
//              1 = environment assumptions enabled
//   SVA_ON     1 = inline covers and assertions enabled
//              0 = disabled (used when the module is instantiated inside a
//                  wrapper that has its own properties)
//   EXTRA      1 = also enable the assertions that were added after the
//                  mutant experiment (block sva_x)
//   LIVE       0 = no liveness property
//              1 = one liveness assertion for each channel (block live)
//              2 = same as LIVE 1 with FAIR 3 (kept for the old scripts)
//   FAIR       fairness assumption used together with LIVE 1
//              0 = none
//              1 = infinitely often nothing blocks the arbiter
//              2 = same, and channel 0 does not request in that cycle
//              3 = same, and channels 0 and 1 do not request in that cycle
//              4 = same as 3, and clear is never used
//   MUT        0 = no injected bug
//              1 to 13 = one injected bug, see the list below
//
// Injected bugs (MUT). Each one changes one expression.
//   Aimed at one property
//      1  P1  channel 0 does not block the round-robin grant
//      2  P2  channel 1 is checked before channel 0
//      3  P3  clear does not reset the round-robin pointer
//      4  P4  the counter also counts while channel 3 is granted
//      5  P4  the saturation compare is off by one
//      6  P5  the pointer is reset to 000
//      (7 is the original design, FIX_RR = 0 with MUT = 0)
//      8  P8  stall masks only its own channel
//   Aimed at no property
//      9      channel 4 is granted when nobody requests
//     10      after channel 3 the order is 2 before 4
//     11      timeout is raised only while channel 4 holds the grant
//     12      the pointer is not updated after a grant to channel 4
//     13      after channel 2, with channel 3 idle, the order is 2 before 4
//
// Policy:
//   req[0]                   strict highest priority
//   req[1]                   strict second priority
//   req[2] / req[3] / req[4] round-robin
//   any stall bit or enable=0 masks all grants
//   clear synchronously resets all state
//   timeout_cntr counts cycles with gnt[4], cleared by gnt[0], saturates at
//   timeout_thresh; timeout = (timeout_cntr == timeout_thresh)
//
// Define ARB_NO_SVA to hide the assertions from a simulator that cannot read
// concurrent assertions.
// ============================================================================

`default_nettype none

module arb #(
    parameter N          = 5,
    parameter TO_W       = 14,
    parameter FIX_RR     = 0,
    parameter ASSUME_ENV = 0,
    parameter SVA_ON     = 1,
    parameter EXTRA      = 0,
    parameter LIVE       = 0,
    parameter FAIR       = 0,
    parameter MUT        = 0
) (
    input  wire             clk,
    input  wire             rst,
    input  wire             clear,
    input  wire             enable,
    input  wire [N-1:0]     req,
    input  wire [N-1:0]     stall,
    input  wire [TO_W-1:0]  timeout_thresh,
    output wire [N-1:0]     gnt,
    output wire             timeout,
    output wire [TO_W-1:0]  timeout_cntr_out
);

    // -------------------------------------------------------------------
    // State
    // -------------------------------------------------------------------
    reg  [N-1:0]    gnt_reg;
    reg  [2:0]      rr_last_used;     // one-hot over channels {2,3,4}
    reg  [TO_W-1:0] timeout_cntr;

    // -------------------------------------------------------------------
    // Round-robin selection among req[4:2]
    //   rr_last_used = 3'b001 -> last grant was channel 2
    //   rr_last_used = 3'b010 -> last grant was channel 3
    //   rr_last_used = 3'b100 -> last grant was channel 4 (reset default)
    // -------------------------------------------------------------------
    reg  [2:0]      rr_sel;

    always @* begin
        rr_sel = 3'b000;
        case (rr_last_used)
            3'b100: begin
                if      (req[2]) rr_sel = 3'b001;
                else if (req[3]) rr_sel = 3'b010;
                else if (req[4]) rr_sel = 3'b100;
                else             rr_sel = 3'b000;
            end
            3'b001: begin
                if      (req[3])              rr_sel = 3'b010;
                else if (MUT == 13 && req[2]) rr_sel = 3'b001;   // MUT 13
                else if (req[4])              rr_sel = 3'b100;
                else if (req[2])              rr_sel = 3'b001;
                else                          rr_sel = 3'b000;
            end
            3'b010: begin
                if      (MUT == 10 && req[2]) rr_sel = 3'b001;   // MUT 10
                else if (req[4])              rr_sel = 3'b100;
                else if (req[2])              rr_sel = 3'b001;
                else if (req[3])              rr_sel = 3'b010;
                else                          rr_sel = 3'b000;
            end
            default: rr_sel = 3'b000;
        endcase
    end

    // -------------------------------------------------------------------
    // Combinational next-grant
    //
    // pick_ok is the choice of the original design. The other pick_ wires
    // are injected bugs and are used only when MUT selects them.
    // -------------------------------------------------------------------
    wire         stall_active = |stall;
    wire [N-1:0] rr_gnt   = {rr_sel, 2'b00};

    wire [N-1:0] pick_ok  = (req[0]) ? 5'b00001 :
                            (req[1]) ? 5'b00010 :
                                       rr_gnt;
    wire [N-1:0] pick_m1  = (req[0]) ? (5'b00001 | rr_gnt) :      // MUT 1
                            (req[1]) ? 5'b00010 :
                                       rr_gnt;
    wire [N-1:0] pick_m2  = (req[1]) ? 5'b00010 :                 // MUT 2
                            (req[0]) ? 5'b00001 :
                                       rr_gnt;
    wire [N-1:0] pick_m9  = (req == {N{1'b0}}) ? 5'b10000 :       // MUT 9
                                                 pick_ok;

    wire [N-1:0] pick     = (MUT == 1) ? pick_m1 :
                            (MUT == 2) ? pick_m2 :
                            (MUT == 9) ? pick_m9 :
                                         pick_ok;

    wire [N-1:0] gnt_nxt =
        (MUT == 8)               ? (enable ? (pick & ~stall) : {N{1'b0}}) :  // MUT 8
        (!enable | stall_active) ? {N{1'b0}} :
                                   pick;

    // -------------------------------------------------------------------
    // Registered grant
    // -------------------------------------------------------------------
    always @(posedge clk) begin
        if (rst | clear)
            gnt_reg <= {N{1'b0}};
        else
            gnt_reg <= gnt_nxt;
    end

    assign gnt = gnt_reg;

    // -------------------------------------------------------------------
    // Round-robin pointer update
    //
    // ORIGINAL (FIX_RR = 0): the pointer watches the REGISTERED grant, so it
    // lags the arbitration decision by one cycle.
    // FIXED    (FIX_RR = 1): the pointer watches gnt_nxt, so it is updated in
    // the same clock edge as the grant register.
    // -------------------------------------------------------------------
    wire [N-1:0] rr_src = (FIX_RR != 0) ? gnt_nxt : gnt;

    wire         rr_clear   = (MUT == 3) ? 1'b0   : clear;        // MUT 3
    wire [2:0]   rr_rst_val = (MUT == 6) ? 3'b000 : 3'b100;       // MUT 6
    wire         rr_see_ch4 = (MUT == 12) ? 1'b0  : rr_src[4];    // MUT 12

    always @(posedge clk) begin
        if (rst | rr_clear)
            rr_last_used <= rr_rst_val;
        else if (rr_src[2])
            rr_last_used <= 3'b001;
        else if (rr_src[3])
            rr_last_used <= 3'b010;
        else if (rr_see_ch4)
            rr_last_used <= 3'b100;
    end

    // -------------------------------------------------------------------
    // Timeout counter
    // -------------------------------------------------------------------
    wire cnt_up   = (MUT == 4) ? (gnt[4] | gnt[3]) : gnt[4];                    // MUT 4
    wire cnt_room = (MUT == 5) ? (timeout_cntr <= timeout_thresh)               // MUT 5
                               : (timeout_cntr <  timeout_thresh);

    always @(posedge clk) begin
        if (rst | clear)
            timeout_cntr <= {TO_W{1'b0}};
        else if (gnt[0])
            timeout_cntr <= {TO_W{1'b0}};
        else if (cnt_up & cnt_room)
            timeout_cntr <= timeout_cntr + 1'b1;
    end

    wire tmo_gate = (MUT == 11) ? gnt[4] : 1'b1;                                // MUT 11

    assign timeout          = (timeout_cntr == timeout_thresh) & tmo_gate;
    assign timeout_cntr_out = timeout_cntr;

`ifndef ARB_NO_SVA
    // ====================================================================
    // INLINE SVA
    // ====================================================================
    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    // "nobody disturbs the arbitration in this cycle"
    wire quiet = enable && !stall_active && !clear;

    // LIVE 2 is the old name of LIVE 1 with FAIR 3
    localparam FAIR_LVL = (LIVE == 2) ? 3 : FAIR;

    genvar i;
    generate

    // --------------------------------------------------------------------
    // Environment assumptions. Enabled with ASSUME_ENV = 1.
    // Each one was added because of one counterexample.
    // --------------------------------------------------------------------
    if (ASSUME_ENV != 0) begin : env
        // software does not change the threshold while the arbiter runs
        m_thresh_stable  : assume property ($stable(timeout_thresh));
        // a threshold of zero would make timeout permanently high
        m_thresh_nonzero : assume property (timeout_thresh != 0);
        for (i = 0; i < N; i = i + 1) begin : g_req
            // a requester keeps its request until it is granted
            m_req_hold : assume property (req[i] && !gnt[i] |=> req[i]);
            // a requester removes its request after it has seen the grant
            m_req_drop : assume property (req[i] &&  gnt[i] |=> !req[i]);
        end
    end

    if (SVA_ON != 0) begin : sva

        // ----------------------------------------------------------------
        // Step 1: cover properties on the state registers
        // ----------------------------------------------------------------
        // grant register, six legal values
        c_gnt_none : cover property (gnt == 5'b00000);
        c_gnt_ch0  : cover property (gnt == 5'b00001);
        c_gnt_ch1  : cover property (gnt == 5'b00010);
        c_gnt_ch2  : cover property (gnt == 5'b00100);
        c_gnt_ch3  : cover property (gnt == 5'b01000);
        c_gnt_ch4  : cover property (gnt == 5'b10000);
        // grant register, illegal values
        c_gnt_00011     : cover property (gnt == 5'b00011);
        c_gnt_11111     : cover property (gnt == 5'b11111);
        c_gnt_multi_hot : cover property (!$onehot0(gnt));

        // round-robin pointer
        c_rr_001        : cover property (rr_last_used == 3'b001);
        c_rr_010        : cover property (rr_last_used == 3'b010);
        c_rr_100        : cover property (rr_last_used == 3'b100);
        c_rr_000        : cover property (rr_last_used == 3'b000);
        c_rr_011        : cover property (rr_last_used == 3'b011);
        c_rr_not_onehot : cover property (!$onehot(rr_last_used));

        // timeout counter
        c_timeout           : cover property (timeout);
        c_cntr_gt_thresh    : cover property (timeout_cntr > timeout_thresh);
        c_timeout_cntr_zero : cover property (timeout && (timeout_cntr == 0));

        // behaviour: channel 2 is granted two cycles in a row although
        // channel 3 was already waiting when the first grant was visible
        c_ch2_twice_ch3_waiting : cover property (
            (gnt[2] && req[3] && !req[0] && !req[1] && quiet) ##1 gnt[2]);

        // behaviour: a stall on channel 0 only blocks a request of channel 3
        c_stall0_blocks_ch3 : cover property (
            ((stall == 5'b00001) && (req == 5'b01000) && enable && !clear)
            ##1 (gnt == 5'b00000));

        // ----------------------------------------------------------------
        // Step 2: safety assertions
        // ----------------------------------------------------------------
        // P1: grant is one-hot or zero
        a_gnt_onehot0 : assert property ($onehot0(gnt));

        // P2: strict priority of channel 0 and channel 1
        a_pri0 : assert property (quiet && req[0] |=> gnt[0]);
        a_pri1 : assert property (quiet && req[1] && !req[0] |=> gnt[1]);

        // P3: stall / disable / clear
        a_no_gnt_after_stall   : assert property (stall_active |=> (gnt == 5'b00000));
        a_no_gnt_after_disable : assert property (!enable      |=> (gnt == 5'b00000));
        a_clear_resets_state   : assert property (
            clear |=> ((gnt == 5'b00000) && (timeout_cntr == 0) &&
                       (rr_last_used == 3'b100)));

        // P4: timeout counter
        a_cntr_le_thresh   : assert property (timeout_cntr <= timeout_thresh);
        a_cntr_clr_on_gnt0 : assert property (gnt[0] |=> (timeout_cntr == 0));
        a_cntr_inc_on_gnt4 : assert property (
            gnt[4] && !clear && (timeout_cntr < timeout_thresh)
            |=> (timeout_cntr == $past(timeout_cntr) + 1'b1));
        a_cntr_saturates   : assert property (
            gnt[4] && !clear && !(timeout_cntr < timeout_thresh)
            |=> $stable(timeout_cntr));
        a_cntr_hold        : assert property (
            !gnt[4] && !gnt[0] && !clear |=> $stable(timeout_cntr));

        // P5: round-robin pointer is always one-hot (default branch is dead)
        a_rr_onehot : assert property ($onehot(rr_last_used));

        // P6: round-robin order. After a grant to channel 2, a waiting
        // channel 3 gets the next grant. Fails on the original design.
        a_rr_ch3_after_ch2 : assert property (
            gnt[2] && req[3] && !req[0] && !req[1] && quiet |=> gnt[3]);
    end

    // --------------------------------------------------------------------
    // Step 8: assertions added after the mutant experiment (EXTRA = 1).
    // Each one closes a gap that a surviving mutant pointed at.
    // --------------------------------------------------------------------
    if ((SVA_ON != 0) && (EXTRA != 0)) begin : sva_x
        // gap shown by MUT 9: a grant needs a request one cycle earlier
        for (i = 0; i < N; i = i + 1) begin : g_ch
            a_gnt_implies_req : assert property (gnt[i] |-> $past(req[i]));
        end
        // gap shown by MUT 10: the order after channel 3
        a_rr_ch4_after_ch3 : assert property (
            gnt[3] && req[4] && !req[0] && !req[1] && quiet |=> gnt[4]);
        // gap shown by MUT 12: the order after channel 4
        a_rr_ch2_after_ch4 : assert property (
            gnt[4] && req[2] && !req[0] && !req[1] && quiet |=> gnt[2]);
        // gap shown by MUT 11: the definition of the timeout flag
        a_timeout_def : assert property (
            timeout == (timeout_cntr == timeout_thresh));
    end

    // --------------------------------------------------------------------
    // Step 5: liveness (LIVE = 1 or 2) with a choice of fairness
    // --------------------------------------------------------------------
    if ((SVA_ON != 0) && (LIVE >= 1)) begin : live
        for (i = 0; i < N; i = i + 1) begin : g_ch
            a_live : assert property (req[i] |-> s_eventually gnt[i]);
        end
        if (FAIR_LVL == 1) begin : fair1
            // infinitely often nothing blocks the arbiter
            m_fair_quiet : assume property (s_eventually (quiet));
        end
        if (FAIR_LVL == 2) begin : fair2
            // same, and channel 0 does not request in that cycle
            m_fair_no_ch0 : assume property (s_eventually (quiet && !req[0]));
        end
        if (FAIR_LVL >= 3) begin : fair3
            // same, and neither strict channel requests in that cycle
            m_fair_free_slot : assume property (
                s_eventually (quiet && !req[0] && !req[1]));
        end
        if (FAIR_LVL == 4) begin : fair4
            // clear puts the pointer back to its reset value, so a clear
            // between two free slots restarts the round-robin order
            m_fair_no_clear : assume property (!clear);
        end
    end

    endgenerate
`endif

endmodule

`default_nettype wire
