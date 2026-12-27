extends Node3D
## Thú Đồng Hành trong thế giới (bản 2.3): con đang đi theo người chơi, thú hoang chờ kết bạn, và các tài lẻ
## chạy theo thời gian (đánh hơi, hồi phục, tặng quà). Luật và bản lưu ở prototype/rpg/pets_db.gd.

const Pets := preload("res://prototype/rpg/pets_db.gd")
const PetModel := preload("res://prototype/vfx/pet_model.gd")
const NameTag := preload("res://prototype/world/name_tag.gd")
const BUILD_RANGE := 48.0
const REACH := 4.5
const BODY_SCALE := 1.75  # máy quay ở xa: thú phải đủ to để nhìn rõ mặt
const KEEP_NEAR := 2.4
const TELEPORT := 16.0
const PULL_RADIUS := 3.6
const CALM_SECONDS := 6.0
const GIFT_FOOD: Array[String] = ["food_apple", "food_pear", "food_bread", "food_cheese", "food_jam", "food_honey", "food_carrot"]
const GIFT_SHARD: Array[String] = ["shard_wood", "shard_earth", "shard_fire", "shard_water", "shard_metal", "shard_light", "shard_dark"]
const HEART := Color("#FF8FA8")

var game: Node
var interactions: Array[Dictionary] = []
var wild: Dictionary = {}
var companion: Node3D
var _tag: Label3D
var _clock: float = 0.0
var _calm: float = 0.0
var _last_health: float = 0.0
var _gift_time: float = 0.0
var _idle_time: float = 0.0
var _heal_clock: float = 0.0
var _treasure: Node3D
var _found: Dictionary = {}


func build(host: Node) -> void:
	game = host
	name = "Pets"
	host.add_child(self)
	for id: String in Pets.ids():
		var at: Array = Pets.def_of(id)["pos"]
		var node := Node3D.new()
		node.name = "Wild_" + id
		node.position = Vector3(float(at[0]), float(at[1]), float(at[2]))
		node.rotation.y = float(Pets.def_of(id).get("yaw", 0.0))
		add_child(node)
		wild[id] = node
		interactions.append({"node": node, "prompt": "Cho ăn", "action": offer.bind(id)})
	sync()


## Khớp cảnh với bản lưu: thú đã kết bạn thì không còn ngoài hoang, con được chọn thì đi theo.
func sync() -> void:
	_show_wild()
	var id: String = Pets.active()
	if companion != null and companion.id != id:
		companion.queue_free()
		companion = null
		_treasure = null
	if companion == null and not id.is_empty():
		companion = PetModel.new()
		companion.name = "Companion"
		companion.setup(id)
		companion.scale = Vector3.ONE * BODY_SCALE
		add_child(companion)
		_tag = NameTag.attach(companion, "", "", 2.3)
		_tag.no_depth_test = true
		_gift_time = 0.0
		companion.global_position = _beside_player()


func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game.player):
		return
	_clock -= delta
	if _clock <= 0.0:
		_clock = 0.5
		_refresh_wild()
		_find_treasure()
	_watch_player(delta)
	if companion != null:
		_follow(delta)
		_give_gifts(delta)
		_recover(delta)


# ---------- Thú hoang ----------

## Màn mở đầu chưa xong thì chưa có thú, để người mới không bị rối.
func _show_wild() -> void:
	var ready: bool = game.quest_manager.get_status(QuestManager.OPENING_QUEST) == QuestManager.REWARDED
	for id: String in wild:
		wild[id].visible = ready and not Pets.owns(id)


func _refresh_wild() -> void:
	_show_wild()
	for id: String in wild:
		var node: Node3D = wild[id]
		if not node.visible:
			continue
		var near: bool = node.global_position.distance_to(game.player.global_position) < BUILD_RANGE
		var body: Node3D = node.get_node_or_null("Body")
		if near and body == null:
			body = PetModel.new()
			body.name = "Body"
			body.setup(id)
			body.scale = Vector3.ONE * BODY_SCALE
			node.add_child(body)
			NameTag.attach(node, "", "", 2.5)
			_write_wild_tag(id)
		elif not near and body != null:
			body.queue_free()
			node.remove_child(body)
			node.get_node("NameTag").queue_free()
			node.remove_child(node.get_node("NameTag"))


func _write_wild_tag(id: String) -> void:
	var tag: Label3D = wild[id].get_node_or_null("NameTag")
	if tag == null:
		return
	var need: int = Pets.need_of(id)
	tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tag.text = Loc.t(str(Pets.def_of(id)["name"]))
	if need > 0:
		tag.text += "  ♥ %d/%d" % [Pets.tamed(id), need]
	tag.modulate = HEART


func offer(id: String) -> void:
	var node: Node3D = wild[id]
	if Pets.owns(id) or game.player.global_position.distance_to(node.global_position) > REACH:
		return
	var who: String = Loc.t(str(Pets.def_of(id)["name"]))
	var body: Node3D = node.get_node_or_null("Body")
	match Pets.offer(id, game.char_stats):
		"":
			game._show_combat_text(Loc.t("%s muốn ăn %s") % [who, Loc.t(food_name(id))])
			return
		"fed":
			if body != null:
				body.eat()
			Sfx.at(&"item_pickup", node.global_position)
			game._show_combat_text("%s  ♥ %d/%d" % [who, Pets.tamed(id), Pets.need_of(id)])
			_write_wild_tag(id)
		"friend":
			Sfx.stinger(&"victory")
			game._show_progress_banner(Loc.t("Bạn mới · %s") % who)
			var at: Vector3 = node.global_position
			sync()
			companion.global_position = at
			companion.hop()
			game._pets_changed()
	game._save_game()


static func food_name(id: String) -> String:
	var item: ItemData = ItemDB.get_item(str(Pets.def_of(id)["food"]))
	return item.item_name if item != null else ""


# ---------- Đi theo ----------

func _beside_player() -> Vector3:
	var at: Vector3 = game.player.global_position + Vector3(1.6, 0.0, 1.1)
	return Vector3(at.x, _ground(at), at.z)


func _ground(at: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	for mask: int in [8, 1]:
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 6.0, mask, [game.player.get_rid()])
		var hit: Dictionary = space.intersect_ray(ray)
		if not hit.is_empty():
			return (hit["position"] as Vector3).y
	return game.player.global_position.y


func _follow(delta: float) -> void:
	var player: Node3D = game.player
	var at: Vector3 = companion.global_position
	var offset: Vector3 = player.global_position - at
	if offset.length() > TELEPORT or absf(offset.y) > 5.0:
		companion.global_position = _beside_player()
		companion.speed = 0.0
		return
	var goal: Vector3 = player.global_position
	var keep: float = KEEP_NEAR
	if _treasure != null and is_instance_valid(_treasure):
		var way: Vector3 = _treasure.global_position - player.global_position
		way.y = 0.0
		goal += way.normalized() * minf(4.0, way.length())
		keep = 0.4
	var step: Vector3 = goal - at
	step.y = 0.0
	var gap: float = step.length()
	var target: float = 0.0
	if gap > keep + (0.0 if companion.speed > 0.1 else 0.9):
		target = clampf((gap - keep) * 3.2, 1.2, 13.0)
	companion.speed = move_toward(companion.speed, target, delta * 22.0)
	if companion.speed > 0.05 and gap > 0.05:
		var way_now: Vector3 = step / gap
		at += way_now * minf(companion.speed * delta, gap)
		companion.rotation.y = lerp_angle(companion.rotation.y, atan2(way_now.x, way_now.z), minf(1.0, delta * 10.0))
	at.y = lerpf(companion.global_position.y, _ground(at), minf(1.0, delta * 12.0))
	companion.global_position = at


# ---------- Tài lẻ ----------

## Bán kính hút đồ rơi.
func pull_radius() -> float:
	return PULL_RADIUS + (Pets.bonus("magnet") if companion != null else 0.0)


## Tung xúc xắc cho tài lẻ tính theo phần trăm (hái giỏi, bắt cá).
func lucky(perk: String) -> bool:
	if companion == null or randf() * 100.0 >= Pets.bonus(perk):
		return false
	companion.hop()
	return true


func _watch_player(delta: float) -> void:
	var player: Node = game.player
	_calm = 0.0 if player.health < _last_health - 0.01 else _calm + delta
	_last_health = player.health
	_idle_time = 0.0 if Vector2(player.velocity.x, player.velocity.z).length() > 0.5 else _idle_time + delta


func calm() -> bool:
	if _calm < CALM_SECONDS:
		return false
	return not game.enemies.any(func(enemy: Node3D) -> bool:
		return is_instance_valid(enemy) and not enemy.dead and enemy.awakened and enemy.global_position.distance_to(game.player.global_position) < 14.0)


func _recover(delta: float) -> void:
	_heal_clock += delta
	if _heal_clock < 2.0:
		return
	_heal_clock = 0.0
	var player: Node = game.player
	var health: float = Pets.bonus("regen_hp")
	var energy: float = Pets.bonus("regen_mp")
	if (health <= 0.0 and energy <= 0.0) or player.health <= 0.0 or not calm():
		return
	if health > 0.0 and player.health < player.max_health:
		player.health = minf(player.max_health, player.health + player.max_health * health / 100.0)
		player.health_changed.emit(player.health, player.max_health)
		_last_health = player.health
	if energy > 0.0 and player.energy < player.max_energy:
		player.energy = minf(player.max_energy, player.energy + player.max_energy * energy / 100.0)
		player.energy_changed.emit(player.energy, player.max_energy)


func _find_treasure() -> void:
	var before: Node3D = _treasure
	_treasure = null
	if _tag != null and is_instance_valid(_tag):
		_tag.text = ""
	if companion == null or game.in_instance():
		return
	var reach: float = Pets.bonus("treasure")
	if reach <= 0.0 or not calm():
		return
	var best: float = reach
	for source: Node in [game.mystic_caches, game.aether_crystals]:
		if source == null:
			continue
		for node: Node3D in source.nodes.values():
			if not node.visible or bool(node.get_meta("claimed", false)):
				continue
			var gap: float = node.global_position.distance_to(game.player.global_position)
			if gap < best:
				best = gap
				_treasure = node
	if _treasure == null:
		return
	_tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_tag.text = "✦ %d m" % roundi(best)
	_tag.modulate = Color("#FFE37A")
	if _treasure != before and not _found.has(_treasure.get_instance_id()):
		_found[_treasure.get_instance_id()] = true
		companion.hop()


func _give_gifts(delta: float) -> void:
	var perk: String = Pets.perk_of(companion.id)
	if not perk.begins_with("gift_") or _idle_time > 20.0 or game.in_instance():
		return  # đứng yên thì không đi tìm quà
	_gift_time += delta
	if _gift_time < Pets.bonus(perk) * 60.0:
		return
	_gift_time = 0.0
	if not Pets.take_gift(game.daily.today()):
		return
	companion.hop()
	var who: String = Loc.t(str(Pets.def_of(companion.id)["name"]))
	var stats: CharacterStats = game.char_stats
	var what: String
	if perk == "gift_gold":
		var gold: int = 30 + stats.level * 4
		stats.gold += gold
		stats.changed.emit()
		what = Loc.t("+%d vàng") % gold
	else:
		var item: ItemData = ItemDB.get_item(str((GIFT_FOOD if perk == "gift_food" else GIFT_SHARD).pick_random()))
		stats.add_item(item)
		what = "+1 " + Loc.t(item.item_name)
	Sfx.at(&"item_pickup", companion.global_position)
	game._show_combat_text("%s · %s" % [who, what])
	game._queue_save()
