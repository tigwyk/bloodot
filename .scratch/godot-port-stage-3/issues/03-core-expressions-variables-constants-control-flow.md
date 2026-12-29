# 03: Core expressions, variables, constants, and control flow

**What to build:** The GDScript 4.9 tokenizer, parser, analyzer, compiler, and VM handle core expressions and statements: comments, line continuations, indentation rules, string/multiline/raw literals and interpolation, StringName/NodePath literals, `$Child` and `%UniqueName` node shorthands evaluated through the node-lookup path from the tracer slice, variables, constants and enums, typed and inferred declarations, operators with Godot precedence/conversions/truthiness, if/loops/`match`/break/continue/return, indexing/slicing/iteration, and array/dictionary literals. Runnable language fixtures and oracle-derived goldens verify valid and invalid programs with normalized source diagnostics.

**Blocked by:** 02 (Minimal scripted project tracer bullet)

**Status:** ready-for-agent

- [ ] The tokenizer covers comments, continuations, indentation-sensitive blocks, tabs/spaces rules, all string forms and escapes, string interpolation, StringName and NodePath literals, numeric literal forms and separators, and all Godot 4.9 operators and keywords.
- [ ] The parser, analyzer, compiler, and VM support variables, constants, enums, typed/inferred declarations, assignment/compound assignment, arithmetic/bitwise/comparison/logical operators and precedence, truthiness/null/equality, conversions, indexing/slicing/iteration, collection literals, `if`/loops/`match` patterns and guards, `break`/`continue`/`return`, and `$`/`%` node shorthand using the shared native lookup path.
- [ ] Parse and analyze diagnostics include phase, severity, normalized `res://` path, line, column, and message, and reject malformed, truncated, or statically invalid programs without trapping or exposing partial script state.
- [ ] Scenario fixture actions exercise valid and invalid language cases with oracle-derived goldens; diagnostics and runtime behavior compare offline without a display server or Godot binary during normal tests.
- [ ] Expression/statement execution is deterministic, honors existing runtime limits, leaves the project tree unchanged, and keeps all earlier Stage 1/2 and Stage 3 tracer scenarios and goldens valid.
