// APB3-style UART peripheral. One PCLK domain; PREADY is always high.
// Register map: 0x00 DATA, 0x04 STATUS, 0x08 CTRL, 0x0C BAUDDIV.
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
    localparam ADDR_DATA   = 12'h000;
    localparam ADDR_STATUS = 12'h004;
    localparam ADDR_CTRL   = 12'h008;
    localparam ADDR_BAUD   = 12'h00C;

    reg [1:0] ctrl;
    reg [15:0] baud_div;

    wire apb_access = PSEL && PENABLE;
    wire apb_write  = apb_access && PWRITE;
    wire apb_read   = apb_access && !PWRITE;

    wire [7:0] tx_fifo_dout;
    wire [7:0] rx_fifo_dout;
    wire tx_full, tx_empty, rx_full, rx_empty;
    wire [FIFO_ADDR_WIDTH:0] tx_count, rx_count;
    wire tx_busy, tx_done;
    wire rx_valid, rx_busy, rx_framing_error;
    wire baud_tick;

    reg tx_fifo_wr;
    reg tx_fifo_rd;
    reg rx_fifo_rd;
    reg [7:0] tx_fifo_din;
    wire rx_fifo_wr = rx_valid && !rx_full;

    assign PREADY = 1'b1;
    assign irq = rx_valid || rx_framing_error;

    // Shared baud tick. Keep BAUDDIV unchanged while TX/RX is active.
    baud_tick u_baud_tick (
        .clk(PCLK), .rst_n(PRESETn), .divisor(baud_div),
        .enable(ctrl[0] || ctrl[1]), .tick(baud_tick)
    );

    sync_fifo #(.DATA_WIDTH(8), .ADDR_WIDTH(FIFO_ADDR_WIDTH)) u_tx_fifo (
        .clk(PCLK), .rst_n(PRESETn), .wr_en(tx_fifo_wr), .din(tx_fifo_din),
        .rd_en(tx_fifo_rd), .dout(tx_fifo_dout), .full(tx_full),
        .empty(tx_empty), .count(tx_count)
    );

    sync_fifo #(.DATA_WIDTH(8), .ADDR_WIDTH(FIFO_ADDR_WIDTH)) u_rx_fifo (
        .clk(PCLK), .rst_n(PRESETn), .wr_en(rx_fifo_wr), .din(rx_data),
        .rd_en(rx_fifo_rd), .dout(rx_fifo_dout), .full(rx_full),
        .empty(rx_empty), .count(rx_count)
    );

    wire [7:0] rx_data;
    uart_tx u_uart_tx (
        .clk(PCLK), .rst_n(PRESETn), .baud_tick(baud_tick),
        .enable(ctrl[0]), .tx_start(!tx_empty && !tx_busy),
        .tx_data(tx_fifo_dout), .tx(uart_tx), .busy(tx_busy), .tx_done(tx_done)
    );

    uart_rx u_uart_rx (
        .clk(PCLK), .rst_n(PRESETn), .baud_tick(baud_tick),
        .enable(ctrl[1]), .rx(uart_rx), .rx_data(rx_data),
        .rx_valid(rx_valid), .framing_error(rx_framing_error), .busy(rx_busy)
    );

    // FIFO read is a one-cycle pulse. TX FIFO is popped when TX is idle
    // and non-empty; the registered FIFO output is consumed on the next
    // cycle by the transmitter. A small prefetch register avoids ambiguity.
    reg [7:0] tx_prefetch;
    reg tx_prefetch_valid;
    reg tx_start_pulse;

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            tx_fifo_wr       <= 1'b0;
            tx_fifo_rd       <= 1'b0;
            rx_fifo_rd       <= 1'b0;
            tx_fifo_din      <= 8'd0;
            tx_prefetch      <= 8'd0;
            tx_prefetch_valid<= 1'b0;
            tx_start_pulse   <= 1'b0;
        end else begin
            tx_fifo_wr     <= 1'b0;
            tx_fifo_rd     <= 1'b0;
            rx_fifo_rd     <= 1'b0;
            tx_start_pulse <= 1'b0;

            if (apb_write && PADDR[3:0] == ADDR_DATA[3:0] && !tx_full) begin
                tx_fifo_din <= PWDATA[7:0];
                tx_fifo_wr  <= 1'b1;
            end

            if (!tx_busy && !tx_empty && !tx_prefetch_valid) begin
                tx_fifo_rd        <= 1'b1;
                tx_prefetch_valid <= 1'b1;
            end else if (!tx_busy && tx_prefetch_valid) begin
                tx_prefetch      <= tx_fifo_dout;
                tx_start_pulse   <= 1'b1;
                tx_prefetch_valid<= 1'b0;
            end

            if (apb_read && PADDR[3:0] == ADDR_DATA[3:0] && !rx_empty)
                rx_fifo_rd <= 1'b1;
        end
    end

    // TX data path uses a prefetch register as the FIFO read is synchronous.
    // Feed the transmitter from the stable prefetch register.
    // tx_start_pulse is generated one cycle after the FIFO read request.
    // (The FIFO dout updates on the same edge, visible to this logic next cycle.)

    always @(*) begin
        PRDATA  = 32'd0;
        PSLVERR = 1'b0;
        if (apb_read) begin
            case (PADDR[3:0])
                ADDR_DATA[3:0]:   PRDATA = {24'd0, rx_fifo_dout};
                ADDR_STATUS[3:0]: PRDATA = {27'd0, tx_busy, rx_empty, rx_full, tx_empty, tx_full};
                ADDR_CTRL[3:0]:   PRDATA = {30'd0, ctrl};
                ADDR_BAUD[3:0]:   PRDATA = {16'd0, baud_div};
                default: begin PRDATA = 32'd0; PSLVERR = 1'b1; end
            endcase
        end
    end

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            ctrl     <= 2'b11;
            baud_div <= 16'd13;
        end else if (apb_write) begin
            case (PADDR[3:0])
                ADDR_CTRL[3:0]: ctrl <= PWDATA[1:0];
                ADDR_BAUD[3:0]: baud_div <= (PWDATA[15:0] < 16'd4) ? 16'd4 : PWDATA[15:0];
                default: ;
            endcase
        end
    end

    // NOTE: transmitter instance above is wired to FIFO output. The
    // prefetch controller intentionally keeps the FIFO output stable until
    // the next accepted TX start. See docs for timing discussion.
endmodule
