# 4. Choosing routes and proving packets can advance

A router can only choose an output its topology has. It should also choose one whose downstream state and ordering consequences are legal. A short path is useful only if packets can eventually traverse it.

## 4.1 Classify route selection policies

A deterministic policy uses a fixed path for the same source and destination under an unchanging configuration. Oblivious selection may use randomness or a source-selected intermediate, but its decision is not based on present congestion. An adaptive policy consults network state when selecting among legal paths. Separately, a policy is minimal if it always uses a shortest path for the selected metric.

**Check:** If a packet chooses a random row before injecting and does not inspect occupancy, is it adaptive? No. It is oblivious and can be nonminimal.

## 4.2 Prevent resource cycles rather than just loops in paths

For wormhole-style resource retention, make each held channel or VC a vertex. Add an edge A → B if a legal routing transition can wait for B while holding A. An acyclic graph is a sufficient routing-level deadlock argument under the model: a chain of waiting packets cannot cycle, assuming ejection can drain and arbitration makes progress. An apparent cycle in a coarse model may be ruled out by stronger invariants; do not infer reachability just by drawing a graph. Model protocol message dependencies separately.

**Worked example.** Four clockwise channel buffers can hold four packets, each requesting the next buffer. Even if every individual destination is near and every route eventually exits in isolation, none progresses in this state. Route termination does not rule out circular resource wait.

## 4.3 Order the dimensions

In a rectangular mesh, XY routing first fixes the X coordinate, then fixes Y. There is never a Y → X turn, nor a U-turn; progression in each signed dimension is monotonic. Accordingly, the legal channel dependencies admit a rank: all horizontal channels before all vertical ones, and in each direction rank links by progress in that direction. This argument assumes no wraparound. In a torus, a signed dimension itself can form a resource cycle; an additional method, such as dateline-based VC ordering, is needed.

**Worked example.** From (0,2) to (2,0), use east, east, south, south when y increases northward. Changing the tie rule to let any outstanding dimension go first is a real change to the proof, not an implementation detail.

## 4.4 Spread flows without observing queues

Oblivious choices use different paths for pairs or packets to avoid deterministic route overlap and retain relatively simple control. One method chooses an intermediate tile and routes in two phases. Bound the resulting path length, and treat phase changes as part of the deadlock model: even if each phase is individually safe, switching phases on a shared resource class can reintroduce cycles.

For opposite corners (0,0) and (3,3) in a mesh, (3,0) is on a shortest route. For neighbors (0,0) and (1,0), intermediate (3,3) gives distances 6 and 5 instead of one. Use traffic spreading when congestion reduction can pay for extra work, and keep per-flow ordering requirements in view.

## 4.5 Let legal paths react to current conditions

A router can compare downstream credits or output occupancy among allowed ports. A minimal adaptive route must reduce remaining distance at every network hop; that prevents indefinite wandering but does not, by itself, prevent deadlock or starvation. A nonminimal route needs another progress mechanism, such as limits on detours plus eventual service on a safe path. Information delay and repeated greedy choices can move the bottleneck rather than remove it.

**Worked example.** From (1,1) to (3,2), east and north are both minimal in a four-neighbor mesh. If north's next queue is full and east's is not, east can send now, provided the ingress direction and VC class permit the transition. Credits do not legalize a forbidden turn.

### 4.5.1 Preserve useful choices by banning selected turns

A mesh perimeter can form cycles in both rotational directions. A turn model removes enough turns to eliminate channel cycles without forcing a total X-then-Y policy. In west-first routing, complete any westward movement before using another direction. For example, (3,0)→(1,2) must start with two steps west; (1,0)→(3,2) may interleave east and north if other constraints allow it. Validate exact transition rules over the actual graph, including boundary ports and any virtual channels. A proof for a mesh is not automatically a proof for a torus or an irregularly pruned mesh.

## 4.6 Put the route decision in hardware

Router throughput and cycle time depend on where route computation runs and what information is on its critical path. The implementation choices below assume topology information is already correct; none eliminates the need to verify the legal transition set and its liveness consequences.

### 4.6.1 Carry a computed path in the packet

Source routing carries output instructions that intermediate routers consume. A 5-way port encoding needs at least three bits per hop in a fixed-length representation, so a 12-hop route adds 36 bits for those choices alone. It is useful when topology and routes are centrally controlled or fixed; changes may require repopulating cached source routes. Check what happens when the header runs out before ejection.

### 4.6.2 Store next-hop choices at each router

A destination-indexed table works with arbitrary layouts and can configure different routes after faults or during deployment. In a 64-destination, five-port design, a flat deterministic next-hop table needs at least 192 payload bits per router before valid bits, class state, and alternatives. Ensure all routers agree on update sequencing; combining individually safe old and new tables can produce loops or resource cycles during reconfiguration.

### 4.6.3 Turn a coordinate rule into comparators

With XY routing, compare current and destination X. If they differ, encode the sign to choose a horizontal port; otherwise compare Y and choose a vertical port or eject. This uses small local logic and no general routing table. Test equality first and verify that boundary tiles never produce an absent port for an in-range destination. Reject malformed destinations at injection or handle them explicitly.

### 4.6.4 Separate legality from adaptive ranking

Compute a legal candidate mask from coordinates, ingress direction, topology, and VC class. Rank only those candidates by available credits, with a deterministic tie rule or fair arbitration where needed. Revalidate availability at acceptance if route computation is pipelined; two inputs can both see the final free credit. Use simulation to characterize contention and separately check safety and progress invariants.

## 4.7 Find safe paths in a nonrectangular graph

An obstacle or an application-specific fabric can remove a needed XY hop. Routing tables, ordered spanning-tree paths, or up*/down* restrictions can ensure a connected fabric remains reachable. In up*/down*, orient links consistently using a tree depth plus tie-breaking order, and disallow a down-to-up transition. Upward and downward portions are individually acyclic; forbidding reversal of phase removes the circular dependency. Tree paths obey the restriction and preserve reachability, although nonminimal routes and concentration near the root can hurt balance.

**Worked example.** On A–B–C–D with an additional A–D edge, going via the tree may require three hops where one physical hop is possible. Add a shortcut only within a routing discipline that retains the progress proof.

## 4.8 Read routing results with their assumptions

Separate demonstrations of congestion avoidance, legal connectivity, packet-level progress, delivery ordering, and physical implementability. They are different claims. Compare latency under a specified injection load and traffic pattern, and do not treat a bounded simulation run as a deadlock proof.

### 4.8.1 What implementation examples teach

Fixed-coordinate routes offer simple hardware in regular tile arrays. Table or source-driven designs fit pruned layouts but move work into configuration and route validation. Before adopting an example, reproduce its route choices at corners and under same-port contention; the steady-state throughput graph alone will not reveal all control corner cases.

### 4.8.2 Which adaptive techniques to compare

Compare state-aware selection to the same legal path set with a static policy, then vary the set separately. Evaluate uniform traffic alongside hotspots and structured permutation traffic. Include the extra buffer, allocator, and monitoring logic in the hardware comparison; a lower saturation hotspot does not mean lower tail latency on every trace.

**Review.** Why can adding a VC improve progress without increasing wire bandwidth? It can add an independently allocatable buffer class and permit a safe escape ordering. Both classes still share the same physical link, and guaranteeing escape requires correct transitions and eventual service.

**Try it:** [Directed mesh load lab](../start.md#directed-mesh-load-lab).
