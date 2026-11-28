extends Control
## Màn hình tiêu đề: logo, vòng ma pháp xoay, chạm để vào sảnh.

@onready var sigil: Control = %Sigil
@onready var logo: Control = %Logo
@onready var tap_hint: Label = %TapHint

var _t := 0.0
var _leaving := false


func _ready() -> void:
	%Version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	%Settings.pressed.connect(func(): SettingsPanel.open(self))
	%Reset.pressed.connect(func():
		ModalPopup.confirm(self, "Xoá dữ liệu", "Toàn bộ tiến trình sẽ bị xoá và không thể khôi phục.",
			func():
				GameState.reset_game()
				Router.toast("Đã xoá dữ liệu")))
	sigil.draw.connect(_draw_sigil)

	# Intro
	logo.modulate.a = 0.0
	logo.position.y += 30
	tap_hint.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.3)
	tw.tween_property(logo, "modulate:a", 1.0, 1.2)
	tw.parallel().tween_property(logo, "position:y", logo.position.y - 30, 1.2)
	tw.tween_callback(_pulse_hint)


func _pulse_hint() -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(tap_hint, "modulate:a", 1.0, 0.9)
	tw.tween_property(tap_hint, "modulate:a", 0.35, 0.9)


func _process(delta: float) -> void:
	_t += delta
	sigil.queue_redraw()


func _draw_sigil() -> void:
	var c := sigil.size * 0.5
	var gold := Color(Palette.GOLD, 0.35)
	var cyan := Color(Palette.AETHER, 0.25)
	var r1 := 400.0
	sigil.draw_arc(c, r1, 0, TAU, 128, gold, 2.0, true)
	sigil.draw_arc(c, r1 - 26, 0, TAU, 128, Color(gold, 0.2), 1.5, true)
	sigil.draw_arc(c, 250, 0, TAU, 96, cyan, 2.0, true)
	# Rune ticks xoay chậm
	for i in 48:
		var a := TAU * i / 48.0 + _t * 0.05
		var tick := 18.0 if i % 4 == 0 else 8.0
		sigil.draw_line(c + Vector2.from_angle(a) * (r1 - 4), c + Vector2.from_angle(a) * (r1 - 4 - tick), gold, 2.0, true)
	# Ngôi sao 2 lớp xoay ngược chiều
	for layer in 2:
		var rot := _t * (0.08 if layer == 0 else -0.05)
		var pts := PackedVector2Array()
		var n := 6 if layer == 0 else 8
		for i in n + 1:
			var a := rot + TAU * i / n
			pts.append(c + Vector2.from_angle(a) * (330.0 if layer == 0 else 250.0))
		for i in n:
			sigil.draw_line(pts[i], pts[(i + (2 if layer == 0 else 3)) % n], gold if layer == 0 else cyan, 1.5, true)


func _gui_input(event: InputEvent) -> void:
	if _leaving:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_leaving = true
		accept_event()
		Router.go("home")
