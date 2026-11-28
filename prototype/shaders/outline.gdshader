shader_type spatial;
// Viền đen kiểu "inverted hull": vẽ mặt sau của mesh, đẩy ra theo pháp tuyến.
// Gắn làm next_pass của vật liệu toon cho nhân vật và quái.
render_mode cull_front, unshaded, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.08, 0.07, 0.14, 1.0);
uniform float outline_width = 0.018;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform bool character_cutout = false;
uniform bool character_mist = false;
varying float character_height;

void vertex() {
	character_height = VERTEX.y;
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	if (fade < 0.5) {
		discard;
	}
	if (character_cutout && COLOR.a > 0.1 && COLOR.a < 0.35
			&& character_height < 0.18 + 0.22 * abs(sin(UV.x * 97.0))) discard;
	if (character_mist && COLOR.a > 0.6) {
		float grain = fract(0.7548777 * floor(FRAGCOORD.x) + 0.5698403 * floor(FRAGCOORD.y));
		if (grain > smoothstep(0.08, 1.6, character_height) * 0.54) discard;
	}
	ALBEDO = outline_color.rgb;
}
