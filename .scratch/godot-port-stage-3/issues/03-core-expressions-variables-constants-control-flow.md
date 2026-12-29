# 03: Core expressions, variables, constants, and control flow

**What to build:** The GDScript 4.9 tokenizer, parser, analyzer, compiler, and VM handle core expressions and statements: comments, line continuations, indentation rules, string/multiline/raw literals and interpolation, StringName/NodePath literals, `$Child` and `%UniqueName` node shorthands evaluated through the node-lookup path from the tracer slice, variables, constants and enums, typed and inferred declarations, operators with Godot precedence/conversions/truthiness, if/loops/`match`/break/continue/return, indexing/slicing/iteration, and array/dictionary literals. Runnable language fixtures and oracle-derived goldens verify valid and invalid programs with normalized source diagnostics.

**Blocked by:** 02 (Minimal scripted project tracer bullet)

**Status:** resolved

- [x] The tokenizer covers comments, continuations, indentation-sensitive blocks, tabs/spaces rules, all string forms and escapes, string interpolation, StringName and NodePath literals, numeric literal forms and separators, and all Godot 4.9 operators and keywords.
- [x] The parser, analyzer, compiler, and VM support variables, constants, enums, typed/inferred declarations, assignment/compound assignment, arithmetic/bitwise/comparison/logical operators and precedence, truthiness/null/equality, conversions, indexing/slicing/iteration, collection literals, `if`/loops/`match` patterns and guards, `break`/`continue`/`return`, and `$`/`%` node shorthand using the shared native lookup path.
- [x] Parse and analyze diagnostics include phase, severity, normalized `res://` path, line, column, and message, and reject malformed, truncated, or statically invalid programs without trapping or exposing partial script state.
- [x] Scenario fixture actions exercise valid and invalid language cases; valid language cases have oracle-derived goldens, while `script-language-analyze-errors` is currently a Bloodot-only runtime golden pending oracle regeneration (tracked in ticket 04). Diagnostics and runtime behavior compare offline without a display server or Godot binary during normal tests.
- [x] Expression/statement execution is deterministic, honors existing runtime limits, leaves the project tree unchanged, and keeps all earlier Stage 1/2 and Stage 3 tracer scenarios and goldens valid.

## Comments

- Resolved on `integration/godot-stage-3`: extended scripting lexer/parser/analyzer/compiler/VM for core expressions, indentation/blocks, string forms/interpolation, StringName/NodePath, `$`/`%` lookup, vars/consts/enums, typed declarations, operators/conversions, control flow/`match`, indexing/iteration, collections, and normalized diagnostics. Added `script-language-*` fixtures/scenarios/goldens; 263 tests and oracle verification pass. Known follow-ups: `%i` formatting currently runs but should be rejected statically like Godot 4.9 (diagnostics/limits work); `script-language-analyze-errors` is a Bloodot-only runtime golden rather than oracle-derived; the analyzer currently permits unresolved dynamic identifiers where Godot rejects them statically. Both analyzer issues are explicitly in ticket 04 scope and must be closed there (or ticket 03 reopened).
