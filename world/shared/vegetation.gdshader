shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(1.0);
uniform bool textured = false;
uniform bool alpha_cutout = false;
uniform float wind = 0.0;
uniform bool river_oak = false;
uniform float fade_distance = 0.0;
// Cỏ/hoa: gốc hoà vào màu nền, ngọn sáng hơn (kiểu cỏ vẽ tay).
uniform float ground_blend = 0.0;
uniform float blend_height = 0.9;
uniform vec4 ground_color : source_color = vec4(0.42, 0.56, 0.24, 1.0);
varying float local_height;
// Đổi màu lá (vd. lá thu cam) giữ sáng tối của texture.
uniform vec4 tint : source_color = vec4(1.0);
uniform float tint_amount = 0.0;
// Đá trong bối cảnh sáng (làng R0): tăng sáng vùng tối, giữ sắc độ rêu, ánh ấm nhẹ.
uniform float stone_lift = 0.0;
uniform vec4 stone_lift_color : source_color = vec4(0.70, 0.66, 0.58, 1.0);
// Hỗ trợ Vertex Color AO + gradient tán cây (Blender stylized trees).
uniform bool use_vertex_color = false;
uniform float sun_wrap = 0.0;
// Cây sát camera mờ dần (dither) để camera không chui vào tán.
uniform bool occlude = true;  // tắt cho cỏ/hoa: bỏ qua đục lỗ quanh nhân vật + mờ sát camera
const float NEAR_FADE_START = 10.0;
const float NEAR_FADE_END = 5.0;
varying flat float distance_to_camera;
varying vec3 world_pos;
// Vị trí ngực người chơi (cập nhật mỗi khung từ prototype_main). Cây nằm giữa camera và
// người chơi được đục lỗ dither để luôn nhìn thấy nhân vật.
global uniform vec3 occlusion_target;
const float OCCLUSION_RADIUS = 2.8;

void vertex() {
    vec3 at = MODEL_MATRIX[3].xyz;
    distance_to_camera = distance(at, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
    float height = max(VERTEX.y, 0.0);
    if (river_oak) {
        // Bend upper limbs together with the crown. Leave the collision trunk untouched.
        float reach = smoothstep(2.3, 6.5, height) * INSTANCE_CUSTOM.b;
        float spread = INSTANCE_CUSTOM.r;
        VERTEX.x += reach * (VERTEX.x * mix(-0.08, 0.24, spread) + (spread - 0.5) * 0.86);
        VERTEX.y -= reach * spread * 0.88;
        float crown = smoothstep(2.5, 8.2, height);
        vec3 shade = mix(vec3(0.46, 0.66, 0.75), vec3(0.72, 0.77, 0.51), INSTANCE_CUSTOM.g);
        vec3 sun = mix(vec3(0.77, 0.95, 0.91), vec3(1.09, 1.0, 0.69), INSTANCE_CUSTOM.g);
        COLOR.rgb *= mix(vec3(1.0), mix(shade, sun, crown), INSTANCE_CUSTOM.b);
    }
    local_height = VERTEX.y;
    float sway = sin(at.x * 0.39 + at.z * 0.17 + TIME * 1.6) * wind * height * height;
    VERTEX.xz += vec2(sway, sway * 0.45);
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    // Đã mờ hẳn (fragment sẽ discard toàn bộ): gộp mọi đỉnh về gốc cây để tam giác suy biến,
    // GPU không raster/tô pixel nào. Ảnh không đổi; cây sau tầm fade_distance không còn tốn fill.
    if (fade_distance > 0.0 && distance_to_camera >= fade_distance) {
        VERTEX = vec3(0.0);
    }
}

void fragment() {
    vec4 sample_color = textured ? texture(albedo, UV) * color : color;
    if (alpha_cutout && sample_color.a < 0.5) {
        discard;
    }
    if (fade_distance > 0.0 && distance_to_camera > fade_distance - 8.0) {
        float fade = 1.0 - smoothstep(fade_distance - 8.0, fade_distance, distance_to_camera);
        float dither = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
        if (dither > fade) {
            discard;
        }
    }
    if (occlude) {
    vec3 cam = CAMERA_POSITION_WORLD;
    vec3 seg = occlusion_target - cam;
    float seg_len2 = max(dot(seg, seg), 0.0001);
    float t = clamp(dot(world_pos - cam, seg) / seg_len2, 0.0, 1.0);
    if (t > 0.04 && t < 0.94) {
        float d = distance(world_pos, cam + seg * t);
        float hide = (1.0 - smoothstep(OCCLUSION_RADIUS * 0.45, OCCLUSION_RADIUS, d)) * 0.82;
        float dither2 = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
        if (dither2 < hide) {
            discard;
        }
    }
    float near = distance(world_pos, CAMERA_POSITION_WORLD);
    if (near < NEAR_FADE_START) {
        float keep = smoothstep(NEAR_FADE_END, NEAR_FADE_START, near);
        float dn = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
        if (dn > keep) {
            discard;
        }
    }
    }
    vec3 albedo_rgb = sample_color.rgb;
    if (use_vertex_color) {
        albedo_rgb *= COLOR.rgb;
    }
    if (tint_amount > 0.0) {
        float lum = dot(albedo_rgb, vec3(0.299, 0.587, 0.114));
        albedo_rgb = mix(albedo_rgb, tint.rgb * (0.55 + lum * 1.1), tint_amount);
    }
    if (stone_lift > 0.0) {
        float lum = dot(albedo_rgb, vec3(0.299, 0.587, 0.114));
        // Nhân sáng (giữ sắc độ: rêu vẫn xanh) mạnh hơn ở vùng tối, kèm chút ánh ấm của stone_lift_color.
        float boost = 1.0 + stone_lift * (1.0 - smoothstep(0.10, 0.55, lum)) * 1.6;
        vec3 warm = stone_lift_color.rgb / max(dot(stone_lift_color.rgb, vec3(0.299, 0.587, 0.114)), 0.01);
        albedo_rgb *= boost * mix(vec3(1.0), warm, stone_lift * 0.35);
    }
    if (ground_blend > 0.0) {
        float t = smoothstep(0.0, blend_height, local_height);
        albedo_rgb = mix(ground_color.rgb, albedo_rgb, mix(1.0 - ground_blend, 1.0, t));
        albedo_rgb *= mix(0.92, 1.12, t);
    }
    ALBEDO = albedo_rgb;
    ROUGHNESS = 0.92;
}

void light() {
    float lambert = dot(NORMAL, LIGHT);
    float band = mix(0.49, 1.0, smoothstep(0.06, 0.44, lambert));
    if (sun_wrap > 0.0) {
        float wrap = smoothstep(-0.25, 0.65, lambert);
        vec3 shadow_tint = vec3(0.42, 0.50, 0.58);
        vec3 lit_tint = vec3(1.06, 1.04, 0.96);
        vec3 toon_col = mix(shadow_tint, lit_tint, smoothstep(0.08, 0.52, lambert));
        float rim = pow(clamp(1.0 - max(dot(NORMAL, VIEW), 0.0), 0.0, 1.0), 2.6) * wrap;
        DIFFUSE_LIGHT += (toon_col + vec3(0.24, 0.22, 0.10) * rim * sun_wrap) * ATTENUATION * LIGHT_COLOR.rgb / PI;
    } else {
        DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR.rgb / PI;
    }
}
