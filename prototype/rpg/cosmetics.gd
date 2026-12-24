extends RefCounted
## Trang Phục & Hào Quang (Đợt D): khung avatar, hào quang, danh hiệu — CHỈ trang trí, không cộng chỉ số.
## Không class_name: const Cosmetics := preload("res://prototype/rpg/cosmetics.gd").
##
## Lưu ở TÀI KHOẢN (chung cho cả 5 khay): SaveSystem.account_get("cosmetics") =
##   {"owned": [id...], "equipped": {"frame": id|"", "aura": id|"", "title": id|"" | "ach:<danh hiệu thành tựu>"}}
## Save/tài khoản cũ thiếu khóa → mặc định rỗng. Danh sách theo khay cũ (season.cosmetics, liveops "cosmetics")
## được gộp vào bằng merge_from_save() — gộp kiểu hợp tập hợp nên gọi bao nhiêu lần cũng như một.
##
## API công khai (agent khác chỉ gọi grant): grant(id), owns(id), equip(kind, id), equipped(kind), all_defs().
## Báo đổi: Cosmetics.events().changed(kind) — HUD/popup nối vào để vẽ lại.

const DATA_PATH := "res://data/progression/cosmetics.json"
const ACCOUNT_KEY := "cosmetics"
const KINDS: Array[String] = ["frame", "aura", "title"]
## Danh hiệu thành tựu (theo khay, ở hệ Thành Tựu) cũng chọn được: lưu dạng "ach:<tên danh hiệu>".
const ACH_PREFIX := "ach:"


class Events extends RefCounted:
	signal changed(kind: String)


static var _defs: Dictionary = {}
static var _meta: Dictionary = {}
static var _events: Events


static func events() -> Events:
	if _events == null:
		_events = Events.new()
	return _events


# ---------- Dữ liệu ----------

static func _load_defs() -> void:
	if not _defs.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not (parsed is Dictionary):
		push_warning("[cosmetics] Không đọc được %s" % DATA_PATH)
		_defs = {"__empty__": {}}
		return
	_meta = (parsed as Dictionary).get("kinds", {})
	var raw: Variant = (parsed as Dictionary).get("cosmetics", {})
	if raw is Dictionary:
		for id: Variant in raw:
			var d: Dictionary = (raw[id] as Dictionary).duplicate(true) if raw[id] is Dictionary else {}
			d["id"] = str(id)
			_defs[str(id)] = d


## {id: định nghĩa (kind, name, desc, source, visual, order, id)}.
static func all_defs() -> Dictionary:
	_load_defs()
	var out: Dictionary = _defs.duplicate()
	out.erase("__empty__")
	return out


static func def_of(id: String) -> Dictionary:
	_load_defs()
	return _defs.get(id, {}) if id != "__empty__" else {}


static func is_known(id: String) -> bool:
	return not def_of(id).is_empty()


static func kind_of(id: String) -> String:
	if id.begins_with(ACH_PREFIX):
		return "title"
	return str(def_of(id).get("kind", ""))


## Id của một loại, xếp theo "order" rồi theo id.
static func ids_of_kind(kind: String) -> Array[String]:
	var defs: Dictionary = all_defs()
	var out: Array[String] = []
	for id: String in defs:
		if str((defs[id] as Dictionary).get("kind", "")) == kind:
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var oa: int = int((defs[a] as Dictionary).get("order", 99))
		var ob: int = int((defs[b] as Dictionary).get("order", 99))
		return oa < ob if oa != ob else a < b)
	return out


static func kind_tab(kind: String) -> String:
	_load_defs()
	return str((_meta.get(kind, {}) as Dictionary).get("tab", kind)) if _meta.get(kind) is Dictionary else kind


static func kind_none_label(kind: String) -> String:
	_load_defs()
	return str((_meta.get(kind, {}) as Dictionary).get("none", "—")) if _meta.get(kind) is Dictionary else "—"


## Tên gốc tiếng Việt (Control tự dịch khi hiển thị). Danh hiệu thành tựu trả về chính tên đó.
static func display_name(id: String) -> String:
	if id.begins_with(ACH_PREFIX):
		return id.trim_prefix(ACH_PREFIX)
	return str(def_of(id).get("name", id))


static func visual(id: String) -> Dictionary:
	var v: Variant = def_of(id).get("visual", {})
	return v if v is Dictionary else {}


static func color_of(id: String, fallback: Color = Color("#FFD36B")) -> Color:
	var c: String = str(visual(id).get("color", ""))
	return Color.from_string(c, fallback) if not c.is_empty() else fallback


static func accent_of(id: String) -> Color:
	var c: String = str(visual(id).get("accent", ""))
	return Color.from_string(c, Color.WHITE) if not c.is_empty() else color_of(id).lightened(0.5)


# ---------- Lưu ở tài khoản ----------

static func _default_state() -> Dictionary:
	return {"owned": [], "equipped": {"frame": "", "aura": "", "title": ""}}


## Trạng thái đã chuẩn hoá (bản sao). Tài khoản cũ thiếu khóa / sai kiểu → mặc định.
static func state() -> Dictionary:
	var st: Dictionary = _default_state()
	var raw: Variant = SaveSystem.account_get(ACCOUNT_KEY, {})
	if raw is Dictionary:
		var owned_raw: Variant = (raw as Dictionary).get("owned", [])
		if owned_raw is Array:
			for x: Variant in owned_raw:
				if str(x) not in st["owned"]:
					(st["owned"] as Array).append(str(x))
		var eq_raw: Variant = (raw as Dictionary).get("equipped", {})
		if eq_raw is Dictionary:
			for k: String in KINDS:
				(st["equipped"] as Dictionary)[k] = str((eq_raw as Dictionary).get(k, ""))
	return st


static func _store(st: Dictionary) -> void:
	SaveSystem.account_set(ACCOUNT_KEY, st)


static func owned() -> Array[String]:
	var out: Array[String] = []
	for x: Variant in state()["owned"]:
		out.append(str(x))
	return out


static func owns(id: String) -> bool:
	return id in (state()["owned"] as Array)


## Trao một trang trí cho tài khoản. true khi vừa có thêm (id lạ hoặc đã có → false).
static func grant(id: String) -> bool:
	if not is_known(id):
		push_warning("[cosmetics] Id trang trí lạ: %s" % id)
		return false
	var st: Dictionary = state()
	if id in (st["owned"] as Array):
		return false
	(st["owned"] as Array).append(id)
	_store(st)
	events().changed.emit(kind_of(id))
	return true


## Gộp (idempotent) nhiều danh sách id vào tài khoản; một lần ghi. Trả số id mới.
static func merge_lists(lists: Array) -> int:
	var st: Dictionary = state()
	var added: int = 0
	for list: Variant in lists:
		if not (list is Array):
			continue
		for x: Variant in list:
			var id: String = str(x)
			if is_known(id) and id not in (st["owned"] as Array):
				(st["owned"] as Array).append(id)
				added += 1
	if added > 0:
		_store(st)
		events().changed.emit("")
	return added


## Gộp danh sách theo khay trong một save: season.cosmetics + liveops.cosmetics. Save cũ thiếu khóa → 0.
static func merge_from_save(data: Variant) -> int:
	if not (data is Dictionary):
		return 0
	var lists: Array = []
	for key: String in ["season", "liveops"]:
		var part: Variant = (data as Dictionary).get(key, {})
		if part is Dictionary:
			lists.append((part as Dictionary).get("cosmetics", []))
	return merge_lists(lists)


## Trang bị (id = "" để gỡ). Phải sở hữu, đúng loại; danh hiệu "ach:..." luôn cho (main tự kiểm theo khay).
static func equip(kind: String, id: String) -> bool:
	if kind not in KINDS:
		return false
	if not id.is_empty():
		if kind_of(id) != kind:
			return false
		if not id.begins_with(ACH_PREFIX) and not owns(id):
			return false
	var st: Dictionary = state()
	if str((st["equipped"] as Dictionary).get(kind, "")) == id:
		return true
	(st["equipped"] as Dictionary)[kind] = id
	_store(st)
	events().changed.emit(kind)
	return true


static func unequip(kind: String) -> bool:
	return equip(kind, "")


## Id đang trang bị của loại `kind` ("" = không). Món không còn sở hữu / không hợp lệ coi như "".
static func equipped(kind: String) -> String:
	var id: String = str((state()["equipped"] as Dictionary).get(kind, ""))
	if id.is_empty():
		return ""
	if id.begins_with(ACH_PREFIX):
		return id if kind == "title" and id.length() > ACH_PREFIX.length() else ""
	if kind_of(id) != kind or not owns(id):
		return ""
	return id


# ---------- Hình ảnh (thủ tục, không asset nặng) ----------

## Vòng khung quanh chân dung: Control tự vẽ (draw_arc). `radius` tính từ tâm Control (size = 2*(radius+pad)).
static func make_frame_ring(id: String, radius: float) -> Control:
	var ctl := Control.new()
	ctl.name = "CosmeticFrame"
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v: Dictionary = visual(id)
	var width: float = float(v.get("width", 6.0))
	var pad: float = width + 10.0
	ctl.size = Vector2.ONE * (radius + pad) * 2.0
	ctl.custom_minimum_size = ctl.size
	ctl.set_meta("cosmetic_id", id)
	var col: Color = color_of(id)
	var acc: Color = accent_of(id)
	var style: String = str(v.get("style", "plain"))
	ctl.draw.connect(func() -> void:
		var c: Vector2 = ctl.size * 0.5
		ctl.draw_arc(c, radius + width * 0.5, 0.0, TAU, 72, Color(0, 0, 0, 0.35), width + 4.0, true)
		match style:
			"dashed":
				for i: int in 12:
					var a0: float = TAU * i / 12.0
					ctl.draw_arc(c, radius, a0, a0 + TAU / 12.0 * 0.62, 10, col, width, true)
			_:
				ctl.draw_arc(c, radius, 0.0, TAU, 72, col, width, true)
		ctl.draw_arc(c, radius - width * 0.35, 0.0, TAU, 72, acc.lerp(col, 0.4), maxf(1.5, width * 0.25), true)
		if style == "double":
			ctl.draw_arc(c, radius + width + 2.0, 0.0, TAU, 72, acc, maxf(2.0, width * 0.4), true)
		var studs: int = 0
		if style == "studs":
			studs = 4
		elif style == "gems" or style == "crown":
			studs = 8
		for i: int in studs:
			var a: float = TAU * i / float(studs) - PI * 0.5
			var p: Vector2 = c + Vector2(cos(a), sin(a)) * radius
			var s: float = width * 0.9
			ctl.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), acc)
		if style == "crown":
			var top: Vector2 = c + Vector2(0, -radius - width * 0.5)
			var w: float = radius * 0.42
			var h: float = radius * 0.34
			var pts := PackedVector2Array([top + Vector2(-w, 0), top + Vector2(-w * 0.9, -h), top + Vector2(-w * 0.45, -h * 0.45),
				top + Vector2(0, -h * 1.15), top + Vector2(w * 0.45, -h * 0.45), top + Vector2(w * 0.9, -h), top + Vector2(w, 0)])
			ctl.draw_colored_polygon(pts, acc)
			ctl.draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.3), 2.0, true))
	if bool(v.get("pulse", false)):
		ctl.ready.connect(func() -> void:
			var tw: Tween = ctl.create_tween().set_loops()
			tw.tween_property(ctl, "modulate", Color(1.15, 1.1, 1.2, 1.0), 1.1).set_trans(Tween.TRANS_SINE)
			tw.tween_property(ctl, "modulate", Color(0.85, 0.85, 0.9, 1.0), 1.1).set_trans(Tween.TRANS_SINE))
	return ctl


const _AURA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float style = 0.0;
uniform float speed = 0.3;
uniform float intensity = 0.6;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	float t = TIME * speed;
	float edge = smoothstep(1.0, 0.86, r);
	float glow = smoothstep(0.92, 0.62, r) * smoothstep(0.42, 0.72, r) * 0.22;
	float ring = smoothstep(0.045, 0.0, abs(r - 0.78));
	float pat = 0.0;
	if (style < 0.5) {
		pat = ring * (0.55 + 0.45 * sin(a * 6.2831853 * 5.0 + t * 6.2831853));
	} else if (style < 1.5) {
		float n = 14.0;
		float cell = a * n + t;
		float idx = floor(cell);
		float sx = (fract(cell) - 0.5) * (6.2831853 * 0.66 / n);
		float sy = r - 0.66;
		float tw = 0.5 + 0.5 * sin(TIME * 2.3 + idx * 1.7);
		pat = ring * 0.45 + smoothstep(0.05, 0.0, length(vec2(sx, sy))) * (0.4 + 0.6 * tw);
	} else {
		float d1 = step(0.45, fract(a * 18.0 + t)) * smoothstep(0.03, 0.0, abs(r - 0.82));
		float d2 = step(0.5, fract(a * 11.0 - t * 1.3)) * smoothstep(0.03, 0.0, abs(r - 0.64));
		pat = d1 + d2 * 0.8 + ring * 0.25;
	}
	ALBEDO = tint.rgb * (1.0 + pat * 0.35);
	ALPHA = clamp((pat * 1.25 + glow) * edge * intensity, 0.0, 0.9);
}
"""
static var _aura_shader: Shader


## Hào quang dưới chân: MỘT quad phẳng + shader trong suốt (không hạt, không bóng). Gắn vào gốc nhân vật.
static func make_aura_node(id: String, diameter: float = 2.6) -> Node3D:
	if _aura_shader == null:
		_aura_shader = Shader.new()
		_aura_shader.code = _AURA_SHADER
	var v: Dictionary = visual(id)
	var root := Node3D.new()
	root.name = "CosmeticAura"
	root.set_meta("cosmetic_id", id)
	var mesh := MeshInstance3D.new()
	mesh.name = "AuraQuad"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * diameter
	mesh.mesh = plane
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.position.y = 0.04
	var mat := ShaderMaterial.new()
	mat.shader = _aura_shader
	mat.set_shader_parameter("tint", color_of(id))
	var style_map: Dictionary = {"ring": 0.0, "stars": 1.0, "runes": 2.0}
	mat.set_shader_parameter("style", float(style_map.get(str(v.get("style", "ring")), 0.0)))
	mat.set_shader_parameter("speed", float(v.get("speed", 0.3)))
	mat.set_shader_parameter("intensity", float(v.get("intensity", 0.6)))
	mesh.material_override = mat
	root.add_child(mesh)
	return root


## Bản xem trước 2D của hào quang (popup): vòng + đốm vẽ tay, xoay chậm.
static func make_aura_preview(id: String, radius: float) -> Control:
	var ctl := Control.new()
	ctl.name = "AuraPreview"
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.custom_minimum_size = Vector2.ONE * radius * 2.4
	ctl.size = ctl.custom_minimum_size
	var v: Dictionary = visual(id)
	var col: Color = color_of(id)
	var style: String = str(v.get("style", "ring"))
	var speed: float = float(v.get("speed", 0.3))
	ctl.set_meta("phase", 0.0)
	ctl.draw.connect(func() -> void:
		var c: Vector2 = ctl.size * 0.5
		var ph: float = float(ctl.get_meta("phase", 0.0))
		var squash := Vector2(1.0, 0.45)
		for i: int in 3:
			ctl.draw_set_transform(c, 0.0, squash)
			ctl.draw_arc(Vector2.ZERO, radius * (0.95 - i * 0.04), 0.0, TAU, 64, Color(col, 0.18), 10.0, true)
		ctl.draw_set_transform(c, 0.0, squash)
		if style == "runes":
			for i: int in 18:
				var a0: float = TAU * i / 18.0 + ph
				ctl.draw_arc(Vector2.ZERO, radius, a0, a0 + TAU / 18.0 * 0.55, 6, col, 4.0, true)
			for i: int in 11:
				var a1: float = TAU * i / 11.0 - ph * 1.3
				ctl.draw_arc(Vector2.ZERO, radius * 0.78, a1, a1 + TAU / 11.0 * 0.5, 6, Color(col, 0.8), 3.0, true)
		else:
			ctl.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, col, 3.0, true)
			if style == "stars":
				for i: int in 14:
					var a: float = TAU * i / 14.0 + ph
					ctl.draw_circle(Vector2(cos(a), sin(a)) * radius * 0.85, 4.0 + 2.0 * sin(ph * 6.0 + i), col.lightened(0.3))
		ctl.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	ctl.ready.connect(func() -> void:
		var tw: Tween = ctl.create_tween().set_loops()
		tw.tween_method(func(x: float) -> void:
			ctl.set_meta("phase", x)
			ctl.queue_redraw(), 0.0, TAU, TAU / maxf(0.05, speed) * 0.5))
	return ctl
