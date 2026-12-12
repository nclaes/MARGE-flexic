// ---------------------------------------------------------------------------
// onehot.v -- bin index -> N_BINS-bit one-hot word; all zero when !valid
// (padding samples beyond the window). Combinational.
// Golden model: python/flexpre/emulators/onehot.py
// Verilog-2005.
// ---------------------------------------------------------------------------
module onehot #(
    parameter N_BINS   = 4,
    parameter BIN_BITS = 2
) (
    input  [BIN_BITS-1:0] bin,
    input                 valid,
    output [N_BINS-1:0]   oh
);
    genvar b;
    generate
        for (b = 0; b < N_BINS; b = b + 1) begin : g_bit
            assign oh[b] = valid & (bin == b);
        end
    endgenerate
endmodule
