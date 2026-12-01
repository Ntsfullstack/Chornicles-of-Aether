class_name ItemData
extends Resource
## Một loại vật phẩm. Danh sách vật phẩm định nghĩa trong prototype/rpg/item_db.gd.

const SLOT_NAMES := {"weapon": "Vũ khí", "armor": "Giáp", "accessory": "Phụ kiện", "ring": "Nhẫn"}
const CATEGORY_NAMES := {"equipment": "Trang bị", "material": "Nguyên liệu", "consumable": "Tiêu hao", "key": "Chìa khóa", "tool": "Công cụ", "fragment": "Mảnh"}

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
@export var model_tint: Color = Color.WHITE
@export var generated_icon_path: String = ""
@export var weapon_class: String = "one_hand"
@export var material: String = "iron"
@export var weapon_element: String = ""
@export var recipe_id: String = ""
@export var set_id: String = ""
## Tỉ lệ model khi cầm trên tay nhân vật chibi KayKit (gói Fantasy Weapons theo tỉ lệ người thật).
@export var hold_scale: float = 0.55


func slot_name() -> String:
	return SLOT_NAMES.get(slot, CATEGORY_NAMES.get(category, ""))


func rarity_name() -> String:
	return {"R": "Thường", "SR": "Hiếm", "SSR": "Sử thi", "UR": "Huyền thoại"}.get(rarity, rarity)


func icon() -> Texture2D:
	if not generated_icon_path.is_empty() and ResourceLoader.exists(generated_icon_path):
		return load(generated_icon_path) as Texture2D
	if icon_path != "" and ResourceLoader.exists(icon_path):
		return load(icon_path)
	return null


func stackable() -> bool:
	return category != "equipment"
