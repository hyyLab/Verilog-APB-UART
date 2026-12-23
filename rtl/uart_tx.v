// UART 8-N-1 transmitter. tx_start is accepted only while idle.
module uart_tx (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       baud_tick,
    input  wire       enable,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output reg        tx,
    output reg        busy,
    output reg        tx_done
);
    localparam ST_IDLE  = 2'd0;
    localparam ST_START = 2'd1;
    localparam ST_DATA  = 2'd2;
    localparam ST_STOP  = 2'd3;

    reg [1:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_index;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= ST_IDLE;
            shift_reg <= 8'd0;
            bit_index <= 3'd0;
            tx        <= 1'b1;
            busy      <= 1'b0;
            tx_done   <= 1'b0;
        end else begin
            tx_done <= 1'b0;
            case (state)
                ST_IDLE: begin
                    tx   <= 1'b1;
                    busy <= 1'b0;
                    if (enable && tx_start) begin
                        shift_reg <= tx_data;
                        bit_index <= 3'd0;
                        tx        <= 1'b0; // start bit
                        busy      <= 1'b1;
                        state     <= ST_START;
                    end
                end

                ST_START: begin
                    if (baud_tick) begin
                        tx    <= shift_reg[0];
                        state <= ST_DATA;
                    end
                end

                ST_DATA: begin
                    if (baud_tick) begin
                        if (bit_index == 3'd7) begin
                            tx    <= 1'b1; // stop bit
                            state <= ST_STOP;
                        end else begin
                            shift_reg <= {1'b0, shift_reg[7:1]};
                            bit_index <= bit_index + 1'b1;
                            tx        <= shift_reg[1];
                        end
                    end
                end

                ST_STOP: begin
                    if (baud_tick) begin
                        tx      <= 1'b1;
                        busy    <= 1'b0;
                        tx_done <= 1'b1;
                        state   <= ST_IDLE;
                    end
                end

                default: begin
                    state <= ST_IDLE;
                    tx    <= 1'b1;
                    busy  <= 1'b0;
                end
            endcase
        end
    end
endmodule
