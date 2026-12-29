# 07: Callables, lambdas, script signals, and signal wiring

**What to build:** GDScript lambdas and closures capture and execute like Godot; first-class `Callable` and `Signal` values work for script functions, lambdas, script constructors, and bound native methods through the baseline native dispatch path; and signal declarations, emission, connection/disconnection, flags, bound arguments, one-shot/deferred handling, reentrancy, disconnect-on-free, and reflection lists behave like Godot. Scenario fixtures and oracle-derived goldens cover callback and signal wiring end to end.

**Blocked by:** 04 (Functions, calls, and script typing rules), 05 (Script classes, inheritance, properties, annotations, and static/abstract members)

**Status:** ready-for-agent

- [ ] Lambdas compile as closures with Godot capture and reassignment semantics; script functions/methods, lambdas, constructors, and bound native methods produce first-class Callable values supporting bind/unbind/call/callv/deferred behavior and becoming invalid when their receiver is freed.
- [ ] Script-declared signals participate in the existing object signal store with declaration metadata, emit/`signal.emit`, connect/disconnect, connection flags, bound arguments, one-shot removal, deferred dispatch, reentrancy, and disconnect-on-free matching Godot.
- [ ] Callable and Signal values have canonical trace/reflection normalization; invalid connections, missing methods, duplicate/absent connections, and freed receivers produce stable diagnostics without corrupting engine state.
- [ ] Scenario fixtures and oracle-derived goldens cover lambdas/closures, bound and unbound callables, native-bound callables, signals and connections, reentrancy, deferred/one-shot behavior, and free invalidation; unsupported callable/signal members fail explicitly.
- [ ] Earlier Stage 1/2/3 scenarios and goldens remain valid, repeated runs are deterministic, and project trees remain byte-for-byte unchanged.
