shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
// Mặt đất Rừng Lam Vụ — dùng CHUNG bảng màu, vân loang và cách chiếu sáng với đất làng
// (prototype/shaders/ground.gdshader) để không có vệt cắt màu ở cổng bắc. Splat quyết định
// vùng: R = cỏ, G = đất/đường mòn, B = đá, A = cát bờ suối.

uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform vec4 grass_a : source_color = vec4(0.369, 0.549, 0.290, 1.0);
uniform vec4 grass_b : source_color = vec4(0.290, 0.471, 0.247, 1.0);
uniform vec4 grass_c : source_color = vec4(0.494, 0.627, 0.333, 1.0);
uniform vec4 dirt_a : source_color = vec4(0.560, 0.360, 0.260, 1.0);
uniform vec4 dirt_b : source_color = vec4(0.440, 0.290, 0.220, 1.0);
uniform vec4 rock : source_color = vec4(0.47, 0.48, 0.49, 1.0);
uniform vec4 sand : source_color = vec4(0.70, 0.62, 0.45, 1.0);
// R1 river bridge vertical slice (default off so other regions stay untouched).
uniform bool river_garden_enabled = false;
uniform sampler2D river_garden_mask : filter_linear, repeat_disable;
uniform vec4 river_garden_rect = vec4(-25.0, -125.0, 50.0, 42.0);

varying vec3 world_pos;

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < 4; i++) {
        v += a * noise(p);
        p *= 2.1;
        a *= 0.5;
    }
    return v;
}

void vertex() {
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = world_pos.xz;
    float n = fbm(p * 0.18);
    float n2 = fbm(p * 0.9 + 17.0);
    vec4 w = texture(splat, UV);
    float total = max(dot(w, vec4(1.0)), 0.001);
    w /= total;

    // Cỏ: 3 tông xanh + vùng sáng tối macro + hạt cọ vẽ tay (giống làng, bớt bệt xanh).
    float macro = fbm(p * 0.055 + 7.3);
    float blade = noise(p * 2.8) * 0.65 + noise(p * 6.8) * 0.35;
    vec3 grass = mix(grass_b.rgb, grass_a.rgb, smoothstep(0.26, 0.64, n * 0.68 + macro * 0.32));
    grass = mix(grass, grass_c.rgb, smoothstep(0.56, 0.82, n2 * 0.65 + macro * 0.35) * 0.52);
    grass *= mix(0.92, 1.07, blade);
    // Đất đường mòn: 2 tông + sỏi lấm tấm (giống làng).
    vec3 dirt = mix(dirt_b.rgb, dirt_a.rgb, smoothstep(0.35, 0.7, n2));
    dirt *= 0.91 + 0.18 * noise(p * 4.0);
    vec3 stone = rock.rgb * (0.88 + 0.24 * noise(p * 2.5));
    // Vách đá: vách tây cạnh lối Đầm Lầy + mọi mặt đá dốc (pháp tuyến thế giới từ đạo hàm).
    // Màu ở không gian linear (đã tối hơn bản sRGB) — đá nâu xám ấm có vân + rêu, không bạc trắng dưới nắng.
    vec3 world_normal = normalize(cross(dFdy(world_pos), dFdx(world_pos)));
    float steep = smoothstep(0.82, 0.55, abs(world_normal.y));
    float west_cliff = (1.0 - smoothstep(-79.0, -62.0, p.x)) * (1.0 - smoothstep(17.0, 27.0, abs(p.y + 80.0)));
    float swamp_cliff = max(west_cliff, steep);
    vec2 cliff_face = vec2(p.y * 0.65 + p.x * 0.3, world_pos.y);
    float strata = noise(cliff_face * vec2(0.36, 2.8));
    float moss = smoothstep(0.36, 0.68, fbm(cliff_face * 0.55));
    vec3 weathered = mix(vec3(0.07, 0.07, 0.055), vec3(0.17, 0.15, 0.11), strata);
    stone = mix(stone, mix(weathered, grass_b.rgb * 0.75, moss * 0.6), swamp_cliff);
    vec3 beach = sand.rgb * (0.94 + 0.12 * noise(p * 3.0));

    // Viền đường răng cưa mềm theo noise + dải rêu chuyển tiếp giữa cỏ và đường đất.
    float edge = (n2 - 0.5) * 0.5;
    float path = smoothstep(0.30, 0.62, w.g + edge);
    float path_rim = path * (1.0 - path) * 4.0;
    float rocky = smoothstep(0.30, 0.62, w.b + edge * 0.6);
    float sandy = smoothstep(0.25, 0.60, w.a + edge * 0.6);
    vec3 col = grass;
    col = mix(col, beach, sandy);
    col = mix(col, stone, rocky);
    col = mix(col, dirt, path);
    col = mix(col, grass_b.rgb * 0.86, path_rim * 0.28);
    if (river_garden_enabled) {
        float env = 0.0;
        float rm_shade = 0.0;
        vec2 ruv = (p - river_garden_rect.xy) / river_garden_rect.zw;
        if (ruv.x > 0.0 && ruv.x < 1.0 && ruv.y > 0.0 && ruv.y < 1.0) {
            vec4 rm = texture(river_garden_mask, ruv);
            env = rm.a;
            rm_shade = rm.b;
            float moss_n = mix(n, n2, 0.35);
            float moss_w = clamp(rm.g * mix(0.76, 1.24, moss_n), 0.0, 1.0) * env * (1.0 - path * 0.85);
            float wet_w = clamp(rm.r * mix(0.82, 1.18, n2), 0.0, 1.0) * env;
            vec3 moss_dark = mix(grass_b.rgb, grass_c.rgb, 0.42) * vec3(1.06, 0.98, 0.62);
            vec3 moss_gold = mix(grass_c.rgb, sand.rgb, 0.42) * vec3(1.05, 0.96, 0.50);
            vec3 golden_moss = mix(moss_dark, moss_gold, smoothstep(0.26, 0.78, moss_n));
            vec3 wet_bank = mix(dirt_b.rgb * vec3(0.32, 0.30, 0.26), mix(dirt_b.rgb, grass_b.rgb, 0.35) * vec3(0.46, 0.45, 0.38), smoothstep(0.24, 0.78, n2));
            col = mix(col, golden_moss, moss_w * 0.72);
            col = mix(col, wet_bank, wet_w * 0.80);
            col = mix(col, moss_dark, path_rim * env * 0.24);
        }
        // Keep the R0 north-gate boundary seamless while unifying R1 forest floor beyond the river.
        float r1_in = smoothstep(37.0, 48.0, -p.y);
        float forest_env = max(env, r1_in);
        float mottle = mix(n2, blade, 0.35);
        vec3 trail_dark = dirt_b.rgb * 0.72;
        vec3 trail_warm = mix(dirt_a.rgb * 1.04, sand.rgb * 0.88, smoothstep(0.48, 0.85, blade));
        vec3 mottled_dirt = mix(trail_dark, trail_warm, smoothstep(0.24, 0.76, mottle));
        col = mix(col, mottled_dirt, path * max(env * 0.74, r1_in * 0.54));
        // Broken moss and ochre on the trail shoulder, retaining a clear centre.
        float verge = smoothstep(0.04, 0.33, w.g + edge * 0.48) * (1.0 - path);
        vec3 litter = mix(grass_b.rgb * vec3(0.70, 0.82, 0.72), dirt_b.rgb,
                          smoothstep(0.34, 0.71, mottle));
        col = mix(col, litter, verge * forest_env * 0.62);

        // Localized feathered R1 landmark floor palettes (zero extra texture fetches).
        float d_crys = length(p - vec2(-7.4, -68.5)) + (n - 0.5) * 4.2 + (n2 - 0.5) * 1.8;
        float crys_m = (1.0 - smoothstep(3.5, 11.5, d_crys)) * (1.0 - path * 0.55) * r1_in;
        vec3 mineral_slate = mix(rock.rgb * vec3(0.46, 0.56, 0.68), rock.rgb * vec3(0.76, 0.88, 0.98), smoothstep(0.26, 0.78, n2 * 0.65 + blade * 0.35));
        mineral_slate = mix(mineral_slate, rock.rgb * vec3(0.55, 0.88, 1.05), (1.0 - smoothstep(1.5, 5.2, d_crys)) * 0.25);
        col = mix(col, mineral_slate, crys_m * 0.72);

        float d_grave = length(p - vec2(19.2, -87.2)) + (macro - 0.5) * 5.0 + (n - 0.5) * 3.0;
        float grave_m = (1.0 - smoothstep(6.0, 14.5, d_grave)) * (1.0 - env * 0.7) * r1_in;
        vec3 grave_moss = mix(grass_b.rgb * vec3(0.58, 0.78, 0.86), mix(grass_b.rgb, rock.rgb, 0.42) * vec3(0.68, 0.80, 0.84), smoothstep(0.28, 0.76, n * 0.6 + n2 * 0.4));
        col = mix(col, grave_moss, grave_m * (1.0 - path * 0.45) * 0.68);

        float d_camp = length(p - vec2(21.2, -130.5)) + (n - 0.5) * 4.4 + (n2 - 0.5) * 2.0;
        float camp_m = (1.0 - smoothstep(5.5, 13.5, d_camp)) * r1_in;
        vec3 camp_earth = mix(dirt_b.rgb * vec3(0.92, 0.80, 0.68), mix(dirt_a.rgb, sand.rgb, 0.25) * vec3(1.04, 0.92, 0.78), smoothstep(0.24, 0.76, n2 * 0.65 + blade * 0.35));
        float hearth = 1.0 - smoothstep(1.0, 3.4, length(p - vec2(21.8, -130.0)) + (n2 - 0.5) * 1.1);
        camp_earth = mix(camp_earth, dirt_b.rgb * vec3(0.46, 0.36, 0.30), hearth * 0.55);
        col = mix(col, camp_earth, camp_m * 0.68);

        float d_view = length(p - vec2(-9.0, -153.0)) + (macro - 0.5) * 4.6 + (n - 0.5) * 2.6;
        float view_m = (1.0 - smoothstep(5.5, 14.5, d_view)) * mix(0.65, 1.0, smoothstep(2.5, 5.2, world_pos.y)) * r1_in;
        vec3 gold_hill = mix(grass_c.rgb * vec3(1.08, 1.02, 0.66), mix(grass_c.rgb, sand.rgb, 0.45) * vec3(1.12, 1.04, 0.68), smoothstep(0.28, 0.78, n * 0.55 + blade * 0.45));
        col = mix(col, gold_hill, view_m * (1.0 - path * 0.65) * 0.64);

        // Unified dappled warm sun & cool canopy shadows across R1.
        float dapple = macro * 0.50 + n * 0.32 + n2 * 0.12 + blade * 0.06;
        float fleck = smoothstep(0.32, 0.74, n2 * 0.65 + blade * 0.35);
        float forest_shade = (1.0 - smoothstep(0.28, 0.50, dapple)) * mix(0.52, 0.48, env) * forest_env;
        forest_shade = (forest_shade + grave_m * 0.24 * (1.0 - env)) * (1.0 - view_m * 0.58) * (1.0 - camp_m * 0.26);
        float shade = clamp(max(rm_shade * mix(1.28, 0.90, fleck), forest_shade), 0.0, 0.94);
        float sun = smoothstep(0.45, 0.67, dapple) * mix(0.68, 1.0, fleck) * (1.0 - smoothstep(0.15, 0.78, rm_shade)) * forest_env;
        sun = clamp(sun * (1.0 - grave_m * 0.55) + view_m * 0.32 * mix(0.75, 1.0, fleck), 0.0, 1.0);
        vec3 canopy_tint = mix(vec3(1.0), vec3(0.25, 0.42, 0.46) + env * vec3(-0.09, -0.06, 0.12), shade);
        col *= mix(canopy_tint, vec3(1.35, 1.17, 0.80), sun * mix(0.76, 0.85, env));
    }
    ALBEDO = col;
    ROUGHNESS = 0.95;
}

void light() {
    // Cùng công thức với đất làng (không chia PI) để độ sáng khớp nhau.
    float ndl = dot(NORMAL, LIGHT);
    float intensity = mix(0.45, 1.0, smoothstep(0.1, 0.3, ndl));
    DIFFUSE_LIGHT += min(vec3(intensity) * ATTENUATION * LIGHT_COLOR.rgb, vec3(1.0));
}
