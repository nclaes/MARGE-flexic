// ---------------------------------------------------------------------------
// ring_buffer.v -- DEPTH x WIDTH circular buffer, one write port, N_RD
// combinational read ports.
//
// wp is the address the next sample is written to; it wraps for free
// (DEPTH is a power of two). The storage array has no reset and no initial
// contents: window_capture never reads an entry before it has been written
// (its fill counter guarantees PRE + TRIGGER_LATENCY samples of history).
// Golden model: python/flexpre/emulators/ring_buffer.py
// Reset: synchronous, active-low rst_n (pointer only). Verilog-2005.
// ---------------------------------------------------------------------------
module ring_buffer #(
    parameter DEPTH    = 128,
    parameter PTR_BITS = 7,
    parameter WIDTH    = 2,
    parameter N_RD     = 2
) (
    input                        clk,
    input                        rst_n,
    input                        we,
    input      [WIDTH-1:0]       wdata,
    output reg [PTR_BITS-1:0]    wp,
    input      [N_RD*PTR_BITS-1:0] raddr,
    output     [N_RD*WIDTH-1:0]  rdata
);
    reg [WIDTH-1:0] mem [0:DEPTH-1];

    always @(posedge clk) begin
        if (!rst_n)
            wp <= {PTR_BITS{1'b0}};
        else if (we)
            wp <= wp + 1'b1;
    end

    always @(posedge clk) begin
        if (rst_n && we)
            mem[wp] <= wdata;
    end

    genvar i;
    generate
        for (i = 0; i < N_RD; i = i + 1) begin : g_rd
            assign rdata[i*WIDTH +: WIDTH] = mem[raddr[i*PTR_BITS +: PTR_BITS]];
        end
    endgenerate
endmodule
