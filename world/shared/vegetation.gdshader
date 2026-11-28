shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(1.0);
uniform bool textured = false;
uniform bool alpha_cutout = false;
uniform float wind = 0.0;
uniform float fade_distance = 0.0;
varying flat float distance_to_camera;
varying vec3 world_pos;
// Vị trí ngực người chơi (cập nhật mỗi khung từ prototype_main). Cây nằm giữa camera và
// người chơi được đục lỗ dither để luôn nhìn thấy nhân vật.
global uniform vec3 occlusion_target;
const float OCCLUSION_RADIUS = 2.2;

void vertex() {
    vec3 at = MODEL_MATRIX[3].xyz;
    distance_to_camera = distance(at, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
    float height = max(VERTEX.y, 0.0);
    float sway = sin(at.x * 0.39 + at.z * 0.17 + TIME * 1.6) * wind * height * height;
    VERTEX.xz += vec2(sway, sway * 0.45);
    world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
    ALBEDO = sample_color.rgb;
    ROUGHNESS = 0.92;
}

void light() {
    float lambert = dot(NORMAL, LIGHT);
    float band = mix(0.49, 1.0, smoothstep(0.06, 0.44, lambert));
    DIFFUSE_LIGHT += band * ATTENUATION * LIGHT_COLOR.rgb / PI;
}
