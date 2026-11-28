extends SceneTree
## MÀN MẪU phong cách "gỗ + giấy da" (Kenney CC0 + Baloo 2/Nunito) đặt lên cảnh game thật.
## Không sửa code game: ẩn HUD cũ, dựng HUD mẫu lên trên, chụp ảnh.
##   godot --path . --resolution 1920x1080 --script res://tools/cozy_hud_mockup.gd -- <kenney_dir> <out.png>

var K := ""  # thư mục chứa các gói Kenney đã giải nén
var _tex_cache := {}


func _initialize() -> void:
	SaveSystem.enabled = false
	_run.call_deferred()


## Nạp PNG ngoài project, phóng 2x (Lanczos) cho sắc trên 1080p.
func tex(rel: String, scale := 2.0) -> Texture2D:
	var key := rel + str(scale)
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.load_from_file(K.path_join(rel))
	if img == null:
		push_error("missing " + rel)
		return null
	img.convert(Image.FORMAT_RGBA8)
	if scale != 1.0:
		img.resize(int(img.get_width() * scale), int(img.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	var t := ImageTexture.create_from_image(img)
	_tex_cache[key] = t
	return t


func nine(rel: String, margin: int, scale := 2.0, pad := 18) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex(rel, scale)
	sb.set_texture_margin_all(margin)
	sb.set_content_margin_all(pad)
	return sb


func font(path: String, weight: int) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = load(path)
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return fv


var BALOO: FontVariation
var NUNITO: FontVariation
const OUTLINE := Color("#3B2314")
const CREAM := Color("#FFF4DC")


func label(text: String, size: int, color := CREAM, f: Font = null, outline := 8) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", f if f else BALOO)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
	return l


func bar(fill: String, w: int, h: int, value: float) -> TextureProgressBar:
	var b := TextureProgressBar.new()
	b.nine_patch_stretch = true
	b.texture_under = tex("UIpack_RPG/PNG/barBack_horizontalMid.png", 2.0)
	# Kenney đặt tên lệch: thanh xanh ở giữa là "barBlue_horizontalBlue.png".
	var mid := "barBlue_horizontalBlue" if fill == "barBlue" else fill + "_horizontalMid"
	b.texture_progress = tex("UIpack_RPG/PNG/%s.png" % mid, 2.0)
	for side in ["left", "right", "top", "bottom"]:
		b.set("stretch_margin_" + side, 8)
	b.custom_minimum_size = Vector2(w, h)
	b.value = value
	return b


func icon(name: String, px: int, tint: Color) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/icons/game-icons/%s.svg" % name)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = tint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func place(c: Control, parent: Control, pos: Vector2, sz: Vector2) -> Control:
	parent.add_child(c)
	c.position = pos
	c.size = sz
	return c


func round_button(pad_rel: String, d: int, tint: Color, icon_name: String, icon_tint: Color, caption: String) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(d, d)
	var shadow := TextureRect.new()
	shadow.texture = tex(pad_rel, 1.0)
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow.modulate = Color(0.1, 0.05, 0.02, 0.45)
	place(shadow, root, Vector2(0, 6), Vector2(d, d))
	var base := TextureRect.new()
	base.texture = tex(pad_rel, 1.0)
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.modulate = tint
	place(base, root, Vector2.ZERO, Vector2(d, d))
	var ring := Control.new()
	place(ring, root, Vector2.ZERO, Vector2(d, d))
	ring.draw.connect(func():
		ring.draw_arc(Vector2(d, d) * 0.5, d * 0.5 - 3, 0, TAU, 64, OUTLINE, 5.0, true))
	var ic := icon(icon_name, int(d * 0.5), icon_tint)
	place(ic, root, Vector2(d * 0.25, d * 0.16), Vector2(d * 0.5, d * 0.5))
	if caption != "":
		var l := label(caption, int(d * 0.17) + 6, CREAM, BALOO, 7)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(l, root, Vector2(0, d * 0.62), Vector2(d, d * 0.3))
	return root


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	K = args[0]
	var out: String = args[1]
	BALOO = font("res://assets/fonts/Baloo2.ttf", 800)
	NUNITO = font("res://assets/fonts/Nunito.ttf", 800)
	root.get_node("/root/Router")._busy = true
	var s: Node = load("res://prototype/prototype_main.tscn").instantiate()
	root.add_child(s)
	await create_timer(1.2).timeout
	s.hud_root.visible = false
	for b in s.enemy_health_bars.values():
		b.visible = false

	var layer := CanvasLayer.new()
	layer.layer = 15
	root.add_child(layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)

	# ---------- Thẻ nhân vật: khung gỗ + lõi giấy da ----------
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", nine("UIpack_RPG/PNG/panel_brown.png", 32))
	place(card, hud, Vector2(28, 22), Vector2(600, 168))
	var inset := Panel.new()
	inset.add_theme_stylebox_override("panel", nine("UIpack_RPG/PNG/panelInset_beigeLight.png", 28))
	place(inset, card, Vector2(150, 16), Vector2(436, 136))
	# Chân dung: khung tròn gỗ + nhân vật 3D thật (SubViewport)
	var frame := TextureRect.new()
	frame.texture = tex("UIpack_RPG/PNG/buttonRound_beige.png", 4.0)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(frame, card, Vector2(10, 14), Vector2(132, 140))
	var svc := SubViewportContainer.new()
	svc.stretch = true
	place(svc, card, Vector2(22, 22), Vector2(108, 108))
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	svc.add_child(vp)
	var lit := DirectionalLight3D.new()
	lit.rotation_degrees = Vector3(-30, -20, 0)
	vp.add_child(lit)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment = e
	vp.add_child(env)
	var head: Node3D = (load("res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb") as PackedScene).instantiate()
	vp.add_child(head)
	var cam := Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(0, 1.75, 2.6)
	cam.rotation_degrees.x = -4
	vp.add_child(cam)
	# Huy hiệu cấp
	var badge := TextureRect.new()
	badge.texture = tex("UIpack_RPG/PNG/buttonRound_brown.png", 2.0)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(badge, card, Vector2(98, 106), Vector2(52, 56))
	var lv := label("2", 30)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(lv, badge, Vector2(0, 2), Vector2(52, 50))
	place(label("Lữ Khách", 34, Color("#5A3519"), BALOO, 0), inset, Vector2(18, 2), Vector2(300, 46))
	var hp := bar("barRed", 400, 30, 82)
	place(hp, inset, Vector2(18, 50), Vector2(400, 30))
	var hpt := label("185 / 225", 20, CREAM, NUNITO, 6)
	hpt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(hpt, hp, Vector2(0, 0), Vector2(400, 30))
	var mp := bar("barBlue", 400, 22, 64)
	place(mp, inset, Vector2(18, 86), Vector2(400, 22))
	var xp := bar("barYellow", 400, 12, 35)
	place(xp, inset, Vector2(18, 114), Vector2(400, 12))

	# ---------- Minimap: vòng gỗ ----------
	var mm := Control.new()
	place(mm, hud, Vector2(1650, 26), Vector2(232, 232))
	mm.draw.connect(func():
		var c := Vector2(116, 116)
		mm.draw_circle(c + Vector2(0, 6), 114, Color(0.1, 0.05, 0.02, 0.4))
		mm.draw_circle(c, 114, Color("#8B5A2B"))
		mm.draw_circle(c, 104, Color("#5A3519"))
		mm.draw_circle(c, 98, Color("#E9D7AE"))
		for i in 12:
			var a := TAU * i / 12.0
			mm.draw_line(c + Vector2.from_angle(a) * 99, c + Vector2.from_angle(a) * 92, Color("#8B5A2B"), 3.0, true)
		mm.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -14), c + Vector2(10, 10), c + Vector2(0, 4), c + Vector2(-10, 10)]), Color("#2E8CB8"))
		mm.draw_circle(c + Vector2(40, -55), 7, Color("#D9443C"))
		mm.draw_circle(c + Vector2(52, -40), 7, Color("#D9443C"))
		mm.draw_circle(c + Vector2(-48, 22), 7, Color("#E8B33A")))
	var north := TextureRect.new()
	north.texture = tex("UIpack_RPG/PNG/buttonRound_brown.png", 2.0)
	north.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(north, mm, Vector2(96, -14), Vector2(40, 44))
	var nl := label("B", 22)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	place(nl, north, Vector2(0, 0), Vector2(40, 40))

	# ---------- Nút menu vuông gỗ ----------
	var menu_items := [["ui_skills", "Menu"], ["stat_atk", "Nhiệm vụ"], ["attr_str", "Túi đồ"]]
	for i in menu_items.size():
		var b := Panel.new()
		b.add_theme_stylebox_override("panel", nine("UIpack_RPG/PNG/buttonSquare_brown.png", 14, 2.0, 4))
		place(b, hud, Vector2(1650 + i * 80, 270), Vector2(72, 78))
		place(icon(menu_items[i][0], 38, CREAM), b, Vector2(17, 8), Vector2(38, 38))
		var t := label(menu_items[i][1], 15, CREAM, NUNITO, 5)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		place(t, b, Vector2(-6, 46), Vector2(84, 24))

	# ---------- Nhiệm vụ: tấm giấy da ----------
	var q := Panel.new()
	q.add_theme_stylebox_override("panel", nine("UIpack_RPG/PNG/panel_beige.png", 32))
	place(q, hud, Vector2(1500, 364), Vector2(384, 128))
	place(icon("ui_skills", 34, Color("#8B5A2B")), q, Vector2(20, 18), Vector2(34, 34))
	place(label("NHIỆM VỤ", 26, Color("#8B5A2B"), BALOO, 0), q, Vector2(62, 12), Vector2(300, 40))
	place(label("Tiêu diệt bộ xương", 24, Color("#4A2E17"), NUNITO, 0), q, Vector2(22, 52), Vector2(260, 34))
	place(label("2/3", 24, Color("#4A2E17"), BALOO, 0), q, Vector2(318, 52), Vector2(60, 34))
	place(bar("barGreen", 340, 16, 66), q, Vector2(22, 92), Vector2(340, 16))

	# ---------- Joystick ----------
	var mc := "mobile-controls-1/Sprites/Style B/Large (2×)/"
	var pad := TextureRect.new()
	pad.texture = tex(mc + "joystick_circle_pad_a.png", 1.0)
	pad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pad.modulate = Color(1.0, 0.94, 0.82, 0.85)
	place(pad, hud, Vector2(70, 790), Vector2(230, 230))
	var nub := TextureRect.new()
	nub.texture = tex(mc + "joystick_circle_nub_a.png", 1.0)
	nub.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nub.modulate = Color("#E8B33A")
	place(nub, hud, Vector2(135, 855), Vector2(100, 100))

	# ---------- Cụm nút hành động ----------
	var btn_tex := mc + "button_circle.png"
	var center := Vector2(1782, 968)
	var atk := round_button(btn_tex, 180, Color("#F2B83A"), "skill_attack", OUTLINE, "ĐÁNH")
	place(atk, hud, center - Vector2(90, 90), Vector2(180, 180))
	var skills := [["skill_dodge", "NÉ", Color("#FFF4DC"), 180.0], ["skill_jump_slash", "KN1", Color("#7FD7E8"), 210.0],
		["skill_whirlwind", "KN2", Color("#7FD7E8"), 240.0], ["skill_ultimate", "ULTI", Color("#C9A2F2"), 270.0]]
	for sk in skills:
		var p: Vector2 = center + Vector2.from_angle(deg_to_rad(sk[3])) * 220.0
		var b := round_button(btn_tex, 112, sk[2], sk[0], OUTLINE, sk[1])
		place(b, hud, p - Vector2(56, 56), Vector2(112, 112))

	await create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("[mockup] saved ", out)
	quit()
