shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

// Stylized 3-band toon dungeon architecture shader (Forward Mobile safe).
// Supports per-dungeon stone tint, custom glowing rune/crystal/ember emission (vertex alpha ~0.5),
// hand-painted world-space stone blotch detail, and automatic camera occlusion dithering.
uniform vec4 tint_color : source_color = vec4(0.85, 0.82, 0.78, 1.0);
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.55, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.24, 0.22, 0.34, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.96, 0.92, 0.82, 1.0);
uniform vec4 rim_color : source_color = vec4(0.45, 0.72, 0.80, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.28;
uniform float glow_energy : hint_range(0.0, 3.0) = 1.35;
uniform float albedo_boost : hint_range(0.5, 2.5) = 1.30;
uniform float surface_detail : hint_range(0.0, 1.0) = 0.52;
uniform bool occlusion_enabled = false;
uniform vec3 occlusion_shape = vec3(0.65, 1.8, 0.72);
global uniform vec3 occlusion_target;

varying vec3 world_position;
varying vec3 world_normal;

#include "res://world/shared/value_noise.gdshaderinc"

void vertex() {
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

	float is_glow = step(0.32, COLOR.a) * (1.0 - step(0.68, COLOR.a));
	vec3 base = clamp(COLOR.rgb * tint_color.rgb * albedo_boost, 0.0, 1.35);

	if (surface_detail > 0.0 && is_glow < 0.5) {
		vec3 n = abs(normalize(world_normal));
		bool flat_face = n.y > 0.7;
		vec2 p = flat_face ? world_position.xz : (n.x > n.z ? world_position.zy : world_position.xy);
		float blot = noise(p * 1.45) * 0.62 + noise(p * 5.8 + 23.0) * 0.38;
		base *= 1.0 + (blot - 0.5) * 0.34 * surface_detail;
	}

	ALBEDO = mix(base, COLOR.rgb * glow_color.rgb, is_glow * 0.5);
	ROUGHNESS = 0.84;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.8) * rim_strength;
	float pulse = 0.90 + 0.10 * sin(TIME * 2.6 + world_position.x * 0.5 + world_position.z * 0.5);
	EMISSION = rim_color.rgb * rim * 0.35 + COLOR.rgb * glow_color.rgb * (is_glow * glow_energy * pulse);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float mid = smoothstep(-0.08, 0.14, ndl);
	float hi = smoothstep(0.55, 0.78, ndl);
	vec3 band = mix(shadow_color.rgb, vec3(1.0), mid);
	band = mix(band, highlight_color.rgb, hi * 0.42);
	DIFFUSE_LIGHT += ALBEDO * band * LIGHT_COLOR * ATTENUATION / PI;
}
