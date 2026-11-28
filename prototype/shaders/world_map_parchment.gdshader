shader_type canvas_item;
render_mode unshaded;

uniform sampler2D exploration : filter_linear, repeat_disable;
uniform vec2 world_extent = vec2(64.0, 60.0);
uniform vec2 world_start = vec2(-32.0, -30.0);
uniform vec4 uv_window = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool circular = false;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = smoothstep(0.0, 1.0, fract(p));
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
        mix(hash(i + vec2(0, 1)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
    vec2 map_uv = uv_window.xy + UV * uv_window.zw;
    vec3 source = texture(TEXTURE, map_uv).rgb;
    float value = dot(source, vec3(0.299, 0.587, 0.114));
    float grain = (hash(FRAGCOORD.xy) - 0.5) * 0.065;
    float fibers = (noise(map_uv * vec2(840.0, 260.0)) - 0.5) * 0.09;
    float cloud = noise(map_uv * 11.0) * 0.68 + noise(map_uv * 35.0) * 0.32;
    vec2 edge_uv = min(map_uv, 1.0 - map_uv);
    float edge = smoothstep(-0.004, 0.062 + cloud * 0.025, min(edge_uv.x, edge_uv.y));
    vec3 ink = mix(vec3(0.34, 0.23, 0.15), vec3(0.94, 0.85, 0.63), pow(value, 0.62));
    ink += vec3(source.r - source.g, source.g - source.r, source.b - source.r) * 0.18;
    float explored = texture(exploration, map_uv).r;
    float cover = smoothstep(0.10, 0.82, explored + (cloud - 0.5) * 0.24);
    vec3 fog_ink = mix(vec3(0.66, 0.51, 0.35), vec3(0.88, 0.77, 0.54), cloud);
    vec3 paper = mix(fog_ink, ink, mix(0.08, 1.0, cover));
    vec2 grid_uv = (map_uv * world_extent + world_start) / 5.0;
    vec2 grid_dist = abs(fract(grid_uv + 0.5) - 0.5);
    vec2 grid = 1.0 - smoothstep(fwidth(grid_uv) * 0.25, fwidth(grid_uv) * 1.1, grid_dist);
    paper -= max(grid.x, grid.y) * 0.065;
    paper = mix(vec3(0.46, 0.30, 0.16), paper, mix(0.34, 1.0, edge));
    float inside = step(0.0, min(edge_uv.x, edge_uv.y));
    paper = mix(vec3(0.75, 0.61, 0.41), paper, inside);
    float alpha = circular ? 1.0 - smoothstep(0.488, 0.5, length(UV - 0.5)) : 1.0;
    COLOR = vec4(paper + grain + fibers, alpha);
}
