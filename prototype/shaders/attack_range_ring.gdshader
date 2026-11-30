shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 ring_color : source_color = vec4(1.0, 0.2, 0.08, 1.0);

// Vòng kép không tô kín: viền ngoài dày, viền trong mảnh, lớp mờ rất nhẹ giữa hai viền (khác đĩa đỏ đặc của chiêu quái).
void fragment() {
    vec2 p = UV * 2.0 - 1.0;
    float r = length(p);
    float outer = smoothstep(0.80, 0.86, r) * (1.0 - smoothstep(0.95, 0.99, r));
    float inner = smoothstep(0.62, 0.66, r) * (1.0 - smoothstep(0.70, 0.74, r));
    float haze = smoothstep(0.55, 0.85, r) * (1.0 - smoothstep(0.86, 0.9, r)) * 0.18;
    float pulse = 0.8 + 0.2 * sin(TIME * 3.0);
    ALBEDO = ring_color.rgb * 1.15;
    ALPHA = clamp((outer + inner * 0.6) * pulse + haze, 0.0, 1.0);
}
