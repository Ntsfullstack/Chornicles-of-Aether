shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform bool boat = false;

void vertex() {
    // One phase per instance. Rotate around the waterline so the hull stays rigid.
    float phase = dot(MODEL_MATRIX[3].xz, vec2(0.69, 0.41));
    float swell = sin(TIME * 1.45 + phase);
    float roll = sin(TIME * 1.84 + phase) * (boat ? 0.036 : 0.023);
    float pitch = swell * (boat ? 0.015 : 0.019);
    float line = boat ? 0.22 : 0.0;
    VERTEX.y -= line;
    vec2 slope = vec2(pitch, roll);
    // Small-angle approximation, under 2.1 degrees per axis.
    float lift = dot(VERTEX.xz, slope);
    VERTEX.xz -= slope * VERTEX.y;
    VERTEX.y += line + lift + swell * (boat ? 0.024 : 0.012);
    float tilt = dot(NORMAL.xz, slope);
    NORMAL.xz -= slope * NORMAL.y;
    NORMAL.y += tilt;
}

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 0.87;
}
