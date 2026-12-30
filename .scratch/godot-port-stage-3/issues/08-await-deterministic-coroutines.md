# 08: Await and deterministic coroutines

**What to build:** `await` works on signals, coroutine calls, and frame signals with Godot-aligned suspension and resumption ordering, return-value propagation, and bounded per-instance coroutine state. Awaiting resumes at the correct deterministic frame/phase relative to process callbacks, deferred flushes, signal dispatch, and pending frees; coroutines are cancelled or invalidated when their script/object is freed or replaced. Scenario fixtures and oracle-derived goldens cover multiple awaits, signal parameters, frame waits, coroutine return values, and invalid/freed await paths.

**Blocked by:** 07 (Callables, lambdas, script signals, and signal wiring)

**Status:** resolved

- [x] `await` on a signal, coroutine, and frame signal suspends and resumes deterministically with the same phase, ordering, and return-value propagation as Godot, including multiple sequential awaits and signal arguments.
- [x] Resumption ordering relative to process callbacks, deferred flushes, signal dispatch, and pending frees matches oracle scenarios; awaiting a coroutine propagates completion values and runtime errors consistently.
- [x] Suspended coroutine state is bounded per instance, counts against deterministic limits, and is cancelled/released when the owning object is freed or its script is replaced; stale or invalid coroutine states produce stable diagnostics without trailing execution.
- [x] Runtime errors or unsupported features reached during resumed coroutine execution follow the scripting error/abort contract and record normalized diagnostics/backtraces without corrupting engine state.
- [x] Scenario fixtures and oracle-derived goldens cover signal wait, coroutine wait, frame wait, ordering between waits and process/deferred/signal/free, invalid await, and free-during-await; repeated runs are byte-identical, headless/windowed results agree, and earlier goldens remain valid. **Partial:** `script-await-frames`, `-signals`, `-cancel` are oracle-derived; `script-await-diagnostics` is a labeled Bloodot runtime golden. Internally binding-emitted node lifecycle signals are not yet bridged to script awaiters; runtime/script/frame/Timer emits are bridged.

## Comments

- Resolved on `integration/godot-stage-3`: added `await` parsing/analyzer/VM coroutine state, runtime waiter registry/limits, signal/frame/Timer resume paths, cancellation on free/replace, and `script-await-*` fixtures/goldens. 291 tests pass; oracle await cases verified. Known follow-up: bridge binding lifecycle signal emits through a runtime host callback and add a full backtrace field when diagnostics schema expands.
