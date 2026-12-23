// UART 8-N-1 receiver with a two-flop asynchronous-input synchronizer.
// Samples the start bit at its midpoint and data/stop bits one bit apart.
module uart_rx (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [15:0] divisor,
    input  wire        enable,
    input  wire        rx,
    output reg  [7:0]  rx_data,
    output reg         rx_valid,
    output reg         framing_error,
    output reg         busy
);
    localparam ST_IDLE=2'd0, ST_START=2'd1, ST_DATA=2'd2, ST_STOP=2'd3;
    reg rx_meta, rx_sync;
    reg [1:0] state;
    reg [7:0] shift_reg;
    reg [2:0] bit_index;
    reg [15:0] timer;
    wire [15:0] safe_divisor = (divisor < 16'd4) ? 16'd4 : divisor;
    wire [15:0] half_divisor = safe_divisor >> 1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin rx_meta <= 1'b1; rx_sync <= 1'b1; end
        else begin rx_meta <= rx; rx_sync <= rx_meta; end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= ST_IDLE; shift_reg <= 8'd0; bit_index <= 3'd0;
            timer <= 16'd0; rx_data <= 8'd0; rx_valid <= 1'b0;
            framing_error <= 1'b0; busy <= 1'b0;
        end else begin
            rx_valid <= 1'b0;
            framing_error <= 1'b0;
            case (state)
                ST_IDLE: begin
                    busy <= 1'b0; timer <= 16'd0;
                    if (enable && !rx_sync) begin
                        state <= ST_START; busy <= 1'b1; timer <= 16'd0;
                    end
                end
                ST_START: begin
                    if (timer >= half_divisor - 1'b1) begin
                        timer <= 16'd0;
                        if (!rx_sync) begin state <= ST_DATA; bit_index <= 3'd0; end
                        else begin state <= ST_IDLE; busy <= 1'b0; end
                    end else timer <= timer + 1'b1;
                end
                ST_DATA: begin
                    if (timer >= safe_divisor - 1'b1) begin
                        timer <= 16'd0;
                        shift_reg[bit_index] <= rx_sync;
                        if (bit_index == 3'd7) state <= ST_STOP;
                        else bit_index <= bit_index + 1'b1;
                    end else timer <= timer + 1'b1;
                end
                ST_STOP: begin
                    if (timer >= safe_divisor - 1'b1) begin
                        timer <= 16'd0;
                        if (rx_sync) begin rx_data <= shift_reg; rx_valid <= 1'b1; end
                        else framing_error <= 1'b1;
                        busy <= 1'b0; state <= ST_IDLE;
                    end else timer <= timer + 1'b1;
                end
                default: begin state <= ST_IDLE; busy <= 1'b0; timer <= 16'd0; end
            endcase
        end
    end
endmodule
