shader_type spatial;
render_mode specular_disabled;

uniform float energy = 0.65;
varying vec3 glow;

void vertex() {
    // Glacial cyan crystal facets & warm amber cores softly glow while snow/stone stay matte.
    float cool_accent = COLOR.b - COLOR.r;
    float warm_accent = COLOR.r - COLOR.b;
    float ice_glow = smoothstep(0.22, 0.48, cool_accent) * step(0.45, COLOR.b);
    float ember_glow = smoothstep(0.35, 0.60, warm_accent) * step(0.75, COLOR.r);
    glow = COLOR.rgb * max(ice_glow, ember_glow * 0.9) * energy;
}

void fragment() {
    ALBEDO = COLOR.rgb;
    ROUGHNESS = 0.85;
    EMISSION = glow;
}
