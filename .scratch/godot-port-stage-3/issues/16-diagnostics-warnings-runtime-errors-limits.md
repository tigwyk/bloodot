# 16: Diagnostics, warnings, runtime errors, and deterministic limits

**What to build:** Script diagnostics are complete, normalized, and actionable: the pinned GDScript warning table with project warning settings and warning-ignore annotations, warning-as-error behavior, static analyzer incompatibility errors, runtime script-error abort/return semantics with normalized backtraces and `res://` paths, stable diagnostic classes and exit statuses, and bounded execution limits. Malformed, invalid, unsupported, and runaway script cases fail deterministically without traps or partial state.

**Blocked by:** 06 (Built-in values, container methods, and global utility functions), 08 (Await and deterministic coroutines), 12 (Script input callbacks and input integration), 13 (Script-facing native surface and scene APIs), 15 (Autoload singletons)

**Status:** ready-for-agent

- [ ] The pinned GDScript warning table is implemented with project warning enablement/per-warning levels, warning-ignore/start/restore annotations, and warning-as-error behavior; warnings and all script diagnostics carry phase, severity, stable code, normalized `res://` path, line, column, function, and message with no host paths or raw addresses.
- [ ] The analyzer reports statically definite incompatible assignments, calls, overrides, casts, returns, annotations, and type usage, while untyped runtime paths perform Godot-compatible checks; diagnostics compare normalized fields against oracle fixtures.
- [ ] Runtime errors (division/modulo by zero, invalid index/cast, bad argument count/type, missing dynamic member, invalid coroutine state, freed-object access, etc.) abort only the current script call/coroutine, emit normalized diagnostic/backtrace trace events, return Godot's default result where applicable, and continue engine execution; fatal load/compile errors fail project startup transactionally with exit 1; unsupported features use exit 3 and CLI configuration errors use exit 2.
- [ ] Deterministic limits cover source size/token counts/AST depth/dependency/class counts/call depth/coroutine depth/instruction budget/diagnostic counts and report stable `script.limit_exceeded` diagnostics without trapping, hanging, or exposing partially compiled/initialized scripts.
- [ ] Tests and oracle fixtures cover warning configurations, static/runtime/load errors, unsupported diagnostics, malformed/deeply nested sources, runaway calls/coroutines, freed objects, and input/await/native error paths; all earlier scenarios and goldens remain valid and repeated runs are byte-identical.
