# 11: Post-1.0 UI widget and host OS/DisplayServer surface

**What to build:** Plan and implement the broader UI/widget and host OS surface needed by `control-gallery`, `os-test`, and typical desktop projects beyond the Bloodot 1.0 subset.

**Blocked by:** 10

**Priority:** Post-1.0

**Status:** needs-triage

- [ ] UI/widget family: remaining Control widgets and containers referenced by the corpus and common projects (`RichTextLabel`, `Tree`/`TreeItem`, `GraphEdit`/`GraphNode`/`GraphFrame`, `CodeEdit`/`CodeHighlighter`, `TextEdit`, `ItemList`, `TabContainer`, `ProgressBar`, `TextureProgressBar`, `LinkButton`, `CheckBox`, `CheckButton`, `ButtonGroup`, `SpinBox`, `OptionButton`, `MenuButton`, `HSlider`, `FoldableContainer`/`FoldableGroup`, `HSplitContainer`/`VSplitContainer`, `HSeparator`, etc.), with supported theme/layout/focus/input semantics and oracle-derived evidence where feasible.
- [ ] Host/OS family: full `OS` query/platform surface, `DisplayServer` window/menu/clipboard/screen/accessibility APIs, `RenderingServer` query subset, `Time` system queries with deterministic test policy, `AudioServer` device query APIs, `Engine` version/architecture/directory queries, and safe/unsupported boundaries for host actions (clipboard, shell open, window management).
- [ ] Remaining Node/Node3D/Control members surfaced by the corpus (`set_script`, `set_icon`, `set_deferred`, transform/global API gaps, etc.) with honest supported/unsupported classification and metadata evidence.
- [ ] Keep platform-specific/unsupported host actions explicit and bounded; never expose raw host paths or insecure object decoding in tested deterministic runs.
