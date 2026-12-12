# 5. Moving traffic without overflowing the next router

A route says where a packet may go. Flow control says whether it may advance **now**, how much space it reserves, and when that space becomes reusable. Keep three resources distinct: buffer slots, a virtual-channel reservation, and physical link time. Free space alone does not grant a link, and an idle link alone does not guarantee free space.

## 5.1 Four useful units of transfer

A **message** is a transaction-level exchange, such as a cache-line response. A **packet** is a routed subdivision, a **flit** is an indivisible unit for the chosen flow-control contract, and a **phit** is what the wires carry in one physical transfer. Their sizes need not coincide: a 128-bit flit on a 32-bit link takes four phits. With a header flit and four payload flits, that packet needs 20 transfers on that link, even before contention. Count storage in flits, serialization in transfers, and transaction efficiency in useful payload bytes.

## 5.2 When a whole message is the unit of admission

Allocating resources for an entire message simplifies guarantees; no partially admitted message needs to compete later for a capacity that its completion depends on. The downside is a large reservation blocking others while parts of it sit idle. For example, dedicating eight slots to a message whose producer supplies one item every other cycle is unattractive for bursty unrelated flows. Use coarse admission when the messaging contract values isolation or completion-time predictability more than peak utilization.

### 5.2.1 Reserve a path before sending

Circuit switching sets up a path and holds the associated resources through transmission. A 12-cycle setup followed by a contiguous 48-cycle transfer consumes 60 cycles if teardown is off the critical path; the same 12-cycle setup for a four-cycle payload gives 16 cycles total, with 75% spent on setup. Use circuits for long or regular flows when setup can be amortized; use statistical sharing for short bursts. Multi-hop setup itself needs safe acquisition or rollback rules: the data phase being contention-free does not make setup deadlock-free.

## 5.3 Allocating storage one packet at a time

Packet-level methods make a complete packet the storage admission unit, even if the wire transports it as multiple phits. This makes allocation simple but admission depends on packet size or on its maximum. Compare the cost of provisioning a whole-packet slot per incoming port against the traffic that actually uses it.

### 5.3.1 Receive everything before forwarding

A store-and-forward router cannot begin its next transmission until the complete packet arrives. Ignoring header processing and propagation, a five-flit packet over three links each carrying one flit per cycle takes 15 link cycles along its path. Other packets can use disjoint links at the same time. This approach is useful where full-frame validation is required before forwarding or holding a packet is inexpensive.

### 5.3.2 Forward before the tail arrives

Virtual cut-through starts forwarding the head promptly when the next hop can accept it, but still provides for buffering the **whole packet** where it blocks. With immediate next-cycle forwarding in the previous three-link example, the ideal isolated transfer finishes in seven cycles, not 15. The no-contention latency can therefore resemble wormhole, but the footprint of a blocked packet differs. Prefer this when cheap full-packet storage is available and localizing blocked packets matters.

## 5.4 Advancing in small units

Flit-based allocation asks for room for the next flit, not the complete packet. The head usually makes route and reservation decisions; subsequent flits follow established state, while the tail marks release. This lowers the minimum physical buffering, but it forces routers to track partially forwarded messages and preserve flow-control state across bubbles. Separate the lifetime of a reservation from the lifetime of individual buffer slots when implementing it.

### 5.4.1 Wormhole: a blocked head can stall many links

With wormhole switching, one packet can occupy slots along several routers simultaneously. Suppose six flits are spread across three routers with two slots apiece and the head is blocked at the last router. Earlier flits cannot slide forward if the downstream slots remain full; pressure travels toward the source. Use wormhole for inexpensive shallow buffers, but measure the congestion footprint and account for held resources in the dependency analysis. Do not assume a blocked packet occupies only its head router.

## 5.5 Share a wire without sharing every queue

A virtual channel (VC) provides logically separate queues and ownership state on the same physical link. A flit waiting at the head of VC 0 need not prevent VC 1 from requesting an otherwise usable output. If both target a single one-flit-per-cycle link, they still split that capacity: two VCs do not double link bandwidth. In a design with shared SRAM, guarantee enough independent storage or allocation policy for each promised class; independent queue head pointers alone cannot protect an escape class that is unable to claim a slot.

## 5.6 Avoid circular waits in the actual resource graph

Draw an edge from a resource held by a blocked packet to the next one it may request. In a four-node, one-way ring, four packets can each hold one buffer and wait on the buffer immediately ahead; all wires can be idle while nothing progresses. An acyclic ordering of the permitted resource dependencies is a useful sufficient argument under the assumed progress and ejection conditions. Analyze protocol dependencies as well as physical channels; responses that close an outstanding request may need independent ejection and buffering.

### 5.6.1 Keep an independent route to progress

An escape subset can provide an acyclic route to each destination while less constrained VCs offer adaptive alternatives. When relying on this construction, verify fallback reachability and enforce the transition rules of the proof. A conservative policy allows adaptive-to-escape transitions but never returns to a potentially cyclic adaptive pool after entry. The escape path must eventually be serviced and its sink must accept traffic; reserving a special VC label without eligible capacity or fair access is not a liveness proof.

## 5.7 Tell upstream what the downstream queue can take

In a credit protocol, sending spends one credit and downstream consumption eventually returns it. Under one-credit-per-flit with no duplication or loss, check **credits visible upstream + reserved slots for data in flight + occupied downstream slots + credits in flight = capacity**. On/off feedback instead signals pause and resume at thresholds. It needs enough slack to absorb launches already committed before the pause arrives. For instance, when four extra flits can still arrive after stop assertion, keep at least four receiver slots free at the pause threshold.

## 5.8 Make the contract survive the layout

Draw the data path and the return path as separate cycle-by-cycle pipelines. Identify precisely when a slot becomes reserved, what event frees it, and which clock edge makes the freed credit usable. Added link or control registers improve timing but consume capacity in flight. Validate the design at zero load before using congestion traces, so pipeline bubbles are not accidentally blamed on traffic.

### 5.8.1 Use feedback latency to size credits

Under a fixed feedback round trip of six cycles, one-flit-per-cycle injection, and credit visibility before launch on the return cycle, six initial credits keep an otherwise uncongested link busy. With four credits, launches on cycles 0–3 deplete the window; cycles 4 and 5 are empty and the next launch is cycle 6. The ideal long-run rate is four-sixths of a flit per cycle. More generally, offered service is bounded by min(link rate, credits / round trip) in this simplified model, and downstream stalls can lower it further.

### 5.8.2 Account for the reverse wire budget

A dedicated one-bit credit event per VC is simple when at most one slot is freed per cycle per VC. A shared return path can encode a VC tag and event validity, or transmit aggregated counts if several slots free together. For 4 VCs, an encoded single event needs two tag bits plus a valid bit but cannot convey two simultaneous releases in one transfer; add width or queue events. On/off can be one state bit per queue, but must be sized for delayed signaling. Specify whether a multi-bit field is an event count, an absolute credit count, or slot identity before comparing widths.

## 5.9 Fit the policy to the traffic of an embedded system

An MPSoC often has flows with different needs: a sustained sample stream may have a deadline, and a diagnostic core may be best effort. Reserving two of eight transmission slots for the sample stream ensures one quarter of this link's capacity if clocks and service assumptions hold; slot clustering controls the wait to the next eligible slot. This does not reserve bandwidth on subsequent links automatically. Consider injection regulation, virtual-channel segregation and time slots together with the application mapping.

## 5.10 Read designs as a set of resource decisions

For any design, identify the unit it admits, the duration of a reservation, the feedback mechanism, and the declared progress assumptions. This makes case comparisons meaningful across very different width, clock and buffering choices.

### 5.10.1 Contrast DMA bursts with wormhole packets

The IBM Cell case is a useful reminder that a ring drawing need not mean router-by-router wormhole: DMA traffic interacts with an arbitrated interconnect shaped by bus semantics. A flit/VC network such as the Intel TeraFLOPS example instead exposes contention and buffer state along the path. Compare burst admission delay and utilization in the former against queueing and feedback delay in the latter; neither fabric's headline link rate describes an entire transfer.

### 5.10.2 Compare experimental directions in their 2009 setting

The first edition discusses wormhole as a common baseline and explores ways of altering how resources are held, including elastic buffering, bypass paths and mixtures of circuit and packet behavior. Treat that as a historical design survey, not a current deployment count. A useful reproduction would hold traffic, topology and service constant, then compare occupied buffer slots, idle cycles due to feedback, and end-to-end latency.

**Self-check:** Can a third VC hide a six-cycle credit loop when there are only four total usable slots? No. It may improve scheduling between flows, but cannot increase the total flight window. Can four partially occupied VCs establish deadlock by themselves? No. Show the permitted hold-and-request cycle and a reachable state with no independent progress.

**Try it:** [Credit link lab](../start.md#credit-link-lab).
