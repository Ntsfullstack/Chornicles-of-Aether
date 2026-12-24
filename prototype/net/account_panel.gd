extends RefCounted
## Popup "Tài Khoản" (Đợt C2) mở từ Menu tạm dừng: Mã khôi phục, Khôi phục tài khoản, Xoá dữ liệu tài khoản
## (DELETE /api/account — yêu cầu Apple/Google). Offline: hiện "Cần kết nối mạng", không gọi gì.
## Dùng: preload("res://prototype/net/account_panel.gd").open(game, liveops)

const NetClientScript := preload("res://prototype/net/net_client.gd")


static func open(game: Node, liveops: Node) -> ModalPopup:
	var popup := ModalPopup.open(game.popup_layer, "Tài Khoản", 960)
	popup.name = "AccountPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
	var net: Node = liveops.net
	var online: bool = liveops.online()
	var grid := GridContainer.new()
	grid.name = "AccountRows"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 18)
	popup.body.add_child(grid)
	# --- Mã khôi phục ---
	grid.add_child(_label("Mã khôi phục", 24, CozyTheme.INK))
	var code := _label("", 30, CozyTheme.WOOD_DARK)
	code.name = "RecoveryCode"
	grid.add_child(code)
	var status := _label("", 21, CozyTheme.INK_SOFT)
	status.name = "Status"
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var show_code := func() -> void:
		var value: String = str(net.recovery_code())
		code.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED if not value.is_empty() else Node.AUTO_TRANSLATE_MODE_ALWAYS
		code.text = value if not value.is_empty() else "Cần kết nối mạng"
	show_code.call()
	if online and str(net.recovery_code()).is_empty():
		code.text = "Đang kết nối…"
		(func() -> void:
			await net.ensure_session()
			if is_instance_valid(code):
				show_code.call()).call()
	# --- Khôi phục ---
	grid.add_child(_label("Khôi phục tài khoản", 24, CozyTheme.INK))
	var recover_row := HBoxContainer.new()
	recover_row.add_theme_constant_override("separation", 12)
	grid.add_child(recover_row)
	var input := LineEdit.new()
	input.name = "RecoverInput"
	input.placeholder_text = "Mã 8 ký tự"  # fixC: câu ngắn để không bị cắt (EN "8-character code")
	input.max_length = 12
	input.custom_minimum_size = Vector2(340, 56)
	var input_box: StyleBox = input.get_theme_stylebox("normal").duplicate()
	input_box.content_margin_left = 14.0
	input.add_theme_stylebox_override("normal", input_box)
	recover_row.add_child(input)
	var recover := Button.new()
	recover.name = "RecoverButton"
	recover.text = "Khôi phục"
	recover.custom_minimum_size = Vector2(180, 56)
	recover.theme_type_variation = &"GhostButton"
	recover_row.add_child(recover)
	recover.pressed.connect(func() -> void:
		if not liveops.online():
			status.text = "Cần kết nối mạng để khôi phục tài khoản."
			return
		if input.text.strip_edges().length() < 8:
			status.text = "Mã khôi phục gồm 8 ký tự."
			return
		recover.disabled = true
		status.text = "Đang khôi phục…"
		var res: Dictionary = await liveops.recover_account(input.text)
		if not is_instance_valid(status):
			return
		recover.disabled = false
		status.text = (Loc.t("Đã khôi phục tài khoản · tải về %d nhân vật.") % int(res["restored"]) if int(res.get("restored", 0)) > 0
			else "Đã khôi phục tài khoản. Bản lưu đám mây sẽ được kiểm tra.") if bool(res.get("ok", false)) \
			else ("Mã không đúng." if int(res.get("code", 0)) == 404 else "Không kết nối được, thử lại sau.")
		if int(res.get("newer", 0)) > 0:
			status.text = liveops.NEWER_SAVE_TEXT
		show_code.call())
	# --- Xoá tài khoản ---
	grid.add_child(_label("Xoá dữ liệu tài khoản", 24, CozyTheme.INK))
	var wipe := Button.new()
	wipe.name = "DeleteAccountButton"
	wipe.text = "Xoá dữ liệu tài khoản"
	wipe.custom_minimum_size = Vector2(300, 56)
	wipe.theme_type_variation = &"GhostButton"
	grid.add_child(wipe)
	# Đã xoá tài khoản → online tắt hẳn; nút này đổi thành bật lại.
	var refresh_wipe := func() -> void:
		wipe.text = "Bật lại tính năng trực tuyến" if net.opted_out() else "Xoá dữ liệu tài khoản"
	refresh_wipe.call()
	if net.opted_out():
		status.text = "Tính năng trực tuyến đang tắt vì tài khoản đã bị xoá."
	wipe.pressed.connect(func() -> void:
		if net.opted_out():
			net.set_opted_out(false)
			refresh_wipe.call()
			status.text = "Đang kết nối…"
			await net.ensure_session()
			if is_instance_valid(status):
				status.text = ""
				show_code.call()
			return
		if not liveops.online():
			status.text = "Ngoại tuyến · không có dữ liệu tài khoản nào trên máy chủ để xoá."
			return
		var confirm := ModalPopup.confirm(game.popup_layer, "Xoá dữ liệu tài khoản",
			"Xoá vĩnh viễn bản lưu đám mây, điểm xếp hạng, bóng ma và hộp thư của tài khoản này trên máy chủ? Bản lưu trên máy vẫn giữ nguyên.",
			func() -> void:
				status.text = "Đang xoá…"
				var res: Dictionary = await liveops.delete_account()
				if is_instance_valid(status):
					status.text = "Đã xoá dữ liệu tài khoản trên máy chủ." if bool(res.get("ok", false)) else "Không kết nối được, thử lại sau."
					show_code.call()
					refresh_wipe.call(), "Xoá")
		confirm.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel()))
	# --- Analytics (Đợt D): cờ tài khoản analytics_enabled, mặc định TẮT (hỏi ở menu chính) ---
	grid.add_child(_label("Gửi dữ liệu sử dụng ẩn danh", 24, CozyTheme.INK))
	var analytics_toggle := CheckButton.new()
	analytics_toggle.name = "AnalyticsToggle"
	analytics_toggle.button_pressed = NetClientScript.analytics_enabled()
	analytics_toggle.custom_minimum_size = Vector2(220, 56)
	analytics_toggle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	analytics_toggle.text = "Bật" if analytics_toggle.button_pressed else "Tắt"
	analytics_toggle.toggled.connect(func(on: bool) -> void:
		analytics_toggle.text = "Bật" if on else "Tắt"
		NetClientScript.set_analytics_enabled(on))
	grid.add_child(analytics_toggle)
	# --- Chính sách quyền riêng tư (Apple/Google yêu cầu có link trong app) ---
	grid.add_child(_label("Chính sách quyền riêng tư", 24, CozyTheme.INK))
	var privacy := Button.new()
	privacy.name = "PrivacyButton"
	privacy.text = "Xem trang web"
	privacy.custom_minimum_size = Vector2(300, 56)
	privacy.theme_type_variation = &"GhostButton"
	privacy.pressed.connect(func() -> void: OS.shell_open(privacy_url()))
	grid.add_child(privacy)
	popup.body.add_child(status)
	popup.add_action("Đóng", Callable(), true)
	return popup


static func privacy_url() -> String:
	return "%s/privacy?lang=%s" % [NetClientScript.BASE_URL, "vi" if Loc.current() == "vi" else "en"]


static func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	CozyTheme.label_style(l, size, color, false, 0)
	return l
