# 02: Minimal scripted project tracer bullet

**What to build:** A scripted Godot project runs end to end for a minimal `.gd` attached to a scene node: the baseline tokenizer, parser, analyzer, compiler, and VM execute `extends Node` with `_ready` and `print`, the script loads and attaches through the normal resource/scene path, scenario actions check and run scripts, normalized trace events record script load/output/diagnostics, and the pinned Godot oracle captures output and script errors in-process through its public Logger interface to produce an oracle-derived offline golden. This slice also establishes the baseline script-to-native dispatch path through the shared binding layer for supported property access and method calls on the script's own object, including `get_node`/`get_node_or_null` with the existing relative and `%UniqueName` path rules.

**Blocked by:** 01 (Shared native binding layer)

**Status:** resolved

- [x] A project `.gd` file loads read-only as a Script/GDScript resource through the normal resource and scene attachment path, attaches to a compatible node, and executes its `_ready` callback deterministically in headless and windowed runs.
- [x] The minimal GDScript front end, analyzer, compiler, and VM support the tracer construct with source spans and stable parse/analyze/compile/load diagnostics; scripts that fail compilation fail project startup transactionally with no partial scripted objects.
- [x] Baseline script-to-native dispatch through the shared binding layer supports property access and method calls on the script's own supported native object, including node lookup with relative and `%UniqueName` path semantics; unsupported native classes/members fail with stable unsupported-feature diagnostics.
- [x] Scenario actions can check and run scripts and record additive normalized trace events for script loading, output, and diagnostics; the pinned Godot oracle driver captures output and script errors in-process via its public Logger/OS.add_logger APIs (including parse/analyze errors surfaced by load/reload), producing an oracle-derived golden verified offline.
- [x] Script compilation/dependency cache usage is content-addressed, atomic, isolated, and rebuildable; the project tree stays byte-for-byte unchanged and repeated fixed-fps runs produce byte-identical traces, diagnostics, and goldens.
- [x] The scripting package is pure Blood with no host capabilities or FFI and receives a narrow injected host interface for native dispatch, object identity, resource resolution, signals, scene access, and scheduling; Stage 1/2 tests and goldens remain valid.

## Comments

- Resolved on `integration/godot-stage-3`: added pure `bloodot.scripting` package with lexer/parser/analyzer/compiler/stack VM/module serialization; runtime loads `.gd` resources, attaches scripts to scenes, runs `_ready`, dispatches script→native calls via `bloodot.binding`, and caches compiled scripts atomically. Added `check_script`/`load_script`/`run_script` scenario actions, normalized `script_loaded`/`script_checked`/`script_output`/`script_diagnostic` trace events, oracle Logger capture and oracle-derived `scripted-tracer` golden. 259 tests pass; oracle case verified.
- Known scope note: Godot's public Logger reports no source column, so oracle-emitted `script_diagnostic` events use `column: 0`; Bloodot emits exact compiler columns.
