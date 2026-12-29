# 09: Binary `.res`/`.scn` loading for the Stage 1 surface

**What to build:** Uncompressed Godot 4.9 binary `.res` and `.scn` resources load transactionally for the Stage 1 node/resource surface, including binary main scenes, with the same dependency, UID, override, ownership, group, connection, and identity semantics as text resources. Unsupported binary containers and flags fail with explicit diagnostics before exposing partial content.

**Blocked by:** 01 (Centralize supported scene/resource validation)

**Status:** ready-for-agent

- [ ] Uncompressed `RSRC` `.res`/`.scn` files at the pinned Godot format version load supported Stage 1 classes, Variant types, external dependencies, subresources, string tables, UIDs, property values, node/property/connection records, owners, groups, unique names, and real-number flag behavior.
- [ ] Binary loading shares dependency resolution, UID handling, cycle/class/property validation, resource identity, and transactional failure semantics with text loading; a binary main scene runs through the same project/run/scenario path.
- [ ] Compressed/encrypted `RSCC`, script-class flags and embedded scripts, newer format versions, unknown flags/types, missing dependencies, bad references/tables, duplicate IDs, and unsupported classes fail with distinct stable diagnostics and leave no staged objects or cache entries exposed.
- [ ] Malformed/truncated binary corpus tests cover header, table, reference, duplicate-ID, and property failures without traps or partial project changes.
- [ ] Binary source bytes participate correctly in cache/content identity and the project tree remains byte-for-byte unchanged.
- [ ] Scenario tests and goldens cover supported binary scenes/resources and all rejection diagnostics; existing Stage 1 text scenarios/tests remain unchanged.
- [ ] Supported-surface metadata records binary format/flag support and linked evidence.
