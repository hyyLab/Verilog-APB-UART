# 01 — Digital logic foundations

## Combinational logic

A combinational circuit's logical output is a function of its current inputs. Typical structures include gates, decoders, multiplexers, comparators and adders. In this project, APB address decoding and read-data selection are combinational.

A combinational process must assign every output on every possible path. Missing assignments can infer a latch because the hardware must retain the previous value when no assignment occurs.

## Sequential logic

Sequential logic stores state. Flip-flops update in response to a clock edge; registers are commonly built from flip-flops. Counters, FIFO pointers and FSM state registers are sequential logic.

A typical asynchronous active-low reset template is:

```verilog
always @(posedge clk or negedge rst_n) begin
  if (!rst_n) q <= 1'b0;
  else        q <= d;
end
```

The nonblocking assignment schedules updates together at the end of the current simulation time step, which models edge-triggered registers more predictably than blocking assignments.

## FSM

An FSM has state storage, next-state logic and output logic. UART TX uses IDLE, START, DATA and STOP states. The state register is sequential; transition conditions and output selection are combinational or clocked depending on coding style.

Moore outputs depend only on current state; Mealy outputs depend on current state and inputs. Binary encoding uses fewer state bits; one-hot encoding uses one bit per state and may simplify decode logic at the cost of more flip-flops.

## Timing vocabulary

- Setup time: input must be stable for a minimum interval before the active clock edge.
- Hold time: input must remain stable for a minimum interval after the active edge.
- Clock-to-Q: delay from clock edge to flip-flop output change.
- Critical path: path with the smallest timing slack.
- Glitch: transient output pulse caused by unequal propagation delays through logic.

## RTL coding checklist

- Use nonblocking assignments for clocked state.
- Use complete assignments in combinational blocks.
- Define reset behavior for all state-holding elements.
- Size constants and signals deliberately.
- Avoid multiple procedural drivers for one variable.
- Review inferred latches, clock enables and reset style after synthesis.
