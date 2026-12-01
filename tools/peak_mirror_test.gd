extends SceneTree
## Câu đố Gương Ánh Sao (R4): lời giải đúng, trạng thái đầu chưa giải, xoay đủ vòng quay về, signal, NPC.

const Builder := preload("res://prototype/world/regions/r4_peak_builder.gd")


func _initialize() -> void:
    var fails: int = 0
    var host := Node3D.new()
    var probe: Object = Builder.new()
    # Lời giải tĩnh.
    var states: Array[int] = [5, 3, 7]
    var pts: Array[Vector2] = probe.trace_beam(states)
    if pts[-1] != Vector2(INF, INF):
        print("FAIL solution does not reach target: ", pts)
        fails += 1
    var start: Array[int] = [1, 6, 4]
    if probe.trace_beam(start)[-1] == Vector2(INF, INF):
        print("FAIL start state already solved")
        fails += 1
    # Đếm số tổ hợp giải được (phải duy nhất).
    var count: int = 0
    for a in 8:
        for b in 8:
            for c in 8:
                var s: Array[int] = [a, b, c]
                if probe.trace_beam(s)[-1] == Vector2(INF, INF):
                    count += 1
    if count != 1:
        print("FAIL solutions = ", count)
        fails += 1
    probe.free()
    # Dựng thật trong cây cảnh để kiểm tra signal + NPC.
    var root_host := Node3D.new()
    root_host.name = "Host"
    var world := WorldData.new()
    root_host.set_meta("dummy", true)
    var builder: Node3D = Builder.new()
    var holder := _Host.new()
    holder.world_data = world
    get_root().add_child(holder)
    builder.build(holder, false)
    var got: Array[bool] = [false]
    builder.mirrors_solved.connect(func() -> void: got[0] = true)
    var names: Array[String] = []
    for n: Dictionary in builder.npcs:
        if n.has("npc_name"):
            names.append(str(n["npc_name"]))
    if not ("Trinh Sát Bren" in names and "Học Giả Orin" in names):
        print("FAIL npcs: ", names)
        fails += 1
    var presses: Array[int] = [4, 5, 3]  # 1→5, 6→3, 4→7
    for i in 3:
        for _k in presses[i]:
            builder.mirror_states[i] = (builder.mirror_states[i] + 1) % 8
    builder._update_beam()
    if not got[0] or not builder.mirror_solved:
        print("FAIL signal not emitted after solving")
        fails += 1
    builder.rotate_mirror(0)
    if builder.mirror_states[0] != 5:
        print("FAIL mirror rotated after solve")
        fails += 1
    builder.set_summit_seal(false)
    var inside: Vector3 = builder.seal_exit_for(builder._seal.position)
    if not inside.is_finite() or Vector2(inside.x - builder._seal.position.x, inside.z - builder._seal.position.z).length() <= builder.SEAL_RADIUS:
        print("FAIL seal exit not outside: ", inside)
        fails += 1
    if builder._seal_body.process_mode == Node.PROCESS_MODE_DISABLED:
        print("FAIL seal body disabled while closed")
        fails += 1
    builder.set_summit_seal(true)
    if builder._seal_body.process_mode != Node.PROCESS_MODE_DISABLED or builder.seal_exit_for(builder._seal.position).is_finite():
        print("FAIL seal still blocks when open")
        fails += 1
    host.free()
    root_host.free()
    print("[peak_mirror] %s" % ("OK" if fails == 0 else "FAIL %d" % fails))
    quit(0 if fails == 0 else 1)


class _Host extends Node3D:
    var world_data: WorldData
    func _claim_peak_chest(_id: String) -> void:
        pass
    func _talk_peak_npc(_id: String) -> void:
        pass
