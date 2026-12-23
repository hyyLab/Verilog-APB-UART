// Generates a one-clock-cycle tick every DIVISOR clock cycles.
// DIVISOR is the number of PCLK cycles per UART bit.
module baud_tick (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [15:0] divisor,
    input  wire        enable,
    output reg         tick
);
    reg [15:0] count;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            count <= 16'd0;
            tick  <= 1'b0;
        end else begin
            tick <= 1'b0;
            if (!enable || divisor < 16'd2) begin
                count <= 16'd0;
            end else if (count >= divisor - 1'b1) begin
                count <= 16'd0;
                tick  <= 1'b1;
            end else begin
                count <= count + 1'b1;
            end
        end
    end
endmodule
