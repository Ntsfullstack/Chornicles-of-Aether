shader_type spatial;
render_mode cull_back;
// Mặt đất R9 Đồng Tuyết. COLOR: r = đường mòn (tuyết nén xám), g = dốc (đá lộ), b = phủ tuyết (bờ biển ít tuyết).

varying vec3 world_position;
varying vec3 tint;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    tint = COLOR.rgb;
}

void fragment() {
    vec2 at = world_position.xz;
    float patch = noise(at * 0.18) * 0.7 + noise(at * 0.9) * 0.3;
    float grain = noise(at * 4.0);
    vec3 snow = mix(vec3(0.70, 0.75, 0.84), vec3(0.84, 0.87, 0.93), patch);
    vec3 rock = mix(vec3(0.34, 0.36, 0.42), vec3(0.47, 0.49, 0.55), grain);
    vec3 shore = mix(vec3(0.36, 0.34, 0.30), vec3(0.50, 0.47, 0.40), grain);
    vec3 packed = mix(vec3(0.52, 0.54, 0.60), vec3(0.61, 0.62, 0.68), grain);
    vec3 color = mix(shore, snow, tint.b);
    color = mix(color, rock, tint.g * 0.85);
    color = mix(color, packed, tint.r * 0.8);
    ALBEDO = color;
    ROUGHNESS = mix(0.55, 0.9, tint.g);
    SPECULAR = 0.35 * tint.b;
}
