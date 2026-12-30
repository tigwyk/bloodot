shader_type spatial;

uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.7, 1.0);
uniform float gain : hint_range(0.0, 4.0) = 1.0;
uniform sampler2D albedo_tex : filter_nearest, repeat_enable;
varying vec3 local_pos;

void vertex() {
    local_pos = VERTEX;
    VERTEX = VERTEX + NORMAL * (sin(UV.x * 3.14159) * 0.05);
}

void fragment() {
    vec4 tex = texture(albedo_tex, UV);
    float shade = 0.82 + 0.18 * clamp(local_pos.y * 0.5 + 0.5, 0.0, 1.0);
    ALBEDO = tex.rgb * tint.rgb * gain * shade;
    METALLIC = 0.35;
    ROUGHNESS = 0.4;
    EMISSION = vec3(0.02, 0.01, 0.0);
}
