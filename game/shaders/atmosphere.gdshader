shader_type canvas_item;
render_mode unshaded;
uniform float strength : hint_range(0.0, 1.0) = 0.5;
uniform float night : hint_range(0.0, 1.0) = 0.0;
uniform float mist : hint_range(0.0, 1.0) = 0.0;
uniform float sun : hint_range(0.0, 1.0) = 0.0;
void fragment() {
    vec2 p = UV;
    float edge = smoothstep(0.27, 0.71, length((p - vec2(0.5)) * vec2(1.0, 0.85)));
    float cloud = 0.5 + 0.5 * sin(p.x * 11.0 + p.y * 5.0 + TIME * 0.12 + sin(p.y * 8.0 - TIME * 0.08));
    float haze = mist * (0.025 + 0.065 * cloud) * (0.5 + 0.5 * p.y);
    float ray = pow(max(0.0, sin((p.x + p.y * 0.38) * 21.0 + TIME * 0.08)), 12.0) * (1.0 - p.y) * sun * 0.075;
    float vignette = edge * (0.09 + 0.09 * night);
    vec3 tint = mix(vec3(0.09, 0.08, 0.14), vec3(0.04, 0.06, 0.15), night);
    float a = vignette + haze + ray;
    vec3 rgb = (tint * vignette + vec3(0.60, 0.70, 0.75) * haze + vec3(1.0, 0.83, 0.53) * ray) / max(a, 0.0001);
    COLOR = vec4(rgb, clamp(a * strength, 0.0, 0.35));
}
