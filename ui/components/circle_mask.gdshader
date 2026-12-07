shader_type canvas_item;
// Cắt ảnh (chân dung SubViewport) thành hình tròn, mép mềm.
uniform float radius = 0.5;
uniform float feather = 0.02;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float d = distance(UV, vec2(0.5));
	c.a *= 1.0 - smoothstep(radius - feather, radius, d);
	COLOR = c;
}
