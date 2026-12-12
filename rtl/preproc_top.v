// ---------------------------------------------------------------------------
// preproc_top.v -- MIT-BIH -> FlexIC preprocessing front end.
//
//  sample/sample_en ─► quantiser ─► ring_buffer ─► (raw: quantiser x R) ─► onehot x R
//                                       ▲                                     │
//  trig ─┬► window_capture ─(elem_idx, win_base)─► packetiser ◄───────────────┘
//  sample ─► rpeak_detector ─┘ (TRIGGER_SOURCE = detector: trig, offset d)
//                 ▲                                   │ element
//                 └──────────── ready ─── flexic_if ◄─┘ ─► din/start/flexic_rst_n
//
// All parameters come from params.vh, generated from config/*.yaml
// (make params). Single clock; sample_en is a strobe at the sample rate;
// trig is qualified by sample_en. Version 2: with TRIGGER_SOURCE = detector
// (FP_TRIG_DETECTOR = 1) the on-chip rpeak_detector drives the trigger and
// its fiducial offset, and the trig pin is ignored; the detector updates
// FP_DET_LAT clocks after each sample (multicycle) and its trigger reaches
// window_capture one sample late (FP_TRIG_LAG = 1). With annotations the
// trig pin is used with the constant offset TRIGGER_LATENCY, exactly as in
// version 1. Reset: synchronous, active-low rst_n.
// Golden model: python/flexpre/emulators/system.py (simulate).
// Verilog-2005.
// ---------------------------------------------------------------------------
`include "params.vh"

module preproc_top (
    input                           clk,
    input                           rst_n,
    // sample stream
    input                           sample_en,
    input  [`FP_SAMPLE_BITS-1:0]    sample,
    input                           trig,
    // threshold programming (used only when THRESHOLD_MODE = reg)
    input                           cfg_we,
    input  [`FP_TH_IDX_BITS-1:0]    cfg_idx,
    input  [`FP_SAMPLE_BITS-1:0]    cfg_data,
    // FlexIC pins
    output [`FP_PIN_WIDTH-1:0]      din,
    output                          start,
    output                          flexic_rst_n,
    input                           finish,
    input                           result,
    // status
    output                          class_valid,
    output                          class_out,
    output                          timeout,
    output                          edge_drop,
    output                          ovf_drop,
    output                          busy
);
    localparam SB    = `FP_SAMPLE_BITS;
    localparam NB    = `FP_N_BINS;
    localparam BB    = `FP_BIN_BITS;
    localparam PB    = `FP_PTR_BITS;
    localparam R     = `FP_SAMPLES_PER_ELEM;
    localparam BW    = `FP_BUF_WIDTH;
    localparam RAW   = `FP_BUFFER_RAW;

    // ---- thresholds (constants or registers) ----
    wire [(NB-1)*SB-1:0] thresholds;
    quantiser_thresholds #(
        .SAMPLE_BITS(SB), .N_BINS(NB), .TH_IDX_BITS(`FP_TH_IDX_BITS),
        .THRESHOLDS(`FP_THRESHOLDS), .THRESHOLD_REG(`FP_THRESHOLD_REG)
    ) u_th (
        .clk(clk), .rst_n(rst_n), .cfg_we(cfg_we), .cfg_idx(cfg_idx), .cfg_data(cfg_data),
        .thresholds(thresholds)
    );

    // ---- write side: quantise on arrival (bin_index) or store raw ----
    wire [BB-1:0] wbin;
    quantiser #(
        .SAMPLE_BITS(SB), .N_BINS(NB), .BIN_BITS(BB),
        .COMPARE_GT(`FP_COMPARE_GT), .BIN_HIGH_FIRST(`FP_BIN_HIGH_FIRST)
    ) u_q_wr (.sample(sample), .thresholds(thresholds), .bin(wbin));

    wire [BW-1:0] wdata;
    generate
        if (RAW) begin : g_wraw
            assign wdata = sample;
        end else begin : g_wbin
            assign wdata = wbin;
        end
    endgenerate

    // ---- ring buffer ----
    wire [PB-1:0]   wp;
    wire [R*PB-1:0] raddr;
    wire [R*BW-1:0] rdata;
    ring_buffer #(.DEPTH(`FP_BUFFER_DEPTH), .PTR_BITS(PB), .WIDTH(BW), .N_RD(R)) u_buf (
        .clk(clk), .rst_n(rst_n), .we(sample_en), .wdata(wdata), .wp(wp),
        .raddr(raddr), .rdata(rdata)
    );

    // ---- trigger source ----
    wire                      trig_i;
    wire [`FP_TRIG_D_BITS-1:0] trig_d;
    generate
        if (`FP_TRIG_DETECTOR) begin : g_det
            wire [`FP_DET_D_BITS-1:0] det_d;
            rpeak_detector #(
                .SAMPLE_BITS(SB), .IN_SHIFT(`FP_DET_IN_SHIFT), .MA_LEN(`FP_DET_MA_LEN),
                .DIFF_LAG(`FP_DET_DIFF_LAG), .ENV_SHIFT(`FP_DET_ENV_SHIFT), .TH_NUM(`FP_DET_TH_NUM),
                .SPK_SHIFT(`FP_DET_SPK_SHIFT), .RR_SHIFT(`FP_DET_RR_SHIFT), .BASE_SHIFT(`FP_DET_BASE_SHIFT),
                .LOOKBACK(`FP_DET_LOOKBACK), .SEARCH(`FP_DET_SEARCH), .REFRACT(`FP_DET_REFRACT),
                .LEARN(`FP_DET_LEARN), .WARM(`FP_DET_WARM), .RR_INIT(`FP_DET_RR_INIT),
                .FID_COMP(`FP_DET_FID_COMP), .REJ_EARLY(`FP_DET_REJ_EARLY), .REJ_WEAK(`FP_DET_REJ_WEAK),
                .X_BITS(`FP_DET_X_BITS), .Y_BITS(`FP_DET_Y_BITS), .ACC_BITS(`FP_DET_ACC_BITS),
                .V_BITS(`FP_DET_V_BITS), .AGE_BITS(`FP_DET_AGE_BITS), .AGE_SAT(`FP_DET_AGE_SAT),
                .CNT_BITS(`FP_DET_CNT_BITS), .RR_BITS(`FP_DET_RR_BITS), .D_BITS(`FP_DET_D_BITS),
                .LAT(`FP_DET_LAT)
            ) u_det (
                .clk(clk), .rst_n(rst_n), .sample_en(sample_en), .sample(sample),
                .trig(trig_i), .d_out(det_d)
            );
            assign trig_d = det_d;
        end else begin : g_ann
            assign trig_i = trig;
            assign trig_d = `FP_TRIGGER_LATENCY;
        end
    endgenerate

    // ---- window capture ----
    wire                   ready;
    wire                   active, elem_first, elem_last;
    wire [`FP_E_BITS-1:0]  elem_idx;
    wire [PB-1:0]          win_base;
    wire [`FP_Q_BITS-1:0]  q_count;
    window_capture #(
        .PTR_BITS(PB), .CAPTURE_WAIT(`FP_CAPTURE_WAIT), .FILL_MAX(`FP_FILL_MAX),
        .FILL_BITS(`FP_FILL_BITS), .TRIG_QUEUE(`FP_TRIG_QUEUE), .QI_BITS(`FP_QI_BITS),
        .Q_BITS(`FP_Q_BITS), .N_ELEMS(`FP_N_ELEMS), .E_BITS(`FP_E_BITS), .BASE_OFF(`FP_BASE_OFF),
        .PRE(`FP_PRE), .D_BITS(`FP_TRIG_D_BITS), .TRIG_LAG(`FP_TRIG_LAG)
    ) u_wc (
        .clk(clk), .rst_n(rst_n), .sample_en(sample_en), .trig(trig_i), .trig_d(trig_d), .wp(wp),
        .ready(ready),
        .active(active), .elem_idx(elem_idx), .elem_first(elem_first), .elem_last(elem_last),
        .win_base(win_base), .edge_drop(edge_drop), .ovf_drop(ovf_drop), .q_count(q_count)
    );

    // ---- read side: (raw: quantise) -> onehot -> packetiser ----
    wire [R-1:0]    svalid;
    wire [R*NB-1:0] oh;
    genvar j;
    generate
        for (j = 0; j < R; j = j + 1) begin : g_rd
            wire [BB-1:0] rbin;
            if (RAW) begin : g_qraw
                quantiser #(
                    .SAMPLE_BITS(SB), .N_BINS(NB), .BIN_BITS(BB),
                    .COMPARE_GT(`FP_COMPARE_GT), .BIN_HIGH_FIRST(`FP_BIN_HIGH_FIRST)
                ) u_q_rd (.sample(rdata[j*BW +: BW]), .thresholds(thresholds), .bin(rbin));
            end else begin : g_bin
                assign rbin = rdata[j*BW +: BW];
            end
            onehot #(.N_BINS(NB), .BIN_BITS(BB)) u_oh (
                .bin(rbin), .valid(svalid[j]), .oh(oh[j*NB +: NB])
            );
        end
    endgenerate

    wire [`FP_PIN_WIDTH-1:0] elem_data;
    packetiser #(
        .PTR_BITS(PB), .N_BINS(NB), .R(R), .PIN_WIDTH(`FP_PIN_WIDTH), .WIN_N(`FP_WIN_N),
        .E_BITS(`FP_E_BITS)
    ) u_pk (
        .elem_idx(elem_idx), .win_base(win_base), .raddr(raddr), .svalid(svalid),
        .oh_in(oh), .elem_data(elem_data)
    );

    // ---- FlexIC adapter ----
    flexic_if #(
        .PIN_WIDTH(`FP_PIN_WIDTH), .RST_CYCLES(`FP_FLEXIC_RST_CYCLES), .RCNT_BITS(`FP_RCNT_BITS),
        .TIMEOUT(`FP_FLEXIC_TIMEOUT), .TCNT_BITS(`FP_TCNT_BITS)
    ) u_if (
        .clk(clk), .rst_n(rst_n),
        .elem_valid(active), .elem_first(elem_first), .elem_last(elem_last), .elem_data(elem_data),
        .ready(ready),
        .din(din), .start(start), .flexic_rst_n(flexic_rst_n), .finish(finish), .result(result),
        .class_valid(class_valid), .class_out(class_out), .timeout(timeout), .busy(busy)
    );
endmodule
