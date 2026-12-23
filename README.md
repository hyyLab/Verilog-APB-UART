# APB-UART: Verilog RTL Design & Verification

A compact, interview-oriented APB UART peripheral implemented in synthesizable Verilog-2001. The repository is organized as a small RTL project rather than isolated syntax examples.

## Scope

- APB3-style single-transfer peripheral interface (one wait-state-free implementation).
- UART 8-N-1 transmitter and receiver with programmable baud-rate divider.
- Independent synchronous TX/RX FIFOs.
- Memory-mapped control, status, baud-divider and data registers.
- Self-checking simulation testbench and Icarus Verilog scripts.
- Design notes covering RTL, timing, CDC, verification and common failure modes.

> Learning project: the RTL is intended for simulation, code reading and interview preparation. It is not a claim of silicon sign-off or board-level validation. The UART RX input is synchronized internally; a production design still needs CDC review, timing constraints and implementation-specific verification.

## Architecture

```text
                 APB master (CPU / testbench)
                            |
                       APB interface
                            |
              +-------------v--------------+
              |       APB UART slave       |
              | address decode / registers |
              +------+---------------+-----+
                     |               |
                 TX FIFO          RX FIFO
                     |               ^
                 UART TX          UART RX
                     |               ^
                    tx              rx
              +-------------------------+
              |     baud tick logic     |
              +-------------------------+
```

## Register map

| Offset | Name | Access | Description |
|---:|---|---|---|
| 0x00 | TXDATA / RXDATA | W / R | Write one byte to TX FIFO; read one byte from RX FIFO |
| 0x04 | STATUS | R | bit 0 TX FIFO full, bit 1 TX FIFO empty, bit 2 RX FIFO full, bit 3 RX FIFO empty, bit 4 TX busy |
| 0x08 | CTRL | R/W | bit 0 TX enable, bit 1 RX enable |
| 0x0C | BAUDDIV | R/W | Baud tick divider; number of clock cycles per UART bit (minimum 4 recommended) |

Reset values: CTRL=0x00000003, BAUDDIV=0x0000000D. With a 50 MHz clock and BAUDDIV=13, the nominal baud rate is approximately 3.846 Mbaud; choose a divider appropriate to the system clock and desired baud rate. The divider is the number of clock cycles per bit, not a baud-rate number.

## RTL files

- `rtl/sync_fifo.v`: parameterized synchronous FIFO.
- `rtl/baud_tick.v`: programmable bit-period tick generator.
- `rtl/uart_tx.v`: 8-N-1 UART transmitter.
- `rtl/uart_rx.v`: synchronized 8-N-1 UART receiver, samples near bit centers.
- `rtl/apb_uart.v`: APB register interface and peripheral integration.
- `tb/tb_apb_uart.v`: self-checking end-to-end testbench.

## Run simulation

Install Icarus Verilog and GTKWave, then from the repository root:

```bash
make sim
make waves
```

Or run manually:

```bash
iverilog -g2012 -Wall -o build/tb_apb_uart.vvp rtl/*.v tb/tb_apb_uart.v
vvp build/tb_apb_uart.vvp
gtkwave build/apb_uart.vcd
```

Expected result: `PASS: APB UART loopback test completed`.

## Suggested learning sequence

1. Read `docs/01_digital_logic.md` for combinational logic, sequential logic and FSMs.
2. Read `rtl/sync_fifo.v`; trace read/write pointers and full/empty logic.
3. Read `rtl/uart_tx.v` and `rtl/uart_rx.v`; draw the FSM and bit timing.
4. Read `rtl/apb_uart.v`; trace an APB write to TXDATA and an APB read from RXDATA.
5. Run the testbench and inspect the waveform.
6. Work through `docs/03_debug_scenarios.md` and explain root cause / fix aloud.

## Important engineering notes

- APB transfers complete when PSEL, PENABLE and PREADY are high at the active clock edge. This implementation drives PREADY high and does not insert wait states.
- The RX pin is asynchronous to PCLK. A two-flop synchronizer reduces metastability propagation probability; it does not eliminate metastability.
- This is a single-clock synchronous FIFO. Do not use it as an asynchronous clock-domain-crossing FIFO.
- The baud divider is shared by TX and RX. Keep it stable while a frame is in progress.
- UART framing is 8 data bits, no parity, one stop bit (8-N-1).
- The testbench is functional simulation, not formal verification, gate-level timing analysis or FPGA board validation.

## Interview project description (truthful wording)

"Studied and developed a Verilog APB-UART peripheral as an RTL learning and verification project. The design integrates APB-mapped control/status registers, UART 8-N-1 TX/RX state machines and synchronous FIFOs. I used a self-checking testbench to exercise register access and serial loopback, and analyzed corner cases such as FIFO overflow/underflow, baud timing, reset behavior and asynchronous RX synchronization."

Only describe simulation or hardware tests that you have personally run and observed.
