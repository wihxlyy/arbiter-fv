// ============================================================================
// arb_tb.sv
//
// Random simulation of the arbiter. It is the control group for the formal
// results. The same scenarios and the same checks that Jasper works on are
// watched here, and the testbench counts how often each one is seen and in
// which cycle it is seen first.
//
// Two tables are printed at the end.
//   Scenarios  the situations of the cover properties
//   Checks     the assertions of arb.sv written as procedural checks, and the
//              comparison with the reference model arb_ref.sv
//
// Compile-time choices (macros)
//   TB_FIX_RR   0 = original design (default), 1 = fixed design
//   TB_MUT      injected bug inside arb.sv, 0 = none (default)
//   ARB_NO_SVA  must be defined, the inline assertions are not used here
//
// Run-time choices (plusargs)
//   +MODE=0   typical testbench. The threshold is written once. Requesters
//             hold a request until the grant and then drop it. Short stall
//             pulses, rare clear, enable almost always high.
//   +MODE=1   as MODE 0, and software writes a new threshold now and then.
//   +MODE=2   every input is random in every cycle.
//   +MODE=3   only channel 4 requests. Measures the cycle of the first
//             timeout for the threshold given with +THR.
//   +MODE=4   as MODE 0 with heavy traffic. Many requests, many stalls with
//             any pattern, more clear and disable cycles.
//   +CYCLES=n number of clock cycles (default 100000)
//   +SEED=n   random seed (default 1)
//   +THR=n    threshold for MODE 0, 3 and 4 (default 16)
//
// MODE 0, 3 and 4 respect the environment assumptions of arb.sv
// (ASSUME_ENV = 1) as long as THR is not zero. MODE 1 and MODE 2 do not.
// ============================================================================

`ifndef TB_FIX_RR
  `define TB_FIX_RR 0
`endif
`ifndef TB_MUT
  `define TB_MUT 0
`endif

module arb_tb;

    localparam TO_W = 14;
    localparam NEV  = 10;      // scenarios
    localparam NCHK = 20;      // checks

    reg              clk;
    reg              rst;
    reg              clear;
    reg              enable;
    reg  [4:0]       req;
    reg  [4:0]       stall;
    reg  [TO_W-1:0]  thr;
    wire [4:0]       gnt;
    wire             timeout;
    wire [TO_W-1:0]  cntr;
    wire [4:0]       r_gnt;
    wire             r_timeout;
    wire [TO_W-1:0]  r_cntr;

    arb #(.TO_W(TO_W), .FIX_RR(`TB_FIX_RR), .ASSUME_ENV(0), .SVA_ON(0),
          .MUT(`TB_MUT)) dut (
        .clk(clk), .rst(rst), .clear(clear), .enable(enable),
        .req(req), .stall(stall), .timeout_thresh(thr),
        .gnt(gnt), .timeout(timeout), .timeout_cntr_out(cntr)
    );

    arb_ref #(.TO_W(TO_W)) ref_model (
        .clk(clk), .rst(rst), .clear(clear), .enable(enable),
        .req(req), .stall(stall), .timeout_thresh(thr),
        .gnt(r_gnt), .timeout(r_timeout), .timeout_cntr_out(r_cntr)
    );

    // ---------------------------------------------------------------- knobs
    integer mode;
    integer cycles;
    integer seed;
    integer seed0;
    integer thr_arg;

    // Values sampled at the previous rising edge. The monitors use them for
    // the two-cycle scenarios and the requesters use them to see the grant.
    reg             p_valid;
    reg  [4:0]      p_gnt, p_req, p_stall;
    reg             p_enable, p_clear;
    reg  [TO_W-1:0] p_cntr, p_thr;

    // ---------------------------------------------------------------- clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ------------------------------------------------------------- stimulus
    // Inputs change on the falling edge, so they are stable when the design
    // and the monitors sample them on the rising edge.
    integer i;

    function integer rnd;          // uniform in 0 .. n-1
        input integer n;
        begin
            rnd = {$random(seed)} % n;
        end
    endfunction

    // Requesters: raise with the given probability, hold until the grant is
    // sampled together with the request, drop one cycle later. This is the
    // protocol of m_req_hold and m_req_drop.
    task drive_req;
        input integer raise_percent;
        begin
            for (i = 0; i < 5; i = i + 1) begin
                if (p_valid && p_req[i] && p_gnt[i])
                    req[i] = 1'b0;
                else if (!req[i] && (rnd(100) < raise_percent))
                    req[i] = 1'b1;
            end
        end
    endtask

    task drive_typical;
        input change_thr;
        begin
            drive_req(30);
            // one stall bit for one cycle, 5 percent of the cycles
            stall = 5'b00000;
            if (rnd(100) < 5)
                stall[rnd(5)] = 1'b1;
            // clear, 0.5 percent of the cycles
            clear  = (rnd(1000) < 5);
            // enable low, 1 percent of the cycles
            enable = (rnd(100) >= 1);
            // software writes a new threshold about every 200 cycles
            if (change_thr && (rnd(200) == 0))
                thr = 1 + rnd(32);
        end
    endtask

    task drive_busy;
        begin
            drive_req(50);
            stall  = (rnd(100) < 15) ? rnd(32) : 5'b00000;
            clear  = (rnd(100) < 2);
            enable = (rnd(100) >= 5);
        end
    endtask

    task drive_free;
        begin
            req    = rnd(32);
            stall  = (rnd(100) < 10) ? rnd(32) : 5'b00000;
            clear  = (rnd(100) < 2);
            enable = (rnd(100) >= 10);
            if (rnd(100) < 10)
                thr = rnd(8);
        end
    endtask

    task drive_deep;
        begin
            req    = 5'b10000;
            stall  = 5'b00000;
            clear  = 1'b0;
            enable = 1'b1;
        end
    endtask

    // ------------------------------------------------------------- monitors
    wire       p_quiet = p_enable && (p_stall == 5'b00000) && !p_clear;
    wire       p_free  = p_quiet && !p_req[0] && !p_req[1];

    function is_onehot0;
        input [4:0] v;
        begin
            is_onehot0 = ((v & (v - 5'd1)) == 5'd0);
        end
    endfunction

    wire [2:0] rr = dut.rr_last_used;
    wire       rr_onehot = (rr == 3'b001) || (rr == 3'b010) || (rr == 3'b100);

    integer    hits      [0:NEV-1];
    integer    first     [0:NEV-1];
    integer    chk_hits  [0:NCHK-1];
    integer    chk_first [0:NCHK-1];
    integer    cyc;

    task note;                     // scenario seen
        input integer id;
        input         cond;
        begin
            if (cond) begin
                if (hits[id] == 0)
                    first[id] = cyc;
                hits[id] = hits[id] + 1;
            end
        end
    endtask

    task fail;                     // check violated
        input integer id;
        input         cond;
        begin
            if (cond) begin
                if (chk_hits[id] == 0)
                    chk_first[id] = cyc;
                chk_hits[id] = chk_hits[id] + 1;
            end
        end
    endtask

    always @(posedge clk) begin
        if (rst) begin
            p_valid <= 1'b0;
        end else begin
            // ------------------------------------------------- scenarios
            // 0  more than one grant                      (P1, never expected)
            note(0, !is_onehot0(gnt));
            // 1  pointer not one-hot                      (P5, never expected)
            note(1, !rr_onehot);
            // 2  counter above the threshold              (P4)
            note(2, cntr > thr);
            // 3  timeout high while the counter is zero   (P4)
            note(3, timeout && (cntr == 0));
            // 4  channel 2 twice while channel 3 waits    (P6)
            note(4, p_valid && p_gnt[2] && p_req[3] && p_free && gnt[2]);
            // 5  stall on channel 0 blocks channel 3      (P8)
            note(5, p_valid && (p_stall == 5'b00001) && (p_req == 5'b01000)
                    && p_enable && !p_clear && (gnt == 5'b00000));
            // 6  channel 0 not granted after a quiet request  (P2, never)
            note(6, p_valid && p_quiet && p_req[0] && !gnt[0]);
            // 7  grant without a request one cycle earlier    (never)
            note(7, p_valid && ((gnt & ~p_req) != 5'b00000));
            // 8  timeout seen
            note(8, timeout);
            // 9  some grant seen
            note(9, gnt != 5'b00000);

            // ---------------------------------------------------- checks
            // the 13 assertions of block sva
            fail(0,  !is_onehot0(gnt));
            fail(1,  p_valid && p_quiet && p_req[0] && !gnt[0]);
            fail(2,  p_valid && p_quiet && p_req[1] && !p_req[0] && !gnt[1]);
            fail(3,  p_valid && (p_stall != 5'b00000) && (gnt != 5'b00000));
            fail(4,  p_valid && !p_enable && (gnt != 5'b00000));
            fail(5,  p_valid && p_clear &&
                     !((gnt == 5'b00000) && (cntr == 0) && (rr == 3'b100)));
            fail(6,  cntr > thr);
            fail(7,  p_valid && p_gnt[0] && (cntr != 0));
            fail(8,  p_valid && p_gnt[4] && !p_clear && (p_cntr < p_thr) &&
                     (cntr != (p_cntr + 1'b1)));
            fail(9,  p_valid && p_gnt[4] && !p_clear && !(p_cntr < p_thr) &&
                     (cntr != p_cntr));
            fail(10, p_valid && !p_gnt[4] && !p_gnt[0] && !p_clear &&
                     (cntr != p_cntr));
            fail(11, !rr_onehot);
            fail(12, p_valid && p_gnt[2] && p_req[3] && p_free && !gnt[3]);
            // the assertions of block sva_x
            fail(13, p_valid && ((gnt & ~p_req) != 5'b00000));
            fail(14, p_valid && p_gnt[3] && p_req[4] && p_free && !gnt[4]);
            fail(15, p_valid && p_gnt[4] && p_req[2] && p_free && !gnt[2]);
            fail(16, timeout != (cntr == thr));
            // the comparison with the reference model
            fail(17, gnt     != r_gnt);
            fail(18, timeout != r_timeout);
            fail(19, cntr    != r_cntr);

            p_valid  <= 1'b1;
            p_gnt    <= gnt;
            p_req    <= req;
            p_stall  <= stall;
            p_enable <= enable;
            p_clear  <= clear;
            p_cntr   <= cntr;
            p_thr    <= thr;
        end
    end

    // ----------------------------------------------------------------- main
    task show;
        input integer id;
        input [8*44:1] name;
        begin
            if (hits[id] == 0)
                $display("  %0s  never", name);
            else
                $display("  %0s  hits %0d  first cycle %0d", name, hits[id], first[id]);
        end
    endtask

    task show_chk;
        input integer id;
        input [8*44:1] name;
        begin
            if (chk_hits[id] == 0)
                $display("  %0s  pass", name);
            else
                $display("  %0s  FAIL  hits %0d  first cycle %0d", name,
                         chk_hits[id], chk_first[id]);
        end
    endtask

    // first cycle in which one check of the group id_lo .. id_hi fails
    function integer first_of;
        input integer id_lo;
        input integer id_hi;
        integer j;
        begin
            first_of = 0;
            for (j = id_lo; j <= id_hi; j = j + 1)
                if ((chk_hits[j] != 0) &&
                    ((first_of == 0) || (chk_first[j] < first_of)))
                    first_of = chk_first[j];
        end
    endfunction

    initial begin
        if (!$value$plusargs("MODE=%d",   mode))    mode    = 0;
        if (!$value$plusargs("CYCLES=%d", cycles))  cycles  = 100000;
        if (!$value$plusargs("SEED=%d",   seed))    seed    = 1;
        if (!$value$plusargs("THR=%d",    thr_arg)) thr_arg = 16;
        seed0 = seed;

        for (i = 0; i < NEV; i = i + 1) begin
            hits[i]  = 0;
            first[i] = 0;
        end
        for (i = 0; i < NCHK; i = i + 1) begin
            chk_hits[i]  = 0;
            chk_first[i] = 0;
        end

        rst = 1'b1; clear = 1'b0; enable = 1'b0;
        req = 5'b00000; stall = 5'b00000; thr = thr_arg;
        cyc = 0;
        repeat (3) @(negedge clk);
        rst = 1'b0; enable = 1'b1;

        for (cyc = 1; cyc <= cycles; cyc = cyc + 1) begin
            case (mode)
                0:       drive_typical(1'b0);
                1:       drive_typical(1'b1);
                2:       drive_free;
                4:       drive_busy;
                default: drive_deep;
            endcase
            @(negedge clk);
        end

        $display("");
        $display("arb_tb  FIX_RR=%0d  MUT=%0d  MODE=%0d  CYCLES=%0d  SEED=%0d  THR=%0d",
                 `TB_FIX_RR, `TB_MUT, mode, cycles, seed0, thr_arg);
        $display(" Scenarios");
        show(0, "P1 more than one grant                     ");
        show(1, "P5 pointer not one-hot                     ");
        show(2, "P4 counter above threshold                 ");
        show(3, "P4 timeout while counter is zero           ");
        show(4, "P6 channel 2 twice while channel 3 waits   ");
        show(5, "P8 stall on channel 0 blocks channel 3     ");
        show(6, "P2 channel 0 not granted                   ");
        show(7, "   grant without request                   ");
        show(8, "   timeout seen                            ");
        show(9, "   some grant seen                         ");
        $display(" Checks");
        show_chk(0,  "a_gnt_onehot0                              ");
        show_chk(1,  "a_pri0                                     ");
        show_chk(2,  "a_pri1                                     ");
        show_chk(3,  "a_no_gnt_after_stall                       ");
        show_chk(4,  "a_no_gnt_after_disable                     ");
        show_chk(5,  "a_clear_resets_state                       ");
        show_chk(6,  "a_cntr_le_thresh                           ");
        show_chk(7,  "a_cntr_clr_on_gnt0                         ");
        show_chk(8,  "a_cntr_inc_on_gnt4                         ");
        show_chk(9,  "a_cntr_saturates                           ");
        show_chk(10, "a_cntr_hold                                ");
        show_chk(11, "a_rr_onehot                                ");
        show_chk(12, "a_rr_ch3_after_ch2                         ");
        show_chk(13, "x a_gnt_implies_req                        ");
        show_chk(14, "x a_rr_ch4_after_ch3                       ");
        show_chk(15, "x a_rr_ch2_after_ch4                       ");
        show_chk(16, "x a_timeout_def                            ");
        show_chk(17, "ref gnt                                    ");
        show_chk(18, "ref timeout                                ");
        show_chk(19, "ref cntr                                   ");
        // one line that is easy to collect with grep. 0 means never.
        $display("SUMMARY FIX_RR=%0d MUT=%0d MODE=%0d THR=%0d SEED=%0d CYCLES=%0d first_fail base=%0d extra=%0d ref=%0d",
                 `TB_FIX_RR, `TB_MUT, mode, thr_arg, seed0, cycles,
                 first_of(0, 12), first_of(13, 16), first_of(17, 19));
        $display("");
        $finish;
    end

endmodule
