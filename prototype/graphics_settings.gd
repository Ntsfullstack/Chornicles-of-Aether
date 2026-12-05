class_name GraphicsSettings
## Tuỳ chọn đồ hoạ Thấp / Vừa / Cao: mật độ cây cỏ, độ phân giải 3D, bóng đổ, tầm vẽ cây.
## Lưu chung trong user://settings.json (khoá "graphics").

const SETTINGS_PATH := "user://settings.json"
const LEVELS: Array[String] = ["low", "medium", "high"]
const NAMES := {"low": "Thấp", "medium": "Vừa", "high": "Cao"}
const PROFILES := {
    # density_tier: điểm rải có bậc ≤ giá trị này mới hiện (0 = 1/2, 1 = 2/3, 2 = toàn bộ).
    "low": {"density_tier": 0, "render_scale": 0.75, "shadow_distance": 30.0, "shadow_splits": 1, "canopy_range": 62.0, "shadow_atlas": 1024, "shadow_filter": 0},
    "medium": {"density_tier": 1, "render_scale": 0.85, "shadow_distance": 40.0, "shadow_splits": 2, "canopy_range": 78.0, "shadow_atlas": 2048, "shadow_filter": 1},
    "high": {"density_tier": 2, "render_scale": 1.0, "shadow_distance": 48.0, "shadow_splits": 2, "canopy_range": 92.0, "shadow_atlas": 4096, "shadow_filter": 3},
}


static func default_level() -> String:
    return "medium" if OS.has_feature("mobile") else "high"


static func current() -> String:
    # Ép mức đồ hoạ khi đo hiệu năng: --graphics=low|medium|high.
    for arg: String in OS.get_cmdline_args() + OS.get_cmdline_user_args():
        if arg.begins_with("--graphics=") and PROFILES.has(arg.trim_prefix("--graphics=")):
            return arg.trim_prefix("--graphics=")
    var level: String = str(read_settings().get("graphics", default_level()))
    return level if PROFILES.has(level) else default_level()


static func profile(level: String = "") -> Dictionary:
    var key: String = current() if level.is_empty() else level
    var p: Dictionary = PROFILES.get(key, PROFILES["high"])
    if key == "high" and OS.has_feature("mobile"):
        # iPhone 16 Pro: Cao ở 100% độ phân giải gốc (~2600×1200) + bóng 4096 chỉ ~40 FPS trong rừng.
        # 90% + bóng 2048 gần như không khác trên màn retina nhưng nhẹ GPU hơn nhiều.
        p = p.duplicate()
        p["render_scale"] = 0.9
        p["shadow_atlas"] = 2048
        p["shadow_filter"] = 2
    return p


static func read_settings() -> Dictionary:
    if FileAccess.file_exists(SETTINGS_PATH):
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
        if parsed is Dictionary:
            return parsed
    return {}


static func save_level(level: String) -> void:
    if not PROFILES.has(level) or not SaveSystem.enabled:
        return
    var settings := read_settings()
    settings["graphics"] = level
    var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(settings, "\t"))


## Độ phân giải 3D (phóng bilinear; FSR chỉ có ở Forward+) — HUD 2D vẫn nét.
static func apply_viewport(viewport: Viewport, level: String = "") -> void:
    var p := profile(level)
    var scale: float = float(p["render_scale"])
    # MSAA 2D tắt trong project.godot: renderer Mobile hỏng framebuffer khi MSAA 2D bật cùng độ phân giải
    # 3D < 100% ("resolve attachments must match color attachments") → đứng hình; bật/tắt lúc chạy thì treo.
    viewport.scaling_3d_scale = scale
    viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR


static func apply_sun(sun: DirectionalLight3D, level: String = "") -> void:
    if sun == null:
        return
    var p := profile(level)
    sun.directional_shadow_max_distance = float(p["shadow_distance"])
    sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if int(p["shadow_splits"]) == 1 \
        else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    # Bản đồ bóng 4096 + lọc mềm cao nhất rất nặng trên GPU điện thoại: Thấp/Vừa dùng bản nhỏ hơn.
    RenderingServer.directional_shadow_atlas_set_size(int(p.get("shadow_atlas", 4096)), true)
    RenderingServer.directional_soft_shadow_filter_set_quality(int(p.get("shadow_filter", 3)) as RenderingServer.ShadowQuality)


## Bậc mật độ của điểm rải thứ n trong một loài: 1/2 ở bậc 0, thêm 1/6 ở bậc 1, còn lại bậc 2.
static func tier_for_index(n: int) -> int:
    var m: int = n % 6
    return 0 if m in [0, 2, 4] else (1 if m == 1 else 2)


## Bộ chọn 3 nút cho popup cài đặt.
static func picker(on_change: Callable) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.name = "GraphicsPicker"
    row.add_theme_constant_override("separation", 10)
    var level := current()
    for key: String in LEVELS:
        var b := Button.new()
        b.name = "Graphics_" + key
        b.text = NAMES[key]
        b.custom_minimum_size = Vector2(130, 56)
        b.theme_type_variation = &"PrimaryButton" if key == level else &""
        b.pressed.connect(func():
            save_level(key)
            for other: Node in row.get_children():
                (other as Button).theme_type_variation = &"PrimaryButton" if other == b else &""
            on_change.call(key))
        row.add_child(b)
    return row
