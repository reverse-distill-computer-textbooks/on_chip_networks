# 6. Inside a router: buffers, matching, and timing

A reliable router decides in each cycle which flits move, which resources become reserved, and which state updates represent real movement. Evaluate cycle time, pipeline latency, accepted throughput under a defined workload, and power/area separately. Reducing cycle count can make physical latency worse if the result clocks substantially slower.

## 6.1 Follow one packet through a VC router

Input queues retain waiting flits. Route logic chooses legal outputs; VC allocation reserves downstream queue ownership; switch allocation assigns the current crossbar transfer; the datapath then moves the flit. A header can own a downstream VC while waiting for a switch grant or credit. Body flits inherit routing/VC state but still compete for physical traversal. The tail releases packet ownership only when the design's transfer semantics say it has actually passed the relevant boundary. The release of an upstream input buffer and the freeing of a downstream VC are distinct events.

## 6.2 Put stage boundaries where they pay for themselves

A baseline conceptual schedule is buffer write, route computation, VC allocation, switch allocation, switch traversal and link traversal. Designs can combine or split these phases. Separate stages when the longer combinational path misses frequency; combine when head latency is critical and the added logic still closes timing. Compare nanoseconds: a four-cycle route at 2 GHz takes 2 ns, faster than three cycles at 1 GHz.

### 6.2.1 Define what a stage may commit

At each stage, identify inputs, state ownership and results carried forward. For example, latch a tentative output and requested VC for a header, then activate the reservation only on a valid, accepted allocation. An empty input must not look like a head flit, and a blocked tail must not clear the VC. Good assertions include: no dequeue without a valid entry; a credit is consumed only on a launch or deliberate prior reservation, never twice; a stalled stage preserves the relevant state.

### 6.2.2 Shorten the head's dependency chain

Lookahead routing computes a future routing decision before the packet reaches that router. Speculative switch allocation asks for a crossbar slot before confirming VC allocation. If the VC request loses, cancel the uncommitted traversal; prioritize already eligible traffic so an invalid speculation cannot steal useful service merely by winning arbitration. Bypass may skip an idle queue, but must respect ordering and credit rules when a buffered flit is also eligible. Compare uncontended gains with the failure rate and wasted opportunities under contention.

## 6.3 Map logical queues onto physical memory

With five ports, four VCs per port and four 128-bit flits per VC, fixed storage contains 10,240 data bits before tags, valid state and pointers. Static partitioning makes eligibility and capacity precise but stranded space may hurt hot VCs. Pooling across VCs improves utilization, at the cost of allocation bookkeeping and conflict handling. Protect any minimum capacity promised to a progress class; otherwise, a pooled allocator can defeat policy even if the routing graph is sound.

## 6.4 The switch carries the matching

In a conventional input/output-limited crossbar, a cycle's accepted requests form a matching: each input and each output contributes at most one flit. If ports A and B both request East and C requests North, East must choose, but North need not wait. The datapath should operate on one version of the accepted grant set, not partially on last cycle's grant and partially on the newly computed one.

### 6.4.1 Pick a circuit style for the port count and wire width

A mux-based output chooses among input flit buses; crosspoint or structured fabrics realize the same abstract selection with different data and control wiring. A five-output, 128-bit mux design has 640 output data bit positions, each potentially selecting among five inputs. Bits within a single output share its input selection; the five outputs can use different selections. The arbiter prevents conflicting selections when an input can supply only one transfer. Use actual synthesis and floorplan data to compare select fanout and wiring.

### 6.4.2 Transfer more internally than the edge can deliver

A speedup of two means the internal fabric can make two transfers through a port of the relevant side per external cycle, by time slots or extra datapaths. It can reduce conflicts or feed an output buffer, but not sustain delivery of two flits per cycle to a one-flit-per-cycle link. Without output space, extra routing opportunities may only move the bottleneck. Validate arbitration, buffer write ports, bit width/timing and service guarantees before claiming a throughput improvement.

### 6.4.3 Divide the crossbar to reduce the expensive part

A wide flit can traverse matched narrower slices, or traffic can use physically partitioned planes. If 128 data bits are split across two 64-bit slices and sent together, both must obey the same accepted connection; independent grants could combine halves of different flits. Narrow slices can save wiring or activity, but total flit latency increases if that same flit is serialized across cycles. Model each choice's bandwidth and routing constraints before comparing area.

## 6.5 Decide who gets a request, and when to remember it

An arbiter selects a winner for one resource; an allocator coordinates requests for multiple resources, often across both inputs and outputs. Correctness asks whether a grant exists only where requested and the results can coexist; policy asks about throughput, fairness and age. Inspect persistent contention and workload transitions, not only independent random requests.

### 6.5.1 Advance the round-robin pointer only on accepted service

Starting just after the last serviced requester, choose the first eligible request in cyclic order. If A, B and C are continuously eligible and the output accepts every cycle, each should win once per three accepted transfers. If transfer stalls, advancing anyway can create unfair phase locking in a design where backpressure recurs predictably. Hold the pointer, or define and verify a different service contract explicitly.

### 6.5.2 Store relative priority in a matrix

A matrix arbiter stores pairwise priority between requesters. A requester wins if no other active request outranks it; after service, demoting it below all others gives others a turn. For four contenders there are six unordered comparisons to encode, and their reset state must define a valid ordering. It trades a distributed state update and roughly quadratic state growth for combinational comparisons that may map well for modest fan-in.

### 6.5.3 Match in two passes when timing is tight

A separable input-first allocation picks one output request per input, then resolves contenders for each output. Suppose A requests East or North, and B only East. If both choose East in pass one, a single winner can emerge even though A→North and B→East could both run. Use the cheaper structure when typical request matrices rarely exhibit this collision; test whether another arbitration iteration improves useful throughput enough to justify timing cost.

### 6.5.4 Sweep non-conflicting cells across the grid

A wavefront allocator traverses request cells in a wave-like partial order so that each accepted cell masks its row and column for later cells. It can return a maximal matching, meaning no still-unused pair can be added, which is not necessarily a maximum-cardinality matching. For the A/B example, visiting A→East first can give only one match; visiting B→East first permits A→North. Rotate starting priority and test patterns that stress propagation across the grid.

### 6.5.5 Make VC and switch claims agree

VC allocation picks which downstream queue receives a packet, while switch allocation picks which flit may cross now. A straightforward organization commits ownership first, then lets eligible flits request the datapath. A speculative organization overlaps the two but checks that the final VC result, credit state and switch grant all agree before accepting a transfer. Shared-output constraints must include which input can read how many flits per cycle, not just which VCs have data.

## 6.6 Check the design against the physical implementation

Routing and allocation control are wide fanout networks, not free wires. The queue consumes storage and access time even where the source model treats it as a single cycle. Trace the two interactions that often close last: select/mux traversal on the forward path and credit visibility after the consuming edge on the reverse path.

### 6.6.1 Place the ports where wires can reach

Placing input buffers close to their incoming ports can shorten wide data wires but stretch their pointers and requests across the switch. Compare a central switch with distributed driver placement; check timing at the far ports and data/control alignment after inserted registers. Clock frequency target and die constraints can change the best router architecture without changing the abstract topology.

### 6.6.2 Choose a storage implementation for depth and ports

Flip-flop arrays simplify shallow independent queues and enable direct reads, but large depth may be expensive. A compiled SRAM saves area for a deeper array but adds macro latency, port limits and banking constraints. A memory that cannot read one flit while writing another at the same address needs an explicit bypass or stall policy. Check empty-to-nonempty, simultaneous enqueue/dequeue, and reset conditions; then redo the flow-control round-trip budget for the chosen implementation.

## 6.7 Compare the implementation, not just the block diagram

Use the first-edition cases to practice associating an architectural feature with a measurable outcome. Normalize the technology, load, packet size and time units before interpreting a cross-chip performance comparison.

### 6.7.1 What the historical cases illustrate

The Cell fabric uses ring segments with bus-like arbitration rather than an ordinary mesh of VC crossbars. The TeraFLOPS router case illustrates the opposite trade: more pipeline boundaries can support high frequency without necessarily increasing delay in nanoseconds. Use these cases to separate transfer protocol from topology drawings, and cycles from time. The lessons are portable even though the physical numbers are not.

### 6.7.2 Evaluate improvements with an implementation-aware baseline

The 2009 survey makes router pipelines, switch structure and buffering visible as opportunities to reduce cost. Compare an optimization against the same carrier width and traffic before attributing gains to its allocator. An accepted-throughput increase in a cycle simulator does not prove a speedup after a longer critical path, and an RTL test passing a finite trace does not prove starvation freedom.

**Self-check:** Why can a valid VC reservation coexist with a stalled flit? The downstream VC belongs to its packet, but buffer slots or switch service can still be unavailable. Why is a crossbar gain useful only after measuring end-to-end? A slower link, endpoint stalls, or reduced clock frequency can hide that gain.
