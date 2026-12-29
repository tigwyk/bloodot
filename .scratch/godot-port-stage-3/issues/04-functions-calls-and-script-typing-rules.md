# 04: Functions, calls, and script typing rules

**What to build:** Script functions with parameters, defaults, varargs, recursion, typed parameters and return types, and return paths execute with Godot's gradual typing and call rules. The analyzer rejects statically definite type, argument-count, return, and conversion errors while untyped code is trusted at analysis time and checked at runtime; normalized diagnostics include source locations and call context. Language fixtures and oracle-derived goldens cover valid calls, conversions, inference, and error paths.

**Blocked by:** 03 (Core expressions, variables, constants, and control flow)

**Status:** ready-for-agent

- [ ] Function declarations, parameters, default arguments, varargs, recursion, return values, and void returns execute with deterministic call frames, local scope, and source spans.
- [ ] Typed parameters, return types, and typed containers enforce Godot conversion and conversion-failure rules; the analyzer rejects statically definite incompatible assignments/returns/arguments and missing return paths, while untyped paths perform runtime checks.
- [ ] Call resolution and dispatch cover script functions and baseline native/global call paths established so far, preserving argument evaluation order, reference/container sharing semantics, and stable stack/backtrace context on runtime errors.
- [ ] Scenario fixture actions and oracle-derived goldens cover defaults, varargs, recursion, inference, typed/untyped calls, conversion failures, and argument errors; diagnostics compare normalized severity/phase/path/line/column/function/message.
- [ ] Earlier Stage 1/2 and Stage 3 scenarios and goldens remain valid, repeated runs are byte-identical, and script failures do not alter the project tree or partial script state.
