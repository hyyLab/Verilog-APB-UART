`timescale 1ns/1ps
module tb_apb_uart;
    reg PCLK = 1'b0;
    always #5 PCLK = ~PCLK;

    reg PRESETn = 1'b0;
    reg PSEL = 1'b0, PENABLE = 1'b0, PWRITE = 1'b0;
    reg [11:0] PADDR = 12'd0;
    reg [31:0] PWDATA = 32'd0;
    wire [31:0] PRDATA;
    wire PREADY, PSLVERR;
    reg uart_rx_external = 1'b1;
    reg loopback_enable = 1'b0;
    wire uart_tx, irq;
    wire uart_rx_line = loopback_enable ? uart_tx : uart_rx_external;

    apb_uart dut (
        .PCLK(PCLK), .PRESETn(PRESETn), .PSEL(PSEL), .PENABLE(PENABLE),
        .PWRITE(PWRITE), .PADDR(PADDR), .PWDATA(PWDATA), .PRDATA(PRDATA),
        .PREADY(PREADY), .PSLVERR(PSLVERR), .uart_rx(uart_rx_line),
        .uart_tx(uart_tx), .irq(irq)
    );

    task apb_write(input [11:0] addr, input [31:0] data);
    begin
        @(negedge PCLK); PSEL=1; PENABLE=0; PWRITE=1; PADDR=addr; PWDATA=data;
        @(negedge PCLK); PENABLE=1;
        @(negedge PCLK); PSEL=0; PENABLE=0; PWRITE=0;
    end endtask

    task apb_read(input [11:0] addr, output [31:0] data);
    begin
        @(negedge PCLK); PSEL=1; PENABLE=0; PWRITE=0; PADDR=addr;
        @(negedge PCLK); PENABLE=1;
        #1 data=PRDATA;
        @(negedge PCLK); PSEL=0; PENABLE=0;
    end endtask

    reg [31:0] read_data;
    initial begin
        $dumpfile("build/apb_uart.vcd");
        $dumpvars(0, tb_apb_uart);
        repeat (5) @(negedge PCLK);
        PRESETn=1;

        apb_read(12'h008, read_data);
        if (read_data[1:0] !== 2'b11) $fatal(1, "CTRL reset value incorrect");

        // Use a short bit period to keep the test fast.
        apb_write(12'h00C, 32'd16);
        apb_write(12'h008, 32'd3);
        loopback_enable = 1'b1;
        apb_write(12'h000, 32'h000000A5);

        // 8-N-1 frame takes about 10 * 16 PCLK cycles.
        repeat (400) @(negedge PCLK);
        apb_read(12'h000, read_data);
        if (read_data[7:0] !== 8'hA5)
            $fatal(1, "Loopback mismatch: expected A5, got %02x", read_data[7:0]);

        apb_read(12'h004, read_data);
        if (read_data[3] !== 1'b1)
            $fatal(1, "RX FIFO should be empty after reading received byte");

        $display("PASS: APB UART loopback test completed");
        $finish;
    end
endmodule
