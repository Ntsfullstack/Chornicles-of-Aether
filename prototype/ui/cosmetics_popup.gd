extends RefCounted
## Popup "Trang Phục & Hào Quang" (Đợt D): 3 tab Khung / Hào Quang / Danh Hiệu, món đã có và món khoá
## (kèm nguồn nhận), Trang bị / Gỡ, khung xem trước trực tiếp (chân dung + khung + hào quang + tên · danh hiệu).
## Không class_name: preload("res://prototype/ui/cosmetics_popup.gd").
##   CosmeticsPopup.open(game, tab := 0)
## `game` cần popup_layer; có char_stats thì hiện tên + danh hiệu thành tựu của khay; có HUD thì
## mượn ảnh chân dung đã chụp (không chụp lại). Chỉ trang trí, không cộng chỉ số.

const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")
const LOCK_ICON := "res://assets/icons/game-icons/ui_lock.svg"
const LIST_W := 900.0
const PREVIEW_W := 460.0


static func open(game: Node, tab: int = 0) -> ModalPopup:
	if game.has_method("_cosmetics_sync_lists"):
		game._cosmetics_sync_lists()
	var popup := ModalPopup.open(game.popup_layer, "Trang Phục & Hào Quang", 1480)
	popup.name = "CosmeticsPopup"
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	popup.body.add_theme_constant_override("separation", 14)
	var note := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
	note.text = "Chỉ để trang trí — dùng chung cho cả 5 nhân vật của tài khoản."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup.body.add_child(note)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 16)
	popup.body.add_child(tabs)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 20)
	popup.body.add_child(row)
	var scroll := ScrollContainer.new()
	scroll.name = "ListScroll"
	scroll.custom_minimum_size = Vector2(LIST_W, 600)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var preview := PanelContainer.new()
	preview.name = "Preview"
	preview.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 16))
	preview.custom_minimum_size = Vector2(PREVIEW_W, 600)
	row.add_child(preview)

	var ctx: Dictionary = {"tab": clampi(tab, 0, 2), "selected": ""}
	var buttons: Array[Button] = []
	# Lambda chụp biến theo giá trị → gọi lại qua ctx để thẻ con thấy bản refresh thật.
	var refresh := func() -> void: (ctx["refresh"] as Callable).call()
	ctx["refresh"] = func() -> void:
		var kind: String = Cosmetics.KINDS[int(ctx["tab"])]
		for i: int in buttons.size():
			buttons[i].theme_type_variation = &"PrimaryButton" if i == int(ctx["tab"]) else &"GhostButton"
		for child: Node in list.get_children():
			list.remove_child(child)
			child.queue_free()
		for id: String in _entries(game, kind):
			list.add_child(_card(game, kind, id, ctx, refresh))
		for child: Node in preview.get_children():
			preview.remove_child(child)
			child.queue_free()
		preview.add_child(_preview(game, kind, str(ctx["selected"])))
		popup.set_meta("tab", int(ctx["tab"]))
	for i: int in Cosmetics.KINDS.size():
		var b := Button.new()
		b.name = "Tab_" + Cosmetics.KINDS[i]
		b.text = Cosmetics.kind_tab(Cosmetics.KINDS[i])
		b.custom_minimum_size = Vector2(280, 64)
		b.add_theme_font_size_override("font_size", 26)
		var which: int = i
		b.pressed.connect(func() -> void:
			ctx["tab"] = which
			ctx["selected"] = ""
			refresh.call())
		tabs.add_child(b)
		buttons.append(b)
	popup.set_meta("show_tab", func(which: int) -> void:
		ctx["tab"] = clampi(which, 0, 2)
		ctx["selected"] = ""
		refresh.call())
	popup.set_meta("select", func(id: String) -> void:
		ctx["selected"] = id
		refresh.call())
	refresh.call()
	popup.add_action("Đóng", Callable(), true)
	return popup


## "" (mặc định) + id theo thứ tự: đã có trước, khoá sau. Tab Danh Hiệu có thêm danh hiệu thành tựu của khay.
static func _entries(game: Node, kind: String) -> Array[String]:
	var owned_ids: Array[String] = []
	var locked_ids: Array[String] = []
	for id: String in Cosmetics.ids_of_kind(kind):
		if Cosmetics.owns(id):
			owned_ids.append(id)
		else:
			locked_ids.append(id)
	if kind == "title":
		for t: String in _achievement_titles(game):
			owned_ids.append(Cosmetics.ACH_PREFIX + t)
	var out: Array[String] = [""]
	out.append_array(owned_ids)
	out.append_array(locked_ids)
	return out


static func _achievement_titles(game: Node) -> Array[String]:
	var stats: Variant = game.get("char_stats") if game != null else null
	if stats is CharacterStats:
		return Achievements.titles(stats)
	return []


static func _is_owned(id: String) -> bool:
	return id.is_empty() or id.begins_with(Cosmetics.ACH_PREFIX) or Cosmetics.owns(id)


static func _card(game: Node, kind: String, id: String, ctx: Dictionary, refresh: Callable) -> Control:
	var owned: bool = _is_owned(id)
	var equipped: bool = Cosmetics.equipped(kind) == id
	var selected: bool = str(ctx["selected"]) == id
	var card := PanelContainer.new()
	card.name = "Card_" + (id if not id.is_empty() else "none").replace(":", "_")
	card.set_meta("cosmetic_id", id)
	card.set_meta("owned", owned)
	var sb: StyleBoxFlat = CozyTheme.slot_box(Cosmetics.color_of(id, CozyTheme.WOOD) if not id.is_empty() else CozyTheme.WOOD, selected or equipped)
	card.add_theme_stylebox_override("panel", sb)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			ctx["selected"] = id
			refresh.call())
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	card.add_child(h)
	h.add_child(_swatch(kind, id, owned))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(texts)
	var name_l := CozyTheme.label_style(Label.new(), 26, CozyTheme.INK, true, 0)
	name_l.text = Cosmetics.display_name(id) if not id.is_empty() else Cosmetics.kind_none_label(kind)
	if kind == "title" and not id.is_empty():
		name_l.add_theme_color_override("font_color", Cosmetics.color_of(id, Color("#C8741F")).darkened(0.35))
	texts.add_child(name_l)
	var desc_text: String = str(Cosmetics.def_of(id).get("desc", ""))
	if id.begins_with(Cosmetics.ACH_PREFIX):
		desc_text = "Danh hiệu nhận từ Thành Tựu của nhân vật này."
	if not desc_text.is_empty():
		var desc := CozyTheme.label_style(Label.new(), 19, CozyTheme.INK_SOFT, false, 0)
		desc.text = desc_text
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(desc)
	var source: String = str(Cosmetics.def_of(id).get("source", ""))
	if not source.is_empty():
		var src := CozyTheme.label_style(Label.new(), 18, CozyTheme.AMBER if not owned else CozyTheme.GOOD, false, 0)
		src.name = "Source"
		src.text = Loc.t("Nguồn: %s") % Loc.t(source)
		src.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		texts.add_child(src)
	for child: Node in texts.get_children():
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var action := Button.new()
	action.name = "Action"
	action.custom_minimum_size = Vector2(200, 64)
	if not owned:
		action.text = "Chưa sở hữu"
		action.disabled = true
		action.icon = load(LOCK_ICON) if ResourceLoader.exists(LOCK_ICON) else null
		action.expand_icon = false
		action.add_theme_constant_override("icon_max_width", 26)
		action.add_theme_color_override("icon_disabled_color", CozyTheme.INK_SOFT)
		card.modulate = Color(1, 1, 1, 0.72)
	elif equipped:
		action.text = "Gỡ" if not id.is_empty() else "Đang dùng"
		action.disabled = id.is_empty()
		action.theme_type_variation = &"GhostButton"
		action.pressed.connect(func() -> void:
			Cosmetics.unequip(kind)
			ctx["selected"] = ""
			refresh.call())
	else:
		action.text = "Trang bị ngay" if not id.is_empty() else "Dùng mặc định"  # "Trang bị" đã là danh từ (Equipment)
		action.theme_type_variation = &"PrimaryButton"
		action.pressed.connect(func() -> void:
			Cosmetics.equip(kind, id)
			ctx["selected"] = id
			refresh.call())
	h.add_child(action)
	return card


## Ô nhỏ bên trái thẻ: vòng khung / hào quang thu nhỏ / chấm màu danh hiệu.
static func _swatch(kind: String, id: String, owned: bool) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(84, 84)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var inner: Control
	if id.is_empty():
		inner = TextureRect.new()
		(inner as TextureRect).texture = CozyTheme.tex("buttonRound_beige")
		(inner as TextureRect).expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		inner.size = Vector2(64, 64)
		inner.position = Vector2(10, 10)
	elif kind == "frame":
		inner = Cosmetics.make_frame_ring(id, 28.0)
		inner.position = (box.custom_minimum_size - inner.size) * 0.5
	elif kind == "aura":
		inner = Cosmetics.make_aura_preview(id, 34.0)
		inner.position = (box.custom_minimum_size - inner.size) * 0.5
	else:
		inner = Control.new()
		inner.size = Vector2(84, 84)
		var col: Color = Cosmetics.color_of(id, Color("#FFD36B"))
		inner.draw.connect(func() -> void:
			var c := Vector2(42, 42)
			var pts := PackedVector2Array()
			for i: int in 10:
				var r: float = 30.0 if i % 2 == 0 else 13.0
				var a: float = -PI * 0.5 + TAU * i / 10.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			inner.draw_colored_polygon(pts, col)
			inner.draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.5), 2.0, true))
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(inner)
	if not owned:
		box.modulate = Color(0.55, 0.55, 0.55, 1.0)
	return box


## Khung xem trước: chọn món nào thì thử món đó, các loại khác giữ món đang trang bị.
static func _preview(game: Node, kind: String, selected: String) -> Control:
	var col := VBoxContainer.new()
	col.name = "PreviewBody"
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	var head := CozyTheme.label_style(Label.new(), 24, CozyTheme.INK_SOFT, true, 0)
	head.text = "Xem trước"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var shown: Dictionary = {}
	for k: String in Cosmetics.KINDS:
		shown[k] = Cosmetics.equipped(k)
	if not selected.is_empty() or kind == "":
		shown[kind] = selected
	var stage := Control.new()
	stage.name = "Stage"
	stage.custom_minimum_size = Vector2(PREVIEW_W - 40, 330)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(stage)
	var center := Vector2((PREVIEW_W - 40) * 0.5, 150)
	if not str(shown["aura"]).is_empty():
		var aura: Control = Cosmetics.make_aura_preview(str(shown["aura"]), 150.0)
		aura.position = center + Vector2(0, 110) - aura.size * 0.5
		stage.add_child(aura)
	var base := TextureRect.new()
	base.texture = CozyTheme.tex("buttonRound_beige")
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.size = Vector2(196, 210)
	base.position = center - Vector2(98, 98)
	stage.add_child(base)
	var face: TextureRect = _hud_portrait(game)
	if face != null:
		var portrait := TextureRect.new()
		portrait.name = "Portrait"
		portrait.texture = face.texture
		portrait.material = face.material
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.position = center - Vector2(80, 80)
		portrait.size = Vector2(160, 160)
		stage.add_child(portrait)
	if not str(shown["frame"]).is_empty():
		var ring: Control = Cosmetics.make_frame_ring(str(shown["frame"]), 86.0)
		ring.position = center - ring.size * 0.5
		stage.add_child(ring)
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 6)
	col.add_child(name_row)
	var name_l := CozyTheme.label_style(Label.new(), 28, CozyTheme.WOOD_DARK, true, 0)
	var stats: Variant = game.get("char_stats") if game != null else null
	name_l.text = (stats as CharacterStats).display_name() if stats is CharacterStats else "Lữ Khách"
	name_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_row.add_child(name_l)
	var title_id: String = str(shown["title"])
	if not title_id.is_empty():
		var dot := CozyTheme.label_style(Label.new(), 28, CozyTheme.WOOD_DARK, true, 0)
		dot.text = "·"
		name_row.add_child(dot)
		var t := CozyTheme.label_style(Label.new(), 26, Cosmetics.color_of(title_id, Color("#FFD36B")), true, 6)
		t.name = "PreviewTitle"
		t.text = Cosmetics.display_name(title_id)
		name_row.add_child(t)
	var sel_name := CozyTheme.label_style(Label.new(), 20, CozyTheme.INK_SOFT, false, 0)
	sel_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sel_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sel_name.text = "Bấm một thẻ để thử trước khi trang bị." if selected.is_empty() else Cosmetics.display_name(selected)
	col.add_child(sel_name)
	return col


## Ảnh chân dung HUD đã chụp sẵn (TextureRect có shader cắt tròn trong PlayerStatus) — mượn lại, không chụp mới.
static func _hud_portrait(game: Node) -> TextureRect:
	var hud: Variant = game.get("hud_root") if game != null else null
	if not (hud is Control):
		return null
	var top: Node = (hud as Control).get_node_or_null("PlayerStatus")
	if top == null:
		return null
	for child: Node in top.get_children():
		if child is TextureRect and (child as TextureRect).material is ShaderMaterial and (child as TextureRect).texture != null:
			return child
	return null
