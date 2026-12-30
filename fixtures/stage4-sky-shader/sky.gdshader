shader_type sky;
render_mode disable_fog;

uniform vec4 zenith : source_color = vec4(0.05, 0.1, 0.35, 1.0);
uniform vec4 horizon : source_color = vec4(0.85, 0.6, 0.4, 1.0);
uniform float bands : hint_range(1.0, 16.0) = 6.0;
uniform sampler2D pattern : filter_nearest, repeat_enable;

void sky() {
    float t = pow(clamp(EYEDIR.y, 0.0, 1.0), 0.5);
    vec3 base = mix(horizon.rgb, zenith.rgb, t);
    if (EYEDIR.y < 0.0) {
        base = mix(horizon.rgb, vec3(0.08, 0.07, 0.06), clamp(-EYEDIR.y, 0.0, 1.0));
    }
    vec4 p = texture(pattern, SKY_COORDS * vec2(bands, 1.0));
    vec2 grid = floor(vec2(SKY_COORDS.x * 8.0, SKY_COORDS.y * 4.0));
    float stripe = mod(grid.x + grid.y, 2.0);
    COLOR = base * (0.85 + 0.15 * stripe) + p.rgb * 0.05;
    ALPHA = 1.0;
}
