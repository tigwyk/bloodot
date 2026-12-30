# 03: GDScript typed loop variables and corpus syntax parity

**What to build:** Support GDScript typed loop variables and any remaining P0-corpus parser/compiler gaps so real scripts compile with accurate diagnostics. The baseline failure is `for action: StringName in keymaps.keys():` in `input-mapping/KeyPersistence.gd:32` (`Expected 'in' after loop variable.`).

**Blocked by:** None

**Priority:** P0 — rank 3

**Status:** resolved

- [x] Parser/analyzer/compiler/VM support typed `for` loop variables (`for x: Type in iterable:`) for built-in and class types, including `StringName`, `Dictionary`, `Array`, and inferred element iteration semantics matching Godot's public behavior.
- [x] Preserve existing loop semantics (break/continue, nested loops, dictionary key iteration, mutation checks, line/column diagnostics) and add pure/parser/compiler/VM tests covering typed and untyped loops plus malformed annotations.
- [x] Add an oracle-derived scenario comparing observable typed-loop results and diagnostics against the pinned Godot oracle where the oracle driver supports the same script.
- [x] After fixing the baseline failure, re-run the corpus scripts through `project validate`/`run` and record any additional P0 parser/compiler failures as follow-up tickets or fix them within this slice when directly blocking P0.
- [x] Update supported-surface/language documentation and provenance/evidence metadata as required by the repo gates.
- [x] Corpus probe for `input-mapping` advances past the parse error at `KeyPersistence.gd:32`.

Implementation notes:
- `Stmt.For` carries optional `type_name`/`type_span`; parser accepts `for x: Type in iterable:` with Godot-compatible diagnostics (`Expected type specifier after ":".`, `Expected 'in' after loop variable type.`), including generic type annotations and keyword rejection.
- Analyzer validates annotated types, infers element types for typed arrays/dictionaries (`Array[T]`/`Dictionary[K, V]`), `range`, strings, packed arrays, and built-in static constants, rejects incompatible iterable/annotation pairs, and records loop-variable types for assignment checking. Compiler emits per-iteration `OP_CONVERT_ASSIGN` for typed loop variables; VM conversion covers String/StringName/NodePath, numeric/bool, typed containers, script classes, and native objects.
- Additional P0 parser/compiler gap fixed in-slice: `var direction := Vector2.LEFT` (and `Color.RED` etc.) now infer the built-in static constant type, advancing `pong` past compile to scene class support (`ColorRect`).
- Oracle evidence: `fixtures/script-typed-loops` + `script-typed-loops-runtime` and `script-typed-loops-diagnostics` goldens verified against the pinned Godot 4.9.dev oracle; pure tests in `scripting/scripting_tests.blood`.
- Corpus after implementation: no remaining P0 parser/compiler syntax failures. Next blockers are `FileAccess` (`input-mapping`), `ResourceLoader` (`autoload`), scene/resource classes (`ColorRect`, `SpriteFrames`, `MeshLibrary`, `ProgressBar`, `CodeHighlighter`, `RichTextLabel`, `LinkButton`, ticket 07), and missing `.godot/global_script_class_cache.cfg` for `class_name` globals (`serialization`), matching the documented cache-only global-class policy.
