# 03 — Common engineering bugs and how to discuss them

## FIFO overflow / underflow

Cause: writing while full or reading while empty. Protect operations with full/empty flags, define whether rejected requests are ignored or reported, and test boundary conditions. Check simultaneous read/write behavior and pointer wraparound.

## UART framing errors

Cause: wrong baud divider, clock mismatch, sampling away from bit centers, noise or incorrect stop-bit polarity. Inspect RX waveform and sample points; verify the divider calculation and start-bit qualification.

## Metastability / CDC

An asynchronous input may violate setup/hold requirements at a destination flip-flop. A two-flop synchronizer reduces the probability that metastability propagates. It does not make the first stage impossible to metastabilize. Multi-bit buses need a coherent CDC scheme such as handshake or asynchronous FIFO.

## FSM stuck in an unexpected state

Inspect reset assertion/release, transition conditions, enables and illegal-state recovery. Use a default branch and assertions. Ensure all state bits are reset and all transitions are reachable.

## Simulation passes but FPGA fails

Functional simulation may omit timing, CDC, reset-release, pin constraints, clock constraints, electrical behavior and untested input sequences. Review timing reports, CDC reports, constraints, IO standards and on-board signal integrity.

## Timing not met

Find the worst negative-slack path. Determine whether it is register-to-register, input-to-register or register-to-output. Reduce logic depth, pipeline where latency permits, improve fanout, use appropriate constraints and check clock definitions. Do not "fix" timing by blindly changing RTL without understanding the path.

## APB read/write bug

Check Setup/Access phase sequencing, stable address/control signals, PREADY handshake and whether side effects occur exactly once at the completing access edge. Avoid triggering a write throughout multiple cycles of an extended Access phase unless gated by the handshake completion.

## Reset issues

Asynchronous assertion can quickly force known state; asynchronous deassertion can violate recovery/removal timing. A common system approach is asynchronous assertion with synchronized deassertion per clock domain. Reset strategy must be consistent across interacting logic.
