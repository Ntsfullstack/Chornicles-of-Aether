extends SceneTree
## Đợt D — Trang Phục & Hào Quang (prototype/rpg/cosmetics.gd + popup + HUD + Cao Cấp tài khoản + nút Tài Khoản).
## Mọi file trong thư mục tạm (SaveSystem.configure_root(OS.get_temp_dir()/...)), không đụng save thật.
## godot --headless --path . --script res://tools/cosmetics_test.gd

const Cosmetics := preload("res://prototype/rpg/cosmetics.gd")
const CosmeticsPopup := preload("res://prototype/ui/cosmetics_popup.gd")
const SeasonPass := preload("res://prototype/net/season_pass.gd")
const GameScene := preload("res://prototype/prototype_main.tscn")
const CONTRACT_IDS: Array[String] = [
	"avatar_frame_season_bronze", "avatar_frame_season_silver", "avatar_frame_season_gold", "avatar_frame_top1",
	"avatar_frame_top5", "avatar_frame_top10", "avatar_frame_rift", "avatar_frame_arena",
	"aura_season_mist", "aura_season_starfall", "aura_season_aether", "aura_top1", "aura_top5", "aura_rift_violet",
	"aura_arena_ember", "title_season_wanderer", "title_season_legend", "title_rift_walker", "title_arena_duelist"]

var _failed := false
var _base := ""


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if ok:
		print("  ok  ", what)
	else:
		_failed = true
		push_error("[cosmetics_test] FAIL: " + what)


func _run() -> void:
	SaveSystem.enabled = false
	_base = OS.get_temp_dir().path_join("aether-cosmetics-%d" % OS.get_process_id())
	_rmrf(_base)
	DirAccess.make_dir_recursive_absolute(_base)
	SaveSystem.configure_root(_base)
	SaveSystem.enabled = true
	_test_data()
	_test_api_and_sharing()
	_test_merge()
	_test_old_account()
	_test_premium_account()
	await _test_hud_and_popup()
	await _test_main_menu_account()
	SaveSystem.enabled = false
	SaveSystem.configure_root("user://")
	SeasonPass.debug_allow_premium = false
	_rmrf(_base)
	print("[cosmetics_test] %s" % ("FAIL" if _failed else "PASS"))
	quit(1 if _failed else 0)


func _reset_account_cosmetics() -> void:
	SaveSystem.account_set(Cosmetics.ACCOUNT_KEY, {})


# ---------- Dữ liệu ----------

func _test_data() -> void:
	var defs: Dictionary = Cosmetics.all_defs()
	var missing: Array[String] = []
	for id: String in CONTRACT_IDS:
		if not defs.has(id):
			missing.append(id)
	_expect(missing.is_empty(), "every contract id defined (missing %s)" % str(missing))
	var bad: Array[String] = []
	for id: String in defs:
		var d: Dictionary = defs[id]
		var kind: String = str(d.get("kind", ""))
		if kind not in Cosmetics.KINDS or str(d.get("name", "")).is_empty() or str(d.get("desc", "")).is_empty() \
				or str(d.get("source", "")).is_empty() or not (d.get("visual") is Dictionary) \
				or str((d["visual"] as Dictionary).get("color", "")).is_empty():
			bad.append(id)
		if (kind == "frame" and not id.begins_with("avatar_frame_")) or (kind == "aura" and not id.begins_with("aura_")) \
				or (kind == "title" and not id.begins_with("title_")):
			bad.append(id)
	_expect(bad.is_empty(), "each def has kind/name/desc/source/visual.color matching its id prefix (%s)" % str(bad))
	_expect(Cosmetics.ids_of_kind("frame").size() == 8 and Cosmetics.ids_of_kind("aura").size() == 7 and Cosmetics.ids_of_kind("title").size() == 4, "8 frames / 7 auras / 4 titles")
	# Trùng tên với bảng season_pass.json → popup Hành Trình Mùa và kho đồng nhất.
	for id: String in (SeasonPass.data().get("cosmetics", {}) as Dictionary):
		_expect(defs.has(id), "season cosmetic %s known" % id)


# ---------- API + dùng chung tài khoản ----------

func _test_api_and_sharing() -> void:
	SaveSystem.select_slot(0)
	_reset_account_cosmetics()
	var events: Array = []
	var on_changed := func(kind: String) -> void: events.append(kind)
	Cosmetics.events().changed.connect(on_changed)
	_expect(not Cosmetics.owns("avatar_frame_rift") and Cosmetics.equipped("frame") == "", "fresh account owns nothing")
	_expect(not Cosmetics.equip("frame", "avatar_frame_rift"), "cannot equip an unowned frame")
	_expect(Cosmetics.grant("avatar_frame_rift") and Cosmetics.owns("avatar_frame_rift"), "grant → owns")
	_expect(not Cosmetics.grant("avatar_frame_rift"), "grant twice → false (no duplicate)")
	_expect(not Cosmetics.grant("avatar_frame_unknown_xyz") and not Cosmetics.owns("avatar_frame_unknown_xyz"), "unknown id rejected")
	_expect(not Cosmetics.equip("aura", "avatar_frame_rift"), "kind mismatch rejected")
	_expect(Cosmetics.equip("frame", "avatar_frame_rift") and Cosmetics.equipped("frame") == "avatar_frame_rift", "equip frame")
	_expect(Cosmetics.grant("title_rift_walker") and Cosmetics.equip("title", "title_rift_walker"), "grant + equip title")
	_expect(Cosmetics.equip("title", Cosmetics.ACH_PREFIX + "Kẻ Săn Sói") and Cosmetics.equipped("title") == "ach:Kẻ Săn Sói", "achievement title selectable")
	Cosmetics.equip("title", "title_rift_walker")
	_expect(events.size() >= 4 and "frame" in events and "title" in events, "changed signal fires (%s)" % str(events))
	Cosmetics.events().changed.disconnect(on_changed)
	var file: String = SaveSystem.account_file()
	_expect(not file.is_empty() and FileAccess.file_exists(file) and FileAccess.get_file_as_string(file).contains("avatar_frame_rift"), "stored in account_save.json")
	# Khay 2 cùng tài khoản thấy cùng kho + món đang mặc.
	SaveSystem.select_slot(1)
	_expect(Cosmetics.owns("avatar_frame_rift") and Cosmetics.equipped("frame") == "avatar_frame_rift" and Cosmetics.equipped("title") == "title_rift_walker", "slot 1 shares owned + equipped")
	# Đọc lại từ đĩa (quên bộ nhớ).
	SaveSystem.configure_root(_base)
	SaveSystem.select_slot(1)
	_expect(Cosmetics.owns("title_rift_walker") and Cosmetics.equipped("frame") == "avatar_frame_rift", "persisted across reload")
	_expect(Cosmetics.unequip("frame") and Cosmetics.equipped("frame") == "", "unequip frame")
	SaveSystem.select_slot(0)
	_expect(Cosmetics.equipped("frame") == "", "unequip also shared")
	# Món đang mặc mà không còn trong kho (sửa tay) → coi như chưa mặc.
	var st: Dictionary = Cosmetics.state()
	(st["equipped"] as Dictionary)["aura"] = "aura_top1"
	SaveSystem.account_set(Cosmetics.ACCOUNT_KEY, st)
	_expect(Cosmetics.equipped("aura") == "", "equipped-but-not-owned reads as none")


# ---------- Gộp danh sách theo khay ----------

func _test_merge() -> void:
	_reset_account_cosmetics()
	var save_a: Dictionary = {"season": {"cosmetics": ["avatar_frame_season_bronze", "aura_season_mist"]},
		"liveops": {"cosmetics": ["avatar_frame_top1", "aura_top1", "outfit_future_xyz"]}}
	_expect(Cosmetics.merge_from_save(save_a) == 4, "merge season + liveops lists (unknown ignored)")
	_expect(Cosmetics.merge_from_save(save_a) == 0 and Cosmetics.owned().size() == 4, "merge is idempotent")
	_expect(Cosmetics.merge_from_save({"season": {"cosmetics": ["aura_season_mist", "title_season_legend"]}}) == 1, "second slot list adds only new ids")
	_expect(Cosmetics.merge_from_save({}) == 0 and Cosmetics.merge_from_save({"season": "junk", "liveops": {"cosmetics": "x"}}) == 0, "missing / junk keys are safe")
	_expect(Cosmetics.merge_lists([null, ["title_arena_duelist"], 5]) == 1 and Cosmetics.owns("title_arena_duelist"), "merge_lists tolerates junk")


# ---------- Tài khoản cũ thiếu khóa cosmetics ----------

func _test_old_account() -> void:
	var dir: String = _base.path_join("old")
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join("account_save.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 2, "active_slot": 0, "roster_summary": {}, "shared_stash": []}))
	f.close()
	SaveSystem.configure_root(dir)
	var st: Dictionary = Cosmetics.state()
	_expect((st["owned"] as Array).is_empty() and Cosmetics.equipped("frame") == "" and Cosmetics.equipped("aura") == "" and Cosmetics.equipped("title") == "", "old account without cosmetics key → defaults")
	SaveSystem.account_set(Cosmetics.ACCOUNT_KEY, {"owned": "broken", "equipped": 7})
	_expect(Cosmetics.owned().is_empty() and Cosmetics.equipped("title") == "", "corrupt cosmetics value → defaults")
	_expect(Cosmetics.grant("aura_rift_violet") and Cosmetics.owns("aura_rift_violet"), "grant works after corrupt value")
	SaveSystem.configure_root(_base)


# ---------- Cao Cấp ở tài khoản ----------

func _test_premium_account() -> void:
	SaveSystem.account_set(SeasonPass.ACCOUNT_PREMIUM_KEY, {})
	var t0: int = 1767607200
	var a: RefCounted = SeasonPass.new()
	a.tz_bias_override = 0
	a.sync(1, t0)
	SaveSystem.select_slot(0)
	SeasonPass.debug_allow_premium = true
	_expect(a.purchase_premium(), "slot 0 buys premium (debug stub)")
	SeasonPass.debug_allow_premium = false
	SaveSystem.select_slot(3)
	var b: RefCounted = SeasonPass.new()
	b.tz_bias_override = 0
	b.restore({"season_id": a.season_id})
	_expect(b.premium_owned, "slot 3 has premium for the same season")
	SaveSystem.configure_root(_base)
	var c: RefCounted = SeasonPass.new()
	c.restore({"season_id": a.season_id})
	_expect(c.premium_owned, "premium persisted in account file")
	c.restore({"season_id": "S99"})
	_expect(not c.premium_owned, "other season not owned")
	SaveSystem.account_set(SeasonPass.ACCOUNT_PREMIUM_KEY, {})
	SaveSystem.select_slot(0)


# ---------- HUD + popup + Menu ----------

func _test_hud_and_popup() -> void:
	_reset_account_cosmetics()
	SaveSystem.select_slot(0)
	var game: Node = GameScene.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame
	var hud: Node = game.hud_root
	_expect(hud.find_child("CosmeticFrame", true, false) == null and hud.find_child("CosmeticTitleTag", true, false) == null, "no frame/title on HUD by default")
	_expect(game.player.get_node_or_null("CosmeticAura") == null, "no aura by default")
	var plain_name: String = game.name_label.text
	for id: String in ["avatar_frame_top1", "aura_top1", "title_season_legend"]:
		Cosmetics.grant(id)
	Cosmetics.equip("frame", "avatar_frame_top1")
	Cosmetics.equip("aura", "aura_top1")
	Cosmetics.equip("title", "title_season_legend")
	await process_frame
	var ring: Control = hud.find_child("CosmeticFrame", true, false) as Control
	_expect(ring != null and str(ring.get_meta("cosmetic_id", "")) == "avatar_frame_top1", "frame ring appears around HUD portrait")
	_expect(ring != null and ring.get_parent().name == "PlayerStatus", "frame ring lives in PlayerStatus")
	var tag: Label = hud.find_child("CosmeticTitleTag", true, false) as Label
	_expect(tag != null and tag.text == "Huyền Thoại Mùa", "title tag shows cosmetic title")
	_expect(game.name_label.text == game.char_stats.display_name() + " · ", "cosmetic title takes the name · title slot (%s)" % game.name_label.text)
	var aura: Node3D = game.player.get_node_or_null("CosmeticAura") as Node3D
	_expect(aura != null and aura.visible and aura.get_child_count() == 1 and aura.get_child(0) is MeshInstance3D, "aura = one quad under the player root")
	game.in_dungeon = true
	game._cosmetics_update_aura_visibility()
	_expect(aura != null and not aura.visible, "aura hidden in dungeons")
	game.in_dungeon = false
	game._cosmetics_update_aura_visibility()
	_expect(aura != null and aura.visible, "aura back outside")
	Cosmetics.equip("aura", "aura_season_mist")  # chưa có → không đổi
	_expect(game.player.get_node_or_null("CosmeticAura") == aura, "equipping an unowned aura is ignored")
	# Gỡ hết → mất node, tên về như cũ.
	Cosmetics.unequip("frame")
	Cosmetics.unequip("aura")
	Cosmetics.unequip("title")
	await process_frame
	_expect(hud.find_child("CosmeticFrame", true, false) == null, "frame ring removed on unequip")
	_expect(hud.find_child("CosmeticTitleTag", true, false) == null and game.name_label.text == plain_name, "title tag removed, name restored")
	_expect(game.player.get_node_or_null("CosmeticAura") == null, "aura removed on unequip")
	# Merge khi load: danh sách khay cũ trong season/liveops.
	game._cosmetics_on_load({"season": {"cosmetics": ["avatar_frame_season_gold"]}, "liveops": {"cosmetics": ["aura_top5"]}})
	game.liveops.state["cosmetics"].append("title_arena_duelist")  # thư liveops trong phiên
	game._cosmetics_sync_lists()
	_expect(Cosmetics.owns("title_arena_duelist"), "in-session liveops cosmetic synced to account")
	_expect(Cosmetics.owns("avatar_frame_season_gold") and Cosmetics.owns("aura_top5"), "game load merges slot cosmetics into the account")
	# Popup.
	var popup: ModalPopup = CosmeticsPopup.open(game)
	await process_frame
	_expect(popup.find_child("Tab_frame", true, false) != null and popup.find_child("Tab_aura", true, false) != null and popup.find_child("Tab_title", true, false) != null, "popup has 3 tabs")
	var locked: Control = popup.find_child("Card_avatar_frame_arena", true, false) as Control
	_expect(locked != null and not bool(locked.get_meta("owned")) and (locked.find_child("Action", true, false) as Button).disabled, "locked frame shown disabled")
	_expect(locked != null and (locked.find_child("Source", true, false) as Label).text.contains("Đấu Trường"), "locked card shows its source")
	var gold: Control = popup.find_child("Card_avatar_frame_season_gold", true, false) as Control
	(gold.find_child("Action", true, false) as Button).pressed.emit()
	await process_frame
	_expect(Cosmetics.equipped("frame") == "avatar_frame_season_gold", "popup Equip button equips")
	_expect(popup.find_child("Stage", true, false).find_child("CosmeticFrame", true, false) != null, "preview shows the frame")
	_expect(hud.find_child("CosmeticFrame", true, false) != null, "HUD refreshed from popup")
	gold = popup.find_child("Card_avatar_frame_season_gold", true, false) as Control
	(gold.find_child("Action", true, false) as Button).pressed.emit()
	await process_frame
	_expect(Cosmetics.equipped("frame") == "", "popup Unequip button")
	(popup.get_meta("show_tab") as Callable).call(2)
	await process_frame
	_expect(popup.find_child("Card_title_season_legend", true, false) != null and popup.find_child("Card_title_rift_walker", true, false) != null, "title tab lists titles")
	(popup.get_meta("show_tab") as Callable).call(1)
	(popup.get_meta("select") as Callable).call("aura_top5")
	await process_frame
	_expect(popup.find_child("Stage", true, false).find_child("AuraPreview", true, false) != null and Cosmetics.equipped("aura") == "", "selecting previews without equipping")
	popup.free()
	# Menu tạm dừng có nút vào.
	game._open_menu()
	await process_frame
	var btn: Button = game.popup_layer.find_child("CosmeticsButton", true, false) as Button
	_expect(btn != null, "pause menu has Trang Phục & Hào Quang button")
	if btn != null:
		btn.pressed.emit()
		await process_frame
		await process_frame
		_expect(game.popup_layer.find_child("CosmeticsPopup", true, false) != null, "button opens the popup")
	game.get_tree().paused = false
	game.free()
	await process_frame


func _test_main_menu_account() -> void:
	SaveSystem.enabled = false  # entry không boot save; menu chỉ đọc
	var entry: Node = load("res://prototype/prototype_entry.tscn").instantiate()
	root.add_child(entry)
	await create_timer(2.7).timeout
	var menu: Control = entry.layer.get_child(0) as Control
	var btn: Button = menu.find_child("AccountButton", true, false) as Button if menu != null else null
	_expect(btn != null and btn.is_visible_in_tree(), "main menu has Tài Khoản button")
	if btn == null:
		entry.free()
		return
	btn.pressed.emit()
	await process_frame
	var panel: Node = menu.find_child("AccountPopup", true, false)
	_expect(panel != null and panel.find_child("DeleteAccountButton", true, false) != null, "account panel opens from main menu with delete button")
	_expect(menu.get_node_or_null("MenuLiveOps") != null and menu.get_node("MenuLiveOps").get("net") != null, "standalone LiveOps + NetClient created")
	var del: Button = panel.find_child("DeleteAccountButton", true, false) as Button if panel != null else null
	if del != null:
		del.pressed.emit()
		await process_frame
		var status: Label = panel.find_child("Status", true, false) as Label
		_expect(status != null and not status.text.is_empty(), "delete flow responds offline (%s)" % (status.text if status != null else ""))
	entry.free()
	await process_frame
	SaveSystem.enabled = true


func _rmrf(path: String) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_rmrf(path.path_join(sub))
	for file: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file))
	DirAccess.remove_absolute(path)
