// Vật thể rắn có phát sáng (gai băng, gai đá, pha lê, thiên thạch, kiếm ảo đặc, totem).
// Đổ bóng toon 2 dải, viền phát sáng theo tint, mọc lên/tan bằng progress (cắt theo chiều cao).
shader_type spatial;
render_mode cull_back, diffuse_toon, specular_toon;

uniform vec4 base_color : source_color = vec4(0.55, 0.75, 0.95, 1.0);
instance uniform vec4 tint : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float glow = 1.4;
uniform float rim_power = 2.0;
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float height = 2.0; // chiều cao để cắt khi tan
uniform bool use_vertex_color = false;

varying float local_y;

void vertex() {
    local_y = VERTEX.y;
}

void fragment() {
    float cut = height * (1.0 - progress);
    if (local_y > cut) {
        discard;
    }
    vec3 albedo = base_color.rgb;
    if (use_vertex_color) {
        albedo *= COLOR.rgb;
    }
    float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
    float edge = smoothstep(cut - 0.12, cut, local_y);
    ALBEDO = albedo;
    ROUGHNESS = 0.6;
    EMISSION = tint.rgb * (fr * glow + edge * 2.5);
}
