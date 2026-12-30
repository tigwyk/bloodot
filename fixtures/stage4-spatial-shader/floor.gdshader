shader_type spatial;

uniform vec4 base_color : source_color = vec4(0.55, 0.6, 0.7, 1.0);
uniform float grid_scale : hint_range(0.0, 16.0) = 4.0;
uniform float gain : hint_range(0.0, 4.0) = 1.0;

void fragment() {
    vec2 cell = floor(UV * vec2(grid_scale, grid_scale));
    float checker = mod(cell.x + cell.y, 2.0);
    ALBEDO = mix(base_color.rgb * 0.55, base_color.rgb, checker) * gain;
    ROUGHNESS = 0.85;
    METALLIC = 0.0;
}
