// ---------------------------------------------------------------------------
// flexic_if.v -- all FlexIC control signalling (docs/flexic_interface.md).
//
// States RST -> IDLE -> SEND -> WAIT -> DRAIN -> RST.
//   RST   flexic_rst_n = 0 for RST_CYCLES cycles (also right after rst_n).
//   IDLE  ready = 1; on elem_valid & elem_first: din <= element 0, start <= 1.
//   SEND  din <= next element every cycle; after elem_last -> WAIT.
//   WAIT  tcnt = cycles since element 0 was on din. finish -> latch result
//         (class_out, class_valid pulse) -> DRAIN; tcnt == TIMEOUT -> timeout
//         pulse -> RST.
//   DRAIN wait for finish to fall (or tcnt == TIMEOUT) -> RST.
// All outputs are registered. FlexIC pins: din, start, flexic_rst_n (out);
// finish, result (in). The FlexIC has no ready/valid input, so the element
// stream must have no gaps once started (window_capture guarantees it).
// Golden model: python/flexpre/emulators/flexic_if.py
// Reset: synchronous, active-low rst_n. Verilog-2005.
// ---------------------------------------------------------------------------
module flexic_if #(
    parameter PIN_WIDTH  = 8,
    parameter RST_CYCLES = 2,
    parameter RCNT_BITS  = 1,
    parameter TIMEOUT    = 76,
    parameter TCNT_BITS  = 7
) (
    input                      clk,
    input                      rst_n,
    // element stream (from packetiser / window_capture)
    input                      elem_valid,
    input                      elem_first,
    input                      elem_last,
    input      [PIN_WIDTH-1:0] elem_data,
    output                     ready,
    // FlexIC pins
    output reg [PIN_WIDTH-1:0] din,
    output reg                 start,
    output reg                 flexic_rst_n,
    input                      finish,
    input                      result,
    // status
    output reg                 class_valid,
    output reg                 class_out,
    output reg                 timeout,
    output                     busy
);
    localparam [2:0] S_RST = 3'd0, S_IDLE = 3'd1, S_SEND = 3'd2, S_WAIT = 3'd3, S_DRAIN = 3'd4;

    reg [2:0]           state;
    reg [RCNT_BITS-1:0] cnt;
    reg [TCNT_BITS-1:0] tcnt;

    assign ready = (state == S_IDLE);
    assign busy  = !ready;

    always @(posedge clk) begin
        if (!rst_n) begin
            state        <= S_RST;
            cnt          <= {RCNT_BITS{1'b0}};
            tcnt         <= {TCNT_BITS{1'b0}};
            din          <= {PIN_WIDTH{1'b0}};
            start        <= 1'b0;
            flexic_rst_n <= 1'b0;
            class_valid  <= 1'b0;
            class_out    <= 1'b0;
            timeout      <= 1'b0;
        end else begin
            // defaults: pulses low, din idle at zero
            din         <= {PIN_WIDTH{1'b0}};
            start       <= 1'b0;
            class_valid <= 1'b0;
            timeout     <= 1'b0;
            case (state)
                S_RST: begin
                    flexic_rst_n <= 1'b0;
                    if (cnt == RST_CYCLES - 1) begin
                        state        <= S_IDLE;
                        flexic_rst_n <= 1'b1;
                        cnt          <= {RCNT_BITS{1'b0}};
                    end else begin
                        cnt <= cnt + 1'b1;
                    end
                end
                S_IDLE: begin
                    if (elem_valid && elem_first) begin
                        state <= S_SEND;
                        din   <= elem_data;
                        start <= 1'b1;
                        tcnt  <= {TCNT_BITS{1'b0}};
                    end
                end
                S_SEND: begin
                    din  <= elem_data;
                    tcnt <= tcnt + 1'b1;
                    if (elem_last)
                        state <= S_WAIT;
                end
                S_WAIT: begin
                    tcnt <= tcnt + 1'b1;
                    if (finish) begin
                        state       <= S_DRAIN;
                        class_out   <= result;
                        class_valid <= 1'b1;
                    end else if (tcnt == TIMEOUT) begin
                        state        <= S_RST;
                        cnt          <= {RCNT_BITS{1'b0}};
                        flexic_rst_n <= 1'b0;
                        timeout      <= 1'b1;
                    end
                end
                S_DRAIN: begin
                    tcnt <= tcnt + 1'b1;
                    if (!finish || tcnt == TIMEOUT) begin
                        state        <= S_RST;
                        cnt          <= {RCNT_BITS{1'b0}};
                        flexic_rst_n <= 1'b0;
                    end
                end
                default: begin
                    state <= S_RST;
                    cnt   <= {RCNT_BITS{1'b0}};
                end
            endcase
        end
    end
endmodule
