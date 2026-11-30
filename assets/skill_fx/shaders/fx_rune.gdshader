// Trận pháp vẽ thủ tục trên mặt phẳng: vòng đôi, vạch chia, ký tự góc, lục/ngũ giác nội tiếp.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.5, 0.8, 1.0, 1.0);
uniform float intensity = 2.0;
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float spin = 0.4;
uniform int sides = 6; // đa giác nội tiếp
uniform float ticks = 24.0;
uniform float glyphs = 8.0;
uniform float fill = 0.12; // độ sáng nền bên trong

float ring(float r, float at, float w) {
    return smoothstep(w, 0.0, abs(r - at));
}

float polygon_edge(vec2 p, int n, float radius, float w) {
    float a = atan(p.y, p.x);
    float seg = 6.2831853 / float(n);
    float d = cos(floor(0.5 + a / seg) * seg - a) * length(p);
    return smoothstep(w, 0.0, abs(d - radius));
}

void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    if (r > 1.0) {
        discard;
    }
    float a = atan(p.y, p.x) + TIME * spin;
    vec2 q = vec2(cos(a), sin(a)) * r;
    float lines = ring(r, 0.96, 0.025) + ring(r, 0.86, 0.015) + ring(r, 0.42, 0.018);
    float tick_mask = step(0.86, r) * step(r, 0.96);
    float t = abs(fract(a / 6.2831853 * ticks) - 0.5);
    lines += tick_mask * smoothstep(0.08, 0.0, t) * 0.8;
    // Ký tự: các chấm/ô nhỏ giữa vòng 0.42 và 0.86
    float g = fract(a / 6.2831853 * glyphs);
    float glyph_band = smoothstep(0.02, 0.0, abs(r - 0.64) - 0.06);
    lines += glyph_band * smoothstep(0.16, 0.0, abs(g - 0.5)) * 0.9;
    lines += polygon_edge(q, sides, 0.80, 0.018) * 0.9;
    lines += polygon_edge(vec2(q.y, -q.x), sides, 0.80, 0.018) * 0.5;
    float body = fill * smoothstep(1.0, 0.0, r);
    float appear = smoothstep(0.0, 0.15, 1.0 - progress) * smoothstep(1.0, 0.85, 1.0 - progress + 0.0);
    float grow = smoothstep(r - 0.1, r, clamp((1.0 - progress) * 6.0, 0.0, 1.2));
    float alpha = clamp(lines + body, 0.0, 1.5) * grow * smoothstep(1.0, 0.75, progress);
    ALBEDO = tint.rgb * intensity * alpha * tint.a;
}
