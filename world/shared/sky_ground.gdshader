shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Thánh Điện Nhật Nguyệt (R6): cỏ trên đảo bay, vách đá trắng ngà, lối lát đá cẩm thạch (COLOR.r),
// COLOR.g = độ dốc mượt đã bake. Phía đông (Mặt Trời) ấm vàng, phía tây (Mặt Trăng) lạnh bạc lam.

uniform vec4 grass_sun : source_color = vec4(0.55, 0.66, 0.32, 1.0);
uniform vec4 grass_moon : source_color = vec4(0.34, 0.52, 0.48, 1.0);
uniform vec4 rock_a : source_color = vec4(0.70, 0.65, 0.58, 1.0);
uniform vec4 rock_b : source_color = vec4(0.50, 0.46, 0.45, 1.0);
uniform vec4 marble : source_color = vec4(0.90, 0.87, 0.80, 1.0);
uniform vec4 marble_moon : source_color = vec4(0.78, 0.82, 0.90, 1.0);
uniform float sun_x = -100.0;
uniform float moon_x = -225.0;
uniform float base_y = 70.0;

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

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    road = COLOR.r;
    steep_v = COLOR.g;
}

void fragment() {
    vec2 p = world_pos.xz;
    float n = noise(p * 0.18) * 0.6 + noise(p * 0.5) * 0.4;
    float n2 = noise(p * 1.3 + 9.0);
    float side = clamp((world_pos.x - moon_x) / (sun_x - moon_x), 0.0, 1.0);
    vec3 grass = mix(grass_moon.rgb, grass_sun.rgb, side) * (0.85 + 0.3 * n);
    float strata = noise(vec2(p.x * 0.2 + p.y * 0.2, world_pos.y * 1.6));
    vec3 rock = mix(rock_b.rgb, rock_a.rgb, strata) * (0.9 + 0.2 * n2);
    // Vách dưới thấp tối dần vào mây.
    rock *= mix(0.6, 1.0, smoothstep(base_y - 14.0, base_y - 2.0, world_pos.y));
    float steep = smoothstep(0.3, 0.7, steep_v + (n2 - 0.5) * 0.3);
    vec3 col = mix(grass, rock, max(steep, 1.0 - smoothstep(base_y - 4.0, base_y - 2.0, world_pos.y)));
    // Lối lát đá: ô vuông 1.2 m, mạch vữa tối.
    vec2 tile = fract(p / 1.2);
    float grout = step(0.06, tile.x) * step(0.06, tile.y);
    vec3 stone = mix(marble_moon.rgb, marble.rgb, side) * (0.88 + 0.18 * hash(floor(p / 1.2))) * mix(0.72, 1.0, grout);
    float path = smoothstep(0.35, 0.65, road + (n2 - 0.5) * 0.25) * (1.0 - steep);
    col = mix(col, stone, path);
    ALBEDO = col;
    ROUGHNESS = 0.9;
}

void light() {
    float ndl = dot(NORMAL, LIGHT);
    float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
    DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
