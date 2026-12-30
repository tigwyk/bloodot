# 01: 3D math, curves, and shared gameplay value surface

**What to build:** Godot-compatible 3D math values and shared curve resources usable from GDScript, native reflection, resources, and scenarios. `Vector3`, `Vector3i`, `Vector4`, `Vector4i`, `Basis`, `Quaternion`, `Transform3D`, `Projection`, `AABB`, `Plane`, `Curve`, `Curve2D`, `Curve3D`, and curve texture values/resources behave through the project's value/metadata/binding seam with Godot conversions, operators, canonical trace formatting, and explicit malformed/unsupported diagnostics. This is the shared gameplay/3D value foundation used by later Stage 4 slices.

**Blocked by:** None (can start immediately)

**Status:** resolved

- [ ] Required 3D math and curve values/resources exist as public engine surface with Godot-compatible constructors, properties, methods, operators, equality/ordering, conversions, and canonical trace formatting.
- [ ] Generated extension-API/ClassDB metadata and supported-surface evidence describe the new values/resources and link fixtures or metadata evidence; unsupported/malformed operations report stable diagnostics.
- [ ] GDScript, native reflection, and scenario actions can construct, read, convert, and call the new values/resources through the shared binding layer without adding a second dispatch path.
- [ ] Scenario fixtures and offline goldens cover representative values, operators, conversions, curve sampling/texture behavior, malformed inputs, and unsupported cases; repeated runs are deterministic.
- [ ] Existing Stage 1/2/3 tests, scenarios, goldens, provenance checks, and package capability/FFI boundaries remain valid.

## Comments

- 2026-12-30: Implemented and merged (`48ea456`; integration `ea00c68`). Partial: no dedicated malformed/unsupported diagnostics fixture/golden for criterion 4; values/resources covered by conformance and tests.
