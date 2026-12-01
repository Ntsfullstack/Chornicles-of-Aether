shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Đỉnh Tinh Tú (R4): cỏ núi ở chân, đá xám xanh trên vách dốc, tuyết từ SNOW_LINE trên mặt phẳng,
// đường mòn sỏi (COLOR.r bake theo khoảng cách tới đường), COLOR.g = độ dốc mượt đã bake. Màu khai báo source_color (sRGB).

uniform vec4 grass_a : source_color = vec4(0.42, 0.55, 0.33, 1.0);
uniform vec4 grass_b : source_color = vec4(0.33, 0.45, 0.29, 1.0);
uniform vec4 heath : source_color = vec4(0.52, 0.50, 0.36, 1.0);
uniform vec4 rock_a : source_color = vec4(0.46, 0.47, 0.50, 1.0);
uniform vec4 rock_b : source_color = vec4(0.32, 0.33, 0.37, 1.0);
uniform vec4 gravel : source_color = vec4(0.60, 0.55, 0.47, 1.0);
uniform vec4 snow_col : source_color = vec4(0.80, 0.84, 0.90, 1.0);
uniform vec4 snow_shade : source_color = vec4(0.62, 0.69, 0.81, 1.0);
uniform float snow_line = 21.0;

varying vec3 world_pos;
varying float road;
varying float steep_v;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p *= 2.1;
        a *= 0.5;
    }
    return v;
}

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    road = COLOR.r;
    steep_v = COLOR.g;
}

void fragment() {
    vec2 p = world_pos.xz;
    float n = fbm(p * 0.16);
    float n2 = fbm(p * 0.85 + 31.0);

    // Cỏ núi chuyển dần sang thảm thạch nam vàng úa khi lên cao.
    vec3 grass = mix(grass_b.rgb, grass_a.rgb, smoothstep(0.3, 0.65, n));
    grass = mix(grass, heath.rgb, smoothstep(12.0, 20.0, world_pos.y + n * 4.0) * 0.7);
    // Đá: vân ngang theo độ cao (vách bậc thang).
    float strata = noise(vec2(p.x * 0.25 + p.y * 0.25, world_pos.y * 2.2));
    vec3 rock = mix(rock_b.rgb, rock_a.rgb, strata) * (0.9 + 0.2 * n2);
    float steep = smoothstep(0.3, 0.75, steep_v + (n2 - 0.5) * 0.35);
    vec3 col = mix(grass, rock, max(steep, smoothstep(0.62, 0.8, n2) * 0.35));
    // Tuyết: nằm trên mặt phẳng, phía trên đường tuyết; vách dốc chỉ đọng ít.
    float snow = smoothstep(snow_line - 1.5, snow_line + 4.0, world_pos.y + (n - 0.5) * 6.0);
    snow *= mix(1.0, 0.25, steep);
    vec3 snow_c = mix(snow_shade.rgb, snow_col.rgb, smoothstep(0.35, 0.7, n2));
    col = mix(col, snow_c, snow);
    // Đường mòn sỏi, viền răng cưa theo noise; lên cao đường cũng phủ tuyết mỏng.
    float path = smoothstep(0.35, 0.65, road + (n2 - 0.5) * 0.45);
    vec3 trail = gravel.rgb * (0.88 + 0.24 * noise(p * 3.5));
    trail = mix(trail, snow_c, snow * 0.45);
    col = mix(col, trail, path);
    ALBEDO = col;
    ROUGHNESS = 0.95;
}

void light() {
    // Cùng công thức với đất làng/rừng để độ sáng khớp.
    float ndl = dot(NORMAL, LIGHT);
    float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
    DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
