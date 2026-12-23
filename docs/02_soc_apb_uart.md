# 02 — SoC, APB and UART

## CPU / memory / bus / peripheral

A CPU fetches and executes instructions. Memory stores instructions and data. A bus transports address, control and data information between initiators and targets. A peripheral provides a specialized function such as UART, GPIO or a timer.

An MCU integrates a processor core with memory and control-oriented peripherals. An SoC is a broader integration concept and may include application processors, memory controllers, interconnects, accelerators and many peripherals. The categories overlap.

## APB transfer

An APB transfer has a Setup phase followed by an Access phase:

- Setup: PSEL=1, PENABLE=0; address, direction and write data are presented.
- Access: PSEL=1, PENABLE=1; transfer completes on a rising edge when PREADY=1.
- If PREADY=0, Access is extended until ready.

This design has no wait states and drives PREADY high. A production peripheral may need wait states for slower internal resources.

## Register map

See the root README. TXDATA writes enqueue a byte. RXDATA reads dequeue a received byte. STATUS exposes FIFO and transmitter state. CTRL enables TX/RX. BAUDDIV configures the bit period in PCLK cycles.

## UART 8-N-1

UART is asynchronous serial communication. A frame contains one low start bit, eight data bits (least-significant bit first), and one high stop bit. Both ends must use sufficiently close baud rates.

TX shifts the byte onto the TX pin. RX detects the start bit, samples near bit centers and reconstructs the byte. The RX pin is asynchronous to the local clock and should be synchronized before use.

## Baud-rate calculation

If the system clock is f_clk and the divider is N clock cycles per bit:

`baud = f_clk / N`

For a 50 MHz clock and N=434, baud is about 115200. Divider quantization and clock tolerance create baud error; high-speed links may use oversampling and fractional dividers.
