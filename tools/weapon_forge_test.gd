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


func _initialize() -> void:
	_run.call_deferred()


func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error("[weapon_forge] " + message)


func _run() -> void:
	var samples: Dictionary = _recipes()
	await _combat(samples)
	_loot()
	_forge_save()
	await _forge_menu()
	print("[weapon_forge] recipes=%d classes=%d failures=%d" % [WeaponForge.recipes().size(), samples.size(), failures])
	quit(1 if failures > 0 else 0)


func _recipes() -> Dictionary:
	var samples: Dictionary = {}
	var recipes: Array[Dictionary] = WeaponForge.recipes()
	_expect(recipes.size() >= 30, "expected at least 30 recipes")
	for data: Dictionary in recipes:
		var id: String = data["id"]
		var box: Node3D = WeaponForge.build(data)
		var mesh: MeshInstance3D = box.get_child(0) as MeshInstance3D
		_expect(mesh != null and mesh.mesh is ArrayMesh, id + " has no array mesh")
		_expect(mesh != null and mesh.mesh.get_surface_count() in [1, 2], id + " exceeds draw-call budget")
		_expect(box.get_meta("grip_point", Vector3.INF) == Vector3.ZERO, id + " grip is not at attachment origin")
		var length: float = (mesh.transform * mesh.get_aabb()).get_longest_axis_size()
		_expect(length >= 0.17 and length <= 5.5, "%s invalid length %.2f" % [id, length])
		var expected_slot: String = "handslot.l" if data.get("shield", false) else "handslot.r"
		_expect(box.get_meta("handslot", "") == expected_slot, id + " has wrong hand")
		box.free()
		if not samples.has(data["class"]) or data.get("shield", false):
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
		var attachment: BoneAttachment3D = visual.right_weapon.get_parent() as BoneAttachment3D
		_expect(attachment != null and attachment.bone_name == "handslot.r" and visual.right_weapon.position == Vector3.ZERO, weapon_class + " missing right-hand grip")
		var needs_left: bool = weapon_class in ["dual", "fist", "one_hand_shield"]
		var left_count: int = 0
		for bone: Node in visual.find_children("*", "BoneAttachment3D", true, false):
			if bone.bone_name == "handslot.l" and bone.has_meta("held_weapon"):
				left_count += 1
		_expect(left_count == (1 if needs_left else 0), weapon_class + " has wrong left hand")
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
		_expect(boss["rarity"] == "SSR", "boss must always drop an epic weapon")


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
	SaveSystem.path = "/tmp/weapon-forge-test-%d.json" % OS.get_process_id()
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
