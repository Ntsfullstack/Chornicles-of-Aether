#define USE_CAUSTICS 0
#define USE_REFRACTION 1
#define USE_DISPLACEMENT 1
#define USE_STYLIZED_LIGHTING 1
#define USE_UNSHADED 0
// Set to 1 if using gl_compatibility renderer
#define GL_COMPATIBILITY 0

shader_type spatial;
#if USE_UNSHADED
render_mode unshaded, depth_draw_never;
#else
render_mode depth_draw_never;
#endif

uniform sampler2D DEPTH_TEXTURE: hint_depth_texture;

group_uniforms Color;
uniform vec4 surface_color : source_color = vec4(0.2,1.0,0.8,1.0);
uniform vec4 depth_color : source_color = vec4(0.08,0.2,0.4,1.0);
uniform vec4 foam_color : source_color = vec4(1.0);
uniform float depth_size = 12.0;
uniform float bottom_tint_mix = 0.4;
uniform vec3 north_coast_bank = vec3(0.0); // forest east edge, coast north edge, inshore sea start
uniform float north_coast_shelf_width = 0.0;

group_uniforms StreamClarity;
uniform float stream_clarity : hint_range(0.0, 1.0, 0.01) = 0.0;
uniform vec3 stream_clarity_zone = vec3(0.0, 22.0, 32.0); // center_x, full_half_width, fade_end

group_uniforms Roughness;
uniform float surface_roughness : hint_range(0.0, 1.0, 0.01) = 0.05;
uniform float foam_roughness : hint_range(0.0, 1.0, 0.01) = 0.05;

#if USE_CAUSTICS
group_uniforms Caustics;
uniform sampler2D caustics_texture;
uniform float caustics_strength = 2.0;
uniform vec2 caustics_scale = vec2(0.5);
#endif

group_uniforms Wave;
uniform sampler2D wave_texture;
#if !USE_UNSHADED
uniform sampler2D wave_normal_texture;
#endif
uniform float wave_softness : hint_range(0.0, 10.0, 0.1) = 3.0;
uniform vec2 wave_scale = vec2(0.2);
uniform vec2 wave_layer_scale = vec2(1.5);
uniform float wave_highlight : hint_range(0.0, 1.0, 0.05) = 0.5;

group_uniforms Wave.Motion;
uniform vec2 wave_velocity = vec2(0.02);

group_uniforms Foam;
uniform sampler2D foam_texture;
uniform float edge_foam_depth_size = 1.0;
uniform float wave_foam_amount : hint_range(0.0, 1.0, 0.01) = 0.8;
uniform float foam_start : hint_range(0.0, 1.0, 0.05) = 0.15;
uniform float foam_end : hint_range(0.0, 1.0, 0.05) = 0.3;
uniform float foam_exponent = 2.0;

#if USE_REFRACTION
group_uniforms Refraction;
uniform float refraction_amount = 0.5;
uniform float refraction_exponent = 0.5;
#endif

#if USE_DISPLACEMENT
group_uniforms Displacement;
uniform float displacement_amount = 0.3;
#endif

#if USE_STYLIZED_LIGHTING && !USE_UNSHADED
group_uniforms Lighting;
uniform float diffuse_steps = 12.0;
uniform float diffuse_smoothness : hint_range(0.0, 1.0, 0.01) = 0.2;
uniform float specular_steps = 12.0;
uniform float specular_smoothness : hint_range(0.0, 1.0, 0.01) = 0.2;
#endif

uniform sampler2D screen_texture : hint_screen_texture;
varying vec3 world_pos;

#if USE_CAUSTICS
vec3 sample_caustics(vec2 uv){
	vec2 caustics_uv = uv * caustics_scale;
	return vec3(
		texture(caustics_texture, caustics_uv).r,
		texture(caustics_texture, caustics_uv+vec2(0.02,0.02)).r,
		texture(caustics_texture, caustics_uv+vec2(0.03,0.01)).r
	);
}
#endif

vec4 sample_world_dpos(vec2 screen_uv, mat4 inv_proj_mat, mat4 inv_view_mat){
	float depth = texture(DEPTH_TEXTURE, screen_uv).r;
	#if GL_COMPATIBILITY
	depth = depth * 2.0 - 1.0;
	#endif
	
	vec4 clip_pos = vec4(screen_uv * 2.0 - 1.0, depth, 1.0);
	vec4 view_pos = inv_proj_mat * clip_pos;
	view_pos /= view_pos.w;
	vec4 world_dpos = inv_view_mat * view_pos;
	return world_dpos;
}

vec4 sample_wave(sampler2D tex, vec2 uv, vec2 velocity, float lod){
	vec2 base_uv = uv * wave_scale;
	vec2 wave_uv1 = (base_uv * wave_layer_scale) + (TIME * -velocity);
	float wave1 = textureLod(tex, wave_uv1, lod).r;
	
	vec2 wave_uv2 = base_uv + (TIME * velocity);
	vec4 wave2 = textureLod(tex, wave_uv2 - (wave1 * 0.1), lod);
	
	return wave2;
}

void vertex(){
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	
	#if USE_DISPLACEMENT
	float wave = sample_wave(wave_texture, world_pos.xz, wave_velocity, wave_softness).r;
	VERTEX.y += wave*displacement_amount;
	#endif
}

void fragment() {
	float wave = sample_wave(wave_texture, world_pos.xz, wave_velocity, wave_softness).r;
	wave = smoothstep(0.0,1.0,wave);
	float r1_fade = stream_clarity * (1.0 - smoothstep(stream_clarity_zone.y, stream_clarity_zone.z, abs(world_pos.x - stream_clarity_zone.x)));
	
	vec2 screen_uv = SCREEN_UV;
	
	// Refraction
	#if USE_REFRACTION
	float refr_scale = mix(1.0, 0.42, r1_fade);
	screen_uv += ((pow(wave, refraction_exponent)*2.0 - 0.5) * 0.01 * refraction_amount * refr_scale);
	
	vec4 world_dpos = sample_world_dpos(screen_uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	
	float pre_depth = pow(clamp((world_dpos.y - world_pos.y + depth_size)/depth_size, 0.0, 1.0), 4.0);
	screen_uv = mix(screen_uv, SCREEN_UV, pre_depth);
	if(world_dpos.y - world_pos.y > 0.0){
		screen_uv = SCREEN_UV;
	}
	#else
	vec4 world_dpos = sample_world_dpos(screen_uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	#endif
	
	world_dpos = sample_world_dpos(screen_uv, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX);
	
	vec2 surface_uv = world_dpos.xz * 0.2;
	
	float depth = pow(clamp((world_dpos.y - world_pos.y + depth_size)/depth_size, 0.0, 1.0), 4.0);
	if (north_coast_shelf_width > 0.0) {
		vec2 at = world_pos.xz;
		float from_bank = max(north_coast_bank.y - at.y, 0.0);
		float across = smoothstep(north_coast_bank.x, north_coast_bank.x + 5.0, at.x)
			* (1.0 - smoothstep(north_coast_bank.z - 6.0, north_coast_bank.z + 12.0, at.x));
		float shelf = across * (1.0 - smoothstep(0.0, north_coast_shelf_width, from_bank));
		float north = 1.0 - smoothstep(north_coast_bank.y, north_coast_bank.y + 0.3, at.y);
		depth = max(depth, shelf * north);
	}
	
	// Caustics
	#if USE_CAUSTICS
	vec3 caustics1 = sample_caustics(surface_uv + (TIME * -wave_velocity));
	vec3 caustics2 = sample_caustics((surface_uv + (caustics1.r*0.05)) + (TIME * (wave_velocity*0.5)));
	vec3 caustics = caustics2 * (1.0 - depth);
	#endif
	
	// Edge Foam (broken up by animated foam texture so shoreline isn't a solid polygon edge)
	float edge_foam_depth = clamp((world_dpos.y - world_pos.y + edge_foam_depth_size)/edge_foam_depth_size, 0.0, 1.0);
	float edge_ripple = texture(foam_texture, world_pos.xz * 0.35 + TIME * wave_velocity * 1.4).r;
	edge_foam_depth *= (0.45 + 0.55 * edge_ripple);
	
	// Wave Foam
	float wave_foam = wave;
	float foam = max(edge_foam_depth, wave_foam * wave_foam_amount);
	
	float foam_shape = 1.0 - texture(foam_texture, world_pos.xz * 0.5 - TIME * wave_velocity * 0.8).r;
	foam = clamp((foam - foam_start) / max(foam_end - foam_start, 0.01), 0.0, 1.0);
	foam = clamp((foam - foam_shape) / max(1.0 - foam_shape, 0.01), 0.0, 1.0);
	foam = pow(foam, foam_exponent);
	
	vec2 wave_nxy = vec2(0.0);
	#if !USE_UNSHADED
	vec3 wave_normal_map = sample_wave(wave_normal_texture, world_pos.xz, wave_velocity, wave_softness).rgb;
	wave_nxy = wave_normal_map.xy * 2.0 - 1.0;
	NORMAL_MAP = mix(wave_normal_map, vec3(0.5, 0.5, 1.0), r1_fade * 0.68);
	#endif

	vec3 flat_color = mix(depth_color, surface_color, depth).rgb;
	
	vec4 screen = texture(screen_texture, screen_uv);
	vec3 color = screen.rgb;
	#if USE_CAUSTICS
	color += vec3(pow(caustics * caustics_strength, vec3(2.0)));
	#endif
	color = mix(flat_color, color, bottom_tint_mix * depth);
	color = mix(color, surface_color.rgb, wave * wave_highlight);
	vec3 eff_foam_color = foam_color.rgb;
	if (r1_fade > 0.001) {
		float local_depth = max(world_pos.y - world_dpos.y, 0.0);
		float shallow = 1.0 - smoothstep(0.02, 0.90, local_depth);
		float deep_t = smoothstep(0.24, 1.35, local_depth);

		vec3 r1_shallow = vec3(0.11, 0.72, 0.57);
		vec3 r1_mid = vec3(0.028, 0.36, 0.43);
		vec3 r1_deep = vec3(0.004, 0.145, 0.22);
		vec3 r1_body = mix(mix(r1_mid, r1_deep, deep_t), r1_shallow, shallow * 0.86);

		float r1_bed_mix = clamp(0.045 + shallow * 0.46, 0.0, 0.56);
		vec3 r1_color = mix(r1_body, screen.rgb, r1_bed_mix);
		r1_color = mix(r1_color, r1_shallow, shallow * 0.22 + wave * 0.06);

		vec2 flow_dir = vec2(0.968, 0.252);
		vec2 perp_dir = vec2(-0.252, 0.968);
		float u_flow = dot(world_pos.xz, flow_dir);
		float v_flow = dot(world_pos.xz, perp_dir);

		float shore_dist = local_depth + (edge_ripple - 0.5) * 0.09 + (wave - 0.5) * 0.05;
		float shore_break = smoothstep(0.26, 0.68, edge_ripple * 0.72 + (1.0 - foam_shape) * 0.28);
		float shore_line = (1.0 - smoothstep(0.02, 0.17, shore_dist)) * shore_break;
		float shore_wisp = smoothstep(0.08, 0.16, shore_dist) * (1.0 - smoothstep(0.18, 0.30, shore_dist))
			* smoothstep(0.56, 0.82, edge_ripple) * 0.45;
		float streak_wave = sin(v_flow * 2.35 + wave * 3.8 + sin(u_flow * 0.38 + TIME * 0.52) * 1.6);
		float streak_break = smoothstep(0.46, 0.80, (1.0 - foam_shape) * 0.65 + edge_ripple * 0.35);
		float r1_streaks = smoothstep(0.76, 0.96, streak_wave) * streak_break * smoothstep(0.12, 0.55, local_depth) * 0.14;
		float r1_foam = clamp((shore_line + shore_wisp) * 0.85 + r1_streaks, 0.0, 1.0);

		float g1 = sin(u_flow * 0.95 + TIME * 1.15 + wave * 4.5 + wave_nxy.x * 2.2)
			* cos(v_flow * 3.8 + wave * 1.4 + wave_nxy.y * 2.4);
		float glint_mask = smoothstep(0.71, 0.94, g1) * smoothstep(0.32, 0.78, edge_ripple);
		float fresnel = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
		float glint = glint_mask * mix(0.45, 0.95, fresnel * sqrt(fresnel)) * (1.0 - r1_foam);
		vec3 glint_col = vec3(0.95, 0.98, 0.89);

		color = mix(color, r1_color, r1_fade);
		foam = mix(foam, r1_foam, r1_fade);
		eff_foam_color = mix(eff_foam_color, vec3(0.97, 0.93, 0.82), r1_fade);
		color = mix(color, glint_col, glint * 0.48 * r1_fade);
		EMISSION = glint_col * (glint * 0.16 * r1_fade);
	}
	color = mix(color, eff_foam_color, foam);
	
	ROUGHNESS = mix(mix(surface_roughness, 0.12, r1_fade), foam_roughness, foam);
	
	ALBEDO = color;
	//ALBEDO = vec3(NORMAL.xy * 1.0 -fresnel, 0.0);
}

#if USE_STYLIZED_LIGHTING && !USE_UNSHADED
void light(){
	float ndotl = dot(NORMAL, LIGHT) * ATTENUATION;
	//ndotl = smoothstep(0.0,1.0-ROUGHNESS,ndotl);
	float light = ndotl;
	
	float light_mult = light * diffuse_steps;
	float light_step_base = floor(light_mult);
	float light_factor = light_mult - light_step_base;
	
	light_factor = smoothstep(0.5 - diffuse_smoothness * 0.5, 0.5 + diffuse_smoothness * 0.5, light_factor);
	light = (light_step_base + light_factor) / diffuse_steps;
	
	DIFFUSE_LIGHT += (LIGHT_COLOR+ALBEDO) * light / PI;
	
	float roughness = mix(0.01, 0.99, ROUGHNESS);
	vec3 h = normalize(VIEW + LIGHT);
	float ndoth = clamp(dot(NORMAL, h), 0.0, 1.0) * ATTENUATION;
	float specular = clamp(pow(ndoth, 16.0/(roughness)), 0.1, 0.99);
	specular = mix(pow(specular, 2.0-roughness),0.00,pow(roughness, 0.1));
	
	float specular_mult = specular * specular_steps;
	float specular_step_base = floor(specular_mult);
	float specular_factor = specular_mult - specular_step_base;
	
	specular_factor = smoothstep(0.5 - specular_smoothness * 0.5, 0.5 + specular_smoothness * 0.5, specular_factor);
	specular = (specular_step_base + specular_factor) / specular_steps;
	
	SPECULAR_LIGHT += (LIGHT_COLOR + ALBEDO) * specular;
}
#endif
