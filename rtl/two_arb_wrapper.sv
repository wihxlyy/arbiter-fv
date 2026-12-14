// ============================================================================
// two_arb_wrapper.sv
//
// Arbiter version of Task 2: instantiate the arbiter twice, drive both
// instances with the same inputs, and assert that their outputs are equal.
// The technique is generic. It does not use any arbiter-specific checker.
//
//   FIX1 / FIX2    select the design variant of each instance
//                  0 = original design, 1 = design with the pointer fix
//   OVERCONSTRAIN  0 = inputs are free
//                  1 = assume at most one round-robin channel requests
//                  2 = assume channel 0 always requests
// ============================================================================

`default_nettype none

module TWOARBWRAPPER #(
    parameter TO_W          = 14,
    parameter FIX1          = 0,
    parameter FIX2          = 0,
    parameter OVERCONSTRAIN = 0
) (
    input  wire             clk,
    input  wire             rst,
    input  wire             clear,
    input  wire             enable,
    input  wire [4:0]       req,
    input  wire [4:0]       stall,
    input  wire [TO_W-1:0]  timeout_thresh
);

    wire [4:0]      gnt1,  gnt2;
    wire            tmo1,  tmo2;
    wire [TO_W-1:0] cntr1, cntr2;

    arb #(.TO_W(TO_W), .FIX_RR(FIX1), .ASSUME_ENV(0), .SVA_ON(0)) ARB1 (
        .clk(clk), .rst(rst), .clear(clear), .enable(enable),
        .req(req), .stall(stall), .timeout_thresh(timeout_thresh),
        .gnt(gnt1), .timeout(tmo1), .timeout_cntr_out(cntr1)
    );

    arb #(.TO_W(TO_W), .FIX_RR(FIX2), .ASSUME_ENV(0), .SVA_ON(0)) ARB2 (
        .clk(clk), .rst(rst), .clear(clear), .enable(enable),
        .req(req), .stall(stall), .timeout_thresh(timeout_thresh),
        .gnt(gnt2), .timeout(tmo2), .timeout_cntr_out(cntr2)
    );

    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    // output equivalence
    a_eq_gnt     : assert property (gnt1  == gnt2);
    a_eq_timeout : assert property (tmo1  == tmo2);
    a_eq_cntr    : assert property (cntr1 == cntr2);

    // sanity covers: the comparison is not vacuous
    c_some_grant : cover property (gnt1 != 5'b00000);
    c_rr_contend : cover property (req[2] && req[3] && !req[0] && !req[1]);

    generate
        if (OVERCONSTRAIN == 1) begin : over1
            m_over_rr_onehot0 : assume property ($onehot0(req[4:2]));
        end
        if (OVERCONSTRAIN == 2) begin : over2
            m_over_req0_high  : assume property (req[0]);
        end
    endgenerate

endmodule

`default_nettype wire
