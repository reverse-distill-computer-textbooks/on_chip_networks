# 7. Power, resilience, and the distance from an ideal fabric

Choose an interconnect by asking how much useful traffic it delivers within a latency, energy, area, and correctness budget. A fast empty network can still be a poor choice if it saturates under a real workload. The first edition's research outlook dates to 2009; treat its example technologies as historical evidence, not current process specifications. All numbers below are independent teaching examples.

## 7.1 Compare against a reference before tuning

Separate physical travel and serialization from delays introduced by sharing. An unattainable reference can identify what an optimized fabric is paying for, while a measured baseline tells you whether a proposed replacement is practical. Use both. Comparing only against an ideal gives no way to tell whether a change earns its extra area or control complexity over a buildable design.

### 7.1.1 What the ideal fabric leaves out

For a thought experiment give every communicating pair its own direct channel, without competing flows or router work; wire transit and serialization still remain. If the flight time from launch to arrival is 2 ns and a two-flit packet takes 1 ns to launch each flit, the full packet arrives 4 ns after launch begins under this timing convention. This is a reference, not permission to ignore endpoint limitations in an actual chip. Even a 64-endpoint fully directed fabric would require 64 × 63 = 4,032 directed pair connections before assigning wire width or accounting for layer area. Use the experiment to ask how much latency comes from sharing, not as an implementation estimate.

### 7.1.2 What a competitive design must pay for

An implementable shared fabric adds router pipeline work, wire stages, serialization, and possibly waits for downstream credits or a free output. Account for stages without counting the same cycle as both pipe latency and waiting. For example, two extra router cycles at a common 1 GHz clock take 2 ns. A path with 5 ns of transit plus serialization, 2 ns of added pipeline work and 4 ns of measured contention takes 11 ns. Assess energy the same way: forwarding consumes link energy plus activity in buffers, decisions, and switches. Use placed link distances, advertised widths, explicit buffer limits, and an allocation policy when constructing a fair baseline.

### 7.1.3 Read the delay and throughput curves together

At low injection, a router's empty-path pipeline dominates. Past the saturation knee, throughput stops following input offers, but the latency of packets that do get in can rise sharply. For a notional link that retires one flit per cycle, two sources each sustaining 0.6 flits per cycle through that link offer 1.2 in total. The excess must accumulate upstream or be throttled or dropped; an unconstrained queue cannot remain bounded. Plot latency against *accepted* traffic and report offered traffic and any censoring as well. For energy comparison, normalize to delivered bits or whole transactions and report idle power separately if burstiness matters. A bypass that helps at low load does not necessarily move the saturation knee.

## 7.2 Three ways to narrow the gap

Take a bottleneck-first approach. Distinguish unnecessary local switching, poorly placed long-haul wires, and lost service under faults. A fix for one may harm another: removing buffering cuts storage energy but can expose credit turnaround and increase stalls.

### 7.2.1 Spend energy where traffic needs it

Measure where the energy per delivered flit goes. If a packet incurs 3 pJ in each of four routers and 5 pJ total in wires, that component estimate is 17 pJ per packet. Halving only router energy lowers the estimate to 11 pJ, not 8.5 pJ. Clock gating can cut activity during idle periods; lower swing can cut wire transition energy; local data placement can eliminate entire hops. Consider storage sharing or bypass only after you know the effect on latency under contention and on lossless backpressure. Don't confuse lower energy per packet with lower instantaneous power when the change also raises utilization.

### 7.2.2 When another link technology is worth testing

A long electrical link may need repeaters or retiming; alternatives include lower-swing electrical signaling, vertical paths through stacked tiers, or optical transport. Compare whole paths, not isolated wire components. Optical candidates can owe energy and delay to conversion, bias or tuning, and have integration and layout constraints; stacked links have packaging, yield, and thermal constraints. For a simple break-even example let an alternative spend 8 pJ on fixed endpoints but save 2 pJ per mm relative to the baseline, with no other differences. It breaks even at 4 mm; a 1 mm local link loses, a 6 mm trunk wins on this one metric only. Use quantitative technology comparisons after area, latency, and sustained traffic are constrained.

### 7.2.3 Make recoverability part of the contract

Separate short-lived corruptions from lasting unavailability. Link error detection and retry can cover some transient damage; loss of a link may require rerouting or spare capacity. A retry protocol needs a definition of acknowledgment, retained state, and duplicate handling; sending again by itself does not establish exactly-once delivery to the endpoint. Exercise reconfiguration with multiple packets in flight. A detour that restores reachability can introduce a channel dependency cycle, so prove progress again under the new mode and stated fairness assumptions. In a toy four-router square, removing one edge changes that pair's shortest path from one hop to three, even though connectivity survives. Measure degraded bandwidth as well as fault coverage.

## 7.3 Pick the model that can answer the question

Use an analytical bound to reject impossible resource budgets, a standalone cycle model to compare link and allocator policy rapidly, and a full-system model when congestion feeds back into instruction progress, misses, or request generation. The 2009 chapter places integrated interconnect models such as Garnet in that full-system context. RTL can settle cycle semantics and supply switching traces, but a short RTL simulation is not a full architectural workload or physical sign-off. Run a tiny shared trace in both the fast model and the detailed model: if they disagree about when a credit returns, align the release/consume cycle rules before comparing performance.

## 7.4 Choose traffic that can disprove your claim

Uniform traffic is useful for testing balance, a hotspot stresses a destination, and directed mappings test route conflicts. Replayed application traces add locality and burst structure but can freeze the response of request generation to variable network latency. Task graphs express required communication for a mapped design; a graph without timing may hide bursts or phases. Use multiple modes: a sweep with fixed seed and flit/packet length, a replay with recorded endpoint and timing assumptions, and a closed-loop run if the claim concerns workload speed. For a 16-tile example, use the same aggregate offered traffic first with destinations spread across all tiles and then concentrated at one tile to distinguish link capacity from ejection capacity.

## 7.5 Locate the evidence for the design question

The chapter's conference survey is a map of disciplines: architecture venues such as ISCA or MICRO for system payoff; interconnect venues such as NOCS for routing and flow control; CAD or circuits venues for implementation evidence. An architectural simulation can motivate a router change, while physical measurements show whether wires and clocks support it. When choosing an implementation, follow the work across those boundaries rather than trusting a single reported flits-per-cycle number independent of voltage, area, or workloads.

## 7.6 Follow a result back to its assumptions

Read a paper by extracting the generation and admission rules for traffic, the metric and sampling interval, the configured topology and endpoints, and what was measured or modeled. For a saturation claim, reproduce the workload and see whether the result survives a different hotspot or buffer depth; for energy, track process and accounting boundaries. Use the [first-edition source record](https://doi.org/10.2200/S00209ED1V01Y200907CAC008) for the historical context and its primary bibliography. The [Springer first-edition reissue](https://link.springer.com/book/10.1007/978-3-031-01725-4) is not the expanded 2017 edition.

### Check your understanding

- **The mean latency in an empty 2 GHz fabric is 4 cycles. A new pipe has 3 cycles at 1 GHz. Is the new design faster?** Not here: 2 ns versus 3 ns. Under load, compare delivered throughput and latency across a sweep rather than extrapolating.
- **A replay sustains more traffic with extra credits, but a full-system run has unchanged throughput. Contradiction?** No. The replay demonstrates the network was otherwise credit-limited at that demand; the system could be limited by request generation, a controller, or another resource.
- **A faulty link can be bypassed and every surviving destination is reachable. Is delivery guaranteed?** No. Connectivity says there is a path, not that concurrent packets can acquire its resources or preserve endpoint ordering. Verify route dependence, protocol assumptions, and progress under the fault mode.
