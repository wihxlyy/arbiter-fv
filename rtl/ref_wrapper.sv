// ============================================================================
// ref_wrapper.sv
//
// Step 8: compare the arbiter with the reference model in every cycle.
// Both blocks get the same free inputs. No assumption is used.
//
//   FIX   0 = original design, 1 = design with the pointer fix
//   MUT   injected bug inside arb.sv (0 = none)
// ============================================================================

`default_nettype none

module REFWRAPPER #(
    parameter TO_W = 14,
    parameter FIX  = 1,
    parameter MUT  = 0
) (
    input  wire             clk,
    input  wire             rst,
    input  wire             clear,
    input  wire             enable,
    input  wire [4:0]       req,
    input  wire [4:0]       stall,
    input  wire [TO_W-1:0]  timeout_thresh
);

    wire [4:0]      gnt_d,  gnt_r;
    wire            tmo_d,  tmo_r;
    wire [TO_W-1:0] cntr_d, cntr_r;

    arb #(.TO_W(TO_W), .FIX_RR(FIX), .ASSUME_ENV(0), .SVA_ON(0), .MUT(MUT)) DUT (
        .clk(clk), .rst(rst), .clear(clear), .enable(enable),
        .req(req), .stall(stall), .timeout_thresh(timeout_thresh),
        .gnt(gnt_d), .timeout(tmo_d), .timeout_cntr_out(cntr_d)
    );

    arb_ref #(.TO_W(TO_W)) REF (
        .clk(clk), .rst(rst), .clear(clear), .enable(enable),
        .req(req), .stall(stall), .timeout_thresh(timeout_thresh),
        .gnt(gnt_r), .timeout(tmo_r), .timeout_cntr_out(cntr_r)
    );

    default clocking cb @(posedge clk); endclocking
    default disable iff (rst);

    // every output agrees in every cycle
    a_ref_gnt     : assert property (gnt_d  == gnt_r);
    a_ref_timeout : assert property (tmo_d  == tmo_r);
    a_ref_cntr    : assert property (cntr_d == cntr_r);

    // sanity covers: the comparison is not vacuous
    c_ref_grant_ch2 : cover property (gnt_r == 5'b00100);
    c_ref_grant_ch3 : cover property (gnt_r == 5'b01000);
    c_ref_grant_ch4 : cover property (gnt_r == 5'b10000);
    c_ref_contend   : cover property (req[2] && req[3] && req[4] && !req[0] && !req[1]);
    c_ref_timeout   : cover property (tmo_r && (cntr_r != 0));

endmodule

`default_nettype wire
