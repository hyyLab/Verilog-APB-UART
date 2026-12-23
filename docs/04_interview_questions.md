# 04 — Interview questions and concise answer cues

1. **Combinational vs sequential logic?** Combinational outputs depend on current inputs; sequential logic stores state and updates according to a clock or event.
2. **What is an FSM?** State register plus transition and output logic; used to control multi-cycle behavior such as UART framing.
3. **Blocking vs nonblocking?** Blocking updates immediately within a procedural sequence; nonblocking schedules updates, making it the normal choice for edge-triggered registers.
4. **Why can a latch be inferred?** A combinational process fails to assign a signal on every path, so the previous value must be retained.
5. **What is APB?** A simple AMBA peripheral bus using Setup and Access phases, with PREADY extending Access when needed.
6. **What is FIFO?** First-in-first-out storage used to decouple producer and consumer rates.
7. **How are FIFO full/empty detected?** Compare read/write pointers with wrap information, or use occupancy count; implementation depends on synchronous/asynchronous architecture.
8. **What is metastability?** A flip-flop may temporarily fail to resolve after setup/hold violation; synchronizers reduce propagation probability.
9. **Why synchronize UART RX?** The serial input is asynchronous to the local clock.
10. **What is setup/hold time?** Input stability requirements around a capturing clock edge.
11. **Why can simulation pass while hardware fails?** Simulation does not automatically prove timing closure, CDC correctness, reset robustness or physical constraints.
12. **What is synthesis?** Mapping RTL behavior into a gate-level or device-resource representation.
13. **What is STA?** Static timing analysis checks timing paths against clock and IO constraints without relying on input test vectors.
14. **MCU vs SoC?** MCU is typically a processor-plus-memory-plus-control-peripherals integration; SoC is a broad system integration concept, and MCU can be considered a type of SoC.
15. **How do you debug a UART mismatch?** Check clock/divider, frame format, bit order, start-center alignment, sample points, synchronizer and waveform.

When answering, explain the principle, point to the relevant module, then describe one failure mode and its verification method.
