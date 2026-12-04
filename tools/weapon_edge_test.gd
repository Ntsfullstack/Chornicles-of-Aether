extends SceneTree
## Lưỡi/đầu vũ khí lệch trục cán (rìu, cuốc, kích, lưỡi hái, vuốt) phải quay về hướng chém:
## +X của handslot.r, -X của handslot.l (cũng là hướng xuống khi thủ thế).
func _initialize() -> void:
    _run.call_deferred()

func _run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    var fails: Array[String] = []
    var turned: int = 0
    for data: Dictionary in WeaponForge.recipes():
        if data.get("shield", false) or str(data.get("class")) in ["bow", "crossbow"]:
            continue
        var c: KayKitCharacter = KayKitCharacter.new()
        world.add_child(c)
        c.configure("res://assets/kaykit/adventurers/characters/Knight.glb")
        c.equip_forged_weapon(data.duplicate(), float(data.get("hold_scale", 0.55)))
        for w: Node3D in [c.right_weapon, c._left_weapon]:
            if not is_instance_valid(w) or w.has_meta("handslot") and str(w.get_meta("handslot")) != (w.get_parent() as BoneAttachment3D).bone_name:
                continue
            var slot: String = (w.get_parent() as BoneAttachment3D).bone_name
            if str(data.get("class")) == "one_hand_shield" and slot == "handslot.l":
                continue
            var off: Vector3 = WeaponForge.head_offset(w, str(data.get("class")) == "fist")
            if off == Vector3.ZERO:
                continue
            turned += 1
            var down: Vector3 = Vector3.RIGHT if slot == "handslot.r" else Vector3.LEFT
            if off.normalized().dot(down) < 0.95:
                fails.append("%s %s off=%s" % [data.get("id"), slot, off])
        c.free()
    for f: String in fails:
        print("[weapon_edge] SAI ", f)
    print("[weapon_edge] %d vũ khí có lưỡi lệch trục đã xoay về hướng chém" % turned)
    if fails.is_empty() and turned >= 10:
        print("[weapon_edge] PASS")
        quit(0)
    else:
        print("[weapon_edge] FAIL")
        quit(1)
