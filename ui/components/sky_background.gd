@tool
class_name SkyBackground
extends ColorRect
## Nền procedural có sẵn các preset cho từng bối cảnh truyện.
## Khi có ảnh nền thật: gán `art_texture`, shader sẽ bị thay bằng ảnh.

const SHADER := preload("res://shaders/sky_background.gdshader")

const PRESETS := {
	"night_sky": {
		"color_top": Color(0.03, 0.04, 0.12), "color_mid": Color(0.14, 0.11, 0.34),
		"color_bottom": Color(0.50, 0.28, 0.45), "aurora_color": Color(0.40, 0.90, 1.0),
		"fog_color": Color(0.10, 0.10, 0.25), "aurora_strength": 0.7, "star_density": 0.7, "fog_strength": 0.4,
	},
	"forest": {
		"color_top": Color(0.02, 0.07, 0.08), "color_mid": Color(0.06, 0.20, 0.18),
		"color_bottom": Color(0.10, 0.28, 0.20), "aurora_color": Color(0.55, 1.0, 0.70),
		"fog_color": Color(0.12, 0.25, 0.22), "aurora_strength": 0.35, "star_density": 0.2, "fog_strength": 0.8,
	},
	"ruins": {
		"color_top": Color(0.10, 0.07, 0.10), "color_mid": Color(0.30, 0.18, 0.20),
		"color_bottom": Color(0.60, 0.35, 0.22), "aurora_color": Color(1.0, 0.60, 0.35),
		"fog_color": Color(0.30, 0.20, 0.18), "aurora_strength": 0.3, "star_density": 0.1, "fog_strength": 0.7,
	},
	"dawn": {
		"color_top": Color(0.15, 0.20, 0.45), "color_mid": Color(0.55, 0.45, 0.70),
		"color_bottom": Color(1.0, 0.72, 0.55), "aurora_color": Color(1.0, 0.90, 0.70),
		"fog_color": Color(0.80, 0.65, 0.70), "aurora_strength": 0.4, "star_density": 0.05, "fog_strength": 0.5,
	},
	"abyss": {
		"color_top": Color(0.02, 0.01, 0.05), "color_mid": Color(0.12, 0.03, 0.18),
		"color_bottom": Color(0.30, 0.05, 0.25), "aurora_color": Color(0.80, 0.40, 1.0),
		"fog_color": Color(0.10, 0.02, 0.12), "aurora_strength": 0.9, "star_density": 0.4, "fog_strength": 0.6,
	},
}

@export var preset: String = "night_sky":
	set(v):
		preset = v
		_apply_preset(v)

@export var art_texture: Texture2D:
	set(v):
		art_texture = v
		if is_node_ready():
			_setup_material()
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_material()
	resized.connect(_update_aspect)
	_update_aspect()


func _setup_material() -> void:
	if art_texture:
		material = null  # dùng ảnh thật, tắt shader
		return
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	_apply_preset(preset)
	_update_aspect()


func _update_aspect() -> void:
	if material and size.y > 0:
		(material as ShaderMaterial).set_shader_parameter("aspect", size.x / size.y)


func _apply_preset(preset_name: String) -> void:
	if not material:
		return
	var p: Dictionary = PRESETS.get(preset_name, PRESETS.night_sky)
	for k in p:
		(material as ShaderMaterial).set_shader_parameter(k, p[k])


## Đổi bối cảnh mượt: mờ ra, đổi preset, mờ vào.
func transition_to(preset_name: String, duration := 0.6) -> void:
	if preset_name == preset:
		return
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color(0.2, 0.2, 0.2), duration * 0.5)
	tw.tween_callback(func(): preset = preset_name)
	tw.tween_property(self, "modulate", Color.WHITE, duration * 0.5)


func _draw() -> void:
	if art_texture:
		draw_texture_rect(art_texture, Rect2(Vector2.ZERO, size), false)
