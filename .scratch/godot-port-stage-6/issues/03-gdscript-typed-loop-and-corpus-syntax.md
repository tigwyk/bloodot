# 03: GDScript typed loop variables and corpus syntax parity

**What to build:** Support GDScript typed loop variables and any remaining P0-corpus parser/compiler gaps so real scripts compile with accurate diagnostics. The baseline failure is `for action: StringName in keymaps.keys():` in `input-mapping/KeyPersistence.gd:32` (`Expected 'in' after loop variable.`).

**Blocked by:** None

**Priority:** P0 — rank 3

**Status:** ready-for-agent

- [ ] Parser/analyzer/compiler/VM support typed `for` loop variables (`for x: Type in iterable:`) for built-in and class types, including `StringName`, `Dictionary`, `Array`, and inferred element iteration semantics matching Godot's public behavior.
- [ ] Preserve existing loop semantics (break/continue, nested loops, dictionary key iteration, mutation checks, line/column diagnostics) and add pure/parser/compiler/VM tests covering typed and untyped loops plus malformed annotations.
- [ ] Add an oracle-derived scenario comparing observable typed-loop results and diagnostics against the pinned Godot oracle where the oracle driver supports the same script.
- [ ] After fixing the baseline failure, re-run the corpus scripts through `project validate`/`run` and record any additional P0 parser/compiler failures as follow-up tickets or fix them within this slice when directly blocking P0.
- [ ] Update supported-surface/language documentation and provenance/evidence metadata as required by the repo gates.
- [ ] Corpus probe for `input-mapping` advances past the parse error at `KeyPersistence.gd:32`.
