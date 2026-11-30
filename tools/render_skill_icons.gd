extends SceneTree
## Render icon kỹ năng từ thư viện SkillFxKit (asset riêng + biến thể ghép) -> assets/icons/skills/<id>.png (256×256).
## CẦN cửa sổ:  godot --path . --resolution 512x512 --script res://tools/render_skill_icons.gd [-- lọc]
## Khung: nền tròn tối theo màu hành, viền đôi, góc vuông trong suốt. Camera tự khớp khung theo AABB hiệu ứng.

const OUT := "res://assets/icons/skills/"
const SIZE := 256
const DEFAULT_ELEMENT := {
    "fire": ["fire", "ember", "flame", "meteor", "inferno", "phoenix", "berserk", "blood"],
    "water": ["frost", "ice", "tide", "tidal", "aqua", "water"],
    "wood": ["wood", "bloom", "thorn", "root", "poison", "wisp", "totem_of_ward", "wind"],
    "earth": ["earth", "golem", "axe_earth", "quake", "fissure", "quicksand", "iron"],
    "metal": ["sword", "shield", "spear", "chain", "parry", "switch", "knight_oath"],
    "light": ["aether", "light", "holy", "sanct", "judgement", "realm", "storm", "starfall", "mace"],
    "dark": ["shadow", "dark", "curse", "soul", "demon", "gravity", "eclipse"],
}

func _initialize() -> void:
    _run.call_deferred()

func _element_for(id: String, info: Dictionary) -> String:
    if info.has("element"):
        return str(info["element"])
    for el: String in DEFAULT_ELEMENT:
        for word: String in DEFAULT_ELEMENT[el]:
            if id.contains(word):
                return el
    return "metal"

func _run() -> void:
    var filter: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    root.transparent_bg = true
    var world := Node3D.new()
    root.add_child(world)
    var env := WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_CLEAR_COLOR
    env.environment.ambient_light_color = Color(0.8, 0.8, 0.9)
    env.environment.ambient_light_energy = 0.8
    env.environment.glow_enabled = true
    env.environment.glow_intensity = 0.8
    env.environment.glow_bloom = 0.15
    world.add_child(env)
    RenderingServer.set_default_clear_color(Color(0, 0, 0, 0))
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, -35, 0)
    world.add_child(sun)
    var cam := Camera3D.new()
    cam.fov = 40.0
    world.add_child(cam)
    # Đèn phụ gắn theo camera: vật rắn (gai, totem, đá) không bị tối mặt khuất.
    var fill := DirectionalLight3D.new()
    fill.light_energy = 0.7
    cam.add_child(fill)
    var stage := Node3D.new()
    world.add_child(stage)
    var ids: Array = []
    for id in SkillFxKit.variant_ids():
        ids.append(id)
    for id in SkillFxKit.asset_ids():
        ids.append(id)
    # Gộp với manifest cũ: render có lọc không được xoá mục của icon khác.
    var manifest: Dictionary = {}
    if FileAccess.file_exists(OUT + "manifest.json"):
        var old: Variant = JSON.parse_string(FileAccess.get_file_as_string(OUT + "manifest.json"))
        if old is Dictionary:
            manifest = old
    var n := 0
    for id: String in ids:
        if filter != "" and not id.contains(filter):
            continue
        var info := SkillFxKit.info(id)
        var element := _element_for(id, info)
        SkillFxKit.play(stage, id, Vector3.ZERO, 0.0, element)
        # Icon: giữ đạn/vật rơi đứng yên tại chỗ để nằm trong khung.
        await process_frame
        for node in stage.find_children("*", "SkillFxNode", true, false):
            var fxn := node as SkillFxNode
            fxn.travel_speed = 0.0
            fxn.rise_speed = 0.0
            fxn.lifetime = 0.0 # không tan trước khi chụp
        var wait := 0.35
        for l: Dictionary in info.get("layers", []):
            wait = maxf(wait, float(l.get("delay", 0.0)) + 0.3)
        if info.has("lifetime") and float(info["lifetime"]) > 0.0:
            wait = 0.3
        await create_timer(wait).timeout
        for node in stage.find_children("*", "SkillFxNode", true, false):
            (node as SkillFxNode).lifetime = 0.0
            (node as SkillFxNode).travel_speed = 0.0
        _frame(cam, stage)
        await process_frame
        await RenderingServer.frame_post_draw
        var shot := root.get_texture().get_image()
        shot.convert(Image.FORMAT_RGBA8)
        shot.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
        var icon := _compose(shot, Elements.color(element))
        icon.save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
        manifest[id] = {"icon": OUT + id + ".png", "element": element}
        for c in stage.get_children():
            c.queue_free()
        await process_frame
        n += 1
    var f := FileAccess.open(OUT + "manifest.json", FileAccess.WRITE)
    f.store_string(JSON.stringify(manifest, "  ", true))
    f.close()
    print("[render_skill_icons] icons=", n)
    quit()

## Khớp camera theo AABB các hình học đang hiển thị (nhìn chéo từ trên).
func _frame(cam: Camera3D, stage: Node3D) -> void:
    var box := AABB()
    var first := true
    for node in stage.find_children("*", "GeometryInstance3D", true, false):
        var vi := node as GeometryInstance3D
        if not vi.is_visible_in_tree():
            continue
        var b := vi.global_transform * vi.get_aabb()
        if b.size.length() < 0.001 or b.size.length() > 40.0:
            continue
        box = b if first else box.merge(b)
        first = false
    if first:
        box = AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
    # Cột cao (12 m) làm icon dẹt: giới hạn chiều cao khung.
    box.size.y = minf(box.size.y, maxf(box.size.x, box.size.z) * 1.4 + 1.0)
    var center := box.get_center()
    var radius := maxf(box.size.length() * 0.5, 0.8)
    var dist := radius / sin(deg_to_rad(cam.fov * 0.5)) * 0.9
    cam.position = center + Vector3(0.55, 0.62, 0.75).normalized() * dist
    cam.look_at(center, Vector3.UP)

func _compose(shot: Image, color: Color) -> Image:
    var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
    var c := Vector2(SIZE, SIZE) * 0.5
    var r_outer := SIZE * 0.5 - 2.0
    var r_inner := r_outer - 12.0
    var bg_center := color.darkened(0.55)
    var bg_edge := color.darkened(0.85)
    var gold := Color("#E9CF8E")
    for y in SIZE:
        for x in SIZE:
            var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
            if d > r_outer + 1.0:
                continue
            var aa := clampf(r_outer + 1.0 - d, 0.0, 1.0)
            var px: Color
            if d > r_inner:
                # viền đôi: vàng ngoài, màu hành trong
                var t := (d - r_inner) / (r_outer - r_inner)
                px = gold.darkened(0.15) if t > 0.55 else color.lerp(gold, 0.25)
                if absf(t - 0.55) < 0.08:
                    px = Color(0.12, 0.08, 0.05)
            else:
                var bg := bg_center.lerp(bg_edge, pow(d / r_inner, 1.6))
                var fx := shot.get_pixel(x, y)
                # hiệu ứng cộng sáng: alpha của ảnh render thường thấp -> dùng độ sáng làm trọng số
                # Hiệu ứng cộng sáng có thể ghi alpha=1 với màu đen -> chỉ tin alpha khi pixel có màu.
                var bright := maxf(fx.r, maxf(fx.g, fx.b))
                var w := clampf(maxf(fx.a if bright > 0.06 else 0.0, bright * 1.3), 0.0, 1.0)
                px = bg.lerp(Color(fx.r, fx.g, fx.b), w)
                px = px.lerp(Color(1, 1, 1), clampf((fx.r + fx.g + fx.b) / 3.0 - 0.85, 0.0, 0.15))
            px.a = aa
            img.set_pixel(x, y, px)
    return img
