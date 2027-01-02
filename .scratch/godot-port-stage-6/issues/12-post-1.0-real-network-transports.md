# 12: Post-1.0 real network transports and live multiplayer

**What to build:** Add real host network transports and live cross-machine multiplayer behind capability/FFI boundaries while preserving the deterministic virtual transport as the test seam.

**Blocked by:** 10

**Priority:** Post-1.0

**Status:** needs-triage

- [ ] Design and implement supported host transport packages (`ENetMultiplayerPeer`/`ENetConnection`, `WebSocket*`, TCP/UDP/TLS/HTTP as scoped) with explicit capability/FFI boundaries, bounds, error diagnostics, and offline test doubles. **(Partial: `ENetConnection`/`ENetMultiplayerPeer` deterministic virtual-transport surface, bounds, explicit `net.unsupported_feature` DTLS diagnostics, and offline test double are implemented; `PacketPeerUDP` and `StreamPeerTCP`/`TCPServer` virtual and live loopback transports are implemented behind the runtime capability boundary; live ENet loopback/cross-process UDP wire is implemented; `StreamPeerTLS`, `WebSocket*`, and HTTP remain open.)**
- [ ] Expose `MultiplayerAPI` connection lifecycle signals used by `multiplayer-pong` (`peer_connected`, `peer_disconnected`, `connected_to_server`, `connection_failed`, `server_disconnected`) and `MultiplayerPeer`/`SceneMultiplayer` lifecycle behavior with deterministic tests and live-loopback tests. **(Partial: signals are exposed, script-connectable, and verified; virtual loopback peers connect deterministically; TCP/UDP live loopback is verified at the transport layer; live ENet peer/RPC loopback is verified; live lifecycle-signal assertions and oracle loopback remain open.)**
- [ ] Support live host/join flows and `MultiplayerAPI`/`SceneMultiplayer` polling without leaking host addresses or wall-clock timing into deterministic traces; keep deterministic virtual-transport scenarios byte-identical. **(Partial: deterministic virtual host/join and polling work without address/timestamp leakage; live TCP/UDP loopback and live ENet host/join sockets work behind `--net-driver system`; live oracle comparison remains open.)**
- [ ] Add oracle-derived conformance where the pinned oracle supports loopback/public API behavior; otherwise label runtime-only evidence honestly and document platform/network requirements. **(Partial: runtime-only `stage6-enet-surface`, `stage6-packet-peer-udp`, and `stage6-stream-peer-tcp` evidence is labeled honestly; TCP/UDP live loopback and live ENet loopback/cross-process are verified as runtime-only OS tests; oracle loopback/public-API comparison remains open.)**
- [x] Keep real networking explicitly out of the Bloodot 1.0 supported-subset claim until this ticket lands and passes release gates.

## Comments

Implemented the deterministic ENet/editable-scene portion for issue 12:
- Added textual `[editable path="..."]` parsing/writer/editor round-trips and binary `editable_instances` acceptance; runtime scene loading ignores editor metadata.
- Added `ENetConnection`/`ENetMultiplayerPeer` manifest entries, runtime virtual state, `host` property, constants, and explicit DTLS `net.unsupported_feature`; mapped ENet peers onto the existing virtual transport with deterministic loopback connections (no host sockets).
- Exposed all five `MultiplayerAPI` lifecycle signals in the manifest and verified script connections; added `Node.get_window`/`Window.title` support used by `multiplayer-pong`.
- Added `fixtures/stage6-enet-surface` and runtime-only golden `conformance/goldens/stage6-enet-surface.json`; updated and regenerated `stage5-net-diagnostics`/`script-native-diagnostics` to use `WebSocketPeer` as the still-unsupported transport example.
- Promoted `multiplayer-pong` to P0 (`27` trace lines, deterministic, immutable); regenerated `corpus/report.json`, `metadata/provenance_manifest.json`, and `.scratch/godot-port-stage-6/post-1.0-inventory.json` (now 0 unsupported classes and 0 unsupported member tokens).

Remaining issue 12 work: real host socket/FFI transports (`WebSocket*`, TCP/UDP/TLS/HTTP), real OS loopback tests, and oracle-derived loopback/public-API comparisons. ENet remains a deterministic virtual-transport surface and makes no live-socket claim.

Implemented the first real host UDP transport slice (`PacketPeerUDP`) behind the runtime capability and FFI boundary:
- Added the `PacketPeerUDP` surface (all 13 direct ClassDB methods, inherited `PacketPeer` methods/properties, instantiation) with deterministic in-process virtual UDP endpoints as the default path. `--net-driver virtual|system` selects the transport for `run`/`scenario` (default `virtual`); unsupported driver values fail `cli.net_driver_unsupported`.
- Deterministic runs provide the zero-cost `std.sim.SimNet` stack internally (`execute`, `run_cli`, memory-host/audio test entries) and never open host sockets or require a caller `std.sys.Net` provider. `--net-driver system` is wired only through the executable/live entry (`runtime/package.blood` now declares `.Net`) and uses `std.sys.Net` live UDP helpers (loopback bind/send/recv/wait, sender filtering, auto-bind on connect). Live broadcast and multicast leave/join remain bounded unavailable except IPv4 multicast join on a bound live socket; no new FFI symbols were added.
- Added runtime tests for deterministic virtual packets/vars/errors, byte-identical virtual traces, unsupported driver rejection, and live loopback delivery with `--net-driver system`.
- Added `fixtures/stage6-packet-peer-udp`, `conformance/scenarios/stage6-packet-peer-udp.json`, and runtime-only golden `conformance/goldens/stage6-packet-peer-udp.json`; updated `metadata/supported_surface.json`, regenerated `core/surface_generated.blood` and `metadata/provenance_manifest.json`, and documented the transport boundary in `scripts/tier-one.sh` capability checks.

Still open: real host ENet wire transport, TCP/TLS/WebSocket/HTTP transports and FFI seams, live cross-machine multiplayer flows, and oracle-derived loopback/public-API conformance where the pinned oracle supports it. `PacketPeerUDP` virtual behavior is verified by runtime tests/golden; live loopback is verified as a runtime-only OS test, not by an oracle-derived golden.

Implemented the real host TCP transport slice (`StreamPeerTCP`/`TCPServer`) behind the runtime capability and FFI boundary:
- Added the `StreamPeerTCP` and `TCPServer` surfaces with all six direct `StreamPeerTCP` methods, three direct `TCPServer` methods, inherited `StreamPeerSocket`/`SocketServer` methods, inherited `StreamPeer` serialization methods/`big_endian`, and instantiation. `--net-driver virtual` (default) uses deterministic in-process paired streams with deterministic ports and loopback-only connects; `--net-driver system` uses `std.sys.Net` live stream sockets with nonblocking listeners, loopback connects, accept, send/receive polling, and teardown.
- Added error mapping (`HOST_TCP_ERR_*`) for invalid ports/hosts, bind/listen conflicts, refused connects, and disconnected writes; live listeners support `listen(0, "127.0.0.1")`, `is_connection_available`, `take_connection`, and `stop`. No new runtime capabilities or FFI symbols were added.
- Added runtime tests for deterministic virtual TCP serialization, byte-identical repeated virtual traces, and live OS loopback with `--net-driver system` (asserting booleans/relations only, no ephemeral ports or timing).
- Added `fixtures/stage6-stream-peer-tcp`, `conformance/scenarios/stage6-stream-peer-tcp.json`, and runtime-only golden `conformance/goldens/stage6-stream-peer-tcp.json`; updated `metadata/supported_surface.json` with `SocketServer`, `StreamPeerSocket`, `StreamPeerTCP`, and `TCPServer`; regenerated `core/surface_generated.blood` and `metadata/provenance_manifest.json`.
- Verified full `blood test` (657 passed), `blood lint` (0 findings), and conformance verification; live loopback remains runtime-only OS evidence, not an oracle-derived golden.

Implemented the live ENet wire slice (`ENetConnection`/`ENetMultiplayerPeer`) behind the existing runtime capability boundary:
- `--net-driver system` moves `ENetMultiplayerPeer` and `ENetConnection` onto real UDP sockets through the existing `std.sys.Net` runtime trampoline; default `--net-driver virtual` keeps the deterministic loopback path and `stage6-enet-surface` byte-identical. No new runtime capabilities or FFI symbols were added.
- Live wire uses a Bloodot-internal framed UDP protocol (`BENW` header plus `HELLO`/`HELLO_ACK`/`DATA`/`DISCONNECT`) carrying the existing pure `bloodot.net` wire frames; it is not binary-compatible with the native Godot ENet protocol. Live server binds support port `0` for ephemeral test ports; clients start in `Connecting` until the handshake completes; live hosts share the deterministic `NetWorld` with wire-linked frames routed only through `wire_out`.
- Live `ENetMultiplayerPeer`/`ENetConnection` methods cover server/client creation, bind/host creation, service, broadcast/socket send, statistics, polling, close/disconnect/destroy; `MultiplayerAPI`/`SceneMultiplayer` polling pumps live ENet and dispatches RPCs over the wire.
- Added runtime tests for live loopback `ENetConnection` + `ENetMultiplayerPeer` handshake/packets/variables/close, `MultiplayerAPI` peer discovery and RPC dispatch, and a client-first live host regression; assertions use booleans/relations only (no ephemeral ports or timing). Also verified manual two-process loopback packet/variable exchange between separate `--net-driver system` server and client processes.
- Verified full `blood test` (659 passed), `blood lint` (0 findings), pinned-oracle `--verify` (170 oracle cases, 122 Bloodot-only cases), and `scripts/tier-one.sh` (`tier-one: ok (Darwin arm64)`); live ENet evidence is runtime-only Darwin arm64 loopback/manual cross-process, not an oracle-derived golden.

Remaining issue 12 work: `StreamPeerTLS`, `WebSocket*`, HTTP, live cross-machine/oracle-derived ENet protocol comparison where the pinned oracle supports it, and explicit live lifecycle-signal assertions.
