class_name NaturePalette
## Bảng màu nền kiểu Stylized Nature MegaKit (cỏ vàng-xanh ấm, đường đất cát).
## Dùng chung cho làng (R0) và Rừng Lam Vụ (R1) để không có vệt màu ở cổng bắc.

const GRASS_A := Color("#7A9C38")
const GRASS_B := Color("#62862E")
const GRASS_C := Color("#97AE48")
const DIRT_A := Color("#CDAA6C")
const DIRT_B := Color("#B28E57")
const ROCK := Color("#8C8E86")
const SAND := Color("#DCCB9C")


static func apply(material: ShaderMaterial) -> void:
    material.set_shader_parameter("grass_a", GRASS_A)
    material.set_shader_parameter("grass_b", GRASS_B)
    material.set_shader_parameter("grass_c", GRASS_C)
    material.set_shader_parameter("dirt_a", DIRT_A)
    material.set_shader_parameter("dirt_b", DIRT_B)
    material.set_shader_parameter("rock", ROCK)
    material.set_shader_parameter("sand", SAND)
