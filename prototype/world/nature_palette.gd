class_name NaturePalette
## Bảng màu nền kiểu Stylized Nature MegaKit (cỏ vàng-xanh ấm, đường đất cát).
## Dùng chung cho làng (R0) và Rừng Lam Vụ (R1) để không có vệt màu ở cổng bắc.

const GRASS_A := Color("#628F3B")
const GRASS_B := Color("#467332")
const GRASS_C := Color("#88A646")
const DIRT_A := Color("#C9A56A")
const DIRT_B := Color("#A88450")
const ROCK := Color("#828680")
const SAND := Color("#D8C698")


static func apply(material: ShaderMaterial) -> void:
    material.set_shader_parameter("grass_a", GRASS_A)
    material.set_shader_parameter("grass_b", GRASS_B)
    material.set_shader_parameter("grass_c", GRASS_C)
    material.set_shader_parameter("dirt_a", DIRT_A)
    material.set_shader_parameter("dirt_b", DIRT_B)
    material.set_shader_parameter("rock", ROCK)
    material.set_shader_parameter("sand", SAND)
