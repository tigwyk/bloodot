# 07: Callables, lambdas, script signals, and signal wiring

**What to build:** GDScript lambdas and closures capture and execute like Godot; first-class `Callable` and `Signal` values work for script functions, lambdas, script constructors, and bound native methods through the baseline native dispatch path; and signal declarations, emission, connection/disconnection, flags, bound arguments, one-shot/deferred handling, reentrancy, disconnect-on-free, and reflection lists behave like Godot. Scenario fixtures and oracle-derived goldens cover callback and signal wiring end to end.

**Blocked by:** 04 (Functions, calls, and script typing rules), 05 (Script classes, inheritance, properties, annotations, and static/abstract members)

**Status:** resolved

- [x] Lambdas compile as closures with Godot capture and reassignment semantics; script functions/methods, lambdas, constructors, and bound native methods produce first-class Callable values supporting bind/unbind/call/callv/deferred behavior and becoming invalid when their receiver is freed.
- [x] Script-declared signals participate in the existing object signal store with declaration metadata, emit/`signal.emit`, connect/disconnect, connection flags, bound arguments, one-shot removal, deferred dispatch, reentrancy, and disconnect-on-free matching Godot.
- [x] Callable and Signal values have canonical trace/reflection normalization; invalid connections, missing methods, duplicate/absent connections, and freed receivers produce stable diagnostics without corrupting engine state.
- [x] Scenario fixtures and oracle-derived goldens cover lambdas/closures, bound and unbound callables, native-bound callables, signals and connections, reentrancy, deferred/one-shot behavior, and free invalidation; unsupported callable/signal members fail explicitly. **Partial:** `script-callables-runtime`/`-errors` are oracle-derived; `script-callables-diagnostics` is a labeled Bloodot runtime golden due to oracle diagnostic normalization limitations. Bare `CONNECT_*` constants are supported; fully-qualified `Object.CONNECT_*` constant syntax remains unsupported.
- [x] Earlier Stage 1/2/3 scenarios and goldens remain valid, repeated runs are deterministic, and project trees remain byte-for-byte unchanged.

## Comments

- Resolved on `integration/godot-stage-3`: added lambdas/closures, first-class Callable/Signal values, script method/constructor/native-bound callables, script signal declarations/connections/flags/deferred/bound/one-shot/reentrancy/disconnect-on-free behavior, trace normalization, and `script-callables-*` fixtures/goldens. 283 tests pass; oracle cases verified. Residual: fully-qualified `Object.CONNECT_*` constant syntax and broader native signal reflection surface remain future gaps.
