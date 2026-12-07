class_name SafeArea
extends MarginContainer
## Tự thêm lề theo vùng an toàn (tai thỏ / Dynamic Island / thanh home) trên điện thoại.
## Đặt làm container gốc cho phần UI tương tác; ảnh nền thì để tràn viền bên ngoài.

@export var base_margin := Vector4(48, 24, 48, 24)  # trái, trên, phải, dưới


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_viewport().size_changed.connect(_apply)
	_apply()


## Lề vùng an toàn (trái, trên, phải, dưới) theo đơn vị khung nhìn; 0 trên máy tính.
static func screen_insets(viewport: Viewport) -> Vector4:
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if not OS.has_feature("mobile") or screen.x <= 0 or safe.size.x <= 0 or viewport == null:
		return Vector4.ZERO
	var k := viewport.get_visible_rect().size / screen
	return Vector4(safe.position.x * k.x, safe.position.y * k.y,
		(screen.x - safe.end.x) * k.x, (screen.y - safe.end.y) * k.y)


## true: lề = max(base_margin, lề an toàn + 12) — cho bảng toàn màn hình đã có lề rộng sẵn.
## false (mặc định): lề = base_margin + lề an toàn — cho HUD.
@export var combine_max := false


func _apply() -> void:
	var extra := SafeArea.screen_insets(get_viewport())
	var m := base_margin + extra
	if combine_max:
		m = Vector4(maxf(base_margin.x, extra.x + 12.0), maxf(base_margin.y, extra.y + 8.0),
			maxf(base_margin.z, extra.z + 12.0), maxf(base_margin.w, extra.w + 8.0))
	add_theme_constant_override("margin_left", int(m.x))
	add_theme_constant_override("margin_top", int(m.y))
	add_theme_constant_override("margin_right", int(m.z))
	add_theme_constant_override("margin_bottom", int(m.w))
