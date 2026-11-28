shader_type spatial;
// Viền đen kiểu "inverted hull": vẽ mặt sau của mesh, đẩy ra theo pháp tuyến.
// Gắn làm next_pass của vật liệu toon cho nhân vật và quái.
render_mode cull_front, unshaded, shadows_disabled;

uniform vec4 outline_color : source_color = vec4(0.08, 0.07, 0.14, 1.0);
uniform float outline_width = 0.018;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	if (fade < 0.5) {
		discard;
	}
	ALBEDO = outline_color.rgb;
}
