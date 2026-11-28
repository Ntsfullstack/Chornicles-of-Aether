class_name ItemData
extends Resource
## Một loại vật phẩm. Danh sách vật phẩm định nghĩa trong prototype/rpg/item_db.gd.

const SLOT_NAMES := {"weapon": "Vũ khí", "armor": "Giáp", "accessory": "Phụ kiện"}
const CATEGORY_NAMES := {"equipment": "Trang bị", "material": "Nguyên liệu", "consumable": "Tiêu hao"}

@export var id: String = ""
@export var item_name: String = ""
@export var rarity: String = "R"
@export var category: String = "equipment"  # equipment | material | consumable
@export var slot: String = ""                # weapon | armor | accessory (chỉ với equipment)
@export_multiline var description: String = ""
## Chỉ số cộng thêm: hp, mana, atk, armor, dodge (%), crit (%).
@export var stats: Dictionary = {}
## Với consumable: lượng hồi phục {"heal": 60} / {"mana": 40}.
@export var effect: Dictionary = {}
@export var model_path: String = ""   # model 3D (gắn lên tay nếu là vũ khí)
@export var icon_path: String = ""    # icon chụp sẵn từ model (tools/bake_item_icons.gd)
## Tỉ lệ model khi cầm trên tay nhân vật chibi KayKit (gói Fantasy Weapons theo tỉ lệ người thật).
@export var hold_scale: float = 0.55


func slot_name() -> String:
	return SLOT_NAMES.get(slot, CATEGORY_NAMES.get(category, ""))


func icon() -> Texture2D:
	if icon_path != "" and ResourceLoader.exists(icon_path):
		return load(icon_path)
	return null


func stackable() -> bool:
	return category != "equipment"
