// ============================================================================
// arb_ref.sv
//
// Reference model of the arbiter, written from the specification text and
// not from arb.sv. It is used only as a checker (see ref_wrapper.sv).
//
// It is written in a different style on purpose:
//   the round-robin state is a channel number (2, 3 or 4), not a one-hot
//   pointer, the next channel is found with a successor function, not
//   with a case statement on the pointer, and the round-robin state is
//   updated together with the decision, which is what "the channel that
//   was served last" means.
//
// Specification used:
//   1. At most one channel is granted in a cycle. The grant is registered.
//   2. No grant is decided in a cycle with enable = 0 or with any stall bit.
//   3. Channel 0 wins over everybody. Channel 1 wins over channels 2 to 4.
//   4. Channels 2, 3, 4 are served in the cyclic order 2, 3, 4, 2, ...
//      starting after the channel that was served last. After reset or
//      clear the order starts at channel 2.
//   5. clear resets all state.
//   6. The counter goes up by one in every cycle in which channel 4 holds
//      the grant, stops at the threshold, and goes back to zero when
//      channel 0 holds the grant. timeout is high when the counter is equal
//      to the threshold.
// ============================================================================

`default_nettype none

module arb_ref #(
    parameter TO_W = 14
) (
    input  wire             clk,
    input  wire             rst,
    input  wire             clear,
    input  wire             enable,
    input  wire [4:0]       req,
    input  wire [4:0]       stall,
    input  wire [TO_W-1:0]  timeout_thresh,
    output wire [4:0]       gnt,
    output wire             timeout,
    output wire [TO_W-1:0]  timeout_cntr_out
);

    reg [2:0]       last;      // round-robin channel served last: 2, 3 or 4
    reg [4:0]       g;         // registered grant
    reg [TO_W-1:0]  cnt;       // timeout counter

    // ---- rule 4: first requesting channel after "last", in cyclic order ----
    // nxt(c) is the channel that follows c in the order 2, 3, 4, 2, ...
    function [2:0] nxt;
        input [2:0] c;
        begin
            nxt = (c == 3'd4) ? 3'd2 : (c + 3'd1);
        end
    endfunction

    // wants(c, r) is high when round-robin channel c requests
    function wants;
        input [2:0] c;
        input [4:0] r;
        begin
            wants = ((c == 3'd2) && r[2]) ||
                    ((c == 3'd3) && r[3]) ||
                    ((c == 3'd4) && r[4]);
        end
    endfunction

    // the three candidates, in the order in which they are served
    wire [2:0] c1 = nxt(last);
    wire [2:0] c2 = nxt(c1);
    wire [2:0] c3 = nxt(c2);

    reg       rr_found;
    reg [2:0] rr_pick;

    always @* begin
        rr_found = 1'b1;
        if      (wants(c1, req)) rr_pick = c1;
        else if (wants(c2, req)) rr_pick = c2;
        else if (wants(c3, req)) rr_pick = c3;
        else begin
            rr_found = 1'b0;
            rr_pick  = 3'd0;
        end
    end

    // ---- rules 2 and 3: the winner of this cycle ----
    reg       win_valid;
    reg [2:0] win;

    always @* begin
        win_valid = 1'b0;
        win       = 3'd0;
        if (enable && (stall == 5'b00000)) begin
            if (req[0]) begin
                win_valid = 1'b1;
                win       = 3'd0;
            end else if (req[1]) begin
                win_valid = 1'b1;
                win       = 3'd1;
            end else if (rr_found) begin
                win_valid = 1'b1;
                win       = rr_pick;
            end
        end
    end

    // ---- rules 1, 4, 5, 6: state ----
    always @(posedge clk) begin
        if (rst | clear) begin
            g    <= 5'b00000;
            last <= 3'd4;
            cnt  <= {TO_W{1'b0}};
        end else begin
            g <= win_valid ? (5'b00001 << win) : 5'b00000;
            if (win_valid && (win >= 3'd2))
                last <= win;
            if (g[0])
                cnt <= {TO_W{1'b0}};
            else if (g[4] && (cnt < timeout_thresh))
                cnt <= cnt + 1'b1;
        end
    end

    assign gnt              = g;
    assign timeout          = (cnt == timeout_thresh);
    assign timeout_cntr_out = cnt;

endmodule

`default_nettype wire
