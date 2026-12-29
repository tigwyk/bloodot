# 05: Script classes, inheritance, properties, annotations, and static/abstract members

**What to build:** GDScript classes behave like Godot 4.9: class declarations with `extends` of supported native or script bases, inner classes, member variables/constants/enums, static variables and methods, abstract classes and abstract members, `super` calls, property getters/setters and defaults, construction order (`_static_init`, base initialization, member defaults, `_init`), and annotation parsing/validation/reflection including export/onready/abstract/tool/icon/RPC metadata and warning annotations. Invalid bases, inheritance cycles, abstract instantiation, and inapplicable annotations fail with stable diagnostics; class behavior and metadata are covered by fixtures and oracle goldens.

**Blocked by:** 04 (Functions, calls, and script typing rules)

**Status:** resolved

- [x] Classes, `extends` (supported native and script bases), inner classes, constants/enums/member variables, static variables/methods, abstract classes/members, and `super` calls parse, analyze, compile, and execute with Godot inheritance and base-type validation rules. **Partial:** explicit bases and script inheritance work; default implicit `RefCounted` script-class bases remain unsupported (inner classes need a supported explicit base), and script-class `is`/`as` type checks are not yet wired into VM type dispatch.
- [x] Property getters/setters, defaults, exported property metadata, and initialization order (`_static_init` once before first use, base initialization, member defaults, `_init`) match Godot; abstract classes and invalid construction paths are rejected deterministically.
- [x] Annotations are parsed and validated against Godot annotation rules; runtime-relevant semantics for `@export*`, `@abstract`, `@tool`, and warning annotations are implemented, while metadata-only annotations are reflected and invalid/unknown/inapplicable annotations produce diagnostics. `@onready` is parsed, validated, and reflected here but its initialization timing is delivered in lifecycle integration.
- [x] Script class metadata/reflection exposes base script/native base, methods, properties, signals, constants, inner classes, flags, and abstract/tool metadata needed by later script/resource reflection slices.
- [x] Scenario fixture actions and oracle-derived goldens cover classes, inheritance, statics, abstract members, properties, annotations, construction order, and invalid class programs; previous scenarios/goldens remain valid, deterministic, and project-immutable. **Partial:** `script-classes-analysis` is a labeled Bloodot runtime golden due to the known oracle diagnostic phase/column normalization limitation.

## Comments

- Resolved on `integration/godot-stage-3`: added classes/inheritance (including external script bases), inner classes, `super`, static members, abstract members, properties, annotations, construction/static-init order, V3 module serialization, and runtime class dependency compilation. Added `fixtures/script-classes` with oracle-derived runtime/static goldens and a labeled Bloodot-only analysis golden; 269 tests pass. Follow-ups: default `RefCounted` script bases, script-class `is`/`as` dispatch, and advisory lint cleanup remain for later slices/final gate.
