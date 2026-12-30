# 15: Godot Shading Language front end and `canvas_item` shader evaluation

**What to build:** Supported Godot Shading Language shaders for 2D materials. `Shader`/`ShaderMaterial` resources parse, analyze, and compile to a deterministic reference representation; supported `canvas_item` shaders evaluate uniforms, textures, varyings, functions, control flow, and built-ins through the 2D renderer/capture path. Shader errors and unsupported features report source-located diagnostics.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] `Shader` and `ShaderMaterial` resources load/reflect and expose supported source, modes, parameters, and render priority through scripts and scenarios.
- [ ] The supported `canvas_item` shader subset parses/analyzes/compiles with source locations and evaluates deterministically in 2D rendering and canonical captures.
- [ ] Shader uniforms, textures, varyings, functions, control flow, and declared built-ins integrate with existing `CanvasItem`/`Texture2D`/material rendering through the shared binding path.
- [ ] Malformed/unsupported shader syntax, types, includes, compute/particle features, and deterministic shader/instruction limits report stable diagnostics without partial material state or traps.
- [ ] Scenario fixtures/goldens and focused shader front-end tests cover valid shaders, parameter updates, errors, and limits while preserving earlier scenarios/goldens and pure package boundaries.
