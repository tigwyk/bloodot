# 14: Global `class_name` class cache resolution

**What to build:** Global `class_name` resolution matches Godot's read-only `global_script_class_cache.cfg` semantics. Bloodot parses the class/path/base/language/abstract/tool entries, registers global classes before dependent scripts compile, and matches Godot for complete, missing, malformed, and stale caches—never scanning project `.gd` sources or repairing missing entries. Fixtures using global classes include oracle-generated cache files checked in read-only with provenance; scenarios and goldens cover resolution, reflection, undeclared errors, and stale-path/base failures.

**Blocked by:** 05 (Script classes, inheritance, properties, annotations, and static/abstract members), 09 (Script resources, reflection, `preload`/`load`, and UID/binary references)

**Status:** ready-for-agent

- [ ] A complete `global_script_class_cache.cfg` is parsed read-only and registers global class names, paths, base classes, languages, abstract/tool flags before dependent scripts compile; references resolve to the same script classes and reflection metadata as Godot.
- [ ] A missing or malformed cache leaves the global registry empty and produces Godot-compatible undeclared-identifier/load failures; stale entries are trusted as Godot trusts them and fail on the referenced path/base rather than being silently repaired or falling back to source scanning.
- [ ] The global class cache is the only `.godot` input read; `.godot` UID/import/editor caches remain unread and `.godot` is never written; cache-derived registration uses Bloodot's isolated cache without modifying project files.
- [ ] Fixtures that exercise global classes include oracle-generated cache files checked in with origin/upstream/version/generator/license/digest provenance; scenarios/goldens cover complete, missing, malformed, and stale caches with normalized diagnostics.
- [ ] Text/binary scene and script references through global classes behave consistently, repeated runs are deterministic, and earlier Stage 1/2/3 scenarios and goldens remain valid.
