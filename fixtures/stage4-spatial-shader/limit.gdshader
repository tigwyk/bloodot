shader_type spatial;

uniform float budget : hint_range(0.0, 4.0) = 1.0;

void fragment() {
    float acc = 0.0;
    int i = 0;
    while (i < 1000) {
        acc += budget;
        i++;
    }
    ALBEDO = vec3(acc / 1000.0, 0.25, 0.5);
}
