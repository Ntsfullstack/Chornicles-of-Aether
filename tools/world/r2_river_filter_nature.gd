extends SceneTree
## Lọc world/regions/r2_coast/nature.json cho Sông Cửa Biển mà không sinh lại toàn bộ thảm thực vật:
## bỏ cây cỏ dưới lòng sông/sát mép nước, hạ độ cao những cây trên dốc bờ theo phần đất bị đào.
## godot --headless --path . --script res://tools/world/r2_river_filter_nature.gd

const Layout := preload("res://prototype/world/regions/r2_layout.gd")
const PATH := "res://world/regions/r2_coast/nature.json"

func _initialize() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var removed := 0
	var moved := 0
	for tile: String in data.tiles:
		var kinds: Dictionary = data.tiles[tile]
		for kind: String in kinds:
			var kept: Array = []
			for item: Array in kinds[kind]:
				var at := Vector2(float(item[0]), float(item[2]))
				var edge := Layout.river_edge(at)
				if edge < 0.8 or Layout.on_bridge(at):
					removed += 1
					continue
				var delta := Layout.height(at) - Layout.base_height(at)
				if absf(delta) > 0.005:
					item[1] = snappedf(float(item[1]) + delta, 0.001)
					moved += 1
				kept.append(item)
			kinds[kind] = kept
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	print("[r2_river_filter] removed=%d moved=%d" % [removed, moved])
	quit()
