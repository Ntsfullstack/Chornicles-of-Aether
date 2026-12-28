extends Node3D

const EnemyElementOverlay = preload("res://prototype/ui/enemy_element_overlay.gd")
const VillageBuilder = preload("res://prototype/world/regions/r0_village_builder.gd")
const DungeonBuilder = preload("res://prototype/world/regions/dungeon_lighthouse_builder.gd")
const R1Builder = preload("res://prototype/world/regions/r1_forest_builder.gd")
const R2Layout = preload("res://prototype/world/regions/r2_layout.gd")
const R3Layout = preload("res://prototype/world/regions/r3_layout.gd")
const R4Layout = preload("res://prototype/world/regions/r4_layout.gd")
const R5Layout = preload("res://prototype/world/regions/r5_layout.gd")
const R6Layout = preload("res://prototype/world/regions/r6_layout.gd")
const R7Layout = preload("res://prototype/world/regions/r7_layout.gd")
const R8Layout = preload("res://prototype/world/regions/r8_layout.gd")
const RouteSeals = preload("res://prototype/world/route_seals.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")  # Cổng phiên bản (data/release.json)
const Events := preload("res://prototype/net/events.gd")  # Sự kiện theo lịch (data/liveops/events.json)
const R9Layout = preload("res://prototype/world/regions/r9_layout.gd")
const LateLayouts = preload("res://prototype/world/late_layouts.gd")  # vùng thêm sau 2.0 (R10+)
const LateRegionsScript = preload("res://prototype/world/late_regions.gd")
const ForestWildlife := preload("res://prototype/world/forest_wildlife.gd")
const R1Layout := preload("res://prototype/world/regions/r1_layout.gd")
const R1Scene := preload("res://world/regions/r1_forest/region.tscn")
const FOREST := "r1_forest"
const COAST := "r2_coast"
const SWAMP := "r3_swamp"
const PEAK := "r4_peak"
const ISLES := "r5_isles"
const SANCTUARY := "r6_temple"
const HIGHLAND := "r7_highland"
const MUSHROOM := "r8_mushroom"
const SNOWFIELD := "r9_snowfield"
const WeaponForgeScript: GDScript = preload("res://prototype/weapons/weapon_forge.gd")
# Sương theo khoảng cách: (độ đậm tối đa, bắt đầu m, kín m).
const FOG_VILLAGE := Vector3(0.42, 52.0, 165.0)
const FOG_FOREST := Vector3(0.44, 42.0, 128.0)
# Biển: giữ tầm gần 0..74m trong trẻo rực rỡ, sương dày dần ở xa (74..175m) để che mép vùng biển & đảo xa.
const FOG_COAST := Vector3(0.82, 74.0, 175.0)
const FOG_DUNGEON := Vector3(0.85, 10.0, 42.0)
const PaletteScript: GDScript = preload("res://ui/theme/palette.gd")
const ActionButtonScript: GDScript = preload("res://prototype/action_button.gd")
const DialogueOverlayScript: GDScript = preload("res://prototype/dialogue_overlay.gd")
const KayKitCharacterScript: GDScript = preload("res://prototype/kaykit_character.gd")
const SkillVFXScript: GDScript = preload("res://prototype/vfx/skill_vfx.gd")
const CharacterSelectScript: GDScript = preload("res://prototype/ui/character_select.gd")
const WorldMapScript: GDScript = preload("res://prototype/world_map.gd")
const MapAreaScript := preload("res://prototype/map_area.gd")
const QuestManagerScript: GDScript = preload("res://prototype/rpg/quest_manager.gd")
const BurnableGrowth := preload("res://prototype/world/burnable_growth.gd")
const ForagingScript: GDScript = preload("res://prototype/world/foraging.gd")
const FishingScript: GDScript = preload("res://prototype/world/fishing.gd")
const AetherCrystalsScript: GDScript = preload("res://prototype/world/aether_crystals.gd")

var player: PrototypePlayer
var enemies: Array[PrototypeEnemy] = []
var joystick: PrototypeVirtualJoystick
var minimap: PrototypeMinimap
var hud_layer: CanvasLayer
var popup_layer: CanvasLayer
var hud_root: Control
var safe_area: SafeArea
var health_bar: ProgressBar
var energy_bar: ProgressBar
var health_value_label: Label
var level_label: Label
var energy_value_label: Label
var quest_progress: ProgressBar
var quest_label: Label
var npc_prompt: Button
var combat_label: Label
var action_buttons: Dictionary = {}
var enemy_health_bars: Dictionary = {}
var dialogue_overlay: Control
var attack_range_ring: MeshInstance3D
var _attack_range_ground_ray := PhysicsRayQueryParameters3D.new()
var overworld_kills := 0
var quest_manager: QuestManager
var paused_overlay: Control
var char_stats: CharacterStats
var player_visual: KayKitCharacter
var name_label: Label
var _awakening_aura: SkillFxNode
var _shown_awakening_tier: int = 0
var exp_bar: ProgressBar
var realm_label: Label
var breakthrough_button: Button
var _trial_arena: Node3D
var _trial_enemy: PrototypeEnemy
var _trial_return: Vector3
var _trial_respawn: Vector3
var _trial_bounds: Rect2
const TRIAL_ORIGIN := Vector3(-350, 10, -110)
var status_row: HBoxContainer
var _cold_chip: Label
var _cold_hint: Label
var _cold_hint_shown: bool = false
var key_row: HBoxContainer
var key_chip: PanelContainer
var bag_badge: Control
var character_menu: CharacterMenu
var spawn_zones: Array[Dictionary] = []
var _spawn_alive: Dictionary[int, PrototypeEnemy] = {}
var _spawn_cooldowns: Dictionary[int, bool] = {}
var _spawn_refresh := 0.0
var _wildlife_points: Array[Dictionary] = []
var _wildlife: Dictionary[String, Node3D] = {}
var _forest_heights: Image
var quest_panel: PanelContainer
var quest_expanded := true
## Khối "Nhiệm vụ phụ" dưới nhiệm vụ chính trên HUD: tối đa SIDE_QUEST_ROWS dòng, dư thì ghi "+N".
const SIDE_QUEST_ROWS := 3
var side_quest_box: VBoxContainer
var side_quest_labels: Array[Label] = []
var side_quest_more: Label
var event_label: Label
var world_map: PrototypeWorldMap
var hud_debug_frames: int = 0
var selected_character_id := "rogue"
var start_fresh := false
## Phòng Tập (chỉ bản debug): xem prototype/training_grounds.gd.
var training_mode := false
var training: TrainingGrounds
var vibration_enabled := true
var previous_health := -1.0
var in_dungeon := false
## Hầm vùng R2–R7 (InstanceDungeon); in_instance() = đang ở Hải Đăng hoặc hầm vùng.
var instance_dungeon: InstanceDungeon
var _instance_clears_saved: Variant = {}
var dungeon_cleared: bool:
    get: return quest_manager != null and quest_manager.get_status("ch1_boss") == QuestManager.REWARDED
var resume_dungeon_room := 0
var graveyard_trace: Node3D
var dungeon_room := 0
var _dungeon_encounter := ""
var _dungeon_presence := ""
const DUNGEON_LAYOUT_VERSION := 2
const COAST_QUEST_VERSION: int = 1
var dungeon_puzzle_solved := false
var dungeon_reward_claimed := false
var peak_mirrors_solved := false
var story_complete: bool = false
var world_data := WorldData.new()
var dungeon_gate_position := world_data.poi_position("lighthouse_gate")
var village_root: VillageBuilder
var r1_root: R1Builder
## Vùng R2–R9 dựng LƯỜI (Giai đoạn 2): lúc boot chỉ dựng R0 + R1 + vùng đang đứng; vùng khác dựng khi người
## chơi tới gần (_update_region_visibility), khi dịch chuyển tới, hoặc khi có code/test hỏi tới.
## Đọc rN_root = đảm bảo vùng đã dựng (idempotent). Code chỉ muốn biết "đã dựng chưa" dùng _rN_root (không dựng).
# Builder R2–R9 không preload (nạp script khi vùng dựng lần đầu — bớt ~0.6 s lúc boot): kiểu động.
var _r2_root = null
var _r3_root = null
var _r4_root = null
var _r5_root = null
var _r6_root = null
var _r7_root = null
var _r8_root = null
var _r9_root = null
var r2_root:
    get: return _ensure_region_built(COAST)
    set(value): _r2_root = value  # test/tool gán thẳng một builder giả
var r3_root:
    get: return _ensure_region_built(SWAMP)
    set(value): _r3_root = value  # test/tool gán thẳng một builder giả
var r4_root:
    get: return _ensure_region_built(PEAK)
    set(value): _r4_root = value  # test/tool gán thẳng một builder giả
var r5_root:
    get: return _ensure_region_built(ISLES)
    set(value): _r5_root = value  # test/tool gán thẳng một builder giả
var r6_root:
    get: return _ensure_region_built(SANCTUARY)
    set(value): _r6_root = value  # test/tool gán thẳng một builder giả
var r7_root:
    get: return _ensure_region_built(HIGHLAND)
    set(value): _r7_root = value  # test/tool gán thẳng một builder giả
var r8_root:
    get: return _ensure_region_built(MUSHROOM)
    set(value): _r8_root = value  # test/tool gán thẳng một builder giả
var r9_root:
    get: return _ensure_region_built(SNOWFIELD)
    set(value): _r9_root = value  # test/tool gán thẳng một builder giả
const LAZY_REGIONS: Array[String] = ["r2_coast", "r3_swamp", "r4_peak", "r5_isles", "r6_temple", "r7_highland",
    "r8_mushroom", "r9_snowfield", "r10_glass", "r11_abyss"]
## Bán kính (m, quanh biên vùng) để bắt đầu dựng khi người chơi tới gần = tầm hiện vùng + 20 m.
const REGION_BUILD_MARGIN := {"r2_coast": 115.0, "r3_swamp": 95.0, "r4_peak": 130.0, "r5_isles": 110.0,
    "r6_temple": 100.0, "r7_highland": 100.0, "r8_mushroom": 80.0, "r9_snowfield": 80.0}
var _capture_region := ""
var _world_ready := false  # hết _ready(): vùng dựng sau đó tự chạy đồng bộ trạng thái (_on_region_built)
var _regions_building: Dictionary = {}
var _pending_region_hooks: Array[String] = []
var _fire_seal_regions: Dictionary = {}
var _peak_signal_connected := false
var route_seals: RouteSeals
var _gate_safe_position: Vector3 = Vector3.INF
var _gate_message_cooldown: float = 0.0
var world_streamer: WorldStreamer
## Dungeon dựng thành khu riêng, cách xa làng để không chồng lên cảnh.
var DUNGEON_ORIGIN: Vector3:
    get: return world_data.region_origin("dungeon_lighthouse")
var village_map := MapAreaScript.new(false, Vector3.ZERO, world_data)
var r1_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r1_forest")
var r2_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r2_coast")
var r3_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r3_swamp")
var r4_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r4_peak")
var r5_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r5_isles")
var r6_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r6_temple")
var r7_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r7_highland")
var r8_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r8_mushroom")
var r9_map := MapAreaScript.new(false, Vector3.ZERO, world_data, "r9_snowfield")
var dungeon_map := MapAreaScript.new(true, DUNGEON_ORIGIN, world_data)
## Vùng thêm sau bản 2.0 (R10+): bản đồ, gốc vùng, đi lại, công tắc… (prototype/world/late_regions.gd)
var late := LateRegionsScript.new(self)
var dungeon_root: DungeonBuilder
var dungeon_puzzle_hint: PanelContainer
var _dungeon_puzzle_feedback: Label
var _dungeon_puzzle_feedback_tween: Tween
var boss_frame: PanelContainer
var boss_name_label: Label
var _sky_day: float = -1.0
var sun_light: DirectionalLight3D
var sky_shader: ShaderMaterial
# Trời làng (chạng vạng ấm) → trời ngày MegaKit (rừng/biển).
const SKY_DUSK := {"top_color": Color("#2E3E6E"), "horizon_color": Color("#D7AFA6"), "ground_color": Color("#5A4E66"),
    "cloud_light": Color("#F6D8C8"), "cloud_shadow": Color("#9C8AA6"), "cloud_cover": 0.56}
const SKY_DAY := {"top_color": Color("#3A86D6"), "horizon_color": Color("#B9DDF2"), "ground_color": Color("#9DB27A"),
    "cloud_light": Color("#FFFFFF"), "cloud_shadow": Color("#B4C4D8"), "cloud_cover": 0.5}
var world_environment: Environment
var _hit_stop_active := false
var _camera_shake_time := 0.0
var _camera_shake_strength := 0.0
var _camera_rest_position := Vector3.ZERO
var _camera_lift := 0.0
var _forest_light := 0.0
var _coast_light: float = 0.0
var _last_saved_position := Vector3.INF

func _is_path_or_square(position: Vector3, margin: float = 0.0) -> bool:
    return village_root != null and village_root._is_path_or_square(position, margin)

## Màn tải bật boot_async: dựng thế giới rải qua nhiều khung hình (mỗi vùng một khung) thay vì chặn luồng chính
## liền vài giây — trên iPhone đứng hình quá lâu thì iOS giết app. Tool/test không bật nên vẫn dựng đồng bộ.
signal boot_progress(fraction: float, step: String)
signal boot_finished
var boot_async := false
var booted := false
var _boot_ms: int = 0
const BOOT_STEPS := 8.0  # environment, village, world props, r1, [vùng đã lưu], player+floor, ui, enemies
var _boot_step_index := 0

## Log thời gian + bộ nhớ từng bước dựng thế giới (đọc trong godot.log trên điện thoại khi màn tải treo/văng).
func _boot_mark(step: String) -> void:
    print("[boot] %s +%d ms, mem %.0f MB" % [step, Time.get_ticks_msec() - _boot_ms,
        Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
    _boot_step_index += 1
    boot_progress.emit(minf(float(_boot_step_index) / BOOT_STEPS, 1.0), step)
    if boot_async:
        await get_tree().process_frame

func _ready() -> void:
    _boot_ms = Time.get_ticks_msec()
    if boot_async:
        set_process(false)
        set_physics_process(false)
        set_process_unhandled_input(false)
    quest_manager = QuestManagerScript.new(world_data)
    vibration_enabled = bool(MainMenu.read_settings()["vibration"])
    var saved := {} if start_fresh else SaveSystem.load_data()
    if not saved.is_empty():
        selected_character_id = str(saved.get("stats", {}).get("character_id", "rogue"))
    var router := get_node_or_null("/root/Router")
    if router != null and router.params.has("character_id"):
        selected_character_id = str(router.params.character_id)
    if not CharacterDB.exists(selected_character_id):
        selected_character_id = "rogue"
    _setup_environment()
    var capture_region := str(get_meta("capture_region", ""))
    await _boot_mark("environment")
    if capture_region == "dungeon_lighthouse":
        _build_dungeon_arena()
        _set_dungeon_mood(true)
        return
    if capture_region not in [FOREST, COAST, SWAMP, PEAK, ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD]:
        village_root = VillageBuilder.new()
        village_root.name = "Village"
        village_root.build(self)
        npcs.assign(village_root.npcs)
        await _boot_mark("village")
    if capture_region.is_empty():
        foraging = ForagingScript.new()
        foraging.build(self)
        npcs.append_array(foraging.interactions)
        fishing = FishingScript.new()
        fishing.build(self, world_data.region_bounds(FOREST).position)
        npcs.append_array(fishing.interactions)
        aether_crystals = AetherCrystalsScript.new()
        aether_crystals.build(self)
        npcs.append_array(aether_crystals.interactions)
        mystic_caches = MysticCaches.new()
        mystic_caches.build(self)
        npcs.append_array(mystic_caches.interactions)
        bounty_boards = BountyBoards.new()
        bounty_boards.build(self)
        npcs.append_array(bounty_boards.interactions)
        race_folk = RaceFolk.new()
        # Dân Elf/Orc: chỉ sinh ở làng, rừng và vùng boot; vùng R2–R9 còn lại sinh khi vùng dựng (_build_region).
        race_folk.build(self, ["r0_village", FOREST] + _boot_region_ids(saved, capture_region))
        npcs.append_array(race_folk.interactions)
        _pets_build()  # Thú đồng hành 2.3
        await _boot_mark("world props")
    if capture_region.is_empty() or capture_region == FOREST:
        r1_root = R1Scene.instantiate() as R1Builder
        r1_root.build(self, not capture_region.is_empty())
        world_streamer = r1_root.streamer
        await _boot_mark("r1")
    _capture_region = capture_region
    # Chỉ dựng vùng cần ngay: vùng chụp (tool) hoặc vùng chứa vị trí đã lưu (Tiếp tục) + vùng đủ gần để
    # đã nhìn thấy từ chỗ đứng. Các vùng còn lại dựng lười (xem _ensure_region_built).
    for region_id: String in _boot_region_ids(saved, capture_region):
        _build_region(region_id)
        if capture_region.is_empty() and region_id not in _pending_region_hooks:
            _pending_region_hooks.append(region_id)  # khôi phục save/cổng/ấn sau khi _load_game chạy
        await _boot_mark(region_id)
    if not capture_region.is_empty():
        return
    route_seals = RouteSeals.new()
    add_child(route_seals)
    route_seals.build(world_data)
    npcs.append({"node": route_seals.landing_marker, "prompt": "Lên đò về Bến Hải Phong",
        "action": Callable(self, "_take_ferry").bind("swamp_to_coast")})
    _style_npc_name_tags()
    _build_player(saved)
    _ftue_setup()
    _build_attack_range_ring()
    _build_fire_seals()
    _load_forest_floor()
    await _boot_mark("player+floor")
    if saved.has("world_position"):
        player.validate_loaded_position()
    camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)
    foraging.refresh(Time.get_unix_time_from_system())
    foraging.update_map(r1_map, r2_map)
    aether_crystals.update_map([r1_map, r2_map, r3_map, r4_map, r5_map, r6_map, r7_map, r8_map, r9_map] + late.map_list())
    _register_forest_gate()
    instance_dungeon = InstanceDungeon.new()
    instance_dungeon.name = "InstanceDungeon"
    add_child(instance_dungeon)
    instance_dungeon.setup(self)
    instance_dungeon.restore(_instance_clears_saved)
    _endgame_setup()  # Endgame B4/B5: Rạn Nứt, Tháp Aether, độ khó hầm (khối cuối file)
    _liveops_setup()  # LiveOps C2: net/cloud save/đột biến tuần/xếp hạng/bóng ma (khối cuối file)
    if mystic_caches != null:
        mystic_caches.restore(_mystic_caches_saved)
    _items_sync_codex()  # Items B6: Codex vùng hoàn tất
    _register_stables()
    _apply_mystic_world_state()
    _build_ui()
    _ftue_build_hud()
    _daily_boot()
    _village_boot()  # Village meta C1 (khối cuối file)
    _season_boot()  # Season pass C2 (khối cuối file)
    _analytics_track("session_start")  # Analytics (Đợt D)
    await _boot_mark("ui")
    var router_for_select := get_node_or_null("/root/Router")
    var selected_from_entry: bool = router_for_select != null and router_for_select.params.has("character_id")
    if SaveSystem.enabled and saved.is_empty() and not selected_from_entry:
        call_deferred("_open_character_select_start")
    elif SaveSystem.enabled and (saved.get("stats", {}) as Dictionary).has("character_id") and char_stats.player_name.is_empty():
        call_deferred("_ask_player_name")
    call_deferred("_fit_hud_to_viewport")
    world_streamer.chunk_loaded.connect(_on_forest_chunk_changed)
    world_streamer.chunk_unloaded.connect(_on_forest_chunk_changed)
    _build_enemies()
    await _boot_mark("enemies")
    player.refresh_stats(true)
    _sync_awakening_aura()
    _update_progress_hud()
    # Đồng bộ trạng thái đã lưu (rương, bàn thờ, rune, cổng, ấn…) cho các vùng đã dựng lúc boot — trước khi
    # nối tín hiệu nhiệm vụ như trước đây. Vùng dựng sau này tự chạy bước này trong _ensure_region_built.
    _world_ready = true
    for region_id: String in _pending_region_hooks:
        _on_region_built(region_id, true)
    _pending_region_hooks.clear()
    quest_manager.quest_updated.connect(_on_quest_updated)
    quest_manager.quest_started.connect(_on_quest_started)
    quest_manager.quest_completed.connect(_on_quest_completed)
    quest_manager.chapter_started.connect(_on_chapter_started)
    _story_setup()  # Story B1: Lyra/Nyx, dialogue_beats
    _ftue_start()
    _sync_graveyard_trace()
    if resume_dungeon_room in [1, 2, 3] and not dungeon_cleared:
        _enter_dungeon()
    else:
        _queue_save()
    if training_mode:
        training = TrainingGrounds.new()
        training.name = "TrainingGrounds"
        add_child(training)
        training.setup(self)
    booted = true
    if boot_async:
        set_process(true)
        set_physics_process(true)
        set_process_unhandled_input(true)
    print("[boot] done +%d ms" % (Time.get_ticks_msec() - _boot_ms))
    boot_finished.emit()

# ---------- Dựng vùng lười (Giai đoạn 2) ----------
func _region_root(region_id: String) -> Node3D:
    match region_id:
        COAST: return _r2_root
        SWAMP: return _r3_root
        PEAK: return _r4_root
        ISLES: return _r5_root
        SANCTUARY: return _r6_root
        HIGHLAND: return _r7_root
        MUSHROOM: return _r8_root
        SNOWFIELD: return _r9_root
    return late.roots.get(region_id)


func _region_map(region_id: String) -> MapAreaScript:
    match region_id:
        COAST: return r2_map
        SWAMP: return r3_map
        PEAK: return r4_map
        ISLES: return r5_map
        SANCTUARY: return r6_map
        HIGHLAND: return r7_map
        MUSHROOM: return r8_map
        SNOWFIELD: return r9_map
    return late.maps.get(region_id)


## Vùng R2–R9 dựng TRONG boot: vùng chụp (tool), hoặc vùng chứa vị trí đã lưu (Tiếp tục). Chơi mới: không
## vùng nào (chỉ R0 + R1). Vùng nhìn thấy được từ chỗ đứng sẽ dựng ngay sau boot, mỗi khung một vùng.
func _boot_region_ids(saved: Dictionary, capture_region: String) -> Array[String]:
    var ids: Array[String] = []
    if not capture_region.is_empty():
        if capture_region in LAZY_REGIONS:
            ids.append(capture_region)
        return ids
    var coords: Variant = saved.get("world_position", [])
    if not (coords is Array and (coords as Array).size() == 3):
        return ids
    var at := Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
    for region_id: String in LAZY_REGIONS:
        var map: MapAreaScript = _region_map(region_id)
        if map != null and map.bounds.has_point(Vector2(at.x, at.z)) and _region_in_build_range(region_id, at):
            ids.append(region_id)
    return ids


func _region_in_build_range(region_id: String, at: Vector3) -> bool:
    if not Release.region(region_id):
        return false
    var map: MapAreaScript = _region_map(region_id)
    if map == null:
        return false
    if not map.bounds.grow(float(REGION_BUILD_MARGIN.get(region_id, 100.0))).has_point(Vector2(at.x, at.z)):
        return false
    # Đảo bay R6/R7 nằm cao trên mây: đứng ở mặt đất bên dưới thì chưa cần.
    if region_id == SANCTUARY:
        return at.y > R6Layout.BASE - 40.0
    if region_id == HIGHLAND:
        return at.y > R7Layout.BASE - 40.0
    return true


## Đảm bảo vùng đã dựng; trả về gốc vùng. Idempotent. Gọi được bất cứ lúc nào (boot, đi bộ tới gần, dịch
## chuyển, test). Sau _ready: tự nối NPC, kiểu nhãn tên, khôi phục trạng thái đã lưu và cập nhật streamer.
func _ensure_region_built(region_id: String) -> Node3D:
    var root: Node3D = _region_root(region_id)
    if root != null or _regions_building.has(region_id):
        return root
    if not is_inside_tree() or not Release.region(region_id):
        return null
    root = _build_region(region_id)
    if root == null or not _capture_region.is_empty():
        return root
    _style_npc_name_tags()
    if _world_ready:
        _on_region_built(region_id, false)
    elif region_id not in _pending_region_hooks:
        _pending_region_hooks.append(region_id)
    return root


func _build_region(region_id: String) -> Node3D:
    if _region_root(region_id) != null:
        return _region_root(region_id)
    _regions_building[region_id] = true
    var started: int = Time.get_ticks_msec()
    var capture: bool = not _capture_region.is_empty()
    var root: Node3D
    match region_id:
        COAST:
            _r2_root = load("res://world/regions/r2_coast/region.tscn").instantiate() as Node3D
            root = _r2_root
        SWAMP:
            _r3_root = load("res://world/regions/r3_swamp/region.tscn").instantiate() as Node3D
            root = _r3_root
        PEAK:
            _r4_root = load("res://world/regions/r4_peak/region.tscn").instantiate() as Node3D
            root = _r4_root
        ISLES:
            _r5_root = load("res://world/regions/r5_isles/region.tscn").instantiate() as Node3D
            root = _r5_root
        SANCTUARY:
            _r6_root = load("res://world/regions/r6_temple/region.tscn").instantiate() as Node3D
            root = _r6_root
        HIGHLAND:
            _r7_root = load("res://world/regions/r7_highland/region.tscn").instantiate() as Node3D
            root = _r7_root
        MUSHROOM:
            _r8_root = load("res://world/regions/r8_mushroom/region.tscn").instantiate() as Node3D
            root = _r8_root
        SNOWFIELD:
            _r9_root = load("res://world/regions/r9_snowfield/region.tscn").instantiate() as Node3D
            root = _r9_root
        _:
            if late.has(region_id):
                root = late.build_root(region_id)
    if root == null:
        _regions_building.erase(region_id)
        return null
    root.call("build", self, capture)
    npcs.append_array(root.get("npcs"))
    if race_folk != null:
        npcs.append_array(race_folk.spawn_region(region_id))
    _regions_building.erase(region_id)
    print("[region] built %s in %d ms, mem %.0f MB" % [region_id, Time.get_ticks_msec() - started,
        Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
    return root


## Đồng bộ trạng thái thế giới của một vùng vừa dựng (trước đây làm một lần lúc boot cho cả 10 vùng).
## at_boot = true: đang trong _ready (như cũ: được phép đẩy người chơi khỏi vùng ấn còn khoá).
func _on_region_built(region_id: String, at_boot: bool) -> void:
    _restore_region_claims(region_id)
    match region_id:
        COAST:
            _sync_coast_progress()
        SWAMP:
            _build_fire_seals(SWAMP)
        PEAK:
            if not _peak_signal_connected:
                _peak_signal_connected = true
                r4_root.mirrors_solved.connect(_on_peak_mirrors_solved)
            r4_root.set_mirrors_solved(peak_mirrors_solved)
            _set_summit_seal()
        ISLES:
            _apply_mystic_world_state()
            _sync_star_gate()
        SANCTUARY:
            _sync_star_gate()
            if at_boot and player != null:
                var temple_exit: Vector3 = r6_root.seal_exit_for(player.global_position)
                if temple_exit.is_finite():
                    player.global_position = temple_exit
        HIGHLAND:
            _sync_sleeping_dragon()
            if at_boot and player != null:
                var caldera_exit: Vector3 = r7_root.seal_exit_for(player.global_position)
                if caldera_exit.is_finite():
                    player.global_position = caldera_exit
        SNOWFIELD:
            if not _graphics_level.is_empty():
                r9_root.set_graphics(_graphics_level)
        _:
            if late.has(region_id) and not _graphics_level.is_empty():
                late.roots[region_id].set_graphics(_graphics_level)
    late.sync_travel_points()
    var root: Node3D = _region_root(region_id)
    if player != null and root != null and root.get("streamer") != null:
        (root.get("streamer") as WorldStreamer).update_position(player.global_position)


## Rương, hải đồ, bàn thờ, rune đã lấy/thắp trong save (_swamp_claims) của một vùng R3–R9.
func _restore_region_claims(region_id: String) -> void:
    var root: Node3D = _region_root(region_id)
    if root == null or region_id == COAST:
        return
    var chests: Variant = root.get("chests")
    if chests is Dictionary:
        for id: String in chests:
            if _swamp_claims.has(id):
                chests[id].set_open(true)
    if region_id == ISLES:
        for id: String in r5_root.charts:
            if _swamp_claims.has(id):
                r5_root.set_chart_taken(id)
    elif region_id == SANCTUARY:
        for altar: String in ["sun", "moon"]:
            r6_root.set_altar_lit(altar, _swamp_claims.has("temple_altar_" + altar), true)
        if r6_root.both_altars_lit():
            quest_manager.record_event("solve", "temple_altars")
    elif late.has(region_id):
        late.restore_claims(region_id)
    elif region_id == HIGHLAND:
        for rune: String in _r7_root.RUNE_ORDER:
            r7_root.set_rune_lit(rune, _swamp_claims.has("highland_rune_" + rune), true)
        if r7_root.all_runes_lit():
            quest_manager.record_event("solve", "highland_runes")


func _update_region_visibility(at: Vector3) -> void:
    var p2 := Vector2(at.x, at.z)
    # Dựng lười: tới gần vùng nào thì dựng vùng đó (mỗi khung tối đa một vùng để không giật dồn).
    if _world_ready and not in_instance():
        for region_id: String in LAZY_REGIONS:
            if _region_root(region_id) == null and _region_in_build_range(region_id, at):
                _ensure_region_built(region_id)
                break
    if village_root != null and village_map != null:
        var near_village: bool = village_map.bounds.grow(95.0).has_point(p2)
        if village_root.visible != near_village:
            village_root.visible = near_village
    if r1_root != null and r1_map != null:
        var near_forest: bool = r1_map.bounds.grow(105.0).has_point(p2)
        if r1_root.visible != near_forest:
            r1_root.visible = near_forest
    if _r2_root != null:
        r2_root.streamer.update_position(at)
        if r2_map != null:
            r2_root.set_land_visible(r2_map.bounds.grow(95.0).has_point(p2))
    if _r3_root != null:
        r3_root.streamer.update_position(at)
        # Đầm lầy ở xa > 75 m chìm hẳn trong sương: không vẽ cả vùng (giảm draw call ở làng/R1).
        var near_swamp: bool = r3_map.bounds.grow(75.0).has_point(p2)
        if r3_root.visible != near_swamp:
            r3_root.visible = near_swamp
    if _r4_root != null:
        r4_root.streamer.update_position(at)
        # Núi cao: vẫn thấy từ xa (đài thiên văn là mốc), chỉ ẩn khi ở hẳn phía nam/đông.
        var near_peak: bool = r4_map.bounds.grow(110.0).has_point(p2)
        if r4_root.visible != near_peak:
            r4_root.visible = near_peak
        r4_root.follow(at)
    if _r5_root != null:
        r5_root.streamer.update_position(at)
        var near_isles: bool = r5_map.bounds.grow(90.0).has_point(p2)
        if r5_root.visible != near_isles:
            r5_root.visible = near_isles
    if _r6_root != null:
        r6_root.streamer.update_position(at)
        var near_temple: bool = r6_map.bounds.grow(80.0).has_point(p2) and at.y > R6Layout.BASE - 40.0
        if r6_root.visible != near_temple:
            r6_root.visible = near_temple
    if _r7_root != null:
        r7_root.streamer.update_position(at)
        var near_highland: bool = r7_map.bounds.grow(80.0).has_point(p2) and at.y > R7Layout.BASE - 40.0
        if r7_root.visible != near_highland:
            r7_root.visible = near_highland
    if _r8_root != null:
        r8_root.streamer.update_position(at)
        var near_mushroom: bool = r8_map.bounds.grow(60.0).has_point(p2)
        if r8_root.visible != near_mushroom:
            r8_root.visible = near_mushroom
    if _r9_root != null:
        r9_root.streamer.update_position(at)
        var near_snow: bool = r9_map.bounds.grow(60.0).has_point(p2)
        if r9_root.visible != near_snow:
            r9_root.visible = near_snow
        r9_root.follow(at)
    late.update_visibility(at)


func _process(_delta: float) -> void:
    if player == null:
        return
    if hud_debug_frames < 2:
        hud_debug_frames += 1
        if hud_debug_frames == 2:
            debug_hud_rects()
    world_streamer.update_position(player.global_position)
    if race_folk != null and not in_instance():
        race_folk.update(_delta, player.global_position)
    _update_region_visibility(player.global_position)
    if _coast_unlocked() and player.global_position.x > 27.0 and player.global_position.x < 36.0 \
            and absf(player.global_position.z - R2Layout.GATE_Z) < 6.0:
        r2_root.streamer.load_immediate(r2_root.streamer.chunk_coord(world_data.poi_position("coast_entrance")))
    _update_region_gate(_delta)
    _spawn_refresh -= _delta
    if _spawn_refresh <= 0.0:
        _spawn_refresh = 0.35
        if not in_instance():
            _sync_overworld_spawns()
    var map_area: MapAreaScript = _current_map_area()
    if not in_instance():
        _update_forest_mood(_delta, map_area == r1_map or map_area == village_map or map_area == r4_map or map_area == r7_map, map_area == r2_map or map_area == r5_map or map_area == r6_map, map_area == r3_map, map_area == r4_map, map_area == r7_map, map_area == r8_map, map_area == r9_map)
    _update_peak_cold(_delta, map_area == r4_map)
    if player.global_position.distance_squared_to(_last_saved_position) >= 16.0 and not in_instance():
        _queue_save()
    if camera_rig != null:
        var desired_camera: Vector3 = player.global_position + Vector3(0.0, 13.8 + _camera_lift, 16.4)
        camera_rig.global_position = camera_rig.global_position.lerp(desired_camera, 0.08)
        camera_rig.look_at(player.global_position + Vector3.UP * 0.9, Vector3.UP)
        if _camera_shake_time > 0.0:
            _camera_shake_time = maxf(0.0, _camera_shake_time - _delta)
            camera_rig.global_position += Vector3(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)) * _camera_shake_strength * (_camera_shake_time / 0.25)
    village_root.update_occluder_fade(_delta, camera_rig, player)
    RenderingServer.global_shader_parameter_set(&"occlusion_target", player.global_position + Vector3.UP * 1.0)
    _update_footsteps(_delta)
    if in_dungeon:
        _update_dungeon_room()
    if instance_dungeon != null:
        instance_dungeon.update_gates(_delta)
        if instance_dungeon.active():
            instance_dungeon.update(_delta)
    _update_loot_pickup(_delta)
    _collect_clock -= _delta
    if _collect_clock <= 0.0:
        _collect_clock = 0.25
        foraging.refresh(Time.get_unix_time_from_system())
        _restore_treasure_near_player()
    _update_npcs(_delta)
    _record_quest_location()
    _achievement_clock -= _delta
    if _achievement_clock <= 0.0:
        _achievement_clock = 2.0
        _check_achievements()
    var enemy_positions: Array[Vector3] = []
    for enemy in enemies:
        if is_instance_valid(enemy) and not enemy.dead:
            enemy_positions.append(enemy.global_position)
    _reveal_map_position()
    var quest_target := _quest_target()
    if minimap != null:
        var minimap_target := quest_target
        if quest_target.is_finite() and not in_instance():
            minimap_target = _overworld_waypoint(map_area, quest_target)
        minimap.set_world_state(map_area, player.global_position, player.rotation.y, minimap_target, enemy_positions)
        minimap.quest_npcs = quest_npc_marks
    if is_instance_valid(world_map):
        world_map.update_world_state(player.global_position, player.rotation.y, quest_target, enemy_positions)
        world_map.quest_npcs = quest_npc_marks

    for button_name in PrototypePlayer.BUTTON_NAMES:
        if not action_buttons.has(button_name):
            continue
        var sid: String = player.skill_id_for_button(button_name)
        var lv := char_stats.skill_level(sid)
        var btn = action_buttons[button_name]
        btn.set_locked(lv <= 0)
        var martial_profile: Dictionary = player.martial_profile_for_button(button_name)
        btn.tooltip_text = str(martial_profile.get("name_vi", char_stats.skill_definition(sid).get("name", "")))
        var max_cooldown: float = float(martial_profile.get("stats", {}).get("cooldown", 0.0)) if not martial_profile.is_empty() else SkillDB.cooldown_for(sid, maxi(lv, 1), char_stats.character_id)
        btn.set_cooldown(float(player.cooldowns.get(sid, 0.0)), char_stats.skill_cooldown(max_cooldown))
        btn.set_skill_icon(str(martial_profile.get("icon", "")) if not martial_profile.is_empty() else MartialArtsDB.icon_for(char_stats.character_id, sid))
        btn.set_ready(player.can_cast(sid))
    if action_buttons.has("dodge"):
        action_buttons["dodge"].set_cooldown(player.dodge_cooldown, 1.2)
    var has_fire_seal: bool = player.can_use_mystic("fire_seal")
    var has_mount: bool = player.can_use_mystic("taming")
    if action_buttons.has("fire_seal"):
        var fs_btn: PrototypeActionButton = action_buttons["fire_seal"]
        fs_btn.visible = has_fire_seal and _tutorial_hud_allows(fs_btn)  # mở khoá VÀ đủ bậc HUD (FTUE)
        if has_fire_seal:
            fs_btn.position = Vector2(418.0, -150.0)
            fs_btn.set_cooldown(player._fire_seal_cooldown, 1.0)
    if action_buttons.has("mount"):
        var m_btn: PrototypeActionButton = action_buttons["mount"]
        m_btn.visible = has_mount and _tutorial_hud_allows(m_btn)
        if has_mount:
            m_btn.position = Vector2(286.0 if has_fire_seal else 418.0, -150.0)
            m_btn.set_cooldown(player._mount_cooldown, 1.0)
    for slot: String in CharacterStats.QUICK_ITEM_EFFECTS:
        var potion_button: PrototypeActionButton = action_buttons.get("potion_" + slot)
        if potion_button != null:
            var item: ItemData = char_stats.quick_item(slot)
            potion_button.set_potion(item, char_stats.count_of(item.id) if item != null else 0)
            potion_button.set_cooldown(player.quick_potion_cooldown, PrototypePlayer.QUICK_POTION_COOLDOWN)
    for enemy in enemies:
        if not is_instance_valid(enemy) or enemy.dead or not enemy_health_bars.has(enemy):
            continue
        var bar: ProgressBar = enemy_health_bars[enemy]
        if is_instance_valid(bar) and bar.has_meta("fixed_hud"):
            continue
        if is_instance_valid(bar):
            var screen_pos := camera_rig.unproject_position(enemy.global_position + Vector3.UP * enemy.visual_height)
            bar.position = screen_pos - bar.size * 0.5
            bar.visible = (enemy.health < enemy.maximum_health or not enemy.element_shield.is_empty()) and screen_pos.x > -60.0 and screen_pos.x < 2000.0 and screen_pos.y > -40.0 and screen_pos.y < 1120.0

func _physics_process(delta: float) -> void:
    if player == null:
        return
    _update_attack_range_ring()
    var lift := 0.0
    if not in_instance() and player.global_position.z < -35.0:
        var from := player.global_position + Vector3.UP * 1.2
        var desired := player.global_position + Vector3(0, 13.8, 16.4)
        var space := get_world_3d().direct_space_state
        for attempt in 3:
            var ray := PhysicsRayQueryParameters3D.create(from, desired + Vector3.UP * lift, 8)
            if space.intersect_ray(ray).is_empty():
                break
            lift += 3.5
    _camera_lift = maxf(lift, move_toward(_camera_lift, lift, delta * 12.0))

func _unhandled_input(event: InputEvent) -> void:
    if is_instance_valid(world_map):
        return
    if event.is_action_pressed("potion_health") or event.is_action_pressed("potion_mana"):
        _press_potion("health" if event.is_action_pressed("potion_health") else "mana")
        get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
        _interact()
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB:
        _open_inventory()

func _setup_environment() -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    # Trời vẽ tay có mây; màu đổi theo vùng trong _update_forest_mood().
    sky_shader = ShaderMaterial.new()
    sky_shader.shader = preload("res://world/shared/stylized_sky.gdshader")
    sky.sky_material = sky_shader
    sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
    _apply_sky(0.0)
    sky.radiance_size = Sky.RADIANCE_SIZE_256
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#89A0C8")
    environment.ambient_light_energy = 0.36
    environment.fog_enabled = true
    # Sương theo khoảng cách: quanh nhân vật trong trẻo, chỉ mờ dần ở xa (che mép chunk chưa nạp).
    environment.fog_mode = Environment.FOG_MODE_DEPTH
    environment.fog_light_color = Color("#8598BC")
    environment.fog_density = FOG_VILLAGE.x
    environment.fog_depth_begin = FOG_VILLAGE.y
    environment.fog_depth_end = FOG_VILLAGE.z
    environment.fog_depth_curve = 1.75
    environment.fog_sky_affect = 0.35
    # Hậu kỳ nhẹ (đều chạy được trên renderer Mobile).
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.tonemap_exposure = 0.96
    # Glow tắt: làm nhoè chữ HUD và tốn GPU trên mobile.
    environment.glow_enabled = false
    environment.adjustment_enabled = true
    environment.adjustment_contrast = 1.07
    environment.adjustment_saturation = 0.98
    world.environment = environment
    world_environment = environment
    add_child(world)
    var light := DirectionalLight3D.new()
    sun_light = light
    light.rotation_degrees = Vector3(-52.0, -30.0, 0.0)
    light.light_color = Color("#FFF2D8")
    light.light_energy = 1.08
    light.shadow_enabled = true
    light.shadow_blur = 1.8
    light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
    light.directional_shadow_max_distance = 48.0
    GraphicsSettings.apply_sun(light)
    GraphicsSettings.apply_viewport(get_viewport())
    light.shadow_bias = 0.04
    light.shadow_normal_bias = 1.2
    add_child(light)
    var camera := Camera3D.new()
    camera.position = Vector3(0.0, 13.8, 16.4)
    camera.current = true
    camera.fov = 50.0
    add_child(camera)
    camera.look_at(Vector3.ZERO, Vector3.UP)
    camera_rig = camera

var camera_rig: Camera3D

const LOOT_LIMIT: int = 30
var loot_nodes: Array[Node3D] = []
var _pending_treasure: Dictionary = {}
var _treasure_nodes: Dictionary[String, Node3D] = {}
var _collect_clock: float = 0.0
var _boss_gate_unlocked: bool
var _gathering: bool
var foraging: Foraging
var fishing: Fishing
var aether_crystals: AetherCrystals
## Rương Bí Thuật (ẩn/khoá vàng/phiến đá/trôi) + người dạy Bí Thuật.
var mystic_caches: MysticCaches
var _mystic_caches_saved: Variant = []
## Bảng Ủy Thác theo phe; Thành Tựu kiểm tra mỗi 2 giây.
var bounty_boards: BountyBoards
var race_folk: RaceFolk
var _achievement_clock: float = 2.0
var _pending_boss_weapon: Dictionary = {}
var _regional_loot_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fragment_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _boss_weapon_node: Node3D


func _build_player(saved: Dictionary) -> void:
    player = PrototypePlayer.new()
    player.name = "Người chơi"
    player.respawn_point = world_data.poi_position("village_spawn")
    player.position = player.respawn_point + Vector3.UP * 0.25
    player.move_bounds = world_data.region_bounds("r0_village")
    player.open_world = true
    player.floor_snap_length = 0.42
    player.forest_bounds = r1_map.bounds
    player.coast_bounds = r2_map.bounds
    player.swamp_bounds = r3_map.bounds
    player.peak_bounds = r4_map.bounds
    player.isles_bounds = r5_map.bounds
    player.temple_bounds = r6_map.bounds
    player.highland_bounds = r7_map.bounds
    player.mushroom_bounds = r8_map.bounds
    player.snow_bounds = r9_map.bounds
    player.late_layouts = LateLayouts
    add_child(player)
    player.body_collision = _collision_shape(CapsuleShape3D.new(), 0.55, 1.8)
    # Gốc nhân vật nằm ở CHÂN (như quái, ngựa và mọi hiệu ứng). Trước đây tâm khung ở gốc → cả người và ngựa lơ lửng 0,9 m.
    player.body_collision.position.y = 0.9
    player.add_child(player.body_collision)
    var visual = KayKitCharacterScript.new()
    visual.name = "Rogue_Hooded"
    player.add_child(visual)
    var profile := CharacterDB.get_def(selected_character_id)
    visual.configure(profile.model, profile.texture, "tools")
    visual.scale = Vector3.ONE * 1.15
    # Model KayKit quay mặt về +Z, còn look_at() của thân hướng −Z về phía mục tiêu → xoay 180°.
    visual.rotation_degrees.y = 180.0
    player.set_visual(visual)
    player_visual = visual
    _setup_character_stats(saved)
    var hitbox := Area3D.new()
    hitbox.name = "Hitbox"
    hitbox.collision_layer = 2
    hitbox.collision_mask = 4
    var hitbox_shape := CollisionShape3D.new()
    var hitbox_sphere := SphereShape3D.new()
    hitbox_sphere.radius = 3.5
    hitbox_shape.shape = hitbox_sphere
    hitbox.add_child(hitbox_shape)
    hitbox.position = Vector3(0.0, 1.0, -1.2)
    player.add_child(hitbox)
    player.health_changed.connect(_on_player_health)
    player.energy_changed.connect(_on_player_energy)
    player.action_fired.connect(_on_player_action)
    player.element_hit_number.connect(_on_damage_number.bind(false))
    player.statuses_changed.connect(_on_player_statuses)
    player.dodge_success.connect(_on_dodge_success)
    player.mystic_skill_used.connect(_on_mystic_skill_used)
    player.defeated.connect(_on_trial_player_defeated)
    player.element_strike.connect(_on_dungeon_strike)
    player.setup(_nearest_enemy, func(): return enemies)


func _build_attack_range_ring() -> void:
    attack_range_ring = MeshInstance3D.new()
    attack_range_ring.name = "BasicAttackRangeRing"
    var plane := PlaneMesh.new()
    plane.size = Vector2(2.0, 2.0)
    attack_range_ring.mesh = plane
    attack_range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var material := ShaderMaterial.new()
    material.shader = preload("res://prototype/shaders/attack_range_ring.gdshader")
    attack_range_ring.material_override = material
    attack_range_ring.visible = false
    add_child(attack_range_ring)
    _attack_range_ground_ray.collision_mask = 1 | R1Layout.TERRAIN_LAYER


func _update_attack_range_ring() -> void:
    if get_tree().paused or not hud_root.visible or popup_layer.get_child_count() > 0:
        attack_range_ring.visible = false
        return
    var target := _nearest_enemy() as PrototypeEnemy
    if target == null:
        attack_range_ring.visible = false
        return
    var weapon_class: String = player.stats.active_weapon_class() if player.stats != null else "one_hand"
    var profile: Dictionary = PrototypePlayer.weapon_profile(weapon_class)
    var max_distance: float = float(profile["reach"]) + 4.0
    if player.global_position.distance_squared_to(target.global_position) > max_distance * max_distance:
        attack_range_ring.visible = false
        return
    _attack_range_ground_ray.from = target.global_position + Vector3.UP * 0.4
    _attack_range_ground_ray.to = target.global_position - Vector3.UP * 8.0
    _attack_range_ground_ray.exclude = [player.get_rid(), target.get_rid()]
    var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_attack_range_ground_ray)
    if hit.is_empty():
        attack_range_ring.visible = false
        return
    var ground: Vector3 = hit["position"]
    var normal: Vector3 = hit["normal"]
    var ring_radius: float = maxf(target.body_radius + 0.55, 1.05)
    var surface_basis := Basis(Quaternion(Vector3.UP, normal))
    surface_basis = surface_basis.scaled_local(Vector3(ring_radius, 1.0, ring_radius))
    # Nhấc 0,12 m: lớp gạch/ván hiển thị cao hơn mặt va chạm vài cm.
    attack_range_ring.global_transform = Transform3D(surface_basis, ground + normal * 0.12)
    var would_hit: bool = player.basic_attack_would_hit(target)
    var material := attack_range_ring.material_override as ShaderMaterial
    material.set_shader_parameter("ring_color", Color("#ffb51b") if would_hit else Color("#ff3b22"))
    attack_range_ring.visible = true

func _register_forest_gate() -> void:
    var gate := Node3D.new()
    gate.name = "LighthouseGateInteraction"
    gate.position = dungeon_gate_position
    add_child(gate)
    npcs.append({"node": gate, "home_yaw": 0.0, "prompt": "Vào Hầm Hải Đăng",
        "action": Callable(self, "_confirm_dungeon")})

func _coast_gate_hint() -> void:
    _show_combat_text("Cổng Đông mở sau khi hạ Vệ Binh Aether trong Hầm Hải Đăng")

func _coast_unlocked() -> bool:
    return dungeon_cleared or quest_manager.get_status("ch1_boss") == QuestManager.COMPLETED

func _sync_coast_progress() -> void:
    if _r2_root == null:
        return  # R2 chưa dựng: _on_region_built(COAST) sẽ gọi lại
    r2_root.set_gate_open(_coast_unlocked())
    r2_root.restore_claims(_coast_claims)
    if quest_manager.get_status("ch2_opening") == QuestManager.REWARDED:
        r2_root.light_beacon()

func _load_forest_floor() -> void:
    var at: Vector3 = player.global_position
    var streamer: WorldStreamer
    if r2_map.bounds.has_point(r2_map.local(at)):
        streamer = r2_root.streamer
    elif r3_map.bounds.has_point(r3_map.local(at)):
        streamer = r3_root.streamer
    elif r4_map.bounds.has_point(r4_map.local(at)):
        streamer = r4_root.streamer
    elif r5_map.bounds.has_point(r5_map.local(at)):
        streamer = r5_root.streamer
    elif r6_map.bounds.has_point(r6_map.local(at)) and at.y > R6Layout.BASE - 40.0:
        streamer = r6_root.streamer
    elif r7_map.bounds.has_point(r7_map.local(at)) and at.y > R7Layout.BASE - 40.0:
        streamer = r7_root.streamer
    elif r8_map.bounds.has_point(r8_map.local(at)):
        streamer = r8_root.streamer
    elif r9_map.bounds.has_point(r9_map.local(at)):
        streamer = r9_root.streamer
    elif late.map_at(at) != null:
        streamer = late.streamer_at(at)
    elif r1_map.bounds.has_point(r1_map.local(at)):
        streamer = world_streamer
    if streamer != null:
        var center: Vector2i = streamer.chunk_coord(at)
        for z: int in range(-1, 2):
            for x: int in range(-1, 2):
                streamer.load_immediate(center + Vector2i(x, z))

func _build_enemies() -> void:
    spawn_zones = world_data.pois_of_type("r0_village", "spawn_zone")
    for region_id: String in [FOREST, COAST, SWAMP, PEAK, ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD] + late.ids():
        if not Release.region(region_id):
            continue
        for zone: Dictionary in world_data.pois_of_type(region_id, "spawn_zone"):
            for slot in int(zone.get("max_alive", 1)):
                var member: Dictionary = zone.duplicate()
                member["member"] = slot
                spawn_zones.append(member)
    # The swamp's regular packs stay intact while the awakening challenge is active.
    spawn_zones.append({
        "id": "awakening_swamp_elite", "region": SWAMP, "anchor": "swamp_spawn_4",
        "offset": Vector3(7.0, 0.0, 0.0), "level": 40, "rank": "elite",
        "enemy_table": ["orc_chief"], "quest_tags": ["awakening_swamp_elite"],
        "local_spawn": true,
    })
    _wildlife_points = world_data.pois_of_type(FOREST, "wildlife")
    _forest_heights = (load(R1Layout.DIR + "heightmap.png") as Texture2D).get_image()
    _sync_overworld_spawns()

func _on_forest_chunk_changed(_coord: Vector2i) -> void:
    _sync_overworld_spawns()

func _spawn_at(zone: Dictionary) -> Vector3:
    var offset_from_anchor: Vector3 = zone.get("offset", Vector3.ZERO)
    var at: Vector3 = world_data.poi_position(str(zone.get("anchor", zone.id))) + offset_from_anchor
    if zone.region not in [FOREST, COAST, SWAMP, PEAK, ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD] and not late.has(zone.region):
        return at
    if int(zone.get("max_alive", 1)) > 1:
        var member: int = int(zone["member"])
        var angle: float = float(member) * TAU / int(zone["max_alive"])
        var offset: Vector2 = Vector2.from_angle(angle) * float(zone["radius"]) * 0.55
        if zone.region == ISLES and zone["enemy_table"][member] == "isles_tentacle":
            offset = Vector2(at.x, at.z).direction_to(R5Layout.LAGOON) * 3.5
        at += Vector3(offset.x, 0.0, offset.y)
    if zone.region == COAST:
        at.y = R2Layout.baked_height(Vector2(at.x, at.z)) + 0.22
        return at
    if zone.region == SWAMP:
        at.y = R3Layout.height(Vector2(at.x, at.z)) + 0.22
        return at
    if zone.region == PEAK:
        at.y = R4Layout.height(Vector2(at.x, at.z)) + 0.22
        return at
    if zone.region == ISLES:
        var height: float = R5Layout.height(Vector2(at.x, at.z))
        at.y = maxf(height, R5Layout.WATER_Y - 0.4) + 0.22
        if zone.id == "isles_boss_spawn":
            at.y = maxf(height, R5Layout.WATER_Y - 0.2)
        return at
    if zone.region == SANCTUARY:
        at.y = R6Layout.height(Vector2(at.x, at.z)) + 0.22
        return at
    if zone.region == HIGHLAND:
        at.y = R7Layout.height(Vector2(at.x, at.z)) + 0.22
        return at
    if zone.region == MUSHROOM:
        at.y = R8Layout.height(Vector2(at.x, at.z)) + 0.22
        return at
    if zone.region == SNOWFIELD:
        at.y = R9Layout.height(Vector2(at.x, at.z)) + 0.22
        return at
    if late.has(zone.region):
        at.y = late.spawn_height(zone.region, at)
        return at
    var map_point := Vector2(at.x, at.z) - world_streamer.bounds.position
    at.y = R1Layout.baked_height(_forest_heights, map_point) + 0.22
    return at

func _overworld_spawn_eligible(zone: Dictionary, at: Vector3, already_spawned: bool) -> bool:
    if training_mode or in_instance() or is_instance_valid(_trial_arena) or _coast_claims.has(str(zone.id)):
        return false
    var current: MapAreaScript = _current_map_area()
    if late.has(zone.region):
        if not late.spawn_allowed(zone, at, current):
            return false
    elif current in late.map_list():
        return false
    if current == r7_map and zone.region != HIGHLAND:
        return false
    if current == r6_map and zone.region != SANCTUARY:
        return false
    if zone.region not in [FOREST, COAST, SWAMP, PEAK, ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD] and not late.has(zone.region):
        return current not in [r2_map, r3_map, r4_map, r5_map, r8_map, r9_map]
    if zone.region == COAST and (current != r2_map or not _coast_unlocked()):
        return false
    if zone.region == FOREST and current in [r2_map, r4_map, r5_map, r8_map, r9_map]:
        return false
    if zone.region == SWAMP and current != r3_map:
        return false
    if zone.region == PEAK and current != r4_map:
        return false
    if zone.region == MUSHROOM and current != r8_map:
        return false
    if zone.id == "mushroom_boss_spawn" and not _mushroom_queen_unlocked():
        return false
    if zone.region == SNOWFIELD and (current != r9_map or not R9Layout.walkable(Vector2(at.x, at.z))):
        return false
    if zone.id == "snow_boss_spawn" and not _yeti_king_unlocked():
        return false
    if zone.region == ISLES and current != r5_map:
        return false
    if zone.region == SANCTUARY and (current != r6_map or not R6Layout.walkable(Vector2(at.x, at.z))):
        return false
    if zone.region == HIGHLAND and (current != r7_map or not R7Layout.walkable(Vector2(at.x, at.z))):
        return false
    if zone.id == "temple_boss_spawn" and not _twin_gods_unlocked():
        return false
    if zone.id == "highland_boss_spawn" and not _dragon_unlocked():
        return false
    if zone.id == "awakening_swamp_elite" and (quest_manager.get_status("class_awakening_40") != QuestManager.ACTIVE
            or quest_manager.objective_progress("class_awakening_40", 0) > 0):
        return false
    if zone.id == "peak_boss_spawn" and not _summit_unlocked():
        return false
    if zone.id == "isles_boss_spawn" and not _kraken_unlocked():
        return false
    var streamer: WorldStreamer = world_streamer
    match str(zone.region):
        COAST:
            streamer = r2_root.streamer if _r2_root != null else null
        SWAMP:
            streamer = r3_root.streamer if _r3_root != null else null
        PEAK:
            streamer = r4_root.streamer if _r4_root != null else null
        ISLES:
            streamer = r5_root.streamer if _r5_root != null else null
        SANCTUARY:
            streamer = r6_root.streamer if _r6_root != null else null
        HIGHLAND:
            streamer = r7_root.streamer if _r7_root != null else null
        MUSHROOM:
            streamer = r8_root.streamer if _r8_root != null else null
        SNOWFIELD:
            streamer = r9_root.streamer if _r9_root != null else null
        _:
            if late.has(zone.region):
                streamer = late.roots[zone.region].streamer
    if streamer == null or not streamer.is_spawn_zone_active(at):
        return false
    if not zone.get("local_spawn", false):
        return true
    var distance := Vector2(at.x - player.global_position.x, at.z - player.global_position.z).length()
    return distance <= (34.0 if already_spawned else 28.0)

func _sync_overworld_spawns() -> void:
    var waiting: Array[int] = []
    for index in spawn_zones.size():
        var zone := spawn_zones[index]
        var at := _spawn_at(zone)
        var existing := _spawn_alive.has(index)
        var eligible := _overworld_spawn_eligible(zone, at, existing)
        if not eligible and existing:
            _remove_enemy(_spawn_alive[index])
            _spawn_alive.erase(index)
        elif eligible and not existing and not _spawn_cooldowns.has(index):
            if zone.id in ["peak_boss_spawn", "isles_boss_spawn", "temple_boss_spawn", "highland_boss_spawn"]:
                waiting.push_front(index)
            else:
                waiting.append(index)
    for enemy in enemies.duplicate():
        if enemy.has_meta("forest_minion") and not _overworld_spawn_eligible(
                spawn_zones[enemy.spawn_index], _spawn_at(spawn_zones[enemy.spawn_index]), true):
            _remove_enemy(enemy)
    for index in waiting:
        if enemies.size() >= PrototypeEnemy.MAX_ACTIVE:
            break
        var zone: Dictionary = spawn_zones[index]
        var reserved: int = 3 if zone.region in [ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD] else 2
        if zone.region in [PEAK, ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD] and zone.get("rank", "") != "boss" and enemies.size() >= PrototypeEnemy.MAX_ACTIVE - reserved:
            continue
        var table: Array = zone["enemy_table"]
        var archetype: String = str(table[int(zone.get("member", 0)) % table.size()])
        var level: int = int(zone.get("level", EnemyDB.level_for(archetype)))
        var enemy: PrototypeEnemy = _create_enemy(archetype, _spawn_at(zone), level,
            "Overworld_%d" % (index + 1), "overworld", str(zone.get("rank", "")))
        enemy.spawn_index = index
        enemy.slot_angle = TAU * float(index % 3) / 3.0
        enemy.set_meta("pack", zone.id)
        _spawn_alive[index] = enemy
        if zone.region in [FOREST, COAST]:
            enemy.use_terrain_navigation()
        if zone.has("patrol_radius"):
            enemy.patrol_radius = float(zone["patrol_radius"])
    _sync_sleeping_dragon()
    _sync_forest_wildlife()

func _sync_forest_wildlife() -> void:
    for point: Dictionary in _wildlife_points:
        var id := str(point.id)
        var at := _spawn_at(point)
        var active := not in_instance() and world_streamer.is_spawn_zone_active(at) and player.global_position.distance_to(at) < 35.0
        if active and not _wildlife.has(id):
            var animal := ForestWildlife.new()
            animal.name = id
            animal.position = at
            animal.observer = player
            add_child(animal)
            _wildlife[id] = animal
        elif not active and _wildlife.has(id):
            var animal := _wildlife[id]
            animal.set_physics_process(false)
            animal.queue_free()
            _wildlife.erase(id)

func _remove_enemy(enemy: PrototypeEnemy) -> void:
    if not is_instance_valid(enemy):
        return
    var bar: ProgressBar = enemy_health_bars.get(enemy)
    if is_instance_valid(bar):
        bar.queue_free()
    enemy_health_bars.erase(enemy)
    enemies.erase(enemy)
    if enemy.archetype_id in ["peak_star_keeper", "isles_kraken", "temple_twin_gods", "highland_ancient_dragon"]:
        _remove_boss_minions(enemy)
    enemy._cancel_skill()
    enemy.set_physics_process(false)
    enemy.queue_free()

func _create_enemy(archetype: String, at: Vector3, level: int, node_name: String,
        context: String, rank_override: String = "") -> PrototypeEnemy:
    if enemies.size() >= PrototypeEnemy.MAX_ACTIVE:
        return null
    var enemy := PrototypeEnemy.new()
    enemy.name = node_name
    enemy.position = at
    enemy.configure_archetype(archetype, level, rank_override)
    enemy.set_meta(context, true)
    add_child(enemy)
    enemy.build_body()
    enemy.setup(player)
    enemy.awakened = context != "overworld"
    enemy.defeated.connect(_on_enemy_defeated)
    enemy.skill_damage_applied.connect(_on_enemy_skill_hit)
    enemy.element_hit_number.connect(_on_damage_number)
    enemy.minions_requested.connect(_summon_enemy_minions)
    if archetype in ["peak_star_keeper", "isles_kraken"]:
        enemy.skill_telegraph_started.connect(func(id: String, _windup: float, _radius: float) -> void:
            if id in ["peak_ice_rain", "isles_tsunami"]:
                _show_combat_text("Mưa Sao Băng" if id == "peak_ice_rain" else "Sóng Thần")
        )
    if archetype == "temple_twin_gods":
        enemy.skill_telegraph_started.connect(func(id: String, _windup: float, _radius: float) -> void:
            if id == "temple_eclipse_circle":
                _show_combat_text("Nhật Thực")
        )
    elif archetype == "highland_ancient_dragon":
        enemy.skill_telegraph_started.connect(func(id: String, _windup: float, _radius: float) -> void:
            if id == "highland_dragon_doom":
                _show_combat_text("Hơi Thở Diệt Vong")
        )
    elif archetype == "temple_eclipse_knight":
        enemy.eclipse_stance_changed.connect(func(sun: bool) -> void:
            _show_combat_text("Thế Mặt Trời" if sun else "Thế Mặt Trăng")
        )
    enemies.append(enemy)
    _add_enemy_health_bar(enemy)
    return enemy

func _add_enemy_health_bar(enemy: PrototypeEnemy) -> void:
    var hp := ProgressBar.new()
    hp.name = str(enemy.name) + "Health"
    hp.size = Vector2(96.0, 14.0) * clampf(sqrt(enemy.body_scale), 0.82, 1.5)
    hp.max_value = enemy.maximum_health
    hp.value = enemy.health
    hp.show_percentage = false
    hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hp.visible = false
    hp.add_theme_stylebox_override("fill", CozyTheme.bar_box("red"))
    hp.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    hud_layer.add_child(hp)
    enemy_health_bars[enemy] = hp
    enemy.health_bar = hp
    EnemyElementOverlay.new().attach(hp, enemy)

func _summon_enemy_minions(caster: PrototypeEnemy, archetype: String, count: int) -> void:
    var offset := caster.global_transform.basis.x * (1.35 * caster.body_scale)
    var context := "dungeon_enemy" if caster.has_meta("dungeon_enemy") else "overworld"
    # Trùm vùng đánh trong đấu trường (Khế Ước Vực Thẳm): quái gọi thêm đứng quanh nó, không theo địa hình vùng.
    var in_arena: bool = caster.has_meta("arena_center")
    for i in mini(count, PrototypeEnemy.MAX_ACTIVE - enemies.size()):
        var at := caster.global_position + offset * (-1.0 if i % 2 == 0 else 1.0)
        if in_arena:
            at = Vector3(caster.get_meta("arena_center")) + Vector3([-6.0, 6.0, 0.0][i % 3], 0.5, 2.0)
        elif caster.archetype_id == "peak_star_keeper":
            at.y = R4Layout.height(Vector2(at.x, at.z)) + 0.22
        elif caster.archetype_id == "isles_kraken":
            var beach_offsets: Array[Vector2] = [Vector2(-9, -4), Vector2(9, -4), Vector2(5, -8)]
            var edge: Vector2 = R5Layout.BOSS_BEACH + beach_offsets[i]
            at = Vector3(edge.x, maxf(R5Layout.height(edge), R5Layout.WATER_Y - 0.4) + 0.22, edge.y)
        elif caster.archetype_id == "temple_twin_gods":
            at.y = R6Layout.height(Vector2(at.x, at.z)) + 0.22
        elif caster.archetype_id == "highland_ancient_dragon":
            var xz: Vector2 = R7Layout.CALDERA + Vector2(-4.0 if i == 0 else 4.0, 2.0)
            at = Vector3(xz.x, R7Layout.height(xz) + 0.22, xz.y)
        var minion := _create_enemy(archetype, at, caster.enemy_level, "SummonedMinion", context)
        if minion == null:
            continue
        minion.set_meta("summoned_minion", true)
        if caster.terrain_agent != null:
            minion.set_meta("forest_minion", true)
            minion.spawn_index = caster.spawn_index
            minion.use_terrain_navigation()
        minion.awakened = true
        caster.summoned_minions.append(minion)

func _remove_boss_minions(boss: PrototypeEnemy) -> void:
    for minion: PrototypeEnemy in boss.summoned_minions:
        if is_instance_valid(minion):
            _remove_enemy(minion)


func _cozy_bar(color: String, pos: Vector2, sz: Vector2) -> ProgressBar:
    var bar := ProgressBar.new()
    bar.show_percentage = false
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    bar.add_theme_stylebox_override("fill", CozyTheme.bar_box(color))
    bar.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    bar.position = pos
    bar.size = sz
    bar.max_value = 100.0
    bar.value = 100.0
    return bar

func _hud_icon(icon_name: String, px: int, tint: Color) -> TextureRect:
    var t := TextureRect.new()
    t.texture = _hud_small_icon("res://assets/icons/game-icons/%s.svg" % icon_name)  # Đợt D (ram): bản 128 px
    t.custom_minimum_size = Vector2(px, px)
    t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    t.modulate = tint
    t.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return t

func _label_text(text: String) -> Label:
    var l := Label.new()
    l.text = text
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l

## Chân dung HUD: render model Rogue_Hooded thật trong SubViewport riêng (cập nhật 1 lần).
## Chân dung người chơi trên HUD: ảnh mặt chụp một lần (NpcFace), cắt tròn cho vừa khung gỗ.
func _make_portrait(pos: Vector2, sz: Vector2) -> Control:
    var rect := TextureRect.new()
    rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rect.position = pos
    rect.size = sz
    var mask := ShaderMaterial.new()
    mask.shader = preload("res://ui/components/circle_mask.gdshader")
    rect.material = mask
    # Đúng lớp nhân vật đang chơi; KayKitCharacter để có tư thế Idle + toon shader như ngoài cảnh.
    var profile: Dictionary = char_stats.character_def() if char_stats != null else CharacterDB.get_def(selected_character_id)
    var model_path: String = str(profile.get("model", "res://assets/kaykit/adventurers/characters/Rogue_Hooded.glb"))
    var texture_path: String = str(profile.get("texture", ""))
    var model := KayKitCharacter.new()
    model.configure(model_path, texture_path)
    model.play("Idle_A")
    NpcFace.apply(rect, "player:%s:%s" % [model_path, texture_path], model, true)
    return rect

func _apply_cozy_theme(node: Node) -> void:
    if node is Control:
        (node as Control).theme = CozyTheme.get_theme()

func _build_ui() -> void:
    hud_layer = CanvasLayer.new()
    # Theme "gỗ + giấy da" (ui/theme/cozy_theme.gd). Theme không truyền qua Node3D/CanvasLayer,
    # nên gắn trực tiếp cho mọi Control con của lớp HUD và lớp popup.
    hud_layer.child_entered_tree.connect(_apply_cozy_theme)
    hud_layer.layer = 10
    add_child(hud_layer)
    # Popup phải nằm trên HUD, nếu không lớp HUD phủ kín màn hình sẽ nuốt hết cú bấm.
    popup_layer = CanvasLayer.new()
    popup_layer.child_entered_tree.connect(_apply_cozy_theme)
    popup_layer.child_entered_tree.connect(func(_popup: Node) -> void: attack_range_ring.hide())
    popup_layer.layer = 20
    popup_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(popup_layer)
    safe_area = SafeArea.new()
    safe_area.base_margin = Vector4(28.0, 22.0, 28.0, 22.0)
    safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_layer.add_child(safe_area)
    hud_root = Control.new()
    hud_root.name = "HudRoot"
    hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    safe_area.add_child(hud_root)
    # ---------- Thẻ nhân vật: khung gỗ + lõi giấy da (phong cách khớp KayKit) ----------
    var status_bg := Panel.new()
    status_bg.name = "PlayerStatusBg"
    status_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status_bg.add_theme_stylebox_override("panel", CozyTheme.wood_panel(14))
    _set_hud_rect(status_bg, 0.0, 0.0, 0.0, 0.0, 6.0, 4.0, 600.0, 196.0)
    hud_root.add_child(status_bg)
    var top := Control.new()
    top.name = "PlayerStatus"
    top.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _set_hud_rect(top, 0.0, 0.0, 0.0, 0.0, 6.0, 4.0, 600.0, 196.0)
    hud_root.add_child(top)
    var inset := Panel.new()
    inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
    inset.add_theme_stylebox_override("panel", CozyTheme.inset_panel(true, 12))
    inset.position = Vector2(150.0, 16.0)
    inset.size = Vector2(430.0, 164.0)
    top.add_child(inset)
    # Chân dung: chính model Rogue_Hooded (SubViewport) trong khung tròn gỗ
    var frame := TextureRect.new()
    frame.texture = CozyTheme.tex("buttonRound_beige")
    frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.position = Vector2(12.0, 26.0)
    frame.size = Vector2(132.0, 142.0)
    top.add_child(frame)
    top.add_child(_make_portrait(Vector2(24.0, 36.0), Vector2(108.0, 108.0)))
    var badge := TextureRect.new()
    badge.texture = CozyTheme.tex("buttonRound_brown")
    badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.position = Vector2(100.0, 120.0)
    badge.size = Vector2(54.0, 58.0)
    top.add_child(badge)
    level_label = CozyTheme.label_style(Label.new(), 30, CozyTheme.CREAM, true, 7)
    level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    level_label.position = Vector2(0.0, 2.0)
    level_label.size = Vector2(54.0, 50.0)
    badge.add_child(level_label)
    name_label = CozyTheme.label_style(Label.new(), 32, CozyTheme.WOOD_DARK, true, 0)
    name_label.clip_text = true
    name_label.position = Vector2(16.0, 0.0)
    name_label.size = Vector2(400.0, 44.0)
    inset.add_child(name_label)
    health_bar = _cozy_bar("red", Vector2(16.0, 46.0), Vector2(398.0, 32.0))
    inset.add_child(health_bar)
    health_value_label = CozyTheme.label_style(Label.new(), 20, CozyTheme.CREAM, false, 6)
    health_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    health_value_label.size = Vector2(398.0, 32.0)
    health_bar.add_child(health_value_label)
    energy_bar = _cozy_bar("blue", Vector2(16.0, 84.0), Vector2(398.0, 26.0))
    inset.add_child(energy_bar)
    energy_value_label = CozyTheme.label_style(Label.new(), 17, CozyTheme.CREAM, false, 5)
    energy_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    energy_value_label.size = Vector2(398.0, 26.0)
    energy_bar.add_child(energy_value_label)
    exp_bar = _cozy_bar("yellow", Vector2(16.0, 114.0), Vector2(398.0, 14.0))
    inset.add_child(exp_bar)
    realm_label = CozyTheme.label_style(Label.new(), 21, CozyTheme.AMBER, true, 3)
    realm_label.position = Vector2(16.0, 128.0)
    realm_label.size = Vector2(280.0, 30.0)
    inset.add_child(realm_label)
    breakthrough_button = Button.new()
    breakthrough_button.text = "Thăng hạng"
    breakthrough_button.custom_minimum_size = Vector2(112.0, 34.0)
    breakthrough_button.position = Vector2(302.0, 124.0)
    breakthrough_button.theme_type_variation = &"PrimaryButton"
    breakthrough_button.pressed.connect(_on_breakthrough_pressed)
    inset.add_child(breakthrough_button)
    status_row = HBoxContainer.new()
    status_row.name = "PlayerStatusIcons"
    status_row.position = Vector2(320.0, 8.0)
    status_row.size = Vector2(240.0, 30.0)
    status_row.add_theme_constant_override("separation", 6)
    status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    inset.add_child(status_row)
    _cold_chip = CozyTheme.label_style(Label.new(), 18, Color("#B9E8FF"), true, 5)
    _cold_chip.name = "ColdStatus"
    _cold_chip.position = Vector2(274.0, 0.0)
    _cold_chip.size = Vector2(116.0, 32.0)
    _cold_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _cold_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _cold_chip.hide()
    health_bar.add_child(_cold_chip)
    _cold_hint = CozyTheme.label_style(Label.new(), 24, CozyTheme.CREAM, true, 6)
    _cold_hint.name = "ColdHint"
    _cold_hint.text = "Gió lạnh trên núi · Đứng gần lửa trại hoặc uống Thuốc Giữ Ấm"
    _cold_hint.position = Vector2(560.0, 120.0)
    _cold_hint.size = Vector2(744.0, 36.0)
    _cold_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _cold_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _cold_hint.hide()
    hud_root.add_child(_cold_hint)

    # ---------- Nhiệm vụ: tấm giấy da ----------
    quest_panel = PanelContainer.new()
    quest_panel.name = "QuestTracker"
    quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    quest_panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(20))
    _set_hud_rect(quest_panel, 0.0, 0.0, 0.0, 0.0, 28.0, 226.0, 418.0, 394.0)
    hud_root.add_child(quest_panel)
    var quest_stack := VBoxContainer.new()
    quest_stack.add_theme_constant_override("separation", 4)
    quest_panel.add_child(quest_stack)
    var quest_head := HBoxContainer.new()
    quest_head.add_theme_constant_override("separation", 10)
    quest_stack.add_child(quest_head)
    quest_head.add_child(_hud_icon("ui_quest", 34, CozyTheme.WOOD))
    quest_head.add_child(CozyTheme.label_style(_label_text("NHIỆM VỤ"), 26, CozyTheme.WOOD, true, 0))
    var quest_spacer := Control.new()
    quest_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quest_head.add_child(quest_spacer)
    var quest_toggle := Button.new()
    quest_toggle.text = "−"
    quest_toggle.theme_type_variation = &"GhostButton"
    quest_toggle.custom_minimum_size = Vector2(52, 44)
    quest_toggle.pressed.connect(_toggle_quest_panel)
    quest_head.add_child(quest_toggle)
    quest_label = CozyTheme.label_style(Label.new(), 24, CozyTheme.INK, false, 0)
    quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    quest_stack.add_child(quest_label)
    quest_progress = ProgressBar.new()
    quest_progress.max_value = 3.0
    quest_progress.show_percentage = false
    quest_progress.custom_minimum_size = Vector2(340.0, 16.0)
    quest_progress.add_theme_stylebox_override("fill", CozyTheme.bar_box("green"))
    quest_progress.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    quest_stack.add_child(quest_progress)
    side_quest_box = VBoxContainer.new()
    side_quest_box.name = "SideQuests"
    side_quest_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    side_quest_box.add_theme_constant_override("separation", 6)
    side_quest_box.hide()
    quest_stack.add_child(side_quest_box)
    side_quest_box.add_child(CozyTheme.label_style(_label_text("NHIỆM VỤ PHỤ"), 21, CozyTheme.WOOD, true, 0))
    for index in SIDE_QUEST_ROWS:
        var side_label := CozyTheme.label_style(Label.new(), 21, CozyTheme.INK, false, 0)
        side_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        side_quest_box.add_child(side_label)
        side_quest_labels.append(side_label)
    side_quest_more = CozyTheme.label_style(Label.new(), 19, CozyTheme.WOOD, false, 0)
    side_quest_box.add_child(side_quest_more)
    event_label = CozyTheme.label_style(Label.new(), 20, CozyTheme.WOOD, true, 0)
    event_label.name = "EventLabel"
    event_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    event_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    event_label.hide()
    quest_stack.add_child(event_label)
    # Container chỉ tự nở, không tự co: bớt dòng thì kéo tấm giấy về vừa nội dung.
    quest_panel.custom_minimum_size.y = 168.0
    quest_panel.minimum_size_changed.connect(func() -> void: quest_panel.set_deferred("size", Vector2(quest_panel.size.x, 0.0)))

    # ---------- Minimap la bàn gỗ ----------
    minimap = PrototypeMinimap.new()
    minimap.name = "Minimap"
    _set_hud_rect(minimap, 1.0, 0.0, 1.0, 0.0, -262.0, 18.0, -30.0, 250.0)
    hud_root.add_child(minimap)
    var north := TextureRect.new()
    north.texture = CozyTheme.tex("buttonRound_brown")
    north.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    north.mouse_filter = Control.MOUSE_FILTER_IGNORE
    north.position = Vector2(96.0, -6.0)
    north.size = Vector2(40.0, 44.0)
    minimap.add_child(north)
    var north_l := CozyTheme.label_style(_label_text("B"), 22, CozyTheme.CREAM, true, 5)
    north_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    north_l.size = Vector2(40.0, 40.0)
    north.add_child(north_l)

    # ---------- Nút menu vuông gỗ ----------
    var menu_data: Array = [["Bản đồ", "map", "ui_quest"], ["Túi đồ", "bag", "ui_bag"], ["Nhật ký", "quest", "ui_quest"], ["Menu", "gear", "ui_gear"]]
    for idx in menu_data.size():
        var data: Array = menu_data[idx]
        var b := Button.new()
        b.name = str(data[1]).capitalize()
        b.text = ""
        b.theme_type_variation = &"IconButton"
        var button_right: float = -30.0 - float(idx) * 82.0
        var button_left: float = button_right - 74.0
        _set_hud_rect(b, 1.0, 0.0, 1.0, 0.0, button_left, 260.0, button_right, 342.0)
        var ic := _hud_icon(data[2], 38, CozyTheme.CREAM)
        ic.position = Vector2(18.0, 8.0)
        ic.size = Vector2(38.0, 38.0)
        b.add_child(ic)
        var icon_size: int = 15
        while icon_size > 10 and CozyTheme.font(false, 700).get_string_size(Loc.t(str(data[0])), HORIZONTAL_ALIGNMENT_LEFT, -1, icon_size).x > 70.0:
            icon_size -= 1
        var icon_text := CozyTheme.label_style(_label_text(data[0]), icon_size, CozyTheme.CREAM, false, 5)
        icon_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        icon_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
        icon_text.position = Vector2(-6.0, 46.0)
        icon_text.size = Vector2(86.0, 24.0)
        b.add_child(icon_text)
        hud_root.add_child(b)
        if data[0] == "Bản đồ":
            b.pressed.connect(_open_world_map)
        elif data[0] == "Túi đồ":
            b.pressed.connect(_open_inventory)
            # Chấm đỏ khi còn điểm nội tại / điểm kỹ năng chưa cộng.
            bag_badge = Panel.new()
            var dot := StyleBoxFlat.new()
            dot.bg_color = CozyTheme.BAD
            dot.border_color = CozyTheme.CREAM
            dot.set_border_width_all(3)
            dot.set_corner_radius_all(12)
            bag_badge.add_theme_stylebox_override("panel", dot)
            bag_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
            bag_badge.position = Vector2(56.0, -8.0)
            bag_badge.size = Vector2(24.0, 24.0)
            bag_badge.visible = false
            b.add_child(bag_badge)
        elif data[0] == "Nhật ký":
            b.pressed.connect(_open_journal)
        elif data[0] == "Menu":
            b.pressed.connect(_open_menu)
    # Chìa khoá đang giữ: một thẻ nền tối bám mép phải, dưới hàng nút menu (ẩn khi không có chìa).
    key_chip = PanelContainer.new()
    key_chip.name = "KeyChip"
    key_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var chip_style := StyleBoxFlat.new()
    chip_style.bg_color = Color(0.16, 0.11, 0.07, 0.72)
    chip_style.set_corner_radius_all(18)
    chip_style.content_margin_left = 12.0
    chip_style.content_margin_right = 16.0
    chip_style.content_margin_top = 4.0
    chip_style.content_margin_bottom = 4.0
    key_chip.add_theme_stylebox_override("panel", chip_style)
    _set_hud_rect(key_chip, 1.0, 0.0, 1.0, 0.0, -30.0, 352.0, -30.0, 352.0)
    key_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    key_chip.visible = false
    hud_root.add_child(key_chip)
    key_row = HBoxContainer.new()
    key_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    key_row.add_theme_constant_override("separation", 8)
    key_chip.add_child(key_row)
    npc_prompt = Button.new()
    npc_prompt.name = "NpcPrompt"
    npc_prompt.text = "Nói chuyện"
    npc_prompt.theme_type_variation = &"PrimaryButton"
    _set_hud_rect(npc_prompt, 0.5, 1.0, 0.5, 1.0, -120.0, -132.0, 120.0, -56.0)
    npc_prompt.pressed.connect(_interact)
    hud_root.add_child(npc_prompt)
    joystick = PrototypeVirtualJoystick.new()
    joystick.name = "Joystick"
    _set_hud_rect(joystick, 0.0, 1.0, 0.0, 1.0, 56.0, -232.0, 276.0, -12.0)
    hud_root.add_child(joystick)
    joystick.vector_changed.connect(player.set_move_input)
    var actions := Control.new()
    actions.name = "ActionCluster"
    _set_hud_rect(actions, 1.0, 1.0, 1.0, 1.0, -560.0, -430.0, -30.0, -30.0)
    hud_root.add_child(actions)
    var attack := _add_action_button(actions, "ĐÁNH", "attack", func(): pass, true)
    attack.button_down.connect(player.begin_attack)
    attack.button_up.connect(player.release_attack)
    var attack_center := Vector2(450.0, 308.0)
    attack.position = attack_center - attack.size * 0.5
    var dodge := _add_action_button(actions, "NÉ", "dodge", _press_dodge, false)
    dodge.position = _arc_button_position(attack_center, 180.0, 252.0, dodge.size)
    var skill_one := _add_action_button(actions, "KN1", "skill_one", func(): player.skill(0), false)
    skill_one.position = _arc_button_position(attack_center, 208.0, 252.0, skill_one.size)
    var skill_two := _add_action_button(actions, "KN2", "skill_two", func(): player.skill(1), false)
    skill_two.position = _arc_button_position(attack_center, 239.0, 252.0, skill_two.size)
    var ultimate := _add_action_button(actions, "ULTI", "ultimate", player.ultimate, false)
    ultimate.position = _arc_button_position(attack_center, 270.0, 252.0, ultimate.size)
    var fire_seal := _add_action_button(actions, "ẤN LỬA", "fire_seal", func(): player.activate_mystic_skill("fire_seal"), false)
    fire_seal.position = Vector2(418.0, -150.0)
    fire_seal.visible = player.can_use_mystic("fire_seal")
    var mount_button := _add_action_button(actions, "CƯỠI", "mount", func(): player.activate_mystic_skill("taming"), false)
    mount_button.position = Vector2(286.0, -150.0)
    mount_button.visible = player.can_use_mystic("taming")
    var health_potion: Button = _add_action_button(actions, "Bình HP", "potion_health", _press_potion.bind("health"), false)
    health_potion.position = Vector2(-4.0, 150.0)
    health_potion.tooltip_text = "Bình HP (Q / LB)"
    var mana_potion: Button = _add_action_button(actions, "Bình Mana", "potion_mana", _press_potion.bind("mana"), false)
    mana_potion.position = Vector2(-4.0, 288.0)
    mana_potion.tooltip_text = "Bình Mana (F / RB)"
    combat_label = Label.new()
    combat_label.name = "CombatLabel"
    _set_hud_rect(combat_label, 0.5, 0.0, 0.5, 0.0, -260.0, 30.0, 260.0, 100.0)
    combat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    CozyTheme.label_style(combat_label, 34, CozyTheme.CREAM, true, 9)
    hud_root.add_child(combat_label)

func _press_potion(slot: String) -> void:
    if player == null or hud_root == null or not hud_root.visible or popup_layer.get_child_count() > 0:
        return
    var message: String = player.use_quick_potion(slot)
    if not message.is_empty():
        _show_combat_text(message)

func _add_action_button(parent: Control, caption: String, action_name: String, callback: Callable, large: bool) -> Button:
    var b: Button = PrototypeActionButton.new()
    b.name = action_name  # phải gán trước setup(): setup() chọn icon theo name
    b.setup(caption, callback, large)
    b.size = Vector2(180, 180) if large else Vector2(110, 110)
    parent.add_child(b)
    action_buttons[action_name] = b
    return b

func _arc_button_position(center: Vector2, degrees: float, radius: float, button_size: Vector2) -> Vector2:
    var radians := deg_to_rad(degrees)
    return center + Vector2(cos(radians), sin(radians)) * radius - button_size * 0.5

func _set_hud_rect(control: Control, anchor_left: float, anchor_top: float, anchor_right: float, anchor_bottom: float, offset_left: float, offset_top: float, offset_right: float, offset_bottom: float) -> void:
    control.anchor_left = anchor_left
    control.anchor_top = anchor_top
    control.anchor_right = anchor_right
    control.anchor_bottom = anchor_bottom
    control.offset_left = offset_left
    control.offset_top = offset_top
    control.offset_right = offset_right
    control.offset_bottom = offset_bottom
    control.grow_horizontal = Control.GROW_DIRECTION_BEGIN if anchor_left == anchor_right and anchor_left > 0.5 else Control.GROW_DIRECTION_END
    control.grow_vertical = Control.GROW_DIRECTION_BEGIN if anchor_top == anchor_bottom and anchor_top > 0.5 else Control.GROW_DIRECTION_END

## HUD trải theo vùng nhìn thật (stretch "expand": màn dài hơn 16:9 thì rộng hơn 1920) trừ lề an toàn —
## không ép khung 1920×1080, nếu không nút neo mép phải sẽ dồn vào giữa trên iPhone/Android màn dài.
func _fit_hud_to_viewport() -> void:
    if safe_area == null or hud_root == null:
        return
    safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    safe_area._apply()

func debug_hud_rects() -> Dictionary:
    var result: Dictionary = {}
    # Vùng nhìn thật (stretch "expand": màn dài hơn 16:9 thì rộng hơn 1920).
    var viewport_rect := get_viewport().get_visible_rect()
    print("[hud_rect] viewport ", viewport_rect)
    var controls: Array[Control] = [hud_root, health_bar, energy_bar, quest_label]
    for child in hud_root.get_children():
        if child is Control:
            controls.append(child as Control)
    for control in controls:
        if is_instance_valid(control):
            var rect := control.get_global_rect()
            var inside: bool = viewport_rect.encloses(rect)
            result[control.name] = inside
            print("[hud_rect] %s %s inside=%s" % [control.name, rect, inside])
    for action_name in action_buttons:
        var action_control: Control = action_buttons[action_name]
        var action_rect := action_control.get_global_rect()
        var action_inside: bool = viewport_rect.encloses(action_rect)
        result[action_name] = action_inside
        print("[hud_rect] %s %s inside=%s" % [action_name, action_rect, action_inside])
    var all_inside: bool = true
    for value in result.values():
        all_inside = all_inside and bool(value)
    print("[hud_rect] all_inside=%s" % all_inside)
    return result

func _bar_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = 8
    style.corner_radius_top_right = 8
    style.corner_radius_bottom_left = 8
    style.corner_radius_bottom_right = 8
    return style

func _press_dodge() -> void:
    player.dodge()

func _toggle_quest_panel() -> void:
    quest_expanded = not quest_expanded
    if quest_progress != null:
        quest_progress.visible = quest_expanded
    _update_side_quest_hud()
    if quest_panel != null:
        quest_panel.custom_minimum_size.y = 168.0 if quest_expanded else 74.0

func _open_world_map() -> void:
    if world_map != null:
        return
    var positions: Array[Vector3] = []
    for enemy in enemies:
        if is_instance_valid(enemy) and not enemy.dead:
            positions.append(enemy.global_position)
    _set_hud_visible(false)
    var map_area := _current_map_area()
    _reveal_map_position()
    var areas: Array = [village_map, r1_map, r2_map, r3_map, r4_map, r5_map, r6_map, r7_map, r8_map, r9_map] + late.map_list() + [dungeon_map]
    areas = areas.filter(
        func(area: MapAreaScript) -> bool: return Release.region(area.region_id))
    world_map = WorldMapScript.open(popup_layer, map_area, player.global_position, _quest_target(), positions,
            player.rotation.y, areas)
    world_map.quest_npcs = quest_npc_marks
    world_map.closed.connect(_close_world_map)

func in_instance() -> bool:
    return in_dungeon or (instance_dungeon != null and instance_dungeon.active())

func _current_map_area() -> MapAreaScript:
    if in_dungeon:
        return dungeon_map
    if instance_dungeon != null and instance_dungeon.active():
        return instance_dungeon.map
    if r2_map.bounds.has_point(r2_map.local(player.global_position)):
        return r2_map
    if r3_map.bounds.has_point(r3_map.local(player.global_position)):
        return r3_map
    if r4_map.bounds.has_point(r4_map.local(player.global_position)):
        return r4_map
    if r5_map.bounds.has_point(r5_map.local(player.global_position)):
        return r5_map
    if r6_map.bounds.has_point(r6_map.local(player.global_position)) and player.global_position.y > R6Layout.BASE - 40.0:
        return r6_map
    if r7_map.bounds.has_point(r7_map.local(player.global_position)) and player.global_position.y > R7Layout.BASE - 40.0:
        return r7_map
    if r8_map.bounds.has_point(r8_map.local(player.global_position)):
        return r8_map
    if r9_map.bounds.has_point(r9_map.local(player.global_position)):
        return r9_map
    var late_map: RefCounted = late.map_at(player.global_position)
    if late_map != null:
        return late_map
    var p: Vector2 = Vector2(player.global_position.x, player.global_position.z)
    return r1_map if r1_map.bounds.has_point(p) else village_map

## Vùng chứa một điểm (cùng thứ tự với _current_map_area).
func _map_area_at(at: Vector3) -> MapAreaScript:
    for area: MapAreaScript in [r2_map, r3_map, r4_map, r5_map, r6_map, r7_map, r8_map, r9_map, r1_map] + late.map_list():
        if area != null and area.bounds.has_point(area.local(at)):
            return area
    return village_map

func _map_area_by_id(region_id: String) -> MapAreaScript:
    return village_map if region_id == "r0_village" else (r1_map if region_id == FOREST else _region_map(region_id))

## Các lối nối vùng: [vùng A, điểm ra ở A, vùng B, điểm tới ở B, chiều (2 = hai chiều, 1 = chỉ A → B)].
func _route_links() -> Array:
    var links: Array = [
        [village_map, "village_north", r1_map, "forest_entrance", 2],
        [village_map, "village_east", r2_map, "coast_entrance", 2],
        [r2_map, "coast_swamp_boat", r3_map, "swamp_landing", 2],
        [r3_map, "mushroom_gate", r8_map, "mushroom_gate", 2],
        [r8_map, "mushroom_pass", r4_map, "peak_west_gate", 2],
        [r4_map, "snow_gate", r9_map, "snow_gate", 2],
        [r9_map, "snow_ferryman", r5_map, "isles_dock", 1],
        [r5_map, "isles_ferry", r2_map, "coast_ferry", 1],
        [r5_map, "isles_star_gate", r6_map, "temple_gate", 2],
        [r6_map, "temple_dawn_gate", r7_map, "highland_gate", 2],
    ]
    if _isles_unlocked():
        links.append([r2_map, "coast_ferry", r5_map, "isles_ferry", 1])
    links.append_array(late.route_links())
    return links.filter(func(link: Array) -> bool:
        return Release.region(link[0].region_id) and Release.region(link[2].region_id))

## Mũi tên chỉ đường ngoài vùng hiện tại: tìm đường ngắn nhất qua các lối nối, trỏ về lối ra đầu tiên.
func _overworld_waypoint(area: MapAreaScript, at: Vector3) -> Vector3:
    if area.bounds.has_point(area.local(at)):
        return at
    var goal: MapAreaScript = _map_area_at(at)
    if goal == area:
        return at
    var first_exit: Dictionary = {area: ""}
    var queue: Array = [area]
    var links: Array = _route_links()
    while not queue.is_empty():
        var here: MapAreaScript = queue.pop_front()
        for link: Array in links:
            var steps: Array = [[link[0], link[1], link[2]]]
            if int(link[4]) == 2:
                steps.append([link[2], link[3], link[0]])
            for step: Array in steps:
                if step[0] != here or first_exit.has(step[2]):
                    continue
                first_exit[step[2]] = step[1] if here == area else first_exit[here]
                if step[2] == goal:
                    return world_data.poi_position(str(first_exit[goal]))
                queue.append(step[2])
    return at

## Khoá theo cấp: cấp tối thiểu = cấp thấp nhất của vùng − 2.
func _region_min_level(area: MapAreaScript) -> int:
    if area == null:
        return 1
    var range_values: Array = world_data.region_level_range(area.region_id)
    return 1 if range_values.is_empty() else maxi(1, int(range_values[0]) - 2)

func _can_enter_region(at: Vector3, notify: bool) -> bool:
    var area: MapAreaScript = _map_area_at(at)
    if not Release.region(area.region_id):
        if notify and _gate_message_cooldown <= 0.0:
            _gate_message_cooldown = 2.5
            _show_combat_text("Đường phía trước bị chặn kín, không thể đi tiếp.")
        return false
    var need: int = _region_min_level(area)
    if char_stats.level >= need:
        return true
    if notify and _gate_message_cooldown <= 0.0:
        _gate_message_cooldown = 2.5
        var range_values: Array = world_data.region_level_range(area.region_id)
        _show_combat_text(Loc.t("%s (cấp %d–%d): cần đạt cấp %d để vào") % [Loc.t(area.region_name),
            int(range_values[0]), int(range_values[1]), need])
    return false

## Đi bộ qua ranh giới vào vùng quá cấp → đẩy lại chỗ cũ. Dịch chuyển (thuyền, điểm lưu, tải game) không bị chặn ở đây.
func _update_region_gate(delta: float) -> void:
    _gate_message_cooldown = maxf(0.0, _gate_message_cooldown - delta)
    if in_instance() or player == null:
        return
    var at: Vector3 = player.global_position
    if not _gate_safe_position.is_finite() or _horizontal_distance(at, _gate_safe_position) > 8.0:
        _gate_safe_position = at
        return
    if _map_area_at(at) == _map_area_at(_gate_safe_position) or _can_enter_region(at, true):
        _gate_safe_position = at
        return
    var back: Vector3 = _gate_safe_position - at
    back.y = 0.0
    player.global_position = _gate_safe_position + back.normalized() * 0.6
    player.velocity = Vector3.ZERO

func _close_world_map() -> void:
    if is_instance_valid(world_map):
        world_map.queue_free()
    world_map = null
    _set_hud_visible(true)

func _reveal_map_position() -> void:
    var map_area := _current_map_area()
    if map_area.reveal(player.global_position):
        _queue_save()


func _open_character_select_start() -> void:
    if not SaveSystem.enabled or popup_layer == null:
        return
    _set_hud_visible(false)
    get_tree().paused = true
    var select: CharacterSelect = CharacterSelect.open(popup_layer, selected_character_id)
    select.confirmed.connect(func(id: String):
        var entry := NameEntry.open(popup_layer, str(CharacterDB.get_def(id).get("name", "")))
        entry.confirmed.connect(func(player_name: String) -> void:
            var router := get_node_or_null("/root/Router")
            if router != null:
                router.params = {"character_id": id, "player_name": player_name}
            get_tree().paused = false
            get_tree().reload_current_scene())
    )

func _on_player_health(current: float, maximum: float) -> void:
    if OS.has_feature("mobile") and vibration_enabled and previous_health >= 0.0 and current < previous_health:
        Input.vibrate_handheld(45)
    previous_health = current
    if health_bar != null:
        health_bar.max_value = maximum
        health_bar.value = current
    if health_value_label != null:
        health_value_label.text = "%d / %d" % [int(current), int(maximum)]

func _on_player_energy(current: float, maximum: float) -> void:
    if energy_bar != null:
        energy_bar.max_value = maximum
        energy_bar.value = current
    if energy_value_label != null:
        energy_value_label.text = "%d / %d" % [int(current), int(maximum)]

func _update_peak_cold(delta: float, in_peak: bool) -> void:
    var at: Vector3 = player.global_position
    var above_threshold: bool = at.y > R4Layout.SNOW_LINE - 3.0
    var near_fire: bool = in_peak and _r4_root != null and r4_root.is_warm(at)
    player.update_peak_cold(delta, in_peak, above_threshold, near_fire)
    if _cold_chip == null:
        return
    _cold_chip.visible = player.cold_stacks > 0
    if not _cold_chip.visible:
        return
    _cold_chip.text = "❄ Lạnh x%d" % player.cold_stacks
    if not _cold_hint_shown:
        _cold_hint_shown = true
        _cold_hint.show()
        get_tree().create_timer(5.0).timeout.connect(_cold_hint.hide)


func _on_player_statuses(statuses: Array[String]) -> void:
    if status_row == null:
        return
    for child: Node in status_row.get_children():
        child.queue_free()
    var icons: Dictionary = {"burn": "skill_attack", "slow": "ui_skills", "poison": "passive_shadow", "stun": "stat_armor"}
    for status: String in statuses:
        var icon := _hud_icon(str(icons.get(status, "ui_skills")), 24,
            Elements.color({"burn": "fire", "slow": "water", "poison": "wood", "stun": "earth"}.get(status, "none")))
        icon.custom_minimum_size = Vector2(24.0, 24.0)
        status_row.add_child(icon)

func _on_player_action(action_name: String) -> void:
    _play_action_sound(action_name)
    match action_name:
        "attack_1", "attack_2", "attack_3", "attack_4", "attack_5":
            SkillVFX.basic_attack(self, player, player_visual, char_stats.character_id, player.attack_target, player.combo_step)
        "dodge":
            var tint: Color = char_stats.character_def()["accent"]
            var yaw := atan2(-player.dash_direction.x, -player.dash_direction.z)
            SkillVFX.dodge_flash(self, player.global_position, tint, yaw)
            SkillVFX.afterimages(self, player, player_visual, tint)
        "skill_1", "skill_2", "ultimate":
            var button: String = {"skill_1": "skill_one", "skill_2": "skill_two", "ultimate": "ultimate"}[action_name]
            var id := player.skill_id_for_button(button)
            var martial_profile: Dictionary = player.martial_profile_for_button(button)
            if not martial_profile.is_empty():
                _show_combat_text(str(martial_profile.get("name_vi", char_stats.skill_definition(id).get("name", "Kỹ năng"))))
                if action_name == "ultimate":
                    _show_ultimate_banner(str(martial_profile.get("name_vi", char_stats.skill_definition(id).get("name", "Tối thượng"))))
                return
            var definition := char_stats.skill_definition(id)
            var reach := float(definition.get("range", 3.0))
            var target := _nearest_enemy() as Node3D
            var at := player.global_position - player.global_basis.z * reach
            if target != null and player.global_position.distance_to(target.global_position) < reach:
                at = target.global_position
            SkillVFX.class_skill(self, player, id, at, player_visual)
            if action_name == "ultimate":
                _show_ultimate_banner(str(definition.get("name", "Tối thượng")))
    if combat_label == null:
        return
    var labels: Dictionary = {
        "attack_1": "Đòn đánh 1",
        "attack_2": "Đòn đánh 2",
        "attack_3": "Đòn đánh 3",
        "dodge": "Lướt né",
        "skill_1": "Kỹ năng 1",
        "skill_2": "Kỹ năng 2",
        "ultimate": "Tối thượng"
    }
    var text := str(labels.get(action_name, action_name))
    if action_name in ["skill_1", "skill_2", "ultimate"]:
        var btn: String = {"skill_1": "skill_one", "skill_2": "skill_two", "ultimate": "ultimate"}[action_name]
        text = str(char_stats.skill_definition(player.skill_id_for_button(btn)).get("name", text))
    _show_combat_text(text)

func _show_combat_text(text: String) -> void:
    combat_label.text = text
    var tween: Tween = create_tween()
    tween.tween_interval(0.7)
    tween.tween_callback(func(): combat_label.text = "")

func _show_ultimate_banner(caption: String) -> void:
    if hud_root == null or not hud_root.visible:
        return
    var shade := ColorRect.new()
    shade.color = Color(0.08, 0.03, 0.18, 0.0)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    # Phủ cả màn hình kể cả hai bên tai thỏ, nằm dưới HUD.
    hud_layer.add_child(shade)
    hud_layer.move_child(shade, 0)
    var title := Label.new()
    title.text = caption.to_upper()
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.name = "UltimateTitle"
    title.size = Vector2(900.0, 100.0)
    var center_x: float = (hud_root.size.x - title.size.x) * 0.5
    title.position = Vector2(center_x - 160.0, hud_root.size.y * 0.22)
    CozyTheme.label_style(title, 48, Color("#E7D6FF"), true, 12)
    title.modulate.a = 0.0
    hud_root.add_child(title)
    var tw := create_tween().set_parallel()
    tw.tween_property(shade, "color:a", 0.32, 0.12)
    tw.tween_property(title, "modulate:a", 1.0, 0.16)
    tw.tween_property(title, "position:x", center_x, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
    tw.chain().tween_interval(0.55)
    tw.chain().tween_property(shade, "color:a", 0.0, 0.25)
    tw.parallel().tween_property(title, "modulate:a", 0.0, 0.25)
    tw.chain().tween_callback(func():
        shade.queue_free()
        title.queue_free()
    )

func _on_enemy_defeated(enemy: PrototypeEnemy) -> void:
    if enemy == _trial_enemy:
        _finish_breakthrough_trial.call_deferred(true)
        return
    _record_bestiary(enemy)
    _season_on_enemy_defeated(enemy)  # Season pass C2: kill / boss_kill
    Sfx.at(&"enemy_death", enemy.global_position)
    if enemy.rank == "boss":
        Sfx.stinger(&"victory")
        if enemy.archetype_id in ["peak_star_keeper", "isles_kraken", "temple_twin_gods", "highland_ancient_dragon"]:
            _remove_boss_minions(enemy)
        else:
            Sfx.area(&"dungeon")
    SkillVFXScript.enemy_death(self, enemy.global_position, enemy.rank == "boss")
    if enemy_health_bars.has(enemy):
        var bar: ProgressBar = enemy_health_bars[enemy]
        enemy_health_bars.erase(enemy)
        if is_instance_valid(bar):
            bar.queue_free()
    if enemy.has_meta("ftue_opening") and ftue != null:
        ftue.on_opening_enemy_defeated(enemy)
        return
    if enemy.has_meta("instance_enemy") or enemy.has_meta("instance_boss"):
        instance_dungeon.on_enemy_defeated(enemy)
        return
    # Chỉ trùm Hầm Hải Đăng; boss vùng khác cũng có spawn_index < 0 nên không dùng điều kiện đó.
    if enemy.has_meta("lighthouse_boss"):
        _drop_regional_gear(enemy.global_position, FOREST, false, true)
        _drop_enemy_fragments(enemy, "dungeon_lighthouse", "aether_boss_fragments")
        _pending_boss_weapon = WeaponLoot.choose("dungeon_lighthouse", char_stats.character_id, false, true)
        _place_boss_weapon(enemy.global_position)
        _treasure_reward("aether_boss", enemy.global_position, 108, "gem_light", true)
        _treasure_reward("aether_boss_scroll", enemy.global_position + Vector3.RIGHT * 0.8, 0, "scroll_skill")
        _finish_dungeon(enemy)
        return
    if enemy.has_meta("boss_guard"):
        enemies.erase(enemy)
        return
    if bool(enemy.get_meta("dungeon_enemy", false)):
        _roll_regional_loot(enemy, "dungeon_lighthouse")
        _on_dungeon_enemy_defeated(enemy)
        return
    if enemy.has_meta("summoned_minion"):
        enemies.erase(enemy)
        return
    var loot_at: Vector3 = _enemy_loot_position(enemy)
    _spawn_loot(loot_at)
    var region: String = str(spawn_zones[enemy.spawn_index]["region"]) if enemy.spawn_index >= 0 else FOREST
    if randf() < 0.28:
        var food: Array[String] = ["food_apple_slice", "food_pear_slice", "food_orange_slice"]
        if region == COAST:
            food.append_array(["food_salmon", "food_salmon", "food_halibut"])
        _spawn_item_drop(loot_at + Vector3.LEFT * 0.65, str(food.pick_random()))
    if enemy.spawn_index >= 0:
        _roll_regional_loot(enemy, region)
    if randf() < 0.18:
        _spawn_item_drop(loot_at + Vector3(0.9, 0.0, 0.4), ["candle_skull", "armor_bone", "stone_heal", "jar_mana"].pick_random())
    var earned_exp: int = PetsDB.boosted("exp", Events.boost("exp", enemy.experience_for(char_stats.level)))
    var gained := char_stats.add_exp(earned_exp)
    _show_combat_text("+%d EXP" % earned_exp)
    if gained == 0:
        _update_progress_hud()
    var idx := enemy.spawn_index
    if enemy.archetype_id in ["swamp_root_mother", "mushroom_queen", "snow_yeti_king", "peak_star_keeper", "isles_kraken", "temple_twin_gods", "highland_ancient_dragon"] or late.is_boss(enemy):
        quest_manager.record_boss_defeat(enemy.archetype_id)
    if enemy.archetype_id == "temple_twin_gods":
        var beam_start: Vector3 = loot_at + Vector3.UP
        BinbunFX.beam(self, beam_start, beam_start + Vector3(12.0, 33.0, 0.0),
            [Color("#fff1a6"), Color("#ffc75c"), Color("#a6cfff")], 0.55, 2.8)
    enemies.erase(enemy)
    _spawn_alive.erase(idx)
    if region == HIGHLAND:
        _sync_sleeping_dragon()
    if bool(spawn_zones[idx].get("unique", false)):
        _coast_claims[str(spawn_zones[idx].id)] = true
        _queue_save()
    else:
        _spawn_cooldowns[idx] = true
        get_tree().create_timer(15.0).timeout.connect(func():
            _spawn_cooldowns.erase(idx)
            _sync_overworld_spawns())
    overworld_kills += 1
    var tags: Array[String] = []
    tags.assign(spawn_zones[idx].get("quest_tags", []))
    quest_manager.record_kill(enemy.archetype_id, tags)
    _sync_graveyard_trace()

func _sync_graveyard_trace() -> void:
    if quest_manager.get_status("ch1_graveyard") == QuestManager.ACTIVE and quest_manager.objective_progress("ch1_graveyard", 1) >= 3 and quest_manager.objective_progress("ch1_graveyard", 2) == 0 and not is_instance_valid(graveyard_trace):
        graveyard_trace = _spawn_item_drop(world_data.poi_position("graveyard_trace"), "aether_trace")

## Tỉ lệ quặng: sắt 50%, đồng 30%, bạc 15%, vàng 5%.
const ORE_WEIGHTS := [["ore_iron", 50], ["ore_copper", 30], ["ore_silver", 15], ["ore_gold", 5]]

func _spawn_loot(at: Vector3) -> void:
    var coin_amount: int = randi_range(3, 18)
    if randi() % 100 < 72:
        _spawn_coin_drop(at + Vector3(0.25, 0.0, 0.12), coin_amount)
    var roll := randi() % 100
    var pick := "ore_iron"
    for w in ORE_WEIGHTS:
        roll -= int(w[1])
        if roll < 0:
            pick = w[0]
            break
    _spawn_item_drop(at, pick)

func _roll_regional_loot(enemy: PrototypeEnemy, region: String) -> void:
    if not region in [FOREST, COAST, SWAMP, PEAK, ISLES, SANCTUARY, HIGHLAND, MUSHROOM, SNOWFIELD, "dungeon_lighthouse"] and not late.has(region):
        region = "r1_forest"
    var elite: bool = enemy.rank in ["elite", "champion"]
    var at: Vector3 = _enemy_loot_position(enemy)
    _drop_regional_gear(at, region, elite, enemy.rank == "boss")
    _drop_enemy_fragments(enemy, region)
    if region == SWAMP and (enemy.rank == "boss" or (elite and randf() < 0.25)):
        if not char_stats.known_recipes.has("book_alchemy_2") and char_stats.count_of("book_alchemy_2") == 0 and not _pending_treasure.has("swamp_alchemy_book_item"):
            _treasure_reward("swamp_alchemy_book", at + Vector3.FORWARD, 0, "book_alchemy_2")
    var peak_boss: bool = region == PEAK and enemy.rank == "boss"
    var isles_boss: bool = region == ISLES and enemy.rank == "boss"
    var temple_boss: bool = region == SANCTUARY and enemy.rank == "boss"
    var highland_boss: bool = (region == HIGHLAND or late.has(region)) and enemy.rank == "boss"
    if highland_boss:
        _spawn_coin_drop(at + Vector3.RIGHT, randi_range(185, 225), true)
        _spawn_item_drop(at + Vector3(0.15, 0.0, 0.85), "aether_core")
    elif temple_boss:
        _spawn_coin_drop(at + Vector3.RIGHT, randi_range(150, 185), true)
        _spawn_item_drop(at + Vector3(0.15, 0.0, 0.85), "aether_core")
    elif peak_boss or isles_boss:
        var gold: int = randi_range(120, 150) if isles_boss else randi_range(95, 125)
        _spawn_coin_drop(at + Vector3.RIGHT, gold, true)
        _spawn_item_drop(at + Vector3(0.15, 0.0, 0.85), "realm_crystal")
    if region == "dungeon_lighthouse":
        _spawn_coin_drop(at, randi_range(10, 27))
    if randf() < (0.34 if elite else 0.075):
        var extras: Array[String] = ["scroll_note", "scroll_map", "key_basic"]
        if elite:
            extras.append_array(["ring_silver", "scroll_skill"])
        _spawn_item_drop(at + Vector3(0.3, 0.0, -0.4), str(extras.pick_random()))
    if randf() < WeaponLoot.drop_chance(region, elite):
        _spawn_weapon_drop(at + Vector3(0.7, 0.0, 0.0), region, elite)
    var profile: Dictionary = WeaponLoot.region_profile(region)
    if not profile.is_empty() and randf() < (0.48 if elite else 0.22):
        var elements: Array = profile["elements"]
        var prefix: String = "gem_" if elite and randf() < 0.28 else "shard_"
        _spawn_item_drop(at + Vector3(-0.65, 0.0, 0.3), prefix + str(elements.pick_random()))
    # Vật phẩm thăng hạng: rơi đúng loại người chơi đang cần (trước rơi theo vùng nên ở Bờ Biển/Đầm Lầy
    # không có Mầm cho mốc 20/30). Đã chạm mốc mà còn thiếu thì rơi dày hơn để cốt truyện không bị chặn.
    var at_cap: bool = char_stats.level >= char_stats.realm_cap() and char_stats.count_of(char_stats.breakthrough_item()) < char_stats.breakthrough_cost()
    var token_chance: float = (0.5 if elite else 0.15) if at_cap else (0.22 if elite else 0.06)
    if not peak_boss and not isles_boss and not temple_boss and not highland_boss and randf() < token_chance:
        _spawn_item_drop(at + Vector3(0.15, 0.0, 0.55), char_stats.breakthrough_item())


func _enemy_loot_position(enemy: PrototypeEnemy) -> Vector3:
    if enemy.archetype_id == "isles_kraken":
        var beach: Vector2 = R5Layout.BOSS_BEACH
        return Vector3(beach.x, R5Layout.height(beach) + 0.22, beach.y - 2.0)
    var at: Vector3 = enemy.global_position
    if enemy.spawn_index >= 0 and enemy.spawn_index < spawn_zones.size() and spawn_zones[enemy.spawn_index].region == SANCTUARY:
        var ground: Vector2 = Vector2(at.x, at.z)
        if not R6Layout.walkable(ground):
            return _spawn_at(spawn_zones[enemy.spawn_index])
        at.y = R6Layout.height(ground) + 0.22
    if enemy.spawn_index >= 0 and enemy.spawn_index < spawn_zones.size() and spawn_zones[enemy.spawn_index].region == HIGHLAND:
        var ground: Vector2 = Vector2(at.x, at.z)
        if not R7Layout.walkable(ground):
            return _spawn_at(spawn_zones[enemy.spawn_index])
        at.y = R7Layout.height(ground) + 0.22
    return at


func _drop_enemy_fragments(enemy: PrototypeEnemy, region: String, durable_id: String = "") -> void:
    var bundle: Dictionary = FragmentDB.roll_enemy(region, enemy.rank, enemy.archetype_id, _fragment_rng)
    if bundle.is_empty():
        return
    var at: Vector3 = _enemy_loot_position(enemy) + Vector3(-0.4, 0.0, 0.6)
    if durable_id.is_empty():
        _spawn_item_drop(at, bundle["id"], {}, "", bundle["count"])
    else:
        _add_pending_treasure(durable_id, at, 0, bundle["id"], false, bundle["count"])


func _drop_chest_fragments(id: String, at: Vector3, region: String) -> void:
    if _fragment_rng.randf() >= 0.50:
        return
    var fragment_id: String = FragmentDB.pick(region, _fragment_rng)
    if not fragment_id.is_empty():
        _add_pending_treasure(id + "_fragments", at + Vector3(0.7, 0.0, 0.45), 0, fragment_id, false, 2)


func _drop_regional_gear(at: Vector3, region: String, elite: bool, boss: bool) -> void:
    var drops: Array[String] = SetDB.roll_loot(region, elite, boss, _regional_loot_rng)
    if boss and (region == HIGHLAND or late.has(region)):
        var shards: int = drops.count("aether_shard")
        if shards > 0:
            _spawn_item_drop(at + Vector3(0.65, 0.0, -0.6), "aether_shard", {}, "", shards)
            drops = drops.filter(func(id: String) -> bool: return id != "aether_shard")
    for item_id: String in drops:
        var offset := Vector3(0.65, 0.0, -0.6) if item_id == "aether_shard" else Vector3(-0.7, 0.0, -0.6)
        _spawn_item_drop(at + offset, item_id)


func _spawn_weapon_drop(at: Vector3, region: String, elite: bool) -> void:
    var drop: Dictionary = WeaponLoot.choose(region, char_stats.character_id, elite)
    _drop_forged_weapon(at, drop)


func _drop_forged_weapon(at: Vector3, drop: Dictionary) -> Node3D:
    return _spawn_item_drop(at, str(drop["item_id"]), {"material": drop["material"], "weapon_element": drop["element"]})


func _place_boss_weapon(at: Vector3) -> void:
    if _pending_boss_weapon.is_empty():
        return
    if is_instance_valid(_boss_weapon_node):
        loot_nodes.erase(_boss_weapon_node)
        _boss_weapon_node.queue_free()
    _boss_weapon_node = _drop_forged_weapon(at, _pending_boss_weapon)



func _spawn_coin_drop(at: Vector3, amount: int, boss: bool = false, durable_id: String = "") -> Node3D:
    var mesh: Node3D = ItemModels.model(FoodTreasure.coin_model(amount, boss), 0.72 if boss else 0.42)
    mesh.set_meta("coin_value", amount)
    return _register_drop(mesh, at, durable_id)


func _spawn_item_drop(at: Vector3, item_id: String, modifiers: Dictionary = {}, durable_id: String = "", count: int = 1) -> Node3D:
    var item: ItemData = ItemDB.get_item(item_id)
    if item == null:
        return null
    var loot: Node3D
    if item.slot == "weapon" and not modifiers.is_empty():
        var entry: Dictionary = modifiers.duplicate()
        entry["item"] = item
        loot = WeaponForgeScript.build(WeaponForgeScript.for_entry(entry))
        loot.scale = Vector3.ONE * minf(0.75, 1.25 / float(loot.get_meta("blade_length", 1.0)))
    else:
        loot = ItemModels.model(item.model_path, 0.54 if item.category != "equipment" else 0.75, item.model_tint)
    loot.set_meta("weapon_modifiers", modifiers)
    loot.set_meta("item_id", item_id)
    loot.set_meta("item_count", count)
    if item_id == "aether_trace":
        loot.set_meta("quest_drop", true)
    return _register_drop(loot, at, durable_id)


func _register_drop(loot: Node3D, at: Vector3, durable_id: String) -> Node3D:
    if loot_nodes.size() >= LOOT_LIMIT:
        for previous: Node3D in loot_nodes:
            if not previous.has_meta("quest_drop") and previous != _boss_weapon_node and not previous.has_meta("durable_id"):
                _discard_drop(previous)
                break
    if loot_nodes.size() >= LOOT_LIMIT:
        loot.free()
        return null
    loot.position = at + Vector3.UP * 0.52
    loot.set_meta("drop_origin", loot.position)
    loot.set_meta("age", 0.0)
    if not durable_id.is_empty():
        loot.set_meta("durable_id", durable_id)
        _treasure_nodes[durable_id] = loot
    add_child(loot)
    loot_nodes.append(loot)
    return loot


func _discard_drop(loot: Node3D) -> void:
    loot_nodes.erase(loot)
    if loot.has_meta("durable_id"):
        _treasure_nodes.erase(str(loot.get_meta("durable_id")))
    loot.queue_free()


func _update_loot_pickup(delta: float = 0.0) -> void:
    var pull: float = pets.pull_radius() if pets != null else 3.6
    for loot: Node3D in loot_nodes.duplicate():
        if not is_instance_valid(loot):
            loot_nodes.erase(loot)
            continue
        var age: float = float(loot.get_meta("age", 0.0)) + delta
        var at: Vector3 = loot.get_meta("drop_origin")
        var distance: float = _horizontal_distance(loot.global_position, player.global_position)
        if age >= 60.0 and loot != _boss_weapon_node and not loot.has_meta("quest_drop"):
            if loot.has_meta("durable_id") and distance < 24.0:
                _collect_drop(loot)
            else:
                _discard_drop(loot)
            continue
        if distance <= 1.4 and absf(loot.global_position.y - player.global_position.y) < 3.5 and (age >= 0.32 or delta == 0.0):
            _collect_drop(loot)
            continue
        loot.set_meta("age", age)
        loot.rotate_y(1.65 * delta)
        if distance < pull and age > 0.32 and absf(loot.global_position.y - player.global_position.y) < 3.5:
            loot.global_position = loot.global_position.move_toward(player.global_position + Vector3.UP * 0.6, delta * 6.0)
        else:
            var bounce: float = 0.65 * sin(clampf(age / 0.38, 0.0, 1.0) * PI)
            loot.position.y = at.y + bounce + sin(age * 4.2) * 0.12


func _collect_drop(loot: Node3D) -> void:
    var at: Vector3 = loot.global_position
    var durable_id: String = str(loot.get_meta("durable_id", ""))
    if not durable_id.is_empty():
        _pending_treasure.erase(durable_id)
    if loot == _boss_weapon_node:
        _pending_boss_weapon.clear()
        _boss_weapon_node = null
    _discard_drop(loot)
    var coin_value: int = int(loot.get_meta("coin_value", 0))
    if coin_value > 0:
        coin_value = PetsDB.boosted("gold", Events.boost("gold", coin_value))
        char_stats.gold += coin_value
        char_stats.changed.emit()
        Sfx.at(&"coin_pickup", at)
        _show_combat_text("+%d vàng" % coin_value)
        return
    var item: ItemData = ItemDB.get_item(str(loot.get_meta("item_id", "")))
    if item == null:
        return
    var modifiers: Dictionary = loot.get_meta("weapon_modifiers", {})
    var count: int = int(loot.get_meta("item_count", 1))
    if modifiers.is_empty():
        char_stats.add_item(item, count)
    else:
        char_stats.add_weapon_drop(item, str(modifiers["material"]), str(modifiers["weapon_element"]))
    quest_manager.record_collect(item.id)
    if ftue != null:
        ftue.on_item_collected(item)
    Sfx.at(&"item_pickup", at)
    _show_combat_text("+%d %s" % [count, item.item_name])


func _treasure_reward(id: String, at: Vector3, gold: int, item_id: String, boss: bool = false) -> void:
    if gold > 0:
        _add_pending_treasure(id + "_coins", at + Vector3(0.43, 0.0, 0.14), gold, "", boss)
    if not item_id.is_empty():
        _add_pending_treasure(id + "_item", at + Vector3(-0.36, 0.0, 0.34), 0, item_id, false)


func _add_pending_treasure(id: String, at: Vector3, gold: int, item_id: String, boss: bool, count: int = 1) -> void:
    _pending_treasure[id] = {"at": [at.x, at.y, at.z], "gold": gold, "item": item_id, "boss": boss, "count": count}
    _place_pending_treasure(id, at)
    var drop: Node3D = _treasure_nodes.get(id)
    if is_instance_valid(drop):
        var end: Vector3 = drop.position
        drop.position.x -= 0.52 if gold > 0 else -0.45
        drop.position.z -= 0.47
        var jump: Tween = drop.create_tween().set_parallel()
        jump.tween_property(drop, "position:x", end.x, 0.31)
        jump.tween_property(drop, "position:z", end.z, 0.31)


func _place_pending_treasure(id: String, at: Vector3) -> void:
    var payload: Dictionary = _pending_treasure[id]
    if int(payload["gold"]) > 0:
        _spawn_coin_drop(at, int(payload["gold"]), bool(payload["boss"]), id)
    else:
        _spawn_item_drop(at, str(payload["item"]), {}, id, int(payload.get("count", 1)))


func _restore_treasure_near_player() -> void:
    for id: String in _pending_treasure:
        if _treasure_nodes.has(id) or loot_nodes.size() >= LOOT_LIMIT:
            continue
        var coords: Array = _pending_treasure[id].get("at", [])
        if coords.size() != 3:
            continue
        var at: Vector3 = Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
        if not in_dungeon and dungeon_cleared and dungeon_map.bounds.has_point(dungeon_map.local(at)):
            at = dungeon_gate_position + Vector3(0.8 if int(_pending_treasure[id]["gold"]) > 0 else -0.8, 0.65, 3.5)
        if at.distance_squared_to(player.global_position) <= 24.0 * 24.0:
            _place_pending_treasure(id, at)


func _on_damage_number(amount: int, world_position: Vector3, crit: bool, hit: Dictionary, pause_on_hit: bool = true) -> void:
    if hud_layer == null or camera_rig == null:
        return
    var at := world_position + Vector3.DOWN * 2.1
    var element := str(hit.get("element", "none"))
    if hit.get("shield_broken", false):
        Sfx.at(&"shield_break", world_position)
    elif not str(hit.get("reaction", "")).is_empty():
        Sfx.at(&"reaction", world_position)
    Sfx.at(&"crit" if crit else &"hit_flesh", world_position)
    if element == "none":
        SkillVFX.impact(self, at + Vector3.UP * 1.2, SkillVFX.weapon_color(player, char_stats.character_def()["accent"] as Color), crit)
    else:
        SkillVFX.element_impact(self, at, element)
    if crit:
        SkillVFX.crit_marker(self, world_position)
    if pause_on_hit:
        _camera_shake_time = 0.34 if crit else 0.22
        _camera_shake_strength = 0.12 if crit else 0.06
        _start_hit_stop(0.06 if crit else 0.045)

    var value := ("%d!" % amount) if crit else str(amount)
    var size_px := 44 if crit else 34
    var tint := Palette.EMBER if crit else CozyTheme.CREAM
    var reaction := str(hit.get("reaction", ""))
    if not reaction.is_empty():
        var reaction_element := str(hit["reaction_element"])
        SkillVFX.element_impact(self, at, reaction_element, str(hit["reaction_id"]))
        _float_combat_text(reaction.to_upper(), world_position + Vector3.UP * 0.65,
            Elements.color(reaction_element), 29)
    if hit.has("shield_damage"):
        var absorbed := roundi(float(hit["shield_damage"]))
        value = "Vỡ khiên" if hit.get("shield_broken", false) else "Khiên %d" % absorbed
    match str(hit.get("shield_relation", hit.get("relation", ""))):
        "advantage":
            value = "KHẮC CHẾ!\n" + value
            size_px = 44
            tint = CozyTheme.AMBER
        "disadvantage":
            if hit.has("shield_damage") and not hit.get("shield_broken", false):
                value = "Khiên chặn −%d" % roundi(float(hit["shield_damage"]))
            else:
                value = "Kháng " + value
            tint = Color("#B7B9C1")
    _float_combat_text(value, world_position, tint, size_px)

func _float_combat_text(text: String, world_position: Vector3, tint: Color, size_px: int) -> void:
    var label := CozyTheme.label_style(Label.new(), size_px, tint, true, 8)
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.text = text
    hud_layer.add_child(label)
    var screen := camera_rig.unproject_position(world_position)
    label.position = screen + Vector2(randf_range(-12.0, 12.0), randf_range(-6.0, 6.0))
    var tw: Tween = label.create_tween()
    tw.tween_property(label, "position:y", screen.y - 90.0, 0.55)
    tw.parallel().tween_property(label, "modulate:a", 0.0, 0.55)
    tw.tween_callback(label.queue_free)

func _start_hit_stop(duration: float) -> void:
    if _hit_stop_active:
        return
    _hit_stop_active = true
    Engine.time_scale = 0.08
    get_tree().create_timer(duration, true, false, true).timeout.connect(func():
        Engine.time_scale = 1.0
        _hit_stop_active = false
    )

func _on_dodge_success() -> void:
    var tint: Color = char_stats.character_def()["accent"]
    SkillVFX.dodge_flash(self, player.global_position, tint, player.global_rotation.y, true)
    if char_stats.character_id == "rogue":
        SkillVFX.dodge_model(self, player)
    _show_combat_text("NÉ!")

func _nearest_enemy() -> Node:
    var nearest: PrototypeEnemy = null
    var distance: float = 9999.0
    for enemy in enemies:
        if is_instance_valid(enemy) and not enemy.dead:
            var d: float = player.global_position.distance_to(enemy.global_position)
            if d < distance:
                distance = d
                nearest = enemy
    return nearest

func _open_inventory(start_tab: int = -1) -> void:
    if is_instance_valid(_trial_arena):
        return
    Sfx.ui(&"ui_open")
    if dialogue_overlay != null:
        return
    if character_menu != null:
        return
    _set_hud_visible(false)
    get_tree().paused = true
    character_menu = CharacterMenu.open(popup_layer, char_stats, _use_item, start_tab if start_tab >= 0 else (1 if char_stats.has_unspent_points() else 0), _on_breakthrough_pressed)
    character_menu.tree_exiting.connect(func():
        character_menu = null
        _set_hud_visible(true)
        get_tree().paused = false)

func _open_menu() -> void:
    Sfx.ui(&"ui_open")
    var popup := ModalPopup.open(popup_layer, "Menu tạm dừng", 720)
    popup.body.add_child(_make_label("Tiến trình tự lưu khi có thay đổi.\nCấp %d · %d vàng · %d vật phẩm" % [char_stats.level, char_stats.gold, char_stats.inventory.size()]))
    popup.body.add_child(MainMenu.volume_row("Âm lượng nhạc", "music"))
    popup.body.add_child(MainMenu.volume_row("Âm lượng hiệu ứng", "sfx"))
    var graphics_label := _make_label("Đồ hoạ (máy yếu chọn Thấp để mượt hơn)")
    popup.body.add_child(graphics_label)
    popup.body.add_child(GraphicsSettings.picker(apply_graphics))
    popup.body.add_child(_make_label("Ngôn ngữ"))
    popup.body.add_child(preload("res://prototype/ui/main_menu.gd").language_picker())
    _liveops_menu_rows(popup)  # LiveOps C2: Tài khoản (mã khôi phục / xoá dữ liệu)
    _cosmetics_menu_row(popup)  # Cosmetics Đợt D: Trang Phục & Hào Quang
    _pets_menu_row(popup)  # Thú đồng hành 2.3
    popup.add_action("Chơi lại từ đầu", _confirm_restart, false)
    popup.add_action("Tiếp tục", Callable(), true)

## Nút xoá nhân vật nằm cạnh "Tiếp tục": luôn hỏi lại, nút nổi bật là nút giữ nhân vật.
func _confirm_restart() -> void:
    var popup := ModalPopup.open(popup_layer, "Xoá nhân vật này?", 820)
    popup.name = "RestartConfirmPopup"
    var message := _make_label(Loc.t("Nhân vật cấp %d cùng toàn bộ trang bị và tiến trình sẽ bị xoá. Bạn không lấy lại được.") % char_stats.level)
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup.body.add_child(message)
    popup.add_action("Xoá và chơi lại", func() -> void:
        SaveSystem.wipe()
        _save_pending = true  # chặn lần lưu đang chờ
        get_tree().paused = false
        get_tree().reload_current_scene(), false)
    popup.add_action("Giữ nhân vật", Callable(), true)

## Các nút phụ của Menu tạm dừng (Tài Khoản, Trang Phục, Thú): lưới 2 cột để bảng không cao quá màn hình.
func _menu_extra_grid(popup: ModalPopup) -> GridContainer:
    var grid := popup.body.get_node_or_null("ExtraButtons") as GridContainer
    if grid == null:
        grid = GridContainer.new()
        grid.name = "ExtraButtons"
        grid.columns = 2
        grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        grid.add_theme_constant_override("h_separation", 20)
        grid.add_theme_constant_override("v_separation", 16)
        popup.body.add_child(grid)
    return grid

## Đổi mức đồ hoạ ngay khi đang chơi.
var _graphics_level := ""  # mức đã đổi trong lúc chơi (vùng dựng lười sau đó cũng theo mức này)
func apply_graphics(level: String) -> void:
    _graphics_level = level
    GraphicsSettings.apply_viewport(get_viewport(), level)
    GraphicsSettings.apply_sun(sun_light, level)
    if r1_root != null:
        r1_root.set_graphics(level)
    if _r9_root != null:
        r9_root.set_graphics(level)
    for late_root: Node3D in late.roots.values():
        late_root.set_graphics(level)
    for nature: Node in get_tree().get_nodes_in_group("nature_vegetation"):
        (nature as NatureVegetation).set_graphics(level)

func _open_dialogue() -> void:
    _talk_to_quest_npc("Eira")

func _talk_to_quest_npc(npc: String, fallback := Callable()) -> void:
    if dialogue_overlay != null:
        return
    var quest_id := _npc_quest(npc)
    if quest_id.is_empty():
        if fallback.is_valid():
            fallback.call()
        return
    var definition := quest_manager.get_quest(quest_id)
    var status := quest_manager.get_status(quest_id)
    var lines: Array = definition.get("dialogue_complete" if status == QuestManager.COMPLETED else "dialogue_start", [])
    if status == QuestManager.ACTIVE:
        for objective: Dictionary in definition.get("objectives", []):
            if objective.has("dialogue") and quest_manager.talk_target(objective) == npc:
                lines = objective["dialogue"]
                break
    var text := "\n\n".join(PackedStringArray(lines))
    var caption := "Nhận thưởng" if status == QuestManager.COMPLETED else ("Nhận nhiệm vụ" if status == QuestManager.AVAILABLE else "Tiếp tục")
    _set_hud_visible(false)
    dialogue_overlay = DialogueOverlayScript.new()
    dialogue_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    hud_layer.add_child(dialogue_overlay)
    var speaker_node: Node3D = null
    if str(_current_npc.get("npc_name", "")) == npc:
        speaker_node = _current_npc.node
    else:
        for entry: Dictionary in npcs:
            if str(entry.get("npc_name", "")) == npc:
                speaker_node = entry.node
                break
    dialogue_overlay.start(npc, text, caption, speaker_node, player.global_position)
    _story_attach_beats(dialogue_overlay, quest_id, status, npc)  # Story B1: lượt thoại dialogue_beats
    # NPC có dịch vụ (rèn, mua bán, đi thuyền…): vẫn dùng được khi chưa muốn nhận nhiệm vụ.
    if fallback.is_valid() and fallback.get_method() != &"_show_combat_text":
        var service: String = str(_current_npc.get("prompt", "")) if str(_current_npc.get("npc_name", "")) == npc else ""
        dialogue_overlay.add_service(service if not service.is_empty() and not service.begins_with("Nói") else "Giao dịch", fallback)
    dialogue_overlay.accepted.connect(func():
        if status == QuestManager.AVAILABLE:
            quest_manager.start(quest_id)
            if quest_id == "side_forge_ore":
                quest_manager.record_collect("ore_iron", char_stats.count_of("ore_iron"))
        elif status == QuestManager.COMPLETED:
            _grant_quest_reward(quest_id)
        else:
            quest_manager.record_event("talk", npc)
            _grant_quest_reward(quest_id))
    dialogue_overlay.closed.connect(func():
        _set_hud_visible(true)
        dialogue_overlay = null)

## Tên + chức danh NPC: cỡ cố định theo màn hình (như nhãn quái) để đọc rõ trên điện thoại,
## thay vì chữ 3D nhỏ dần theo khoảng cách. Các vùng tự tạo nhãn; ở đây chỉ chỉnh kiểu chung.
func _style_npc_name_tags() -> void:
    for entry: Dictionary in npcs:
        var npc_name: String = str(entry.get("npc_name", ""))
        var node: Node = entry.get("node")
        if npc_name.is_empty() or not is_instance_valid(node):
            continue
        for child: Node in node.get_children():
            var tag := child as Label3D
            if tag == null or tag.name in [&"QuestMarker", &"SpeechBubble"] or not tag.text.begins_with(npc_name):
                continue
            if tag.name == &"NameTag":  # name_tag.gd đã đặt đúng kiểu
                entry["name_tag"] = tag
                continue
            tag.font = CozyTheme.font(false, 800)
            tag.font_size = 34
            tag.pixel_size = 0.0008
            tag.fixed_size = true
            tag.outline_size = 10
            if tag.visibility_range_end <= 0.0:
                tag.visibility_range_end = 26.0
            entry["name_tag"] = tag

func _npc_quest(npc: String) -> String:
    var reminder: String = ""
    var awakening_offer: String = ""
    for id: String in quest_manager.definitions:
        var definition: Dictionary = quest_manager.get_quest(id)
        var status: String = quest_manager.get_status(id)
        var type: String = str(definition.get("type", "main"))
        if status == QuestManager.ACTIVE:
            var objectives: Array = definition.get("objectives", [])
            for index in objectives.size():
                var objective: Dictionary = objectives[index]
                if type == "awakening" and objective.get("type") == "kill" and quest_manager.objective_progress(id, index) < int(objective.get("count", 1)):
                    break
                if objective.get("type") == "talk" and quest_manager.talk_target(objective) == npc and quest_manager.objective_progress(id, index) == 0:
                    if type == "awakening":
                        awakening_offer = id
                        break
                    return id
        if definition.get("giver_npc") != npc:
            continue
        if status in [QuestManager.AVAILABLE, QuestManager.COMPLETED]:
            if type != "awakening":
                return id
            if awakening_offer.is_empty():
                awakening_offer = id
        # Rook vẫn đưa khách qua đảo sau khi đã chỉ đường.
        if status == QuestManager.ACTIVE and id != "ch5_opening" and id == quest_manager.tracked_id and int(definition.get("chapter", 0)) >= 3:
            reminder = id
    return awakening_offer if not awakening_offer.is_empty() else reminder

func _grant_quest_reward(id: String) -> void:
    if quest_manager.get_status(id) != QuestManager.COMPLETED:
        return
    if id == "side_forge_ore":
        var weapon: Variant = char_stats.equipped.get("weapon")
        if weapon == null or int(weapon.get("plus", 0)) >= CharacterStats.SAFE_REFINE_PLUS or not char_stats.consume("ore_iron", 3):
            _show_combat_text("Cần 3 Quặng Sắt và một vũ khí dưới +10.")
            return
        weapon["plus"] = int(weapon.get("plus", 0)) + 1
        weapon["refine_fails"] = 0
        char_stats.changed.emit()
    var reward := quest_manager.reward(id)
    char_stats.gold += int(reward.get("gold", 0))
    for item_id in reward.get("items", []):
        char_stats.add_item(ItemDB.get_item(item_id))
    char_stats.add_exp(int(reward.get("exp", 0)))
    if id == "ch7_epilogue" and not story_complete:
        _finish_story()
        _save_game()
        return
    if id == _release_last_quest():
        _finish_release_story()
    _queue_save()

func _set_hud_visible(value: bool) -> void:
    if hud_root != null:
        hud_root.visible = value
    if not value and is_instance_valid(attack_range_ring):
        attack_range_ring.hide()
    for bar in enemy_health_bars.values():
        if is_instance_valid(bar):
            bar.visible = value

## Chỉ số + đồ khởi đầu của Lữ Khách.
func _setup_character_stats(saved: Dictionary) -> void:
    char_stats = CharacterStats.new()
    char_stats.configure_character(selected_character_id)
    var router_name := get_node_or_null("/root/Router")
    if router_name != null and router_name.params.has("player_name"):
        char_stats.player_name = str(router_name.params.player_name).strip_edges().left(16)
    var starter_weapon := str(CharacterDB.get_def(selected_character_id).get("starter_item", "dagger_traveler"))
    char_stats.equip_new(ItemDB.get_item(starter_weapon))
    char_stats.equip_new(ItemDB.get_item("cloak_moss"))
    for id in ["axe_terracotta", "lantern_star", "compass_aether"]:
        char_stats.add_item(ItemDB.get_item(id))
    char_stats.add_item(ItemDB.get_item("stone_heal"), 3)
    char_stats.add_item(ItemDB.get_item("jar_mana"), 2)
    _load_game(saved)
    if router_name != null and router_name.params.has("player_name") and saved.is_empty():
        char_stats.player_name = str(router_name.params.player_name).strip_edges().left(16)
    char_stats.leveled_up.connect(_on_level_up)
    char_stats.star_gained.connect(_on_star_gained)
    char_stats.changed.connect(_on_stats_changed)
    player.bind_stats(char_stats)
    _sync_weapon_visual()

var _shown_weapon: ItemData
var _shown_weapon_signature: Array = []

func _on_stats_changed() -> void:
    _items_sync_codex()  # Items B6: Codex vùng hoàn tất
    _sync_weapon_visual()
    _sync_awakening_aura()
    _update_progress_hud()
    _queue_save()

# ---------- Lưu game ----------
var _save_pending := false
var _shrine_activated: bool
var _coast_shrine: String = ""
var _coast_claims: Dictionary = {}
var _swamp_claims: Dictionary = {}
var _burned_growth: Dictionary = {}
var _growth_by_chest: Dictionary = {}

func _load_game(data: Dictionary) -> void:
    story_complete = bool(data.get("story_complete", false))
    var exploration: Variant = data.get("map_exploration", {})
    if exploration is Dictionary:
        village_map.restore(str(exploration.get("village", "")))
        r1_map.restore(str(exploration.get("r1_forest", "")))
        r2_map.restore(str(exploration.get("r2_coast", "")))
        r3_map.restore(str(exploration.get("r3_swamp", "")))
        r4_map.restore(str(exploration.get("r4_peak", "")))
        r5_map.restore(str(exploration.get("r5_isles", "")))
        r6_map.restore(str(exploration.get("r6_temple", "")))
        r7_map.restore(str(exploration.get("r7_highland", "")))
        r8_map.restore(str(exploration.get("r8_mushroom", "")))
        r9_map.restore(str(exploration.get("r9_snowfield", "")))
        late.restore_masks(exploration)
        if int(data.get("dungeon_layout", 0)) == DUNGEON_LAYOUT_VERSION:
            dungeon_map.restore(str(exploration.get("dungeon", "")))
    if data.is_empty():
        return
    _daily_load(data)
    _season_load(data)  # Season pass C2: khoá "season" (save cũ thiếu → mặc định)
    char_stats.from_dict(data.get("stats", {}))
    _village_load(data)  # Village meta C1: khoá "village" + EXP thám hiểm chờ của khay này
    char_stats.complete_breakthrough_trial(false)
    quest_manager.set_player_level(char_stats.level)
    quest_manager.from_dict(data.get("quest_manager", data.get("quest", data)))
    _story_load(data)  # Story B1: khoá "story" (mặc định an toàn cho save cũ)
    peak_mirrors_solved = bool(data.get("peak_mirrors_solved", false))
    if peak_mirrors_solved:
        quest_manager.record_event("solve", "peak_mirrors")
    if int(data.get("coast_quest_version", 0)) < COAST_QUEST_VERSION \
            and quest_manager.get_status("ch2_opening") in [QuestManager.ACTIVE, QuestManager.COMPLETED]:
        quest_manager.states["ch2_opening"] = QuestManager.ACTIVE
        quest_manager.progress["ch2_opening"] = []
    resume_dungeon_room = int(data.get("dungeon_room", 0))
    _instance_clears_saved = data.get("instance_dungeons", {})
    _endgame_load(data)  # Endgame B4/B5
    _endgame_shop_load(data)  # Endgame shops Đợt D: khoá "endgame_shop"
    _liveops_load(data)  # LiveOps C2
    _cosmetics_on_load(data)  # Cosmetics Đợt D: gộp season/liveops cosmetics vào tài khoản
    dungeon_puzzle_solved = bool(data.get("dungeon_puzzle_solved", false))
    dungeon_reward_claimed = bool(data.get("dungeon_reward_claimed", false))
    _shrine_activated = bool(data.get("village_shrine", false))
    var claims: Variant = data.get("coast_claims", {})
    if claims is Dictionary:
        _coast_claims = claims.duplicate()
    var swamp_claims: Variant = data.get("swamp_claims", {})
    _swamp_claims = swamp_claims.duplicate() if swamp_claims is Dictionary else {}
    var ash: Variant = data.get("burned_growth", {})
    _burned_growth = ash.duplicate() if ash is Dictionary else {}
    # Rương/hải đồ/bàn thờ/rune của R3–R9: khôi phục khi vùng được dựng (_restore_region_claims).
    _coast_shrine = str(data.get("coast_shrine", ""))
    _restore_overworld_respawn()
    var coords: Variant = data.get("world_position", [])
    if coords is Array and coords.size() == 3:
        var at := Vector3(float(coords[0]), float(coords[1]), float(coords[2]))
        if at.is_finite() and not Release.region(_map_area_at(at).region_id):
            at = Vector3.INF  # vùng chưa có trong bản này: giữ chỗ xuất hiện ở làng
        var ground := Vector2(at.x, at.z)
        if at.is_finite() and r2_map.bounds.has_point(ground) and _coast_unlocked():
            if not R2Layout.walkable(ground) and not R2Layout.on_bridge(ground):
                var dry: Vector3 = world_data.poi_position("coast_entrance")
                player.position = dry + Vector3.UP * 0.3
            else:
                player.position = Vector3(at.x, (R2Layout.BRIDGE_DECK_Y if R2Layout.on_bridge(ground) else R2Layout.baked_height(ground)) + 0.2, at.z)
        elif at.is_finite() and at.y > -4.0 and at.y < 24.0 and (r1_map.bounds.has_point(ground)
                or world_data.region_bounds("r0_village").has_point(ground)):
            player.position = at
        elif at.is_finite() and late.has(LateLayouts.region_at(at)):
            player.position = late.loaded_position(at)
        elif at.is_finite() and r3_map.bounds.has_point(ground):
            player.position = Vector3(at.x, R3Layout.height(ground) + 0.2, at.z)
        elif at.is_finite() and r8_map.bounds.has_point(ground):
            player.position = Vector3(at.x, R8Layout.height(ground) + 0.2, at.z)
        elif at.is_finite() and r9_map.bounds.has_point(ground):
            if R9Layout.walkable(ground):
                player.position = Vector3(at.x, R9Layout.height(ground) + 0.2, at.z)
            else:
                var harbor: Vector3 = world_data.poi_position("snow_harbor")
                player.position = harbor + Vector3.UP * 0.3
        elif at.is_finite() and r4_map.bounds.has_point(ground):
            player.position = Vector3(at.x, R4Layout.height(ground) + 0.2, at.z)
        elif at.is_finite() and r7_map.bounds.has_point(ground) and at.y > R7Layout.BASE - 40.0:
            if R7Layout.walkable(ground):
                player.position = Vector3(at.x, R7Layout.height(ground) + 0.2, at.z)
            else:
                var dock7: Vector3 = world_data.poi_position("highland_dock")
                player.position = Vector3(dock7.x, R7Layout.height(Vector2(dock7.x, dock7.z)) + 0.3, dock7.z)
        elif at.is_finite() and r6_map.bounds.has_point(ground) and at.y > R6Layout.BASE - 40.0:
            if R6Layout.walkable(ground):
                player.position = Vector3(at.x, R6Layout.height(ground) + 0.2, at.z)
            else:
                player.position = world_data.poi_position("temple_dock") + Vector3(0, R6Layout.BASE + 0.3, 0)
        elif at.is_finite() and r5_map.bounds.has_point(ground):
            if R5Layout.walkable(ground):
                player.position = Vector3(at.x, maxf(R5Layout.height(ground), R5Layout.WATER_Y - 0.4) + 0.2, at.z)
            else:
                player.position = world_data.poi_position("isles_dock") + Vector3.UP * 0.8
        elif at.is_finite() and (dungeon_map.bounds.has_point(dungeon_map.local(at))
                or Rect2(588.0, 586.0, 24.0, 28.0).has_point(ground)):
            resume_dungeon_room = maxi(1, resume_dungeon_room)
    if foraging != null and data.get("foraging", {}) is Dictionary:
        foraging.restore(data.get("foraging", {}))
    if aether_crystals != null:
        aether_crystals.restore(data.get("crystals_found", []))
    _mystic_caches_saved = data.get("mystic_caches", [])
    var pending: Variant = data.get("pending_treasure", {})
    if pending is Dictionary:
        _pending_treasure = pending.duplicate(true)
    _boss_gate_unlocked = bool(data.get("boss_gate_unlocked", false))
    if not data.has("boss_gate_unlocked") and quest_manager.get_status("ch1_room_2") in [QuestManager.COMPLETED, QuestManager.REWARDED]:
        _boss_gate_unlocked = true
        if not dungeon_reward_claimed and char_stats.count_of("key_gold") == 0:
            char_stats.add_item(ItemDB.get_item("key_gold"))
    var boss_drop: Variant = data.get("pending_boss_weapon", {})
    if boss_drop is Dictionary and boss_drop.has_all(["item_id", "material", "element"]):
        _pending_boss_weapon = boss_drop
        _place_boss_weapon(player.global_position + Vector3.FORWARD * 0.7)
    _last_saved_position = player.position

func _save_game() -> void:
    _save_pending = false
    if not SaveSystem.enabled:
        return
    var at := dungeon_gate_position + Vector3(0, 1.0, 4.0) if in_dungeon else player.global_position
    if instance_dungeon != null and instance_dungeon.active():
        at = instance_dungeon.return_position + Vector3(0, 0.6, 2.6)
    if is_instance_valid(_trial_arena):
        at = _trial_return
    _last_saved_position = at
    SaveSystem.save({
        "release": Release.version(),
        "world_position": [at.x, at.y, at.z],
        "stats": char_stats.to_dict(), "quest_manager": quest_manager.to_dict(),
        "dungeon_room": dungeon_room if in_dungeon and not dungeon_cleared else 0,
        "dungeon_layout": DUNGEON_LAYOUT_VERSION,
        "instance_dungeons": instance_dungeon.to_save() if instance_dungeon != null else {},
        "endgame": _endgame_to_save(),  # Endgame B4/B5
        "endgame_shop": _endgame_shop_to_save(),  # Endgame shops Đợt D
        "village_shrine": _shrine_activated,
        "coast_shrine": _coast_shrine, "coast_claims": _coast_claims,
        "swamp_claims": _swamp_claims, "burned_growth": _burned_growth,
        "coast_quest_version": COAST_QUEST_VERSION,
        "dungeon_puzzle_solved": dungeon_puzzle_solved,
        "peak_mirrors_solved": peak_mirrors_solved,
        "story_complete": story_complete,
        "story": _story_to_save(),  # Story B1
        "dungeon_reward_claimed": dungeon_reward_claimed,
        "pending_boss_weapon": _pending_boss_weapon,
        "pending_treasure": _pending_treasure,
        "boss_gate_unlocked": _boss_gate_unlocked,
        "daily": _daily_to_save(),
        "village": _village_to_save(),  # Village meta C1
        "season": _season_to_save(),  # Season pass C2
        "liveops": _liveops_to_save(),  # LiveOps C2
        "foraging": foraging.snapshot() if foraging != null else {},
        "crystals_found": aether_crystals.to_save() if aether_crystals != null else [],
        "mystic_caches": mystic_caches.to_save() if mystic_caches != null else [],
        "map_exploration": {"village": village_map.save_mask(), "r1_forest": r1_map.save_mask(), "r2_coast": r2_map.save_mask(), "r3_swamp": r3_map.save_mask(), "r4_peak": r4_map.save_mask(), "r5_isles": r5_map.save_mask(), "r6_temple": r6_map.save_mask(), "r7_highland": r7_map.save_mask(), "r8_mushroom": r8_map.save_mask(), "r9_snowfield": r9_map.save_mask(), "dungeon": dungeon_map.save_mask()}.merged(late.save_masks()),
    })
    _liveops_after_save()  # LiveOps C2: cloud save (tối đa 1 lần/60 s)
    _cosmetics_sync_lists()  # Cosmetics Đợt D

## Gom nhiều thay đổi liên tiếp thành 1 lần ghi (sau 1 giây).
func _queue_save() -> void:
    if _save_pending or not SaveSystem.enabled or not is_inside_tree():
        return
    _save_pending = true
    get_tree().create_timer(1.0, true).timeout.connect(_save_game)

func _notification(what: int) -> void:
    # Game bị gỡ giữa lúc khựng đòn (đổi lớp ở Phòng Tập, thoát ra menu): bộ hẹn giờ trả tốc độ chết theo game,
    # nên phải tự trả Engine.time_scale về 1, không thì menu/ván sau chạy chậm 8%.
    if what == NOTIFICATION_EXIT_TREE and _hit_stop_active:
        Engine.time_scale = 1.0
        _hit_stop_active = false
    if what == NOTIFICATION_PAUSED and is_instance_valid(attack_range_ring):
        attack_range_ring.hide()
    # Mobile: lưu ngay khi app bị đẩy xuống nền hoặc đóng.
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
        if char_stats != null and (booted or not boot_async):
            _save_game()
            _liveops_on_quit()  # LiveOps C2

func _quest_text() -> String:
    var tracked := quest_manager.tracked_quest()
    if tracked.is_empty():
        if _release_story_done():
            return "%s\n%s" % [Loc.t("Hết Chương %d · Còn tiếp") % Release.last_chapter(), Loc.t("Rạn Nứt, hầm ngục và ủy thác đang chờ")]
        return "Chưa theo dõi nhiệm vụ"
    var id := str(tracked["id"])
    var objective_lines: Array[String] = [str(tracked["title"])]
    if quest_manager.get_status(id) == QuestManager.COMPLETED:
        return "%s\nTrở về gặp %s" % [tracked["title"], tracked["giver_npc"]]
    var objectives: Array = tracked["objectives"]
    for index in objectives.size():
        var objective: Dictionary = objectives[index]
        objective_lines.append("%s %d/%d" % [_objective_label(objective), quest_manager.objective_progress(id, index), int(objective.get("count", 1))])
    return "\n".join(objective_lines)

## Nhiệm vụ đã nhận nhưng không nằm ở ô chính (phụ, chuyển chức); chờ trả thưởng xếp trước.
func _side_quest_ids() -> Array[String]:
    var shown := str(quest_manager.tracked_quest().get("id", ""))
    var ready: Array[String] = []
    var doing: Array[String] = []
    for id: String in quest_manager.definitions:
        if id == shown or not quest_manager.get_quest(id).has("title"):
            continue
        match quest_manager.get_status(id):
            QuestManager.ACTIVE: doing.append(id)
            QuestManager.COMPLETED:
                if not str(quest_manager.get_quest(id).get("giver_npc", "")).is_empty():
                    ready.append(id)
    ready.append_array(doing)
    return ready

## Tên nhiệm vụ + mục tiêu đang làm (chỉ mục tiêu chưa xong đầu tiên, cho gọn).
func _side_quest_text(id: String) -> String:
    var quest := quest_manager.get_quest(id)
    if quest_manager.get_status(id) == QuestManager.COMPLETED:
        return "%s\nTrở về gặp %s" % [quest["title"], quest["giver_npc"]]
    var objectives: Array = quest.get("objectives", [])
    for index in objectives.size():
        var need := int(objectives[index].get("count", 1))
        var done := quest_manager.objective_progress(id, index)
        if done < need:
            return "%s\n%s %d/%d" % [quest["title"], _objective_label(objectives[index]), done, need]
    return str(quest["title"])

func _update_side_quest_hud() -> void:
    if side_quest_box == null:
        return
    var event_text: String = Events.summary()
    event_label.visible = quest_expanded and not event_text.is_empty()
    event_label.text = "%s · %s" % [Loc.t("SỰ KIỆN"), event_text]
    var ids := _side_quest_ids()
    side_quest_box.visible = quest_expanded and not ids.is_empty()
    for index in side_quest_labels.size():
        var label := side_quest_labels[index]
        label.visible = index < ids.size()
        if label.visible:
            label.text = _side_quest_text(ids[index])
            label.add_theme_color_override("font_color", CozyTheme.GOOD if quest_manager.get_status(ids[index]) == QuestManager.COMPLETED else CozyTheme.INK)
    side_quest_more.visible = ids.size() > side_quest_labels.size()
    side_quest_more.text = "+%d nhiệm vụ khác" % (ids.size() - side_quest_labels.size())

func _objective_label(objective: Dictionary) -> String:
    match str(objective.get("type", "")):
        "talk": return "Nói chuyện với %s" % quest_manager.talk_target(objective)
        "reach":
            var target := quest_manager.reach_target(objective)
            var labels := {"graveyard": "nghĩa địa", "lighthouse_gate": "cổng hầm", "lighthouse_cliff": "mỏm đá", "coast_lighthouse": "Hải Đăng"}
            return "Đến %s" % labels.get(target, world_data.poi(target).get("name", "điểm đánh dấu"))
        "kill":
            var archetype := str(objective.get("archetype", ""))
            if objective.has("enemy_name"):
                return "Hạ %s" % str(objective["enemy_name"])
            if not archetype.is_empty():
                return "Hạ %s" % EnemyDB.get_def(archetype).get("name", archetype)
            return "Hạ quái Vũng Xương Trắng" if objective.get("tag") == "coast_training" else "Hạ bộ xương"
        "solve":
            if objective.get("target") == "temple_altars":
                return "Thắp hai Bàn Thờ"
            if objective.get("target") == "highland_runes":
                return "Đánh thức ba Đá Rune"
            var switch_text: String = late.switch_label(str(objective.get("target", "")))
            if not switch_text.is_empty():
                return switch_text
            return "Giải câu đố %s" % world_data.poi(str(objective.get("target", ""))).get("name", "")
        "collect":
            var item: ItemData = ItemDB.get_item(objective["item_id"])
            var poi: Dictionary = world_data.poi(str(objective.get("target", "")))
            return "Nhặt %s" % str(poi.get("name", item.item_name if item != null else "manh mối"))
        "clear_dungeon": return "Dọn sạch phòng canh"
        "defeat_boss":
            var boss := str(objective.get("target", ""))
            return "Hạ %s" % ("Vệ Binh Aether" if boss == "aether_guardian" else EnemyDB.get_def(boss).get("name", boss))
    return "Mục tiêu"

func _record_quest_location() -> void:
    if in_instance():
        return
    for id in quest_manager.active_quests():
        var objectives: Array = quest_manager.get_quest(id)["objectives"]
        for index in objectives.size():
            var objective: Dictionary = objectives[index]
            if objective["type"] != "reach" or quest_manager.reach_target(objective) == "lighthouse_gate" or quest_manager.objective_progress(id, index) > 0:
                continue
            if _horizontal_distance(player.global_position, quest_manager.objective_position(objective)) <= float(objective["radius"]):
                quest_manager.record_reach(quest_manager.reach_target(objective))
                if id == "ch2_opening":
                    _grant_quest_reward(id)

func _horizontal_distance(from: Vector3, to: Vector3) -> float:
    return Vector2(from.x - to.x, from.z - to.z).length()

func _quest_target() -> Vector3:
    var ftue_target: Vector3 = ftue.quest_target_override() if ftue != null else Vector3.INF
    if ftue_target.is_finite():
        return ftue_target
    var quest := quest_manager.tracked_quest()
    if quest.is_empty():
        return Vector3.INF
    var id := str(quest["id"])
    if quest_manager.get_status(id) == QuestManager.ACTIVE:
        var objectives: Array = quest["objectives"]
        for index in objectives.size():
            var objective: Dictionary = objectives[index]
            if quest_manager.objective_progress(id, index) >= int(objective.get("count", 1)):
                continue
            var kind := str(objective["type"])
            if int(quest.get("chapter", 1)) == 1 and kind in ["clear_dungeon", "defeat_boss"] and not in_dungeon:
                return dungeon_gate_position
            if str(objective.get("item_id", "")) == "aether_trace" and is_instance_valid(graveyard_trace):
                return graveyard_trace.global_position
            if str(objective.get("item_id", "")) == "sea_chart_piece":
                for piece: int in range(1, 4):
                    var chart_id: String = "isles_chart_%d" % piece
                    if not _swamp_claims.has(chart_id):
                        return world_data.poi_position(chart_id)
                return Vector3.INF
            if id == "ch1_room_2" and in_dungeon and not dungeon_puzzle_solved:
                return world_data.poi_position("puzzle")
            if kind == "solve" and objective.get("target") == "temple_altars":
                for altar: String in ["sun", "moon"]:
                    if not _swamp_claims.has("temple_altar_" + altar):
                        return world_data.poi_position("temple_" + altar + "_altar")
            if kind == "solve" and objective.get("target") == "highland_runes" and _r7_root != null:
                var rune: String = r7_root.next_rune()
                if not rune.is_empty():
                    return world_data.poi_position("highland_rune_" + rune)
            if kind == "solve":
                var next_switch: Vector3 = late.next_switch(str(objective.get("target", "")))
                if next_switch.is_finite():
                    return next_switch
            var at := quest_manager.objective_position(objective)
            if at.is_finite():
                return at
            if kind in ["clear_dungeon", "defeat_boss"]:
                return world_data.poi_position("aether_guardian")
            if kind in ["kill", "collect"]:
                return world_data.poi_position("graveyard")
            break
    for npc in npcs:
        if str(npc.get("npc_name", "")) == str(quest["giver_npc"]):
            return npc.node.global_position
    # NPC ở vùng chưa dựng (dựng lười): chỉ đường theo POI cùng tên trong dữ liệu thế giới.
    return _npc_poi_position(str(quest["giver_npc"]))


var _npc_poi_cache: Dictionary = {}
func _npc_poi_position(npc_name: String) -> Vector3:
    if npc_name.is_empty():
        return Vector3.INF
    if _npc_poi_cache.has(npc_name):
        return _npc_poi_cache[npc_name]
    var at := Vector3.INF
    for region_id: String in world_data.region_ids():
        for entry: Dictionary in world_data.region_pois(region_id):
            if str(entry.get("name", "")) == npc_name:
                at = world_data.poi_position(str(entry.get("id", "")))
                break
        if at.is_finite():
            break
    if not at.is_finite() and race_folk != null:
        at = race_folk.pending_position(npc_name)
        if at.is_finite():
            return at  # dân chưa sinh: không cache, sau khi sinh sẽ tìm được node thật
    _npc_poi_cache[npc_name] = at
    return at


## Cho tool/test: dựng ngay vùng R2–R9 (khi cần NPC/rương của vùng mà người chơi chưa tới gần).
func ensure_region_built(region_id: String) -> Node3D:
    return _ensure_region_built(region_id)


func ensure_all_regions_built() -> void:
    for region_id: String in LAZY_REGIONS:
        _ensure_region_built(region_id)

func _on_quest_updated(id: String) -> void:
    _quest_mark_clock = 0.0
    # R2 chưa dựng thì bỏ qua: lúc dựng, _sync_coast_progress() đặt đúng cổng/đèn theo trạng thái nhiệm vụ.
    if id == "ch1_boss" and _r2_root != null:
        r2_root.set_gate_open(_coast_unlocked())
    if id == "ch2_opening" and quest_manager.get_status(id) == QuestManager.REWARDED and _r2_root != null:
        r2_root.light_beacon(true)
    late.sync_travel_points()
    _update_progress_hud()
    _queue_save()

func _on_quest_started(id: String) -> void:
    _quest_mark_clock = 0.0
    _sync_star_gate()
    late.sync_travel_points()
    late.sync_switch_quests()
    Sfx.ui(&"quest_new")
    var quest := quest_manager.get_quest(id)
    _show_combat_text("Nhiệm vụ mới · %s" % quest["title"])
    if id == "ch4_summit":
        _set_summit_seal()
    if id == "ch5_charts":
        var pieces: int = char_stats.count_of("sea_chart_piece")
        if pieces > 0:
            quest_manager.record_collect("sea_chart_piece", pieces)
    if id == "ch6_altars" and _r6_root != null and r6_root.both_altars_lit():
        quest_manager.record_event("solve", "temple_altars")
    if _r7_root != null and r7_root.all_runes_lit():
        for objective: Dictionary in quest.get("objectives", []):
            if objective.get("type") == "solve" and objective.get("target") == "highland_runes":
                quest_manager.record_event("solve", "highland_runes")
                break
    if peak_mirrors_solved:
        for objective: Dictionary in quest.get("objectives", []):
            if objective.get("type") == "solve" and objective.get("target") == "peak_mirrors":
                quest_manager.record_event("solve", "peak_mirrors")
                break

func _on_quest_completed(id: String) -> void:
    _quest_mark_clock = 0.0
    if quest_manager.get_quest(id).get("type") != "awakening":
        return
    var tier: int = char_stats.awakening_tier + 1
    if CharacterStats.awakening_milestone(tier).get("quest") == id and char_stats.awaken(tier):
        _show_progress_banner("Chuyển Chức · %s" % char_stats.awakening_title())
        Sfx.stinger(&"victory")

func _sync_awakening_aura() -> void:
    var tier: int = char_stats.awakening_tier
    if tier == _shown_awakening_tier:
        return
    if is_instance_valid(_awakening_aura):
        _awakening_aura.queue_free()
        _awakening_aura = null
    _shown_awakening_tier = tier
    if tier > 0:
        var colors: Array[Color] = [Color("#91e896"), Color("#80cbff"), Color("#c998ff"), Color("#ffe184"), Color("#fff4d2")]
        var feet: Vector3 = player.global_position + Vector3.UP * 0.08
        var legendary: bool = tier == CharacterStats.MAX_AWAKENING_TIER
        _awakening_aura = SkillFxKit.spawn(player, "aura_holy", feet, colors[tier - 1], 0.0, 0.82 if legendary else 0.65, 0.0)
        if _awakening_aura != null:
            var body: MeshInstance3D = _awakening_aura.get_node("Body")
            body.hide()
            if legendary:
                var floor_glow: MeshInstance3D = _awakening_aura.get_node("Floor")
                var material: ShaderMaterial = floor_glow.material_override.duplicate() as ShaderMaterial
                material.set_shader_parameter("intensity", 2.8)
                floor_glow.material_override = material

func _on_chapter_started(chapter: int) -> void:
    if chapter == 10 and not story_complete:
        return  # màn kết Chương 9 đang mở, không đè biển chương mới lên
    _show_progress_banner("Chương %d · %s" % [chapter, quest_manager.chapter_title(chapter)])

func _show_progress_banner(message: String) -> void:
    var banner := PanelContainer.new()
    banner.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(28))
    banner.set_anchors_preset(Control.PRESET_CENTER)
    banner.offset_left = -480
    banner.offset_right = 480
    banner.offset_top = -72
    banner.offset_bottom = 72
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var title := CozyTheme.label_style(Label.new(), 58, CozyTheme.INK)
    title.text = message
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    banner.add_child(title)
    hud_layer.add_child(banner)
    var fade := banner.create_tween()
    fade.tween_interval(2.7)
    fade.tween_property(banner, "modulate:a", 0.0, 0.3)
    fade.tween_callback(banner.queue_free)

## Nhiệm vụ chính cuối cùng có trong bản này ("" khi bản mở đủ cốt truyện).
func _release_last_quest() -> String:
    var last: String = quest_manager.last_main_quest()
    return "" if last == "ch7_epilogue" else last  # Chương 9 có màn kết riêng (_finish_story)

func _release_story_done() -> bool:
    var last: String = _release_last_quest()
    return not last.is_empty() and quest_manager.get_status(last) == QuestManager.REWARDED

## Hết phần cốt truyện của bản này: màn kết chương "còn tiếp".
func _finish_release_story() -> void:
    var chapter: int = Release.last_chapter()
    _show_story_ending(Loc.t("Hết Chương %d") % chapter, quest_manager.chapter_title(chapter), Release.ending_lines())

func _finish_story() -> void:
    story_complete = true
    var lines: Array[String] = [
        "Ignaros mang hòn than của Brann vượt qua biển mây.",
        "Ánh Hải Đăng lại soi đường qua mọi miền. Sương Mực rút dần khỏi các đảo.",
        "Dưới trời quang, những con đường cũ lại mở ra.",
        "Cốt truyện đã khép lại — thế giới vẫn rộng mở chờ bạn phiêu lưu.",
    ]
    if Release.chapter(10):
        lines[3] = "Nhưng ở rìa phía đông, cát đang hóa thành gương — hành trình vẫn còn tiếp."
    lines = _story_ending_lines(lines)  # Story B1: ở lại mặt đất + tuyến lựa chọn + vết nứt Aether
    _show_story_ending("Hải Đăng Thiên Không bừng sáng", "Chương 9 · Cao Nguyên Rồng Ngủ — Hồi kết", lines)

func _show_story_ending(heading: String, subheading: String, lines: Array[String]) -> void:
    # Màn kết điện ảnh: nền tối dần, hai dải đen trên/dưới, chữ lớn hiện rồi mờ.
    var overlay := Control.new()
    overlay.name = "StoryEndingOverlay"
    overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
    overlay.modulate.a = 0.0
    hud_layer.add_child(overlay)
    var dim := ColorRect.new()
    dim.color = Color(0.02, 0.03, 0.08, 0.62)
    dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    overlay.add_child(dim)
    for top: bool in [true, false]:
        var bar := ColorRect.new()
        bar.color = Color.BLACK
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        bar.anchor_right = 1.0
        bar.anchor_top = 0.0 if top else 0.88
        bar.anchor_bottom = 0.12 if top else 1.0
        overlay.add_child(bar)
    var title: Label = CozyTheme.label_style(Label.new(), 64, Color("#FFD36B"), true, 12)
    title.text = heading
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.mouse_filter = Control.MOUSE_FILTER_IGNORE
    title.anchor_right = 1.0
    title.anchor_top = 0.3
    title.anchor_bottom = 0.42
    overlay.add_child(title)
    var subtitle: Label = CozyTheme.label_style(Label.new(), 26, CozyTheme.CREAM, false, 6)
    subtitle.text = subheading
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
    subtitle.anchor_right = 1.0
    subtitle.anchor_top = 0.43
    subtitle.anchor_bottom = 0.5
    overlay.add_child(subtitle)
    var toast: Label = CozyTheme.label_style(Label.new(), 36, CozyTheme.CREAM, true, 9)
    toast.name = "StoryEpilogue"
    toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
    toast.modulate.a = 0.0
    hud_layer.add_child(toast)
    _set_hud_rect(toast, 0.14, 0.56, 0.86, 0.74, 0.0, 0.0, 0.0, 0.0)
    var fade_in: Tween = overlay.create_tween()
    fade_in.tween_property(overlay, "modulate:a", 1.0, 1.2)
    var sequence: Tween = toast.create_tween()
    sequence.tween_interval(3.0)
    for line: String in lines:
        sequence.tween_callback(toast.set.bind("text", line))
        sequence.tween_property(toast, "modulate:a", 1.0, 0.4)
        sequence.tween_interval(2.2)
        sequence.tween_property(toast, "modulate:a", 0.0, 0.4)
    sequence.tween_callback(func() -> void:
        var fade_out: Tween = overlay.create_tween()
        fade_out.tween_property(overlay, "modulate:a", 0.0, 1.2)
        fade_out.tween_callback(overlay.queue_free)
        toast.queue_free())

## Đổi vũ khí trong túi đồ → đổi model trên tay nhân vật.
func _sync_weapon_visual() -> void:
    if player_visual == null:
        return
    var value: Variant = char_stats.equipped.get("weapon")
    var entry: Dictionary = value if value is Dictionary else {}
    var item: ItemData = entry.get("item")
    var signature: Array = [item, entry.get("material"), char_stats.weapon_element_override()]
    if signature == _shown_weapon_signature:
        return
    _shown_weapon = item
    _shown_weapon_signature = signature
    if _gathering:
        return
    player_visual.clear_weapons()
    if item != null:
        var data: Dictionary = WeaponForgeScript.for_entry(entry)
        data["element"] = char_stats.weapon_element_override()
        player_visual.equip_forged_weapon(data, item.hold_scale)

func _update_key_hud() -> void:
    if key_row == null:
        return
    var held_ids: Array[String] = []
    for id: String in FoodTreasure.KEY_IDS:
        var count: int = char_stats.count_of(id)
        if count > 0:
            held_ids.append("%s ×%d" % [id, count])
    if held_ids == key_row.get_meta("held_ids", []):
        return
    key_row.set_meta("held_ids", held_ids)
    for child: Node in key_row.get_children():
        key_row.remove_child(child)
        child.queue_free()
    for id: String in FoodTreasure.KEY_IDS:
        var count: int = char_stats.count_of(id)
        if count > 0:
            var item: ItemData = ItemDB.get_item(id)
            key_row.add_child(ItemPortrait.make(item, 34))
            key_row.add_child(CozyTheme.label_style(_label_text("%s ×%d" % [item.item_name, count]), 20, CozyTheme.CREAM, false, 4))
    if key_chip != null:
        key_chip.visible = not held_ids.is_empty()
        key_chip.reset_size()


func _open_journal() -> void:
    var popup: ModalPopup = ModalPopup.open(popup_layer, "Nhật ký", 720)
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    if foraging.notes.is_empty():
        popup.body.add_child(_make_label("Chưa có ghi chú đã đọc."))
    for id: String in foraging.notes:
        var title: Label = _make_label(ItemDB.get_item(id).item_name)
        title.theme_type_variation = &"HeaderLabel"
        popup.body.add_child(title)
        var note: Label = _make_label(str(foraging.notes[id]))
        note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        popup.body.add_child(note)
    popup.add_action("Đóng", Callable(), true)


func _update_progress_hud() -> void:
    _update_key_hud()
    if name_label != null:
        var title: String = char_stats.awakening_title()
        var shown: String = char_stats.display_name()
        name_label.text = shown + " · " + title if not title.is_empty() else shown
        name_label.add_theme_font_size_override("font_size", 24 if not title.is_empty() else 32)
    _cosmetics_apply_hud()  # Cosmetics Đợt D: khung/hào quang/danh hiệu (danh hiệu trang trí thay ô danh hiệu)
    if level_label != null:
        level_label.text = str(char_stats.level)
    if exp_bar != null:
        exp_bar.max_value = maxi(1, char_stats.bar_need())
        exp_bar.value = char_stats.bar_exp()
    if realm_label != null:
        realm_label.text = "%s · Trần %d" % [char_stats.realm_name(), char_stats.shown_cap()]
        if char_stats.stars_open():
            realm_label.text = "%s · %s" % [Loc.t(char_stats.realm_name()), Loc.t("Cấp Sao %d") % char_stats.star_level]
    if breakthrough_button != null:
        breakthrough_button.visible = char_stats.level >= char_stats.realm_cap() and char_stats.level < CharacterStats.max_level() \
            and not is_instance_valid(boss_frame)  # khung boss neo giữa đè lên nút này
        breakthrough_button.disabled = is_instance_valid(_trial_arena) or in_instance() or not char_stats.can_breakthrough()
    if quest_progress != null:
        var tracked := quest_manager.tracked_quest()
        var objectives: Array = tracked.get("objectives", [])
        var total := 0
        var done := 0
        for index in objectives.size():
            total += int(objectives[index].get("count", 1))
            done += quest_manager.objective_progress(str(tracked["id"]), index)
        quest_progress.max_value = maxi(1, total)
        quest_progress.value = done
    if quest_label != null:
        quest_label.text = _quest_text()
        quest_label.add_theme_color_override("font_color", CozyTheme.GOOD if quest_manager.get_status(quest_manager.tracked_id) == QuestManager.COMPLETED else CozyTheme.INK)
    _update_side_quest_hud()
    if ftue != null:
        ftue.mark_badges_dirty()  # chấm đỏ thông minh: FtueDirector tính lại tối đa 2 lần/giây
    elif bag_badge != null:
        bag_badge.visible = char_stats.has_unspent_points()

func _on_star_gained(star: int) -> void:
    Sfx.ui(&"level_up")
    player.refresh_stats(true)
    VFX.level_up(player)
    _show_progress_banner(Loc.t("Cấp Sao %d · +1 Điểm Sao") % star)


func _on_level_up(new_level: int) -> void:
    quest_manager.set_player_level(new_level)
    Sfx.ui(&"level_up")
    player.refresh_stats(true)  # lên cấp: hồi đầy HP/Mana
    VFX.level_up(player)
    _update_progress_hud()
    var banner := Label.new()
    banner.text = "LÊN CẤP %d!\n+5 điểm nội tại  ·  +1 điểm kỹ năng" % new_level
    # Be Vietnam Pro (Cinzel không có dấu tiếng Việt).
    banner.theme_type_variation = &"HeaderLabel"
    banner.add_theme_font_size_override("font_size", 56)
    banner.add_theme_color_override("font_color", Color("#FFD34D"))
    banner.add_theme_constant_override("outline_size", 12)
    banner.add_theme_color_override("font_outline_color", CozyTheme.OUTLINE)
    banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    banner.offset_left = -600.0
    banner.offset_right = 600.0
    banner.offset_top = 170.0
    banner.offset_bottom = 340.0
    banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud_root.add_child(banner)  # nằm trong HUD -> tự ẩn khi mở menu
    banner.modulate.a = 0.0
    var tw := banner.create_tween()
    tw.tween_property(banner, "modulate:a", 1.0, 0.25)
    tw.tween_interval(1.8)
    tw.tween_property(banner, "modulate:a", 0.0, 0.5)
    tw.tween_callback(banner.queue_free)

## Bụi gai/dây leo đốt bằng Ấn Lửa. R1 dựng lúc boot; R3 dựng khi Đầm Lầy được dựng (mỗi vùng đúng một lần).
func _build_fire_seals(region_id: String = FOREST) -> void:
    if _fire_seal_regions.has(region_id):
        return
    _fire_seal_regions[region_id] = true
    var specs: Array = []
    if region_id == FOREST:
        specs = [
            ["R1PathThorns", r1_root, Vector3(-40, 0, -81), false, ""],
            ["R1ChestVines", r1_root, foraging.nodes["forest_chest_02"].global_position, true, "forest_chest_02"],
        ]
    elif region_id == SWAMP:
        specs = [
            ["R3PathThorns", r3_root, Vector3(-147, 0, -75), false, ""],
            ["R3ChestVines", r3_root, r3_root.chests["swamp_chest_02"].global_position, true, "swamp_chest_02"],
        ]
    for spec: Array in specs:
        var id: String = spec[0]
        var region: Node3D = spec[1]
        var at: Vector3 = spec[2]
        var vines: bool = spec[3]
        var chest_id: String = spec[4]
        if _burned_growth.has(id):
            continue
        if chest_id.is_empty():
            var planar := Vector2(at.x, at.z)
            if region == r1_root:
                var image: Image = (load(R1Layout.DIR + "heightmap.png") as Texture2D).get_image()
                at.y = R1Layout.baked_height(image, planar - r1_map.bounds.position)
            else:
                at.y = R3Layout.height(planar) + 0.22
        var growth := BurnableGrowth.new()
        growth.build(id, vines, chest_id)
        region.add_child(growth)
        growth.global_position = at + Vector3(0, 0, 0.48 if vines else 0.0)
        if not chest_id.is_empty():
            _growth_by_chest[chest_id] = growth

func _on_mystic_skill_used(skill_id: String) -> void:
    if skill_id == "fire_seal":
        var burned: int = 0
        for growth in get_tree().get_nodes_in_group("burnable_growth"):
            if not is_instance_valid(growth) or growth.is_queued_for_deletion():
                continue
            if player.global_position.distance_to(growth.global_position) > 5.5:
                continue
            _burned_growth[growth.growth_id] = true
            _growth_by_chest.erase(growth.chest_id)
            growth.burn()
            burned += 1
        if burned > 0:
            _queue_save()
        _show_combat_text("Ấn Lửa · Đã dọn đường" if burned > 0 else "Ấn Lửa · Tiến lại gần bụi gai hoặc dây leo")

func _on_breakthrough_pressed() -> void:
    if is_instance_valid(_trial_arena) or in_instance():
        return
    var trial: Dictionary = char_stats.start_breakthrough_trial()
    if not trial.is_empty():
        _spawn_breakthrough_trial()
        _show_combat_text("Thử thách %s · Đánh bại Bóng Phản Chiếu" % str(trial.get("title", "")))
        _update_progress_hud()

func _spawn_breakthrough_trial() -> void:
    _trial_return = player.global_position
    _trial_respawn = player.respawn_point
    _trial_bounds = player.move_bounds
    _trial_arena = Node3D.new()
    _trial_arena.name = "TamMaArena"
    add_child(_trial_arena)
    _trial_arena.position = TRIAL_ORIGIN
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(16, 0.3, 16)
    var floor_piece := MeshInstance3D.new()
    floor_piece.mesh = floor_mesh
    floor_piece.position.y = -0.15
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("#48434D")
    floor_piece.material_override = material
    _trial_arena.add_child(floor_piece)
    var floor_body := StaticBody3D.new()
    var floor_shape := CollisionShape3D.new()
    var floor_box := BoxShape3D.new()
    floor_box.size = floor_mesh.size
    floor_shape.shape = floor_box
    floor_body.add_child(floor_shape)
    _trial_arena.add_child(floor_body)
    floor_body.position = floor_piece.position
    var ring := MeshInstance3D.new()
    var torus := TorusMesh.new()
    torus.inner_radius = 6.7
    torus.outer_radius = 6.95
    ring.mesh = torus
    ring.material_override = material
    _trial_arena.add_child(ring)
    player.open_world = false
    player.move_bounds = Rect2(TRIAL_ORIGIN.x - 7, TRIAL_ORIGIN.z - 7, 14, 14)
    player.respawn_point = _trial_return
    player.velocity = Vector3.ZERO
    player.global_position = TRIAL_ORIGIN + Vector3(0, 0.2, 4.0)
    _sync_overworld_spawns()
    var at := TRIAL_ORIGIN + Vector3(0, 0.2, -4.0)
    _trial_enemy = _create_enemy("bone_grunt", at, char_stats.level, "TamMa", "inner_demon", "elite")
    if not is_instance_valid(_trial_enemy):
        _finish_breakthrough_trial(false)
        return
    var profile: Dictionary = char_stats.character_def()
    var build: Dictionary = char_stats.derived()
    _trial_enemy.enemy_name = "Bóng Phản Chiếu · " + str(profile.get("name", "Ảo ảnh"))
    _trial_enemy.maximum_health = build.hp * 1.25
    _trial_enemy.health = _trial_enemy.maximum_health
    _trial_enemy.attack_damage = maxf(10.0, build.atk * 0.7)
    _trial_enemy.health_bar.max_value = _trial_enemy.maximum_health
    _trial_enemy.health_bar.value = _trial_enemy.health
    if is_instance_valid(_trial_enemy.visual):
        _trial_enemy.visual.hide()
    var mirror: KayKitCharacter = KayKitCharacterScript.new()
    _trial_enemy.add_child(mirror)
    mirror.configure(profile.model, profile.texture, "tools")
    mirror.rotation.y = PI
    var weapon: Variant = char_stats.equipped.get("weapon")
    if weapon is Dictionary:
        var weapon_data: Dictionary = WeaponForgeScript.for_entry(weapon)
        weapon_data["element"] = char_stats.weapon_element_override()
        var item: ItemData = weapon["item"]
        mirror.equip_forged_weapon(weapon_data, item.hold_scale)
    _trial_enemy.family = "mirror"
    _trial_enemy.set_visual(mirror)
    _trial_enemy._build_nameplate()
    SkillFxKit.play(_trial_arena, "inner_demon_spawn", at, PI, player.combat_element(), 1.2)

func _on_trial_player_defeated() -> void:
    if is_instance_valid(_trial_arena):
        _finish_breakthrough_trial.call_deferred(false)

func _finish_breakthrough_trial(victory: bool) -> void:
    if not is_instance_valid(_trial_arena):
        return
    var advanced: bool = char_stats.complete_breakthrough_trial(victory)
    if is_instance_valid(_trial_enemy):
        _remove_enemy(_trial_enemy)
    _trial_enemy = null
    _trial_arena.queue_free()
    _trial_arena = null
    player.global_position = _trial_return
    player.respawn_point = _trial_respawn
    player.open_world = true
    player.move_bounds = _trial_bounds
    player.velocity = Vector3.ZERO
    _load_forest_floor()
    _show_combat_text("Thăng hạng thành công · " + char_stats.realm_name() if advanced else "Thử thách thất bại · Có thể thử lại")
    _update_progress_hud()
    _queue_save()

## Dùng vật phẩm tiêu hao từ túi đồ.
func _use_item(item: ItemData) -> void:
    player.apply_food_effect(item)
    if item.effect.has("journal") and foraging != null:
        foraging.notes[item.id] = item.effect.journal
        _open_journal()
    if item.effect.get("map", false) and foraging != null:
        foraging.map_read = true
        foraging.refresh(Time.get_unix_time_from_system())
        foraging.update_map(r1_map, r2_map)
    if item.effect.has("skill_points"):
        char_stats.skill_points += int(item.effect.skill_points)
    char_stats.changed.emit()

func _make_label(text: String) -> Label:
    var label := Label.new()
    label.text = text
    label.theme_type_variation = &"MutedLabel"
    return label


func _collision_shape(shape: Shape3D, radius: float, height: float) -> CollisionShape3D:
    var collision := CollisionShape3D.new()
    collision.shape = shape
    if shape is CapsuleShape3D:
        var capsule := shape as CapsuleShape3D
        capsule.radius = radius
        capsule.height = height
    return collision


func _confirm_dungeon() -> void:
    if dungeon_cleared and instance_dungeon != null and instance_dungeon.offer_lighthouse_replay():
        return  # Endgame B5: Hải Đăng đã chinh phục → chọn Tinh Anh/Ác Mộng
    if quest_manager.get_status("ch1_return") != QuestManager.REWARDED or dungeon_cleared:
        _enter_dungeon()
        return
    var popup := ModalPopup.confirm(popup_layer, "Vào Hầm Hải Đăng", "Tiến trình sẽ được lưu tại cổng.", _enter_dungeon, "Vào hầm")
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())

func _enter_dungeon() -> void:
    Sfx.area(&"dungeon")
    if dungeon_cleared:
        _show_combat_text("Hầm Hải Đăng đã được chinh phục")
        return
    if quest_manager.get_status("ch1_return") != QuestManager.REWARDED:
        _show_combat_text("Hãy báo lại với Eira trước khi vào hầm")
        return
    if in_dungeon:
        return
    quest_manager.record_reach("lighthouse_gate")
    _grant_quest_reward("ch1_gate")
    in_dungeon = true
    _sync_overworld_spawns()
    _build_dungeon_arena()
    _set_dungeon_mood(true)
    var start: Vector3 = world_data.poi_position("dungeon_entry") + Vector3.UP * 0.65
    player.global_position = start
    player.velocity = Vector3.ZERO
    player.respawn_point = start
    player.move_bounds = world_data.region_bounds("dungeon_lighthouse")
    player.open_world = false
    if camera_rig != null:
        camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)
    player.invulnerable_time = 0.6
    _grant_quest_reward("ch1_room_1")
    _grant_quest_reward("ch1_room_2")
    var small_clear := quest_manager.get_status("ch1_room_1") == QuestManager.REWARDED
    var large_clear := quest_manager.get_status("ch1_room_2") == QuestManager.REWARDED
    # Saves from the wave-based arena already past the second fight keep that progress.
    dungeon_puzzle_solved = dungeon_puzzle_solved or large_clear
    dungeon_room = 3 if large_clear else (2 if small_clear else 1)
    resume_dungeon_room = 0
    _dungeon_encounter = ""
    _dungeon_presence = ""
    dungeon_root.set_room_visibility("combat_small")
    var puzzle_element := dungeon_root.puzzle_required_element(player.combat_element())
    dungeon_root.restore_puzzle(dungeon_puzzle_solved, puzzle_element)
    _build_dungeon_puzzle_hint(puzzle_element)
    dungeon_root.mark_chest(dungeon_reward_claimed)
    dungeon_root.set_gate_open("combat_small", small_clear)
    dungeon_root.set_gate_open("corridor", true)
    dungeon_root.set_gate_open("puzzle", dungeon_puzzle_solved)
    dungeon_root.set_gate_open("combat_large", large_clear)
    dungeon_root.set_gate_open("reward", large_clear and _boss_gate_unlocked)
    if not small_clear:
        _start_dungeon_combat("combat_small")
    _save_game()

func _update_dungeon_room() -> void:
    if dungeon_room == 3 and not _boss_gate_unlocked:
        var gate: Vector3 = dungeon_root.boss_gate_position()
        if _horizontal_distance(player.global_position, gate) < 1.65:
            _unlock_boss_gate()
    var room := dungeon_root.room_at(player.global_position, 0.85)
    if room.is_empty() or room == _dungeon_presence:
        return
    _dungeon_presence = room
    dungeon_root.set_room_visibility(room)
    dungeon_puzzle_hint.visible = room == "puzzle" and not dungeon_puzzle_solved
    # Reopen the approach when the player respawns at the dungeon entrance.
    if _dungeon_encounter == "combat_large":
        dungeon_root.set_gate_open("puzzle", room != "combat_large")
    elif _dungeon_encounter == "boss":
        dungeon_root.set_gate_open("reward", room != "boss")
    if room == "combat_large" and dungeon_room == 2 and dungeon_puzzle_solved and _dungeon_encounter.is_empty():
        dungeon_root.set_gate_open("puzzle", false, true)
        _start_dungeon_combat(room)
    elif room == "boss" and dungeon_room == 3 and _boss_gate_unlocked and _dungeon_encounter.is_empty() and not dungeon_cleared:
        _dungeon_encounter = room
        dungeon_root.set_gate_open("reward", false, true)
        _show_combat_text("VỆ BINH AETHER · PHÒNG BOSS")
        _spawn_dungeon_boss()

func _start_dungeon_combat(room_id: String) -> void:
    _dungeon_encounter = room_id
    var room_origin: Vector3 = dungeon_root.rooms[room_id].global_position
    var spec := dungeon_root.spec_for(room_id)
    var roster: Array = spec["enemies"]
    for index in roster.size():
        var spawn: Dictionary = roster[index]
        var at := room_origin + DungeonBuilder.as_position(spawn["at"]) + Vector3.UP * 0.5
        _create_enemy(str(spawn["id"]), at, maxi(2, char_stats.level), "%s_%d" % [room_id, index], "dungeon_enemy")
    _show_combat_text("PHÒNG CHIẾN ĐẤU NHỎ" if room_id == "combat_small" else "PHÒNG CHIẾN ĐẤU LỚN")

func _build_dungeon_arena() -> void:
    if is_instance_valid(dungeon_root):
        return
    var capture := has_meta("capture_region")
    dungeon_root = DungeonBuilder.new()
    dungeon_root.build(self, capture)
    if capture:
        return
    var exit_marker := Node3D.new()
    exit_marker.position = world_data.poi_position("dungeon_entry") - DUNGEON_ORIGIN + Vector3(3.7, 0, 0.6)
    dungeon_root.add_child(exit_marker)
    npcs.append({"node": exit_marker, "home_yaw": 0.0, "prompt": "Ra cổng hầm", "action": _leave_dungeon})
    npcs.append({"node": dungeon_root.chest, "home_yaw": 0.0, "prompt": "Mở rương Hải Đăng", "action": _claim_dungeon_reward})


## Ánh sáng trong hầm: tắt bớt nắng, ambient ấm tối, sương nâu.
func _set_dungeon_mood(inside: bool) -> void:
    if sun_light != null:
        sun_light.light_energy = 0.22 if inside else 1.0
        sun_light.light_color = Color("#FFF0D6")
    if world_environment != null:
        world_environment.background_mode = Environment.BG_COLOR if inside else Environment.BG_SKY
        world_environment.background_color = Color("#1B1418")
        world_environment.ambient_light_color = Color("#A07A68") if inside else Color("#8C91B8")
        world_environment.ambient_light_energy = 0.42 if inside else 0.32
        world_environment.fog_light_color = Color("#2A1E22") if inside else Color("#6E5C86")
        var fog: Vector3 = FOG_DUNGEON if inside else FOG_VILLAGE
        world_environment.fog_density = fog.x
        world_environment.fog_depth_begin = fog.y
        world_environment.fog_depth_end = fog.z

func _apply_sky(day: float) -> void:
    if sky_shader == null:
        return
    for key: String in SKY_DAY:
        var a: Variant = SKY_DUSK[key]
        var b: Variant = SKY_DAY[key]
        sky_shader.set_shader_parameter(key, (a as Color).lerp(b, day) if a is Color else lerpf(float(a), float(b), day))

func _update_forest_mood(delta: float, in_forest: bool, in_coast: bool = false, in_swamp: bool = false, in_peak: bool = false, in_highland: bool = false, in_mushroom: bool = false, in_snow: bool = false) -> void:
    var late_music: StringName = late.music_at(player.global_position)
    Sfx.area(late_music if late_music != &"" else &"swamp" if in_swamp else (&"coast" if in_coast else (&"forest" if in_forest else &"village")))
    _forest_light = move_toward(_forest_light, float(in_forest), delta * 1.4)
    _coast_light = move_toward(_coast_light, float(in_coast), delta * 1.4)
    # Rừng: nắng vàng ấm, bóng xanh trời, sương sáng (kiểu Stylized Nature MegaKit).
    var day: float = maxf(_forest_light, _coast_light)
    var day_before: float = _sky_day
    _sky_day = day
    if not is_equal_approx(day, day_before):
        _apply_sky(day)
    sun_light.light_color = Color("#FFF2D8").lerp(Color("#FFE9C2"), _forest_light).lerp(Color("#FFF3D4"), _coast_light)
    sun_light.light_energy = lerpf(lerpf(1.08, 1.24, _forest_light), 1.18, _coast_light)
    world_environment.ambient_light_color = Color("#89A0C8").lerp(Color("#9EC2E2"), _forest_light).lerp(Color("#94C4DE"), _coast_light)
    world_environment.ambient_light_energy = lerpf(lerpf(0.36, 0.46, _forest_light), 0.44, _coast_light)
    world_environment.adjustment_saturation = lerpf(lerpf(0.98, 1.03, _forest_light), 1.04, _coast_light)
    world_environment.fog_light_color = Color("#8598BC").lerp(Color("#C4DDEB"), _forest_light).lerp(Color("#B4DCE8"), _coast_light)
    var fog: Vector3 = FOG_VILLAGE.lerp(FOG_FOREST, _forest_light).lerp(FOG_COAST, _coast_light)
    if in_swamp:
        fog = Vector3(0.92, 15.0, 65.0)
        sun_light.light_energy = 0.53
        sun_light.light_color = Color("#BABFA6")
        world_environment.ambient_light_color = Color("#788D7E")
        world_environment.ambient_light_energy = 0.37
        world_environment.fog_light_color = Color("#637A70")
    _peak_light = move_toward(_peak_light, float(in_peak), delta * 1.2)
    if _peak_light > 0.0:
        # Núi: nắng trắng lạnh, bóng xanh lam, sương xa (nhìn xuống thung lũng).
        sun_light.light_color = sun_light.light_color.lerp(Color("#F2F6FF"), _peak_light)
        world_environment.ambient_light_color = world_environment.ambient_light_color.lerp(Color("#B4C8E6"), _peak_light)
        world_environment.fog_light_color = world_environment.fog_light_color.lerp(Color("#D3E2F2"), _peak_light)
        fog = fog.lerp(Vector3(0.6, 48.0, 150.0), _peak_light)
    _highland_light = move_toward(_highland_light, float(in_highland), delta * 1.2)
    if _highland_light > 0.0:
        # Cao nguyên: nắng chiều cam ấm, bóng tím, sương hồng xa.
        sun_light.light_color = sun_light.light_color.lerp(Color("#FFD2A0"), _highland_light)
        world_environment.ambient_light_color = world_environment.ambient_light_color.lerp(Color("#B39AB8"), _highland_light)
        world_environment.fog_light_color = world_environment.fog_light_color.lerp(Color("#E6B7A6"), _highland_light)
        fog = fog.lerp(Vector3(0.55, 50.0, 160.0), _highland_light)
    _mushroom_light = move_toward(_mushroom_light, float(in_mushroom), delta * 1.2)
    if _mushroom_light > 0.0:
        # Rừng nấm: nắng lọc tím qua tán nấm, bóng lam, sương tím gần (nấm phát sáng nổi bật).
        sun_light.light_color = sun_light.light_color.lerp(Color("#E2D6FF"), _mushroom_light)
        sun_light.light_energy = lerpf(sun_light.light_energy, 0.85, _mushroom_light)
        world_environment.ambient_light_color = world_environment.ambient_light_color.lerp(Color("#7C88B8"), _mushroom_light)
        world_environment.fog_light_color = world_environment.fog_light_color.lerp(Color("#4A3E70"), _mushroom_light)
        fog = fog.lerp(Vector3(0.45, 32.0, 120.0), _mushroom_light)
    _snow_light = move_toward(_snow_light, float(in_snow), delta * 1.2)
    if _snow_light > 0.0:
        # Đồng tuyết: nắng trắng xanh, bóng lam lạnh, sương tuyết trắng xa.
        sun_light.light_color = sun_light.light_color.lerp(Color("#E8F0FF"), _snow_light)
        sun_light.light_energy = lerpf(sun_light.light_energy, 0.78, _snow_light)
        world_environment.ambient_light_color = world_environment.ambient_light_color.lerp(Color("#7E93B4"), _snow_light)
        world_environment.fog_light_color = world_environment.fog_light_color.lerp(Color("#AEBFD4"), _snow_light)
        fog = fog.lerp(Vector3(0.6, 40.0, 140.0), _snow_light)
    fog = late.apply_mood(delta, player.global_position, sun_light, world_environment, fog)
    world_environment.fog_density = fog.x * (0.2 if story_complete else 1.0)
    world_environment.fog_depth_begin = fog.y
    world_environment.fog_depth_end = fog.z

func _leave_dungeon() -> void:
    if not in_dungeon:
        return
    for drop: Node3D in loot_nodes.duplicate():
        if is_instance_valid(drop) and dungeon_map.bounds.has_point(dungeon_map.local(drop.global_position)):
            if drop != _boss_weapon_node:
                _discard_drop(drop)
    in_dungeon = false
    _dungeon_encounter = ""
    dungeon_puzzle_hint.hide()
    dungeon_root.set_room_visibility("")
    for enemy: PrototypeEnemy in enemies.duplicate():
        _remove_enemy(enemy)
    if is_instance_valid(boss_frame):
        boss_frame.queue_free()
    _set_dungeon_mood(false)
    player.move_bounds = world_data.region_bounds("r0_village")
    player.open_world = true
    _restore_overworld_respawn()
    player.velocity = Vector3.ZERO
    player.global_position = dungeon_gate_position + Vector3(0.0, 0.4, 4.0)
    _place_boss_weapon(player.global_position + Vector3.FORWARD * 0.7)
    _load_forest_floor()
    _sync_overworld_spawns()
    SkillVFX.portal(self, player.global_position + Vector3(0, -1.0, -0.6), [Color("#B6F6FF"), Color("#2D748C")], 1.05, 1.6)
    if camera_rig != null:
        camera_rig.global_position = player.global_position + Vector3(0.0, 13.8, 16.4)
    _show_combat_text("Trở về rừng Lam Vụ")
    _queue_save()
    if quest_label != null:
        quest_label.text = _quest_text()

func _spawn_dungeon_boss() -> void:
    Sfx.stinger(&"boss_intro")
    Sfx.area(&"boss")
    var boss := PrototypeEnemy.new()
    boss.name = "Aether_Colossus"
    boss.enemy_name = "Vệ Binh Aether"
    boss.archetype_id = "stone_sentinel"
    boss.rank = "boss"
    boss.enemy_level = maxi(4, char_stats.level + 1)
    var stats: Dictionary = EnemyDB.scaled_stats(boss.archetype_id, boss.enemy_level, boss.rank)
    boss.maximum_health = float(stats.hp)
    boss.health = boss.maximum_health
    boss.attack_damage = float(stats.attack)
    boss.exp_reward = 180
    boss.spawn_index = -1
    boss.set_meta("lighthouse_boss", true)
    var guardian := str(dungeon_root.spec_for("boss")["boss"])
    boss.position = world_data.poi_position(guardian) + Vector3.UP * 0.5
    add_child(boss)
    boss.build_body()
    boss.setup(player)
    boss.awakened = true
    boss.defeated.connect(_on_enemy_defeated)
    boss.phase_changed.connect(_on_boss_phase)
    boss.skill_damage_applied.connect(_on_enemy_skill_hit)
    boss.guards_requested.connect(_summon_boss_guards)
    boss.element_hit_number.connect(_on_damage_number)
    enemies.append(boss)
    _attach_boss_frame(boss, "VỆ BINH AETHER  ·  PHA 1")

## Thanh máu boss cố định giữa mép trên màn hình (khung gỗ + tên + pha).
func _attach_boss_frame(boss: PrototypeEnemy, title: String) -> void:
    boss_frame = PanelContainer.new()
    boss_frame.name = "BossFrame"
    boss_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    boss_frame.add_theme_stylebox_override("panel", CozyTheme.wood_panel(14))
    boss_frame.anchor_left = 0.5
    boss_frame.anchor_right = 0.5
    boss_frame.offset_left = -360.0
    boss_frame.offset_right = 360.0
    boss_frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
    boss_frame.offset_top = 92.0
    hud_layer.add_child(boss_frame)
    if breakthrough_button != null:
        breakthrough_button.visible = false  # tránh bị khung boss đè; hiện lại ở lần làm mới HUD sau trận
    var col := VBoxContainer.new()
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_theme_constant_override("separation", 4)
    boss_frame.add_child(col)
    boss_name_label = CozyTheme.label_style(Label.new(), 26, CozyTheme.CREAM, true, 6)
    boss_name_label.text = title
    boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(boss_name_label)
    var hp := ProgressBar.new()
    hp.name = "BossHealth"
    hp.custom_minimum_size = Vector2(680.0, 28.0)
    hp.max_value = boss.maximum_health
    hp.value = boss.health
    hp.show_percentage = false
    hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hp.set_meta("fixed_hud", true)
    hp.add_theme_stylebox_override("fill", CozyTheme.bar_box("red"))
    hp.add_theme_stylebox_override("background", CozyTheme.bar_box("back"))
    col.add_child(hp)
    enemy_health_bars[boss] = hp
    boss.health_bar = hp
    EnemyElementOverlay.new().attach(hp, boss)
    _fit_boss_frame()

## fixC: khung boss căn giữa trên cùng không bao giờ lấn sang thẻ nhân vật (PlayerStatusBg) bên trái —
## màn hẹp (vd 1280 hay có lề an toàn) thì thu hẹp đối xứng quanh tâm; màn rộng vẫn 720.
func _fit_boss_frame() -> void:
    if not is_instance_valid(boss_frame):
        return
    var half: float = 360.0
    var status_bg := hud_root.get_node_or_null("PlayerStatusBg") as Control if hud_root != null else null
    if status_bg != null:
        var view_w: float = get_viewport().get_visible_rect().size.x
        var status_right: float = status_bg.get_global_rect().end.x
        half = clampf(view_w * 0.5 - status_right - 14.0, 220.0, 360.0)
    boss_frame.offset_left = -half
    boss_frame.offset_right = half
    var hp := boss_frame.find_child("BossHealth", true, false) as ProgressBar
    if hp != null:
        hp.custom_minimum_size.x = maxf(160.0, half * 2.0 - 40.0)

func _on_dungeon_strike(origin: Vector3, direction: Vector3, reach: float, area: bool, element: String) -> void:
    if not in_dungeon or dungeon_room != 2 or dungeon_puzzle_solved:
        return
    var torch_result := dungeon_root.strike_torch(origin, direction, reach, area, element,
        dungeon_root.puzzle_required_element(player.combat_element()))
    match torch_result:
        DungeonBuilder.TorchStrike.WRONG_ELEMENT:
            _show_dungeon_puzzle_feedback("Sai nguyên tố")
        DungeonBuilder.TorchStrike.WRONG_ORDER:
            _show_dungeon_puzzle_feedback("Sai thứ tự")
        DungeonBuilder.TorchStrike.LIT:
            _dungeon_puzzle_feedback.hide()
        DungeonBuilder.TorchStrike.SOLVED:
            dungeon_puzzle_solved = true
            dungeon_puzzle_hint.hide()
            dungeon_root.set_gate_open("puzzle", true, true)
            _show_combat_text("Ba ngọn đuốc đã sáng · cửa mở")
            _save_game()

func _build_dungeon_puzzle_hint(element: String) -> void:
    if is_instance_valid(dungeon_puzzle_hint):
        dungeon_puzzle_hint.queue_free()
    dungeon_puzzle_hint = PanelContainer.new()
    dungeon_puzzle_hint.name = "DungeonPuzzleHint"
    dungeon_puzzle_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dungeon_puzzle_hint.add_theme_stylebox_override("panel", CozyTheme.parchment_panel(16))
    dungeon_puzzle_hint.hide()
    _set_hud_rect(dungeon_puzzle_hint, 0.5, 1.0, 0.5, 1.0, -255.0, -160.0, 255.0, -64.0)
    hud_root.add_child(dungeon_puzzle_hint)
    var column := VBoxContainer.new()
    column.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dungeon_puzzle_hint.add_child(column)
    var row := HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 10)
    column.add_child(row)
    row.add_child(CozyTheme.label_style(_label_text("Dùng đòn"), 26, CozyTheme.INK))
    var pill := CozyTheme.element_pill(element, 24)
    pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(pill)
    row.add_child(CozyTheme.label_style(_label_text("lên đuốc " + dungeon_root.puzzle_order_text()), 26, CozyTheme.INK))
    _dungeon_puzzle_feedback = CozyTheme.label_style(Label.new(), 22, Color("#8D3025"))
    _dungeon_puzzle_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _dungeon_puzzle_feedback.hide()
    column.add_child(_dungeon_puzzle_feedback)

func _show_dungeon_puzzle_feedback(message: String) -> void:
    if _dungeon_puzzle_feedback_tween != null:
        _dungeon_puzzle_feedback_tween.kill()
    _dungeon_puzzle_feedback.text = message
    _dungeon_puzzle_feedback.show()
    _dungeon_puzzle_feedback_tween = _dungeon_puzzle_feedback.create_tween()
    _dungeon_puzzle_feedback_tween.tween_interval(1.65)
    _dungeon_puzzle_feedback_tween.tween_callback(_dungeon_puzzle_feedback.hide)

func _claim_dungeon_reward() -> void:
    if not in_dungeon or dungeon_room != 3 or dungeon_reward_claimed:
        return
    if dungeon_root.room_at(player.global_position) != "reward" or player.global_position.distance_to(dungeon_root.chest.global_position) > 4.2:
        return
    if not _use_chest_key("key_gold"):
        return
    var reward: Dictionary = dungeon_root.spec_for("reward")["reward"]
    var item := ItemDB.get_item(str(reward["item"]))
    dungeon_reward_claimed = true
    dungeon_root.mark_chest(true, true)
    Sfx.at(&"chest_open", player.global_position)
    char_stats.add_item(item)
    _treasure_reward("lighthouse_chest", dungeon_root.chest.global_position, 60, "ring_light")
    _treasure_reward("lighthouse_chest_gem", dungeon_root.chest.global_position, 0, "gem_light")
    _show_combat_text("Rương thưởng · " + item.item_name)
    _save_game()

func _on_dungeon_enemy_defeated(enemy: PrototypeEnemy) -> void:
    enemies.erase(enemy)
    if _dungeon_encounter.is_empty() or enemies.any(func(other: PrototypeEnemy) -> bool:
        return is_instance_valid(other) and not other.dead and other.has_meta("dungeon_enemy")
    ):
        return
    var room_id := _dungeon_encounter
    _dungeon_encounter = ""
    dungeon_room += 1
    quest_manager.record_dungeon_clear(room_id)
    _grant_quest_reward(str(dungeon_root.spec_for(room_id)["quest"]))
    dungeon_root.set_gate_open(room_id, true, true)
    if room_id == "combat_large":
        dungeon_root.set_gate_open("puzzle", true)
        char_stats.add_item(ItemDB.get_item("key_gold"))
        char_stats.add_item(ItemDB.get_item("key_skeleton"))
        _show_combat_text("Tinh anh đánh rơi chìa vàng và chìa xương")
    _save_game()

func _summon_boss_guards(boss: PrototypeEnemy) -> void:
    var shielded_index := randi_range(0, 1)
    var shield := Elements.shield_profile("summon")
    var elements: Array = shield["elements"]
    for i in mini(2, PrototypeEnemy.MAX_ACTIVE - enemies.size()):
        var at := boss.summon_portal_position(i) + Vector3.UP * 0.5
        var guard := _create_enemy("bone_guard" if i == 0 else "bone_rogue", at, maxi(2, char_stats.level),
            "BossGuard_%d" % i, "boss_guard")
        guard.maximum_health = 260.0
        guard.health = 260.0
        guard.attack_damage = 14.0
        guard.health_bar.max_value = 260.0
        guard.health_bar.value = 260.0
        if i == shielded_index:
            guard.set_element_shield(str(elements.pick_random()), float(shield["hp"]))
        guard.set_physics_process(false)
        guard.visual.play("Skeletons_Walking")
        var exit_portal := guard.create_tween()
        exit_portal.tween_property(guard, "global_position:z", at.z + 0.85, 0.42)
        exit_portal.tween_callback(func(): guard.set_physics_process(true))

func _on_enemy_skill_hit(_id: String, _amount: float) -> void:
    _camera_shake_time = 0.18
    _camera_shake_strength = 0.14

func _on_boss_phase(phase: int) -> void:
    var color := Color("#B07CFF") if phase == 2 else Color("#FF8A5B")
    SkillVFXScript.shockwave(self, player.global_position, color, 4.5, 0.7)
    SkillVFXScript.burst(self, player.global_position + Vector3.UP * 0.4, color, 28, 0.75)
    _show_combat_text("VỆ BINH AETHER · PHA %d" % phase)
    if is_instance_valid(boss_name_label):
        boss_name_label.text = "VỆ BINH AETHER  ·  PHA %d" % phase

func _finish_dungeon(enemy: PrototypeEnemy) -> void:
    _dungeon_encounter = ""
    _season_record("dungeon_clear")  # Season pass C2
    dungeon_root.set_gate_open("reward", true, true)
    if is_instance_valid(boss_frame):
        boss_frame.queue_free()
    enemies.erase(enemy)
    for other in enemies.duplicate():
        if is_instance_valid(other) and other.has_meta("boss_guard"):
            enemies.erase(other)
            var bar: ProgressBar = enemy_health_bars.get(other)
            if is_instance_valid(bar):
                bar.queue_free()
            enemy_health_bars.erase(other)
            other.queue_free()
    quest_manager.record_boss_defeat("aether_guardian")
    _grant_quest_reward("ch1_boss")
    _show_combat_text("Hầm Hải Đăng đã được chinh phục")
    var reward := ModalPopup.open(popup_layer, "Hầm Hải Đăng đã được chinh phục", 760)
    reward.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    reward.body.add_child(_make_label("Hãy mang tin về Vệ Binh Aether cho Eira."))
    reward.add_action("Nhặt chiến lợi phẩm", Callable(), true)
    reward.add_action("Ra cổng hầm", _leave_dungeon)
    _save_game()

## NPC tương tác được: {node, home_yaw, prompt, action}
var npcs: Array[Dictionary] = []
var _current_npc: Dictionary = {}
## NPC đang có nhiệm vụ cho bản đồ: [{"at": Vector3, "turn_in": bool}], làm mới 4 lần/giây.
var quest_npc_marks: Array[Dictionary] = []
var _quest_mark_clock: float = 0.0
const QUEST_MARK_GOLD := Color("#FFD23F")
const QUEST_MARK_TURN_IN := Color("#7FE3FF")

## Dấu !/? trên đầu NPC: to, vàng, viền đậm, nhìn xuyên vật cản để thấy từ xa. NPC chưa có dấu
## (vd. Elf Dẫn Đường đầm lầy) được gắn tự động ngay trên đỉnh mô hình.
func _quest_marker_for(n: Dictionary) -> Label3D:
    var marker: Label3D = n.get("quest_marker")
    var node: Node3D = n.node
    if marker == null or not is_instance_valid(marker):
        marker = Label3D.new()
        marker.name = "QuestMarker"
        marker.position.y = 6.0
        node.add_child(marker)
        n["quest_marker"] = marker
    if not marker.has_meta("quest_styled"):
        # Ngay trên đỉnh mô hình (và trên bảng tên), không cao hơn chỗ builder đặt sẵn.
        var top: float = 0.0
        for vi: Node in node.find_children("*", "VisualInstance3D", true, false):
            if not (vi as Node3D).visible or vi.name == "QuestMarker":
                continue
            var to_npc: Transform3D = marker.get_parent().global_transform.affine_inverse() * (vi as Node3D).global_transform
            var end_y: float = (to_npc * (vi as VisualInstance3D).get_aabb()).end.y
            top = maxf(top, end_y + (0.45 if vi is Label3D else 0.85))
        if top > 0.5:
            marker.position.y = minf(marker.position.y, top)
        marker.set_meta("quest_styled", true)
        marker.set_meta("base_y", marker.position.y)
        marker.font_size = 120
        marker.pixel_size = 0.016
        marker.outline_size = 36
        marker.outline_modulate = Color("#3A2410")
        marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
        marker.no_depth_test = true
        marker.render_priority = 10
        marker.outline_render_priority = 9
        marker.fixed_size = false
        # NPC có bảng tên cỡ màn hình: dấu !/? cũng cỡ màn hình, đặt ngay trên bảng tên (không đè chữ
        # khi camera nhìn từ trên xuống).
        var tag: Label3D = n.get("name_tag")
        if tag != null and is_instance_valid(tag):
            marker.fixed_size = true
            marker.pixel_size = 0.0008
            marker.font_size = 84
            marker.outline_size = 24
            marker.position.y = tag.position.y
            marker.offset = Vector2(0.0, 96.0)
            marker.set_meta("base_y", marker.position.y)
    return marker


## NPC quay mặt về người chơi; nút tương tác theo NPC gần nhất (bán kính 4m).
func _update_npcs(delta: float) -> void:
    if village_root != null:
        var boss_status := quest_manager.get_status("ch1_boss")
        village_root.update_life(delta, player.global_position,
            boss_status in [QuestManager.COMPLETED, QuestManager.REWARDED],
            dialogue_overlay == null and character_menu == null)
    if _r2_root != null:
        r2_root.update_life(delta, player.global_position, dialogue_overlay == null and character_menu == null)
    var nearest: Dictionary = {}
    var best := 4.0
    _quest_mark_clock -= delta
    # delta = 0 là lời gọi cập nhật tức thì (test/sau hội thoại), luôn làm mới dấu.
    var refresh_marks: bool = _quest_mark_clock <= 0.0 or delta == 0.0
    if refresh_marks:
        _quest_mark_clock = 0.25
        quest_npc_marks.clear()
        # Bản đồ cần cả NPC ở vùng đang ẩn (ngoài tầm), nên tính riêng, không lọc theo hiển thị.
        for n: Dictionary in npcs:
            var npc_name: String = str(n.get("npc_name", ""))
            var qid: String = "" if npc_name.is_empty() or (n.node as Node3D).get_meta("claimed", false) else _npc_quest(npc_name)
            n["quest_id"] = qid
            if not qid.is_empty():
                quest_npc_marks.append({"at": (n.node as Node3D).global_position,
                    "turn_in": quest_manager.get_status(qid) == QuestManager.COMPLETED})
    for n: Dictionary in npcs:
        var node: Node3D = n.node
        if not node.is_visible_in_tree() or node.get_meta("claimed", false):
            continue
        if in_dungeon and (dungeon_root == null or not dungeon_root.is_ancestor_of(node)):
            continue
        if instance_dungeon != null and instance_dungeon.active() and not instance_dungeon.owns(node):
            continue
        var to_player := player.global_position - node.global_position
        to_player.y = 0.0
        var d := to_player.length()
        if n.has("home_yaw"):
            var target_y: float = n.home_yaw
            if d <= 6.0:
                target_y = atan2(to_player.x, to_player.z)
            node.rotation.y = lerp_angle(node.rotation.y, target_y, minf(delta * 5.0, 1.0))
        if refresh_marks:
            var id: String = str(n.get("quest_id", ""))
            var marker: Label3D = n.get("quest_marker")
            if not id.is_empty() or marker != null:
                marker = _quest_marker_for(n)
                var turn_in: bool = quest_manager.get_status(id) == QuestManager.COMPLETED
                marker.visible = d < 45.0 and not id.is_empty()
                marker.text = "?" if turn_in else "!"
                marker.modulate = QUEST_MARK_TURN_IN if turn_in else QUEST_MARK_GOLD
        var shown: Label3D = n.get("quest_marker")
        if shown != null and shown.visible and shown.has_meta("base_y"):
            shown.position.y = float(shown.get_meta("base_y")) + sin(Time.get_ticks_msec() * 0.004) * 0.12
        # FTUE Đợt A: không bật "Hái …"/"Nói chuyện" quanh chỗ đứng mở màn khi ch0 đang chạy.
        if d < best and (not in_dungeon or node != dungeon_root.chest or not dungeon_reward_claimed) \
                and (ftue == null or not ftue.hides_interaction(node)):
            best = d
            nearest = n
    _current_npc = nearest
    if npc_prompt != null:
        npc_prompt.visible = not nearest.is_empty()
        if not nearest.is_empty():
            npc_prompt.text = nearest.prompt

func _interact() -> void:
    if not _current_npc.is_empty() and character_menu == null and dialogue_overlay == null:
        # Người dạy Bí Thuật: học ngay khi nói chuyện (nếu đã xong nhiệm vụ yêu cầu), rồi vẫn mở hội thoại.
        if mystic_caches != null:
            mystic_caches.try_teach(str(_current_npc.get("npc_name", "")))
        var action: Callable = _current_npc.action
        if action.is_valid():
            action.call()

## Sổ Tay Quái Vật + tiến độ ủy thác (bỏ qua quân triệu hồi/hộ vệ trùm để không cày được).
func _record_bestiary(enemy: PrototypeEnemy) -> void:
    if enemy.has_meta("summoned_minion") or enemy.has_meta("boss_guard") or enemy.has_meta("inner_demon"):
        return
    var tier: int = char_stats.record_bestiary_kill(enemy.archetype_id)
    if tier > 0:
        var species: String = CharacterStats.bestiary_species(enemy.archetype_id)
        _show_progress_banner("Sổ Tay · %s bậc %d" % [str(EnemyDB.get_def(species).get("name", species)), tier])
    if bounty_boards != null:
        bounty_boards.on_kill(enemy)


func _achievement_metrics() -> Dictionary:
    var metrics: Dictionary = {"level": char_stats.level}
    var kills: int = 0
    var species: int = 0
    var mastered: int = 0
    for key: String in char_stats.bestiary_kills:
        kills += int(char_stats.bestiary_kills[key])
        var tier: int = char_stats.bestiary_tier(key)
        species += int(tier > 0)
        mastered += int(tier >= CharacterStats.BESTIARY_TIERS.size())
    metrics["kills_total"] = kills
    metrics["bestiary_species"] = species
    metrics["bestiary_master"] = mastered
    var distinct: int = 0
    var clears: int = 0
    if instance_dungeon != null:
        for key: String in instance_dungeon.clears:
            distinct += int(int(instance_dungeon.clears[key]) > 0)
            clears += int(instance_dungeon.clears[key])
    metrics["dungeons_distinct"] = distinct
    metrics["dungeon_clears"] = clears
    metrics["crystals"] = aether_crystals.crystals_found.size() if aether_crystals != null else 0
    var learned: int = 0
    for key: String in char_stats.mystic_skills:
        learned += int(bool(char_stats.mystic_skills[key]))
    metrics["mystic_learned"] = learned
    if mystic_caches != null:
        metrics["caches"] = mystic_caches.claimed.size()
        metrics["caches_all"] = int(mystic_caches.claimed.size() >= mystic_caches.nodes.size() and not mystic_caches.nodes.is_empty())
    var stars: int = 0
    for key: String in char_stats.constellation_stars:
        stars += int(char_stats.constellation_stars[key])
    metrics["stars"] = stars
    var weapon: Variant = char_stats.equipped.get("weapon")
    metrics["refine_max"] = int((weapon as Dictionary).get("plus", 0)) if weapon is Dictionary else 0
    if bounty_boards != null:
        metrics["contracts_total"] = bounty_boards.total_done()
        metrics["reputation_max_tier"] = bounty_boards.max_tier()
    var fish: int = 0
    for key: String in char_stats.fishing_catches:
        fish += int(char_stats.fishing_catches[key])
    metrics["fish"] = fish
    metrics["spire_floor"] = _endgame_spire_floor()  # Endgame B5: mốc Tháp Aether
    metrics["boss_rush_tier"] = int(boss_rush.highest_tier) if boss_rush != null else 0
    metrics["pact_marks"] = int(abyss_pact.total_marks()) if abyss_pact != null else 0
    metrics["star_level"] = char_stats.star_level
    metrics["pets_owned"] = PetsDB.owned_count()
    metrics["pet_bond"] = PetsDB.best_level()
    for value: Variant in Achievements.defs():
        var metric: String = str((value as Dictionary)["metric"])
        if metric.begins_with("quest:"):
            var status: String = quest_manager.get_status(metric.trim_prefix("quest:"))
            metrics[metric] = int(status in [QuestManager.COMPLETED, QuestManager.REWARDED])
    _story_metrics(metrics)  # Story B1: danh hiệu từ cốt truyện/lựa chọn
    return metrics


func _check_achievements() -> void:
    if training_mode:
        return  # Phòng Tập đẩy cấp lên 30 giả: không tính thành tựu (bảng thông báo che hiệu ứng khi thử chiêu).
    var fresh: Array[Dictionary] = Achievements.evaluate(char_stats, _achievement_metrics())
    for definition: Dictionary in fresh:
        var reward: Dictionary = definition.get("reward", {})
        char_stats.gold += int(reward.get("gold", 0))
        for item_id: Variant in reward.get("items", []):
            char_stats.add_item(ItemDB.get_item(str(item_id)))
        _show_progress_banner("Thành Tựu · %s" % str(definition["name"]))
    if not fresh.is_empty():
        char_stats.changed.emit()
        _queue_save()


## Save cũ chưa có tên: hỏi tên một lần.
func _ask_player_name() -> void:
    if popup_layer == null:
        return
    _set_hud_visible(false)
    get_tree().paused = true
    var entry := NameEntry.open(popup_layer, str(char_stats.character_def().get("name", "")))
    entry.confirmed.connect(func(player_name: String) -> void:
        char_stats.player_name = player_name
        get_tree().paused = false
        _set_hud_visible(true)
        _update_progress_hud()
        _save_game())


## Hiệu ứng thế giới của Bí Thuật đã học: hiện Rương Ẩn, mặt nước sâu R5 đi được.
func _apply_mystic_world_state() -> void:
    if mystic_caches != null:
        mystic_caches.refresh()
    if _r5_root != null:
        r5_root.set_water_walk(bool(char_stats.mystic_skills.get("water_walk", false)))


func _register_stables() -> void:
    var at: Vector3 = world_data.poi_position("stables")
    if not at.is_finite():
        return
    var marker := Node3D.new()
    marker.name = "StablesInteraction"
    marker.position = at + Vector3(0.0, 0.0, 2.5)
    add_child(marker)
    npcs.append({"node": marker, "prompt": "Chuồng ngựa", "action": func() -> void:
        if mystic_caches != null:
            mystic_caches.try_teach_stables()})


func _restore_overworld_respawn() -> void:
    var shrine: Dictionary = world_data.poi(_coast_shrine)
    if not Release.region(str(shrine.get("region", ""))):
        shrine = {}
    if _coast_unlocked() and shrine.get("region") == COAST and shrine.get("type") == "shrine":
        player.respawn_point = r2_root.shrine_respawn(_coast_shrine)
    elif shrine.get("region") == ISLES and shrine.get("type") == "shrine":
        player.respawn_point = r5_root.shrine_respawn(_coast_shrine)
    elif shrine.get("region") == SANCTUARY and shrine.get("type") == "shrine":
        player.respawn_point = r6_root.shrine_respawn(_coast_shrine)
    elif shrine.get("region") == HIGHLAND and shrine.get("type") == "shrine":
        player.respawn_point = r7_root.shrine_respawn(_coast_shrine)
    elif shrine.get("region") == MUSHROOM and shrine.get("type") == "shrine":
        player.respawn_point = r8_root.shrine_respawn(_coast_shrine)
    elif shrine.get("region") == SNOWFIELD and shrine.get("type") == "shrine":
        player.respawn_point = r9_root.shrine_respawn(_coast_shrine)
    elif late.has(str(shrine.get("region", ""))) and shrine.get("type") == "shrine":
        player.respawn_point = _ensure_region_built(str(shrine["region"])).shrine_respawn(_coast_shrine)
    else:
        player.respawn_point = village_root.shrine_respawn_point() if _shrine_activated else world_data.poi_position("village_spawn")

func _use_coast_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = r2_root.shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _use_chest_key(key: String) -> bool:
    if char_stats.consume(key, 1):
        return true
    _show_combat_text("Cần " + ItemDB.get_item(key).item_name.to_lower())
    return false


func _unlock_boss_gate() -> bool:
    if not in_dungeon or dungeon_room != 3 or _boss_gate_unlocked or char_stats.count_of("key_skeleton") == 0:
        return false
    char_stats.consume("key_skeleton", 1)
    _boss_gate_unlocked = true
    dungeon_root.set_gate_open("reward", true, true)
    _show_combat_text("Đã mở cửa bằng chìa xương")
    _save_game()
    return true


func _collect_aether_crystal(id: String) -> void:
    var crystal: Node3D = aether_crystals.nodes.get(id)
    if in_instance() or crystal == null or player.global_position.distance_to(crystal.global_position) > 4.5:
        return
    if not aether_crystals.collect(id, char_stats):
        return
    aether_crystals.update_map([r1_map, r2_map, r3_map, r4_map, r5_map, r6_map, r7_map, r8_map, r9_map] + late.map_list())
    _show_combat_text("Tinh Thể Aether %d/%d · +1 điểm sao" % [aether_crystals.crystals_found.size(), aether_crystals.nodes.size()])
    _save_game()


func _harvest(id: String) -> void:
    var node: Node3D = foraging.nodes.get(id)
    var entry: Array = foraging.point(id)
    var now: float = Time.get_unix_time_from_system()
    if _gathering or node == null or not node.visible or entry.is_empty() or not foraging.available(id, now):
        return
    if player.global_position.distance_to(node.global_position) > 4.5:
        return
    var tool: String = str(entry[6])
    if not tool.is_empty():
        var family: String = tool.get_slice("_", 1)
        if not char_stats.inventory.any(func(owned: Dictionary) -> bool: return owned.item.id.begins_with("rpg_" + family + "_")):
            _show_combat_text("Cần " + ItemDB.get_item(tool).item_name.to_lower())
            return
        _gathering = true
        player_visual.clear_weapons()
        ItemModels.hold(player_visual, tool)
        player.begin_gathering(tool)
        await get_tree().create_timer(0.80, false).timeout
        player.end_gathering()
        _gathering = false
        _shown_weapon_signature.clear()
        _sync_weapon_visual()
        if player.global_position.distance_to(node.global_position) > 4.5:
            return
    foraging.mark_harvested(id, Time.get_unix_time_from_system())
    var item_id: String = str(entry[4])
    if int(entry[7]) > 0:
        _treasure_reward(id, node.global_position, int(entry[7]), item_id)
        foraging.update_map(r1_map, r2_map)
        _show_combat_text("Đã đào thấy kho báu")
    else:
        var amount: int = 2 if pets != null and pets.lucky("gather") else 1
        char_stats.add_item(ItemDB.get_item(item_id), amount)
        _show_combat_text("Thu thập · " + ItemDB.get_item(item_id).item_name + (" ×2" if amount > 1 else ""))
    _save_game()


func _claim_forest_chest(id: String) -> void:
    if foraging.claims.has(id):
        return
    var node: Node3D = foraging.nodes.get(id)
    if node == null or player.global_position.distance_to(node.global_position) > 4.5:
        return
    if _growth_by_chest.has(id):
        _show_combat_text("Dùng Ấn Lửa để đốt dây leo")
        return
    var spec: Array = foraging.chest_spec(id)
    if spec.is_empty() or not _use_chest_key("key_basic"):
        return
    foraging.claims[id] = true
    node.set_meta("claimed", true)
    var chest: TreasureChest = node.get_child(0) as TreasureChest
    chest.set_open(true, true)
    _treasure_reward(id, node.global_position, int(spec[4]), str(spec[3]))
    _drop_chest_fragments(id, node.global_position, FOREST)
    _treasure_reward(id + "_extra", node.global_position, 0, "scroll_note" if id == "forest_chest_01" else "ring_silver")
    Sfx.at(&"chest_open", node.global_position)
    _save_game()

func _talk_swamp_elf(id: String, message: String) -> void:
    if id == "swamp_elf_guide":
        quest_manager.record_reach("swamp_road")
        _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))
    else:
        _show_combat_text(message)
        if not bool(char_stats.mystic_skills.get("fire_seal", false)):
            char_stats.learn_mystic_skill("fire_seal")
            _show_combat_text("Đã học Ấn Lửa · Dùng để đốt dây leo và bụi gai")

func _talk_peak_npc(id: String) -> void:
    var message := "Gió trên đèo lạnh thấu xương. Hãy dừng chân bên đống lửa." if id == "peak_scout" else "Khi trời quang, ta vẫn đọc được những vì sao trên đỉnh."
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))

func _on_peak_mirrors_solved() -> void:
    peak_mirrors_solved = true
    quest_manager.record_event("solve", "peak_mirrors")
    _show_combat_text("Ánh sao đã chạm đến pha lê trên cổng.")
    _queue_save()

func _kraken_unlocked() -> bool:
    var quest: Dictionary = quest_manager.get_quest("ch5_kraken")
    if quest.is_empty():
        return true
    return quest_manager.get_status("ch5_kraken") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]


func _twin_gods_unlocked() -> bool:
    if _r6_root == null or not r6_root.both_altars_lit():
        return false
    return quest_manager.get_quest("ch6_boss").is_empty() or quest_manager.get_status("ch6_boss") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]


func _summit_unlocked() -> bool:
    return quest_manager.get_status("ch4_summit") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]

func _set_summit_seal() -> void:
    if _r4_root != null:
        r4_root.set_summit_seal(_summit_unlocked())
        var exit: Vector3 = r4_root.seal_exit_for(player.global_position)
        if exit.is_finite():
            player.global_position = exit

var _peak_light: float = 0.0
var _highland_light: float = 0.0
var _mushroom_light: float = 0.0
var _snow_light: float = 0.0


func _claim_peak_chest(id: String) -> void:
    if _r4_root == null or not r4_root.chests.has(id):
        return
    var chest: TreasureChest = r4_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    var reward_id: String = ["ore_gold", "aether_shard", "scroll_map", "potion_warmth"][int(id.trim_prefix("peak_chest_").to_int()) % 4]
    if ItemDB.get_item(reward_id) == null:
        reward_id = "ore_gold"
    char_stats.add_item(ItemDB.get_item(reward_id))
    _treasure_reward(id, chest.global_position, 26, "scroll_note")
    _drop_chest_fragments(id, chest.global_position, PEAK)
    _show_combat_text("Rương trên núi · " + ItemDB.get_item(reward_id).item_name)
    _save_game()


func _claim_swamp_chest(id: String) -> void:
    if _r3_root == null or not r3_root.chests.has(id):
        return
    var chest: TreasureChest = r3_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if _growth_by_chest.has(id):
        _show_combat_text("Dùng Ấn Lửa để đốt dây leo")
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    var reward_id: String = ["gem_wood", "gem_earth", "scroll_map", "food_mushroom"][int(id.trim_prefix("swamp_chest_").to_int()) % 4]
    char_stats.add_item(ItemDB.get_item(reward_id))
    _treasure_reward(id, chest.global_position, 18, "gem_wood" if reward_id.begins_with("gem_") else "scroll_note")
    _drop_chest_fragments(id, chest.global_position, SWAMP)
    _show_combat_text("Rương đầm lầy · " + ItemDB.get_item(reward_id).item_name)
    _save_game()


func _claim_coast_poi(id: String) -> void:
    if _coast_claims.has(id) or not r2_root._claim_nodes.has(id):
        return
    var poi: Dictionary = world_data.poi(id)
    if poi.is_empty():
        return
    if poi.type == "resource" and quest_manager.get_status("side_coast_seawall") != QuestManager.ACTIVE:
        _show_combat_text("Hãy hỏi Liesel ở trang trại về vật liệu xây đê")
        return
    if id in FoodTreasure.LOCKED_COAST_CHESTS and not _use_chest_key("key_basic"):
        return
    _coast_claims[id] = true
    r2_root.restore_claims(_coast_claims, id)
    var at: Vector3 = r2_root._claim_nodes[id].global_position
    if poi.type == "chest":
        _treasure_reward(id, at, int(poi.gold), str(poi.item_id))
        _drop_chest_fragments(id, at, COAST)
        var extra: String = "scroll_map" if id == "coast_chest_01" else ("ring_silver" if id in FoodTreasure.LOCKED_COAST_CHESTS else "shard_water")
        _treasure_reward(id + "_extra", at, 0, extra)
        Sfx.at(&"chest_open", at)
    else:
        quest_manager.record_collect(id)
        Sfx.at(&"item_pickup", at)
        _show_combat_text("Đã thu thập · " + str(poi.name))
    _save_game()


func _use_village_shrine(at: Vector3) -> void:
    _shrine_activated = true
    _coast_shrine = ""
    player.respawn_point = at
    _heal_at_shrine("Đền Lam Vụ")

func _heal_at_shrine(title: String) -> void:
    player.health = player.max_health
    player.health_changed.emit(player.health, player.max_health)
    _save_game()
    Sfx.ui(&"quest_complete")
    _show_combat_text(title + " · Đã hồi máu và lưu")

var shop_menu: ShopMenu

func _start_fishing(region: String) -> void:
    if get_tree().paused or popup_layer.get_child_count() > 0:
        return
    if not Fishing.has_rod(char_stats):
        _show_combat_text("Bạn cần Cần Câu Gỗ")
        return
    var catch_row: Array = fishing.roll_fish(region)
    if catch_row.is_empty():
        return
    var item_id: String = str(catch_row[0])
    var game: FishingMinigame = FishingMinigame.new()
    _set_hud_visible(false)
    player.set_move_input(Vector2.ZERO)
    get_tree().paused = true
    popup_layer.add_child(game)
    game.finished.connect(func(success: bool) -> void:
        if success:
            char_stats.record_fishing_catch(item_id)
            _season_record("fish")  # Season pass C2
            var message: String = "Đã câu được " + ItemDB.get_item(item_id).item_name
            if pets != null and pets.lucky("fishing"):
                char_stats.add_item(ItemDB.get_item(item_id))
                message += " ×2"
            if _fragment_rng.randf() < 0.03:
                var fragment: ItemData = ItemDB.get_item(FragmentDB.pick(region, _fragment_rng, "jewel"))
                if fragment != null:
                    char_stats.add_item(fragment)
                    message += " · +1 " + fragment.item_name
            _show_combat_text(message)
        else:
            _show_combat_text("Cá thoát mất"))
    game.tree_exiting.connect(func() -> void:
        _set_hud_visible(true)
        get_tree().paused = false)
    game.start(int(catch_row[2]))


func _open_shop(mode: String) -> void:
    if shop_menu != null:
        return
    _set_hud_visible(false)
    get_tree().paused = true
    shop_menu = ShopMenu.open(popup_layer, char_stats, mode)
    shop_menu.forged.connect(_season_on_shop_forged)  # Season pass C2
    shop_menu.tree_exiting.connect(func():
        shop_menu = null
        _set_hud_visible(true)
        get_tree().paused = false)



# ---------- Âm thanh ----------
var _step_timer := 0.0

func _play_action_sound(action_name: String) -> void:
    var at := player.global_position + Vector3.UP
    var cls := char_stats.character_id
    if action_name.begins_with("attack_"):
        var weapon_class: String = char_stats.active_weapon_class()
        if weapon_class in ["bow", "crossbow"]:
            Sfx.at(&"bow_shot", at)
        elif weapon_class in ["wand_orb", "staff"]:
            Sfx.at(&"magic_cast", at)
        elif weapon_class in ["two_hand", "polearm"]:
            Sfx.at(&"heavy_swing", at)
        else:
            Sfx.at(&"sword_swing", at)
    elif action_name == "dodge":
        Sfx.at(&"dodge", at)
    elif action_name in ["skill_1", "skill_2", "ultimate"]:
        Sfx.at(&"magic_cast" if cls in ["mage", "ranger"] else &"heavy_swing", at)

## Bước chân theo nhịp chạy, đổi tiếng theo bề mặt (hầm = đá, suối = nước, cầu = gỗ, còn lại = cỏ).
func _update_footsteps(delta: float) -> void:
    var moving := Vector2(player.velocity.x, player.velocity.z).length() > 1.2 and player.is_on_floor()
    if not moving:
        _step_timer = 0.12
        return
    _step_timer -= delta
    if _step_timer > 0.0:
        return
    _step_timer = 0.36
    var surface := &"footstep_grass"
    if in_instance():
        surface = &"footstep_stone"
    elif bool(player.get("in_stream")):
        surface = &"footstep_water"
    elif _on_bridge():
        surface = &"footstep_wood"
    Sfx.at(surface, player.global_position)

func _on_bridge() -> bool:
    if world_data == null:
        return false
    var bridge: Vector3 = world_data.poi_position("forest_bridge")
    var d := player.global_position - bridge
    return absf(d.x) < 2.0 and absf(d.z) < 6.0 and player.global_position.y > bridge.y - 0.2


# ---------- Quần Đảo Hải Tặc (R5) ----------
## Đi đò giữa Bến Hải Phong (R2) và Bến Gió Muối (R5). Mở sau khi hạ Người Giữ Sao (có bản đồ sao).
## Mở sau khi Đồng Tuyết hết mùa đông (Hanne sửa xong tàu phá băng) — hoặc save cũ đã sang chương Quần Đảo.
func _isles_unlocked() -> bool:
    return quest_manager.get_status("chs_epilogue") in [QuestManager.COMPLETED, QuestManager.REWARDED] \
        or quest_manager.get_status("ch5_opening") != QuestManager.LOCKED

## Đầm Lầy: đò của Pell mở khi chương Bờ Biển xong (người gác Hải Đăng chỉ đường).
func _swamp_unlocked() -> bool:
    return quest_manager.get_status("ch2_epilogue") in [QuestManager.COMPLETED, QuestManager.REWARDED] \
        or quest_manager.get_status("ch3_swamp_opening") != QuestManager.LOCKED

## Các tuyến thuyền: [điểm đến, góc quay khi cập bến, câu báo].
const FERRY_ROUTES := {
    "to_isles": ["isles_dock", -PI * 0.5, "Đã cập Bến Gió Muối"],
    "snow_to_isles": ["isles_dock", -PI * 0.5, "Đã cập Bến Gió Muối"],
    "to_coast": ["coast_ferry", PI * 0.5, "Đã về Bến Hải Phong"],
    "swamp_to_coast": ["coast_swamp_boat", PI * 0.5, "Đã về Bến Hải Phong"],
    "to_swamp": ["swamp_landing", PI, "Đã cập Bến Đò Đầm Lầy"],
}

func _take_ferry(direction: String) -> void:
    if direction == "snow_to_isles" and not _isles_unlocked():
        _show_combat_text("Hanne: Băng ngoài vịnh còn dày lắm. Chừng nào gió bấc còn thổi, tàu chưa ra khơi được.")
        return
    if direction == "to_isles" and not _isles_unlocked():
        _show_combat_text("Rook: Biển phía đông toàn đá ngầm. Chỉ tàu phá băng của Hanne ở Đồng Tuyết mới mở đường được.")
        return
    if direction == "to_swamp" and not _swamp_unlocked():
        _show_combat_text("Pell: Đầm Lầy phía tây đầy sương độc. Hỏi người gác Hải Đăng trước đã.")
        return
    var route: Array = FERRY_ROUTES.get(direction, FERRY_ROUTES["to_coast"])
    var target: Vector3 = world_data.poi_position(str(route[0]))
    if not _can_enter_region(target, true):
        return
    match str(route[0]):
        "isles_dock":
            target.y = 0.75
        "swamp_landing":
            target.y = R3Layout.height(Vector2(target.x, target.z)) + 0.3
        _:
            target.y = R2Layout.baked_height(Vector2(target.x, target.z)) + 0.3
    var fade := ColorRect.new()
    fade.color = Color(0.02, 0.05, 0.08, 0.0)
    fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_STOP
    hud_layer.add_child(fade)
    var tween := fade.create_tween()
    tween.tween_property(fade, "color:a", 1.0, 0.45)
    tween.tween_callback(func() -> void:
        player.global_position = target + Vector3.UP * 0.3
        player.velocity = Vector3.ZERO
        player.rotation.y = float(route[1])
        _gate_safe_position = player.global_position
        _load_forest_floor()
        if camera_rig != null:
            camera_rig.global_position = player.global_position + Vector3(0, 13.8, 16.4)
        _show_combat_text(str(route[2]))
        _queue_save())
    tween.tween_interval(0.35)
    tween.tween_property(fade, "color:a", 0.0, 0.45)
    tween.tween_callback(fade.queue_free)

func _use_isles_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = r5_root.shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _talk_isles_npc(id: String, message: String) -> void:
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))

func _claim_isles_chest(id: String) -> void:
    if _r5_root == null or not r5_root.chests.has(id):
        return
    var chest: TreasureChest = r5_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    _treasure_reward(id, chest.global_position, 60, "aether_shard")
    _drop_chest_fragments(id, chest.global_position, ISLES)
    Sfx.at(&"chest_open", chest.global_position)
    _save_game()

func _pick_sea_chart(id: String) -> void:
    if _r5_root == null or _swamp_claims.has(id):
        return
    _swamp_claims[id] = true
    r5_root.set_chart_taken(id)
    char_stats.add_item(ItemDB.get_item("sea_chart_piece"))
    quest_manager.record_collect("sea_chart_piece")
    Sfx.at(&"item_pickup", player.global_position)
    _show_combat_text("Mảnh Hải Đồ · %d/3" % char_stats.count_of("sea_chart_piece"))
    _save_game()


# ---------- Thánh Điện Nhật Nguyệt (R6) ----------
## Cổng Sao mở sau khi Sao Chìm hiện ảo ảnh (bắt đầu ch5_epilogue).
func _temple_unlocked() -> bool:
    for id: String in ["ch5_epilogue"]:
        if quest_manager.get_status(id) in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]:
            return true
    return false

func _take_star_gate(direction: String) -> void:
    if direction == "to_temple" and not _temple_unlocked():
        _show_combat_text("Cổng Sao còn ngủ yên. Ánh Sao Chìm chưa thức tỉnh.")
        return
    if direction == "to_highland" and not _highland_unlocked():
        _show_combat_text("Cổng Bình Minh vẫn tắt. Lời tiên tri của Song Thần chưa được nói ra.")
        return
    var target: Vector3
    var arrival: String = "Thánh Điện Nhật Nguyệt" if direction == "to_temple" else "Vịnh Xác Tàu"
    if direction == "to_highland":
        var landing: Vector2 = Vector2(world_data.poi_position("highland_dock").x, world_data.poi_position("highland_dock").z)
        target = Vector3(landing.x, R7Layout.height(landing) + 0.4, landing.y)
        arrival = "Cao Nguyên Rồng Ngủ"
    elif direction == "highland_to_temple":
        var dawn: Vector2 = Vector2(world_data.poi_position("temple_dawn_gate").x, world_data.poi_position("temple_dawn_gate").z) + Vector2(-2.5, -2.5)
        target = Vector3(dawn.x, R6Layout.height(dawn) + 0.4, dawn.y)
        arrival = "Thánh Điện Nhật Nguyệt"
    elif direction == "to_temple":
        var dock: Vector2 = Vector2(world_data.poi_position("temple_dock").x, world_data.poi_position("temple_dock").z)
        target = Vector3(dock.x, R6Layout.height(dock) + 0.4, dock.y)
    else:
        var gate: Vector2 = Vector2(world_data.poi_position("isles_star_gate").x, world_data.poi_position("isles_star_gate").z)
        target = Vector3(gate.x, maxf(R5Layout.height(gate), R5Layout.WATER_Y) + 0.6, gate.y + 2.0)
    var fade := ColorRect.new()
    fade.color = Color(0.75, 0.95, 1.0, 0.0)
    fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_STOP
    hud_layer.add_child(fade)
    var tween := fade.create_tween()
    tween.tween_property(fade, "color:a", 1.0, 0.5)
    tween.tween_callback(func() -> void:
        player.global_position = target
        player.velocity = Vector3.ZERO
        _load_forest_floor()
        if camera_rig != null:
            camera_rig.global_position = player.global_position + Vector3(0, 13.8, 16.4)
        _show_combat_text(arrival)
        _queue_save())
    tween.tween_interval(0.35)
    tween.tween_property(fade, "color:a", 0.0, 0.6)
    tween.tween_callback(fade.queue_free)

func _use_temple_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = r6_root.shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _talk_temple_npc(id: String, message: String) -> void:
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))

func _claim_temple_chest(id: String) -> void:
    if _r6_root == null or not r6_root.chests.has(id):
        return
    var chest: TreasureChest = r6_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    _treasure_reward(id, chest.global_position, 80, "aether_shard")
    _drop_chest_fragments(id, chest.global_position, SANCTUARY)
    Sfx.at(&"chest_open", chest.global_position)
    _save_game()

## Thắp bàn thờ Mặt Trời/Mặt Trăng; đủ cả hai thì phong ấn Nội Điện tan (objective solve "temple_altars").
func _light_temple_altar(id: String) -> void:
    if _r6_root == null or _swamp_claims.has("temple_altar_" + id):
        return
    _swamp_claims["temple_altar_" + id] = true
    r6_root.set_altar_lit(id, true)
    Sfx.at(&"magic_cast", player.global_position)
    if r6_root.both_altars_lit():
        quest_manager.record_event("solve", "temple_altars")
        _show_combat_text("Nhật và Nguyệt cùng sáng · Phong ấn Nội Điện đã tan")
    else:
        _show_combat_text("Đã thắp %s · Còn %s" % ["Bàn Thờ Mặt Trời" if id == "sun" else "Bàn Thờ Mặt Trăng", "Bàn Thờ Mặt Trăng" if id == "sun" else "Bàn Thờ Mặt Trời"])
    _save_game()

func _sync_star_gate() -> void:
    if _r5_root != null:
        r5_root.set_star_gate_open(_temple_unlocked())
    if _r6_root != null:
        r6_root.set_dawn_gate_open(_highland_unlocked())


# ---------- Cao Nguyên Rồng Ngủ (R7) ----------
## Cổng Bình Minh mở khi Aurel nói lời tiên tri phương Đông (bắt đầu ch6_epilogue).
func _highland_unlocked() -> bool:
    return quest_manager.get_status("ch6_epilogue") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]

func _dragon_unlocked() -> bool:
    if _r7_root == null or not r7_root.all_runes_lit():
        return false
    return quest_manager.get_quest("ch7_boss").is_empty() or quest_manager.get_status("ch7_boss") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]

func _sync_sleeping_dragon() -> void:
    if _r7_root == null:
        return
    for enemy: PrototypeEnemy in _spawn_alive.values():
        if is_instance_valid(enemy) and not enemy.dead and enemy.get_meta("pack", "") == "highland_boss_spawn":
            r7_root.set_dragon_sleeping(false)
            return
    r7_root.set_dragon_sleeping(true)

func _use_highland_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = r7_root.shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _talk_highland_npc(id: String, message: String) -> void:
    if id == "highland_smith" and quest_manager.get_status("side_highland_forge") == QuestManager.REWARDED:
        message = "Lửa đã bén lại dưới đe. Nếu đi ngang qua, cứ ghé sưởi tay."
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))

func _claim_highland_chest(id: String) -> void:
    if _r7_root == null or not r7_root.chests.has(id):
        return
    var chest: TreasureChest = r7_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    _treasure_reward(id, chest.global_position, 100, "aether_shard")
    _drop_chest_fragments(id, chest.global_position, HIGHLAND)
    Sfx.at(&"chest_open", chest.global_position)
    _save_game()

func _read_highland_mural() -> void:
    _show_combat_text("Bích họa: Đá nâng Gió · Gió thổi bùng Lửa · Lửa đánh thức Rồng")

## Đánh thức Đá Rune theo thứ tự Đá → Gió → Lửa. Sai thứ tự: mọi rune đã sáng tắt hết.
## Đủ ba rune thì phong ấn Miệng Núi Lửa tan (objective solve "highland_runes").
func _touch_highland_rune(id: String) -> void:
    if _r7_root == null or _swamp_claims.has("highland_rune_" + id):
        return
    if r7_root.next_rune() != id:
        for rune: String in _r7_root.RUNE_ORDER:
            _swamp_claims.erase("highland_rune_" + rune)
            r7_root.set_rune_lit(rune, false)
        Sfx.at(&"ui_error", player.global_position)
        _show_combat_text("Đá rune rung lên rồi tắt lịm · Thứ tự chưa đúng")
        _save_game()
        return
    _swamp_claims["highland_rune_" + id] = true
    r7_root.set_rune_lit(id, true)
    Sfx.at(&"magic_cast", player.global_position)
    if r7_root.all_runes_lit():
        quest_manager.record_event("solve", "highland_runes")
        _show_combat_text("Ba rune cùng cháy sáng · Phong ấn Miệng Núi Lửa đã tan")
    else:
        _show_combat_text("%s đã thức · %d/3" % [str(_r7_root.RUNE_NAMES[id]), r7_root.lit_rune_count()])
    _save_game()


# ---------- Rừng Nấm Phát Quang (R8) ----------
## Nữ Hoàng Nấm chỉ trồi lên khi nhiệm vụ boss chương Rừng Nấm đã bắt đầu.
func _mushroom_queen_unlocked() -> bool:
    return quest_manager.get_status("chm_queen") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]

func _use_mushroom_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = r8_root.shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _talk_mushroom_npc(id: String, message: String) -> void:
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))

func _claim_mushroom_chest(id: String) -> void:
    if _r8_root == null or not r8_root.chests.has(id):
        return
    var chest: TreasureChest = r8_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    _treasure_reward(id, chest.global_position, 70, "aether_shard")
    _drop_chest_fragments(id, chest.global_position, MUSHROOM)
    Sfx.at(&"chest_open", chest.global_position)
    _save_game()


# ---------- Đồng Tuyết Gió Bấc (R9) ----------
## Vua Người Tuyết chỉ xuống hang khi nhiệm vụ boss chương Đồng Tuyết đã bắt đầu.
func _yeti_king_unlocked() -> bool:
    return quest_manager.get_status("chs_king") in [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]

func _use_snow_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = r9_root.shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _talk_snow_npc(id: String, message: String) -> void:
    var fallback: Callable = _show_combat_text.bind(message)
    if id == "snow_ferryman":
        fallback = _take_ferry.bind("snow_to_isles")
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), fallback)

func _claim_snow_chest(id: String) -> void:
    if _r9_root == null or not r9_root.chests.has(id):
        return
    var chest: TreasureChest = r9_root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5:
        return
    if not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    _treasure_reward(id, chest.global_position, 90, "aether_shard")
    _drop_chest_fragments(id, chest.global_position, SNOWFIELD)
    Sfx.at(&"chest_open", chest.global_position)
    _save_game()


# ---------- Vùng thêm sau bản 2.0 (R10+): hàm chung cho mọi vùng, xem late_regions.gd ----------
func _use_late_shrine(id: String) -> void:
    _coast_shrine = id
    player.respawn_point = _region_root(str(world_data.poi(id).region)).shrine_respawn(id)
    _heal_at_shrine(str(world_data.poi(id).name))

func _talk_late_npc(id: String, message: String) -> void:
    _talk_to_quest_npc(str(world_data.poi(id).get("name", "")), _show_combat_text.bind(message))

func _claim_late_chest(id: String) -> void:
    var region: String = str(world_data.poi(id).get("region", ""))
    var root: Node3D = _region_root(region)
    if root == null or not root.chests.has(id):
        return
    var chest: TreasureChest = root.chests[id]
    if chest.opened or player.global_position.distance_to(chest.global_position) > 4.5 or not _use_chest_key("key_basic"):
        return
    _swamp_claims[id] = true
    chest.set_open(true, true)
    _treasure_reward(id, chest.global_position, LateRegionsScript.CHEST_GOLD, "aether_shard")
    _drop_chest_fragments(id, chest.global_position, region)
    Sfx.at(&"chest_open", chest.global_position)
    _save_game()

func _touch_late_switch(id: String) -> void:
    late.touch_switch(id)

## Cưỡi rồng / qua cổng giữa một vùng thêm sau và vùng nối với nó.
func _late_travel(destination: String) -> void:
    var from: String = LateLayouts.region_at(player.global_position)
    if from.is_empty() and not late.reachable(destination):
        return
    var target: Vector3 = late.arrival(destination, from)
    if not _can_enter_region(target, true):
        return
    var fade := ColorRect.new()
    fade.color = Color(0.02, 0.05, 0.08, 0.0)
    fade.set_anchors_preset(Control.PRESET_FULL_RECT)
    fade.mouse_filter = Control.MOUSE_FILTER_STOP
    hud_layer.add_child(fade)
    var tween := fade.create_tween()
    tween.tween_property(fade, "color:a", 1.0, 0.45)
    tween.tween_callback(func() -> void:
        player.global_position = target
        player.velocity = Vector3.ZERO
        _gate_safe_position = target
        _load_forest_floor()
        if camera_rig != null:
            camera_rig.global_position = player.global_position + Vector3(0, 13.8, 16.4)
        _show_combat_text(world_data.region_name(destination))
        _queue_save())
    tween.tween_interval(0.35)
    tween.tween_property(fade, "color:a", 0.0, 0.45)
    tween.tween_callback(fade.queue_free)


# ---------- Daily / 7 ngày / Đèn Hải Đăng ----------
## Đợt A4–A6: logic ở prototype/rpg/daily_systems.gd (lưu khóa "daily"), popup 7 ngày ở
## prototype/ui/seven_day_popup.gd, cột Đèn Hải Đăng ở r0_village_builder.gd. Nút HUD nằm trong khung
## thuộc group "tutorial_hud_2" (Progressive HUD ẩn/hiện khung), còn điều kiện riêng
## (Đèn chưa đủ 1 giờ) ẩn/hiện chính nút bên trong → hai điều kiện kết hợp AND.
const DailySystemsScript := preload("res://prototype/rpg/daily_systems.gd")
const SevenDayPopupScript := "res://prototype/ui/seven_day_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
const DAILY_TICK_SECONDS := 15.0
var daily: RefCounted
var daily_seven_button: Button
var daily_seven_badge: Panel
var daily_lantern_button: Button
var _daily_timer: Timer

func _daily() -> RefCounted:
    if daily == null:
        daily = DailySystemsScript.new()
        daily.from_dict(SaveSystem.daily_for_slot({}))  # Slots B2: 7 ngày/Đèn dùng chung tài khoản
    return daily

func _daily_load(data: Dictionary) -> void:
    daily = DailySystemsScript.new()
    daily.from_dict(SaveSystem.daily_for_slot(data.get("daily", {})))  # Slots B2: phần chung lấy từ account
    if char_stats != null:
        daily.apply_to_stats(char_stats)

func _daily_to_save() -> Dictionary:
    return _daily().to_dict()

func _daily_boot() -> void:
    var d: RefCounted = _daily()
    d.lantern_guard_clock()
    var new_day: bool = d.register_login()
    d.apply_to_stats(char_stats)
    _daily_build_hud()
    if _daily_timer == null:
        _daily_timer = Timer.new()
        _daily_timer.name = "DailyTimer"
        _daily_timer.wait_time = DAILY_TICK_SECONDS
        _daily_timer.timeout.connect(_daily_tick)
        add_child(_daily_timer)
        _daily_timer.start()
    _daily_refresh()
    if new_day and SaveSystem.enabled and d.login_gift_pending() > 0:
        _show_combat_text("Quà Lịch 30 Ngày đã sẵn sàng" if d.seven_day_finished() else "Quà Hành Trình 7 Ngày đã sẵn sàng")

func _daily_tick() -> void:
    if char_stats == null:
        return
    var d: RefCounted = _daily()
    d.lantern_guard_clock()
    if d.register_login():
        _queue_save()
        if d.login_gift_pending() > 0:
            _show_combat_text("Quà Lịch 30 Ngày đã sẵn sàng" if d.seven_day_finished() else "Ngày mới · quà Hành Trình 7 Ngày đã sẵn sàng")
    _daily_refresh()

## Đợt D (ram): icon HUD (vẽ 24–42 px) thu về cạnh dài 128 px — game-icons nhập 512² không nén (~1 MB RAM mỗi
## cái); bản 128 px (64 KB) vẫn gấp ≥3 lần cỡ vẽ nên trông như cũ. Bản gốc nhả khỏi bộ nhớ sau khi thu nhỏ.
## Dùng cho _hud_icon và các nút HUD Đợt A–C (7 Ngày, Đèn, Mùa). Không dùng cho ActionButton (logic tô màu
## dựa trên CompressedTexture2D .svg).
var _hud_small_icons: Dictionary = {}

func _hud_small_icon(path: String, px: int = 128) -> Texture2D:
    var key: String = "%s@%d" % [path, px]
    if _hud_small_icons.has(key):
        return _hud_small_icons[key]
    var small: Texture2D = _hud_shrink_icon(path, px)
    _hud_small_icons[key] = small
    return small

func _hud_shrink_icon(path: String, px: int) -> Texture2D:
    var source := load(path) as Texture2D
    if source == null or maxi(source.get_width(), source.get_height()) <= px:
        return source
    var image: Image = source.get_image()
    if image == null or image.is_empty():
        return source
    if image.is_compressed():
        image.decompress()
    var k: float = float(px) / float(maxi(image.get_width(), image.get_height()))
    image.resize(maxi(1, roundi(image.get_width() * k)), maxi(1, roundi(image.get_height() * k)), Image.INTERPOLATE_LANCZOS)
    return ImageTexture.create_from_image(image)

func _daily_make_hud_button(holder_name: String, slot: int, caption: String, icon: Texture2D, callback: Callable) -> Button:
    # Cùng hàng nút gỗ góc trên phải (Bản đồ/Túi đồ/Nhật ký/Menu ở ô 0–3), xếp tiếp sang trái.
    var right: float = -30.0 - float(slot) * 82.0
    var holder := Control.new()
    holder.name = holder_name
    holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _set_hud_rect(holder, 1.0, 0.0, 1.0, 0.0, right - 74.0, 260.0, right, 342.0)
    holder.add_to_group("tutorial_hud_2")
    hud_root.add_child(holder)
    var b := Button.new()
    b.name = "Button"
    b.text = ""
    b.theme_type_variation = &"IconButton"
    b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var ic := TextureRect.new()
    ic.texture = icon
    ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ic.position = Vector2(16.0, 6.0)
    ic.size = Vector2(42.0, 42.0)
    b.add_child(ic)
    var text := CozyTheme.label_style(_label_text(caption), 15, CozyTheme.CREAM, false, 5)
    text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    # fixC: neo giữa nút + nở đều hai bên → chữ dài hơn ô (vd "Lantern") vẫn canh giữa, không lệch phải.
    text.anchor_left = 0.5
    text.anchor_right = 0.5
    text.offset_left = -43.0
    text.offset_right = 43.0
    text.offset_top = 46.0
    text.offset_bottom = 70.0
    text.grow_horizontal = Control.GROW_DIRECTION_BOTH
    b.add_child(text)
    b.pressed.connect(callback)
    holder.add_child(b)
    return b

func _daily_build_hud() -> void:
    if hud_root == null or is_instance_valid(daily_seven_button):
        return
    daily_seven_button = _daily_make_hud_button("SevenDay", 4, "7 Ngày",
        _hud_small_icon("res://assets/icons/game-icons/ui_levelup.svg"), _daily_open_seven_day)
    daily_seven_badge = Panel.new()
    daily_seven_badge.name = "Badge"
    var dot := StyleBoxFlat.new()
    dot.bg_color = CozyTheme.BAD
    dot.border_color = CozyTheme.CREAM
    dot.set_border_width_all(3)
    dot.set_corner_radius_all(12)
    daily_seven_badge.add_theme_stylebox_override("panel", dot)
    daily_seven_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    daily_seven_badge.position = Vector2(56.0, -8.0)
    daily_seven_badge.size = Vector2(24.0, 24.0)
    daily_seven_badge.visible = false
    daily_seven_button.add_child(daily_seven_badge)
    daily_lantern_button = _daily_make_hud_button("LanternClaim", 6, "Đèn",  # ô 5: Hành Trình Mùa (C2)
        null, _daily_open_lantern)  # Đợt D (ram): icon nạp khi nút hiện lần đầu (_daily_refresh)
    daily_lantern_button.modulate = Color(1.0, 0.92, 0.62)
    if has_method("_apply_tutorial_hud"):
        call("_apply_tutorial_hud")

## Cập nhật nút HUD, chấm đỏ và hào quang cột Đèn ở làng.
func _daily_refresh() -> void:
    var d: RefCounted = _daily()
    if is_instance_valid(daily_seven_button):
        (daily_seven_button.get_child(1) as Label).text = "30 Ngày" if d.seven_day_finished() else "7 Ngày"
        daily_seven_badge.visible = d.login_gift_pending() > 0
    var glowing: bool = d.lantern_glowing()
    if is_instance_valid(daily_lantern_button):
        daily_lantern_button.visible = glowing
        var lantern_icon := daily_lantern_button.get_child(0) as TextureRect
        if glowing and lantern_icon != null and lantern_icon.texture == null:
            lantern_icon.texture = _hud_small_icon("res://prototype/icons/items/lantern_star.png")
    if village_root != null and village_root.has_method("set_lantern_glow"):
        village_root.set_lantern_glow(glowing)

func _daily_open_seven_day() -> void:
    if char_stats == null or popup_layer == null:
        return
    load(SevenDayPopupScript).open(self, _daily(), func() -> void:
        _daily_refresh()
        _queue_save())

func _daily_open_lantern() -> void:
    if char_stats == null or popup_layer == null:
        return
    var d: RefCounted = _daily()
    if d.lantern_guard_clock():
        _queue_save()
    var elapsed: int = d.lantern_elapsed()
    var cap: int = d.lantern_cap_hours()
    var popup := ModalPopup.open(popup_layer, "Đèn Hải Đăng", 860)
    popup.name = "LanternPopup"
    popup.panel.add_theme_stylebox_override("panel", CozyTheme.parchment_panel())
    var info := Loc.t("Đã tích lũy %d giờ %d phút / tối đa %d giờ") % [floori(elapsed / 3600.0), floori((elapsed % 3600) / 60.0), cap]
    popup.body.add_child(_make_label(info))
    if d.lantern_ready():
        var preview: Dictionary = d.lantern_preview(char_stats.level, char_stats.realm_index)
        popup.body.add_child(_make_label(_daily_reward_text(preview)))
        popup.add_action("Để sau", Callable(), false)
        popup.add_action("Nhận", _daily_claim_lantern, true)
    else:
        var wait_min: int = maxi(1, int(ceil(float(DailySystemsScript.LANTERN_MIN_SECONDS - elapsed) / 60.0)))
        popup.body.add_child(_make_label(Loc.t("Đèn đang tích lũy ánh sáng · quay lại sau %d phút") % wait_min))
        popup.add_action("Đóng", Callable(), true)

func _daily_reward_text(reward: Dictionary) -> String:
    var parts: Array[String] = [Loc.t("+%d vàng") % int(reward.get("gold", 0))]
    var items: Dictionary = reward.get("items", {})
    for id: String in items:
        var item: ItemData = ItemDB.get_item(id)
        if item != null:
            parts.append(Loc.t("%s ×%d") % [Loc.t(item.item_name), int(items[id])])
    return " · ".join(parts)

func _daily_claim_lantern() -> Dictionary:
    var reward: Dictionary = _daily().claim_lantern(char_stats)
    _daily_refresh()
    if reward.is_empty():
        _show_combat_text("Đèn Hải Đăng chưa tích đủ ánh sáng")
        return reward
    Sfx.ui(&"quest_new")
    _show_progress_banner(Loc.t("Đèn Hải Đăng · %s") % _daily_reward_text(reward))
    _queue_save()
    return reward

## Bảng Ủy Thác gọi khi nộp một ủy thác: đủ 3/3 trong ngày → {"bonus_rep": {vùng: rep}, "stars": 1}.
func _daily_on_contract_turned_in(region: String, rep: int) -> Dictionary:
    var bonus: Dictionary = _daily().register_contract(region, rep)
    _queue_save()
    return bonus

func _daily_contract_status_text() -> String:
    var d: RefCounted = _daily()
    if d.daily_contract_bonus_claimed:
        return "Ủy Thác Ngày 3/3 · đã nhận thưởng x2 Danh Vọng hôm nay"
    return Loc.t("Ủy Thác Ngày %d/%d · đủ 3/3 thưởng x2 Danh Vọng + 1 Điểm Sao") % [d.daily_contract_progress(), DailySystemsScript.DAILY_CONTRACT_GOAL]

func _daily_dungeon_bonus_available() -> bool:
    return _daily().dungeon_bonus_available()

## Hầm vùng gọi khi hạ boss: lượt thắng đầu tiên trong ngày → true (x2 Mảnh Đúc Vũ Khí + 1 Trang Sách Cổ).
func _daily_consume_dungeon_bonus() -> bool:
    var used: bool = _daily().consume_dungeon_bonus()
    if used:
        _queue_save()
    return used


# ---------- FTUE Đợt A: Hố Sao Băng · Progressive HUD · Mặc ngay · Chấm đỏ (A2/A3/A7) ----------
## Logic nằm ở prototype/ui/ftue_director.gd; ở đây chỉ là các móc. Hợp đồng Progressive HUD:
## mọi Control trong group "tutorial_hud_<n>" chỉ hiện khi char_stats.tutorial_stage >= n (n = 0..4);
## nút có điều kiện mở khoá riêng (mount/fire_seal) phải thoả CẢ HAI (xem _process).
const FtueDirectorScript := preload("res://prototype/ui/ftue_director.gd")
var ftue: Node

func _ftue_setup() -> void:
    ftue = FtueDirectorScript.new()
    ftue.name = "FtueDirector"
    add_child(ftue)
    ftue.setup(self, start_fresh and not training_mode)

func _ftue_build_hud() -> void:
    if ftue != null:
        ftue.build_hud()

func _ftue_start() -> void:
    if ftue != null:
        ftue.start()

## Gọi lại khi bậc hướng dẫn đổi hoặc khi thêm nút HUD mới vào group "tutorial_hud_<n>".
func _apply_tutorial_hud() -> void:
    if ftue != null:
        ftue.apply_hud()

func _tutorial_hud_allows(control: Node) -> bool:
    return ftue == null or ftue.tutorial_allows(control)


# ---------- Items: Codex Stat Bonus (Đợt B6) ----------
## Đẩy số vùng đã hoàn thành 100% Tinh Thể Aether + Rương Bí Thuật sang CharacterStats.codex_regions_complete.
## Không có khóa save riêng: tính lại từ "crystals_found" / "mystic_caches" vốn đã lưu (save cũ vẫn đúng).
const ItemsItemization := preload("res://prototype/rpg/itemization.gd")

func _items_sync_codex() -> void:
    if char_stats == null:
        return
    var crystals: Array = aether_crystals.crystals_found if aether_crystals != null else []
    var caches: Array = mystic_caches.claimed if mystic_caches != null else []
    var done: int = ItemsItemization.regions_complete(crystals, caches)
    if done != char_stats.codex_regions_complete:
        char_stats.codex_regions_complete = done
        char_stats.invalidate_derived()


# ---------- Endgame (Đợt B4/B5): Rạn Nứt Aether · Tháp Aether · độ khó hầm ----------
## Logic ở prototype/world/aether_rift.gd, aether_spire.gd, endgame_arena.gd và phần độ khó trong
## instance_dungeon.gd. Cổng ở Làng: r0_village_builder._add_endgame_gates → _endgame_open_rift/_spire.
## Save: khóa "endgame" = {spire_highest_floor, spire_claimed, spire_aura, difficulty_clears, rift}.
const AetherRiftScript := preload("res://prototype/world/aether_rift.gd")
const AetherSpireScript := preload("res://prototype/world/aether_spire.gd")
const BossRushScript := preload("res://prototype/world/boss_rush.gd")
const AbyssPactScript := preload("res://prototype/world/abyss_pact.gd")
const ENDGAME_AURA_COLORS: Array[Color] = [Color("#9FE9FF"), Color("#FFD86B")]
var aether_rift: Node
var aether_spire: Node
var boss_rush: Node
var abyss_pact: Node
var _endgame_saved: Dictionary = {}
var _endgame_aura: SkillFxNode
var _endgame_aura_tier: int = 0

func _endgame_setup() -> void:
    if aether_rift != null:
        return
    aether_rift = AetherRiftScript.new()
    aether_rift.name = "AetherRift"
    add_child(aether_rift)
    aether_rift.setup(self)
    aether_spire = AetherSpireScript.new()
    aether_spire.name = "AetherSpire"
    add_child(aether_spire)
    aether_spire.setup(self)
    boss_rush = BossRushScript.new()
    boss_rush.name = "BossRush"
    add_child(boss_rush)
    boss_rush.setup(self)
    abyss_pact = AbyssPactScript.new()
    abyss_pact.name = "AbyssPact"
    add_child(abyss_pact)
    abyss_pact.setup(self)
    _endgame_apply_saved()

func _endgame_load(data: Dictionary) -> void:
    var saved: Variant = data.get("endgame", {})
    _endgame_saved = (saved as Dictionary).duplicate(true) if saved is Dictionary else {}
    if aether_spire != null:
        _endgame_apply_saved()

func _endgame_apply_saved() -> void:
    if instance_dungeon != null:
        instance_dungeon.restore_difficulty(_endgame_saved.get("difficulty_clears", {}))
    aether_spire.restore(_endgame_saved)
    aether_rift.restore(_endgame_saved.get("rift", {}))
    boss_rush.restore(_endgame_saved.get("boss_rush", {}))
    abyss_pact.restore(_endgame_saved.get("pact", {}))
    _endgame_sync_aura()

func _endgame_to_save() -> Dictionary:
    if aether_spire == null:
        return _endgame_saved.duplicate(true)
    var out: Dictionary = aether_spire.to_save()
    out["difficulty_clears"] = instance_dungeon.difficulty_to_save() if instance_dungeon != null else {}
    out["rift"] = aether_rift.to_save()
    out["boss_rush"] = boss_rush.to_save()
    out["pact"] = abyss_pact.to_save()
    return out

func _endgame_open_rift() -> void:
    if aether_rift != null:
        aether_rift.open_gate()

func _endgame_open_spire() -> void:
    if aether_spire != null:
        aether_spire.open_gate()
        _liveops_decorate_spire_gate()  # LiveOps C2: nút Bảng Xếp Hạng

func _endgame_open_boss_rush() -> void:
    if boss_rush != null:
        boss_rush.open_gate()

func _endgame_open_pact() -> void:
    if abyss_pact != null:
        abyss_pact.open_gate()

func _endgame_spire_floor() -> int:
    return int(aether_spire.highest_floor) if aether_spire != null else 0

## Hào quang Tháp Aether (mốc 50: xanh băng, mốc 100: vàng) dưới chân nhân vật.
func _endgame_sync_aura() -> void:
    var tier: int = int(aether_spire.aura_tier) if aether_spire != null else 0
    if tier == _endgame_aura_tier and (tier == 0 or is_instance_valid(_endgame_aura)):
        return
    if is_instance_valid(_endgame_aura):
        _endgame_aura.queue_free()
        _endgame_aura = null
    _endgame_aura_tier = tier
    if tier <= 0 or player == null or not player.is_inside_tree():
        return
    _endgame_aura = SkillFxKit.spawn(player, "aura_holy", player.global_position + Vector3.UP * 0.06,
        ENDGAME_AURA_COLORS[clampi(tier, 1, 2) - 1], 0.0, 0.55 if tier == 1 else 0.72, 0.0)
    if _endgame_aura != null:
        _endgame_aura.name = "SpireAura"
        var body: Node = _endgame_aura.get_node_or_null("Body")
        if body is Node3D:
            (body as Node3D).hide()

# ---------- Story B1: Trục cốt truyện Lyra – Nyx · dialogue_beats · lựa chọn ----------
## Dữ liệu: data/story/story_beats.json (thoại đồng hành Lyra theo chương, cảnh bóng Nyx, câu kết) và field
## `dialogue_beats` của data/quests.json (lồng vào hội thoại NPC nhiệm vụ sẵn có; khoá "start"/"complete",
## "start@<NPC>" để chỉ chạy khi nói với NPC đó). Trạng thái lưu ở khoá "story" của save:
## {flags: {cờ lựa chọn…, aether_rift_unlocked}, seen: {lượt đã xem}, cues: {cảnh Nyx đã chạy}}.
## Cờ cho agent khác: story_flag("aether_rift_unlocked") = true sau Chương 9 (ch7_epilogue nhận thưởng);
## đổi cờ phát tín hiệu story_flag_changed(cờ, giá trị). is_aether_rift_unlocked() là lối tắt.
signal story_flag_changed(flag: String, value: Variant)

const STORY_BEATS_PATH := "res://data/story/story_beats.json"
const StoryCastScript := preload("res://prototype/world/story_cast.gd")
const STORY_RIFT_FLAG := "aether_rift_unlocked"
## Nhiệm vụ hạ boss → cảnh bóng Nyx (cuối Ch1 · Ch5 · Ch8 · Ch9).
const STORY_NYX_QUESTS := {"ch1_boss": "ch1", "ch4_summit": "ch5", "ch6_boss": "ch8", "ch7_boss": "ch9", "ch10_boss": "ch10", "ch11_boss": "ch11"}
## Vùng → chương Lyra có mặt (Làng: Ch1 trước Hầm Hải Đăng và sau hồi kết).
const STORY_REGION_CHAPTER := {"r0_village": 1, "r2_coast": 2, "r3_swamp": 3, "r8_mushroom": 4, "r4_peak": 5,
    "r9_snowfield": 6, "r5_isles": 7, "r6_temple": 8, "r7_highland": 9}
const STORY_CHOICE_FLAGS: Array[String] = ["choice_ch6", "choice_ch7", "choice_ch8"]

var story_state: Dictionary = {"flags": {}, "seen": {}, "cues": {}}
## Test đặt < 1 để cảnh Nyx chạy nhanh.
var story_cue_time_scale: float = 1.0
var _story_data_cache: Dictionary = {}
var _story_active_cue: Node3D
var _story_timer: Timer


func _story_setup() -> void:
    quest_manager.quest_completed.connect(_story_on_quest_completed)
    quest_manager.quest_updated.connect(_story_on_quest_updated)
    _story_timer = Timer.new()
    _story_timer.name = "StoryCompanionTimer"
    _story_timer.wait_time = 0.5
    _story_timer.autostart = true
    _story_timer.timeout.connect(_story_sync_companions)
    add_child(_story_timer)
    _story_sync_companions()


func _story_data() -> Dictionary:
    if _story_data_cache.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_BEATS_PATH))
        _story_data_cache = parsed if parsed is Dictionary else {"lyra": {}, "nyx": {}, "ending": {}}
    return _story_data_cache


func story_flag(flag: String, default: Variant = null) -> Variant:
    return (story_state["flags"] as Dictionary).get(flag, default)


func is_aether_rift_unlocked() -> bool:
    return bool(story_flag(STORY_RIFT_FLAG, false))


func _story_set_flag(flag: String, value: Variant) -> void:
    var flags: Dictionary = story_state["flags"]
    if flags.has(flag) and flags[flag] == value:
        return
    flags[flag] = value
    story_flag_changed.emit(flag, value)
    _queue_save()


func _story_to_save() -> Dictionary:
    return {"version": 1, "flags": (story_state["flags"] as Dictionary).duplicate(true),
        "seen": (story_state["seen"] as Dictionary).duplicate(), "cues": (story_state["cues"] as Dictionary).duplicate()}


## Save cũ không có khoá "story": mọi thứ về mặc định; đã xong cốt truyện thì mở luôn Rạn Nứt, cảnh Nyx của
## boss đã hạ coi như đã xem (không phát lại khi load).
func _story_load(data: Dictionary) -> void:
    story_state = {"flags": {}, "seen": {}, "cues": {}}
    var saved: Variant = data.get("story", {})
    if saved is Dictionary:
        for key: String in ["flags", "seen", "cues"]:
            var part: Variant = (saved as Dictionary).get(key, {})
            if part is Dictionary:
                story_state[key] = (part as Dictionary).duplicate(true)
    for quest_id: String in STORY_NYX_QUESTS:
        if quest_manager.get_status(quest_id) in [QuestManager.COMPLETED, QuestManager.REWARDED]:
            story_state["cues"][STORY_NYX_QUESTS[quest_id]] = true
    if story_complete or quest_manager.get_status("ch7_epilogue") == QuestManager.REWARDED:
        story_state["flags"][STORY_RIFT_FLAG] = true


## Tuyến Nhân từ / Cương quyết theo đa số ba lựa chọn Ch6–8 (hoà: lựa chọn gần nhất). Chưa chọn gì: "".
func _story_path() -> String:
    var mercy: int = 0
    var resolve: int = 0
    var last: String = ""
    for flag: String in STORY_CHOICE_FLAGS:
        var value: String = str(story_flag(flag, ""))
        if value == "mercy":
            mercy += 1
            last = value
        elif value == "resolve":
            resolve += 1
            last = value
    if mercy == resolve:
        return last
    return "mercy" if mercy > resolve else "resolve"


## Móc trong _talk_to_quest_npc: chèn lượt thoại của nhiệm vụ (một lần mỗi khoá) trước trang gốc.
func _story_attach_beats(overlay: Control, quest_id: String, status: String, npc: String) -> void:
    if overlay == null or not overlay.has_method("play_beats"):
        return
    var block: Variant = quest_manager.get_quest(quest_id).get("dialogue_beats", {})
    if not block is Dictionary or (block as Dictionary).is_empty():
        return
    var state: String = "complete" if status == QuestManager.COMPLETED else "start"
    var key: String = state + "@" + npc
    if not (block as Dictionary).has(key):
        key = state
    if not (block as Dictionary).has(key):
        return
    var seen_key: String = "%s:%s" % [quest_id, key]
    if bool((story_state["seen"] as Dictionary).get(seen_key, false)):
        return
    story_state["flags"]["path"] = _story_path()
    overlay.portrait_lookup = _story_portrait
    overlay.choice_made.connect(_story_on_choice)
    overlay.beats_finished.connect(func() -> void:
        story_state["seen"][seen_key] = true
        _queue_save())
    overlay.play_beats(block[key], story_state["flags"])


## Chân dung cho lượt thoại: NPC thật đang hiện (cùng khoá ảnh với hội thoại nhiệm vụ), "Bạn" = nhân vật.
func _story_portrait(speaker: String) -> Dictionary:
    if speaker == "Bạn":
        return {"node": player_visual, "key": "player:" + selected_character_id} if player_visual != null else {}
    for entry: Dictionary in npcs:
        var node: Node3D = entry.get("node") as Node3D
        if str(entry.get("npc_name", "")) == speaker and is_instance_valid(node) and node.is_visible_in_tree():
            return {"node": node, "key": speaker}
    return {}


func _story_on_choice(flag: String, value: Variant) -> void:
    _story_set_flag(flag, value)
    story_state["flags"]["path"] = _story_path()
    _show_combat_text("Lựa chọn của bạn đã được ghi nhớ.")


func _story_on_quest_completed(id: String) -> void:
    if STORY_NYX_QUESTS.has(id):
        _story_play_nyx_cue.call_deferred(str(STORY_NYX_QUESTS[id]))


func _story_on_quest_updated(id: String) -> void:
    if id == "ch7_epilogue" and quest_manager.get_status(id) == QuestManager.REWARDED:
        story_state["flags"]["path"] = _story_path()
        _story_set_flag(STORY_RIFT_FLAG, true)
    _story_sync_companions()


## Cảnh bóng Nyx hiện trước mặt người chơi (một lần mỗi cảnh, trừ khi force). Trả về nút cảnh (test dùng).
func _story_play_nyx_cue(cue_id: String, force: bool = false) -> Node3D:
    if training_mode or player == null or not is_inside_tree():
        return null
    if not force and bool((story_state["cues"] as Dictionary).get(cue_id, false)):
        return null
    var cue: Dictionary = (_story_data().get("nyx", {}) as Dictionary).get(cue_id, {})
    if cue.is_empty():
        return null
    story_state["cues"][cue_id] = true
    var forward := Vector3.FORWARD
    if camera_rig != null:
        forward = -camera_rig.global_transform.basis.z
    forward.y = 0.0
    forward = forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD
    var at: Vector3 = player.global_position + forward * 5.0
    var core: Vector3 = player.global_position + forward * 2.0 if bool(cue.get("take_core", false)) else Vector3.INF
    if is_instance_valid(_story_active_cue):
        _story_active_cue.queue_free()
    _story_active_cue = StoryCastScript.nyx_cue(self, at, player.global_position, cue, story_cue_time_scale, core)
    _story_active_cue.set_meta("cue_id", cue_id)
    _queue_save()
    return _story_active_cue


## Lyra hiện ở vùng của chương hiện tại (Làng: Ch1 trước khi hạ Vệ Binh, và sau hồi kết). Dấu "!" xanh khi
## có chuyện mới để nói.
func _story_sync_companions() -> void:
    if quest_manager == null or not is_inside_tree():
        return
    var chapter: int = quest_manager.current_chapter
    var finale: bool = quest_manager.get_status("ch7_epilogue") == QuestManager.REWARDED
    if late.story_chapter() > 0:
        finale = false
    var talk_new: bool = not bool((story_state["seen"] as Dictionary).get("lyra:" + _story_lyra_key(), false))
    for node: Node in get_tree().get_nodes_in_group(StoryCastScript.GROUP):
        var lyra := node as Node3D
        var shown: bool = _story_lyra_visible(str(lyra.get_meta("story_region", "")), chapter, finale)
        if lyra.visible != shown:
            lyra.visible = shown
        var marker: Node3D = lyra.get_node_or_null("StoryMarker") as Node3D
        if marker != null:
            marker.visible = shown and talk_new


func _story_lyra_visible(region: String, chapter: int, finale: bool) -> bool:
    var boss_down: bool = quest_manager.get_status("ch1_boss") in [QuestManager.COMPLETED, QuestManager.REWARDED]
    if finale:
        return region == "r0_village"
    if region == "r0_village":
        return chapter <= 1 and not boss_down and quest_manager.get_status(QuestManager.OPENING_QUEST) == QuestManager.REWARDED
    if region == "r2_coast":
        return chapter == 2 or (chapter <= 1 and boss_down)
    return int(STORY_REGION_CHAPTER.get(region, late.region_chapter(region))) == chapter


func _story_lyra_key() -> String:
    if quest_manager.get_status("ch7_epilogue") == QuestManager.REWARDED:
        return str(late.story_chapter()) if late.story_chapter() > 0 else "finale"
    return str(maxi(1, quest_manager.current_chapter))


## Nói chuyện với Lyra (action của NPC Lyra trong builder vùng): vài câu đồng hành theo chương.
func _story_talk_lyra() -> void:
    if dialogue_overlay != null:
        return
    var key: String = _story_lyra_key()
    var beats: Array = (_story_data().get("lyra", {}) as Dictionary).get(key, [])
    var lyra_node: Node3D = null
    for node: Node in get_tree().get_nodes_in_group(StoryCastScript.GROUP):
        if (node as Node3D).is_visible_in_tree():
            lyra_node = node
            break
    _set_hud_visible(false)
    dialogue_overlay = DialogueOverlayScript.new()
    dialogue_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
    hud_layer.add_child(dialogue_overlay)
    var fallback: String = "" if not beats.is_empty() else "Đừng lo, có ta ở đây rồi."
    dialogue_overlay.start("Lyra", fallback, "Đóng", lyra_node, player.global_position)
    dialogue_overlay.portrait_lookup = _story_portrait
    dialogue_overlay.beats_finished.connect(func() -> void:
        story_state["seen"]["lyra:" + key] = true
        _story_sync_companions()
        _queue_save())
    dialogue_overlay.closed.connect(func() -> void:
        _set_hud_visible(true)
        dialogue_overlay = null)
    if not beats.is_empty():
        dialogue_overlay.play_beats(beats, story_state["flags"])


## Thêm câu kết: ở lại mặt đất + câu theo tuyến lựa chọn + vết nứt Aether (móc trong _finish_story).
func _story_ending_lines(lines: Array[String]) -> Array[String]:
    var ending: Dictionary = _story_data().get("ending", {})
    var extra: Array[String] = []
    for key: String in ["stay", _story_path(), "rift"]:
        if not key.is_empty() and ending.has(key):
            extra.append(str(ending[key]))
    # Giữ nguyên số dòng (nhịp hồi kết đã định thời): ghép mỗi dòng cốt truyện vào sau
    # một dòng cũ bằng "\n", chừa dòng cuối "thế giới vẫn rộng mở" đứng riêng.
    var result: Array[String] = lines.duplicate()
    var slots: int = maxi(1, result.size() - 1)
    for i: int in extra.size():
        var at: int = mini(i, slots - 1)
        if at >= result.size():
            result.append(extra[i])
        else:
            result[at] = result[at] + "\n" + extra[i]
    return result


## Chỉ số thành tựu "story:*" (danh hiệu Linh Hồn Gác Hải Đăng / Ngọn Đèn Nhân Từ / Lưỡi Gươm Cương Quyết).
func _story_metrics(metrics: Dictionary) -> void:
    var finale: bool = quest_manager.get_status("ch7_epilogue") == QuestManager.REWARDED
    var path: String = _story_path()
    metrics["story:twist"] = int(quest_manager.get_status("ch4_summit") == QuestManager.REWARDED)
    metrics["story:path_mercy"] = int(finale and path == "mercy")
    metrics["story:path_resolve"] = int(finale and path == "resolve")


# ---------- Season pass (Đợt C2) ----------
## Hành Trình Mùa 30 ngày: logic ở prototype/net/season_pass.gd (khóa save "season"), dữ liệu
## data/liveops/season_pass.json, popup prototype/ui/season_pass_popup.gd. Mọi hoạt động gọi MỘT cửa
## _season_record(event, amount): kill/boss_kill (_on_enemy_defeated), rift_run (aether_rift._complete_run),
## spire_floor (aether_spire._on_floor_cleared), forge (ShopMenu.forged), fish (_start_fishing),
## bounty (bounty_board.turn_in), dungeon_clear (instance_dungeon._finish, _finish_dungeon), login (boot/ngày mới).
## Nút HUD "Hành Trình Mùa" cạnh "7 Ngày", nằm trong group "tutorial_hud_2" (hiện từ bậc hướng dẫn 2), có chấm đỏ.
## Chạy hoàn toàn offline; nếu có prototype/net/net_client.gd thì hỏi GET /api/season/current (không chặn khung hình).
const SeasonPassScript := preload("res://prototype/net/season_pass.gd")
const SeasonPassPopupScript := "res://prototype/ui/season_pass_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
const SEASON_HUD_SLOT := 5
const SEASON_TICK_SECONDS := 30.0
var season_pass: RefCounted
var season_button: Button
var season_badge: Panel
var _season_saved: Dictionary = {}
var _season_timer: Timer

func _season() -> RefCounted:
    if season_pass == null:
        season_pass = SeasonPassScript.new()
        season_pass.restore(_season_saved)
    return season_pass

func _season_load(data: Dictionary) -> void:
    var saved: Variant = data.get("season", {})
    _season_saved = (saved as Dictionary).duplicate(true) if saved is Dictionary else {}
    season_pass = null

func _season_to_save() -> Dictionary:
    return _season().to_save() if season_pass != null else _season_saved.duplicate(true)

func _season_boot() -> void:
    if not Release.feature("season"):
        return
    _season_sync()
    _season_build_hud()
    if _season_timer == null:
        _season_timer = Timer.new()
        _season_timer.name = "SeasonTimer"
        _season_timer.wait_time = SEASON_TICK_SECONDS
        _season_timer.timeout.connect(_season_sync)
        add_child(_season_timer)
        _season_timer.start()
    _season_fetch_remote()
    _season_refresh()

## Đồng bộ ngày/tuần/mùa; ngày mới → nhiệm vụ "login"; qua mùa → cộng phần thưởng tự nhận.
func _season_sync() -> void:
    if char_stats == null:
        return
    var s: RefCounted = _season()
    var result: Dictionary = s.sync(char_stats.level)
    if bool(result.get("new_day", false)):
        _season_record("login")
    if not s.pending_grants.is_empty():
        var n: int = s.apply_pending(char_stats)
        if n > 0:
            _show_progress_banner(Loc.t("Mùa cũ đã khép · tự nhận %d phần thưởng còn lại") % n)
        _queue_save()
    if bool(result.get("rolled", false)) or bool(result.get("new_week", false)):
        _queue_save()
    _season_refresh()

## Cửa ghi nhận hoạt động duy nhất cho Hành Trình Mùa (gọi 1 dòng từ nơi hoạt động xảy ra).
func _season_record(event: String, amount: int = 1) -> void:
    if char_stats == null or training_mode:
        return
    if event == "dungeon_clear":
        _analytics_track("dungeon_clear", {"difficulty": _analytics_dungeon_difficulty()})  # Analytics (Đợt D)
    if not Release.feature("season"):
        return
    var s: RefCounted = _season()
    if s.daily_key.is_empty():
        s.sync(char_stats.level)
    var before: int = s.level()
    var done: Array[Dictionary] = s.record(event, amount)
    for m: Dictionary in done:
        _show_combat_text(Loc.t("Nhiệm vụ mùa hoàn thành · %s · +%d XP") % [Loc.t(str(m["name"])), int(m["xp"])])
    if s.level() > before:
        _show_progress_banner(Loc.t("Hành Trình Mùa · lên cấp %d") % s.level())
        _analytics_track("season_level", {"level": s.level()})  # Analytics (Đợt D)
    if not done.is_empty():
        _season_refresh()
        _queue_save()

func _season_on_enemy_defeated(enemy: PrototypeEnemy) -> void:
    _season_record("kill")
    if enemy.rank == "boss":
        _season_record("boss_kill")

func _season_on_shop_forged(_refining: bool, _success: bool) -> void:
    _season_record("forge")

func _season_build_hud() -> void:
    if hud_root == null or is_instance_valid(season_button):
        return
    # Nhãn HUD ngắn "Mùa" (cỡ 15 như các nút khác) để không tràn ô 74 px; tiêu đề popup vẫn là "Hành Trình Mùa".
    season_button = _daily_make_hud_button("SeasonPass", SEASON_HUD_SLOT, "Mùa",
        _hud_small_icon("res://assets/icons/game-icons/passive_eagle.svg"), _season_open)
    season_button.tooltip_text = "Hành Trình Mùa"
    season_badge = Panel.new()
    season_badge.name = "Badge"
    var dot := StyleBoxFlat.new()
    dot.bg_color = CozyTheme.BAD
    dot.border_color = CozyTheme.CREAM
    dot.set_border_width_all(3)
    dot.set_corner_radius_all(12)
    season_badge.add_theme_stylebox_override("panel", dot)
    season_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    season_badge.position = Vector2(56.0, -8.0)
    season_badge.size = Vector2(24.0, 24.0)
    season_badge.visible = false
    season_button.add_child(season_badge)
    _apply_tutorial_hud()

func _season_refresh() -> void:
    if is_instance_valid(season_badge):
        season_badge.visible = _season().has_claimable()

func _season_open() -> void:
    if char_stats == null or popup_layer == null:
        return
    _season_sync()
    load(SeasonPassPopupScript).open(self, _season(), func() -> void:
        _season_refresh()
        _queue_save())

## Mùa từ máy chủ (tùy chọn). Không có net_client hoặc offline → giữ mùa tính offline.
## Dùng client duy nhất của netclient (biến `net_client` hoặc node con "NetClient") nếu có; chạy nền, không chặn.
func _season_fetch_remote() -> void:
    var net: Variant = get("net_client")
    if not (net is Node) and liveops != null:
        net = liveops.get("net")  # NetClient là con của LiveOps (Đợt C2)
    if not (net is Node):
        net = get_node_or_null("NetClient")
    if not (net is Node) or not (net as Node).has_method("online") or not net.online():
        return
    var res: Variant = await net.api("GET", "/api/season/current")
    if is_inside_tree() and res is Dictionary and _season().apply_server_season(res):
        _season_sync()


# ---------- Village meta (Đợt C1) ----------
## Nâng Cấp Làng Lam Vụ + Bến Thuyền Thám Hiểm: logic ở prototype/rpg/village_meta.gd (khóa save khay "village";
## chuyến thám hiểm + EXP chờ của nhân vật phụ ở account_save.json). Popup: prototype/ui/village_upgrade_popup.gd,
## prototype/ui/expedition_popup.gd. Điểm tương tác ở r0_village_builder.gd (bảng "Nâng Cấp Làng" cạnh chợ,
## Bến Thuyền ở cổng Đông). Lò rèn (shop_menu) đọc hiệu ứng qua VillageMetaScript.active.
const VillageMetaScript := preload("res://prototype/rpg/village_meta.gd")
const VillageUpgradePopupScript := "res://prototype/ui/village_upgrade_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
const ExpeditionPopupScript := "res://prototype/ui/expedition_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
var village_meta: RefCounted
var _village_exp_note: int = 0

func _village() -> RefCounted:
    if village_meta == null:
        village_meta = VillageMetaScript.new()
    VillageMetaScript.active = village_meta
    return village_meta

## Gọi trong _load_game ngay sau char_stats.from_dict: khôi phục cấp công trình (save cũ thiếu → cấp 1) và cộng
## EXP thám hiểm đang chờ của chính khay này (không bao giờ ghi vào file khay khác).
func _village_load(data: Dictionary) -> void:
    village_meta = VillageMetaScript.new()
    village_meta.restore(data.get("village", {}))
    VillageMetaScript.active = village_meta
    village_meta.apply_to_daily(_daily())
    _village_exp_note = VillageMetaScript.apply_pending_exp(char_stats, VillageMetaScript.active_slot_index())

func _village_to_save() -> Dictionary:
    return _village().to_save()

func _village_boot() -> void:
    var v: RefCounted = _village()
    v.garden_guard_clock()
    v.apply_to_daily(_daily())
    _village_refresh_world()
    if _village_exp_note > 0:
        var gained: int = _village_exp_note
        _village_exp_note = 0
        _save_game()  # chốt EXP vừa cộng vào file khay (account đã xoá phần chờ)
        call_deferred("_show_progress_banner", Loc.t("Trở về từ chuyến thám hiểm · +%d EXP") % gained)

func _village_refresh_world() -> void:
    if village_root != null and village_root.has_method("set_village_levels"):
        village_root.set_village_levels(_village().levels)

func _village_after_change() -> void:
    _analytics_village_diff()  # Analytics (Đợt D)
    _village().apply_to_daily(_daily())
    _daily_refresh()
    _village_refresh_world()
    _queue_save()

func _village_open_upgrades() -> void:
    if char_stats == null or popup_layer == null:
        return
    _analytics_village_levels = _village().levels.duplicate()  # Analytics (Đợt D)
    load(VillageUpgradePopupScript).open(self, _village(), _village_after_change)

func _village_open_expedition() -> void:
    if char_stats == null or popup_layer == null:
        return
    load(ExpeditionPopupScript).open(self, _village(), _village_after_change)


# ---------- LiveOps net (Đợt C2) ----------
## Client offline-first: prototype/net/ (net_client, liveops, rift_mutators, ghost_arena, week, account_panel).
## Mặc định BASE_URL rỗng → không request nào; luật tuần dùng công thức cục bộ, bóng ma cục bộ, kỷ lục cục bộ.
## Save: khoá "liveops" theo khay (xem liveops.gd); thiết bị/phiên ở tài khoản ("liveops_net").
const LiveOpsScript := preload("res://prototype/net/liveops.gd")
const GhostArenaScript := preload("res://prototype/net/ghost_arena.gd")
const LeaderboardPopupScript := "res://prototype/ui/leaderboard_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
const GhostArenaPopupScript := "res://prototype/ui/ghost_arena_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
const AccountPanelScript := "res://prototype/net/account_panel.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
var liveops: Node
var ghost_arena: Node
var _liveops_saved: Dictionary = {}

func _liveops_setup() -> void:
    if liveops != null:
        return
    liveops = LiveOpsScript.new()
    liveops.name = "LiveOps"
    liveops.process_mode = Node.PROCESS_MODE_ALWAYS  # HTTP vẫn chạy khi menu tạm dừng cây
    add_child(liveops)
    liveops.setup(self)
    liveops.restore(_liveops_saved)
    ghost_arena = GhostArenaScript.new()
    ghost_arena.name = "GhostArena"
    add_child(ghost_arena)
    ghost_arena.setup(self)
    if aether_rift != null and not aether_rift.run_finished.is_connected(_liveops_on_rift_finished):
        aether_rift.run_finished.connect(_liveops_on_rift_finished)
    if aether_spire != null and not aether_spire.floor_cleared.is_connected(_liveops_on_spire_floor):
        aether_spire.floor_cleared.connect(_liveops_on_spire_floor)
    # Đồng bộ nền sau khi vào game (không chặn màn tải). Offline: boot_sync thoát ngay.
    if liveops.online() and not training_mode and is_inside_tree():
        get_tree().create_timer(2.5, true).timeout.connect(func() -> void:
            if is_instance_valid(liveops):
                liveops.boot_sync())

func _liveops_load(data: Dictionary) -> void:
    var saved: Variant = data.get("liveops", {})
    _liveops_saved = (saved as Dictionary).duplicate(true) if saved is Dictionary else {}
    if liveops != null:
        liveops.restore(_liveops_saved)

func _liveops_to_save() -> Dictionary:
    return liveops.to_save() if liveops != null else _liveops_saved.duplicate(true)

func _liveops_after_save() -> void:
    if liveops != null:
        liveops.note_saved()

func _liveops_on_quit() -> void:
    if liveops != null:
        liveops.on_quit()

func _liveops_on_rift_finished(completed: bool) -> void:
    _analytics_rift_end(completed)  # Analytics (Đợt D)
    if liveops != null and aether_rift != null and aether_rift.weekly and completed:
        liveops.on_rift_finished(true, aether_rift.rooms.size(), int(aether_rift.liveops_mutators.last_duration_s))

func _liveops_on_spire_floor(floor_number: int) -> void:
    _analytics_track("spire_floor", {"floor": floor_number})  # Analytics (Đợt D)
    if liveops == null or aether_spire == null:
        return
    var seconds: int = roundi(Time.get_ticks_msec() / 1000.0 - float(aether_spire.get("_floor_started")))
    liveops.on_spire_floor(floor_number, maxi(0, seconds))

func _liveops_open_leaderboard(board: String = "rift_week") -> void:
    if liveops != null and popup_layer != null:
        load(LeaderboardPopupScript).open(self, liveops, board)

func _liveops_open_ghost_arena() -> void:
    if liveops == null or popup_layer == null or in_instance():
        return
    load(GhostArenaPopupScript).open(self, liveops, ghost_arena)

## Thêm nút "Bảng Xếp Hạng" vào popup cổng Tháp vừa mở (popup cuối trong popup_layer).
func _liveops_decorate_spire_gate() -> void:
    if popup_layer == null or popup_layer.get_child_count() == 0:
        return
    var popup := popup_layer.get_child(popup_layer.get_child_count() - 1) as ModalPopup
    if popup == null or popup.title_label.text != "Tháp Aether" or not Release.feature("leaderboard"):
        return
    var board := Button.new()
    board.name = "LeaderboardButton"
    board.text = "Bảng Xếp Hạng"
    board.custom_minimum_size = Vector2(300, 64)
    board.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    board.theme_type_variation = &"GhostButton"
    board.pressed.connect(func() -> void:
        popup.close()
        _liveops_open_leaderboard("spire"))
    popup.body.add_child(board)

func _liveops_menu_rows(popup: ModalPopup) -> void:
    if liveops == null:
        return
    var account := Button.new()
    account.name = "AccountButton"
    account.text = "Tài Khoản"
    account.custom_minimum_size = Vector2(300, 64)
    account.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    account.theme_type_variation = &"GhostButton"
    account.pressed.connect(func() -> void:
        popup.close()
        load(AccountPanelScript).open(self, liveops))
    _menu_extra_grid(popup).add_child(account)


# ---------- Endgame shops (Đợt D) ----------
## Cửa Hàng Rạn Nứt (rift_point) / Cửa Hàng Đấu Trường (arena_point): prototype/world/endgame_shop.gd,
## popup prototype/ui/endgame_shop_popup.gd, dữ liệu data/world/endgame_shop.json.
## Save theo khay: khoá "endgame_shop" = {week_id, bought}; save cũ thiếu khoá → mặc định. Nút vào ở popup cổng
## Rạn Nứt (aether_rift.open_gate) và popup Đấu Bóng Ma.
const EndgameShopScript := preload("res://prototype/world/endgame_shop.gd")
const EndgameShopPopupScript := "res://prototype/ui/endgame_shop_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
var _endgame_shop: RefCounted
var endgame_shop: RefCounted:
    get:
        if _endgame_shop == null:
            _endgame_shop = EndgameShopScript.new()
        return _endgame_shop

func _endgame_shop_load(data: Dictionary) -> void:
    endgame_shop.restore(data.get("endgame_shop", {}))

func _endgame_shop_to_save() -> Dictionary:
    return endgame_shop.to_save()

func _endgame_shop_open(shop_id: String) -> ModalPopup:
    if popup_layer == null:
        return null
    return load(EndgameShopPopupScript).open(self, endgame_shop, shop_id)


# ---------- Thú Đồng Hành (bản 2.3) ----------
## Luật + bản lưu: prototype/rpg/pets_db.gd; cảnh: prototype/world/pets.gd; popup: prototype/ui/pets_popup.gd.
const PetsDB := preload("res://prototype/rpg/pets_db.gd")
const PetsPopupScript := "res://prototype/ui/pets_popup.gd"
var pets: Node3D

func _pets_build() -> void:
    if PetsDB.ids().is_empty():
        return
    pets = load("res://prototype/world/pets.gd").new()
    pets.build(self)
    npcs.append_array(pets.interactions)

## Vừa kết bạn hoặc lên độ thân: xét lại thành tựu.
func _pets_changed() -> void:
    _check_achievements()

func _pets_menu_row(popup: ModalPopup) -> void:
    if pets == null:
        return
    var b := Button.new()
    b.name = "PetsButton"
    b.text = "Thú Đồng Hành"
    b.custom_minimum_size = Vector2(300, 64)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    b.theme_type_variation = &"GhostButton"
    b.pressed.connect(func() -> void:
        popup.close()
        load(PetsPopupScript).open(self))
    _menu_extra_grid(popup).add_child(b)


# ---------- Cosmetics (Đợt D) ----------
## Trang Phục & Hào Quang: logic + lưu tài khoản ở prototype/rpg/cosmetics.gd, dữ liệu data/progression/cosmetics.json,
## popup prototype/ui/cosmetics_popup.gd (nút "Trang Phục" trong Menu tạm dừng). Chỉ trang trí, không cộng chỉ số.
## - Khung: vòng "CosmeticFrame" quanh chân dung HUD (PlayerStatus).
## - Danh hiệu: "CosmeticTitleTag" ngay sau tên HUD, THAY danh hiệu Chuyển Chức ở ô "tên · danh hiệu".
## - Hào quang: "CosmeticAura" (1 quad + shader) gắn ở gốc người chơi; tắt trong hầm/phó bản.
const CosmeticsScript := preload("res://prototype/rpg/cosmetics.gd")
const CosmeticsPopupScript := "res://prototype/ui/cosmetics_popup.gd"  # Đợt D (ram): nạp khi mở (load), không preload lúc boot
var _cosmetics_timer: Timer

## Gộp danh sách theo khay (season.cosmetics, liveops "cosmetics") vào tài khoản; idempotent.
func _cosmetics_sync_lists() -> int:
    var lists: Array = []
    if season_pass != null:
        lists.append(season_pass.get("cosmetics"))
    elif _season_saved is Dictionary:
        lists.append((_season_saved as Dictionary).get("cosmetics", []))  # mùa dựng lười: đọc bản lưu
    if liveops != null and liveops.get("state") is Dictionary:
        lists.append((liveops.get("state") as Dictionary).get("cosmetics", []))
    return CosmeticsScript.merge_lists(lists)

func _cosmetics_on_load(data: Dictionary) -> void:
    CosmeticsScript.merge_from_save(data)
    _cosmetics_apply_hud()

func _cosmetics_on_changed(_kind: String) -> void:
    if is_inside_tree():
        _update_progress_hud()  # gọi lại _cosmetics_apply_hud()

func _cosmetics_open_popup(tab: int = 0) -> void:
    if popup_layer != null:
        load(CosmeticsPopupScript).open(self, tab)

func _cosmetics_menu_row(popup: ModalPopup) -> void:
    if not Release.feature("cosmetics"):
        return
    var b := Button.new()
    b.name = "CosmeticsButton"
    b.text = "Trang Phục & Hào Quang"
    b.custom_minimum_size = Vector2(300, 64)
    b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    b.theme_type_variation = &"GhostButton"
    b.pressed.connect(func() -> void:
        popup.close()
        _cosmetics_open_popup())
    _menu_extra_grid(popup).add_child(b)

## Đồng bộ khung + hào quang + danh hiệu với món đang trang bị. Rẻ: chỉ dựng lại khi id đổi.
func _cosmetics_apply_hud() -> void:
    if not CosmeticsScript.events().changed.is_connected(_cosmetics_on_changed):
        CosmeticsScript.events().changed.connect(_cosmetics_on_changed)
    _cosmetics_apply_frame()
    _cosmetics_apply_aura()
    _cosmetics_apply_title()

func _cosmetics_apply_frame() -> void:
    if level_label == null or level_label.get_parent() == null:
        return
    var badge: Control = level_label.get_parent() as Control
    var top: Control = badge.get_parent() as Control
    if top == null:
        return
    var id: String = CosmeticsScript.equipped("frame")
    var ring: Control = top.get_node_or_null("CosmeticFrame") as Control
    if ring != null and str(ring.get_meta("cosmetic_id", "")) == id:
        return
    if ring != null:
        top.remove_child(ring)
        ring.queue_free()
    if id.is_empty():
        return
    ring = CosmeticsScript.make_frame_ring(id, 57.0)
    ring.position = Vector2(78.0, 90.0) - ring.size * 0.5  # tâm chân dung (24,36)+108/2
    top.add_child(ring)
    top.move_child(ring, badge.get_index())  # dưới huy hiệu cấp

func _cosmetics_apply_aura() -> void:
    if player == null or not is_instance_valid(player):
        return
    var id: String = CosmeticsScript.equipped("aura")
    var aura: Node3D = player.get_node_or_null("CosmeticAura") as Node3D
    if aura != null and str(aura.get_meta("cosmetic_id", "")) != id:
        player.remove_child(aura)
        aura.queue_free()
        aura = null
    if id.is_empty():
        if _cosmetics_timer != null:
            _cosmetics_timer.stop()
        return
    if aura == null:
        aura = CosmeticsScript.make_aura_node(id)
        var feet_y: float = 0.0
        if player.body_collision != null and player.body_collision.shape is CapsuleShape3D:
            feet_y = player.body_collision.position.y - (player.body_collision.shape as CapsuleShape3D).height * 0.5
        aura.position = Vector3(0.0, feet_y, 0.0)
        player.add_child(aura)
    if _cosmetics_timer == null:
        _cosmetics_timer = Timer.new()
        _cosmetics_timer.name = "CosmeticAuraTimer"
        _cosmetics_timer.wait_time = 1.0
        _cosmetics_timer.timeout.connect(_cosmetics_update_aura_visibility)
        add_child(_cosmetics_timer)
    if _cosmetics_timer.is_inside_tree() and _cosmetics_timer.is_stopped():
        _cosmetics_timer.start()
    _cosmetics_update_aura_visibility()

## Tắt hào quang trong hầm / phó bản / đấu trường thử thách (không che combat).
func _cosmetics_update_aura_visibility() -> void:
    if player == null or not is_instance_valid(player):
        return
    var aura: Node3D = player.get_node_or_null("CosmeticAura") as Node3D
    if aura != null:
        aura.visible = not (in_dungeon or in_instance() or is_instance_valid(_trial_arena))

func _cosmetics_apply_title() -> void:
    if name_label == null or name_label.get_parent() == null or char_stats == null:
        return
    var row: Control = name_label.get_parent() as Control
    var id: String = CosmeticsScript.equipped("title")
    var text: String = ""
    if id.begins_with(CosmeticsScript.ACH_PREFIX):
        if CosmeticsScript.display_name(id) in Achievements.titles(char_stats):
            text = CosmeticsScript.display_name(id)
    elif not id.is_empty():
        text = CosmeticsScript.display_name(id)
    var tag: Label = row.get_node_or_null("CosmeticTitleTag") as Label
    if text.is_empty():
        if tag != null:
            row.remove_child(tag)
            tag.queue_free()
        return
    var shown: String = char_stats.display_name()
    name_label.text = shown + " · "
    name_label.add_theme_font_size_override("font_size", 24)
    if tag == null:
        tag = CozyTheme.label_style(Label.new(), 24, Color.WHITE, true, 6)
        tag.name = "CosmeticTitleTag"
        tag.clip_text = true
        tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.add_child(tag)
    tag.text = text
    tag.add_theme_color_override("font_color", CosmeticsScript.color_of(id, Color("#FFD36B")))
    var font: Font = name_label.get_theme_font("font")
    var w: float = font.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x if font != null else 160.0
    tag.position = name_label.position + Vector2(w, 0.0)
    tag.size = Vector2(maxf(60.0, name_label.size.x - w), name_label.size.y)


# ---------- Analytics (Đợt D) ----------
## Analytics nhẹ, ẩn danh: liveops.track → prototype/net/net_client.gd (bộ đệm ≤ 200 ở tài khoản, gửi lô ≤ 1 lần/60 s
## và khi thoát; BASE_URL rỗng → chỉ đệm, 0 request). Tắt bằng công tắc "Gửi dữ liệu sử dụng ẩn danh" (account_panel.gd).
## Tên/prop hợp lệ: backend/src/analytics.js. Điểm móc (1 dòng mỗi chỗ): session_start (_ready sau _season_boot),
## season_level + dungeon_clear (_season_record), rift_run_end (_liveops_on_rift_finished), spire_floor
## (_liveops_on_spire_floor), village_upgrade (_village_after_change), tutorial_stage (ftue_director.set_stage),
## purchase_stub_tapped (season_pass_popup._premium_dialog).
const AnalyticsNetScript := preload("res://prototype/net/net_client.gd")
var _analytics_village_levels: Dictionary = {}

func _analytics_track(event_name: String, props: Dictionary = {}) -> void:
    if training_mode:
        return
    if liveops != null and liveops.has_method("track"):
        liveops.track(event_name, props)
    else:
        AnalyticsNetScript.buffer_event(event_name, props)  # LiveOps chưa dựng: vẫn đệm, gửi sau

func _analytics_dungeon_difficulty() -> String:
    return str(instance_dungeon.difficulty) if instance_dungeon != null and in_instance() else "normal"

func _analytics_rift_end(completed: bool) -> void:
    if aether_rift == null:
        return
    var weekly: bool = bool(aether_rift.get("weekly"))
    var props: Dictionary = {"weekly": weekly, "completed": completed, "rooms": aether_rift.rooms.size() if completed else 0}
    if weekly and aether_rift.get("liveops_mutators") != null:
        props["duration_s"] = int(aether_rift.liveops_mutators.last_duration_s)
    _analytics_track("rift_run_end", props)

func _analytics_village_diff() -> void:
    if village_meta == null:
        return
    var now_levels: Dictionary = village_meta.levels
    for id: Variant in now_levels:
        if int(now_levels[id]) > int(_analytics_village_levels.get(id, now_levels[id])):
            _analytics_track("village_upgrade", {"building": str(id), "level": int(now_levels[id])})
    _analytics_village_levels = now_levels.duplicate()
