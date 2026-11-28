class_name SafeArea
extends MarginContainer
## Tự thêm lề theo vùng an toàn (tai thỏ / Dynamic Island / thanh home) trên điện thoại.
## Đặt làm container gốc cho phần UI tương tác; ảnh nền thì để tràn viền bên ngoài.

@export var base_margin := Vector4(48, 24, 48, 24)  # trái, trên, phải, dưới


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_apply)
	_apply()


func _apply() -> void:
	var extra := Vector4.ZERO
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if OS.has_feature("mobile") and screen.x > 0 and safe.size.x > 0:
		var vp := get_viewport().get_visible_rect().size
		var k := vp / screen
		extra = Vector4(
			safe.position.x * k.x,
			safe.position.y * k.y,
			(screen.x - safe.end.x) * k.x,
			(screen.y - safe.end.y) * k.y)
	add_theme_constant_override("margin_left", int(base_margin.x + extra.x))
	add_theme_constant_override("margin_top", int(base_margin.y + extra.y))
	add_theme_constant_override("margin_right", int(base_margin.z + extra.z))
	add_theme_constant_override("margin_bottom", int(base_margin.w + extra.w))
