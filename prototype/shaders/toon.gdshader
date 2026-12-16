shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform vec4 base_color : source_color = vec4(0.37, 0.55, 0.29, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.29, 0.23, 0.36, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.95, 0.90, 0.75, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.25;
uniform vec4 rim_color : source_color = vec4(0.43, 0.70, 0.72, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform bool use_texture = false;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
// 1 = hiện đầy đủ, nhỏ hơn = mờ dần bằng dither (cây che camera).
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform bool occlusion_enabled = false;
// Ống khoét quanh đoạn camera → người chơi: bán kính trong/ngoài (m), tỉ lệ pixel bị bỏ tối đa.
uniform vec3 occlusion_shape = vec3(0.65, 1.8, 0.72);
uniform bool character_vertex_color = false;
uniform vec4 character_tint : source_color = vec4(1.0);
uniform bool character_mist = false;
global uniform vec3 occlusion_target;
varying vec3 world_position;
varying float character_height;
// >0: chi tiết bề mặt vẽ tay theo world-space (vân gỗ / vết loang tường) cho công trình đã polish.
uniform float surface_detail : hint_range(0.0, 1.0) = 0.0;
// >0 (cần character_vertex_color): đổi màu texture theo vertex color, giữ độ sáng tối của texture
// (mái ngói MegaKit: cùng 1 texture cam nhưng mỗi nhà một màu ngói mà vẫn gộp chung draw call).
uniform float kit_recolor : hint_range(0.0, 1.0) = 0.0;
varying vec3 world_normal;
#include "res://world/shared/value_noise.gdshaderinc"

// Gió: >0 làm cây/cỏ đung đưa. Biên độ tăng theo độ cao đỉnh (gốc đứng yên).
uniform float wind = 0.0;

void vertex() {
	character_height = VERTEX.y;
	if (wind > 0.0) {
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float h = max(VERTEX.y, 0.0);
		float sway = sin(TIME * 1.7 + wp.x * 0.35 + wp.z * 0.23) + 0.4 * sin(TIME * 3.1 + wp.z * 0.6);
		VERTEX.x += sway * wind * h * h;
		VERTEX.z += sway * wind * h * h * 0.6;
	}
	if (occlusion_enabled || surface_detail > 0.0) {
		world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	if (surface_detail > 0.0) {
		world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	}
}

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
		3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

void fragment() {
	if (fade < 0.999 && bayer4(FRAGCOORD.xy) > fade) {
		discard;
	}
	// Lượt bóng đổ của đèn mặt trời dùng chiếu trực giao (PROJECTION_MATRIX[3][3] = 1): không khoét,
	// để bóng nhà giữ nguyên và không tốn thêm cho bản đồ bóng.
	if (occlusion_enabled && PROJECTION_MATRIX[3][3] < 0.5) {
		vec3 cam = CAMERA_POSITION_WORLD;
		vec3 segment = occlusion_target - cam;
		float segment_length = max(dot(segment, segment), 0.0001);
		float along = clamp(dot(world_position - cam, segment) / segment_length, 0.0, 1.0);
		if (along > 0.0 && along < 0.94) {
			float distance_to_segment = distance(world_position, cam + segment * along);
			float hide = (1.0 - smoothstep(occlusion_shape.x, occlusion_shape.y, distance_to_segment)) * occlusion_shape.z;
			if (bayer4(FRAGCOORD.xy) < hide) {
				discard;
			}
		}
	}
	vec3 albedo = use_texture ? texture(albedo_texture, UV).rgb : base_color.rgb;
	float glow = 0.0;
	if (character_vertex_color) {
		if (COLOR.a < 0.35 && COLOR.a > 0.1) {
			float cut = 0.18 + 0.22 * abs(sin(UV.x * 97.0));
			if (character_height < cut) discard;
		}
		bool atlas_pixel = COLOR.a > 0.9 || COLOR.a < 0.35;
		vec3 source = albedo;
		albedo = (use_texture && atlas_pixel ? albedo * COLOR.rgb : COLOR.rgb) * character_tint.rgb;
		if (kit_recolor > 0.0) {
			float shade = dot(source, vec3(0.299, 0.587, 0.114)) * 2.1;
			albedo = mix(albedo, shade * COLOR.rgb * character_tint.rgb, kit_recolor);
		}
		glow = step(0.4, COLOR.a) * (1.0 - step(0.6, COLOR.a));
	}
	if (character_mist && COLOR.a > 0.6) {
		float density = smoothstep(0.03, 1.5, character_height) * 0.82;
		if (bayer4(FRAGCOORD.xy) > density) discard;
	}
	if (surface_detail > 0.0) {
		vec3 n = abs(normalize(world_normal));
		bool flat_face = n.y > 0.7;
		vec2 p = flat_face ? world_position.xz : (n.x > n.z ? world_position.zy : world_position.xy);
		// gỗ: nâu/đỏ trầm (r > g > b, không quá sáng) -> vân kéo dọc thớ; còn lại: vết loang 2 tầng.
		float lum = dot(albedo, vec3(0.299, 0.587, 0.114));
		float wood = step(albedo.b + 0.04, albedo.g) * step(albedo.g, albedo.r) * (1.0 - smoothstep(0.42, 0.6, lum));
		vec2 gp = flat_face ? vec2(p.y * 7.0, p.x * 0.9) : vec2(p.x * 7.0, p.y * 0.9);
		float grain = noise(gp) * 0.7 + noise(gp * vec2(2.3, 1.0) + 17.0) * 0.3;
		float blot = noise(p * 2.2) * 0.6 + noise(p * 9.0 + 31.0) * 0.4;
		float d = mix(blot, grain, wood) - 0.5;
		albedo *= 1.0 + d * mix(0.30, 0.55, wood) * surface_detail;
	}
	ALBEDO = mix(albedo, vec3(1.0), hit_flash * 0.82);
	ROUGHNESS = 0.86;
	// Rim light nhẹ ở viền vật thể, giúp nhân vật tách khỏi nền.
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * rim_strength;
	EMISSION = rim_color.rgb * rim * 0.35 + COLOR.rgb * glow * 1.2;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// 3 bậc sáng, chuyển bậc hơi mềm để bớt răng cưa ở ranh giới sáng-tối.
	float intensity = mix(0.45, 0.82, smoothstep(0.08, 0.16, ndl));
	intensity = mix(intensity, 1.0, smoothstep(0.55, 0.63, ndl));
	vec3 tint = mix(shadow_color.rgb * 1.6, vec3(1.0), smoothstep(0.0, 1.0, ATTENUATION));
	DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0)) + (1.0 - ATTENUATION) * tint * 0.06;
}
