extends SceneTree

class Target extends Node3D:
	var dead: bool = false
	var rank: String = "normal"
	var element_state: Dictionary = {}
	var velocity: Vector3 = Vector3.ZERO
	var hits: int = 0
	var damage: float = 0.0

	func take_damage(amount: float, _from: Vector3, _crit: bool, _element: String, _source: Node3D) -> void:
		hits += 1
		damage += amount


var failures: int = 0
var mount_cases: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("[weapon_forge] " + message)


func _run() -> void:
	var samples: Dictionary = _recipes()
	await _mounts()
	await _combat(samples)
	_loot()
	_rpg_tiers()
	_forge_save()
	await _forge_menu()
	print("[weapon_forge] recipes=%d classes=%d mounts=%d failures=%d" % [
		WeaponForge.recipes().size(), samples.size(), mount_cases, failures])
	quit(1 if failures > 0 else 0)


func _recipes() -> Dictionary:
	var samples: Dictionary = {}
	var recipes: Array[Dictionary] = WeaponForge.recipes()
	_expect(recipes.size() >= 30, "expected at least 30 recipes")
	for data: Dictionary in recipes:
		var id: String = data["id"]
		var box: Node3D = WeaponForge.build(data)
		var mesh: MeshInstance3D = box.get_child(0) as MeshInstance3D if box.get_child_count() > 0 else null
		_expect(mesh != null and mesh.mesh is ArrayMesh, id + " has no array mesh")
		if mesh == null:
			box.free()
			continue
		_expect(mesh != null and mesh.mesh.get_surface_count() in [1, 2], id + " exceeds draw-call budget")
		_expect(box.get_meta("grip_point", Vector3.INF) == Vector3.ZERO, id + " grip is not at attachment origin")
		var length: float = (mesh.transform * mesh.get_aabb()).get_longest_axis_size()
		_expect(length >= 0.17 and length <= 5.5, "%s invalid length %.2f" % [id, length])
		var expected_slot: String = "handslot.l" if data.get("shield", false) or data["class"] == "bow" else "handslot.r"
		_expect(box.get_meta("handslot", "") == expected_slot, id + " has wrong hand")
		box.free()
		if WeaponForge.tier_for_recipe(data) == 0 and not data.get("signature", false) and (not samples.has(data["class"]) or data.get("shield", false)):
			samples[data["class"]] = data
	_expect(samples.size() == 11, "expected eleven weapon classes")
	var weapons: Array[ItemData] = ItemDB.all().filter(func(item: ItemData) -> bool: return not item.recipe_id.is_empty())
	_expect(weapons.size() >= 40, "failed to register weapon variants")
	return samples


func _combat(samples: Dictionary) -> void:
	var world: Node3D = Node3D.new()
	root.add_child(world)
	var target: Target = Target.new()
	world.add_child(target)
	var second: Target = Target.new()
	world.add_child(second)
	var player: PrototypePlayer = PrototypePlayer.new()
	world.add_child(player)
	player.set_physics_process(false)
	player.setup(func() -> Node3D: return target, func() -> Array: return [target, second])
	var visual: KayKitCharacter = KayKitCharacter.new()
	player.add_child(visual)
	var profile: Dictionary = CharacterDB.get_def("rogue")
	visual.configure(str(profile["model"]), str(profile["texture"]))
	player.set_visual(visual)
	var stats: CharacterStats = CharacterStats.new()
	player.bind_stats(stats)
	for weapon_class: String in samples:
		var data: Dictionary = samples[weapon_class]
		var type: Dictionary = WeaponTypes.profile(weapon_class)
		var reach: float = float(type["reach"])
		var item: ItemData = ItemDB.get_item(str(data["id"]) + "_sr")
		for role: String in ["rogue", "knight", "mage", "ranger", "barbarian"]:
			var gear: CharacterStats = CharacterStats.new()
			gear.configure_character(role)
			gear.add_item(item)
			var allowed: bool = role in type["classes"]
			_expect((gear.equip(gear.inventory[0]) == "weapon") == allowed, role + " equip restriction failed for " + weapon_class)
		stats.configure_character(str(type["classes"][0]))
		stats.equip_new(item)
		visual.clear_weapons()
		visual.equip_forged_weapon(data, item.hold_scale)
		target.position = Vector3.FORWARD * reach * 0.72
		second.position = Vector3.FORWARD * reach * 0.92
		target.hits = 0
		second.hits = 0
		player.combo_time = 0.0
		for step in int(type["combo"]) + 1:
			player.attack_cooldown = 0.0
			var combo: int = step % int(type["combo"]) + 1
			player.attack()
			var clip: String = PrototypePlayer.attack_animation(weapon_class, combo)
			_expect(player.combo_step == combo and visual.current_animation == clip, weapon_class + " wrong combo or clip " + clip)
			await create_timer(0.24).timeout
		_expect(target.hits == int(type["combo"]) + 1, weapon_class + " did not connect at expected reach")
		if weapon_class in ["polearm", "staff", "two_hand", "crossbow"]:
			_expect(second.hits > 0, weapon_class + " did not hit multiple targets")
		player.combo_time = 0.0
		player.attack_cooldown = 0.0
		target.position = Vector3.FORWARD * (reach + 0.7)
		second.position = target.position
		target.hits = 0
		player.attack()
		await create_timer(0.24).timeout
		_expect(target.hits == 0, weapon_class + " hit outside reach")
	stats.equip_new(ItemDB.get_item("class_bow"))
	player.attack_cooldown = 0.0
	target.position = Vector3.FORWARD * 15.0
	second.position = Vector3.FORWARD * 25.0
	target.hits = 0
	player.begin_attack()
	_expect(player.bow_draw_time == 0.0 and visual.current_animation == "Ranged_Bow_Draw", "bow did not begin drawing")
	player.bow_draw_time = 0.85
	player.release_attack()
	await create_timer(0.24).timeout
	_expect(target.hits == 1 and visual.current_animation == "Ranged_Bow_Release", "charged bow reach or release failed")
	world.free()


func _mounts() -> void:
	var items: Array[ItemData] = []
	for recipe: Dictionary in WeaponForge.recipes():
		var id: String = str(recipe["id"])
		if not recipe.get("tool", false):
			items.append(ItemDB.get_item(id if WeaponForge.tier_for_recipe(recipe) > 0 else id + ("_ur" if recipe.get("signature", false) else "_ssr")))
	for item_id: String in ["dagger_traveler", "class_sword", "class_staff", "class_bow", "class_axe"]:
		items.append(ItemDB.get_item(item_id))
	for role: String in ["rogue", "knight", "mage", "ranger", "barbarian"]:
		var visual: KayKitCharacter = KayKitCharacter.new()
		root.add_child(visual)
		var character: Dictionary = CharacterDB.get_def(role)
		_expect(visual.configure(str(character["model"]), str(character["texture"])), role + " model did not load")
		visual.position = Vector3(2.5, 0.25, -3.0)
		visual.rotation.y = 0.45
		for item: ItemData in items:
			var weapon_class: String = item.weapon_class
			if role not in WeaponTypes.profile(weapon_class)["classes"]:
				continue
			mount_cases += 1
			var context: String = role + "/" + item.id
			visual.clear_weapons()
			visual.equip_forged_weapon(WeaponForge.for_entry({"item": item}), item.hold_scale)
			for clip: String in ["Idle_A", PrototypePlayer.attack_animation(weapon_class, 1)]:
				visual.play(clip, 0.0)
				visual.animation_player.advance(0.32)
				visual.animation_player.pause()
				await process_frame
				await process_frame
				_check_held_visual(visual, weapon_class, context + "/" + clip)
		visual.free()


func _check_held_visual(visual: KayKitCharacter, weapon_class: String, context: String) -> void:
	var primary_slot: String = "handslot.l" if weapon_class == "bow" else "handslot.r"
	var expected: Array[String] = [primary_slot]
	if weapon_class in ["dual", "fist", "one_hand_shield"]:
		expected.append("handslot.l")
	for node: Node in visual.find_children("*", "BoneAttachment3D", true, false):
		var attachment: BoneAttachment3D = node as BoneAttachment3D
		if not attachment.has_meta("held_weapon"):
			continue
		var slot: String = attachment.bone_name
		var label: String = context + " " + slot
		_expect(slot in expected, label + " unexpected or duplicate attachment")
		expected.erase(slot)
		_expect(attachment.get_child_count() == 1, label + " expected one weapon")
		if attachment.get_child_count() != 1:
			continue
		var weapon: Node3D = attachment.get_child(0) as Node3D
		_expect(weapon.get_meta("handslot", "") == slot, label + " weapon metadata has wrong hand")
		var skeleton: Skeleton3D = attachment.get_parent() as Skeleton3D
		var bone_index: int = skeleton.find_bone(slot)
		_expect(bone_index >= 0 and weapon.is_visible_in_tree(), label + " hidden or missing its bone")
		if bone_index < 0:
			continue
		var hand: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(bone_index)
		_expect(weapon.global_position.distance_to(hand.origin) < 0.005, label + " grip drifts from bone")
		var meshes: Array[Node] = weapon.find_children("*", "MeshInstance3D", true, false)
		_expect(not meshes.is_empty(), label + " has no mesh")
		var shield: bool = weapon_class == "one_hand_shield" and slot == "handslot.l"
		for mesh: MeshInstance3D in meshes:
			var bounds: AABB = mesh.get_aabb()
			_expect(mesh.is_visible_in_tree() and bounds.get_volume() > 0.0, label + " has no visible volume")
			var distance: float = hand.origin.distance_to(mesh.to_global(bounds.get_center()))
			_expect(distance < (0.35 if shield else 0.66), "%s center is %.3f m from hand" % [label, distance])
			var held_length: float = (weapon.transform * mesh.transform * bounds).get_longest_axis_size()
			_expect(held_length >= 0.2 and held_length <= 2.24, "%s length is %.3f m" % [label, held_length])
			if shield:
				_expect(weapon.global_basis.z.normalized().dot(hand.basis.z.normalized()) > 0.98
					and (hand.affine_inverse() * mesh.to_global(bounds.get_center())).z > 0.0, label + " shield faces inward")
		if weapon_class in ["dagger", "polearm"] and weapon.has_meta("blade_tip"):
			var tip: Vector3 = weapon.to_global(weapon.get_meta("blade_tip"))
			_expect((tip - hand.origin).normalized().dot(hand.basis.y.normalized()) > 0.9,
				label + " blade axis does not follow the slot")
	_expect(expected.is_empty(), "%s missing attachments %s" % [context, expected])


func _loot() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9
	for region: String in ["r1_forest", "dungeon_lighthouse", "r2_coast"]:
		var table: Dictionary = WeaponLoot.region_profile(region)
		var highest: String = str(table["rarities"].back())
		var normal_high: int = 0
		var elite_high: int = 0
		var compatible: int = 0
		for i in 500:
			var drop: Dictionary = WeaponLoot.choose(region, "mage", false, false, rng)
			var elite: Dictionary = WeaponLoot.choose(region, "mage", true, false, rng)
			_expect(drop["rarity"] in table["rarities"] and drop["material"] in table["materials"] and drop["element"] in table["elements"], region + " drop outside table")
			_expect(elite["rarity"] in table["rarities"] and elite["material"] in table["materials"] and elite["element"] in table["elements"], region + " elite drop outside table")
			normal_high += int(drop["rarity"] == highest)
			elite_high += int(elite["rarity"] == highest)
			var item: ItemData = ItemDB.get_item(str(drop["item_id"]))
			compatible += int(item.weapon_class in WeaponTypes.allowed("mage"))
		_expect(compatible >= 300 and compatible <= 400, region + " compatible drop rate outside 60-80%")
		_expect(elite_high > normal_high and WeaponLoot.drop_chance(region, true) > WeaponLoot.drop_chance(region, false), region + " elite loot lacks bonus")
	for i in 10:
		var boss: Dictionary = WeaponLoot.choose("dungeon_lighthouse", "knight", false, true, rng)
		_expect(int(boss["tier"]) in [5, 6, 7], "boss tier outside 5–7")


func _rpg_tiers() -> void:
	var tier_count: int = 0
	for recipe: Dictionary in WeaponForge.recipes():
		var tier: int = WeaponForge.tier_for_recipe(recipe)
		if tier == 0:
			continue
		if tier <= 7:
			tier_count += 1
		var item: ItemData = ItemDB.get_item(str(recipe["id"]))
		_expect(item != null and item.rarity == WeaponForge.tier_rarity(tier), "missing tier item or wrong rarity")
		if recipe.get("tool", false):
			_expect(item.category == "tool" and item.slot.is_empty(), "tool is equippable")
	_expect(tier_count == 70, "expected 70 imported RPG models")
	for family: String in ["axe", "dagger", "hammer", "long_sword", "mace", "sabre", "short_sword", "spear"]:
		var stats: CharacterStats = CharacterStats.new()
		stats.gold = 2000
		for ore: String in ["iron", "copper", "silver", "gold"]:
			stats.add_item(ItemDB.get_item("ore_" + ore), 20)
		stats.add_item(ItemDB.get_item("rpg_" + family + "_01"))
		var entry: Dictionary = stats.inventory.back()
		for tier: int in range(2, 8):
			var previous: ItemData = entry["item"]
			var attack: float = CharacterStats.entry_stat(entry, "atk")
			var gold: int = stats.gold
			_expect(stats.upgrade_weapon_tier(entry), family + " failed upgrade")
			var next: ItemData = entry["item"]
			_expect(next.id.ends_with("%02d" % tier) and previous.model_path != next.model_path and CharacterStats.entry_stat(entry, "atk") > attack and stats.gold < gold, family + " upgrade did not change model and stats")
		_expect(not stats.upgrade_weapon_tier(entry), family + " upgraded past tier seven")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 123
	for region: String in ["r1_forest", "r2_coast", "dungeon_lighthouse"]:
		var tiers: Array = WeaponLoot.region_profile(region)["tiers"].map(func(value: Variant) -> int: return int(value))
		var seen: Dictionary = {}
		for draw: int in 200:
			var drop: Dictionary = WeaponLoot.choose(region, "knight", draw % 3 == 0, false, rng)
			var tier: int = drop["tier"]
			if tier > 0:
				seen[tier] = true
				_expect(tier in tiers, region + " produced a tier outside its range")
		_expect(seen.size() == tiers.size(), region + " did not produce every configured tier")


func _forge_save() -> void:
	var stats: CharacterStats = CharacterStats.new()
	stats.gold = 1000
	stats.add_item(ItemDB.get_item("ore_copper"), 5)
	stats.add_item(ItemDB.get_item("ore_iron"), 5)
	stats.add_item(ItemDB.get_item("gem_fire"), 1)
	var item: ItemData = ItemDB.get_item("short_sword_r")
	stats.equip_new(item)
	var entry: Dictionary = stats.equipped.weapon
	var before: float = CharacterStats.entry_stat(entry, "atk")
	_expect(stats.change_weapon_material(entry, "copper"), "material change failed")
	_expect(entry.material == "copper" and stats.gold == 910 and stats.count_of("ore_copper") == 2, "material or currency was not updated")
	_expect(CharacterStats.entry_stat(entry, "atk") > before, "material did not improve damage")
	_expect(stats.imbue_weapon_element(entry, "fire") and stats.attack_element() == "fire" and stats.count_of("gem_fire") == 0, "element imprint failed")
	_expect(stats.upgrade(entry) and entry.plus == 1, "upgrade failed after imprint")
	var previous: String = SaveSystem.path
	var previous_enabled: bool = SaveSystem.enabled
	SaveSystem.enabled = true
	SaveSystem.path = OS.get_temp_dir().path_join("weapon-forge-test-%d.json" % OS.get_process_id())
	SaveSystem.save({"stats": stats.to_dict()})
	var restored: CharacterStats = CharacterStats.new()
	restored.from_dict(SaveSystem.load_data().get("stats", {}))
	_expect(restored.equipped.weapon.material == "copper" and restored.attack_element() == "fire" and restored.equipped.weapon.plus == 1, "save/load lost forge modifiers")
	SaveSystem.wipe()
	SaveSystem.path = previous
	SaveSystem.enabled = previous_enabled
	var legacy: CharacterStats = CharacterStats.new()
	legacy.from_dict({"character_id": "ranger", "equipped": {"weapon": {"id": "class_bow", "plus": 2}}})
	_expect(legacy.active_weapon_class() == "bow" and legacy.equipped.weapon.plus == 2, "old bow save did not migrate")
	var player: PrototypePlayer = PrototypePlayer.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.bind_stats(restored)
	SkillVFX.basic_attack(player, player, null, "rogue", Vector3.FORWARD, 1)
	var trail: WeaponTrail = null
	for child: Node in player.get_children():
		if child is WeaponTrail:
			trail = child
	_expect(trail != null and trail.trail_color == Elements.color("fire"), "actual trail does not use weapon element")
	restored.equip_new(ItemDB.get_item("dagger_traveler"))
	_expect(restored.weapon_element_override().is_empty() and SkillVFX.weapon_color(player, Color.PINK) == Color.PINK, "element leaked to a fresh weapon")
	player.free()


func _forge_menu() -> void:
	var stats: CharacterStats = CharacterStats.new()
	stats.equip_new(ItemDB.get_item("short_sword_r"))
	var menu: ShopMenu = ShopMenu.open(root, stats, "forge")
	for option in 4:
		menu._forge_option = option
		menu._refresh()
		await process_frame
		var previews: Array[Node] = menu.find_children("*", "SubViewportContainer", true, false)
		_expect(previews.size() == 1, "forge tab lacks rotating preview")
	menu.free()
