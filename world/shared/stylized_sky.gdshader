shader_type sky;
// Trời vẽ tay: dải màu đỉnh → chân trời, mây bông 2 tông + vệt mây cao, đĩa nắng mềm.
// Không dùng TIME để bản đồ bức xạ không phải tính lại mỗi khung (rẻ cho mobile).

uniform vec3 top_color : source_color = vec3(0.24, 0.55, 0.86);
uniform vec3 horizon_color : source_color = vec3(0.81, 0.90, 0.94);
uniform vec3 ground_color : source_color = vec3(0.55, 0.62, 0.50);
uniform vec3 cloud_light : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shadow : source_color = vec3(0.72, 0.79, 0.88);
uniform float cloud_cover : hint_range(0.0, 1.0) = 0.52;
uniform float sun_size = 0.035;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * noise(p);
        p = p * 2.03 + vec2(1.7, 9.2);
        a *= 0.5;
    }
    return v;
}

void sky() {
    vec3 d = EYEDIR;
    float h = d.y;
    vec3 col = mix(horizon_color, top_color, smoothstep(0.0, 0.6, h));
    if (h < 0.0) {
        col = mix(horizon_color, ground_color, smoothstep(0.0, 0.25, -h));
    } else {
        // Mây trên mặt phẳng trời.
        vec2 uv = d.xz / (h + 0.18);
        float n = fbm(uv * 1.3 + vec2(3.0, 1.0));
        float body = smoothstep(cloud_cover, cloud_cover + 0.1, n);
        float lit = smoothstep(cloud_cover, cloud_cover + 0.22, fbm(uv * 1.3 + vec2(3.06, 0.95)));
        vec3 cloud = mix(cloud_shadow, cloud_light, clamp(lit * 1.1 - (n - cloud_cover) * 0.9 + 0.35, 0.0, 1.0));
        float fade = smoothstep(0.02, 0.16, h) * (1.0 - smoothstep(0.7, 0.98, h) * 0.6);
        col = mix(col, cloud, body * fade * 0.95);
        // Vệt mây cao mảnh (cirrus) kéo dài.
        float streak = fbm(vec2(uv.x * 0.6, uv.y * 4.0) + 11.0);
        col = mix(col, cloud_light, smoothstep(0.62, 0.8, streak) * 0.35 * fade * (1.0 - body));
    }
    // Nắng.
    float sun = dot(d, LIGHT0_DIRECTION);
    col += LIGHT0_COLOR * (smoothstep(1.0 - sun_size, 1.0 - sun_size * 0.5, sun) * 0.9 + pow(max(sun, 0.0), 24.0) * 0.18);
    COLOR = col;
}
