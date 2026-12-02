shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Cao Nguyên Rồng Ngủ (R7): cỏ khô vàng nâu + thạch nam tím, đá bazan sẫm, lối lát đá (COLOR.r),
// COLOR.g = độ dốc mượt đã bake, COLOR.b = mức tro quanh Miệng Núi Lửa (vết nứt hồng ngọn lửa âm ỉ).

uniform vec4 grass_dry : source_color = vec4(0.66, 0.58, 0.32, 1.0);
uniform vec4 grass_green : source_color = vec4(0.44, 0.52, 0.28, 1.0);
uniform vec4 heather : source_color = vec4(0.52, 0.38, 0.50, 1.0);
uniform vec4 rock_a : source_color = vec4(0.42, 0.38, 0.36, 1.0);
uniform vec4 rock_b : source_color = vec4(0.26, 0.24, 0.25, 1.0);
uniform vec4 ash_color : source_color = vec4(0.24, 0.21, 0.20, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.42, 0.12, 1.0);
uniform vec4 flagstone : source_color = vec4(0.62, 0.57, 0.50, 1.0);
uniform float base_y = 60.0;

varying vec3 world_pos;
varying vec3 baked;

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

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    baked = COLOR.rgb;
}

void fragment() {
    vec2 p = world_pos.xz;
    float n = noise(p * 0.11) * 0.6 + noise(p * 0.37) * 0.4;
    float n2 = noise(p * 1.3 + 9.0);
    vec3 grass = mix(grass_green.rgb, grass_dry.rgb, smoothstep(0.35, 0.7, n));
    // Thảm thạch nam tím loang lổ.
    grass = mix(grass, heather.rgb, smoothstep(0.62, 0.78, noise(p * 0.07 + 3.0)) * 0.8);
    grass *= 0.86 + 0.28 * n2;
    float strata = noise(vec2(p.x * 0.15 + p.y * 0.15, world_pos.y * 1.4));
    vec3 rock = mix(rock_b.rgb, rock_a.rgb, strata) * (0.9 + 0.2 * n2);
    rock *= mix(0.55, 1.0, smoothstep(base_y - 16.0, base_y - 2.0, world_pos.y));
    float steep = smoothstep(0.3, 0.7, baked.g + (n2 - 0.5) * 0.3);
    vec3 col = mix(grass, rock, max(steep, 1.0 - smoothstep(base_y - 4.0, base_y - 2.0, world_pos.y)));
    // Tro núi lửa: phủ dần vào gần chảo, có vết nứt hồng.
    float ash = smoothstep(0.1, 0.7, baked.b + (n - 0.5) * 0.3);
    col = mix(col, ash_color.rgb * (0.85 + 0.3 * n2), ash);
    float crack = 1.0 - smoothstep(0.0, 0.022, abs(noise(p * 0.45) - 0.5));
    float glow = crack * smoothstep(0.8, 0.98, baked.b) * (1.0 - steep) * (0.75 + 0.25 * sin(TIME * 1.6 + p.x * 0.3));
    // Lối lát đá phiến: ô lệch hàng, mạch tối.
    vec2 q = p / vec2(1.4, 1.0);
    q.x += step(1.0, mod(floor(q.y), 2.0)) * 0.5;
    vec2 tile = fract(q);
    float grout = step(0.07, tile.x) * step(0.08, tile.y);
    vec3 stone = flagstone.rgb * (0.82 + 0.25 * hash(floor(q))) * mix(0.62, 1.0, grout);
    float path = smoothstep(0.35, 0.65, baked.r + (n2 - 0.5) * 0.25) * (1.0 - steep);
    col = mix(col, stone, path);
    ALBEDO = col;
    EMISSION = ember.rgb * glow * 1.6;
    ROUGHNESS = 0.92;
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
    DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
