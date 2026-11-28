shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform sampler2D albedo_texture : source_color;
uniform bool use_texture = true;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 aura_color : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.45;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
// Nhuộm giữ độ sáng: lấy sắc của tint nhưng giữ sáng/tối của texture để còn chi tiết.
uniform float tint_strength : hint_range(0.0, 1.0) = 0.8;
// Giữ lại bao nhiêu phần độ tối của phép nhân thuần (tint tối vẫn trông tối, không thành bóng đen).
uniform float darken_keep : hint_range(0.0, 1.0) = 0.3;

float luma(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
void fragment() {
    vec3 base = use_texture ? texture(albedo_texture, UV).rgb : vec3(0.7);
    vec3 multiplied = base * tint.rgb;
    vec3 hue_kept = multiplied * (luma(base) / max(luma(multiplied), 0.02));
    vec3 tinted = mix(hue_kept, multiplied, darken_keep);
    vec3 colored = mix(base, clamp(tinted, 0.0, 1.0), tint_strength);
    ALBEDO = mix(colored, vec3(1.0), hit_flash * 0.8);
    float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
    EMISSION = aura_color.rgb * rim * rim_strength;
    ROUGHNESS = 0.82;
}
