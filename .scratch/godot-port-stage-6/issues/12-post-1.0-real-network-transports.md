# 12: Post-1.0 real network transports and live multiplayer

**What to build:** Add real host network transports and live cross-machine multiplayer behind capability/FFI boundaries while preserving the deterministic virtual transport as the test seam.

**Blocked by:** 10

**Priority:** Post-1.0

**Status:** needs-triage

- [ ] Design and implement supported host transport packages (`ENetMultiplayerPeer`/`ENetConnection`, `WebSocket*`, TCP/UDP/TLS/HTTP as scoped) with explicit capability/FFI boundaries, bounds, error diagnostics, and offline test doubles.
- [ ] Expose `MultiplayerAPI` connection lifecycle signals used by `multiplayer-pong` (`peer_connected`, `peer_disconnected`, `connected_to_server`, `connection_failed`, `server_disconnected`) and `MultiplayerPeer`/`SceneMultiplayer` lifecycle behavior with deterministic tests and live-loopback tests.
- [ ] Support live host/join flows and `MultiplayerAPI`/`SceneMultiplayer` polling without leaking host addresses or wall-clock timing into deterministic traces; keep deterministic virtual-transport scenarios byte-identical.
- [ ] Add oracle-derived conformance where the pinned oracle supports loopback/public API behavior; otherwise label runtime-only evidence honestly and document platform/network requirements.
- [ ] Keep real networking explicitly out of the Bloodot 1.0 supported-subset claim until this ticket lands and passes release gates.
