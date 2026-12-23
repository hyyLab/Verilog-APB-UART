IVERILOG ?= iverilog
VVP      ?= vvp
GTKWAVE  ?= gtkwave

RTL = rtl/sync_fifo.v rtl/baud_tick.v rtl/uart_tx.v rtl/uart_rx.v rtl/apb_uart.v
TB  = tb/tb_apb_uart.v
OUT = build/tb_apb_uart.vvp

.PHONY: all sim waves clean
all: sim

$(OUT): $(RTL) $(TB)
	mkdir -p build
	$(IVERILOG) -g2012 -Wall -o $(OUT) $(RTL) $(TB)

sim: $(OUT)
	$(VVP) $(OUT)

waves: sim
	$(GTKWAVE) build/apb_uart.vcd

clean:
	rm -rf build
