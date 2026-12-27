class_name KayKitCharacter
extends Node3D

const ANIMATION_SOURCES := {
	"general": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_General.glb",
	"move": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_MovementBasic.glb",
	"advanced": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_MovementAdvanced.glb",
	"melee": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_CombatMelee.glb",
	"special": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_Special.glb",
	"ranged": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_CombatRanged.glb",
}
const ACTIVITY_SOURCES := {
	"ranged": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_CombatRanged.glb",
	"simulation": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_Simulation.glb",
	"tools": "res://assets/kaykit/animations/Rig_Medium/Rig_Medium_Tools.glb",
}
static var _library_cache: Dictionary = {}
## "Medium" (nhân vật thường) hoặc "Large" (Barbarian_Large, Skeleton_Golem…): bộ animation khác nhau.
var animation_rig := "Medium"

var model: Node3D
var animation_player: AnimationPlayer
var current_animation: String = ""
var right_weapon: Node3D
var _left_weapon: Node3D
var _outline_delay := 0.0
var _blade_local: Array = []  # [gốc lưỡi, mũi] trong hệ toạ độ của right_weapon

func configure(model_path: String, texture_path: String = "", activity_library: String = "") -> bool:
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("KayKit model missing: %s" % model_path)
		return false
	var scene := packed.instantiate() as Node3D
	if scene == null:
		return false
	animation_rig = "Large" if (model_path.contains("_Large") or model_path.contains("Golem")) else "Medium"
	setup_model(scene, true)
	if ACTIVITY_SOURCES.has(activity_library):
		_install_library(activity_library, ACTIVITY_SOURCES[activity_library])
	var skeleton := _find_skeleton(model)
	if skeleton != null:
		var parts := CharacterMesh.pieces(skeleton)
		if not parts.is_empty():
			CharacterMesh.merge(skeleton, parts, model_path, 0.018)
			for part: Dictionary in parts:
				(part["mesh"] as MeshInstance3D).free()
	var texture: Texture2D = load(texture_path) as Texture2D if not texture_path.is_empty() else null
	apply_toon(model, texture, true)
	return true

## Nhân vật chủng tộc Quaternius (Elf/Orc, khung xương kiểu UE) + trang phục Modular Outfits cùng khung.
## Animation là bản KayKit đã chuyển khung (tools/_bake_race_anims.gd) nên dùng chung tên clip.
const RACE_DIR := "res://assets/quaternius/fantasy_races/"
const OUTFIT_DIR := "res://assets/quaternius/outfits_fantasy/Outfits/"
const RACE_ANIMS := "res://assets/custom/race_anims/race_humanoid.res"

func configure_race(race: String, outfit: String = "", hair_tint: Color = Color.WHITE) -> bool:
	var packed := load(RACE_DIR + race + ".glb") as PackedScene
	if packed == null:
		push_warning("Race model missing: %s" % race)
		return false
	var scene := packed.instantiate() as Node3D
	var skeleton := _find_skeleton(scene)
	for horns: MeshInstance3D in scene.find_children("*_Horns", "MeshInstance3D", true, false):
		horns.free()
	if not outfit.is_empty() and skeleton != null:
		for body: MeshInstance3D in scene.find_children("*_Body", "MeshInstance3D", true, false):
			body.mesh = _trim_covered(body, race)
		var clothes_packed := load(OUTFIT_DIR + outfit + ".gltf") as PackedScene
		if clothes_packed != null:
			var clothes := clothes_packed.instantiate()
			for piece: MeshInstance3D in clothes.find_children("*", "MeshInstance3D", true, false):
				piece.get_parent().remove_child(piece)
				piece.owner = null
				skeleton.add_child(piece)
				piece.skeleton = NodePath("..")
				piece.mesh = _inflated(piece.mesh, outfit + "/" + piece.name)
			clothes.free()
	setup_model(scene, false)
	var library := load(RACE_ANIMS) as AnimationLibrary
	if library != null and not animation_player.has_animation_library(&"race"):
		animation_player.add_animation_library(&"race", library)
	apply_toon(model, null, true)
	if hair_tint != Color.WHITE:
		for mesh: MeshInstance3D in model.find_children("*_Hair", "MeshInstance3D", true, false):
			var material := mesh.material_override as ShaderMaterial
			if material != null:
				material.set_shader_parameter("base_color", hair_tint)
				material.set_shader_parameter("use_texture", false)
	return true

static var _inflated_cache: Dictionary = {}

## Đẩy trang phục ra theo pháp tuyến ~1,2 cm để thân trần bên dưới không lòi qua (cache theo mảnh).
static func _inflated(mesh: Mesh, key: String) -> Mesh:
	if _inflated_cache.has(key):
		return _inflated_cache[key]
	var array_mesh := mesh as ArrayMesh
	if array_mesh == null:
		return mesh
	var result := ArrayMesh.new()
	for surface: int in array_mesh.get_surface_count():
		var arrays: Array = array_mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for v: int in vertices.size():
			vertices[v] += normals[v] * 0.012
		arrays[Mesh.ARRAY_VERTEX] = vertices
		result.add_surface_from_arrays(array_mesh.surface_get_primitive_type(surface), arrays, [], {},
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if (arrays[Mesh.ARRAY_BONES] as PackedInt32Array).size() == vertices.size() * 8 else 0)
		result.surface_set_material(surface, array_mesh.surface_get_material(surface))
	_inflated_cache[key] = result
	return result

const COVERED_BONES := ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r",
	"thigh_twist_01_l", "thigh_twist_01_r", "calf_twist_01_l", "calf_twist_01_r"]

## Thân Elf/Orc to hơn thân chuẩn của bộ trang phục: bỏ tam giác da hông/chân (nằm dưới quần + ủng).
static func _trim_covered(body: MeshInstance3D, race: String) -> Mesh:
	var key: String = race + "/trim"
	if _inflated_cache.has(key):
		return _inflated_cache[key]
	var source := body.mesh as ArrayMesh
	if source == null or body.skin == null:
		return body.mesh
	var covered: Dictionary = {}
	for bind: int in body.skin.get_bind_count():
		if str(body.skin.get_bind_name(bind)) in COVERED_BONES:
			covered[bind] = true
	var result := ArrayMesh.new()
	for surface: int in source.get_surface_count():
		var arrays: Array = source.surface_get_arrays(surface)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var per: int = bones.size() / maxi(1, (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		var hidden := PackedByteArray()
		hidden.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		for v: int in hidden.size():
			var best: int = 0
			for k: int in per:
				if weights[v * per + k] > weights[v * per + best]:
					best = k
			hidden[v] = 1 if covered.has(bones[v * per + best]) else 0
		var kept := PackedInt32Array()
		for t: int in range(0, indices.size(), 3):
			if hidden[indices[t]] == 1 and hidden[indices[t + 1]] == 1 and hidden[indices[t + 2]] == 1:
				continue
			kept.append_array([indices[t], indices[t + 1], indices[t + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		result.surface_set_material(surface, source.surface_get_material(surface))
	_inflated_cache[key] = result
	return result

func setup_model(scene: Node3D, kaykit_animations: bool) -> void:
	model = scene
	add_child(model)
	animation_player = _find_animation_player(model)
	if animation_player == null:
		animation_player = AnimationPlayer.new()
		model.add_child(animation_player)
	if not animation_player.has_animation_library(&""):
		animation_player.add_animation_library(&"", AnimationLibrary.new())
	if kaykit_animations:
		for key: String in ANIMATION_SOURCES:
			_install_library(key, ANIMATION_SOURCES[key])

func _install_library(key: String, path: String) -> void:
	var library := _load_library(key, path)
	if library != null and not animation_player.has_animation_library(key):
		animation_player.add_animation_library(key, library)

func play(anim: String, blend: float = 0.15) -> void:
	if animation_player == null:
		return
	var full_name := _resolve_animation(anim)
	if full_name.is_empty() or not animation_player.has_animation(full_name):
		return
	current_animation = anim
	animation_player.play(full_name, blend)

func has_anim(anim: String) -> bool:
	return animation_player != null and not _resolve_animation(anim).is_empty()

func play_once(anim: String, then: Callable = Callable()) -> void:
	if animation_player == null:
		return
	var full_name := _resolve_animation(anim)
	if full_name.is_empty() or not animation_player.has_animation(full_name):
		return
	current_animation = anim
	if then.is_valid():
		animation_player.animation_finished.connect(func(_name: StringName): then.call(), CONNECT_ONE_SHOT)
	animation_player.play(full_name, 0.1)

## Gỡ toàn bộ vũ khí đang gắn trên tay (dùng khi đổi trang bị).
func clear_weapons() -> void:
	right_weapon = null
	_left_weapon = null
	_blade_local = []
	if model == null:
		return
	var skeleton := _find_skeleton(model)
	if skeleton == null:
		return
	for child in skeleton.get_children():
		if child.has_meta("held_weapon"):
			skeleton.remove_child(child)
			child.queue_free()


func attach_weapon(slot: String, path: String, weapon_scale: float = 0.9) -> Node3D:
	if model == null:
		return null
	var skeleton := _find_skeleton(model)
	if skeleton == null:
		return null
	var bone_name := "handslot.r" if slot.to_lower() == "r" else "handslot.l"
	var attachment := BoneAttachment3D.new()
	attachment.set_meta("held_weapon", true)
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	var packed := load(path) as PackedScene
	if packed == null:
		return attachment
	var weapon := packed.instantiate() as Node3D
	if weapon != null:
		attachment.add_child(weapon)
		weapon.scale = Vector3.ONE * weapon_scale
		apply_toon(weapon, null, true, 0.012)
		if bone_name == "handslot.r":
			right_weapon = weapon
			_blade_local = []
	return weapon

func equip_forged_weapon(data: Dictionary, weapon_scale: float) -> void:
	var weapon_class: String = str(data["class"])
	if data.get("shield", false):
		_equip_forged_shield(data, weapon_scale)
		var sword: Dictionary = WeaponForge.recipe("short_sword").duplicate()
		for key: String in ["material", "element", "rarity"]:
			sword[key] = data.get(key, sword.get(key, "R"))
		_equip_forged_hand("r", sword, 0.55)
		return
	if weapon_class == "one_hand_shield":
		_equip_forged_shield(WeaponForge.recipe("round_shield"), 0.55)
	var model_name: String = str(data.get("model", "")).get_file()
	if weapon_class == "fist" and model_name.begins_with("fistweapon_C_"):
		var gauntlet: Dictionary = data.duplicate()
		gauntlet["model"] = "fistweapon_C_right.gltf"
		_equip_forged_hand("r", gauntlet, weapon_scale, Vector3(0.0, 0.0, PI / 2.0))
		gauntlet["model"] = "fistweapon_C_left.gltf"
		_equip_forged_hand("l", gauntlet, weapon_scale, Vector3(0.0, 0.0, -PI / 2.0))
		return
	var angle: Vector3 = Vector3.ZERO
	match weapon_class:
		"bow":
			# Weapons Kit bow limbs run along X, Adventurers bow limbs along Z. Dây cung quay về phía người bắn.
			angle.y = PI if model_name == "bow.gltf" else -PI / 2.0
		"crossbow":
			# The two-handed shooting clip aims along the right slot's +X.
			angle.y = PI / 2.0
		"fist":
			angle.z = -PI / 2.0
	var slot: String = "l" if WeaponForge.handslot(data) == "handslot.l" else "r"
	_equip_forged_hand(slot, data, weapon_scale, angle)
	if weapon_class in ["dual", "fist"]:
		_equip_forged_hand("l", data, weapon_scale, angle)


func _equip_forged_shield(data: Dictionary, weapon_scale: float) -> void:
	# Slot +Z faces out. Roll the shield so its top follows the left forearm.
	_equip_forged_hand("l", data, weapon_scale, Vector3(0.0, 0.0, -PI / 2.0))


func _equip_forged_hand(slot: String, data: Dictionary, weapon_scale: float,
		angle: Vector3 = Vector3.ZERO) -> void:
	var weapon: Node3D = WeaponForge.build(data)
	weapon.scale = Vector3.ONE * weapon_scale
	weapon.rotation = angle
	var weapon_class: String = str(data.get("class", ""))
	if not data.get("shield", false) and weapon_class not in ["bow", "crossbow"]:
		_turn_head_down(weapon, slot, weapon_class)
	attach_weapon_node(slot, weapon)


## Xoay vũ khí quanh cán để phần đầu (lưỡi rìu, mũi cuốc, lưỡi hái, vuốt) quay xuống đất khi
## nhân vật cầm vũ khí chĩa về trước. Ở rig KayKit, +X của handslot.r (-X của handslot.l) vừa là hướng
## xuống khi đứng thủ thế vừa là hướng cổ tay vung trong đòn chém/đấm, nên lưỡi luôn đi trước.
func _turn_head_down(weapon: Node3D, slot: String, weapon_class: String) -> void:
	# Găng gần như khối vuông nên không xét trục dài nhất; vuốt vẫn mọc theo +Y của slot.
	var off: Vector3 = WeaponForge.head_offset(weapon, weapon_class == "fist")
	if off.length_squared() < 1e-8:
		return
	var down: Vector3 = Vector3.RIGHT if slot.to_lower() == "r" else Vector3.LEFT
	var turn: float = off.signed_angle_to(down, Vector3.UP)
	weapon.transform = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * weapon.transform


func attach_weapon_node(slot: String, weapon: Node3D) -> Node3D:
	if weapon == null:
		return null
	var skeleton: Skeleton3D = _find_skeleton(model) if model != null else null
	if skeleton == null:
		weapon.free()
		return null
	var bone_name: String = "handslot.r" if slot.to_lower() == "r" else "handslot.l"
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.set_meta("held_weapon", true)
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	attachment.add_child(weapon)
	if weapon.has_meta("handslot"):
		weapon.set_meta("handslot", bone_name)
	if bone_name == "handslot.r":
		right_weapon = weapon
		_blade_local = []
	else:
		_left_weapon = weapon
	return weapon

func get_weapon_tip_position() -> Vector3:
	var weapon: Node3D = right_weapon if is_instance_valid(right_weapon) else _left_weapon
	if not is_instance_valid(weapon):
		return global_position + Vector3.UP * 1.15
	if weapon.has_meta("blade_tip"):
		return weapon.to_global(weapon.get_meta("blade_tip"))
	return weapon.global_position

## Gốc lưỡi và mũi vũ khí tay phải (toạ độ thế giới). Trục lưỡi đo từ khung bao mesh
## (trục dài nhất, đầu xa chuôi nhất là mũi) nên đúng với mọi model, không đoán trục -Z.
func get_weapon_blade() -> Array[Vector3]:
	if right_weapon == null or not is_instance_valid(right_weapon):
		var chest := global_position + Vector3.UP * 1.0
		return [chest, chest + Vector3.UP * 0.25]
	if _blade_local.is_empty():
		if right_weapon.has_meta("blade_base"):
			_blade_local = [right_weapon.get_meta("blade_base"), right_weapon.get_meta("blade_tip")]
		else:
			_blade_local = _measure_blade(right_weapon)
	var xf := right_weapon.global_transform
	return [xf * (_blade_local[0] as Vector3), xf * (_blade_local[1] as Vector3)]

func _measure_blade(weapon: Node3D) -> Array:
	var inverse := weapon.global_transform.affine_inverse()
	var box := AABB()
	var found := false
	var meshes: Array[Node] = weapon.find_children("*", "MeshInstance3D", true, false)
	if weapon is MeshInstance3D:
		meshes.append(weapon)
	for node in meshes:
		var mesh_instance := node as MeshInstance3D
		var local_box: AABB = (inverse * mesh_instance.global_transform) * mesh_instance.get_aabb()
		box = box.merge(local_box) if found else local_box
		found = true
	if not found:
		return [Vector3.ZERO, Vector3(0.0, 0.9, 0.0)]
	var axis := box.get_longest_axis_index()
	var low: float = box.position[axis]
	var high: float = box.end[axis]
	var tip_value := high if absf(high) >= absf(low) else low
	var grip_value := low if is_equal_approx(tip_value, high) else high
	var tip := box.get_center()
	tip[axis] = tip_value
	var base := box.get_center()
	base[axis] = lerpf(grip_value, tip_value, 0.3)
	return [base, tip]

const TOON_SHADER: Shader = preload("res://prototype/shaders/toon.gdshader")
const OUTLINE_SHADER: Shader = preload("res://prototype/shaders/outline.gdshader")


## Gán vật liệu toon cho mọi MeshInstance3D trong node (dùng cho nhân vật, cây, nhà...).
## outline = true: thêm viền đen (next_pass) — chỉ dùng cho nhân vật/quái.
static func apply_toon(node: Node, texture: Texture2D = null, outline: bool = false, outline_width: float = 0.018) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.has_meta("merged_toon") and texture != null:
			var merged := child as MeshInstance3D
			for surface in merged.mesh.get_surface_count():
				var merged_material := merged.get_surface_override_material(surface) as ShaderMaterial
				if merged_material != null:
					merged_material.set_shader_parameter("use_texture", true)
					merged_material.set_shader_parameter("albedo_texture", texture)
			continue
		if child is MeshInstance3D and not child.has_meta("merged_toon"):
			var mesh_instance := child as MeshInstance3D
			var surf_count := mesh_instance.mesh.get_surface_count() if mesh_instance.mesh != null else 0
			if surf_count > 1 and texture == null:
				for s in surf_count:
					var sm := mesh_instance.get_active_material(s) as StandardMaterial3D
					if sm != null and sm.emission_enabled:
						continue
					var s_mat := ShaderMaterial.new()
					s_mat.shader = TOON_SHADER
					var salbedo := sm.albedo_texture if sm != null else null
					s_mat.set_shader_parameter("use_texture", salbedo != null)
					s_mat.set_shader_parameter("hit_flash", 0.0)
					if salbedo != null:
						s_mat.set_shader_parameter("albedo_texture", salbedo)
					elif sm != null:
						s_mat.set_shader_parameter("base_color", sm.albedo_color)
					if outline:
						var o_mat := ShaderMaterial.new()
						o_mat.shader = OUTLINE_SHADER
						o_mat.set_shader_parameter("outline_width", outline_width)
						s_mat.next_pass = o_mat
						s_mat.set_meta("character_outline", o_mat)
					mesh_instance.set_surface_override_material(s, s_mat)
				mesh_instance.set_meta("merged_toon", true)
			else:
				var source_material := mesh_instance.get_active_material(0) as StandardMaterial3D
				var shader_material := ShaderMaterial.new()
				shader_material.shader = TOON_SHADER
				var albedo := texture
				if albedo == null and source_material != null:
					albedo = source_material.albedo_texture
				shader_material.set_shader_parameter("use_texture", albedo != null)
				shader_material.set_shader_parameter("hit_flash", 0.0)
				if albedo != null:
					shader_material.set_shader_parameter("albedo_texture", albedo)
				elif source_material != null:
					shader_material.set_shader_parameter("base_color", source_material.albedo_color)
				if outline:
					var outline_material := ShaderMaterial.new()
					outline_material.shader = OUTLINE_SHADER
					outline_material.set_shader_parameter("outline_width", outline_width)
					shader_material.next_pass = outline_material
					shader_material.set_meta("character_outline", outline_material)
				mesh_instance.material_override = shader_material
		if child.get_child_count() > 0:
			apply_toon(child, texture, outline, outline_width)


## Bật gió cho cây/cỏ (giá trị nhỏ: 0.01–0.15 tuỳ độ cao model).
static func set_wind(node: Node, value: float) -> void:
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var material := (m as MeshInstance3D).material_override as ShaderMaterial
		if material != null:
			material.set_shader_parameter("wind", value)


## Làm mờ bằng dither (1 = hiện rõ). Dùng cho vật thể che camera.
static func set_fade(node: Node, value: float) -> void:
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var material := (m as MeshInstance3D).material_override as ShaderMaterial
		if material != null:
			material.set_shader_parameter("fade", value)
			if material.next_pass is ShaderMaterial:
				(material.next_pass as ShaderMaterial).set_shader_parameter("fade", value)


func set_hit_flash(value: float) -> void:
	for material: ShaderMaterial in _toon_materials():
		material.set_shader_parameter("hit_flash", value)

func _process(delta: float) -> void:
	_outline_delay -= delta
	if _outline_delay > 0.0 or model == null:
		return
	_outline_delay = 0.2
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var close := camera.global_position.distance_squared_to(global_position) <= 18.0 * 18.0
	for material: ShaderMaterial in _toon_materials():
		if material.has_meta("character_outline"):
			var outline: Material = material.get_meta("character_outline") if close else null
			if material.next_pass != outline:
				material.next_pass = outline

func _toon_materials() -> Array[ShaderMaterial]:
	var result: Array[ShaderMaterial] = []
	if model == null:
		return result
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_override is ShaderMaterial:
			result.append(mesh.material_override as ShaderMaterial)
		elif mesh.has_meta("merged_toon"):
			for index in mesh.mesh.get_surface_count():
				var sm := mesh.get_surface_override_material(index)
				if sm is ShaderMaterial:
					result.append(sm as ShaderMaterial)
	return result

func _load_library(key: String, path: String) -> AnimationLibrary:
	var cache_key := animation_rig + "/" + key
	if _library_cache.has(cache_key):
		return _library_cache[cache_key]
	var source := path.replace("Rig_Medium", "Rig_" + animation_rig)
	if not ResourceLoader.exists(source):
		return null
	var packed := load(source) as PackedScene
	if packed == null:
		return null
	var instance := packed.instantiate()
	var player := _find_animation_player(instance)
	var library: AnimationLibrary = player.get_animation_library(&"") if player != null else null
	if library != null:
		_library_cache[cache_key] = library
	instance.free()
	return library

func _resolve_animation(anim: String) -> String:
	if animation_player.has_animation(anim):
		return anim
	var aliases: Dictionary = get_meta("monster_animation_aliases") if has_meta("monster_animation_aliases") else {}
	var alias := str(aliases.get(anim, ""))
	if not alias.is_empty() and animation_player.has_animation(alias):
		return alias
	for key: StringName in animation_player.get_animation_library_list():
		var candidate := "%s/%s" % [key, anim]
		if animation_player.has_animation(candidate):
			return candidate
	return ""

func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null
