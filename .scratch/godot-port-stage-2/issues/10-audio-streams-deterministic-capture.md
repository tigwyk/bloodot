# 10: Audio streams, deterministic playback, and audio capture

**What to build:** WAV and FLAC audio resources load/import and play through `AudioStreamWAV`, `AudioStreamFLAC`, and `AudioStreamPlayer` with deterministic fixed-frame mixing, observable playback position and `finished` timing, and canonical WAV audio capture compared against the pinned Godot movie-writer profile.

**Blocked by:** 01 (Centralize supported scene/resource validation), 02 (Capture seam and deterministic root viewport rendering), 04 (Image resources, source image import, and cache)

**Status:** resolved

- [x] WAV and FLAC sources decode through Blood's audio/FLAC packages with sample-rate/channel/format metadata, loop fields, and explicit limit/malformed/unsupported-format diagnostics; OGG/MP3/ADPCM and unsupported containers are rejected explicitly.
- [x] Audio source import uses the shared content-addressed cache and `.import` option handling from the image-import slice, rebuilding corrupt entries atomically and leaving the project unchanged.
- [x] `AudioStreamWAV`, `AudioStreamFLAC`, and `AudioStreamPlayer` expose their supported properties, methods, and `finished` signal through reflection, including stream, volume/linear volume, pitch, playing, autoplay, stream pause, playback position, play/stop/seek, loop behavior, and Master-bus routing.
- [x] Playback mixes exactly `mix_rate / fixed_fps` sample frames per fixed frame using project `audio/driver/mix_rate` (default 44100), advances playback position from consumed samples, and emits `finished` on the correct frame boundary; headless runs use a dummy sink.
- [x] An audio-capture scenario action writes a canonical 32-bit PCM stereo WAV sidecar and normalized trace metadata (name/frame/rate/channels/sample count/format, no sample payload); golden comparison decodes both sides and reports rate/channel/sample-count mismatches, max delta, and over-tolerance sample count/ratio.
- [x] The oracle driver captures comparable WAV audio through the pinned Godot PNG+WAV movie profile, regenerates explicitly with provenance, and compares with declared exact/tolerance policy; offline tests require no audio device.
- [x] Repeated fixed-fps runs produce byte-identical traces and WAV sidecars; invalid streams/players fail cleanly; supported-surface metadata and provenance record the audio surface and evidence.

## Comments

- Resolved on `integration/godot-stage-2`: WAV/FLAC import and playback with deterministic `mix_rate / fixed_fps` sample budgeting, `AudioStreamWAV`/`AudioStreamFLAC`/`AudioStreamPlayer` reflection and timing, canonical stereo WAV captures with exact oracle comparison via pinned Godot's movie-writer profile, and synthetic FLAC/import diagnostics marked as Bloodot-only evidence.
