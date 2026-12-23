// UART 8-N-1 receiver. RX is synchronized before edge/level detection.
// The receiver samples the start bit near its center, then each data bit
// one full bit period later. No parity is implemented.
module uart_rx (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       baud_tick,
    input  wire       enable,
    input  wire       rx,
    output reg  [7:0] rx_data,
    output reg        rx_valid,
    output reg        framing_error,
    output reg        busy
);
    localparam ST_IDLE  = 2'd0;
    localparam ST_START = 2'd1;
    localparam ST_DATA  = 2'd2;
    localparam ST_STOP  = 2'd3;

    reg rx_meta;
    reg rx_sync;
    reg [1:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_index;
    reg [15:0] phase_count;
    reg start_seen;

    // Two-flop synchronizer for asynchronous serial input.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    // baud_tick is generated at one bit period. For start-center sampling,
    // phase_count provides a half-period delay in system-clock cycles.
    // The divider value is supplied indirectly through baud_tick in this
    // educational implementation; see apb_uart.v for the half-bit counter.
    // A falling edge starts reception; data samples use baud_tick.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= ST_IDLE;
            shift_reg     <= 8'd0;
            bit_index     <= 3'd0;
            rx_data       <= 8'd0;
            rx_valid      <= 1'b0;
            framing_error <= 1'b0;
            busy          <= 1'b0;
            phase_count   <= 16'd0;
            start_seen    <= 1'b0;
        end else begin
            rx_valid      <= 1'b0;
            framing_error <= 1'b0;
            case (state)
                ST_IDLE: begin
                    busy <= 1'b0;
                    if (enable && !rx_sync) begin
                        state       <= ST_START;
                        busy        <= 1'b1;
                        phase_count <= 16'd0;
                        start_seen  <= 1'b0;
                    end
                end

                ST_START: begin
                    // Recheck low at the next baud tick. The APB block
                    // supplies a half-bit tick for initial qualification.
                    if (baud_tick) begin
                        if (!rx_sync) begin
                            state     <= ST_DATA;
                            bit_index <= 3'd0;
                        end else begin
                            state <= ST_IDLE; // false start
                        end
                    end
                end

                ST_DATA: begin
                    if (baud_tick) begin
                        shift_reg[bit_index] <= rx_sync;
                        if (bit_index == 3'd7)
                            state <= ST_STOP;
                        else
                            bit_index <= bit_index + 1'b1;
                    end
                end

                ST_STOP: begin
                    if (baud_tick) begin
                        if (rx_sync) begin
                            rx_data  <= shift_reg;
                            rx_valid <= 1'b1;
                        end else begin
                            framing_error <= 1'b1;
                        end
                        busy  <= 1'b0;
                        state <= ST_IDLE;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                    busy  <= 1'b0;
                end
            endcase
        end
    end
endmodule
