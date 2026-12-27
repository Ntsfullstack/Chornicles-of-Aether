shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// "Bóng gương": phủ lên mô hình của thế giới trên để thành bản soi tối của nó trong Vực Thẳm.
// Giữ sáng tối của màu gốc, đổi sắc sang chàm tím, viền sáng lạnh. glow > 0: chỗ sáng nhất phát quang (cửa sổ, đèn).

uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform bool textured = false;
uniform bool cutout = false;
uniform vec4 color : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(0.10, 0.08, 0.22, 1.0);
uniform vec4 light : source_color = vec4(0.52, 0.48, 0.82, 1.0);
uniform vec4 rim : source_color = vec4(0.55, 0.35, 1.0, 1.0);
uniform float glow = 0.0;
global uniform vec3 occlusion_target;
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Vật chắn giữa camera và người chơi được đục lỗ chấm để không che nhân vật.
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 to_player = occlusion_target - cam;
	float along = dot(world_pos - cam, to_player) / max(0.001, dot(to_player, to_player));
	if (along > 0.0 && along < 0.94) {
		float hide = 1.0 - smoothstep(1.6, 2.8, distance(world_pos, cam + to_player * along));
		if (fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715)))) < hide) discard;
	}
	vec4 base = color * COLOR;
	if (textured) base *= texture(albedo, UV);
	if (cutout && base.a < 0.45) discard;
	float lum = dot(base.rgb, vec3(0.299, 0.587, 0.114));
	lum = smoothstep(0.02, 0.62, lum);
	ALBEDO = mix(dark.rgb, light.rgb, lum) * (0.9 + 0.2 * base.rgb);
	ROUGHNESS = 0.95;
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	EMISSION = rim.rgb * edge * 0.30 + rim.rgb * glow * smoothstep(0.72, 1.0, lum);
}
