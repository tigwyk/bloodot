# 12: Post-1.0 real network transports and live multiplayer

**What to build:** Add real host network transports and live cross-machine multiplayer behind capability/FFI boundaries while preserving the deterministic virtual transport as the test seam.

**Blocked by:** 10

**Priority:** Post-1.0

**Status:** needs-triage

- [ ] Design and implement supported host transport packages (`ENetMultiplayerPeer`/`ENetConnection`, `WebSocket*`, TCP/UDP/TLS/HTTP as scoped) with explicit capability/FFI boundaries, bounds, error diagnostics, and offline test doubles. **(Partial: `ENetConnection`/`ENetMultiplayerPeer` deterministic virtual-transport surface, bounds, explicit `net.unsupported_feature` DTLS diagnostics, and offline test double are implemented; real host socket FFI and `WebSocket*`/TCP/UDP/TLS/HTTP remain open.)**
- [ ] Expose `MultiplayerAPI` connection lifecycle signals used by `multiplayer-pong` (`peer_connected`, `peer_disconnected`, `connected_to_server`, `connection_failed`, `server_disconnected`) and `MultiplayerPeer`/`SceneMultiplayer` lifecycle behavior with deterministic tests and live-loopback tests. **(Partial: signals are exposed, script-connectable, and verified; virtual loopback peers connect deterministically; real OS loopback remains open.)**
- [ ] Support live host/join flows and `MultiplayerAPI`/`SceneMultiplayer` polling without leaking host addresses or wall-clock timing into deterministic traces; keep deterministic virtual-transport scenarios byte-identical. **(Partial: deterministic virtual host/join and polling work without address/timestamp leakage; live host sockets remain open.)**
- [ ] Add oracle-derived conformance where the pinned oracle supports loopback/public API behavior; otherwise label runtime-only evidence honestly and document platform/network requirements. **(Partial: runtime-only `stage6-enet-surface` evidence is labeled honestly; oracle loopback/public-API comparison remains open.)**
- [x] Keep real networking explicitly out of the Bloodot 1.0 supported-subset claim until this ticket lands and passes release gates.

## Comments

Implemented the deterministic ENet/editable-scene portion for issue 12:
- Added textual `[editable path="..."]` parsing/writer/editor round-trips and binary `editable_instances` acceptance; runtime scene loading ignores editor metadata.
- Added `ENetConnection`/`ENetMultiplayerPeer` manifest entries, runtime virtual state, `host` property, constants, and explicit DTLS `net.unsupported_feature`; mapped ENet peers onto the existing virtual transport with deterministic loopback connections (no host sockets).
- Exposed all five `MultiplayerAPI` lifecycle signals in the manifest and verified script connections; added `Node.get_window`/`Window.title` support used by `multiplayer-pong`.
- Added `fixtures/stage6-enet-surface` and runtime-only golden `conformance/goldens/stage6-enet-surface.json`; updated and regenerated `stage5-net-diagnostics`/`script-native-diagnostics` to use `WebSocketPeer` as the still-unsupported transport example.
- Promoted `multiplayer-pong` to P0 (`27` trace lines, deterministic, immutable); regenerated `corpus/report.json`, `metadata/provenance_manifest.json`, and `.scratch/godot-port-stage-6/post-1.0-inventory.json` (now 0 unsupported classes and 0 unsupported member tokens).

Remaining issue 12 work: real host socket/FFI transports (`WebSocket*`, TCP/UDP/TLS/HTTP), real OS loopback tests, and oracle-derived loopback/public-API comparisons. ENet remains a deterministic virtual-transport surface and makes no live-socket claim.
