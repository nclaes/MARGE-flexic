// ---------------------------------------------------------------------------
// window_capture.v -- trigger queue + element sequencer.
//
// * fill counts written samples, saturating at FILL_MAX.
// * TRIG_LAG = 0 (annotation triggers): trig is qualified by sample_en; the
//   sample being written now (address wp) is trig_d samples after an R peak.
//   TRIG_LAG = 1 (multicycle detector): trig is a one-clock strobe that comes
//   after the sample it refers to has been written, so that sample is at
//   wp - 1. In both cases (version 2: trig_d = TRIGGER_LATENCY for
//   annotations, the detector's offset otherwise) the R-peak address
//   wp - trig_d - TRIG_LAG is pushed into a TRIG_QUEUE-deep FIFO if
//   fill >= PRE + trig_d + TRIG_LAG (the window's first sample exists);
//   otherwise edge_drop pulses (next cycle). If the FIFO is full, ovf_drop
//   pulses and the trigger is lost. FILL_MAX = PRE + D_MAX + TRIG_LAG.
// * The head h (an R-peak address) is complete when (wp - h) mod DEPTH >=
//   CAPTURE_WAIT + 1 = POST: sample h + POST - 1 has been written.
// * start = !active & complete & ready. Then for N_ELEMS cycles active = 1,
//   elem_idx = 0..N_ELEMS-1; the head is popped on the last element.
// * win_base = h + BASE_OFF (= address of window sample 0 = h - PRE).
// Golden model: python/flexpre/emulators/window_capture.py (WindowCapture)
// Reset: synchronous, active-low rst_n. Verilog-2005.
// ---------------------------------------------------------------------------
module window_capture #(
    parameter PTR_BITS     = 7,
    parameter CAPTURE_WAIT = 49,
    parameter FILL_MAX     = 50,
    parameter FILL_BITS    = 6,
    parameter TRIG_QUEUE   = 2,
    parameter QI_BITS      = 1,
    parameter Q_BITS       = 2,
    parameter N_ELEMS      = 56,
    parameter E_BITS       = 6,
    parameter BASE_OFF     = 78,
    parameter PRE          = 50,
    parameter D_BITS       = 1,
    parameter TRIG_LAG     = 0      // 1: trig comes one sample after its sample (multicycle detector)
) (
    input                     clk,
    input                     rst_n,
    input                     sample_en,
    input                     trig,
    input      [D_BITS-1:0]   trig_d,
    input      [PTR_BITS-1:0] wp,
    input                     ready,
    output reg                active,
    output reg [E_BITS-1:0]   elem_idx,
    output                    elem_first,
    output                    elem_last,
    output     [PTR_BITS-1:0] win_base,
    output reg                edge_drop,
    output reg                ovf_drop,
    output     [Q_BITS-1:0]   q_count
);
    reg [TRIG_QUEUE*PTR_BITS-1:0] q;
    reg [QI_BITS-1:0]             q_rd;
    reg [Q_BITS-1:0]              q_cnt;
    reg [FILL_BITS-1:0]           fill;

    wire [PTR_BITS-1:0] head     = q[q_rd*PTR_BITS +: PTR_BITS];
    wire [PTR_BITS-1:0] dist     = wp - head;
    wire                complete = (q_cnt != 0) && (dist >= CAPTURE_WAIT + 1);
    wire                start    = !active && complete && ready;
    wire                pop      = active && (elem_idx == N_ELEMS - 1);
    wire                trig_v   = (TRIG_LAG == 0) ? (sample_en && trig) : trig;
    localparam [FILL_BITS:0] PRE_F = PRE[FILL_BITS:0] + TRIG_LAG[FILL_BITS:0];
    localparam [PTR_BITS-1:0] LAG_P = TRIG_LAG[PTR_BITS-1:0];
    wire [FILL_BITS:0]  need     = PRE_F + trig_d;               // samples p-PRE .. now exist
    wire [PTR_BITS-1:0] fid      = wp - trig_d - LAG_P;          // R-peak address (trig_d < DEPTH)
    wire                hist_ok  = (fill >= need);
    wire                fill_sat = (fill >= FILL_MAX);
    wire                full     = (q_cnt == TRIG_QUEUE);
    wire                push     = trig_v && hist_ok && !full;

    // tail index = (q_rd + q_cnt) mod TRIG_QUEUE
    wire [QI_BITS+Q_BITS:0] tail_sum = q_rd + q_cnt;
    wire [QI_BITS+Q_BITS:0] tail_w   = (tail_sum >= TRIG_QUEUE) ? tail_sum - TRIG_QUEUE : tail_sum;
    wire [QI_BITS-1:0]      tail     = tail_w[QI_BITS-1:0];
    wire [QI_BITS-1:0]      rd_next  = (q_rd == TRIG_QUEUE - 1) ? {QI_BITS{1'b0}} : q_rd + 1'b1;

    assign elem_first = active && (elem_idx == 0);
    assign elem_last  = active && (elem_idx == N_ELEMS - 1);
    assign win_base   = head + BASE_OFF;
    assign q_count    = q_cnt;

    integer k;
    always @(posedge clk) begin
        if (!rst_n) begin
            active    <= 1'b0;
            elem_idx  <= {E_BITS{1'b0}};
            q         <= {(TRIG_QUEUE*PTR_BITS){1'b0}};
            q_rd      <= {QI_BITS{1'b0}};
            q_cnt     <= {Q_BITS{1'b0}};
            fill      <= {FILL_BITS{1'b0}};
            edge_drop <= 1'b0;
            ovf_drop  <= 1'b0;
        end else begin
            // element sequencer
            if (start) begin
                active   <= 1'b1;
                elem_idx <= {E_BITS{1'b0}};
            end else if (active) begin
                if (pop) begin
                    active   <= 1'b0;
                    elem_idx <= {E_BITS{1'b0}};
                end else begin
                    elem_idx <= elem_idx + 1'b1;
                end
            end
            // trigger queue
            if (push)
                for (k = 0; k < TRIG_QUEUE; k = k + 1)
                    if (tail == k)
                        q[k*PTR_BITS +: PTR_BITS] <= fid;
            if (pop)
                q_rd <= rd_next;
            q_cnt     <= q_cnt + push - pop;
            edge_drop <= trig_v && !hist_ok;
            ovf_drop  <= trig_v && hist_ok && full;
            // history counter
            if (sample_en && !fill_sat)
                fill <= fill + 1'b1;
        end
    end
endmodule
