# 2. Connect transport to the system protocol

A router can move flits correctly and still fail the system. Define what the endpoint sends, what it must consume while blocked, and what order software or its coherence controller observes.

## 2.1 Coherent shared-memory traffic on a chip

A shared address space does not imply shared physical storage. A home node tracks ownership or sharers, requesters perform misses, and data can arrive from a cache rather than memory. Model these participants and the messages between them rather than one abstract packet per cache miss.

### 2.1.1 Coherence changes the offered traffic matrix

Broadcast snooping can fan one request out to many participants; a directory can target known sharers but uses metadata and may add indirection. For a write affecting three sharers, compare a targeted three-destination invalidation with a broadcast to every other endpoint. Measure the resulting acknowledgments as well; the best answer depends on sharing and placement.

### 2.1.2 Translate protocol guarantees into fabric requirements

Decide which pairs require order, which traffic classes must make independent progress, and how responses will match outstanding transactions. A transaction ID can handle transport reordering without requiring a globally ordered fabric. Conversely, when an ordering assumption is part of a coherence state machine, do not silently switch on an adaptive policy that can violate it.

### 2.1.3 Check dependencies above the routers

A controller waiting to inject a request may refuse a response; the blocked response then prevents another controller from freeing request capacity. Even an acyclic routing dependency graph cannot fix this endpoint cycle. Use physically or virtually independent resources where the protocol needs them and verify that destination drain rules preserve the intended progress.

### 2.1.4 Cache placement redistributes traffic

A private cache closer to a core can reduce network accesses; a striping rule can spread traffic across shared slices or scatter sequential accesses. Compare aggregate misses, remote-data distance and busiest-slice traffic for a candidate mapping. A higher combined hit rate does not ensure less network traffic if the hits moved across the chip.

### 2.1.5 Locate homes and memory controllers with the workload

A few edge controllers create many paths to a small set of exits. Placing local directories near traffic may reduce control latency but cannot create more DRAM bandwidth. Check whether apparent network saturation is really access to an endpoint with limited downstream capacity, and simulate alternate mappings under the same workload.

### 2.1.6 Outstanding misses and transactions occupy different resources

An MSHR records an unfinished miss and may merge requests to the same block. A separate protocol transaction table can track identifiers and expected responses. At one completed miss every four cycles and 40 cycles of average residency, around ten valid slots are needed in steady state even before burst margin. A larger table can reveal network congestion that a smaller table accidentally hid.

## 2.2 Tailor a fabric to a multiprocessor SoC

When accelerators and their dataflows are known, synthesize around their traffic, not a symmetric network assumed for general-purpose cores. Document which links carry guaranteed traffic and which are best-effort; future workload changes are a challenge for a highly tailored topology.

### 2.2.1 Characterize the applications first

Extract concurrent source–destination streams, burst size, peak rate and service constraints. A display fetch and a bulk DMA can have equal average bandwidth yet different deadline needs. Include the mode where both start together, or your architecture may fit each trace individually and fail when they overlap.

### 2.2.2 Turn constraints into measurable targets

Specify capacity, latency class, quality-of-service needs, area, floorplanning and clock-domain boundaries. A throughput target without burst and deadline information does not determine storage. Specify acceptable behavior on backpressure and when a high-priority stream is absent; an overspecified contract can force wasteful isolation.

### 2.2.3 Explore topology, routing and sizing together

Map endpoints and candidate links, route each flow, then estimate directed loads and physical costs. Change the allocation or topology when busy edges exceed capacity. Validate solutions under traces or stronger guarantees rather than trusting average loads. A hotspot might justify a dedicated path rather than wider channels everywhere.

### 2.2.4 Interface standards do not define the internal network

Adapters translate address, data, response and transaction-order semantics into packets. Document which original operations are atomic at the far side and which can be reordered or split. Standardized endpoints make integration easier, but correctness needs explicit guarantees end to end.

## 2.3 Use case studies to test assumptions

When comparing systems, write down cache organization, endpoint protocol and offered workload before attributing a result to the fabric. Otherwise the traffic changed along with the network.

### 2.3.1 Read a system example at transaction granularity

Trace one load miss from requester to home to data source and back. Label allocations that must remain live until the last message arrives. Then separately count network injection and serialization: knowing how many network messages exist is not the same as knowing how many can be in flight.

### 2.3.2 Separate historical technique from today's design choice

Read surveys for the synthesis and traffic assumptions behind designs. A tool optimized for a fixed application graph may have little to say about noisy cache-coherence traffic. Conversely, a general-purpose mesh topology may overprovision a fixed accelerator pipeline.

**Review.** If all routers use provably acyclic deterministic paths, can a coherence response still be blocked indefinitely? **Answer:** Yes. An endpoint waiting for another request resource can close a dependency cycle above the routing layer. Test accepted responses under exhausted request capacity, not just isolated paths.
