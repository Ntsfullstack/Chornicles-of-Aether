extends SceneTree
## Kiểm tra rig + animation của các model KayKit.
##   godot --headless --path . --script res://tools/inspect_kaykit.gd

const FILES := [
	"res://assets/kaykit/adventurers/characters/Knight.glb",
	"res://assets/kaykit/adventurers/characters/Mage.glb",
	"res://assets/kaykit/skeletons/characters/Skeleton_Warrior.glb",
	"res://assets/kaykit/skeletons/characters/Skeleton_Minion.glb",
	"res://assets/kaykit/animations/Rig_Medium/Rig_Medium_MovementBasic.glb",
	"res://assets/kaykit/animations/Rig_Medium/Rig_Medium_CombatMelee.glb",
	"res://assets/kaykit/animations/Rig_Medium/Rig_Medium_General.glb",
]


func _find(n: Node, cls: String) -> Node:
	if n.is_class(cls):
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r:
			return r
	return null


func _initialize() -> void:
	var ref_bones: PackedStringArray = []
	for f in FILES:
		var ps: PackedScene = load(f)
		if ps == null:
			print("[x] cannot load ", f)
			continue
		var inst := ps.instantiate()
		var sk: Skeleton3D = _find(inst, "Skeleton3D")
		var ap: AnimationPlayer = _find(inst, "AnimationPlayer")
		var bones: PackedStringArray = []
		if sk:
			for i in sk.get_bone_count():
				bones.append(sk.get_bone_name(i))
		if ref_bones.is_empty():
			ref_bones = bones
		var same := bones == ref_bones
		var anims: PackedStringArray = ap.get_animation_list() if ap else PackedStringArray()
		var meshes := inst.find_children("*", "MeshInstance3D", true, false).size()
		print("\n== ", f.get_file(), " | bones=", bones.size(), " same_rig_as_first=", same, " meshes=", meshes)
		if not same and not bones.is_empty():
			print("   bones: ", ", ".join(bones.slice(0, 12)))
		if anims.size() > 0:
			print("   anims(", anims.size(), "): ", ", ".join(anims))
		inst.free()
	print("\n[ref bones] ", ", ".join(ref_bones))
	quit()
