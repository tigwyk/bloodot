# 05: Script classes, inheritance, properties, annotations, and static/abstract members

**What to build:** GDScript classes behave like Godot 4.9: class declarations with `extends` of supported native or script bases, inner classes, member variables/constants/enums, static variables and methods, abstract classes and abstract members, `super` calls, property getters/setters and defaults, construction order (`_static_init`, base initialization, member defaults, `_init`), and annotation parsing/validation/reflection including export/onready/abstract/tool/icon/RPC metadata and warning annotations. Invalid bases, inheritance cycles, abstract instantiation, and inapplicable annotations fail with stable diagnostics; class behavior and metadata are covered by fixtures and oracle goldens.

**Blocked by:** 04 (Functions, calls, and script typing rules)

**Status:** ready-for-agent

- [ ] Classes, `extends` (supported native and script bases), inner classes, constants/enums/member variables, static variables/methods, abstract classes/members, and `super` calls parse, analyze, compile, and execute with Godot inheritance and base-type validation rules.
- [ ] Property getters/setters, defaults, exported property metadata, and initialization order (`_static_init` once before first use, base initialization, member defaults, `_init`) match Godot; abstract classes and invalid construction paths are rejected deterministically.
- [ ] Annotations are parsed and validated against Godot annotation rules; runtime-relevant semantics for `@export*`, `@abstract`, `@tool`, and warning annotations are implemented, while metadata-only annotations are reflected and invalid/unknown/inapplicable annotations produce diagnostics. `@onready` is parsed, validated, and reflected here but its initialization timing is delivered in lifecycle integration.
- [ ] Script class metadata/reflection exposes base script/native base, methods, properties, signals, constants, inner classes, flags, and abstract/tool metadata needed by later script/resource reflection slices.
- [ ] Scenario fixture actions and oracle-derived goldens cover classes, inheritance, statics, abstract members, properties, annotations, construction order, and invalid class programs; previous scenarios/goldens remain valid, deterministic, and project-immutable.
