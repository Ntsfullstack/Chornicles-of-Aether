shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;

uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform vec4 grass : source_color = vec4(0.35, 0.53, 0.29, 1.0);
uniform vec4 dirt : source_color = vec4(0.51, 0.33, 0.24, 1.0);
uniform vec4 rock : source_color = vec4(0.41, 0.44, 0.45, 1.0);
uniform vec4 sand : source_color = vec4(0.66, 0.59, 0.43, 1.0);

void fragment() {
    vec4 weights = texture(splat, UV);
    vec3 color = (grass.rgb * weights.r + dirt.rgb * weights.g
        + rock.rgb * weights.b + sand.rgb * weights.a) / max(dot(weights, vec4(1.0)), 0.01);
    float variation = sin(UV.x * 270.0) * sin(UV.y * 223.0 + UV.x * 177.0);
    ALBEDO = color * (0.96 + 0.08 * variation);
    ROUGHNESS = 1.0;
}

void light() {
    float lambert = dot(NORMAL, LIGHT);
    float light_band = mix(0.43, 1.0, smoothstep(0.10, 0.35, lambert));
    DIFFUSE_LIGHT += light_band * ATTENUATION * LIGHT_COLOR.rgb / PI;
}
