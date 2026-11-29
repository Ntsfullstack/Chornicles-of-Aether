shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Vật liệu vũ khí KayKit đổi chất liệu theo "bảng màu": texture weapons_bits là lưới 8×4 ô gradient.
// - Ô kim loại (xám/bạc, độ bão hoà thấp) → đổi sang chất liệu `metal_tint` (vàng, hắc thạch, băng…), giữ độ sáng.
// - Ô gỗ/da (nâu) → `grip_tint`.
// - Ô sặc sỡ (đá quý) → `gem_tint` + phát sáng `gem_glow` (rune theo hành).
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform vec4 metal_tint : source_color = vec4(1.0);
uniform float metal_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 grip_tint : source_color = vec4(1.0);
uniform float grip_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 gem_tint : source_color = vec4(1.0);
uniform float gem_strength : hint_range(0.0, 1.0) = 0.0;
uniform float gem_glow : hint_range(0.0, 4.0) = 0.0;
uniform float pulse_speed = 2.0;

uniform bool kaykit_atlas = true;
uniform bool use_part_colors = false;

bool grip_cell(int i) {
    return i == 5 || i == 6 || i == 7 || i == 12 || i == 15 || i == 16 || i == 17
        || i == 20 || i == 21 || i == 22 || i == 23 || i == 29;
}

bool gem_cell(int i) {
    return (i >= 8 && i <= 11) || i == 18 || i == 19 || (i >= 24 && i <= 28) || i >= 30;
}

void fragment() {
    vec3 base = texture(albedo_texture, UV).rgb;
    ivec2 cell = ivec2(clamp(floor(UV * vec2(8.0, 4.0)), vec2(0.0), vec2(7.0, 3.0)));
    int index = cell.x + 8 * cell.y;
    float luma = dot(base, vec3(0.299, 0.587, 0.114));
    float saturation = (max(max(base.r, base.g), base.b) - min(min(base.r, base.g), base.b)) / max(0.13, luma);
    float is_wood = kaykit_atlas && grip_cell(index) ? 1.0 : 0.0;
    float is_gem = (use_part_colors && COLOR.r > 0.5) || (kaykit_atlas && gem_cell(index)) ? 1.0 : 0.0;
    float neutral_metal = (1.0 - smoothstep(0.13, 0.45, saturation)) * smoothstep(0.05, 0.35, luma);
    float is_metal = kaykit_atlas ? (1.0 - max(is_wood, is_gem)) : neutral_metal * (1.0 - is_gem);
    vec3 col = base;
    col = mix(col, metal_tint.rgb * (0.35 + luma * 1.25), is_metal * metal_strength * (kaykit_atlas ? 1.0 : 0.50));
    col = mix(col, grip_tint.rgb * (0.45 + luma), is_wood * grip_strength);
    col = mix(col, gem_tint.rgb * (0.55 + luma * 0.9), is_gem * gem_strength);
    ALBEDO = col;
    float pulse = 0.75 + 0.25 * sin(TIME * pulse_speed);
    EMISSION = gem_tint.rgb * is_gem * gem_glow * pulse;
    if (!kaykit_atlas) {
        float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 3.0);
        EMISSION += gem_tint.rgb * rim * gem_glow * pulse * 0.23 * is_metal;
    }
    ROUGHNESS = mix(0.85, 0.35, is_metal);
}

void light() {
    float lambert = dot(NORMAL, LIGHT);
    float band = mix(0.5, 1.0, smoothstep(0.08, 0.4, lambert));
    DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR.rgb / PI;
    vec3 h = normalize(LIGHT + VIEW);
    SPECULAR_LIGHT += step(0.92, dot(NORMAL, h)) * 0.35 * LIGHT_COLOR.rgb * ATTENUATION;
}
