// ---------------------------------------------------------------------------
// rpeak_detector.v -- multiplier-free R-peak detector (version 2, multicycle).
//
// Golden model: python/flexpre/emulators/rpeak_detector.py (RPeakDetector),
// bit-exact per sample. Each sample advances every stage by one sample:
//
//   sample ─► >>IN_SHIFT ─► MA sum (MA_LEN taps) ─► |y[n]-y[n-DIFF_LAG]| ─► envelope ─► f
//                              │                                                       │
//                              └─► |y - baseline| ─► peak-hold (look-back) ◄───────────┤
//                                                                                      ▼
//              LEARN ─► IDLE (f > threshold) ─► SEARCH (SEARCH samples) ─► REFRACT ─► IDLE
//
// Multicycle update (so that the detector meets timing at 200 kHz): the
// sample is registered on sample_en, and every detector register loads once,
// LAT clocks later, on the strobe upd, from a combinational next-state block.
// upd is the only clock enable of those registers, so synthesis may give the
// paths among them LAT clocks (set_multicycle_path -setup LAT -hold LAT-1).
// Requires LAT + 1 < clocks per sample.
//
// Output: `trig` is a one-clock pulse LAT+1 clocks after the sample_en of
// the sample n that ends a search (registered; not qualified by sample_en);
// `d_out` holds the fiducial offset D: the R-peak estimate is sample n - D,
// 0 <= D <= LOOKBACK + SEARCH + FID_COMP. By then sample n has been written
// to the buffer, so window_capture runs with TRIG_LAG = 1.
//
// Arithmetic: adds, subtracts, shifts and compares; the products by
// TH_NUM / REJ_EARLY / REJ_WEAK are by small constants (shift-add). Every
// register width is a parameter (derived in config.py) chosen so that no
// value wraps; `since` saturates at 2^RR_BITS-1 and `age` at AGE_SAT.
// Reset: synchronous, active-low rst_n; every register including the delay
// lines returns to zero (RR average to RR_INIT), a pending update is dropped
// and the detector re-learns. Verilog-2005.
// ---------------------------------------------------------------------------
module rpeak_detector #(
    parameter SAMPLE_BITS = 11,
    parameter IN_SHIFT    = 0,
    parameter MA_LEN      = 8,      // >= 2, power of two
    parameter DIFF_LAG    = 2,      // >= 1
    parameter ENV_SHIFT   = 2,      // 0 = no envelope
    parameter TH_NUM      = 4,      // threshold = SPK * TH_NUM / 8
    parameter SPK_SHIFT   = 2,
    parameter RR_SHIFT    = 3,
    parameter BASE_SHIFT  = 6,
    parameter LOOKBACK    = 22,
    parameter SEARCH      = 29,
    parameter REFRACT     = 72,
    parameter LEARN       = 720,
    parameter WARM        = 11,
    parameter RR_INIT     = 360,
    parameter FID_COMP    = 3,
    parameter REJ_EARLY   = 4,      // 0 = rejection off
    parameter REJ_WEAK    = 6,
    parameter X_BITS      = 11,
    parameter Y_BITS      = 14,
    parameter ACC_BITS    = 22,
    parameter V_BITS      = 15,
    parameter AGE_BITS    = 6,
    parameter AGE_SAT     = 51,
    parameter CNT_BITS    = 10,
    parameter RR_BITS     = 11,
    parameter D_BITS      = 6,
    parameter LAT         = 16     // clocks from sample_en to the update
) (
    input                       clk,
    input                       rst_n,
    input                       sample_en,
    input  [SAMPLE_BITS-1:0]    sample,
    output                      trig,
    output [D_BITS-1:0]         d_out
);
    localparam [1:0] S_LEARN = 2'd0, S_IDLE = 2'd1, S_SEARCH = 2'd2, S_REFRACT = 2'd3;
    localparam XW = X_BITS, YW = Y_BITS;
    localparam BW = ACC_BITS - BASE_SHIFT;          // baseline width
    localparam RW = RR_BITS + 5;                    // signed RR arithmetic
    localparam [D_BITS-1:0]   COMP  = FID_COMP[D_BITS-1:0];
    localparam [2:0]          TH_N  = TH_NUM[2:0];
    localparam [3:0]          REJ_E = REJ_EARLY[3:0];
    localparam [3:0]          REJ_W = REJ_WEAK[3:0];
    localparam [RR_BITS-1:0]  RRI   = RR_INIT[RR_BITS-1:0];
    localparam [AGE_BITS-1:0] ASAT  = AGE_SAT[AGE_BITS-1:0];
    localparam [CNT_BITS-1:0] C_SEARCH = SEARCH[CNT_BITS-1:0], C_REFRACT = REFRACT[CNT_BITS-1:0],
                              C_LEARN = LEARN[CNT_BITS-1:0], C_WARM = WARM[CNT_BITS-1:0];

    // ---------------- registers ----------------
    reg [MA_LEN*XW-1:0]   xd;         // x[n-1] in the low bits ... x[n-MA_LEN] in the high bits
    reg [DIFF_LAG*YW-1:0] yd;         // y[n-1] ... y[n-DIFF_LAG]
    reg [YW-1:0]          y;          // MA sum
    reg [YW-1:0]          env;
    reg [ACC_BITS-1:0]    acc;        // baseline integrator
    reg [YW-1:0]          spk;        // peak level
    reg [YW-1:0]          fmax;
    reg [V_BITS-1:0]      vmax;
    reg [AGE_BITS-1:0]    age;
    reg [CNT_BITS-1:0]    cnt;
    reg [RR_BITS-1:0]     rr;         // RR average
    reg [RR_BITS-1:0]     since;      // samples since the last fiducial (saturating)
    reg [1:0]             state;
    reg                   have_beat;

    // ---------------- multicycle control ----------------
    localparam PCB = $clog2(LAT + 1);
    localparam [PCB-1:0] PC_LAT = LAT[PCB-1:0];
    reg [SAMPLE_BITS-IN_SHIFT-1:0] xs_r;     // sample held for LAT clocks
    reg [PCB-1:0]         pc;                 // clocks left to the update
    reg                   upd1;               // upd, one clock later
    reg                   trig_r;
    reg [D_BITS-1:0]      d_r;
    wire                  upd = (pc == {{(PCB-1){1'b0}}, 1'b1});

    always @(posedge clk) begin
        if (!rst_n) begin
            pc   <= {PCB{1'b0}};
            upd1 <= 1'b0;
        end else begin
            upd1 <= upd;
            if (sample_en) begin
                pc   <= PC_LAT;
                xs_r <= sample[SAMPLE_BITS-1:IN_SHIFT];
            end else if (pc != {PCB{1'b0}}) begin
                pc <= pc - 1'b1;
            end
        end
    end

    // ---------------- filter datapath (combinational, for the current sample) ----------------
    wire [XW-1:0] xs    = xs_r;
    wire [XW-1:0] x_old = xd[MA_LEN*XW-1 -: XW];
    wire [YW-1:0] y_lag = yd[DIFF_LAG*YW-1 -: YW];
    wire [YW-1:0] y_n   = y + xs - x_old;                       // exact: y includes x_old

    wire signed [YW:0] dy = $signed({1'b0, y_n}) - $signed({1'b0, y_lag});
    wire [YW-1:0] fr = dy[YW] ? (~dy[YW-1:0] + 1'b1) : dy[YW-1:0];

    wire signed [YW:0]   de      = $signed({1'b0, fr}) - $signed({1'b0, env});
    wire signed [YW:0]   de_sh   = de >>> ENV_SHIFT;
    wire signed [YW+1:0] env_sum = $signed({2'b00, env}) + de_sh;
    wire [YW-1:0] env_n = env_sum[YW-1:0];
    wire [YW-1:0] f     = (ENV_SHIFT == 0) ? fr : env_n;

    wire [BW-1:0] b = acc[ACC_BITS-1:BASE_SHIFT];
    wire signed [BW:0] dv = $signed({{(BW-YW+1){1'b0}}, y_n}) - $signed({1'b0, b});
    wire [BW:0]   av = dv[BW] ? (~dv + 1'b1) : dv;
    wire [V_BITS-1:0] v = av[V_BITS-1:0];                       // |y - b| <= 2^YW
    wire [ACC_BITS-1:0] acc_int  = acc + y_n - b;                 // leaky integrator step
    wire [ACC_BITS-1:0] y_n_acc  = y_n;
    wire [ACC_BITS-1:0] acc_init = y_n_acc << BASE_SHIFT;

    wire [RR_BITS-1:0]  since1 = (&since) ? since : since + 1'b1;
    wire [CNT_BITS-1:0] cnt1   = cnt + 1'b1;

    // ---------------- SEARCH ----------------
    wire                v_gt   = v > vmax;
    wire [V_BITS-1:0]   s_vmax = v_gt ? v : vmax;
    wire [AGE_BITS-1:0] s_age  = v_gt ? {AGE_BITS{1'b0}} : ((age < ASAT) ? age + 1'b1 : age);
    wire [YW-1:0]       fmax1  = (f > fmax) ? f : fmax;
    wire [D_BITS-1:0]   d      = s_age + COMP;
    wire                done   = (state == S_SEARCH) && (cnt1 == C_SEARCH);

    wire signed [RW-1:0] rr_new = $signed({{(RW-RR_BITS){1'b0}}, since1}) - $signed({{(RW-D_BITS){1'b0}}, d});
    wire signed [RW-1:0] rr_new8 = rr_new <<< 3;
    wire [RW-1:0]        rr_e    = rr * REJ_E;
    wire                 early   = rr_new8[RW-1] ? 1'b1 : ($unsigned(rr_new8) < rr_e);
    wire [YW+3:0]        fmax8   = {fmax1, 3'b000};
    wire [YW+3:0]        spk_w   = spk * REJ_W;
    wire                 weak    = fmax8 < spk_w;
    wire                 reject  = (REJ_EARLY != 0) && have_beat && early && weak;

    wire signed [YW:0]   ds      = $signed({1'b0, fmax1}) - $signed({1'b0, spk});
    wire signed [YW:0]   ds_sh   = ds >>> SPK_SHIFT;
    wire signed [YW+1:0] spk_sum = $signed({2'b00, spk}) + ds_sh;
    wire signed [RW-1:0] dr      = rr_new - $signed({{(RW-RR_BITS){1'b0}}, rr});
    wire signed [RW-1:0] dr_sh   = dr >>> RR_SHIFT;
    wire signed [RW-1:0] rr_sum  = $signed({{(RW-RR_BITS){1'b0}}, rr}) + dr_sh;

    // ---------------- IDLE ----------------
    wire [YW+2:0]   th_full = spk * TH_N;
    wire [YW-1:0]   th      = th_full[YW+2:3];
    wire [RR_BITS:0] rr15   = rr + (rr >> 1);
    wire            miss    = since1 > rr15;                     // no beat for 1.5 x RR: halve threshold
    wire [YW-1:0]   th_eff  = miss ? (th >> 1) : th;
    wire            cross   = f > th_eff;
    wire            i_new   = (v > vmax) || (age >= LOOKBACK);

    always @(posedge clk) begin
        if (!rst_n) begin
            trig_r <= 1'b0;
            d_r    <= {D_BITS{1'b0}};
        end else if (upd) begin
            trig_r <= done && !reject;
            d_r    <= d;
        end
    end

    assign trig  = upd1 && trig_r;
    assign d_out = d_r;

    // ---------------- delay lines ----------------
    generate
        if (MA_LEN > 1) begin : g_xd
            always @(posedge clk)
                if (!rst_n) xd <= {(MA_LEN*XW){1'b0}};
                else if (upd) xd <= {xd[(MA_LEN-1)*XW-1:0], xs};
        end else begin : g_xd1
            always @(posedge clk)
                if (!rst_n) xd <= {XW{1'b0}};
                else if (upd) xd <= xs;
        end
        if (DIFF_LAG > 1) begin : g_yd
            always @(posedge clk)
                if (!rst_n) yd <= {(DIFF_LAG*YW){1'b0}};
                else if (upd) yd <= {yd[(DIFF_LAG-1)*YW-1:0], y_n};
        end else begin : g_yd1
            always @(posedge clk)
                if (!rst_n) yd <= {YW{1'b0}};
                else if (upd) yd <= y_n;
        end
    endgenerate

    // ---------------- next state (combinational) ----------------
    // The only clock enable of these registers is upd: the hold cases are
    // in this block, so synthesis gates the clock with upd alone.
    reg [YW-1:0] y_nx;
    reg [YW-1:0] env_nx;
    reg [ACC_BITS-1:0] acc_nx;
    reg [YW-1:0] spk_nx;
    reg [YW-1:0] fmax_nx;
    reg [V_BITS-1:0] vmax_nx;
    reg [AGE_BITS-1:0] age_nx;
    reg [CNT_BITS-1:0] cnt_nx;
    reg [RR_BITS-1:0] rr_nx;
    reg [RR_BITS-1:0] since_nx;
    reg [1:0] state_nx;
    reg       have_beat_nx;
    always @* begin
        y_nx = y;
        env_nx = env;
        acc_nx = acc;
        spk_nx = spk;
        fmax_nx = fmax;
        vmax_nx = vmax;
        age_nx = age;
        cnt_nx = cnt;
        rr_nx = rr;
        since_nx = since;
        state_nx = state;
        have_beat_nx = have_beat;
        y_nx = y_n;
        env_nx = env_n;
        since_nx = since1;
        case (state)
            S_SEARCH: begin
                vmax_nx = s_vmax;
                age_nx = s_age;
                fmax_nx = fmax1;
                cnt_nx = cnt1;
                if (done) begin
                    state_nx = S_REFRACT;
                    if (!reject) begin
                        spk_nx = spk_sum[YW-1:0];
                        if (have_beat) rr_nx = rr_sum[RR_BITS-1:0];
                        have_beat_nx = 1'b1;
                        since_nx = d;
                    end
                end
            end
            S_REFRACT: begin
                cnt_nx = cnt1;
                if (cnt1 >= C_REFRACT) begin
                    state_nx = S_IDLE;
                    vmax_nx = {V_BITS{1'b0}};
                    age_nx = {AGE_BITS{1'b0}};
                end
            end
            S_IDLE: begin
                acc_nx = acc_int;
                if (i_new) begin
                    vmax_nx = v;
                    age_nx = {AGE_BITS{1'b0}};
                end else begin
                    age_nx = age + 1'b1;
                end
                if (cross) begin
                    state_nx = S_SEARCH;
                    cnt_nx = {CNT_BITS{1'b0}};
                    fmax_nx = f;
                end
            end
            default: begin  // S_LEARN
                if (cnt == C_WARM) begin
                    acc_nx = acc_init;
                end else if (cnt > C_WARM) begin
                    acc_nx = acc_int;
                    if (f > spk) spk_nx = f;
                end
                cnt_nx = cnt1;
                if (cnt1 == C_LEARN) begin
                    state_nx = S_IDLE;
                    since_nx = {RR_BITS{1'b0}};
                    vmax_nx = {V_BITS{1'b0}};
                    age_nx = {AGE_BITS{1'b0}};
                end
            end
        endcase
    end

    // ---------------- state ----------------
    always @(posedge clk) begin
        if (!rst_n) begin
            y <= {YW{1'b0}};
            env <= {YW{1'b0}};
            acc <= {ACC_BITS{1'b0}};
            spk <= {YW{1'b0}};
            fmax <= {YW{1'b0}};
            vmax <= {V_BITS{1'b0}};
            age <= {AGE_BITS{1'b0}};
            cnt <= {CNT_BITS{1'b0}};
            rr <= RRI;
            since <= {RR_BITS{1'b0}};
            state <= S_LEARN;
            have_beat <= 1'b0;
        end else if (upd) begin
            y <= y_nx;
            env <= env_nx;
            acc <= acc_nx;
            spk <= spk_nx;
            fmax <= fmax_nx;
            vmax <= vmax_nx;
            age <= age_nx;
            cnt <= cnt_nx;
            rr <= rr_nx;
            since <= since_nx;
            state <= state_nx;
            have_beat <= have_beat_nx;
        end
    end
endmodule
