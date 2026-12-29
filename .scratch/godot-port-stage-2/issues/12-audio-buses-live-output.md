# 12: Audio buses, bus layout, and live audio output

**What to build:** Text `AudioBusLayout` resources define Master and named audio buses with volume/mute/solo/bypass and direct routing, `AudioServer` exposes the supported bus controls, and windowed runs optionally send deterministically mixed blocks to the host audio device without device timing ever feeding back into engine state.

**Blocked by:** 03 (Windowed run, display settings, and window host), 10 (Audio streams, deterministic playback, and audio capture)

**Status:** resolved

- [x] Text `AudioBusLayout` resources load Master plus named buses with supported send/direct routing, volume, mute, solo, and bypass properties; unsupported bus/effect types fail with explicit diagnostics.
- [x] `AudioServer` exposes supported bus lookup/count/name/send/volume/mute/solo/bypass controls through reflection, and `AudioStreamPlayer` named-bus routing mixes through the bus graph deterministically.
- [x] Audio mixing through buses produces measured WAV captures compared against the pinned oracle, including muted/soloed/bus-volume cases and the exact per-frame sample budget.
- [x] Windowed runs can deliver mixed audio blocks to the host audio adapter asynchronously; dropped, late, or unavailable device blocks never alter engine state, playback position, `finished` timing, or deterministic captures.
- [x] `--audio-driver dummy|system` and headless dummy-sink behavior are validated; unsupported audio driver names and output-affecting audio settings fail with unsupported-feature diagnostics and the documented exit status.
- [x] Headless contract tests cover bus loading/routing, live-sink buffering, device failure isolation, and CLI validation without requiring a real audio device.
- [x] Existing audio-capture determinism and Stage 1 tests remain unchanged; supported-surface metadata and provenance record bus/audio-server evidence.

## Comments

- Resolved on `integration/godot-stage-2`: text `AudioBusLayout` and `AudioServer` bus controls, deterministic named-bus mixing matching oracle captures, isolated windowed live audio adapter with bounded async buffering, `--audio-driver dummy|system` validation, and headless isolation tests. Live device output itself is contract-tested through dummy/memory sinks; real hardware output was not asserted.
