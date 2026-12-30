# 01: Godot text document writers and round-trip fidelity

**What to build:** Deterministic Godot 4.9 text writers in `bloodot.formats` for `ConfigFile`/`project.godot`, text resources `.tres`, text scenes `.tscn`, and `Variant` text, including canonical headers, UIDs, external/subresources, properties, nodes, connections, encoded property names, escapes, and numeric formatting. Saved outputs must parse back to equivalent documents, be byte-deterministic, fail transactionally with stable diagnostics on unsupported/malformed input, and remain loadable by the pinned Godot oracle. This is the shared format foundation for project manager, editor, import, export, and localization authoring.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Public `bloodot.formats` writer APIs serialize parsed ConfigFile/project settings, text resource documents, text scene documents, Variant values, and text property fields with Godot 4.9 syntax and canonical deterministic ordering/encoding.
- [ ] Writers preserve semantic round-trip data for supported documents: headers/config/UIDs, ext/subresource IDs/UIDs/paths/types, node paths/types/instance/ownership/unique names/properties, connections/flags/binds, and resource properties/types.
- [ ] Canonical output is byte-deterministic for repeated writes of the same document, uses canonical numeric/string/escape/Variant formatting, and emits standard Godot-compatible file headers and syntax.
- [ ] Unsupported document/resource/property shapes, malformed values, invalid identifiers/IDs/UIDs, and size/depth limits fail with stable `format.*` diagnostics without partial output or field dropping.
- [ ] Existing supported fixtures can be parsed, written, and re-parsed with equivalent observable behavior; new representative scene/resource/project fixtures verify round-trip and Godot-loadability using the pinned oracle where possible.
- [ ] Focused pure tests cover writers, edge cases, malformed/unsupported inputs, determinism, and limits; new fixture/golden/provenance/surface metadata is additive and all existing Stage 1/2/3/4 tests, scenarios, goldens, provenance checks, and package boundaries remain valid.
