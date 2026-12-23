#!/usr/bin/env bash
set -euo pipefail
mkdir -p build
iverilog -g2012 -Wall -o build/tb_apb_uart.vvp \
  rtl/sync_fifo.v rtl/baud_tick.v rtl/uart_tx.v rtl/uart_rx.v \
  rtl/apb_uart.v tb/tb_apb_uart.v
vvp build/tb_apb_uart.vvp
