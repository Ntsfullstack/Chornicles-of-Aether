class_name SettingsPanel
## Popup cài đặt: âm lượng, tốc độ chữ, thời gian chờ chế độ Auto.

const ROWS := [
	["music", "Nhạc nền", 0.0, 1.0, 0.05],
	["sfx", "Hiệu ứng", 0.0, 1.0, 0.05],
	["voice", "Lồng tiếng", 0.0, 1.0, 0.05],
	["text_speed", "Tốc độ chữ", 0.5, 3.0, 0.25],
	["auto_delay", "Chờ khi Auto (giây)", 0.5, 4.0, 0.25],
]


static func open(host: Node) -> ModalPopup:
	var p := ModalPopup.open(host, "Cài Đặt", 1000)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 32)
	grid.add_theme_constant_override("v_separation", 22)
	p.body.add_child(grid)

	for row in ROWS:
		var key: String = row[0]
		var name := Label.new()
		name.text = row[1]
		name.custom_minimum_size.x = 300
		grid.add_child(name)

		var slider := HSlider.new()
		slider.min_value = row[2]
		slider.max_value = row[3]
		slider.step = row[4]
		slider.value = GameState.get_setting(key)
		slider.custom_minimum_size = Vector2(440, 48)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(slider)

		var val := Label.new()
		val.theme_type_variation = &"GoldLabel"
		val.custom_minimum_size.x = 90
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(val)

		var fmt := func(v: float) -> String:
			return "%d%%" % roundi(v * 100) if row[3] <= 1.0 else ("%.2fx" % v if key == "text_speed" else "%.2fs" % v)
		val.text = fmt.call(slider.value)
		slider.value_changed.connect(func(v: float):
			val.text = fmt.call(v)
			GameState.set_setting(key, v))

	p.add_action("Đóng", func(): GameState.save_game(), true)
	return p
