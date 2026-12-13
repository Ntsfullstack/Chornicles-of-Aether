shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Mặt đất Rừng Lam Vụ — dùng CHUNG bảng màu, vân loang và cách chiếu sáng với đất làng
// (prototype/shaders/ground.gdshader) để không có vệt cắt màu ở cổng bắc. Splat quyết định
// vùng: R = cỏ, G = đất/đường mòn, B = đá, A = cát bờ suối.

uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform vec4 grass_a : source_color = vec4(0.369, 0.549, 0.290, 1.0);
uniform vec4 grass_b : source_color = vec4(0.290, 0.471, 0.247, 1.0);
uniform vec4 grass_c : source_color = vec4(0.494, 0.627, 0.333, 1.0);
uniform vec4 dirt_a : source_color = vec4(0.560, 0.360, 0.260, 1.0);
uniform vec4 dirt_b : source_color = vec4(0.440, 0.290, 0.220, 1.0);
uniform vec4 rock : source_color = vec4(0.47, 0.48, 0.49, 1.0);
uniform vec4 sand : source_color = vec4(0.70, 0.62, 0.45, 1.0);

varying vec3 world_pos;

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
}

void fragment() {
    vec2 p = world_pos.xz;
    float n = fbm(p * 0.18);
    float n2 = fbm(p * 0.9 + 17.0);
    vec4 w = texture(splat, UV);
    float total = max(dot(w, vec4(1.0)), 0.001);
    w /= total;

    // Cỏ: 3 tông xanh + vùng sáng tối macro + hạt cọ vẽ tay (giống làng, bớt bệt xanh).
    float macro = fbm(p * 0.055 + 7.3);
    float blade = noise(p * 2.8) * 0.65 + noise(p * 6.8) * 0.35;
    vec3 grass = mix(grass_b.rgb, grass_a.rgb, smoothstep(0.26, 0.64, n * 0.68 + macro * 0.32));
    grass = mix(grass, grass_c.rgb, smoothstep(0.56, 0.82, n2 * 0.65 + macro * 0.35) * 0.52);
    grass *= mix(0.92, 1.07, blade);
    // Đất đường mòn: 2 tông + sỏi lấm tấm (giống làng).
    vec3 dirt = mix(dirt_b.rgb, dirt_a.rgb, smoothstep(0.35, 0.7, n2));
    dirt *= 0.91 + 0.18 * noise(p * 4.0);
    vec3 stone = rock.rgb * (0.88 + 0.24 * noise(p * 2.5));
    // Vách đá: vách tây cạnh lối Đầm Lầy + mọi mặt đá dốc (pháp tuyến thế giới từ đạo hàm).
    // Màu ở không gian linear (đã tối hơn bản sRGB) — đá nâu xám ấm có vân + rêu, không bạc trắng dưới nắng.
    vec3 world_normal = normalize(cross(dFdy(world_pos), dFdx(world_pos)));
    float steep = smoothstep(0.82, 0.55, abs(world_normal.y));
    float west_cliff = (1.0 - smoothstep(-79.0, -62.0, p.x)) * (1.0 - smoothstep(17.0, 27.0, abs(p.y + 80.0)));
    float swamp_cliff = max(west_cliff, steep);
    vec2 cliff_face = vec2(p.y * 0.65 + p.x * 0.3, world_pos.y);
    float strata = noise(cliff_face * vec2(0.36, 2.8));
    float moss = smoothstep(0.36, 0.68, fbm(cliff_face * 0.55));
    vec3 weathered = mix(vec3(0.07, 0.07, 0.055), vec3(0.17, 0.15, 0.11), strata);
    stone = mix(stone, mix(weathered, grass_b.rgb * 0.75, moss * 0.6), swamp_cliff);
    vec3 beach = sand.rgb * (0.94 + 0.12 * noise(p * 3.0));

    // Viền đường răng cưa mềm theo noise + dải rêu chuyển tiếp giữa cỏ và đường đất.
    float edge = (n2 - 0.5) * 0.5;
    float path = smoothstep(0.30, 0.62, w.g + edge);
    float path_rim = path * (1.0 - path) * 4.0;
    float rocky = smoothstep(0.30, 0.62, w.b + edge * 0.6);
    float sandy = smoothstep(0.25, 0.60, w.a + edge * 0.6);
    vec3 col = grass;
    col = mix(col, beach, sandy);
    col = mix(col, stone, rocky);
    col = mix(col, dirt, path);
    col = mix(col, grass_b.rgb * 0.86, path_rim * 0.28);
    ALBEDO = col;
    ROUGHNESS = 0.95;
}

void light() {
    // Cùng công thức với đất làng (không chia PI) để độ sáng khớp nhau.
    float ndl = dot(NORMAL, LIGHT);
    float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
    DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
