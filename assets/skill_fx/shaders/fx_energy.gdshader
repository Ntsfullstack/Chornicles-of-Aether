// Năng lượng phát sáng cộng dồn cho vệt chém, sóng xung kích, cột sáng, vòng xoáy.
// UV.x chạy dọc chiều dài (vệt/cung), UV.y chạy ngang (mép trong -> mép ngoài).
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.0, 0.6, 0.3, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity = 2.2;
instance uniform float progress : hint_range(0.0, 1.0) = 0.0; // 0 = mới sinh, 1 = tan hết
uniform float edge_soft = 0.35;
uniform float scroll_speed = 1.6;
uniform float noise_scale = 6.0;
uniform float head_fade = 0.18; // mờ hai đầu theo UV.x
uniform float sweep = 0.0; // >0: khi tan, vệt mất dần theo UV.x
uniform bool use_fresnel = false;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
    vec2 uv = UV;
    float across = 1.0 - abs(uv.y * 2.0 - 1.0);
    float band = smoothstep(0.0, edge_soft, across);
    float ends = smoothstep(0.0, head_fade, uv.x) * smoothstep(0.0, head_fade, 1.0 - uv.x);
    float n = vnoise(vec2(uv.x * noise_scale - TIME * scroll_speed, uv.y * noise_scale * 0.5));
    float dissolve = smoothstep(progress - 0.08, progress + 0.08, n * 0.85 + 0.15 * across);
    // sweep > 0: khi tan, vệt biến mất từ đầu cung (UV.x = 0) sang cuối như đường kiếm vừa quét qua.
    float reveal = 1.0;
    if (sweep > 0.0) {
        reveal = smoothstep(progress * (1.0 + sweep) - 0.12, progress * (1.0 + sweep), uv.x);
    }
    float alpha = band * ends * dissolve * reveal;
    if (use_fresnel) {
        float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
        alpha *= 0.25 + fr * 1.5;
    }
    vec3 col = mix(tint.rgb, core_color.rgb, smoothstep(0.55, 1.0, across) * 0.75);
    ALBEDO = col * intensity * alpha * tint.a;
}
