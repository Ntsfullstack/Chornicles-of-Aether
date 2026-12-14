shader_type spatial;
render_mode cull_back, specular_disabled;

varying vec3 world_position;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 at = world_position.xz;
    float patch = noise(at * 0.23) * 0.7 + noise(at * 0.9) * 0.3;
    float grain = noise(at * 5.0);
    vec3 moss = mix(vec3(0.07, 0.11, 0.057), vec3(0.18, 0.24, 0.10), patch);
    vec3 mud = mix(vec3(0.115, 0.077, 0.055), vec3(0.25, 0.16, 0.106), grain);
    float wet_edge = 1.0 - smoothstep(0.17, 0.75, world_position.y);
    vec3 albedo_col = mix(moss, mud, max(wet_edge, smoothstep(0.48, 0.73, patch)));
    float rough = mix(0.92, 0.72, wet_edge);

    // Localized Pool A (-125, -55) wet earth, lush moss, and soft bank transition (strictly <= 19 m).
    float pool_dist = length(at - vec2(-125.0, -55.0));
    float pool_fade = 1.0 - smoothstep(13.5, 19.0, pool_dist);
    if (pool_fade > 0.0) {
        float bank_h = world_position.y + (patch - 0.5) * 0.24 + (grain - 0.5) * 0.07;
        vec3 wet_earth = mix(vec3(0.058, 0.048, 0.038), vec3(0.118, 0.090, 0.065), grain);
        vec3 damp_bank = mix(vec3(0.112, 0.110, 0.070), vec3(0.185, 0.172, 0.104), patch * 0.65 + grain * 0.35);
        vec3 lush_moss = mix(vec3(0.085, 0.168, 0.078), vec3(0.215, 0.305, 0.125), clamp(patch * 0.8 + grain * 0.25, 0.0, 1.0));
        lush_moss = mix(lush_moss, vec3(0.135, 0.195, 0.082), smoothstep(0.58, 0.88, grain) * 0.35);

        float wet_to_bank = smoothstep(0.14, 0.44, bank_h);
        float bank_to_moss = smoothstep(0.36, 0.82, bank_h);
        vec3 pool_col = mix(wet_earth, damp_bank, wet_to_bank);
        pool_col = mix(pool_col, lush_moss, bank_to_moss);
        pool_col = mix(pool_col, damp_bank * 0.92, smoothstep(0.66, 0.88, patch) * bank_to_moss * 0.32);

        float pool_wet = 1.0 - smoothstep(0.15, 0.52, bank_h);
        float pool_rough = mix(0.90, 0.54, pool_wet);
        float local_blend = pool_fade * smoothstep(0.0, 0.35, pool_fade + (patch - 0.5) * 0.25);
        albedo_col = mix(albedo_col, pool_col, local_blend);
        rough = mix(rough, pool_rough, local_blend);
    }

    ALBEDO = albedo_col;
    ROUGHNESS = rough;
}
