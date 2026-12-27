extends RefCounted
## Phần chạy trong game của các vùng thêm sau bản 2.0 (danh sách: late_layouts.gd). prototype_main giữ một bản
## (`late`) và chỉ gọi vào đây, nên thêm vùng mới không phải sửa prototype_main nữa.

const Late := preload("res://prototype/world/late_layouts.gd")
const Release := preload("res://prototype/rpg/release_gate.gd")
const MapArea := preload("res://prototype/map_area.gd")
const AbyssSelf := preload("res://prototype/vfx/abyss_self.gd")
const SEEN: Array[String] = [QuestManager.ACTIVE, QuestManager.COMPLETED, QuestManager.REWARDED]
const CHEST_GOLD: int = 130
const SHOW_MARGIN: float = 40.0

var game: Node
var roots: Dictionary = {}
var maps: Dictionary = {}
var _mood: String = ""
var _mood_light: float = 0.0


func _init(main: Node) -> void:
	game = main
	for id: String in Late.ALL:
		maps[id] = MapArea.new(false, Vector3.ZERO, game.world_data, id)


func has(id: String) -> bool:
	return Late.has(id)


func ids() -> Array:
	return Late.ALL.keys()


func map_list() -> Array:
	return maps.values()


func layout(id: String) -> GDScript:
	return Late.ALL[id]


func map_at(at: Vector3) -> RefCounted:
	return maps.get(Late.region_at(at))


func streamer_at(at: Vector3) -> WorldStreamer:
	var id: String = Late.region_at(at)
	if id.is_empty():
		return null
	var root: Node = game._ensure_region_built(id)
	return root.streamer if root != null else null


func build_root(id: String) -> Node3D:
	roots[id] = load("res://world/regions/%s/region.tscn" % id).instantiate() as Node3D
	return roots[id]


# --- bản lưu ------------------------------------------------------------------------------
func save_masks() -> Dictionary:
	var out: Dictionary = {}
	for id: String in maps:
		out[id] = maps[id].save_mask()
	return out


func restore_masks(saved: Dictionary) -> void:
	for id: String in maps:
		maps[id].restore(str(saved.get(id, "")))


## Vị trí an toàn khi tải bản lưu; INF nếu điểm này không thuộc vùng thêm sau.
func loaded_position(at: Vector3) -> Vector3:
	var id: String = Late.region_at(at)
	if id.is_empty():
		return Vector3.INF
	var spot := Vector2(at.x, at.z)
	if not Late.walkable(id, spot):
		spot = layout(id).LANDING
	return Vector3(spot.x, Late.height(id, spot) + 0.2, spot.y)


func restore_claims(id: String) -> void:
	var root: Node = roots.get(id)
	for switch_id: String in root.switches:
		if game._swamp_claims.has(switch_id):
			root.set_switch(switch_id, true)
	sync_switch_quests()


# --- mỗi khung ----------------------------------------------------------------------------
func update_visibility(at: Vector3) -> void:
	for id: String in roots:
		var root: Node3D = roots[id]
		var near: bool = (layout(id).BOUNDS as Rect2).grow(SHOW_MARGIN).has_point(Vector2(at.x, at.z))
		if root.visible != near:
			root.visible = near
		if near:
			AbyssSelf.hero = game.char_stats.character_id
			root.streamer.update_position(at)
			root.follow(at)


## Nhạc nền của vùng đang đứng ("" = để prototype_main chọn).
func music_at(at: Vector3) -> StringName:
	var id: String = Late.region_at(at)
	return layout(id).MOOD["music"] if not id.is_empty() else &""


## Phủ ánh sáng, sương của vùng lên trên phần chung; `fog` = (mật độ, bắt đầu, kết thúc) đang tính dở.
func apply_mood(delta: float, at: Vector3, sun: DirectionalLight3D, env: Environment, fog: Vector3) -> Vector3:
	var here: String = Late.region_at(at)
	if not here.is_empty():
		_mood = here
	_mood_light = move_toward(_mood_light, float(not here.is_empty()), delta * 1.2)
	if _mood_light <= 0.0 or _mood.is_empty():
		return fog
	var mood: Dictionary = layout(_mood).MOOD
	sun.light_color = sun.light_color.lerp(mood["sun"], _mood_light)
	sun.light_energy = lerpf(sun.light_energy, float(mood["energy"]), _mood_light)
	env.ambient_light_color = env.ambient_light_color.lerp(mood["ambient"], _mood_light)
	env.fog_light_color = env.fog_light_color.lerp(mood["fog"], _mood_light)
	return fog.lerp(mood["fog_range"], _mood_light)


# --- quái ---------------------------------------------------------------------------------
func spawn_height(id: String, at: Vector3) -> float:
	return Late.height(id, Vector2(at.x, at.z)) + 0.22


func spawn_allowed(zone: Dictionary, at: Vector3, current: RefCounted) -> bool:
	var id: String = zone.region
	if current != maps[id] or not Late.walkable(id, Vector2(at.x, at.z)) or not roots.has(id):
		return false
	var quest: String = str(zone.get("unlock_quest", ""))
	# Boss đã làm hoà trong cốt truyện (Nyx) thì không quay lại đánh nữa.
	if zone.get("retire", false) and game.quest_manager.get_status(quest) in [QuestManager.COMPLETED, QuestManager.REWARDED]:
		return false
	return quest.is_empty() or game.quest_manager.get_status(quest) in SEEN


func is_boss(enemy: Node) -> bool:
	return enemy.rank == "boss" and Late.has(str(EnemyDB.get_def(enemy.archetype_id).get("region", "")))


# --- đi lại -------------------------------------------------------------------------------
## Đã được bay tới vùng này chưa (có trong bản này và nhiệm vụ mở đường đã nhận).
func reachable(id: String) -> bool:
	return Release.region(id) and game.quest_manager.get_status(str(layout(id).TRAVEL["quest"])) in SEEN


## Đặt rồng / cổng đi tới vùng mới ở vùng cũ, khi vùng cũ đã dựng và đường đã mở. Gọi lại bao nhiêu lần cũng được.
func sync_travel_points() -> void:
	for root: Node in roots.values():
		if root.has_method("sync_story"):
			root.sync_story(game.quest_manager)
	for id: String in Late.ALL:
		var travel: Dictionary = layout(id).TRAVEL
		var home: Node3D = game._region_root(str(travel["from"]))
		if home == null or not reachable(id) or home.has_node("Travel_" + id):
			continue
		var node := Node3D.new()
		node.name = "Travel_" + id
		var spot: Vector3 = game.world_data.poi_position(str(travel["from_poi"]))
		node.position = spot
		home.add_child(node)
		var body: Node3D = (load(str(travel["model"])) as PackedScene).instantiate()
		body.position = travel.get("model_offset", Vector3.ZERO)
		body.rotation.y = float(travel.get("model_yaw", 0.0))
		body.scale = Vector3.ONE * float(travel.get("model_scale", 1.0))
		node.add_child(body)
		game.npcs.append({"node": node, "prompt": str(travel["prompt"]), "action": Callable(game, "_late_travel").bind(id)})


## Lối nối cho mũi tên chỉ đường, cùng dạng với prototype_main._route_links.
func route_links() -> Array:
	var links: Array = []
	for id: String in Late.ALL:
		if reachable(id):
			var travel: Dictionary = layout(id).TRAVEL
			links.append([game._map_area_by_id(str(travel["from"])), str(travel["from_poi"]), maps[id], str(travel["to_poi"]), 2])
	return links


## Chỗ hạ xuống khi bay tới `id`: vùng mới thì bãi đáp của nó, vùng cũ thì chỗ rồng đậu.
func arrival(id: String, coming_from: String) -> Vector3:
	if id == "r0_village":  # cửa về nhà ở Vực Thẳm
		return game.world_data.poi_position("npc_eira") + Vector3(2.5, 0.5, 2.5)
	var spot: Vector2
	if Late.has(id) and not (Late.has(coming_from) and str(layout(coming_from).TRAVEL["from"]) == id):
		spot = layout(id).LANDING
	else:
		var perch: Vector3 = game.world_data.poi_position(str(layout(coming_from).TRAVEL["from_poi"]))
		spot = Vector2(perch.x, perch.z)
	var ground: float = Late.height(id, spot) if Late.has(id) else game.world_data.poi_position(str(layout(coming_from).TRAVEL["from_poi"])).y
	return Vector3(spot.x, ground + 0.5, spot.y)


# --- công tắc nhiệm vụ (lăng kính…) ---------------------------------------------------------
func switches_done(id: String) -> int:
	return (layout(id).SWITCHES["ids"] as Array).filter(func(s: String) -> bool: return game._swamp_claims.has(s)).size()


func touch_switch(switch_id: String) -> void:
	for id: String in Late.ALL:
		var spec: Dictionary = layout(id).SWITCHES
		if switch_id not in spec["ids"]:
			continue
		if game._swamp_claims.has(switch_id) or not roots.has(id):
			return
		var node: Node3D = roots[id].switches[switch_id]
		if game.player.global_position.distance_to(node.global_position) > 5.0:
			return
		game._swamp_claims[switch_id] = true
		roots[id].set_switch(switch_id, false)
		Sfx.at(&"magic_cast", node.global_position)
		var total: int = (spec["ids"] as Array).size()
		var lit: int = switches_done(id)
		game._show_combat_text(str(spec["done"]) if lit == total else "%s · %d/%d" % [Loc.t(str(spec["step"])), lit, total])
		sync_switch_quests()
		game._save_game()
		return


## Công tắc bật trước khi nhận nhiệm vụ vẫn được tính.
func sync_switch_quests() -> void:
	for id: String in Late.ALL:
		var spec: Dictionary = layout(id).SWITCHES
		if switches_done(id) == (spec["ids"] as Array).size():
			game.quest_manager.record_event("solve", str(spec["event"]))


func switch_label(event: String) -> String:
	for id: String in Late.ALL:
		if layout(id).SWITCHES["event"] == event:
			return str(layout(id).SWITCHES["label"])
	return ""


## Công tắc chưa bật gần người chơi nhất (cho mũi tên nhiệm vụ).
func next_switch(event: String) -> Vector3:
	var best := Vector3.INF
	for id: String in Late.ALL:
		var spec: Dictionary = layout(id).SWITCHES
		if spec["event"] != event:
			continue
		for switch_id: String in spec["ids"]:
			var at: Vector3 = game.world_data.poi_position(switch_id)
			if not game._swamp_claims.has(switch_id) and (not best.is_finite()
					or game.player.global_position.distance_squared_to(at) < game.player.global_position.distance_squared_to(best)):
				best = at
	return best


# --- cốt truyện ---------------------------------------------------------------------------
## Chương thêm sau đang diễn ra (0 = chưa, vẫn ở hồi kết Chương 9). Tính từ lúc đã tới nơi.
func story_chapter() -> int:
	var quests: QuestManager = game.quest_manager
	if quests.current_chapter < 10:
		return 0
	for id: String in Late.ALL:
		if int(layout(id).CHAPTER) == quests.current_chapter:
			if quests.get_status(str(layout(id).TRAVEL["quest"])) in [QuestManager.COMPLETED, QuestManager.REWARDED] \
					and quests.get_status(str(layout(id).LAST_QUEST)) != QuestManager.REWARDED:
				return quests.current_chapter
	return 0


func region_chapter(region: String) -> int:
	return int(layout(region).CHAPTER) if Late.has(region) else -1
