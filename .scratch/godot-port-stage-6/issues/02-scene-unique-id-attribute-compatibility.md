# 02: `.tscn` node `unique_id` attribute compatibility

**What to build:** Parse, model, preserve, and deterministically write the current Godot `unique_id` node attribute in text scenes so normal Godot 4.x projects do not fail scene loading on this attribute.

**Blocked by:** None

**Priority:** P0 — rank 2

**Status:** resolved

- [x] Extend the text scene document/node model and parser to accept `unique_id=<integer>` on `[node ...]` headers (and any equivalent node header ordering/attribute placement Godot emits), without dropping other header attributes or changing node ownership/parent semantics.
- [x] Update canonical text scene writer/editor document round-trip and save paths to emit and preserve `unique_id` deterministically where present, keeping Godot-loadable syntax and UID/parent/owner ordering.
- [x] Malformed `unique_id` values fail with stable `format.*`/scene diagnostics and leave documents unchanged; unsupported node attributes continue to fail explicitly.
- [x] Pure parser/writer/editor tests cover load, round-trip, canonical output, malformed values, and preservation through editor saves; add oracle-derived load/save comparison using the pinned Godot oracle where the oracle accepts the same scene format.
- [x] Update supported-surface/format metadata and evidence/provenance/docs for the accepted node attribute.
- [x] Corpus validation advances past `unique_id` for `input-mapping`, `autoload`, `control-gallery`, and `os-test`, and their scene loaders reach the next documented blocker layer.

Implementation notes:
- `TextNode.unique_id: Option<i64>` and `EditorNode.unique_id: Option<i64>` accept `unique_id=<0..2147483647>` in any `[node ...]` attribute order. Parser diagnostics remain `scene.malformed` for non-integer/out-of-range values; unsupported node attributes remain `scene.unsupported`.
- Canonical writers emit `unique_id=<int>` after `index` and before `groups`/`instance`, matching Godot's header ordering; editor load, mutation, undo/redo, validation, and transactional save preserve the value.
- Oracle evidence: `fixtures/stage6-scene-unique-id/main.tscn` is canonical writer output and the oracle-derived `stage6-scene-unique-id` case loads it in the pinned Godot 4.9.dev oracle and Bloodot runtime; `conformance/text_writer_tests.blood` asserts byte-identical writer output.
- Corpus after implementation: `input-mapping` validate advances to `layout_mode` (run reaches typed `for` parse error); `autoload` validate advances to `anchors_preset` (run reaches `ResourceLoader`); `control-gallery` validate advances to `layout_mode` (run reaches `CodeHighlighter`); `os-test` validate advances to `anchors_preset` (run reaches `RichTextLabel`). All other corpus projects also advance past `unique_id`.
