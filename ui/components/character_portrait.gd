@tool
class_name CharacterPortrait
extends Control
## Chân dung nhân vật. Chưa có art thì vẽ silhouette có viền sáng theo màu nhân vật.
## Khi có art: đặt file vào res://assets/characters/<id>.png, hệ thống sẽ tự dùng.

@export var character_id := "":
	set(v):
		character_id = v
		_load_art()
		queue_redraw()

@export var tint: Color = Palette.AETHER:
	set(v):
		tint = v
		queue_redraw()

@export var dimmed := false:
	set(v):
		dimmed = v
		var target := Color(0.55, 0.55, 0.65) if v else Color.WHITE
		if is_inside_tree() and not Engine.is_editor_hint():
			create_tween().tween_property(self, "self_modulate", target, 0.2)
		else:
			self_modulate = target

var _art: Texture2D
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _load_art() -> void:
	_art = null
	if character_id == "":
		return
	var path := "res://assets/characters/%s.png" % character_id
	if ResourceLoader.exists(path):
		_art = load(path)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var bob := sin(_t * 1.2) * 4.0  # hiệu ứng "thở" nhẹ như Live2D
	if _art:
		var ts := _art.get_size()
		var k := minf(size.x / ts.x, size.y / ts.y)
		var dst := ts * k
		draw_texture_rect(_art, Rect2(Vector2((size.x - dst.x) * 0.5, size.y - dst.y + bob), dst), false)
		return

	var w := size.x
	var h := size.y
	var R := minf(w * 0.12, h * 0.085)  # bán kính đầu = đơn vị tỉ lệ
	var o := Vector2(w * 0.5, h * 0.2 + bob)  # tâm đầu
	var bottom := (h - o.y) / R + 0.5
	var dark := Color(0.05, 0.06, 0.14, 0.97)
	var rim := Color(tint, 0.95)

	# Hào quang phía sau
	for i in 7:
		draw_circle(o + Vector2(0, R * 2.6), R * (5.2 - i * 0.6), Color(tint, 0.03 + i * 0.012))

	# Gậy phép (sau lưng nhân vật)
	var staff_top := o + Vector2(R * 3.0, R * 0.2)
	draw_line(staff_top, o + Vector2(R * 2.5, R * bottom), Color(0.25, 0.2, 0.15), R * 0.14, true)
	for i in 4:
		draw_circle(staff_top, R * (0.9 - i * 0.18), Color(tint, 0.12 + i * 0.15))
	draw_circle(staff_top, R * 0.22, Color.WHITE)

	# Thân áo choàng: nửa phải rồi lật đối xứng
	var half := [Vector2(0.42, 0.95), Vector2(0.95, 1.35), Vector2(1.8, 1.75), Vector2(2.15, 2.4),
		Vector2(2.2, 3.6), Vector2(2.5, 5.0), Vector2(2.95, 6.6), Vector2(3.3, bottom)]
	var pts := PackedVector2Array()
	for p in half:
		pts.append(o + p * R)
	for i in range(half.size() - 1, -1, -1):
		pts.append(o + Vector2(-half[i].x, half[i].y) * R)
	pts = _smooth(pts)
	draw_colored_polygon(pts, dark)
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(tint, 0.55), 2.0, true)
	# Viền sáng phía phải (ánh sáng ngược)
	draw_polyline(pts.slice(0, pts.size() / 2), rim, 3.5, true)

	# Mũ trùm
	var hood := PackedVector2Array()
	for p in [Vector2(1.1, 1.0), Vector2(1.3, 0.0), Vector2(1.0, -0.95), Vector2(0.15, -1.45),
			Vector2(-0.9, -1.05), Vector2(-1.3, 0.0), Vector2(-1.1, 1.0), Vector2(0, 1.25)]:
		hood.append(o + p * R)
	hood = _smooth(hood)
	draw_colored_polygon(hood, dark)
	var hood_line := hood.duplicate()
	hood_line.append(hood[0])
	draw_polyline(hood_line, Color(tint, 0.55), 2.0, true)
	draw_polyline(hood.slice(hood.size() * 3 / 4, hood.size()) + hood.slice(0, hood.size() / 4), rim, 3.5, true)
	# Khoảng mặt tối + ánh mắt
	draw_circle(o + Vector2(0, R * 0.15), R * 0.72, Color(0.02, 0.02, 0.06))
	for dx in [-0.3, 0.3]:
		draw_circle(o + Vector2(dx * R, R * 0.2), R * 0.07, Color(tint, 0.9))

	# Viên đá ma pháp trước ngực
	var gem_c := o + Vector2(0, R * 2.3)
	draw_circle(gem_c, R * 0.45, Color(tint, 0.18))
	draw_colored_polygon(PackedVector2Array([gem_c + Vector2(0, -R * 0.28), gem_c + Vector2(R * 0.2, 0),
		gem_c + Vector2(0, R * 0.28), gem_c + Vector2(-R * 0.2, 0)]), tint)


## Làm mượt đa giác kín bằng Chaikin (2 lần).
func _smooth(p: PackedVector2Array, iterations := 2) -> PackedVector2Array:
	for _i in iterations:
		var out := PackedVector2Array()
		var n := p.size()
		for i in n:
			var a := p[i]
			var b := p[(i + 1) % n]
			out.append(a.lerp(b, 0.25))
			out.append(a.lerp(b, 0.75))
		p = out
	return p
