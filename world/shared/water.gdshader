shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform vec4 deep_color : source_color = vec4(0.14, 0.36, 0.48, 1.0);
uniform vec4 ripple_color : source_color = vec4(0.29, 0.60, 0.64, 1.0);
uniform vec4 foam_color : source_color = vec4(0.67, 0.88, 0.82, 1.0);

void vertex() {
    VERTEX.y += 0.026 * sin(UV.y * 2.8 - TIME * 1.7) * sin(UV.x * PI);
}

void fragment() {
    float edge = min(UV.x, 1.0 - UV.x);
    float ripples = sin(UV.y * 1.9 - TIME * 1.3 + sin(UV.x * 9.0) * 1.6);
    float foam = 1.0 - smoothstep(0.015, 0.125, edge + ripples * 0.035);
    ALBEDO = mix(mix(deep_color.rgb, ripple_color.rgb, smoothstep(0.60, 0.98, ripples) * 0.6),
        foam_color.rgb, foam * 0.8);
    ROUGHNESS = 0.6;
}
