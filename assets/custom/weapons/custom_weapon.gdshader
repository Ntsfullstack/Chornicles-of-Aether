shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

// Stylized 3-band toon shader for custom Blender weapons & shields (Forward Mobile safe).
// Vertex color alpha ~1.0 = forged metal/wood/leather; alpha ~0.5 = glowing runes/gems/magma.
uniform vec4 rim_color : source_color = vec4(0.92, 0.96, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.34;
uniform float glow_energy : hint_range(0.0, 3.0) = 1.45;
uniform float pulse_speed = 2.4;

varying float v_glow;

void vertex() {
	v_glow = smoothstep(0.75, 0.55, COLOR.a);
}

void fragment() {
	vec3 base = clamp(COLOR.rgb * 1.25, 0.0, 1.35);
	ALBEDO = base;
	ROUGHNESS = mix(0.42, 0.16, v_glow);
	float pulse = 0.85 + 0.15 * sin(TIME * pulse_speed);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * rim_strength;
	EMISSION = base * (0.20 + v_glow * glow_energy * pulse) + rim_color.rgb * rim * 0.34;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float mid = smoothstep(-0.10, 0.16, ndl);
	float hi = smoothstep(0.55, 0.80, ndl);
	vec3 band = mix(vec3(0.62, 0.60, 0.72), vec3(1.06), mid);
	band = mix(band, vec3(1.24, 1.20, 1.14), hi * 0.48);
	DIFFUSE_LIGHT += ALBEDO * band * LIGHT_COLOR * ATTENUATION / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += smoothstep(0.88, 0.96, dot(NORMAL, h)) * 0.32 * LIGHT_COLOR * ATTENUATION;
}
