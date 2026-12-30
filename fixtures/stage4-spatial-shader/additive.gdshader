shader_type spatial;
render_mode blend_add, unshaded, cull_disabled;

uniform vec4 glow : source_color = vec4(1.0, 0.5, 0.1, 1.0);

void fragment() {
    ALBEDO = glow.rgb * (1.0 - UV.y);
    ALPHA = 0.75;
}
