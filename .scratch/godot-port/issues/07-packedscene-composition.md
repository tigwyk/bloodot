# 07: PackedScene composition

**What to build:** Instantiate composed Godot scenes. Support nested scene instances, external and subresource references, per-instance property overrides, node ownership rules, scene-unique names, groups, node paths, and `get_node`/unique-name lookups. Stored scene connection records are parsed and attached to instantiated nodes so the signal ticket can deliver them. Overrides and edits belong to the instance that declares them and never leak into sibling instances or the source `PackedScene`. Missing or invalid references fail with explicit diagnostics at the referencing node.

**Blocked by:** 06 (ClassDB reflection and supported surface)

**Status:** resolved

- [x] A conformance scenario instantiates nested and instanced text scenes with subresources, property overrides, owners, groups, and unique names; the resulting tree, node paths, and `%Unique`/`get_node` lookups match the oracle.
- [x] Shared resources and scene instances preserve identity semantics matching the oracle, and overrides do not leak between instances.
- [x] Invalid node paths, missing external scenes, and unsupported or unknown resource types produce diagnostics and fail explicitly rather than producing a partial tree.
- [x] Node groups, owner relationships, and instantiation order match oracle snapshots.
- [x] Stored scene connections are attached with the correct source node, signal, target node, method, and flags, ready for signal delivery.

## Comments

- Resolved on `integration/godot-stage-1`: `scene/packed_scene.blood` and `runtime/resources.blood` implement nested/external text scene instancing, overrides, owners, groups, unique names, node paths, and stored connections transactionally. `scene-composition`, `resources-node`, and `stored-connections` scenarios match the oracle; invalid paths/missing dependencies/unsupported types fail explicitly.
