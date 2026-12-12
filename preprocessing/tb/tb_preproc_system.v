// tb_preproc_system.v -- TESTBENCH ONLY. Self-checking system test of
// preproc_top with a behavioural FlexIC stand-in (flexic_bfm.v).
// Streams a real MIT-BIH sample stream (samples.hex, rst.hex, meta.vh in the
// scenario directory) into preproc_top. The trig pin carries the MIT-BIH
// annotations: the annotation build uses them, the detector build ignores
// them and makes its own triggers. It compares every change of
// the interface signals with expected_trace.hex, produced by the Python
// golden model (bit and cycle exact). Run from the scenario directory.
// Prints PASS/FAIL. Inputs change on the falling edge; cycle 0 is the first
// cycle after the initial reset.
`timescale 1ns/1ps
`include "params.vh"
`include "meta.vh"
module tb_preproc_system;
    localparam SB = `FP_SAMPLE_BITS, PW = `FP_PIN_WIDTH, NB = `FP_N_BINS;
    localparam CW = PW + 12;                       // traced signal bits
    localparam [(NB-1)*SB-1:0] TH = `FP_THRESHOLDS;

    reg clk = 1'b0;
    always #5 clk = ~clk;                          // period is arbitrary in simulation

    reg               rst_n = 1'b0, sample_en = 1'b0, trig = 1'b0;
    reg  [SB-1:0]     sample = 0;
    reg               cfg_we = 1'b0;
    reg  [`FP_TH_IDX_BITS-1:0] cfg_idx = 0;
    reg  [SB-1:0]     cfg_data = 0;
    wire [PW-1:0]     din;
    wire              start, flexic_rst_n, finish, result, hcb_done, adder_en, last_out;
    wire              class_valid, class_out, timeout, edge_drop, ovf_drop, busy;

    preproc_top dut (
        .clk(clk), .rst_n(rst_n), .sample_en(sample_en), .sample(sample), .trig(trig),
        .cfg_we(cfg_we), .cfg_idx(cfg_idx), .cfg_data(cfg_data),
        .din(din), .start(start), .flexic_rst_n(flexic_rst_n), .finish(finish), .result(result),
        .class_valid(class_valid), .class_out(class_out), .timeout(timeout),
        .edge_drop(edge_drop), .ovf_drop(ovf_drop), .busy(busy));

    flexic_bfm #(.PIN_WIDTH(PW), .N_ELEMS(`FP_N_ELEMS), .DECISION(`FP_FLEXIC_DECISION_CYCLES),
        .HOLD(`FP_FLEXIC_HOLD_CYCLES)) flexic (
        .clk(clk), .rst_n(flexic_rst_n), .start(start), .din(din), .finish(finish), .result(result),
        .hcb_done(hcb_done), .adder_en(adder_en), .last_out(last_out));

    reg [SB:0]   smp [0:`TV_N_SAMPLES-1];      // {trig, sample}
    reg [31:0]   rst_cyc [0:`TV_N_RST];        // cycles with rst_n low (sentinel last)
    reg [63:0]   expv [0:`TV_N_EXP-1];         // {cycle[31:0], traced signals}
    reg [CW-1:0] cur, prev;
    reg [63:0]   row;
    reg [31:0]   cyc32;
    integer cyc, k, ri, ei, errors, n_start, n_class, n_timeout;

    initial begin
        $readmemh("samples.hex", smp);
        $readmemh("rst.hex", rst_cyc);
        $readmemh("expected_trace.hex", expv);
        $dumpfile("tb_preproc_system.vcd");
        $dumpvars(0, tb_preproc_system);
        if (`TV_DUMP_START > 0) $dumpoff;
        k = 0; ri = 0; ei = 0; errors = 0; n_start = 0; n_class = 0; n_timeout = 0; prev = 0;
        repeat (3) @(posedge clk);
        for (cyc = 0; cyc < `TV_END_CYCLE; cyc = cyc + 1) begin
            @(negedge clk);
            if (cyc == `TV_DUMP_START) $dumpon;
            if (cyc == `TV_DUMP_END) $dumpoff;
            rst_n = 1'b1;
            if (ri < `TV_N_RST && rst_cyc[ri] == cyc) begin
                rst_n = 1'b0;
                ri = ri + 1;
            end
            if (k < `TV_N_SAMPLES && cyc == `TV_SAMPLE0 + k * `TV_CPS) begin
                sample_en = 1'b1;
                {trig, sample} = smp[k];
                k = k + 1;
            end else begin
                sample_en = 1'b0;
                trig = 1'b0;
            end
            // program the thresholds through cfg (matters only for THRESHOLD_MODE reg)
            cfg_we = (cyc < NB - 1);
            cfg_idx = cyc;
            cfg_data = TH[((cyc < NB - 1) ? cyc : 0)*SB +: SB];
            #1;
            cur = {rst_n, din, start, flexic_rst_n, finish, result, hcb_done, adder_en,
                   class_valid, class_out, timeout, edge_drop, ovf_drop};
            if (cyc == 0 || cur !== prev) begin
                cyc32 = cyc;
                row = {cyc32, cur};
                if (ei >= `TV_N_EXP || row !== expv[ei]) begin
                    errors = errors + 1;
                    if (errors <= 5)
                        $display("MISMATCH at cycle %0d (trace row %0d): got %h expected %h", cyc, ei, row,
                                 (ei < `TV_N_EXP) ? expv[ei] : 64'h0);
                end
                ei = ei + 1;
            end
            prev = cur;
            if (start) n_start = n_start + 1;
            if (class_valid) n_class = n_class + 1;
            if (timeout) n_timeout = n_timeout + 1;
        end
        if (ei != `TV_N_EXP) errors = errors + 1;
        if (errors == 0)
            $display("PASS preproc_system: %0d cycles, %0d samples, %0d datapoints sent, %0d results, %0d timeouts; %0d trace rows identical to the golden model",
                     `TV_END_CYCLE, k, n_start, n_class, n_timeout, ei);
        else
            $display("FAIL preproc_system: %0d mismatches (%0d rows seen, %0d expected)", errors, ei, `TV_N_EXP);
        $finish;
    end
endmodule
