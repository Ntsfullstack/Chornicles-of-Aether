shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

// Stylized R1 Suoi Lam waterfall shader (opaque double-sided ribbon + foot splash + expanding ripples).
// Mobile-safe: zero framebuffer reads (no screen/depth texture), pure UV/TIME animation, distance dither fade.

uniform vec4 crest_color : source_color = vec4(0.37, 0.76, 0.77, 1.0);
uniform vec4 mid_color : source_color = vec4(0.18, 0.67, 0.72, 1.0);
uniform vec4 deep_color : source_color = vec4(0.07, 0.41, 0.54, 1.0);
uniform vec4 foam_color : source_color = vec4(0.71, 0.84, 0.85, 1.0);
uniform vec4 glint_color : source_color = vec4(0.72, 0.92, 0.95, 1.0);
uniform float flow_speed = 1.48;
uniform float fade_distance = 64.0;

varying vec3 v_world_pos;
varying flat float v_cam_dist;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	vec3 origin_w = MODEL_MATRIX[3].xyz;
	v_cam_dist = distance(origin_w, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);

	float kind = COLOR.r;
	float phase = COLOR.g * 6.2831853;
	if (kind < 0.25) {
		// Gentle traveling curtain undulation along the falling ribbon (anchored at crest and foot).
		float body_mask = smoothstep(0.0, 0.16, UV.y) * (1.0 - smoothstep(0.84, 1.0, UV.y));
		float wave_a = sin(UV.y * 10.5 - TIME * 4.4 + phase + UV.x * 3.8);
		float wave_b = cos(UV.y * 17.0 - TIME * 6.1 - phase * 0.7 + UV.x * 7.2);
		VERTEX += NORMAL * (wave_a * 0.026 + wave_b * 0.011) * body_mask;
	} else if (kind < 0.75) {
		// Lively stylized churning boil on the foot splash pillow.
		float ang = UV.x * 6.2831853;
		float boil = sin(TIME * 4.2 + ang * 3.0 + phase) * 0.026
			+ cos(TIME * 3.1 - UV.y * 7.5 - ang * 2.0) * 0.016;
		VERTEX.y += boil * (1.0 - UV.y * 0.45);
	} else {
		// Subtle breathing lift on expanding surface ripples to ride the stream gracefully.
		vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX.y += 0.010 * sin(TIME * 2.1 + wp.x * 0.85 + wp.z * 0.65);
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Đã mờ hẳn: tam giác suy biến để không raster pixel nào (fragment vốn discard hết).
	if (fade_distance > 0.0 && v_cam_dist >= fade_distance) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	if (fade_distance > 0.0 && v_cam_dist > fade_distance - 8.0) {
		float fade = 1.0 - smoothstep(fade_distance - 8.0, fade_distance, v_cam_dist);
		float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (dither > fade) {
			discard;
		}
	}

	float kind = COLOR.r;
	float phase = COLOR.g;

	if (kind < 0.25) {
		// --- MODE 0: Opaque double-sided curved twin waterfall sheets ---
		float u = UV.x;
		float v = UV.y;
		float edge_center = COLOR.b; // 0 at ribbon edges, 1 at center
		float u_scale = mix(0.60, 1.15, COLOR.a);
		float us = u * u_scale + phase * 3.17;

		// Soft turquoise vertical gradient harmonizing with R1 Suoi Lam palette.
		vec3 water_col = mix(crest_color.rgb, mid_color.rgb, smoothstep(0.05, 0.46, v));
		water_col = mix(water_col, deep_color.rgb, smoothstep(0.42, 0.86, v));
		// Subtle sunlit aqua aeration near the center crest and mist brighten near plunge foot.
		water_col = mix(water_col, crest_color.rgb, (1.0 - edge_center) * 0.24 + smoothstep(0.76, 1.0, v) * 0.30);

		// Scrolling stretched trailing streaks (two speeds for lively depth).
		float n_main = vnoise(vec2(us * 7.2, v * 2.1 - TIME * flow_speed * 1.12));
		float n_fine = vnoise(vec2(us * 14.5 + 2.7, v * 3.4 - TIME * flow_speed * 1.62));
		float n_wisp = mix(n_main, n_fine, 0.6);

		// Stylized bright trailing water bands & specular filaments.
		float ribbon_band = smoothstep(0.56, 0.77, n_main * 0.62 + n_fine * 0.38);
		float trail_streak = smoothstep(0.66, 0.86, n_fine * 0.52 + n_wisp * 0.48)
			* smoothstep(0.06, 0.24, v) * (1.0 - smoothstep(0.84, 1.0, v));

		// Sunlit white highlight shimmer curving down the sheet belly.
		float shimmer_wave = sin(us * 16.0 + n_main * 3.2) * cos(v * 9.5 - TIME * flow_speed * 2.3 + phase * 6.28318);
		float highlight_glint = smoothstep(0.58, 0.90, shimmer_wave)
			* smoothstep(0.10, 0.32, v) * (1.0 - smoothstep(0.72, 0.96, v));

		// Uneven frothy crest rollover hugging the rock top.
		float crest_foam = (1.0 - smoothstep(0.03, 0.21 + n_main * 0.09, v))
			* smoothstep(0.24, 0.62, n_main * 0.65 + n_fine * 0.35 + (1.0 - v * 4.0) * 0.25);

		// Lacy aerated side-edge foam trailing down each sheet.
		float side_edge = 1.0 - edge_center;
		float side_foam = smoothstep(0.52, 0.86, side_edge + n_fine * 0.32) * 0.72;

		// Churning white foam collar where the sheet plunges into the stream.
		float foot_foam = smoothstep(0.74, 0.95, v + (n_main - 0.45) * 0.16);

		float foam_mask = clamp(max(max(crest_foam, foot_foam), max(side_foam, ribbon_band * 0.48)), 0.0, 1.0);
		vec3 col = mix(water_col, glint_color.rgb, clamp(trail_streak * 0.72 + highlight_glint * 0.55, 0.0, 0.88));
		col = mix(col, foam_color.rgb, foam_mask);

		ALBEDO = col;
		ROUGHNESS = mix(0.24, 0.68, foam_mask);
		EMISSION = water_col * 0.06 + glint_color.rgb * (highlight_glint * 0.08 + trail_streak * 0.05)
			+ foam_color.rgb * (foam_mask * 0.065);
	} else if (kind < 0.75) {
		// --- MODE 1: Scalloped white foam splash pillow at waterfall foot ---
		float ang = UV.x * 6.2831853;
		float rad = UV.y;
		vec2 pdir = vec2(cos(ang), sin(ang));

		// Periodic polar noise (zero radial seam) for billowing scalloped foam outline.
		float n1 = vnoise(pdir * 2.5 + vec2(phase * 5.0, -TIME * 1.15));
		float n2 = vnoise(pdir * 5.2 - vec2(TIME * 0.85, phase * 3.7));
		float scallop = 0.5
			+ 0.30 * sin(ang * 6.0 - TIME * 1.55 + phase * 6.28318)
			+ 0.20 * cos(ang * 11.0 + TIME * 2.20 - phase * 4.0);
		float edge_r = 0.70 + scallop * 0.15 + n1 * 0.14;

		// Detached frothy foam flecks just outside the scalloped lip.
		float fleck_ring = smoothstep(edge_r + 0.02, edge_r + 0.06, rad)
			* (1.0 - smoothstep(edge_r + 0.08, edge_r + 0.14, rad));
		bool keep_fleck = fleck_ring > 0.25 && (n2 * 0.7 + scallop * 0.3) > 0.72;
		if (rad > edge_r && !keep_fleck) {
			discard;
		}

		// Painterly foam depth: sunlit cream-white crests over soft aqua-turquoise troughs.
		float billow = smoothstep(0.26, 0.72, n1 * 0.55 + n2 * 0.45 + (1.0 - rad) * 0.28);
		float rim_bright = smoothstep(edge_r - 0.16, edge_r - 0.02, rad);
		vec3 trough = mix(mid_color.rgb, crest_color.rgb, n2);
		vec3 col = mix(trough, foam_color.rgb, min(1.0, billow * 0.72 + rim_bright * 0.48));

		ALBEDO = col;
		ROUGHNESS = 0.72;
		EMISSION = col * 0.018;
	} else {
		// --- MODE 2: Expanding stylized ripple accents at stream water height ---
		float ang = UV.x * 6.2831853;
		float rad = UV.y;
		float water_mask = COLOR.b; // 0 on dry bank, 1 over open river

		if (water_mask < 0.18) {
			discard;
		}

		vec2 pdir = vec2(cos(ang), sin(ang));
		float n_warp = vnoise(pdir * 3.2 + vec2(rad * 2.2 - TIME * 0.65, phase * 4.0));
		float wobble = (n_warp - 0.5) * 0.11 + sin(ang * 5.0 + phase * 6.28318) * 0.032;
		float rw = rad + wobble;

		// Two staggered expanding concentric ripple trains gliding outward into the stream.
		float t_a = rw * 2.65 - TIME * 0.44;
		float t_b = rw * 2.65 - TIME * 0.44 + 0.5;
		float ring_a = fract(t_a);
		float ring_b = fract(t_b);
		float id_a = floor(t_a);
		float id_b = floor(t_b);

		// Organic breakup into painterly arcs (never unbroken mechanical rings).
		float break_a = 0.5 + 0.5 * sin(ang * 4.0 + id_a * 2.37 + n_warp * 2.8)
			* cos(ang * 3.0 - id_a * 1.41 + TIME * 0.25);
		float break_b = 0.5 + 0.5 * sin(ang * 5.0 + id_b * 1.93 - n_warp * 2.4)
			* cos(ang * 2.0 + id_b * 2.15 - TIME * 0.22);

		float env = smoothstep(0.05, 0.18, rad) * (1.0 - smoothstep(0.62, 0.98, rad)) * water_mask;
		float half_w = mix(0.11, 0.048, rad) * (0.55 + 0.45 * env);

		float band_a = (1.0 - smoothstep(half_w * 0.4, half_w, abs(ring_a - 0.5)))
			* smoothstep(0.28, 0.64, break_a + env * 0.22);
		float band_b = (1.0 - smoothstep(half_w * 0.35, half_w * 0.88, abs(ring_b - 0.5)))
			* smoothstep(0.34, 0.68, break_b + env * 0.18) * 0.85;

		float ripple = max(band_a, band_b) * env;
		if (ripple < 0.26) {
			discard;
		}

		vec3 col = mix(crest_color.rgb, foam_color.rgb, clamp(0.56 + ripple * 0.44, 0.0, 1.0));
		ALBEDO = col;
		ROUGHNESS = 0.35;
		EMISSION = col * 0.02;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float toon = mix(0.46, 0.76, smoothstep(0.04, 0.46, ndl));
	vec3 shadow_tint = vec3(0.68, 0.82, 0.90);
	vec3 lit_tint = vec3(1.05, 1.03, 0.97);
	vec3 band = mix(shadow_tint, lit_tint, smoothstep(0.05, 0.48, ndl));
	float rim = pow(clamp(1.0 - max(dot(NORMAL, VIEW), 0.0), 0.0, 1.0), 2.8) * smoothstep(-0.2, 0.6, ndl);
	DIFFUSE_LIGHT += (band * toon + vec3(0.20, 0.26, 0.24) * rim) * ATTENUATION * LIGHT_COLOR.rgb / PI;
}
