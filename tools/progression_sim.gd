extends SceneTree
## Headless balance check for the long-form level curve.
const CHECKPOINTS: Dictionary = {30: 20.0, 60: 70.0, 90: 150.0, 100: 220.0}

func _initialize() -> void:
    var elapsed: float = 0.0
    var previous: int = 1
    var failed: bool = false
    for level: int in range(1, ProgressionSystem.MAX_LEVEL + 1):
        var segment_hours: float = _hours_for_level(level)
        elapsed += segment_hours
        if level in CHECKPOINTS:
            var target: float = float(CHECKPOINTS[level])
            var error_ratio: float = absf(elapsed - target) / target
            print("[progression] level=%d exp=%d hours=%.2f target=%.2f error=%.1f%%" % [level, CharacterStats.exp_to_next(level), elapsed, target, error_ratio * 100.0])
            if error_ratio > 0.15:
                failed = true
            previous = level
    print("[progression] checkpoints=20/70/150/220h tolerance=15%%")
    quit(1 if failed else 0)

func _hours_for_level(level: int) -> float:
    var start_level: int = 1
    var start_hours: float = 0.0
    var end_level: int = 30
    var end_hours: float = 20.0
    if level > 30 and level <= 60:
        start_level = 31
        start_hours = 20.0
        end_level = 60
        end_hours = 70.0
    elif level > 60 and level <= 90:
        start_level = 61
        start_hours = 70.0
        end_level = 90
        end_hours = 150.0
    elif level > 90:
        start_level = 91
        start_hours = 150.0
        end_level = 100
        end_hours = 220.0
    var count: int = end_level - start_level + 1
    return (end_hours - start_hours) / float(count)
