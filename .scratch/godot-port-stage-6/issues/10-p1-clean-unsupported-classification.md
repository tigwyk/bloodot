# 10: P1 corpus clean unsupported classification and surface inventory

**What to build:** Make P1 projects (`control-gallery`, `os-test`, `multiplayer-pong`) fail cleanly at the first genuinely unsupported feature with documented stable diagnostics and exit 3, and produce the ranked post-1.0 inventory of missing UI/widget, OS/DisplayServer/Time, and real-network surface.

**Blocked by:** 01, 02, 03

**Priority:** P1 — rank 10

**Status:** resolved

- [x] After issues 01–03, validate/run each P1 project and record the first true blocker: `control-gallery` validate `project.document_unsupported` (`HSplitContainer`), run `resource.type_unsupported` (`CodeHighlighter`); `os-test` validate `project.script_unsupported` (`Image.create`), run `script.native_class_unsupported` (`Time`); `multiplayer-pong` validate `project.document_unsupported` (`LinkButton`), run `script.native_class_unsupported` (`LinkButton`). Categories are tracked in `compatibility-report.md` and `.scratch/godot-port-stage-6/post-1.0-inventory.json`.
- [x] Ensure failures are stable unsupported diagnostics at use (exit 3) without parser crashes, unrelated setting/attribute errors, project mutation, or misleading success traces; `scripts/run-corpus.sh --gate` now requires stable `bloodot: <code>:` unsupported diagnostics matching `gate.p1.expectations` in `corpus/manifest.json` for P1 validate/run and rejects parser/analyzer/setting crashes and success traces. `scripts/test-corpus-gate.sh` covers unexpected success, unrelated error, wrong-unsupported diagnostic, parser crash, malformed expectation metadata, and success-trace regressions.
- [x] Add oracle-derived/standard tests only for the classification boundary where useful (unsupported diagnostics and exit status), without claiming unsupported features; existing runtime/conformance boundary tests cover unsupported native classes, scene classes, resources, and exit-3 diagnostics, and the corpus gate regression tests cover P1 classification.
- [x] Produce and keep current the ranked post-1.0 inventory (tracked by issues 11 and 12) grouped by class/category with corpus occurrences and project evidence; promoted `scripts/surface-gaps.sh` with per-project evidence and freshness checking, checked in `.scratch/godot-port-stage-6/post-1.0-inventory.json`, wired freshness into `scripts/tier-one.sh`, and updated `compatibility-report.md` with the full UI/host-OS/network tables. `metadata/supported_surface.json` remains unchanged and unclaimed classes/members stay absent/explicit.
- [x] Re-run the corpus and report exact classification output for all three P1 projects; the gate freshness check against `corpus/report.json` verifies the exact exit-3 diagnostics above.

## Comments

Classification and inventory verified on macOS arm64 with Blood `0.0.23`; Linux x86_64 remains unverified under issue 09.
