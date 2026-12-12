// flexic_bfm.v -- TESTBENCH ONLY: behavioural stand-in for the CTM FlexIC
// (docs/flexic_interface.md). Mirrors python/flexpre/emulators/flexic_model.py
// FlexicChip exactly. Cycle 0 = element 0 on din with start. Captures 56
// elements, raises hcb_done (cycle N_ELEMS+1) and adder_en (N_ELEMS+2), holds
// finish = 1 in cycles [DECISION, DECISION+HOLD-1]; result = parity of the 448
// received bits (PLACEHOLDER: we have no Design 1 model). Quiet until rst_n.
`timescale 1ns/1ps
module flexic_bfm #(
    parameter PIN_WIDTH = 8,
    parameter N_ELEMS   = 56,
    parameter DECISION  = 64,
    parameter HOLD      = 4
) (
    input                 clk,
    input                 rst_n,     // FlexIC rst pin (active low)
    input                 start,
    input [PIN_WIDTH-1:0] din,
    output                finish,
    output                result,
    output                hcb_done,
    output                adder_en,
    output                last_out
);
    reg     active;
    reg     par;
    integer t, n;
    always @(posedge clk) begin
        if (!rst_n) begin
            active <= 1'b0; t <= 0; n <= 0; par <= 1'b0;
        end else if (start) begin
            active <= 1'b1; t <= 1; n <= 1; par <= ^din;
        end else if (active) begin
            if (n < N_ELEMS) begin
                par <= par ^ (^din);
                n   <= n + 1;
            end
            t <= t + 1;
        end
    end
    assign finish   = active && (t >= DECISION) && (t < DECISION + HOLD);
    assign result   = finish ? par : 1'b0;
    assign hcb_done = active && (t == N_ELEMS + 1);
    assign adder_en = active && (t == N_ELEMS + 2);
    assign last_out = 1'b0;
endmodule
