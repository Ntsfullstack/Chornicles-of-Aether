class_name CharacterPreview
extends SubViewportContainer
## Xem nhân vật 3D trong menu (thế giới 3D riêng). Kéo ngang để xoay.

var viewport := SubViewport.new()
var pivot := Node3D.new()
var character: KayKitCharacter
var _dragging := false
var camera: Camera3D
## Nơi chứa VFX "Thử chiêu" (con của pivot nên xoay theo nhân vật).
var showcase_fx := Node3D.new()
## Tăng mỗi lần phát/dừng "Thử chiêu": hẹn giờ của lượt cũ tự bỏ qua.
var _showcase_serial := 0
var showcase_playing := false


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#9AA3C8")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	viewport.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -30, 0)
	key.light_color = Color("#FFF0D6")
	key.light_energy = 0.55
	viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 160, 0)
	rim.light_color = Color("#6FE3FF")
	rim.light_energy = 0.3
	viewport.add_child(rim)
	var cam := Camera3D.new()
	camera = cam
	cam.fov = 30.0
	cam.position = Vector3(0, 1.75, 6.4)
	cam.rotation_degrees.x = -6.0
	viewport.add_child(cam)
	viewport.add_child(pivot)
	# Bệ tròn dưới chân.
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.1
	cyl.bottom_radius = 1.2
	cyl.height = 0.12
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#8B5A2B")  # bệ gỗ
	mat.emission_enabled = true
	mat.emission = Color("#5A3519") * 0.2
	mat.metallic = 0.35
	mat.roughness = 0.42
	disc.material_override = mat
	disc.position.y = -0.06
	pivot.add_child(disc)
	showcase_fx.name = "ShowcaseFx"
	pivot.add_child(showcase_fx)


func setup(model_path: String, texture_path: String = "") -> void:
	stop_showcase()
	if character != null and is_instance_valid(character):
		character.queue_free()
	character = KayKitCharacter.new()
	pivot.add_child(character)
	character.configure(model_path, texture_path)
	character.play("Idle_A")
	pivot.rotation_degrees.y = -20.0


func set_weapon(item: ItemData, entry: Dictionary = {}) -> void:
	if character == null:
		return
	character.clear_weapons()
	if item != null and item.model_path != "":
		var equipment: Dictionary = entry if not entry.is_empty() else {"item": item}
		character.equip_forged_weapon(WeaponForge.for_entry(equipment), item.hold_scale)


# ---------------------------------------------------------------- "Thử chiêu"

## Chuỗi động tác kỹ năng đặc trưng mỗi lớp: [animation (thử lần lượt tên trong mảng), lúc ra đòn (tỉ lệ độ dài), kiểu VFX].
const SHOWCASE := {
	"rogue": [[["Melee_1H_Attack_Jump_Chop"], 0.5, "slash"]],
	"knight": [[["Melee_Block_Attack", "Melee_1H_Attack_Chop"], 0.4, "shield"]],
	"mage": [[["Ranged_Magic_Spellcasting"], 0.0, "charge"], [["Ranged_Magic_Shoot", "Ranged_Magic_Spellcasting"], 0.35, "cast"]],
	"ranger": [[["Ranged_Bow_Draw"], 0.0, "charge"], [["Ranged_Bow_Release", "Ranged_Magic_Shoot"], 0.15, "arrow"]],
	"barbarian": [[["Melee_2H_Attack_Chop", "Melee_1H_Attack_Chop"], 0.5, "slam"]],
}


## Phát động tác + VFX nhỏ của lớp ngay trên bệ. Gọi lại khi đang phát thì phát lại từ đầu.
func play_showcase(class_id: String, color: Color) -> void:
	stop_showcase()
	if character == null or not is_instance_valid(character) or character.animation_player == null:
		return
	var steps: Array = SHOWCASE.get(class_id, SHOWCASE["rogue"])
	showcase_playing = true
	pivot.rotation_degrees.y = -20.0
	KenneyFX.sigil(showcase_fx, Vector3(0, 0.02, 0), color, 1.15, 1.6, "magic_02", 0.45)
	_showcase_step(steps, 0, color, _showcase_serial)


## Dừng "Thử chiêu": xoá VFX đang bay, về tư thế đứng.
func stop_showcase() -> void:
	_showcase_serial += 1
	for child: Node in showcase_fx.get_children():
		child.queue_free()
	if showcase_playing and character != null and is_instance_valid(character):
		character.play("Idle_A")
	showcase_playing = false


func _showcase_step(steps: Array, index: int, color: Color, serial: int) -> void:
	if serial != _showcase_serial or character == null or not is_instance_valid(character) or not is_inside_tree():
		return
	if index >= steps.size():
		showcase_playing = false
		character.play("Idle_A", 0.25)
		return
	var step: Array = steps[index]
	var full_name := ""
	for anim: String in step[0]:
		if character.has_anim(anim):
			full_name = character._resolve_animation(anim)
			break
	var length := 0.6
	if not full_name.is_empty():
		var player := character.animation_player
		# Phát lại từ đầu dù đang chạy đúng clip đó (bấm "Thử chiêu" liên tục).
		player.stop(true)
		player.play(full_name, 0.08)
		player.seek(0.0, true)
		length = maxf(0.3, player.get_animation(full_name).length)
	var tree := get_tree()
	tree.create_timer(length * float(step[1])).timeout.connect(func() -> void:
		if serial == _showcase_serial and is_inside_tree():
			_showcase_fx(str(step[2]), color))
	tree.create_timer(maxf(0.1, length - 0.12)).timeout.connect(func() -> void:
		_showcase_step(steps, index + 1, color, serial))


## VFX mini tái dùng KenneyFX/SkillVFX (đặt trong thế giới 3D riêng của bệ, toạ độ quanh gốc bệ).
## Nhân vật quay mặt về camera: flash cộng màu KHÔNG đặt giữa camera và mặt/thân (sẽ cháy trắng).
## Đặt ở tay cầm vũ khí (lệch ngang, thấp), sát đất phía trước, hoặc sau lưng làm quầng sáng (bị thân che theo độ sâu).
func _showcase_fx(kind: String, color: Color) -> void:
	if not showcase_fx.is_inside_tree():
		return
	var fwd := pivot.global_basis.z.normalized()
	# Tay phải nhân vật (tay cầm vũ khí) — phía trái màn hình khi nhân vật quay về camera.
	var right := -pivot.global_basis.x.normalized()
	var hand := Vector3.UP * 0.85 + right * 0.62 + fwd * 0.3
	var back := Vector3.UP * 1.05 - fwd * 0.7
	var soft := Color(color.lightened(0.2), 0.7)
	match kind:
		"slash":
			KenneyFX.slash_arc(showcase_fx, Vector3.UP * 0.7, PI, Color(color, 0.85), 2.6, 0.4, "slash_02")
			KenneyFX.flash(showcase_fx, hand, soft, 0.75, "flash", 0.22)
			KenneyFX.sparks(showcase_fx, hand, color, "spark_02", 14, 0.5, 3.2, 0.26)
			SkillVFX.burst(showcase_fx, Vector3.ZERO, color, 14, 0.6)
		"shield":
			KenneyFX.flash(showcase_fx, back, soft, 1.9, "flash", 0.32)
			KenneyFX.sigil(showcase_fx, Vector3(0, 0.03, 0), color, 1.25, 0.9, "light_03", 0.6)
			KenneyFX.sparks(showcase_fx, fwd * 0.55 + Vector3.UP * 0.35, color, "star_06", 12, 0.55, 3.0, 0.28)
		"cast":
			KenneyFX.sigil(showcase_fx, Vector3(0, 0.03, 0), color, 1.2, 1.1, "twirl_02", 0.9)
			# Quả cầu phép bung ở đầu gậy, lệch ra ngoài thân (không che mặt) + quầng sáng sau lưng.
			var orb := hand + right * 0.3 + fwd * 0.2 + Vector3.UP * 0.1
			KenneyFX.flash(showcase_fx, back + Vector3.UP * 0.15, soft, 1.8, "explosion", 0.4)
			KenneyFX.flash(showcase_fx, orb, soft, 0.9, "explosion", 0.35)
			KenneyFX.sparks(showcase_fx, orb, color, "star_06", 16, 0.6, 3.0, 0.26)
		"charge":
			KenneyFX.sparks(showcase_fx, hand, color, "spark_05", 8, 0.45, 1.2, 0.2)
		"arrow":
			# Mũi tên bay ngang màn hình (không lao vào camera), vệt nằm dọc hướng bay để đọc rõ.
			var start := Vector3.UP * 0.95 - right * 0.7 + fwd * 0.35
			var dir := (-right * 0.9 + fwd * 0.25).normalized()
			KenneyFX.flash(showcase_fx, start, soft, 0.45, "flash", 0.2)
			var streak := KenneyFX.sprite(showcase_fx, "trace_03", start, Color(color.lightened(0.15), 0.95), 1.3, 0.45, true, 1.2, 0.0, true, 0.02)
			if streak != null:
				# Mặt phẳng dựng đứng quay về camera, trục dài (V của texture) dọc hướng bay.
				var normal := (camera.global_position - streak.global_position).normalized()
				var along := (dir - normal * dir.dot(normal)).normalized()
				streak.global_basis = Basis(normal.cross(along), normal, along)
				streak.create_tween().tween_property(streak, "global_position", streak.global_position + dir * 2.4, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			KenneyFX.sparks(showcase_fx, start, color, "spark_05", 10, 0.45, 2.6, 0.22)
		"slam":
			var ground := fwd * 0.9 + Vector3.UP * 0.05
			KenneyFX.sprite(showcase_fx, "scorch_01", ground, color.darkened(0.2), 1.8, 0.7, true, 1.2, 0.0, false, 0.05)
			var impact := ground + right * 0.35
			KenneyFX.flash(showcase_fx, impact + Vector3.UP * 0.1, soft, 0.8, "explosion", 0.3)
			KenneyFX.sparks(showcase_fx, impact + Vector3.UP * 0.15, color.darkened(0.2), "dirt_02", 12, 0.55, 3.6, 0.3)
			KenneyFX.puff(showcase_fx, impact, Color("#B6997F", 0.8), 3, "white_puff", 0.5, 0.55, 1.1)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		pivot.rotation.y += event.relative.x * 0.012
