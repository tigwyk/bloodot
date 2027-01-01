# Stage 6 Compatibility Corpus

This directory is the checked-in, offline compatibility corpus used by the
tier-one release gate. It contains untouched upstream Godot demo projects in
their original project layout, except for excluded non-runtime material.

## Upstream Provenance and License

- Repository: `https://github.com/godotengine/godot-demo-projects`
- Branch: `master`
- Pinned commit: `64e8cd6dd1495acf1dfa1461d632b9b18abeab0e`
- License: MIT (`corpus/LICENSE.md`, also recorded in
  `THIRD_PARTY_NOTICES.md`)
- Imported: `2026-12-30`
- Exclusions: `screenshots/`, `.git/`, `.godot/`

`corpus/manifest.json` is the machine-readable provenance record. Each entry
records the upstream project path (`source`), priority (`p0` or `p1`),
coverage focus, and local README (`readme`). Copied projects retain their
upstream `README.md` files alongside the imported project files. The corpus is
copied without modification; runs must leave every project tree unchanged.

| Project | Upstream path | Priority | Focus |
| --- | --- | --- | --- |
| `pong` | `2d/pong` | P0 | 2D, gameplay, input, audio, basic UI |
| `dodge-the-creeps` | `2d/dodge_the_creeps` | P0 | 2D, gameplay, animation, audio, basic UI, input |
| `kinematic-character-3d` | `3d/kinematic_character` | P0 | 3D, physics, camera, input |
| `input-mapping` | `gui/input_mapping` | P0 | input, GUI, file I/O, project settings |
| `autoload` | `loading/autoload` | P0 | autoloads, scene switching, resource loading |
| `serialization` | `loading/serialization` | P0 | file I/O, JSON, ConfigFile, basic GUI |
| `control-gallery` | `gui/control_gallery` | P0 | GUI widgets, containers, themes |
| `os-test` | `misc/os_test` | P0 | OS, display server, time, logging, display |
| `multiplayer-pong` | `networking/multiplayer_pong` | P0 | ENet API, deterministic multiplayer loopback, 2D |

## Gate Contract

Run the gate from the repository root:

```sh
scripts/run-corpus.sh --gate --bloodot <bloodot-binary> --out /tmp/corpus-report.json
```

For every project the runner invokes strict validation (`project validate
--path <project>`) and headless execution (`run --headless --quit-after 5
--fixed-fps 60 --seed 0`), records the first diagnostic and trace count, checks
that the project tree hash is unchanged, repeats the strict run with an
independent cache to verify byte-identical traces, and writes a deterministic
report containing no absolute host paths or timestamps.

- **P0 projects** must validate and run with exit 0, emit a trace ending with
  `run_finished` frames 5, be deterministic across repeated runs, and leave
  the project tree unchanged.
- **P1 projects** must fail cleanly with exit 3 at both validate and run with a
  stable `bloodot: <code>:` unsupported diagnostic matching the documented
  `gate.p1.expectations` code in `corpus/manifest.json` (not a parser/analyzer or
  setting crash) and no misleading success trace. The runner retains this
  contract; the current corpus has no P1 projects (`gate.p1.expectations` is `{}`).
- `corpus/report.json` is the checked-in fresh report used by
  `scripts/tier-one.sh`; a gate failure names the offending project and first
  diagnostic.

The runner also keeps the diagnostic settings-probe layer (copying a project
and removing only `project.setting_unsupported` settings) in its report. Probe
results never claim support for unmodified projects.

Known normalization and divergence details (asset import options, renderer,
physics engine, and physics interpolation) are documented in
`.scratch/godot-port-stage-6/compatibility-report.md` and `README.md`.
