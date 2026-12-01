shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Quần Đảo Hải Tặc (R5): cát vàng ở bờ, cát ướt dưới nước, cỏ nhiệt đới trên cao, đá trên vách dốc,
// đường đất (COLOR.r = mặt nạ đường), COLOR.g = độ dốc mượt đã bake. Màu khai báo source_color (sRGB).

uniform vec4 sand_a : source_color = vec4(0.86, 0.78, 0.58, 1.0);
uniform vec4 sand_b : source_color = vec4(0.78, 0.69, 0.50, 1.0);
uniform vec4 wet_sand : source_color = vec4(0.55, 0.52, 0.40, 1.0);
uniform vec4 grass_a : source_color = vec4(0.45, 0.62, 0.30, 1.0);
uniform vec4 grass_b : source_color = vec4(0.34, 0.52, 0.27, 1.0);
uniform vec4 rock_a : source_color = vec4(0.52, 0.48, 0.43, 1.0);
uniform vec4 rock_b : source_color = vec4(0.38, 0.35, 0.32, 1.0);
uniform vec4 dirt : source_color = vec4(0.62, 0.50, 0.34, 1.0);
uniform float beach_top = 1.35;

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
    float n = fbm(p * 0.18);
    float n2 = fbm(p * 0.9 + 17.0);
    vec3 sand = mix(sand_b.rgb, sand_a.rgb, smoothstep(0.3, 0.7, n2));
    sand = mix(wet_sand.rgb, sand, smoothstep(-0.15, 0.35, world_pos.y));
    vec3 grass = mix(grass_b.rgb, grass_a.rgb, smoothstep(0.3, 0.65, n));
    float grassy = smoothstep(beach_top - 0.25, beach_top + 0.45, world_pos.y + (n - 0.5) * 1.2);
    vec3 col = mix(sand, grass, grassy);
    float strata = noise(vec2(p.x * 0.3 + p.y * 0.3, world_pos.y * 2.0));
    vec3 rock = mix(rock_b.rgb, rock_a.rgb, strata) * (0.9 + 0.2 * n2);
    float steep = smoothstep(0.35, 0.75, steep_v + (n2 - 0.5) * 0.3);
    col = mix(col, rock, steep * smoothstep(0.2, 0.8, world_pos.y));
    float path = smoothstep(0.35, 0.65, road + (n2 - 0.5) * 0.45) * smoothstep(0.1, 0.5, world_pos.y);
    col = mix(col, dirt.rgb * (0.88 + 0.24 * noise(p * 3.5)), path * grassy);
    ALBEDO = col;
    ROUGHNESS = 0.95;
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
    DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
