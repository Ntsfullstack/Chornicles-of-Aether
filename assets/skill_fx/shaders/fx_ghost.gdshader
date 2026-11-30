// Linh thể / bóng ảo: viền fresnel sáng, thân trong suốt, vạch quét dọc, tan dần theo progress.
// Dùng cho thú triệu hồi (sói, nai, xương...), kiếm ảo, tàn ảnh lướt.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(0.5, 0.9, 1.0, 1.0);
uniform float intensity = 1.6;
uniform float body_alpha = 0.18;
uniform float rim_power = 2.2;
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float band_speed = 1.2;

varying vec3 world_pos;

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
    float bands = 0.5 + 0.5 * sin(world_pos.y * 14.0 - TIME * band_speed * 6.0);
    float alpha = body_alpha + fr * 1.2 + bands * 0.08;
    // tan dần + vạch cắt quét từ dưới lên theo progress
    float base_y = MODEL_MATRIX[3].y;
    alpha *= (1.0 - progress) * smoothstep(progress * 2.4 - 0.25, progress * 2.4, world_pos.y - base_y + 0.05);
    ALBEDO = tint.rgb * intensity * alpha * tint.a;
}
