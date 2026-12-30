# 02: `.tscn` node `unique_id` attribute compatibility

**What to build:** Parse, model, preserve, and deterministically write the current Godot `unique_id` node attribute in text scenes so normal Godot 4.x projects do not fail scene loading on this attribute.

**Blocked by:** None

**Priority:** P0 — rank 2

**Status:** ready-for-agent

- [ ] Extend the text scene document/node model and parser to accept `unique_id=<integer>` on `[node ...]` headers (and any equivalent node header ordering/attribute placement Godot emits), without dropping other header attributes or changing node ownership/parent semantics.
- [ ] Update canonical text scene writer/editor document round-trip and save paths to emit and preserve `unique_id` deterministically where present, keeping Godot-loadable syntax and UID/parent/owner ordering.
- [ ] Malformed `unique_id` values fail with stable `format.*`/scene diagnostics and leave documents unchanged; unsupported node attributes continue to fail explicitly.
- [ ] Pure parser/writer/editor tests cover load, round-trip, canonical output, malformed values, and preservation through editor saves; add oracle-derived load/save comparison using the pinned Godot oracle where the oracle accepts the same scene format.
- [ ] Update supported-surface/format metadata and evidence/provenance/docs for the accepted node attribute.
- [ ] Corpus validation advances past `unique_id` for `input-mapping`, `autoload`, `control-gallery`, and `os-test`, and their scene loaders reach the next documented blocker layer.
