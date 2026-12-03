class_name PerfProbe
extends Node
## In FPS/khung hình chậm nhất/draw call/bộ nhớ mỗi 5 giây (chế độ --perf).

const INTERVAL := 5.0
var _elapsed: float = 0.0
var _frames: int = 0
var _worst: float = 0.0
var _total: float = 0.0


func _process(delta: float) -> void:
    _elapsed += delta
    _total += delta
    _frames += 1
    _worst = maxf(_worst, delta)
    if _elapsed < INTERVAL:
        return
    var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
    var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    var mem: float = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
    var vmem: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
    print("[perf] t=%.0fs fps=%.1f worst=%.0fms draws=%d prims=%dk mem=%.0fMB vram=%.0fMB nodes=%d" % [
        _total, _frames / _elapsed, _worst * 1000.0, draws, prims / 1000, mem, vmem,
        int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
    _elapsed = 0.0
    _frames = 0
    _worst = 0.0
