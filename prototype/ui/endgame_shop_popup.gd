extends RefCounted
## Popup Cửa Hàng endgame (Đợt D): "Cửa Hàng Rạn Nứt" (rift_point) và "Cửa Hàng Đấu Trường" (arena_point).
## Logic/giá ở prototype/world/endgame_shop.gd + data/world/endgame_shop.json.
##   EndgameShopPopup.open(game, shop, "rift")
##   EndgameShopPopup.add_entry_button(game, container, "arena")  # nút "Cửa Hàng" ở popup cổng/đấu trường
## `game` cần popup_layer, char_stats; tuỳ chọn _show_progress_banner(), _show_combat_text(), _queue_save().

const ShopLogic := preload("res://prototype/world/endgame_shop.gd")
const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")
const COLUMNS := 2
const CARD_WIDTH := 700
const SCROLL_HEIGHT := 600
const KIND_LABELS := {"frame": "Khung", "aura": "Hào Quang", "title": "Danh Hiệu"}


static func open(game: Node, shop: RefCounted, shop_id: String) -> ModalPopup:
	var def: Dictionary = shop.shop(shop_id)
	var popup := ModalPopup.open(game.popup_layer, str(def.get("title", "Cửa Hàng")), COLUMNS * CARD_WIDTH + 80)
	popup.name = "EndgameShopPopup"
	popup.set_meta("shop_id", shop_id)
	popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	CozyTheme.label_style(popup.title_label, 40, CozyTheme.INK)
	var balance := CozyTheme.label_style(Label.new(), 26, Color(str(def.get("accent", "#7A3FB8"))), true, 0)
	balance.name = "Balance"
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	balance.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # đã dịch qua Loc.t
	popup.body.add_child(balance)
	var hint := CozyTheme.label_style(Label.new(), 19, CozyTheme.INK_SOFT, false, 0)
	hint.text = "Nguyên liệu giới hạn mỗi tuần (làm mới Thứ Hai) · Trang phục mua một lần, dùng chung mọi khay."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	popup.body.add_child(hint)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.custom_minimum_size = Vector2(COLUMNS * CARD_WIDTH + 30, SCROLL_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	popup.body.add_child(scroll)
	var grid := GridContainer.new()
	grid.name = "Rows"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	popup.add_action("Đóng", Callable(), true)
	refresh(game, shop, shop_id, popup)
	return popup


## Vẽ lại số dư + các dòng (sau khi mua).
static func refresh(game: Node, shop: RefCounted, shop_id: String, popup: ModalPopup) -> void:
	if not is_instance_valid(popup):
		return
	var stats: CharacterStats = game.char_stats
	var cur: ItemData = ItemDB.get_item(shop.currency(shop_id))
	var balance := popup.body.find_child("Balance", true, false) as Label
	balance.text = "%s: %d" % [Loc.t(cur.item_name) if cur != null else shop.currency(shop_id), shop.balance(stats, shop_id)]
	var grid := popup.body.find_child("Rows", true, false) as GridContainer
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for e: Variant in shop.entries(shop_id):
		grid.add_child(_row(game, shop, shop_id, e, popup))


static func _row(game: Node, shop: RefCounted, shop_id: String, e: Dictionary, popup: ModalPopup) -> Control:
	var stats: CharacterStats = game.char_stats
	var key: String = ShopLogic.entry_key(e)
	var cosmetic: bool = ShopLogic.is_cosmetic(e)
	var card := PanelContainer.new()
	card.name = "Row_" + key
	card.custom_minimum_size = Vector2(CARD_WIDTH, 112)
	card.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 12))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	card.add_child(row)
	var item: ItemData = null if cosmetic else ItemDB.get_item(key)
	if cosmetic:
		row.add_child(_swatch(e))
	elif item != null:
		row.add_child(ItemPortrait.make(item, 80))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var name_label := CozyTheme.label_style(Label.new(), 22, CozyTheme.INK, true, 0)
	name_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_label.text = _display_name(e, item)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(name_label)
	var sub := CozyTheme.label_style(Label.new(), 18, CozyTheme.INK_SOFT, false, 0)
	sub.name = "Limit"
	sub.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var reason: String = shop.check(stats, shop_id, key)
	if cosmetic:
		var kind: String = Loc.t(str(KIND_LABELS.get(str(e.get("kind", "")), "Trang phục")))
		sub.text = "%s · %s" % [kind, Loc.t("Đã sở hữu") if ShopLogic.cosmetic_owned(key) else Loc.t("Mua một lần")]
	else:
		var limit: int = int(e.get("weekly", 0))
		var text: String = Loc.t("%d/%d tuần này") % [shop.bought_count(shop_id, key), limit] if limit > 0 else Loc.t("Không giới hạn")
		if int(e.get("count", 1)) > 1:
			text = "×%d · %s" % [int(e.get("count", 1)), text]
		sub.text = text
	col.add_child(sub)
	var price := CozyTheme.label_style(Label.new(), 24, CozyTheme.AMBER if reason != "Không đủ điểm" else CozyTheme.BAD, true, 0)
	price.name = "Price"
	price.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	price.text = str(int(e.get("price", 0)))
	price.custom_minimum_size = Vector2(70, 0)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(price)
	var cur: ItemData = ItemDB.get_item(shop.currency(shop_id))
	if cur != null:
		var coin := ItemPortrait.make(cur, 40)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(coin)
	var buy := Button.new()
	buy.name = "Buy"
	buy.custom_minimum_size = Vector2(170, 64)
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if reason.is_empty():
		buy.text = "Mua"
		buy.theme_type_variation = &"PrimaryButton"
		buy.pressed.connect(func() -> void: _confirm(game, shop, shop_id, key, popup))
	else:
		buy.text = "Đã sở hữu" if reason == "Đã sở hữu" else ("Hết lượt" if reason == "Hết lượt tuần này" else "Mua")
		buy.disabled = true
		buy.tooltip_text = reason
	row.add_child(buy)
	if reason == "Đã sở hữu":
		card.modulate = Color(1, 1, 1, 0.7)
	return card


static func _display_name(e: Dictionary, item: ItemData) -> String:
	if item != null:
		return Loc.t(item.item_name)
	var key: String = ShopLogic.entry_key(e)
	return Loc.t(Cosmetics.display_name(key) if Cosmetics.is_known(key) else str(e.get("name", key)))


## Xem trước trang phục: vòng khung / hào quang của cosmetics.gd, danh hiệu là thẻ màu.
static func _swatch(e: Dictionary) -> Control:
	var key: String = ShopLogic.entry_key(e)
	var kind: String = Cosmetics.kind_of(key) if Cosmetics.is_known(key) else str(e.get("kind", ""))
	var color: Color = Cosmetics.color_of(key, Color(str(e.get("color", "#9B5CFF"))))
	var holder := CenterContainer.new()
	holder.name = "Swatch"
	holder.custom_minimum_size = Vector2(80, 80)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind == "frame" and Cosmetics.is_known(key):
		holder.add_child(Cosmetics.make_frame_ring(key, 26.0))
		return holder
	if kind == "aura" and Cosmetics.is_known(key):
		holder.add_child(Cosmetics.make_aura_preview(key, 30.0))
		return holder
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(78, 46)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(12)
	sb.bg_color = color.darkened(0.25)
	sb.border_color = color.lightened(0.35)
	sb.set_border_width_all(3)
	box.add_theme_stylebox_override("panel", sb)
	var glyph := CozyTheme.label_style(Label.new(), 16, CozyTheme.CREAM, true, 4)
	glyph.text = str(KIND_LABELS.get(kind, "Trang phục"))
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(glyph)
	holder.add_child(box)
	return holder


static func _confirm(game: Node, shop: RefCounted, shop_id: String, key: String, popup: ModalPopup) -> ModalPopup:
	var e: Dictionary = shop.entry(shop_id, key)
	var item: ItemData = null if ShopLogic.is_cosmetic(e) else ItemDB.get_item(key)
	var cur: ItemData = ItemDB.get_item(shop.currency(shop_id))
	var label: String = _display_name(e, item)
	if int(e.get("count", 1)) > 1:
		label = "%s ×%d" % [label, int(e.get("count", 1))]
	var message: String = Loc.t("Đổi %d %s lấy %s?") % [int(e.get("price", 0)), Loc.t(cur.item_name) if cur != null else "", label]
	var dialog := ModalPopup.confirm(game.popup_layer, "Xác nhận mua", message,
		func() -> void: buy(game, shop, shop_id, key, popup), "Mua")
	dialog.name = "EndgameShopConfirm"
	dialog.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
	return dialog


## Mua thật (gọi từ hộp xác nhận; test gọi thẳng).
static func buy(game: Node, shop: RefCounted, shop_id: String, key: String, popup: ModalPopup = null) -> bool:
	var ok: bool = shop.buy(game.char_stats, shop_id, key)
	if ok:
		Sfx.ui(&"quest_new")
		if game.has_method("_show_progress_banner"):
			var e: Dictionary = shop.entry(shop_id, key)
			game._show_progress_banner(Loc.t("Đã mua: %s") % _display_name(e, null if ShopLogic.is_cosmetic(e) else ItemDB.get_item(key)))
		if game.has_method("_queue_save"):
			game._queue_save()
	elif game.has_method("_show_combat_text"):
		game._show_combat_text(Loc.t(shop.check(game.char_stats, shop_id, key)))
	refresh(game, shop, shop_id, popup)
	return ok


## Nút "Cửa Hàng" gắn vào popup có sẵn (cổng Rạn Nứt, Đấu Bóng Ma). Game cần _endgame_shop_open(shop_id).
static func add_entry_button(game: Node, container: Control, shop_id: String) -> Button:
	if game == null or not game.has_method("_endgame_shop_open") or container == null \
			or not preload("res://prototype/rpg/release_gate.gd").feature(shop_id + "_shop"):
		return null
	var b := Button.new()
	b.name = "EndgameShopButton"
	b.text = "Cửa Hàng"
	b.custom_minimum_size = Vector2(300, 64)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.theme_type_variation = &"GhostButton"
	b.pressed.connect(func() -> void: game._endgame_shop_open(shop_id))
	container.add_child(b)
	return b
