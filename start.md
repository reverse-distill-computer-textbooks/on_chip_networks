# Start here

A faster link does not automatically make a faster chip. A cache protocol can generate more control traffic than expected, a routing rule can concentrate load on one edge, and a router can have free bandwidth but no buffers or credits where they are needed.

## One path, three design questions

![Example deterministic X-then-Y path across a 3-by-3 mesh](images/xy-mesh.svg)

1. **Topology:** Which wires are available, and what will they cost to place? See [Chapter 3](chapters/03-topology.md).
2. **Routing:** Which eligible path does a header take? See [Chapter 4](chapters/04-routing.md).
3. **Flow control:** When may that header or its next flit advance? See [Chapters 5](chapters/05-flow-control.md) and [6](chapters/06-router-microarchitecture.md).

The protocol's own dependency graph is a separate check. A deadlock-free routing rule does not guarantee a cache controller will always accept the response that allows another message to retire.

## Directed mesh load lab

Run [Python](examples/python/mesh.py) or [Rust](examples/rust/mesh.rs); inspect the [independent cut and Manhattan-distance tests](tests/test_mesh.py). In the 4×4 examples, transpose traffic produces 40 hop-transfers and peak directed-link load 3. Sending one unit from every tile to a corner produces 48 hop-transfers and peak load 12. Count each direction independently; averaging load over links can hide the busy edge. These are trace totals, not measured throughput or latency.

**Try it:** Change the gathering coordinate, then predict which links lose load and which gain it before you rerun the model. Explain why two workloads can have similar total hop-work but very different bottlenecks.

## Credit link lab

Open the [SystemVerilog module](examples/systemverilog/credit_link.sv) and [testbench](examples/systemverilog/tb_credit_link.sv). The send edge reserves a receiver slot, forward data arrives at the next edge, and a pop's credit is visible to the transmitter after one return edge. A zero-credit source does not bypass that return. The source holds offered valid/data during stalls. The testbench spans depths 1–3 and drains every trace to check end-to-end order.

**Try it:** With an always-ready receiver, draw the first four accepted and returned events for depth 1. Then increase depth and ask which bubbles remain. Do not attribute any observed bubble to routing: this example has only one physical channel.

## What to report

For a performance claim, report the workload, traffic mix, offered rate, delivered rate, physical link width, queue depth and measurement window. Separate the distributions of latency below saturation from sustained goodput near saturation. Hardware area, power and clock frequency require implementation evidence; neither lab produces those estimates.
