# APB-UART: Verilog RTL Design & Verification

A compact, interview-oriented APB UART peripheral implemented in synthesizable Verilog-2001. The repository contains RTL, a self-checking testbench, simulation scripts and design notes.

## Scope

- APB3-style peripheral interface with wait-state-free transfers.
- UART 8-N-1 transmitter and receiver with programmable bit-period divider.
- Independent synchronous TX/RX FIFOs.
- Memory-mapped data, status, control and baud-divider registers.
- End-to-end serial loopback testbench.
- Learning notes for digital logic, SoC/APB, debugging and interview questions.

> Learning project: this is an RTL study and functional-simulation project. It is not silicon sign-off, formal verification or board-level FPGA validation. The RX pin is synchronized internally; a production design still needs CDC review, timing constraints and implementation-specific verification.

## Architecture

```text
             APB master (CPU / testbench)
                         |
                    APB interface
                         |
             +-----------v------------+
             |      APB UART slave    |
             | address decode/registers|
             +------+------------+----+
                    |            |
                 TX FIFO      RX FIFO
                    |            ^
                 UART TX      UART RX
                    |            ^
                   tx            rx
             +----------------------+
             | PCLK / reset domain  |
             +----------------------+
```

## Register map

| Offset | Name | Access | Description |
|---:|---|---|---|
| 0x00 | TXDATA / RXDATA | W / R | Write one byte to TX FIFO; read and pop one byte from RX FIFO |
| 0x04 | STATUS | R | bit 0 TX full, bit 1 TX empty, bit 2 RX full, bit 3 RX empty, bit 4 TX busy |
| 0x08 | CTRL | R/W | bit 0 TX enable, bit 1 RX enable |
| 0x0C | BAUDDIV | R/W | PCLK cycles per UART bit; values below 4 are clamped to 4 |

Reset values: CTRL=0x00000003, BAUDDIV=0x000001B2 (434). At 50 MHz, 434 cycles per bit gives approximately 115207 baud. Formula: baud = f_clk / BAUDDIV.

## RTL files

- `rtl/sync_fifo.v`: parameterized synchronous FIFO with first-word-fall-through read data.
- `rtl/uart_tx.v`: 8-N-1 transmitter with its own bit-period counter.
- `rtl/uart_rx.v`: synchronized 8-N-1 receiver; validates start bit at its midpoint.
- `rtl/apb_uart.v`: APB register interface and peripheral integration.
- `rtl/baud_tick.v`: standalone programmable tick-generator example for studying clock enables; the integrated UART uses local TX/RX bit timers.
- `tb/tb_apb_uart.v`: self-checking APB and serial loopback testbench.

## Run simulation

Install Icarus Verilog and GTKWave, then from the repository root:

```bash
make sim
make waves
```

Or run manually:

```bash
mkdir -p build
iverilog -g2012 -Wall -o build/tb_apb_uart.vvp rtl/*.v tb/tb_apb_uart.v
vvp build/tb_apb_uart.vvp
gtkwave build/apb_uart.vcd
```

Expected result: `PASS: APB UART loopback test completed`.

The code has been committed to the repository, but the simulation has not been run in this environment. Run `make sim` locally before claiming a passing simulation result.

## Suggested learning sequence

1. Read `docs/01_digital_logic.md` for combinational logic, sequential logic and FSMs.
2. Read `rtl/sync_fifo.v`; trace read/write pointers and full/empty logic.
3. Read `rtl/uart_tx.v` and `rtl/uart_rx.v`; draw the FSM and bit timing.
4. Read `rtl/apb_uart.v`; trace an APB write to TXDATA and an APB read from RXDATA.
5. Run the testbench and inspect the waveform.
6. Work through `docs/03_debug_scenarios.md` and explain root cause / fix aloud.

## Engineering notes and limitations

- APB transfers complete on a rising edge with PSEL, PENABLE and PREADY high. This implementation drives PREADY high and does not insert wait states.
- The RX pin is asynchronous to PCLK. A two-flop synchronizer reduces metastability propagation probability; it does not eliminate metastability.
- These are single-clock synchronous FIFOs, not asynchronous CDC FIFOs.
- Keep BAUDDIV stable while a frame is in progress.
- UART format is 8 data bits, no parity, one stop bit (8-N-1).
- FIFO writes while full and reads while empty are rejected internally; software should inspect STATUS before accessing.
- The simple IRQ output is a pulse for received data or framing error, not a programmable level interrupt controller.
- Functional simulation does not prove timing closure, CDC correctness or FPGA pin/clock constraints.

## Truthful interview project description

"Studied and developed a Verilog APB-UART peripheral as an RTL learning and verification project. The design integrates APB-mapped control/status registers, UART 8-N-1 TX/RX state machines and synchronous FIFOs. I prepared a self-checking testbench for APB register access and serial loopback, and analyzed corner cases such as FIFO overflow/underflow, baud timing, reset behavior and asynchronous RX synchronization."

Only describe simulation or hardware tests that you have personally run and observed.
