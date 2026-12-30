# 11: SceneMultiplayer, RPC dispatch, spawner/synchronizer, and replication

**What to build:** Multiplayer runtime on top of the deterministic network substrate: supported `MultiplayerAPI`/`SceneMultiplayer`/`OfflineMultiplayerPeer` classes, `Node.rpc_config`/`@rpc` metadata, `rpc`/`rpc_id` dispatch with authority/any-peer/call-local/call-remote/channel/transfer-mode behavior, fixed-frame polling, and `MultiplayerSpawner`/`MultiplayerSynchronizer` spawn/despawn/property-replication/visibility/authority behavior with script, reflection, scenario actions, and trace events.

**Blocked by:** 10 (Deterministic network transport, packet/stream peers, and virtual scheduling)

**Status:** partial

- [ ] Supported `MultiplayerAPI`, `SceneMultiplayer`, `OfflineMultiplayerPeer`, and `MultiplayerPeer` surface is registered/bound with Godot-compatible properties/methods/signals/enums, deterministic scene-tree polling cadence, peer/authority state, and stable `multiplayer.*` diagnostics for unsupported options.
- [ ] GDScript `@rpc` metadata and `Node`/script `rpc_config`, `rpc`, and `rpc_id` dispatch honor RPC modes (authority/any-peer), call-local/call-remote, channel, transfer mode, argument validation, and authority/filtering errors with deterministic behavior and reflection.
- [ ] `MultiplayerSpawner` and `MultiplayerSynchronizer` supported surface replicates spawn/despawn, spawn functions, property lists/delta/visibility/authority, and signals through deterministic multi-peer scenarios with bounded state and explicit diagnostics for unsupported features.
- [ ] Scenario actions/trace events configure multiple virtual peers, invoke RPCs, mutate replicated properties, spawn/despawn nodes, step packet delivery, and inspect peer/RPC/replication state deterministically without host addresses/timing noise.
- [ ] Oracle-derived cases cover public single-peer/offline API/configuration behavior where pinned Godot supports it; multi-peer virtual-transport scenarios/goldens are honestly labeled Bloodot-runtime; malformed/unauthorized/unsupported cases report stable diagnostics.
- [ ] Focused pure/runtime/scenario tests cover RPC modes, authority, call-local/remote, channels/transfer, spawner/synchronizer replication, limits, malformed inputs, and repeated-run byte identity; metadata/surface/provenance/docs/scenario entries are additive and existing Stage 1/2/3/4 tests/goldens/boundaries remain valid.

## Comments

**Partial.** WIP commit `0f94146` merged at `27ecb0d` adds `net/multiplayer.blood`, `binding/multiplayer.blood`, `runtime/multiplayer.blood`, node/script hooks, and `multiplayer_*` scenario actions; compiles/lints cleanly. Still missing: multiplayer pure/runtime/scenario tests, fixtures, goldens, registered cases, and `metadata/supported_surface.json` entries/evidence for the new classes, diagnostics, and limits. Remaining unchecked items require that conformance work.
