extends AbyssKit
## Bóng Của Bạn (tinh anh R11): lấy đúng thân của nhân vật đang chơi, nhuộm bóng đêm.

## Nhân vật đang chơi; late_regions đặt khi người chơi ở gần Vực Thẳm.
static var hero: String = "knight"


func _ready() -> void:
	source = load(str(CharacterDB.get_def(hero).get("model", source.resource_path)))
	mesh_key = hero
	super()
