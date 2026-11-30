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
    ALBEDO = mix(moss, mud, max(wet_edge, smoothstep(0.48, 0.73, patch)));
    ROUGHNESS = mix(0.92, 0.72, wet_edge);
}
