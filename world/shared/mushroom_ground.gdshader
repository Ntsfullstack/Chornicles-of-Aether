shader_type spatial;
render_mode cull_back, specular_disabled;
// Mặt đất R8 Rừng Nấm. COLOR: r = đường mòn, g = vách dốc, b = phát quang (rêu tím sáng nhẹ).

varying vec3 world_position;
varying vec3 tint;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    tint = COLOR.rgb;
}

void fragment() {
    vec2 at = world_position.xz;
    float patch = noise(at * 0.21) * 0.7 + noise(at * 0.85) * 0.3;
    float grain = noise(at * 4.5);
    vec3 moss = mix(vec3(0.07, 0.13, 0.09), vec3(0.15, 0.24, 0.14), patch);
    vec3 violet = mix(vec3(0.13, 0.10, 0.22), vec3(0.24, 0.17, 0.36), patch);
    vec3 ground = mix(moss, violet, tint.b * 0.85);
    vec3 dirt = mix(vec3(0.30, 0.23, 0.16), vec3(0.42, 0.33, 0.23), grain);
    vec3 rock = mix(vec3(0.30, 0.29, 0.33), vec3(0.42, 0.40, 0.45), grain);
    vec3 color = mix(ground, rock, tint.g);
    color = mix(color, dirt, tint.r * 0.9);
    float wet = 1.0 - smoothstep(0.1, 0.6, world_position.y);
    color = mix(color, vec3(0.08, 0.09, 0.11), wet * 0.6);
    ALBEDO = color;
    // Đốm bào tử phát sáng rất nhẹ trong lòng rừng.
    float spore = smoothstep(0.82, 0.95, noise(at * 1.7)) * tint.b * (1.0 - tint.r);
    EMISSION = vec3(0.45, 0.30, 0.95) * spore * 0.35;
    ROUGHNESS = mix(0.9, 0.7, wet);
}
