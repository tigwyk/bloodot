# 11: Post-1.0 UI widget and host OS/DisplayServer surface

**What to build:** Plan and implement the broader UI/widget and host OS surface needed by `control-gallery`, `os-test`, and typical desktop projects beyond the Bloodot 1.0 subset.

**Blocked by:** 10

**Priority:** Post-1.0

**Status:** resolved

- [x] UI/widget family: added `LinkButton`, `CheckBox`, `CheckButton`, `ColorPickerButton`, `OptionButton`, `MenuButton`, `Slider`/`HSlider`/`VSlider`, `SpinBox`, `TextureProgressBar`, `ItemList`, `Tree`/`TreeItem`, `TextEdit`, `CodeEdit`, `GraphEdit`/`GraphElement`/`GraphFrame`/`GraphNode`, `Separator`/`HSeparator`/`VSeparator`, `SplitContainer`/`HSplitContainer`/`VSplitContainer`, `TabContainer`, `FoldableContainer`/`FoldableGroup`, `ButtonGroup`, `SyntaxHighlighter`/`CodeHighlighter`, Control transform properties, and generic widget property storage with manifest evidence and fixtures (`stage6-ui-widgets`).
- [x] Host/OS family: added deterministic `Time`, `Engine`, `RenderingServer`, `DisplayServer`, `AudioServer`, and expanded safe `OS` query subsets with fixed outputs and synthetic paths; host actions (`alert`, `kill`, `shell_open`, `shell_show_in_file_manager`) fail explicitly with `os.action_unsupported`, and absolute host env values are filtered.
- [x] Remaining Node/Control members: `set_script`, UI transform/member gaps, static `Image`/`ImageTexture` creation and `Image.resize`, preload type inference, and `Key` enum casts implemented with manifest evidence.
- [x] Host determinism and boundaries verified by `fixtures/stage6-host-surface` (`time`, `engine`, `rendering`, `display`, `audio`, `os`, `input`), no host paths or timestamps in traces; `control-gallery` and `os-test` pass the P0 corpus gate (100/130 trace lines, deterministic, immutable).
- [x] Inventory refreshed: `.scratch/godot-port-stage-6/post-1.0-inventory.json` now lists only 2 unclaimed classes (`ENetMultiplayerPeer`, `ENetConnection`) and 7 member tokens, all issue 12 network work.

## Comments

Resolved on macOS arm64 with Blood `0.0.23`; `control-gallery` and `os-test` promoted to P0 in `corpus/manifest.json`, `corpus/report.json` regenerated, and `compatibility-report.md` updated. Linux x86_64 remains unverified under issue 09.
