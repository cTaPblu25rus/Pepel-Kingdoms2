shader_type canvas_item;
uniform float strength : hint_range(0.0, 3.0) = 0.0;
void vertex() {
    float phase = MODEL_MATRIX[3].x * 0.017 + MODEL_MATRIX[3].y * 0.009;
    float top = pow(1.0 - UV.y, 1.8);
    VERTEX.x += (sin(TIME * 1.6 + phase) + 0.28 * sin(TIME * 3.7 + phase * 1.7)) * strength * top;
}
