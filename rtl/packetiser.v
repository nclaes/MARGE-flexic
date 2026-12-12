// ---------------------------------------------------------------------------
// packetiser.v -- element index -> buffer read addresses, and one-hot words
// -> one PIN_WIDTH-bit FlexIC element. Combinational.
//
// Element e carries samples s = R*e + j (j = 0..R-1, R = PIN_WIDTH/N_BINS)
// in bits [j*N_BINS +: N_BINS] (feature f = s*N_BINS + b -> vector bit f;
// element e = vector bits [e*PIN_WIDTH +: PIN_WIDTH]; din[k] = bit 8e+k).
// Samples with s >= WIN_N are padding: svalid = 0 makes their one-hot zero.
// Implements FEATURE_ORDER = sample_major, BIT_ORDER = lsb_first,
// PAD_POS = high (other values are rejected when params.vh is generated).
// Golden model: python/flexpre/emulators/packetiser.py
// Verilog-2005.
// ---------------------------------------------------------------------------
module packetiser #(
    parameter PTR_BITS  = 7,
    parameter N_BINS    = 4,
    parameter R         = 2,       // samples per element = PIN_WIDTH / N_BINS
    parameter PIN_WIDTH = 8,
    parameter WIN_N     = 100,
    parameter E_BITS    = 6
) (
    input  [E_BITS-1:0]       elem_idx,
    input  [PTR_BITS-1:0]     win_base,
    output [R*PTR_BITS-1:0]   raddr,
    output [R-1:0]            svalid,
    input  [R*N_BINS-1:0]     oh_in,      // one-hot word of sample j at [j*N_BINS +: N_BINS]
    output [PIN_WIDTH-1:0]    elem_data
);
    localparam SB = E_BITS + 8;           // wide enough for R*elem_idx + j

    genvar j;
    generate
        for (j = 0; j < R; j = j + 1) begin : g_s
            wire [SB-1:0] s = elem_idx * R + j;
            assign raddr[j*PTR_BITS +: PTR_BITS] = win_base + s[PTR_BITS-1:0];
            assign svalid[j] = (s < WIN_N);
        end
    endgenerate

    assign elem_data = oh_in;             // R*N_BINS == PIN_WIDTH (checked in config)
endmodule
