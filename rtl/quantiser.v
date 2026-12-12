// ---------------------------------------------------------------------------
// quantiser.v -- ADC code -> bin index, plus the threshold source.
//
// quantiser_thresholds: THRESHOLD_REG = 0 -> hard-wired constants (default);
//                       THRESHOLD_REG = 1 -> registers, reset to THRESHOLDS,
//                       written through cfg_we/cfg_idx/cfg_data.
// quantiser:            bin = number of thresholds t_k with sample >= t_k
//                       (COMPARE_GT = 1: sample > t_k). Purely combinational.
// Golden model: python/flexpre/emulators/quantiser.py
// Reset: synchronous, active-low rst_n (project convention).
// Verilog-2005.
// ---------------------------------------------------------------------------
module quantiser_thresholds #(
    parameter SAMPLE_BITS   = 11,
    parameter N_BINS        = 4,
    parameter TH_IDX_BITS   = 2,
    parameter [(N_BINS-1)*SAMPLE_BITS-1:0] THRESHOLDS = 0,
    parameter THRESHOLD_REG = 0
) (
    input                                   clk,
    input                                   rst_n,
    input                                   cfg_we,
    input      [TH_IDX_BITS-1:0]            cfg_idx,
    input      [SAMPLE_BITS-1:0]            cfg_data,
    output     [(N_BINS-1)*SAMPLE_BITS-1:0] thresholds
);
    generate
        if (THRESHOLD_REG) begin : g_reg
            reg [(N_BINS-1)*SAMPLE_BITS-1:0] th_q;
            integer k;
            always @(posedge clk) begin
                if (!rst_n) begin
                    th_q <= THRESHOLDS;
                end else if (cfg_we) begin
                    for (k = 0; k < N_BINS-1; k = k + 1)
                        if (cfg_idx == k)
                            th_q[k*SAMPLE_BITS +: SAMPLE_BITS] <= cfg_data;
                end
            end
            assign thresholds = th_q;
        end else begin : g_const
            assign thresholds = THRESHOLDS;
        end
    endgenerate
endmodule

module quantiser #(
    parameter SAMPLE_BITS    = 11,
    parameter N_BINS         = 4,
    parameter BIN_BITS       = 2,
    parameter COMPARE_GT     = 0,
    parameter BIN_HIGH_FIRST = 0
) (
    input  [SAMPLE_BITS-1:0]            sample,
    input  [(N_BINS-1)*SAMPLE_BITS-1:0] thresholds,
    output [BIN_BITS-1:0]               bin
);
    // one comparator per threshold
    wire [N_BINS-2:0] above;
    genvar g;
    generate
        for (g = 0; g < N_BINS-1; g = g + 1) begin : g_cmp
            if (COMPARE_GT) begin : g_gt
                assign above[g] = sample >  thresholds[g*SAMPLE_BITS +: SAMPLE_BITS];
            end else begin : g_ge
                assign above[g] = sample >= thresholds[g*SAMPLE_BITS +: SAMPLE_BITS];
            end
        end
    endgenerate

    // population count of 'above' (thermometer -> binary when thresholds ascend)
    reg [BIN_BITS:0] cnt;
    integer k;
    always @* begin
        cnt = {(BIN_BITS+1){1'b0}};
        for (k = 0; k < N_BINS-1; k = k + 1)
            cnt = cnt + above[k];
    end

    wire [BIN_BITS:0] top_bin = N_BINS - 1;
    wire [BIN_BITS:0] b = BIN_HIGH_FIRST ? (top_bin - cnt) : cnt;
    assign bin = b[BIN_BITS-1:0];
endmodule
