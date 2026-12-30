# 10: Deterministic network transport, packet/stream peers, and virtual scheduling

**What to build:** The pure `bloodot.net` deterministic networking substrate and public packet/stream peer surface: `PacketPeer`, `StreamPeer`, `StreamPeerBuffer`, and `MultiplayerPeer` foundation with Godot-compatible primitive serialization, peer IDs/connection status, transfer modes (reliable, unreliable, unreliable-ordered), channels, fragmentation/ordering/acks/window bounds, and a seeded virtual transport schedule for latency/loss/duplicate/reorder with deterministic frame stepping.

**Blocked by:** None (pure transport/peer work can start immediately; target/feature integration follows ticket 08).

**Status:** resolved

- [x] Pure `bloodot.net` package models packet/stream serialization and deterministic peer/channel transport state with bounded buffers, fragmentation/reassembly, reliable ack/retransmit/ordering, unreliable and unreliable-ordered delivery, channels, and seeded latency/loss/duplicate/reorder scheduling.
- [x] Public `PacketPeer`, `StreamPeer`, `StreamPeerBuffer`, and `MultiplayerPeer` supported classes/methods/properties expose Godot-compatible primitive get/put (bool/int/float/utf8/raw bytes/var/array/byte-length/endian/available/count/status) and peer connection/transfer/channel behavior through the shared binding layer and GDScript/scenario reflection.
- [x] Runtime scenario actions can configure seeded virtual peers/links, send/receive packets, step deterministic delivery, and inspect connection/packet/channel state; normalized `net.*` trace events avoid host/timing noise.
- [x] Deterministic limits/errors cover malformed/oversized packets, invalid peer IDs/channels/modes, queue/window exhaustion, disconnects, and unsupported real socket/ENet/TLS/HTTP transports with stable `net.*` diagnostics.
- [x] Focused pure tests and conformance scenario/golden cases cover serialization, all transfer modes, fragmentation/ordering/reliability, seeded loss/reorder/delay, limits/malformed input, repeated-run byte identity, and honest oracle/runtime provenance labels.
- [x] Pure package registration (`caps: []`/no FFI), metadata/surface/provenance/docs/CLI/scenario entries are additive; existing Stage 1/2/3/4 tests, goldens, provenance checks, and package boundaries remain valid.

## Comments

Resolved by merged ticket 10 (`abf0780`); pure `net` package, peer bindings, scenarios, goldens, fixtures, and metadata are integrated. Full `BLOOD_NO_VERDICT_CACHE=1 blood test` passed 600/600 on the integrated Stage 5 tip.
