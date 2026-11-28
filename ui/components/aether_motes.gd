class_name AetherMotes
extends CPUParticles2D
## Bụi sáng ma pháp bay lơ lửng (CPU particles: chạy ổn trên máy yếu).

@export var area := Vector2(1920, 1080)
@export var tint: Color = Palette.GOLD_BRIGHT


func _ready() -> void:
	amount = 60
	lifetime = 9.0
	preprocess = 9.0
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = area * 0.5
	position = area * 0.5
	direction = Vector2(0, -1)
	spread = 25.0
	gravity = Vector2(0, -6)
	initial_velocity_min = 8.0
	initial_velocity_max = 30.0
	scale_amount_min = 2.0
	scale_amount_max = 6.0
	texture = _soft_dot()
	var g := Gradient.new()
	g.set_color(0, Color(tint, 0.0))
	g.set_color(1, Color(tint, 0.0))
	g.add_point(0.2, Color(tint, 0.9))
	g.add_point(0.8, Color(tint, 0.6))
	color_ramp = g
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


func _soft_dot() -> ImageTexture:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length() / (n / 2.0)
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0) ** 2))
	return ImageTexture.create_from_image(img)
