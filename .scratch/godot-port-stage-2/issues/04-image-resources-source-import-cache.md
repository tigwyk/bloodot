# 04: Image resources, source image import, and cache

**What to build:** Image and texture resources load from source PNG, JPEG, BMP, and static WebP files and are observable through reflection, with source images imported into Bloodot's own isolated content-addressed cache rather than Godot's editor cache. `Image`, `Texture2D`, `ImageTexture`, and `CompressedTexture2D` support the Stage 2 texture creation, inspection, and update behavior needed by rendering.

**Blocked by:** 01 (Centralize supported scene/resource validation)

**Status:** resolved

- [x] `Image` supports construction, dimensions/format queries and conversions, pixel get/set/clear/fill/copy/diff operations, and PNG encode/decode claimed by the supported surface, with pixel data normalized to defined RGBA-capable formats.
- [x] Static PNG, JPEG, BMP, and WebP sources decode through Blood's image package with size/pixel caps and stable diagnostics for malformed, truncated, unsupported, animated, or oversized inputs; failures expose no partial resource.
- [x] `Texture2D`, `ImageTexture`, and `CompressedTexture2D` expose dimensions and filter/repeat hints, support `create_from_image` and `update`, and participate in resource identity, lifetime invalidation, and reflection snapshots.
- [x] Scene and resource references to imported source images resolve through Bloodot's cache using `.import` sidecar parameters where supported; unsupported output-affecting sidecar options fail explicitly with import diagnostics.
- [x] Cache entries are deterministic and keyed by source content hash, importer identity/version, runtime version, and normalized options; writes are atomic temp-and-rename, corrupt/truncated/version-mismatched entries rebuild cleanly, and concurrent runs with distinct cache directories stay isolated.
- [x] The project tree and Godot's `.godot/imported` directory are neither read as Bloodot cache nor modified; the project remains byte-for-byte unchanged after imports and runs.
- [x] Scenario tests and goldens observe image/texture properties, pixel operations, import hit/rebuild/corruption/isolation behavior, and diagnostics; supported-surface metadata links every introduced class/member to evidence.

## Comments

- Resolved on `integration/godot-stage-2`: `Image`/`Texture2D`/`ImageTexture`/`CompressedTexture2D` with png/jpeg/bmp/webp decoding, pixel operations, limits/diagnostics, `.import` sidecar parsing, content-addressed isolated cache with atomic writes/corruption rebuild, and reflection/golden evidence. Source-tree immutability and cache isolation are tested.
