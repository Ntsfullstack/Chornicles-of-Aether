@tool
class_name VectorIcon
extends Control
## Icon vẽ bằng vector (không cần file ảnh) — dùng tạm đến khi có bộ icon thật.

const NAMES := ["gem", "coin", "stamina", "gear", "mail", "book", "star", "sword",
	"bag", "summon", "quest", "event", "back", "auto", "skip", "log", "plus", "lock", "shop", "eye"]

@export_enum("gem", "coin", "stamina", "gear", "mail", "book", "star", "sword",
	"bag", "summon", "quest", "event", "back", "auto", "skip", "log", "plus", "lock", "shop", "eye")
var icon: String = "gem":
	set(v):
		icon = v
		queue_redraw()

@export var color: Color = Palette.GOLD_BRIGHT:
	set(v):
		color = v
		queue_redraw()

@export var line_width := 3.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(40, 40)


static func make(icon_name: String, px := 40, col := Palette.GOLD_BRIGHT) -> VectorIcon:
	var v := VectorIcon.new()
	v.icon = icon_name
	v.color = col
	v.custom_minimum_size = Vector2(px, px)
	return v


func _draw() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var c := o + Vector2(s, s) * 0.5
	var r := s * 0.42
	var w := maxf(1.5, line_width * s / 40.0)
	match icon:
		"gem":
			var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.85, -r * 0.2),
				c + Vector2(0, r), c + Vector2(-r * 0.85, -r * 0.2)])
			draw_colored_polygon(pts, Palette.AETHER)
			draw_polyline(_closed(pts), Color.WHITE, w * 0.6, true)
			draw_line(c + Vector2(-r * 0.85, -r * 0.2), c + Vector2(r * 0.85, -r * 0.2), Color(1, 1, 1, 0.7), w * 0.5, true)
		"coin":
			draw_circle(c, r, Palette.GOLD)
			draw_arc(c, r * 0.72, 0, TAU, 32, Palette.GOLD_DARK, w * 0.7, true)
			_star(c, r * 0.38, Palette.GOLD_BRIGHT)
		"stamina":
			var bolt := PackedVector2Array([c + Vector2(r * 0.15, -r), c + Vector2(-r * 0.55, r * 0.1),
				c + Vector2(-r * 0.05, r * 0.1), c + Vector2(-r * 0.2, r), c + Vector2(r * 0.55, -r * 0.15),
				c + Vector2(r * 0.05, -r * 0.15)])
			draw_colored_polygon(bolt, Color("#7CF2A8"))
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				draw_line(c + Vector2.from_angle(a) * r * 0.6, c + Vector2.from_angle(a) * r, color, w * 2.0)
			draw_arc(c, r * 0.62, 0, TAU, 32, color, w * 1.6, true)
			draw_arc(c, r * 0.25, 0, TAU, 24, color, w, true)
		"mail":
			var rect := Rect2(c - Vector2(r, r * 0.7), Vector2(r * 2, r * 1.4))
			draw_rect(rect, color, false, w)
			draw_polyline(PackedVector2Array([rect.position, c + Vector2(0, r * 0.1), Vector2(rect.end.x, rect.position.y)]), color, w, true)
		"book":
			draw_polyline(PackedVector2Array([c + Vector2(0, -r * 0.6), c + Vector2(-r, -r * 0.8), c + Vector2(-r, r * 0.7),
				c + Vector2(0, r * 0.9), c + Vector2(r, r * 0.7), c + Vector2(r, -r * 0.8), c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.9)]), color, w, true)
		"star":
			_star(c, r, color)
		"sword":
			draw_line(c + Vector2(-r * 0.8, r * 0.8), c + Vector2(r * 0.8, -r * 0.8), color, w * 1.4, true)
			draw_line(c + Vector2(-r * 0.75, r * 0.25), c + Vector2(-r * 0.25, r * 0.75), color, w * 1.4, true)
			draw_circle(c + Vector2(-r * 0.85, r * 0.85), w * 1.2, color)
		"bag":
			draw_rect(Rect2(c - Vector2(r * 0.8, r * 0.4), Vector2(r * 1.6, r * 1.3)), color, false, w)
			draw_arc(c + Vector2(0, -r * 0.4), r * 0.4, PI, TAU, 16, color, w, true)
		"summon":
			draw_arc(c, r, 0, TAU, 40, color, w, true)
			draw_arc(c, r * 0.7, 0, TAU, 40, Color(color, 0.6), w * 0.6, true)
			_star(c, r * 0.55, Palette.AETHER)
		"quest":
			draw_rect(Rect2(c - Vector2(r * 0.7, r), Vector2(r * 1.4, r * 2)), color, false, w)
			for i in 3:
				var y := -r * 0.45 + i * r * 0.45
				draw_line(c + Vector2(-r * 0.4, y), c + Vector2(r * 0.4, y), color, w * 0.8)
		"event":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.8, -r), c + Vector2(r * 0.8, -r),
				c + Vector2(r * 0.8, r), c + Vector2(0, r * 0.5), c + Vector2(-r * 0.8, r)]), Palette.EMBER)
			_star(c + Vector2(0, -r * 0.2), r * 0.35, Color.WHITE)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.3, -r * 0.7), c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.3, r * 0.7)]), color, w * 1.3, true)
		"auto":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.7), c + Vector2(r * 0.7, 0), c + Vector2(-r * 0.5, r * 0.7)]), color)
		"skip":
			for dx in [-r * 0.6, r * 0.1]:
				draw_colored_polygon(PackedVector2Array([c + Vector2(dx, -r * 0.6), c + Vector2(dx + r * 0.6, 0), c + Vector2(dx, r * 0.6)]), color)
		"log":
			for i in 4:
				var y := -r * 0.6 + i * r * 0.4
				draw_line(c + Vector2(-r * 0.7, y), c + Vector2(r * 0.7, y), color, w)
		"plus":
			draw_line(c + Vector2(-r * 0.6, 0), c + Vector2(r * 0.6, 0), color, w * 1.3)
			draw_line(c + Vector2(0, -r * 0.6), c + Vector2(0, r * 0.6), color, w * 1.3)
		"lock":
			draw_rect(Rect2(c - Vector2(r * 0.6, r * 0.1), Vector2(r * 1.2, r)), color)
			draw_arc(c + Vector2(0, -r * 0.1), r * 0.4, PI, TAU, 16, color, w * 1.2, true)
		"shop":
			draw_polyline(PackedVector2Array([c + Vector2(-r, -r * 0.6), c + Vector2(-r * 0.7, -r * 0.6), c + Vector2(-r * 0.4, r * 0.4),
				c + Vector2(r * 0.7, r * 0.4), c + Vector2(r * 0.9, -r * 0.3), c + Vector2(-r * 0.55, -r * 0.3)]), color, w, true)
			draw_circle(c + Vector2(-r * 0.3, r * 0.75), w * 1.3, color)
			draw_circle(c + Vector2(r * 0.55, r * 0.75), w * 1.3, color)
		"eye":
			draw_arc(c + Vector2(0, r * 0.6), r * 1.05, -PI * 0.8, -PI * 0.2, 24, color, w, true)
			draw_arc(c - Vector2(0, r * 0.6), r * 1.05, PI * 0.2, PI * 0.8, 24, color, w, true)
			draw_circle(c, r * 0.3, color)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		var rr := r if i % 2 == 0 else r * 0.32
		pts.append(c + Vector2.from_angle(-PI / 2 + TAU * i / 8.0) * rr)
	draw_colored_polygon(pts, col)


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var p := pts.duplicate()
	p.append(pts[0])
	return p
