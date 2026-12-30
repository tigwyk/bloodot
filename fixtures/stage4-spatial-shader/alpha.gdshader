shader_type spatial;
render_mode blend_mix, cull_disabled;

uniform float alpha_gain : hint_range(0.0, 1.0) = 0.65;
uniform vec4 wash : source_color = vec4(0.2, 0.8, 1.0, 1.0);

void fragment() {
    ALBEDO = wash.rgb;
    ALPHA = alpha_gain * (0.5 + 0.5 * UV.x);
    ROUGHNESS = 0.2;
}
