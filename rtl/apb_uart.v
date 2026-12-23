// APB3-style UART peripheral. PREADY is tied high (no wait states).
// DATA 0x00, STATUS 0x04, CTRL 0x08, BAUDDIV 0x0C.
module apb_uart #(
    parameter FIFO_ADDR_WIDTH = 4
) (
    input  wire        PCLK,
    input  wire        PRESETn,
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [11:0] PADDR,
    input  wire [31:0] PWDATA,
    output reg  [31:0] PRDATA,
    output wire        PREADY,
    output reg         PSLVERR,
    input  wire        uart_rx,
    output wire        uart_tx,
    output wire        irq
);
    localparam ADDR_DATA=12'h000, ADDR_STATUS=12'h004;
    localparam ADDR_CTRL=12'h008, ADDR_BAUD=12'h00C;

    reg [1:0] ctrl;
    reg [15:0] baud_div;
    wire apb_access = PSEL && PENABLE;
    wire apb_write = apb_access && PWRITE;
    wire apb_read = apb_access && !PWRITE;

    wire [7:0] tx_fifo_dout, rx_fifo_dout;
    wire tx_full, tx_empty, rx_full, rx_empty;
    wire [FIFO_ADDR_WIDTH:0] tx_count, rx_count;
    wire tx_busy, tx_done, rx_busy, rx_valid, rx_framing_error;
    wire [7:0] rx_data;

    // First-word-fall-through FIFO lets TX capture the head byte on the
    // same clock edge that advances the read pointer.
    wire tx_pop = ctrl[0] && !tx_empty && !tx_busy;
    wire tx_push = apb_write && (PADDR == ADDR_DATA) && !tx_full;
    wire rx_pop = apb_read && (PADDR == ADDR_DATA) && !rx_empty;
    wire rx_push = rx_valid && !rx_full;

    assign PREADY = 1'b1;
    assign irq = rx_valid || rx_framing_error;

    sync_fifo #(.DATA_WIDTH(8), .ADDR_WIDTH(FIFO_ADDR_WIDTH)) u_tx_fifo (
        .clk(PCLK), .rst_n(PRESETn), .wr_en(tx_push), .din(PWDATA[7:0]),
        .rd_en(tx_pop), .dout(tx_fifo_dout), .full(tx_full), .empty(tx_empty), .count(tx_count)
    );
    sync_fifo #(.DATA_WIDTH(8), .ADDR_WIDTH(FIFO_ADDR_WIDTH)) u_rx_fifo (
        .clk(PCLK), .rst_n(PRESETn), .wr_en(rx_push), .din(rx_data),
        .rd_en(rx_pop), .dout(rx_fifo_dout), .full(rx_full), .empty(rx_empty), .count(rx_count)
    );

    uart_tx u_uart_tx (
        .clk(PCLK), .rst_n(PRESETn), .divisor(baud_div), .enable(ctrl[0]),
        .tx_start(tx_pop), .tx_data(tx_fifo_dout), .tx(uart_tx), .busy(tx_busy), .tx_done(tx_done)
    );
    uart_rx u_uart_rx (
        .clk(PCLK), .rst_n(PRESETn), .divisor(baud_div), .enable(ctrl[1]),
        .rx(uart_rx), .rx_data(rx_data), .rx_valid(rx_valid),
        .framing_error(rx_framing_error), .busy(rx_busy)
    );

    always @(*) begin
        PRDATA = 32'd0;
        PSLVERR = 1'b0;
        if (apb_read) begin
            case (PADDR)
                ADDR_DATA:   PRDATA = {24'd0, rx_fifo_dout};
                ADDR_STATUS: PRDATA = {27'd0, tx_busy, rx_empty, rx_full, tx_empty, tx_full};
                ADDR_CTRL:   PRDATA = {30'd0, ctrl};
                ADDR_BAUD:   PRDATA = {16'd0, baud_div};
                default: begin PRDATA = 32'd0; PSLVERR = 1'b1; end
            endcase
        end
        if (apb_write && !(PADDR == ADDR_DATA || PADDR == ADDR_CTRL || PADDR == ADDR_BAUD))
            PSLVERR = 1'b1;
    end

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            ctrl <= 2'b11;
            baud_div <= 16'd434; // ~115200 baud at 50 MHz
        end else if (apb_write) begin
            case (PADDR)
                ADDR_CTRL: ctrl <= PWDATA[1:0];
                ADDR_BAUD: baud_div <= (PWDATA[15:0] < 16'd4) ? 16'd4 : PWDATA[15:0];
                default: ;
            endcase
        end
    end
endmodule
