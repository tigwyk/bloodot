# 15: Autoload singletons

**What to build:** Project `[autoload]` and `[autoload_prepend]` settings load script and PackedScene singletons in Godot order with the singleton `*` marker, Node base-type validation, global availability before dependent scripts compile, and normal enter/ready/process/exit lifecycle. Invalid names, duplicates, missing/bad paths, unsupported resource types, invalid base types, compile failures, and scene load failures reject startup transactionally before the main scene or partial autoload globals are exposed.

**Blocked by:** 09 (Script resources, reflection, `preload`/`load`, and UID/binary references), 10 (Script attachment, scene property overrides, and stored connections), 11 (Script node lifecycle, processing, and `@onready`/`%UniqueName`), 14 (Global `class_name` class cache resolution)

**Status:** ready-for-agent

- [ ] Project autoload settings parse and validate `[autoload]` and `[autoload_prepend]` entries, ordering/prepend rules, singleton markers, script and PackedScene targets, and the Node base-type requirement; unsupported types/settings and invalid names produce stable diagnostics.
- [ ] Autoload globals are available to dependent scripts before compilation/execution; autoload objects enter the root in Godot order, resolve global class/script dependencies, and follow enter/ready/process/exit lifecycle matching oracle scenarios.
- [ ] Duplicate names, bad/missing paths, invalid bases, compile failures, and scene load failures fail project startup transactionally before partial autoloads, global state, or main-scene nodes are exposed.
- [ ] Scenario fixtures and oracle-derived goldens cover script and scene autoloads, prepend/order interactions, dependencies, valid lifecycle, and invalid transactional cases; normalized traces/diagnostics compare offline.
- [ ] Documentation, supported-surface metadata, and evidence describe autoload support and limitations; repeated runs are deterministic, project trees remain byte-for-byte unchanged, and earlier scenarios/goldens remain valid.
