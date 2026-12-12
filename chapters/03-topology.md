# 3. Choosing an on-chip interconnect topology

The topology is the graph of routers, wires, and endpoints. Routing is what you let users of that graph do. Compare candidates on the mapped traffic and the physical floorplan, not on the graph alone.

## 3.1 Compare graphs and capacity cuts

Degree predicts router port demand; network diameter is the largest **shortest** path over node pairs; mean path length depends on how source–destination pairs are weighted. A bisection separates equal-size endpoint sets. Its minimum crossing capacity gives an upper bound on sustained traffic across that separation, not a performance forecast. Specify whether capacity is per direction or summed, and whether endpoints and router attachment ports are included.

**Worked example.** In a 4 × 4 bidirectional nearest-neighbor mesh, one middle cut crosses four links. At 32 bits per cycle each way, aggregate traffic from left to right is at most 128 bits/cycle. If eight left endpoints each offer 20 bits/cycle exclusively to right endpoints, this workload overloads the cut even with perfect routing. Distributing the endpoints differently could fix the problem without increasing link width.

## 3.2 Rings, rectangular grids, and wraparound links

Each router in a direct topology normally attaches an endpoint or endpoint group. A bidirectional ring has small network degree but paths grow with the ring size. A mesh trades more ports for more spatial concurrency and regular nearest-neighbor wiring. A torus adds wraparound connections, reducing graph distance and increasing crossing capacity, but a logical wraparound might span the die if physical nodes are laid out in numerical order.

**Worked example.** In a four-node row, moving from coordinate 0 to 3 takes three mesh hops but takes one hop on the four-node wraparound ring. Timing could reverse the nominal advantage if that single long wire needs more pipeline stages than the short path. Use folded placements or compare lengths after placement rather than assuming one hop equals one cycle.

## 3.3 Staged butterflies, Clos fabrics, and fat trees

An indirect fabric includes forwarding switches that do not themselves host endpoints. A baseline butterfly offers a structured stage-by-stage route, but different input–output pairs can need the same internal link. A Clos uses parallel middle switches, creating path choices; its blocking property depends on the dimensions and whether established routes may be rearranged. For a symmetric three-stage Clos with n inputs per ingress switch, at least 2n−1 middle switches make it strictly nonblocking in the circuit-switch model. Precisely n middle switches suffice for rearrangeable unicast connections in that model; this is not a guarantee for arbitrary packet queues.

A fat tree increases aggregate capacity toward the root instead of forcing all upper-level traffic through equally narrow uplinks. For four leaf groups each capable of sending 2 flits/cycle externally, a branch covering two groups may need 4 flits/cycle upward to sustain their simultaneous remote traffic. Size to the promised traffic pattern rather than simply doubling every link.

## 3.4 Design around a heterogeneous workload

An accelerator SoC may repeatedly connect a few functions, rather than run arbitrary symmetric all-to-all traffic. Model demand as directed traffic edges, include service targets, and keep uncommon control or error paths reachable. A dedicated streaming wire can remove switch crossings; it also sacrifices reuse for workloads that need connectivity different from the assumed graph.

### 3.4.1 Partition a switch or combine neighboring routers

Partitioning starts with a single high-radix switch and converts some local paths into interswitch traffic. Merging begins with smaller routers and trades fewer switches and links for greater radix, possible timing regressions, and changed contention. Compare both with identical flow restrictions.

For A and B exchanging 10 units/cycle each way, C and D doing likewise, and only B sending 2 units/cycle to C, partitions AB and CD place just 2 units/cycle on the new crossing. Partitions AC and BD put all the high-rate exchanges on it. The raw router count alone cannot distinguish these choices.

### 3.4.2 Turn an application demand graph into a candidate fabric

For each trial router count, cluster strongly communicating endpoints under placement and port-size constraints. Route required flows under a stated deadlock discipline, sum their rates by link, and choose width and clock with headroom for bursts and arbitration. Backtrack when the selected frequencies or required buffers no longer meet the physical or latency budget.

If three routed streams send 6, 6, and 4 Gb/s to the same link, a 16-bit interface at 0.8 GHz has at most 12.8 Gb/s of raw capacity. The candidate is infeasible even before overhead. Try another path, increase width, or change the clustering.

## 3.5 Lay the graph onto the die

A router connection is also a physical wire: track demand, repeaters, registers, and clocking all matter. Long links may require additional stages and credits to fill their pipeline. Attach endpoints near neighboring routers unless a strong traffic or placement reason outweighs moving the data.

Separate route length in graph hops from length in micrometers and time in cycles. For example, two paths of two hops can differ by several cycles if one crosses a wide memory macro and needs extra stages. An appealing graph sketch does not overcome the actual routing obstructions on the floorplan.

## 3.6 Share a router across endpoints

A concentrator attaches multiple terminals to one router. This can reduce long links and transit routers, but concentrates injection and ejection. Two 16-bit/cycle sources on a single 16-bit/cycle injection port can each sustain 8 bits/cycle under fair, simultaneous full-load service, not 16. An arbiter guarantees allocation policy, not extra capacity. Favor concentration for localized or weakly correlated traffic; test aligned bursts before setting buffer depth.

## 3.7 Relate abstract scores to implementation cost

More radix can reduce hop count while increasing crossbar wiring, allocator fan-in, and cycle time. A radix-8 full crossbar has four times as many logical pairings as radix 4, but this count alone is not an exact area or power model. Account for flit width, buffer banks, wire layers, and frequency. For comparisons, keep the endpoint injection budget, feature set, and performance target fixed.

**Check:** Can a higher-bisection topology be slower at low load? Yes. Bisection caps cross-cut throughput, whereas zero-load latency depends on path traversal and serialization.

## 3.8 Read topology studies as controlled comparisons

This chapter's historical references are design evidence, not measurements at today's process nodes. Ask which topology, routing policy, offered load, process, and physical layout were actually evaluated. Do not read an improvement to one hot traffic pattern as a dominance result over every workload.

### 3.8.1 What deployed and prototype layouts reveal

A ring-like fabric is easy to trace around a line of attached blocks but can saturate at a shared link. A tiled mesh can put most links between nearby tiles, while floorplan exclusions and nonuniform memory traffic can still create bottlenecks. Reproduce a paper's path counts and hottest links before using its particular implementation to size a new design.

### 3.8.2 What topology research changes

Keep contrasts orthogonal: a workload-specialized synthesis method changes the graph and endpoint mapping, a high-radix proposal changes the switch and its wiring cost, and a folded arrangement changes which logical neighbors are physically close. Measure per-link load and per-flow tail latency after changing one lever at a time.

**Review.** On the same mesh, doubling every link width doubles the raw balanced-cut capacity, but need not double application throughput. A fixed-width injection port or a single busy memory controller can remain the bottleneck.
