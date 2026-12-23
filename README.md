# APB UART Peripheral

A Verilog implementation of an APB-connected UART peripheral, including memory-mapped configuration registers, serial transmit and receive logic, and FIFO-based buffering.

## Overview

The design integrates an APB slave interface with a UART controller. The APB interface provides software access to transmit data, receive data, status flags, control bits and baud-rate configuration. Independent transmit and receive FIFOs decouple bus accesses from serial communication.

### Main features

- APB3-style slave interface with programmable control and status registers.
- UART serial communication using the 8-N-1 frame format.
- Configurable baud-rate divider.
- Independent synchronous TX and RX FIFOs.
- Two-stage synchronization for the asynchronous UART RX input.
- Finite-state-machine-based transmit and receive controllers.
- Functional testbench for APB register access and UART loopback.

## Architecture

```text
             APB Master
                 |
          +------v-------+
          |  APB Slave   |
          | Register Map |
          +---+-------+--+
              |       |
          TX FIFO   RX FIFO
              |       ^
          UART TX   UART RX
              |       ^
              +-- Serial --+
```

## Register map

| Offset | Register | Access | Description |
|---:|---|---|---|
| 0x00 | DATA | W / R | Write a byte to the TX FIFO; read and pop a byte from the RX FIFO |
| 0x04 | STATUS | R | FIFO full/empty flags and transmitter busy status |
| 0x08 | CTRL | R/W | bit 0: TX enable; bit 1: RX enable |
| 0x0C | BAUDDIV | R/W | Number of PCLK cycles per UART bit; values below 4 are clamped to 4 |

Reset values: CTRL = 0x3, BAUDDIV = 434. For a 50 MHz PCLK, a divider of 434 gives a baud rate of approximately 115207 baud.

`baud rate = PCLK frequency / BAUDDIV`

## Repository structure

- `rtl/sync_fifo.v` — parameterized synchronous FIFO.
- `rtl/uart_tx.v` — UART transmitter.
- `rtl/uart_rx.v` — UART receiver with input synchronizer.
- `rtl/apb_uart.v` — APB interface, register bank and peripheral integration.
- `rtl/baud_tick.v` — standalone baud tick generator.
- `tb/tb_apb_uart.v` — APB and UART loopback testbench.
- `docs/` — design notes, architecture explanations and verification scenarios.
- `scripts/run_sim.sh` — command-line simulation script.

## Simulation

The project uses Icarus Verilog.

```bash
sudo apt install iverilog gtkwave make
make sim
```

To inspect waveforms:

```bash
make waves
```

The testbench generates `build/apb_uart.vcd`, which can be opened with GTKWave.

## Design considerations

- APB transfers use Setup and Access phases. This implementation keeps PREADY asserted and does not insert wait states.
- The UART receiver synchronizes its asynchronous input before sampling serial data.
- TX and RX FIFOs operate in the PCLK clock domain and are not asynchronous clock-domain-crossing FIFOs.
- The baud divider should remain unchanged during an active serial frame.
- Functional simulation does not replace synthesis checks, static timing analysis, CDC analysis or FPGA board validation.

## Documentation

See the `docs/` directory for digital logic fundamentals, SoC and APB concepts, UART operation, common debugging scenarios, verification planning and design questions.
