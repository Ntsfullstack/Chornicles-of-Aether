# Codex task — Đợt 10: sửa lỗi cầm vũ khí (đợt 9) + 2 lỗi vùng biển R2

Repo git `main`, KHÔNG commit. Đọc mục cuối `docs/HANDOFF.md` ("Review Claude — Codex đợt 9"). Các thay đổi chưa commit ngoài phạm vi (nếu có) là của Claude → giữ nguyên, tiếp tục làm, không hỏi lại.

## A. Lỗi cầm vũ khí (Claude thấy trên ảnh `tools/_review_weapons.gd` → weapon_classes.png)
Code liên quan: `prototype/kaykit_character.gd` (~dòng 100–175: attach_weapon / attach_weapon_node, nhánh shield / one_hand_shield), `prototype/weapons/weapon_forge.gd` (meta `handslot`, gốc toạ độ/điểm cầm grip), `prototype/weapons/weapon_parts.gd`, `tools/_review_weapons.gd` (phần nhân vật cầm mẫu mỗi lớp).
1. **polearm (Hiệp Sĩ, "Cán dài")**: không thấy vũ khí trên tay. Kiểm tra: mesh có được tạo/gắn không, scale (có thể 0 hoặc quá nhỏ/quá lớn), vị trí gốc (điểm cầm grip phải trùng handslot, cán chạy dọc theo trục cầm như sword gốc KayKit), có bị ẩn bởi visibility/LOD/material không.
2. **dagger (Lữ Khách, "Dao găm")**: tay không. Cùng cách kiểm như trên (có thể recipe dagger trỏ sai mesh/part rỗng, hoặc gắn vào tay đã bị xoá bởi logic dual/khác).
3. **Khiên (one_hand_shield)**: khiên lơ lửng cạnh người. Phải gắn vào `handslot.l` với hướng/offset giống prop shield gốc KayKit (xem cách `Knight.glb` gắn shield sẵn có, hoặc `assets/kaykit/adventurers/props` shield attach). Gốc mesh khiên đang ở tâm AABB chứ không ở điểm cầm — sửa pivot + xoay cho mặt khiên hướng ra ngoài, áp sát cẳng tay trái.
4. Rà TOÀN BỘ 11 lớp vũ khí × class hợp lệ: mọi vũ khí hiển thị trong tay đúng tay, đúng hướng (lưỡi hướng lên/trước như vũ khí gốc), kích thước hợp lý so nhân vật (~2.2 m). Song vũ khí: 2 tay mỗi tay một vũ khí. Cung: tay trái. Fist: cả hai tay.
5. Thêm kiểm tra vào `tools/weapon_forge_test.gd` (headless): với mỗi weapon_class, sau khi trang bị cho class mẫu, node vũ khí là con của BoneAttachment `handslot.*` đúng tay, `visible`, có MeshInstance3D với AABB thể tích > 0, và tâm AABB (global) cách xương tay < 0.6 m (khiên < 0.35 m).

## B. Vùng biển R2 (`prototype/world/regions/r2_coast_builder.gd`)
1. Từ góc nhìn Hải Đăng (góc `06` của `tools/_review_coast.gd`) vẫn lộ mép biển xa ở phía tây-bắc (NW): biển phải che kín đến đường chân trời mọi hướng nhìn từ trong R2 → mở rộng mặt biển / dải biển phụ để phủ kín phía NW, hoặc dùng một plane biển rất lớn đặt theo camera (follow XZ), kết hợp sương mù. Không để nước biển tràn vào đất liền R0/R1/R2 (giữ cao độ WATER_Y và vùng chặn hiện có; `coast_stream_test` phải qua).
2. Mỏm đá Hải Đăng là một mảng xám phẳng: thay bằng đá thật — ghép rock/mountain/hill từ `assets/kaykit/hexagon_extra/` (+ rock của nature kit), có độ cao, khối nhấp nhô, cỏ/rêu vài chỗ, đường dốc lên Hải Đăng đi được; gộp MultiMesh, draw call ≤ 150.

## Quy tắc
typed, không `:=` với Variant, không trộn tab/space (kaykit_character.gd dùng TAB; prototype_player.gd, region builders dùng SPACE — giữ đúng file), `godot --headless --path . --import` sau khi thêm class_name, không chạy Godot cửa sổ (Claude chạy `_review_*`), test có timeout (`perl -e 'alarm 300; exec @ARGV' godot --headless ...`), sao lưu `.plans/backup-before-codex-wave10/`, tiến độ `.plans/codex-progress-wave10.md`, KHÔNG ghi đè asset gốc.
Kiểm tra cuối: `prototype_smoke`, `weapon_forge_test`, `class_runtime_skill_test`, `combat_balance_test`, `character_profile_test`, `profile_runtime_test`, `world/coast_stream_test`, `world/region_report`, `world/world_stream_test`. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 10". Kết quả cuối ghi file -o.
