# 06: ClassDB reflection and supported surface

**What to build:** Godot-compatible class metadata and dynamic dispatch. Generate deterministic `ClassDB` descriptors from the pinned upstream extension API dump covering class names, inheritance, methods, properties, signals, enums, constants, and signatures, checked in with source provenance. Reflection exposes property defaults, type checks, conversions, getters/setters, and method calls through `Variant` and `Callable` with Godot-style arguments and failures. A supported-surface manifest records implemented versus unsupported classes and members, and a machine-readable capability report exposes it. Calls to unsupported surface fail with a stable diagnostic instead of silently succeeding. Add `ConfigFile` and `Gradient` as supported classes and complete the container conformance scenario's packed copy-on-get check: reading `Gradient.colors` returns a copy whose mutation does not change the resource until it is assigned back.

**Blocked by:** 05 (Text scene and resource loading with UIDs)

**Status:** ready-for-agent

- [ ] Generated descriptors are deterministic, checked in with source hash and upstream provenance, and pass a class-surface diff test against the pinned API dump for names, inheritance, methods, properties, signals, enums, constants, and signatures.
- [ ] Conformance scenarios call supported properties and methods by name through public reflection and `Callable` paths, matching oracle conversions, defaults, and failure results.
- [ ] The container aliasing scenario loads a `Gradient`, reads its packed `colors` property, mutates the returned value without reassigning (resource unchanged), reassigns it (resource changed), and matches the oracle.
- [ ] Unsupported classes and members return Godot-style failures with stable diagnostics; loading a project that requires unsupported surface fails explicitly; the capability report accurately lists supported and unsupported surface.
- [ ] The manifest links each supported member to conformance or metadata evidence, and unimplemented members cannot silently succeed.
