# 10: P1 corpus clean unsupported classification and surface inventory

**What to build:** Make P1 projects (`control-gallery`, `os-test`, `multiplayer-pong`) fail cleanly at the first genuinely unsupported feature with documented stable diagnostics and exit 3, and produce the ranked post-1.0 inventory of missing UI/widget, OS/DisplayServer/Time, and real-network surface.

**Blocked by:** 01, 02, 03

**Priority:** P1 — rank 10

**Status:** needs-triage

- [ ] After issues 01–03, validate/run each P1 project and record the first true blocker: expected categories are unsupported UI widget/container classes (`RichTextLabel`, `Tree`/`TreeItem`, `GraphEdit`, `CodeEdit`, `TextEdit`, `ItemList`, `TabContainer`, `ProgressBar`, `LinkButton`, `CheckBox`, `CheckButton`, `SpinBox`, `OptionButton`, `MenuButton`, `HSlider`, `HSplitContainer`/`VSplitContainer`, etc.), `DisplayServer`/`RenderingServer`/`Time`/host OS surface, and `ENetMultiplayerPeer`/`ENetConnection` plus MultiplayerAPI lifecycle signals.
- [ ] Ensure failures are stable unsupported diagnostics at use (exit 3) without parser crashes, unrelated setting/attribute errors, project mutation, or misleading success traces; add `run-corpus.sh` classification expectations/tests for P1 projects.
- [ ] Add oracle-derived/standard tests only for the classification boundary where useful (unsupported diagnostics and exit status), without claiming unsupported features.
- [ ] Produce and keep current the ranked post-1.0 inventory (tracked by issues 11 and 12) grouped by class/category with corpus occurrences and project evidence; update `compatibility-report.md` and supported-surface metadata to keep unclaimed classes/members explicit.
- [ ] Re-run the corpus and report exact classification output for all three P1 projects.
