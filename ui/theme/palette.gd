class_name Palette
## Design tokens dùng chung cho toàn bộ UI.
## Đổi màu ở đây rồi chạy lại tools/build_theme.gd để cập nhật theme.

const BG_DEEP := Color("#0B1020")
const BG_NAVY := Color("#141B3A")
const PANEL := Color(0.07, 0.10, 0.20, 0.82)
const PANEL_SOLID := Color("#121A33")
const PANEL_LIGHT := Color(0.16, 0.20, 0.36, 0.85)

const GOLD := Color("#C9A45C")
const GOLD_BRIGHT := Color("#F3D58A")
const GOLD_DARK := Color("#7A5E2C")

const TEXT := Color("#EDE6D6")
const TEXT_MUTED := Color("#9AA3B8")
const TEXT_DARK := Color("#1B1530")

const AETHER := Color("#6FE3FF")   # màu nhấn ma pháp (xanh)
const ARCANE := Color("#B07CFF")   # tím - độ hiếm SR
const EMBER := Color("#FF8A5B")    # cam - cảnh báo / sự kiện
const DANGER := Color("#E35D6A")
const SUCCESS := Color("#7CF2A8")
const LOCKED := Color("#66708A")
const SHADOW := Color(0.0, 0.0, 0.0, 0.48)
const OVERLAY := Color(0.02, 0.03, 0.08, 0.78)

const RARITY := {
	"R": Color("#6FA8FF"),
	"SR": Color("#B07CFF"),
	"SSR": Color("#F3D58A"),
}
