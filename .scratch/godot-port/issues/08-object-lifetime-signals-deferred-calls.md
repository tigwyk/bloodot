# 08: Object lifetime, signals, and deferred calls

**What to build:** Godot-compatible object lifetime and event delivery. Stable object identity uses handles with tombstones so freed objects remain detectable and unreachable; `is_instance_valid`, `free`, `queue_free`, `RefCounted` lifetime, `WeakRef`, and weak callable behavior match Godot. Signals support declaration, connection and disconnection, connection flags, bound arguments, emission order, and automatic disconnect when the receiver is freed. `Callable` invokes methods through the reflected dispatch path. Deferred calls queue and flush at Godot's flush points, including mutations made while iterating. Stored connections from loaded scenes fire through the same signal path.

**Blocked by:** 07 (PackedScene composition)

**Status:** resolved

- [x] A conformance scenario connects and disconnects signals, exercises one-shot and deferred connection flags, bound arguments, multiple receivers, and emission order; traces match the oracle.
- [x] Freeing or queue-freeing a receiver disconnects its connections and invalidates weak references and callables; emitting or calling cannot observe stale receiver state, and validity checks match the oracle.
- [x] Deferred calls queue and flush at the same frame points as the oracle, including mutations during iteration.
- [x] Stored `.tscn` connections instantiate and fire on matching signals and methods.
- [x] Free and queue-free behavior is observable through public APIs and matches the oracle; no raw pointer crosses the engine API.

## Comments

- Resolved on `integration/godot-stage-1`: `core/objects.blood`, `core/connections.blood`, and `runtime/lifecycle.blood` implement generational handles/tombstones, WeakRef and Callable validity, signal ordering/flags/binding, receiver disconnection, deferred flush points, and stored connections. `signal-delivery`, `lifetime-free`, `deferred-calls`, and `stored-connections` match the oracle; the signal mutation scenario now exercises fresh callables during emission.
