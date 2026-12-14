shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Shallow river: use the opaque depth buffer, blend the bed through the water
// without a screen-colour copy or a second depth lookup for refraction.
uniform sampler2D bed_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D waves : repeat_enable, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
    pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float rise = textureLod(waves, pos.xz * 0.18 - TIME * vec2(0.035, 0.012), 0.0).r * 0.08;
    VERTEX.y += rise;
    pos.y += rise;
}

void fragment() {
    float z = texture(bed_depth, SCREEN_UV).r;
    #if CURRENT_RENDERER == RENDERER_COMPATIBILITY
        z = z * 2.0 - 1.0;
    #endif
    vec4 bed = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
    float d = max(0.0, pos.y - (INV_VIEW_MATRIX * bed).y / bed.w);
    vec2 flow = vec2(dot(pos.xz, vec2(0.968, 0.252)), dot(pos.xz, vec2(-0.252, 0.968)));
    float current = texture(waves, flow * vec2(0.12, 0.39) - TIME * vec2(0.05, 0.009)).r;
    float detail = texture(waves, pos.zx * 0.47 + TIME * vec2(0.013, -0.041)).r;
    float noise = current * 0.62 + detail * 0.38;
    float shallow = 1.0 - smoothstep(0.04, 1.05, d);
    vec3 body = mix(vec3(0.044, 0.41, 0.46), vec3(0.024, 0.20, 0.28), smoothstep(0.42, 1.5, d));
    body = mix(body, vec3(0.14, 0.79, 0.61), shallow);
    body *= 0.75 + noise * 0.52;
    float foam = (1.0 - smoothstep(0.025, 0.20, d + (noise - 0.5) * 0.17))
                 * smoothstep(0.18, 0.62, detail);
    float sparkle = smoothstep(0.64, 0.82, noise) * smoothstep(0.27, 0.66, d);
    float accent = max(foam, sparkle * 0.64);
    ALBEDO = mix(body, vec3(0.94, 0.99, 0.90), accent);
    ALPHA = mix(0.94 - shallow * 0.38, 1.0, accent);
}
