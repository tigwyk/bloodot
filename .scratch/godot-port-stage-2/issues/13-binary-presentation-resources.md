# 13: Binary resources for presentation classes

**What to build:** The transactional binary `.res`/`.scn` loader supports all Stage 2 presentation classes/resources claimed by the supported surface (`Sprite2D`, `Camera2D`, `CanvasLayer`, `SubViewport`/`Viewport`, image/texture resources, `AudioStreamWAV`/`AudioStreamFLAC`/`AudioStreamPlayer`, and their supported members), with the same semantics as text loading and oracle-matched presentation captures.

**Blocked by:** 05 (Sprite2D textured rendering), 07 (Camera2D, CanvasLayer, and root stretch framing), 08 (SubViewport offscreen render targets), 09 (Binary `.res`/`.scn` loading for the Stage 1 surface), 10 (Audio streams, deterministic playback, and audio capture)

**Status:** ready-for-agent

- [ ] Binary `.res`/`.scn` files load supported Stage 2 presentation classes, resources, property overrides, subresources/external references, UIDs, owners, groups, unique names, and stored connections with parity to equivalent text resources.
- [ ] Binary presentation scenes run through the normal project/scenario path and produce the same captured frames/audio and reflection state as equivalent text scenes (and match the pinned oracle where captured).
- [ ] Binary files containing unsupported presentation members/classes, invalid property values, unsupported resource types, or unsupported flags fail transactionally with stable diagnostics and expose no partial objects.
- [ ] Malformed binary fixtures for presentation resources cover bad property encodings, bad references, and unsupported classes without traps or project changes.
- [ ] Supported-surface metadata records the binary presentation surface and evidence; existing binary Stage 1 and text tests/goldens remain unchanged.
- [ ] The project tree remains byte-for-byte unchanged after binary loading/import/capture runs.
