shader_type canvas_item;
uniform sampler2D water_mask : filter_nearest, repeat_disable;
uniform float strength : hint_range(0.0, 1.0) = 0.6;
varying vec2 world_px;
void vertex() {
    world_px = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}
void fragment() {
    vec4 base = COLOR;
    float water = texture(water_mask, UV).r;
    vec2 cell = fract(UV * 16.0);
    float border = smoothstep(0.02, 0.22, min(min(cell.x, 1.0-cell.x), min(cell.y, 1.0-cell.y)));
    vec2 p = floor(world_px / 2.0) * 2.0;
    float wave = sin(p.y * 0.18 + sin(p.x * 0.085 + TIME * 0.6) * 1.7 + TIME * 1.7);
    float ripple = pow(max(wave, 0.0), 12.0);
    float glint = 0.5 + 0.5 * sin(p.x * 0.11 - TIME * 0.85);
    float blend = water * border * strength;
    vec3 shine = vec3(0.12, 0.21, 0.25) * ripple * glint;
    COLOR = vec4(clamp(base.rgb + shine * blend, vec3(0.0), vec3(1.0)), base.a);
}
