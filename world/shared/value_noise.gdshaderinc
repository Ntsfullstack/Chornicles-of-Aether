// Value noise đọc từ texture bake sẵn (tools/bake_value_noise.gd) thay cho 4 phép hash
// + nội suy smoothstep mỗi lần gọi. Cùng lưới 1 ô / 1 đơn vị, chu kỳ 64 ô, giá trị 0..1.
// Mipmap làm octave tần số cao mờ dần ở xa thay vì nhấp nháy.
global uniform sampler2D value_noise_tex : filter_linear_mipmap, repeat_enable;

float noise(vec2 p) {
	return texture(value_noise_tex, p * 0.015625).r;
}
