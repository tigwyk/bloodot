# 05: Text scene and resource loading with UIDs

**What to build:** Load real text Godot scenes and resources through public APIs and the scenario seam. Parse `.tscn` and `.tres` text documents: headers, external and subresources, Variant literals, resource references, resource UIDs and sidecar UID files with path fallback, and resource identity with `RefCounted`/`Resource` retain-release lifetime. Instantiating and inspecting loaded resources yields their properties and defaults, with shared resource references preserved. Malformed documents and unsupported inputs fail explicitly before exposing partial content: binary `.res`/`.scn`, unknown classes or resource types, newer config versions or feature tags, and missing dependencies. UID resolution may use Bloodot's cache and never modifies the project or Godot's editor cache.

**Blocked by:** 04 (Project settings, VFS, user data, and cache)

**Status:** resolved

- [x] A conformance scenario loads text `.tscn` and `.tres` fixtures containing subresources, external text resources, UID references, and path fallbacks, and snapshots resource properties matching the oracle.
- [x] Resource identity and retain/release behavior is observable through public validity/reference APIs and weak references, matches the oracle for shared resources, and never exposes partially initialized resources.
- [x] Binary resources, unknown class or resource types, missing dependencies, unsupported feature tags, and newer config versions fail with stable diagnostics and nonzero status.
- [x] Parsing handles escaping, dotted names, and edge values; a malformed-input corpus yields diagnostics or failures, never traps or crashes.
- [x] The loader is read-only against `res://`, stores any UID index only in Bloodot's cache, and does not depend on Godot's editor cache format.

## Comments

- Resolved on `integration/godot-stage-1`: `formats/scene.blood`, `formats/resource_text.blood`, and `runtime/resources.blood` parse `.tscn`/`.tres`, UID headers/sidecars and path fallback, Retain/Release lifecycle, and transactional dependencies. Resource/load scenarios match the oracle; malformed corpus and overflowing attributes fail with stable diagnostics; binary `.res`/`.scn` are rejected before reads with `resource.binary_unsupported` and no host-path leakage.
