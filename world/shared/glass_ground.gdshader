shader_type spatial;
render_mode cull_back;
// Mặt đất R10 Sa Mạc Gương Vỡ. COLOR: r = đường mòn, g = dốc (đá sa thạch lộ), b = cát hoá kính, a = cỏ ốc đảo.

varying vec3 world_position;
varying vec4 tint;

// Băm số nguyên: hàm sin ở toạ độ lớn cho kết quả lệch giữa hai ô kề nhau (vân kính bị đứt thành sọc).
float hash(vec2 p) {
    uvec2 q = uvec2(ivec2(p));
    uint h = q.x * 1597334677u ^ q.y * 3812015801u;
    h = (h ^ (h >> 16u)) * 1597334677u;
    h ^= h >> 15u;
    return float(h & 65535u) / 65535.0;
}
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Mảng kính vỡ: x = khoảng cách tới vết nứt, y = số ngẫu nhiên của mảng.
vec2 shards(vec2 p) {
    vec2 cell = floor(p);
    vec2 f = fract(p);
    float first = 8.0;
    float second = 8.0;
    float id = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 g = vec2(float(x), float(y));
            float h = hash(cell + g);
            vec2 r = g + vec2(h, fract(h * 57.3)) - f;
            float d = dot(r, r);
            if (d < first) { second = first; first = d; id = h; }
            else if (d < second) { second = d; }
        }
    }
    return vec2(sqrt(second) - sqrt(first), id);
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    tint = COLOR;
}

void fragment() {
    vec2 at = world_position.xz;
    float patch = noise(at * 0.14) * 0.7 + noise(at * 0.8) * 0.3;
    float grain = noise(at * 4.0);
    // Gợn cát theo gió.
    float ripple = 0.5 + 0.5 * sin((at.x * 0.8 + at.y * 1.5) * 2.4 + noise(at * 0.35) * 7.0);
    vec3 sand = mix(vec3(0.72, 0.50, 0.30), vec3(0.86, 0.66, 0.42), patch);
    sand *= 0.95 + 0.07 * ripple * (1.0 - tint.g);
    vec3 rock = mix(vec3(0.52, 0.32, 0.24), vec3(0.66, 0.43, 0.30), step(0.5, fract(world_position.y * 0.55 + patch * 0.4)));
    vec3 packed = mix(vec3(0.62, 0.45, 0.30), vec3(0.70, 0.53, 0.36), grain);
    vec3 grass = mix(vec3(0.33, 0.47, 0.22), vec3(0.46, 0.58, 0.28), patch);
    vec3 color = mix(sand, rock, tint.g * 0.9);
    color = mix(color, grass, tint.a);
    color = mix(color, packed, tint.r * 0.75);
    vec2 sh = shards(at * 0.55);
    vec3 pane = mix(vec3(0.16, 0.42, 0.50), vec3(0.42, 0.72, 0.74), sh.y);
    float crack = 1.0 - smoothstep(0.02, 0.09, sh.x);
    pane = mix(pane, vec3(0.80, 0.62, 0.98), crack * 0.75);
    float g = tint.b * (1.0 - tint.r * 0.25);
    g = smoothstep(0.35, 0.65, g + (sh.y - 0.5) * 0.35);
    color = mix(color, pane, g);
    ALBEDO = color;
    ROUGHNESS = mix(0.92, 0.18 + 0.25 * sh.y, g);
    SPECULAR = mix(0.15, 0.6, g);
    EMISSION = vec3(0.45, 0.25, 0.75) * crack * g * 0.35;
}
