extends Control
## Danh sách chương dạng thẻ cuộn ngang.

@onready var cards: HBoxContainer = %Cards


func _ready() -> void:
	%Back.pressed.connect(func(): Router.go("home"))
	var i := 0
	for c in GameData.chapters():
		var card := _card(c)
		cards.add_child(card)
		card.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(card, "modulate:a", 1.0, 0.35)
		i += 1


func _card(c: Dictionary) -> Control:
	var unlocked: bool = GameState.is_chapter_unlocked(c.id) and c.file != ""
	var cleared := GameState.is_chapter_cleared(c.id)

	var panel := PanelContainer.new()
	panel.theme_type_variation = &"GlassPanel"
	panel.custom_minimum_size = Vector2(500, 0)
	if not unlocked:
		panel.modulate = Color(0.6, 0.6, 0.7)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	# Ảnh minh hoạ chương (preview nền procedural)
	var art := SkyBackground.new()
	art.preset = c.bg
	art.custom_minimum_size = Vector2(0, 380)
	art.clip_contents = true
	col.add_child(art)
	var num := Label.new()
	num.text = "%02d" % c.number
	num.theme_type_variation = &"TitleLabel"
	num.add_theme_font_size_override("font_size", 140)
	num.modulate.a = 0.55
	num.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	num.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	num.grow_vertical = Control.GROW_DIRECTION_BEGIN
	num.position -= Vector2(12, 0)
	art.add_child(num)

	var eyebrow := Label.new()
	eyebrow.text = "CHƯƠNG %d" % c.number
	eyebrow.theme_type_variation = &"GoldLabel"
	eyebrow.add_theme_font_size_override("font_size", 22)
	col.add_child(eyebrow)

	var title := Label.new()
	title.text = c.title
	title.theme_type_variation = &"HeaderLabel"
	col.add_child(title)

	var summary := Label.new()
	summary.text = c.summary
	summary.theme_type_variation = &"MutedLabel"
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(summary)

	# Phần thưởng
	var reward: Dictionary = c.get("reward", {})
	if not reward.is_empty():
		var rrow := HBoxContainer.new()
		rrow.add_theme_constant_override("separation", 10)
		rrow.add_child(VectorIcon.make("gem", 30))
		var rl := Label.new()
		rl.text = "x%d   ·   EXP %d" % [reward.get("crystal", 0), reward.get("exp", 0)]
		rl.add_theme_font_size_override("font_size", 22)
		rrow.add_child(rl)
		if cleared:
			var done := Label.new()
			done.text = "  ·  Đã nhận"
			done.theme_type_variation = &"MutedLabel"
			done.add_theme_font_size_override("font_size", 20)
			rrow.add_child(done)
		col.add_child(rrow)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 84)
	if not unlocked:
		btn.text = "Chưa mở khoá" if c.file != "" else "Sắp ra mắt"
		btn.disabled = true
	elif cleared:
		btn.text = "Xem lại"
		btn.theme_type_variation = &"GhostButton"
	else:
		btn.text = "Bắt đầu"
		btn.theme_type_variation = &"PrimaryButton"
	var chapter_id: String = c.id
	btn.pressed.connect(func(): Router.go("story", {"chapter": chapter_id}))
	col.add_child(btn)
	return panel
