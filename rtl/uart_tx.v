// UART 8-N-1 transmitter. Data is sent LSB first.
// divisor is the number of PCLK cycles per serial bit.
module uart_tx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [15:0] divisor,
    input  wire        enable,
    input  wire        tx_start,
    input  wire [7:0]  tx_data,
    output reg         tx,
    output reg         busy,
    output reg         tx_done
);
    localparam ST_IDLE=2'd0, ST_START=2'd1, ST_DATA=2'd2, ST_STOP=2'd3;
    reg [1:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_index;
    reg [15:0] bit_timer;
    wire [15:0] safe_divisor = (divisor < 16'd4) ? 16'd4 : divisor;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= ST_IDLE; shift_reg <= 8'd0; bit_index <= 3'd0;
            bit_timer <= 16'd0; tx <= 1'b1; busy <= 1'b0; tx_done <= 1'b0;
        end else begin
            tx_done <= 1'b0;
            case (state)
                ST_IDLE: begin
                    tx <= 1'b1; busy <= 1'b0; bit_timer <= 16'd0;
                    if (enable && tx_start) begin
                        shift_reg <= tx_data; bit_index <= 3'd0;
                        tx <= 1'b0; busy <= 1'b1; state <= ST_START;
                    end
                end
                ST_START, ST_DATA, ST_STOP: begin
                    if (bit_timer >= safe_divisor - 1'b1) begin
                        bit_timer <= 16'd0;
                        case (state)
                            ST_START: begin
                                tx <= shift_reg[0];
                                state <= ST_DATA;
                            end
                            ST_DATA: begin
                                if (bit_index == 3'd7) begin
                                    tx <= 1'b1;
                                    state <= ST_STOP;
                                end else begin
                                    shift_reg <= {1'b0, shift_reg[7:1]};
                                    bit_index <= bit_index + 1'b1;
                                    tx <= shift_reg[1];
                                end
                            end
                            ST_STOP: begin
                                tx <= 1'b1; busy <= 1'b0;
                                tx_done <= 1'b1; state <= ST_IDLE;
                            end
                            default: state <= ST_IDLE;
                        endcase
                    end else begin
                        bit_timer <= bit_timer + 1'b1;
                    end
                end
                default: begin
                    state <= ST_IDLE; tx <= 1'b1; busy <= 1'b0; bit_timer <= 16'd0;
                end
            endcase
        end
    end
endmodule
