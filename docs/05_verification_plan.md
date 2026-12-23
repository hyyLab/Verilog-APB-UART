# 05 — Verification plan

This document separates implemented testbench checks from recommended extensions. Do not describe planned tests as completed tests.

## Implemented in tb_apb_uart.v

| Test | Stimulus | Expected observation |
|---|---|---|
| Reset value | Release reset and read CTRL | CTRL[1:0] equals 2'b11 |
| Baud configuration | Write BAUDDIV=16 | TX/RX use 16 PCLK cycles per bit |
| APB TX write | Write 0xA5 to DATA | Byte enters TX FIFO |
| Serial loopback | Connect TX output to RX input | RX reconstructs 0xA5 |
| APB RX read | Read DATA | FIFO head is returned and popped |
| FIFO status | Read STATUS after pop | RX empty bit is set |

## Recommended additional tests

1. **FIFO empty/full boundary:** fill to DEPTH, attempt one extra write, drain all entries, attempt one extra read. Confirm count never exceeds DEPTH or falls below zero.
2. **Simultaneous FIFO read/write:** exercise both enables together at empty, one-entry, middle occupancy and full conditions.
3. **Multiple UART bytes:** enqueue several distinct bytes and verify order (no loss, duplication or reordering).
4. **Back-to-back frames:** verify the transmitter returns to idle and starts the next frame with a full stop-bit interval.
5. **False start:** apply a short low pulse shorter than half a bit and verify no byte is reported.
6. **Framing error:** hold RX low through the expected stop-bit sample and verify framing_error pulses.
7. **Reset during traffic:** assert reset during TX and RX; verify outputs and state return to idle.
8. **Invalid APB address:** read/write an unmapped offset and check PSLVERR.
9. **Baud divider boundary:** test the minimum divider and a realistic system-clock divider.
10. **RX FIFO overflow:** send more bytes than the FIFO can hold without reading; verify the documented drop behavior and interrupt behavior.

## What a stronger production verification environment adds

- SystemVerilog constrained-random stimulus and functional coverage.
- Assertions for APB protocol, FIFO safety and UART frame timing.
- Independent UART reference model / scoreboard.
- CDC analysis and reset-domain-crossing checks.
- Lint, synthesis checks and static timing analysis with real clock/IO constraints.
- Gate-level simulation where appropriate.

## Debugging waveform checklist

Probe PSEL, PENABLE, PREADY, PWRITE, PADDR, PWDATA, PRDATA, TX/RX, FIFO counts, FIFO full/empty, FSM states, bit timers and rx_valid. First verify the APB transfer edge, then trace the byte into the FIFO, across the serial frame and back into the RX FIFO.
