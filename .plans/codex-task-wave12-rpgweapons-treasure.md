# Codex task — Đợt 12: tích hợp RPG Weapons (Free) + Treasure (Free)

Repo git `main`, KHÔNG commit. Đọc mục cuối `docs/HANDOFF.md` (đợt 9 vũ khí, đợt 10 sửa cầm vũ khí). Thay đổi chưa commit ngoài phạm vi = Claude → giữ nguyên, làm tiếp, không hỏi lại.

## Asset (Claude đã chép + import; xem lưới `tools/_review_newprops.gd`)
- `assets/rpg_weapons/<Loại>/<Loại>_01..07.glb` — 10 loại: Axe, Dagger, Hammer, Long_Sword, Mace, Sabre, Short_Sword, Spear, Pickaxe, Shovel; **7 bậc mỗi loại** (01 thô gỗ/đồng → 07 cầu kỳ, quấn da, chi tiết). Mỗi thư mục có `Texture.png` riêng (không phải atlas KayKit). Phong cách low-poly hợp KayKit; đo AABB và scale khớp vũ khí KayKit trong tay nhân vật (~2.2 m).
- `assets/treasure/`: Chest (Basic_Chest_Full / _Top / _Bottom — nắp tách được), Coins (Gold/Silver_Coin_01–05 = 1 xu → đống xu, Mega_Gold_Coin_01–04), Gems (Diamond/Emerald/Topaz_01–05 = viên → cụm), Jewelry (Silver_Ring_01–04, Silver_Gem_Ring_01–04), Keys (Basic/Gold/Skeleton_Key_01–04), Scroll (Basic/Metal/Sealed_Scroll_01–03).

## A. RPG Weapons → hệ vũ khí đợt 9
1. Thêm nguồn mesh thứ hai cho `WeaponForge`/`recipes.json`: recipe có thể là `{"model": "res://assets/rpg_weapons/Sabre/Sabre_05.glb", ...}` (mesh nguyên khối, không ghép phần) — gắn điểm cầm (grip) đúng `handslot` như đợt 10 đã sửa; dùng đúng `weapon_class`: Long_Sword/Short_Sword/Sabre/Axe/Mace/Hammer → one_hand/two_hand/one_hand_shield/dual (theo kích thước), Dagger → dagger/dual, Spear → polearm.
2. **Bậc 01–07 = độ hiếm/cấp**: 01–02 Thường, 03–04 Hiếm, 05–06 Sử thi, 07 Huyền thoại (+ rune/hào quang hành như đợt 9). Thêm vào `item_db` (tên tiếng Việt khác nhau, ví dụ "Mã tấu lính biển", "Trường kiếm hiệp sĩ"…), bảng rơi đồ theo vùng `data/weapons/loot.json` (R1 chủ yếu bậc 1–3, R2/hầm 3–6, boss 5–7), cửa hàng Bram bán bậc 1–2, lò rèn Hagan **nâng bậc** (đổi model sang bậc kế tiếp cùng loại, tốn nguyên liệu + vàng).
3. Chất liệu/hành: texture riêng nên shader tra ô UV đợt 9 không áp được → viết biến thể `weapon_material` cho texture thường: giữ texture gốc, thêm tint kim loại theo chất liệu (theo độ sáng/độ bão hoà: phần xám = kim loại, nâu = cán) + phát sáng viền theo hành. Không ghi đè asset gốc.
4. Pickaxe/Shovel = **công cụ**, không phải vũ khí: cầm trên tay NPC (thợ mỏ, nông dân, thợ đóng tàu ở làng/R2 — đợt 7/8 có NPC hoạt động) và dùng cho điểm thu thập (đào quặng/đào kho báu) nếu có hệ thu thập; không có thì làm đơn giản: điểm "đào kho báu" ở R1/R2 (tương tác → animation đào → rơi kho báu).

## B. Treasure → rương, xu, đá quý, nhẫn, chìa, cuộn giấy
1. **Rương**: thay/bổ sung rương hiện có (xem chest trong `prototype_main.gd`/region builders) bằng Basic_Chest_Top/Bottom: nắp mở bằng tween xoay bản lề + hiệu ứng sáng + xu/đá bay ra; giữ save/flag rương cũ. Rương hiếm (hầm/boss) tint vàng/bạc.
2. **Rơi đồ hữu hình**: quái/rương rơi xu (Silver/Gold_Coin, đống to theo lượng vàng — Mega_Gold_Coin cho boss), đá quý, cuộn giấy — vật thể 3D xoay nhẹ, nảy ra, tự hút về người chơi khi lại gần (hoặc tự nhặt sau 1 giây); tiếng `coin`/`chest` từ `data/audio.json`.
3. **Đá quý = ngọc nguyên tố** cho khảm hành ở lò rèn (đợt 9 E.3): Emerald = Mộc, Topaz = Thổ (tint cam) và Hỏa (tint đỏ), Diamond = Thủy (xanh lam) / Quang (trắng) / Kim (bạc), Ám = Diamond tint tím. Viên đơn (_01) = mảnh, cụm (_04/_05) = ngọc hoàn chỉnh (ghép 5 mảnh). Hiện model trong túi đồ/lò rèn.
4. **Nhẫn** = trang bị phụ kiện (nếu hệ trang bị chưa có ô nhẫn thì thêm 1 ô "Nhẫn" trong `character_menu.gd`, giữ layout ô trang bị hiện tại): Silver_Ring = chỉ số cơ bản, Silver_Gem_Ring = có hành (kháng/tăng sát thương hành).
5. **Chìa khoá**: Basic_Key = mở rương khoá ở R1/R2, Gold_Key = cửa phòng bí mật/rương hiếm trong hầm, Skeleton_Key = chìa phòng boss (thay điều kiện mở cửa boss hiện có nếu hợp, hoặc rơi từ tinh anh). Hiển thị trên HUD khi đang giữ.
6. **Cuộn giấy**: Basic = thư nhiệm vụ/ghi chú cốt truyện (đọc được, lưu vào nhật ký), Sealed = sách kỹ năng/điểm kỹ năng, Metal = bản đồ kho báu (đánh dấu điểm đào trên bản đồ — dùng `MapArea` marker mới `treasure`).
7. Icon túi đồ: render chân dung 3D tự động cho các model mới (tái dùng tool icon đợt 9 nếu có; tool chạy cửa sổ thì KHÔNG chạy — Claude chạy).

## C. Food Mega Pack (`assets/food/`, 189 model: Bread, Cheese, Dessert, Drinks, Fish, Fruits, Jars, Meat, Mushrooms, Vegetables, Cutlery, Utensils)
⚠ KHÔNG dùng đồ hiện đại: `Drinks/Can/*`, `Drinks/Carton/*`, `Drinks/Bottle/Bottle_04` (chai nhựa xanh) — chỉ dùng chai thuỷ tinh, hũ, đồ ăn.
1. **Đồ ăn = vật phẩm hồi phục/buff** trong `item_db` (thay/bổ sung `stone_heal`, `jar_mana`): táo/lê/cam (hồi ít, rẻ), bánh mì/pho mát (hồi vừa), thịt nguội/xúc xích/cá (hồi nhiều), bánh ngọt/thạch (hồi + buff ngắn), hũ mật ong/mứt (hồi năng lượng/mana), chai rượu/nước quả (buff kháng hành: ví dụ rượu ớt = kháng Băng/Thủy, nước chanh = kháng Hỏa). Lát (`_Slice`) = phần nhỏ của nguyên quả (rơi từ quái), nguyên quả mua/hái. Có icon 3D trong túi đồ, ô dùng nhanh trên HUD nếu đã có hệ dùng nhanh (không có thì dùng trong túi đồ).
2. **Nấu ăn ở quán trọ** (NPC tavern làng / R2): ghép nguyên liệu → món (vd thịt nguội + bánh mì + pho mát = bánh kẹp hiệp sĩ hồi lớn; cá hồi + chanh = cá nướng biển +kháng Thủy; súp bí ngô = hồi theo thời gian). 6–10 công thức, UI cozy đơn giản, dùng `Utensils/Ladle`, `Kitchen_Knife` làm trang trí bếp.
3. **Thu thập**: nấm (`Mushrooms/Bell_Mushroom`) mọc trong rừng R1, cây ăn quả/ruộng rau ở trang trại xanh lá R2 (cà rốt, bắp cải, bí ngô, hành… đặt thành luống), cá ở bến tàu R2 (rơi khi đánh quái biển hoặc mua của ngư dân) — điểm hái tái sinh theo thời gian, lưu save.
4. **Trang trí**: quầy chợ làng + R2 bày rau quả/bánh mì/pho mát/cá; bàn quán trọ có bánh + dao dĩa (`Cutlery`); kho/bếp trang trại có hũ mứt, mật ong, bí ngô. Gộp MultiMesh, tắt bóng đồ nhỏ, `visibility_range` — draw call không vượt ngân sách (làng ≤ 150).
5. NPC: dân làng/ngư dân cầm đồ ăn (bánh mì, cá) khi đi chợ, thợ đóng tàu ăn trưa — tái dùng hệ hoạt động NPC đợt 7/8 nếu có.
6. Test: thêm vào `treasure_loot_test` (hoặc `food_cooking_test.gd` mới): ăn hồi máu/buff đúng thời gian, nấu đúng công thức tiêu nguyên liệu, điểm hái tái sinh + lưu.

## Test + review
- `tools/treasure_loot_test.gd` (headless): rương mở → nhận đúng đồ + lưu cờ; xu/đá rơi và được nhặt; ghép 5 mảnh → ngọc; khảm ngọc đổi `weapon_element`; chìa mở đúng cửa/rương; nhẫn trang bị cộng chỉ số + lưu/tải.
- Mở rộng `weapon_forge_test`: mọi model rpg_weapons build được, gắn tay đúng, nâng bậc 01→07 đổi model + chỉ số; loot theo vùng ra đúng bậc.
- `tools/_review_weapons.gd` thêm lưới rpg_weapons cầm trên tay (KHÔNG chạy). `tools/_review_treasure.gd` (KHÔNG chạy): rương đóng/mở, đồ rơi, túi đồ có nhẫn/chìa/ngọc.
- Draw call: đồ rơi dùng chung mesh, tối đa ~30 vật rơi cùng lúc, gộp hoặc tự biến mất sau 60 giây.

## Quy tắc
typed, không `:=` với Variant, không trộn tab/space (cozy_theme/character_db/skill_db/kaykit_character/enemy_db/audio_manager = TAB; prototype_main/player/enemy, region builders, vfx, ui, file mới = SPACE), `godot --headless --path . --import` sau khi thêm class_name, không chạy Godot cửa sổ, test có timeout (`perl -e 'alarm 300; exec @ARGV' godot --headless ...`), sao lưu `.plans/backup-before-codex-wave12/`, tiến độ `.plans/codex-progress-wave12.md`, KHÔNG ghi đè asset gốc, save cũ phải tải được.
Kiểm tra cuối: `prototype_smoke`, `weapon_forge_test`, `treasure_loot_test`, `shop` liên quan (headless nếu có), `character_profile_test`, `profile_runtime_test`, `quest_chain_test`, `dungeon_flow_test`, `world_map_test`, `audio_test`. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 12". Kết quả cuối ghi file -o.
