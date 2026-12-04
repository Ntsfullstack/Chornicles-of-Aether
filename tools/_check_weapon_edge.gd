extends SceneTree
## Đo hướng "đầu/lưỡi" vũ khí lệch khỏi trục cán (trong hệ handslot) và hướng xuống đất của handslot ở Idle_A.
func _initialize() -> void:
    _run.call_deferred()

static func head_offset(w: Node3D) -> Array:
    var pts: PackedVector3Array = PackedVector3Array()
    for mi: Node in w.find_children("*", "MeshInstance3D", true, false):
        var m: MeshInstance3D = mi as MeshInstance3D
        var xf: Transform3D = w.transform * (m.transform if m.get_parent() == w else w.global_transform.affine_inverse() * m.global_transform)
        for s: int in m.mesh.get_surface_count():
            var arr: Array = m.mesh.surface_get_arrays(s)
            for v: Vector3 in arr[Mesh.ARRAY_VERTEX]:
                pts.append(xf * v)
    var box := AABB(pts[0], Vector3.ZERO)
    for p in pts: box = box.expand(p)
    var axis_i: int = box.get_longest_axis_index()
    var lo: float = box.position[axis_i]; var len: float = box.size[axis_i]
    var far_sum := Vector3.ZERO; var far_n := 0; var near_sum := Vector3.ZERO; var near_n := 0
    for p in pts:
        var t: float = (p[axis_i] - lo) / len
        if t > 0.6: far_sum += p; far_n += 1
        elif t < 0.4: near_sum += p; near_n += 1
    var off: Vector3 = far_sum / max(far_n, 1) - near_sum / max(near_n, 1)
    off[axis_i] = 0.0
    return [axis_i, off]

func _run() -> void:
    var world := Node3D.new()
    root.add_child(world)
    var only: PackedStringArray = OS.get_cmdline_user_args()
    for data: Dictionary in WeaponForge.recipes():
        if not only.is_empty() and not str(data.get("id")) in only:
            continue
        var c: KayKitCharacter = KayKitCharacter.new()
        world.add_child(c)
        c.configure("res://assets/kaykit/adventurers/characters/Knight.glb")
        c.equip_forged_weapon(data.duplicate(), float(data.get("hold_scale", 0.55)))
        c.play("Idle_A")
        for f in 6: await process_frame
        for w: Node3D in [c.right_weapon, c._left_weapon]:
            if not is_instance_valid(w): continue
            var att: Node3D = w.get_parent()
            var down: Vector3 = att.global_transform.basis.inverse() * Vector3.DOWN
            var r: Array = head_offset(w)
            print("%-20s %-15s %s axis=%s off=%s down=%s" % [data.get("id"), data.get("class"), (att as BoneAttachment3D).bone_name, "XYZ"[r[0]], (r[1] as Vector3).snapped(Vector3.ONE*0.01), down.normalized().snapped(Vector3.ONE*0.01)])
        c.free()
    quit()
