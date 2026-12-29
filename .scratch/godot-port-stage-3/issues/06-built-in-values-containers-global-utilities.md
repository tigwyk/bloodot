# 06: Built-in values, container methods, and global utility functions

**What to build:** GDScript works with Godot's supported built-in value and container surface: constructors, constants, methods, conversions, iteration, and formatting for strings, arrays, dictionaries, packed arrays, vectors, colors, transforms, rects, and related Variant types, including typed containers. Generated checked-in metadata from the pinned Godot `--dump-extension-api` output (`builtin_classes`, `utility_functions`, `global_enums`) with provenance defines the supported surface; global utilities such as print/print-error/warning, range, string conversion, assertions, type queries, instance validity, and common math helpers execute with normalized output/diagnostics. Unsupported built-ins fail explicitly with stable unsupported-feature diagnostics.

**Blocked by:** 04 (Functions, calls, and script typing rules)

**Status:** ready-for-agent

- [ ] Checked-in generated metadata for built-in classes, global utility functions, and global enums is produced from the pinned Godot extension API dump with provenance (generator, commit/version, source hash, license, digest), kept distinct from the ClassDB dump and verified by metadata contract tests.
- [ ] Supported built-in values and containers expose their claimed constructors, constants, enums, methods, conversions, iteration, truthiness/equality, and conversion hooks (`_to_string`) with Godot-compatible behavior; typed arrays/dictionaries enforce element typing and conversions.
- [ ] Supported global utilities cover printing/output, range, string conversion, assertions, type and instance queries, and claimed math helpers; print/error/warning output enters the normalized script output/diagnostic trace path and failures/assertions produce stable diagnostics.
- [ ] Unsupported built-in types, constructors, methods, utilities, and member access fail with explicit `unsupported` diagnostics and the documented exit status rather than silently succeeding.
- [ ] Scenario fixtures and oracle-derived goldens cover built-in operations, typed containers, conversions, printing/utilities, unsupported requests, and edge cases; tests stay offline and display-free, deterministic, and preserve earlier scenarios/goldens.
