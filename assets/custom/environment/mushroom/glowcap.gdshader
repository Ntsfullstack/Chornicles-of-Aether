shader_type spatial;
render_mode specular_disabled;

uniform float energy = 0.72;
varying vec3 glow;

void vertex() {
    // Cyan and magenta gills, dew and scales share the mesh with the cream stem.
    float accent = COLOR.b - min(COLOR.r, COLOR.g);
    glow = COLOR.rgb * smoothstep(0.19, 0.43, accent) * energy;
}

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 0.88;
    EMISSION = glow;
}
