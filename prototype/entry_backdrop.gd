class_name EntryBackdrop
extends Control
## Nền cho splash / onboarding / chọn nhân vật — hoàng hôn ấm hợp theme "gỗ + giấy da":
## trời cam đào chuyển tím, mặt trời lặn, đồi nhiều lớp, ngọn Hải Đăng trên mỏm đá, đom đóm.

var time := 0.0
var stars: Array[Vector2] = []
var motes: Array[Vector3] = []

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    for i in 36:
        stars.append(Vector2(fmod(float(i * 173 + 37), 1000.0) / 1000.0, fmod(float(i * 97 + 11), 330.0) / 1000.0))
    for i in 26:
        motes.append(Vector3(fmod(float(i * 211 + 19), 1000.0) / 1000.0, 0.55 + fmod(float(i * 67), 400.0) / 1000.0, float(i)))

func _process(delta: float) -> void:
    time += delta
    queue_redraw()

func _hills(w: float, h: float, base: float, amp: float, freq: float, phase: float, color: Color) -> void:
    var pts := PackedVector2Array([Vector2(0, h)])
    for i in 49:
        var x := w * float(i) / 48.0
        var y := h * base - sin(float(i) * freq + phase) * amp - sin(float(i) * freq * 2.3 + phase * 1.7) * amp * 0.35
        pts.append(Vector2(x, y))
    pts.append(Vector2(w, h))
    draw_colored_polygon(pts, color)

func _draw() -> void:
    var w := size.x
    var h := size.y
    # Bầu trời: tím than trên đỉnh -> hồng -> cam đào ở chân trời.
    var stops := [[0.0, Color("#3B2A4F")], [0.35, Color("#7A4B6B")], [0.6, Color("#D9826A")], [0.78, Color("#F2B872")]]
    var bands := 160
    for i in bands:
        var t := float(i) / float(bands - 1) * 0.8
        var c: Color = stops[0][1]
        for k in range(1, stops.size()):
            if t <= float(stops[k][0]):
                var a: float = stops[k - 1][0]
                var b: float = stops[k][0]
                c = (stops[k - 1][1] as Color).lerp(stops[k][1], (t - a) / (b - a))
                break
            c = stops[k][1]
        draw_rect(Rect2(0, h * 0.8 * float(i) / float(bands), w, h * 0.8 / float(bands) + 2.0), c)
    draw_rect(Rect2(0, h * 0.78, w, h * 0.22), Color("#F2B872"))
    # Sao mờ ở phần trời tối.
    for i in stars.size():
        var p := Vector2(stars[i].x * w, stars[i].y * h)
        var tw := 0.35 + 0.35 * sin(time * (0.7 + float(i % 5) * 0.15) + float(i))
        draw_circle(p, 2.2 if i % 6 == 0 else 1.4, Color(1.0, 0.95, 0.85, tw))
    # Mặt trời lặn với quầng sáng.
    var sun := Vector2(w * 0.7, h * 0.66)
    for r in [260.0, 190.0, 130.0]:
        draw_circle(sun, r, Color(1.0, 0.85, 0.55, 0.10))
    draw_circle(sun, 88.0, Color("#FFE2A0"))
    draw_circle(sun, 72.0, Color("#FFF1C9"))
    # Mây bông (cụm hình tròn) trôi chậm.
    for i in 5:
        var cy := h * (0.16 + 0.085 * float(i))
        var cx := fmod(w * (0.12 + 0.27 * float(i)) + time * (5.0 + float(i) * 2.0), w + 520.0) - 260.0
        var cc := Color(1.0, 0.84, 0.78, 0.16 - 0.02 * float(i))
        var sc := 1.0 - 0.12 * float(i)
        for puff in [Vector3(-70, 8, 30), Vector3(-30, -6, 42), Vector3(18, -12, 50), Vector3(64, 2, 36), Vector3(100, 10, 24)]:
            draw_circle(Vector2(cx + puff.x * sc, cy + puff.y * sc), puff.z * sc, cc)
        draw_rect(Rect2(cx - 90 * sc, cy, 200 * sc, 30 * sc), cc)
    # Đồi xa -> gần.
    _hills(w, h, 0.72, 26.0, 0.33, 0.4, Color("#B0687A"))
    _hills(w, h, 0.79, 30.0, 0.27, 2.1, Color("#7D4C66"))
    # Mỏm đá + Hải Đăng bên trái.
    var cliff := PackedVector2Array([Vector2(0, h), Vector2(0, h * 0.6), Vector2(w * 0.06, h * 0.58), Vector2(w * 0.13, h * 0.6), Vector2(w * 0.19, h * 0.7), Vector2(w * 0.24, h)])
    draw_colored_polygon(cliff, Color("#4E3045"))
    var lx := w * 0.085
    var ly := h * 0.585
    var tower := PackedVector2Array([Vector2(lx - 26, ly), Vector2(lx - 17, ly - 190), Vector2(lx + 17, ly - 190), Vector2(lx + 26, ly)])
    draw_colored_polygon(tower, Color("#5B3A4E"))
    for k in 3:
        var sy := ly - 40 - 52 * float(k)
        draw_rect(Rect2(lx - 24 + 2.5 * float(k), sy, 48 - 5 * float(k), 13), Color("#E9D7AE", 0.55))
    draw_rect(Rect2(lx - 24, ly - 214, 48, 24), Color("#3E2A3C"))
    var glow := 0.5 + 0.25 * sin(time * 1.6)
    draw_circle(Vector2(lx, ly - 202), 46.0, Color(1.0, 0.82, 0.45, 0.18 * glow))
    draw_circle(Vector2(lx, ly - 202), 12.0, Color(1.0, 0.9, 0.6, 0.9))
    var beam_a := sin(time * 0.5) * 0.25
    var beam := PackedVector2Array([Vector2(lx, ly - 202), Vector2(lx + 900, ly - 290 + beam_a * 300), Vector2(lx + 900, ly - 170 + beam_a * 300)])
    draw_colored_polygon(beam, Color(1.0, 0.9, 0.6, 0.07))
    draw_polygon(PackedVector2Array([Vector2(lx - 28, ly - 214), Vector2(lx, ly - 246), Vector2(lx + 28, ly - 214)]), PackedColorArray([Color("#3E2A3C")]))
    # Rừng gần (thân cây tròn kiểu low-poly) + mặt đất.
    _hills(w, h, 0.87, 18.0, 0.21, 4.0, Color("#4A3A3A"))
    for i in 22:
        var tx := w * (float(i) / 21.0) + fmod(float(i * 37), 40.0) - 20.0
        var ty := h * 0.86 - fmod(float(i * 53), 30.0)
        var r := 34.0 + fmod(float(i * 29), 22.0)
        draw_circle(Vector2(tx, ty), r, Color("#3A2E33"))
    draw_rect(Rect2(0, h * 0.9, w, h * 0.1), Color("#2E2329"))
    # Đom đóm bay lơ lửng.
    for m in motes:
        var p := Vector2(m.x * w + sin(time * 0.6 + m.z) * 24.0, m.y * h + cos(time * 0.8 + m.z * 1.3) * 16.0)
        var a := 0.45 + 0.4 * sin(time * 2.0 + m.z * 2.1)
        draw_circle(p, 7.0, Color(1.0, 0.85, 0.4, a * 0.2))
        draw_circle(p, 2.6, Color(1.0, 0.92, 0.6, a))
