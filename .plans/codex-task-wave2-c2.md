# Codex task — Đợt 2: C2 dữ liệu quái + biến thể, và hành phụ cho kỹ năng

Plan gốc: `docs/PLAN_WORLD_MAP.md` (mục 4.5, 5, 9 bước 3). Đợt 1 (T0 + C1) đã xong; đọc mục cuối `docs/HANDOFF.md` để biết các sửa review của Claude (giữ nguyên).

## Quy tắc bắt buộc (như đợt trước)
- Godot 4.7.2, GDScript typed, KHÔNG `:=` với Variant. KHÔNG trộn tab/space trong một file (kiểm tra kiểu thụt lề của file trước khi sửa; file mới dùng 4 space). `prototype/rpg/enemy_db.gd`, `skill_db.gd`, `character_db.gd` dùng TAB.
- Thêm class_name → `godot --headless --path . --import`.
- KHÔNG chạy Godot có cửa sổ. Test headless luôn có timeout `perl -e 'alarm 300; exec @ARGV' godot --headless ...`. Không chạy: graveyard_test, character_menu_test, shop_forge_save_test, reward_click_test, kaykit_anim_test, hexagon_fit_test.
- Sao lưu file sẽ sửa vào `.plans/backup-before-codex-wave2/`. Tiến độ ghi `.plans/codex-progress-wave2.md`. Không hỏi lại.
- Save cũ phải tải được.

## A. Hành phụ để người chơi tự tạo phản ứng (lỗ hổng phát hiện khi review đợt 1)
Hiện mỗi class chỉ có một hành cho cả đòn thường và kỹ năng → gần như không bao giờ tự kích phản ứng.
1. `data/elements.json`: phản ứng phải **không phụ thuộc thứ tự** — thêm alias cho mọi cặp đảo: `metal+water`→chain_lightning, `wood+fire`→wildfire, `fire+water`→steam, `water+earth`→mud, `water+wood`→growth (đã có earth+metal, dark+light).
2. `prototype/rpg/skill_db.gd` gán `element` riêng cho một kỹ năng mỗi class (còn lại theo hành class):
   | Class | Hành gốc | Kỹ năng hành phụ | Combo tự tạo |
   |---|---|---|---|
   | rogue | water | `whirlwind` (Lốc Xoáy Lưỡi Dao) = metal | đòn thường Thủy → KN2 Kim = Điện lan |
   | knight | metal | `shield_bash` (Khiên Chấn) = earth | Khiên Chấn Thổ → đòn Kim = Vỡ giáp |
   | mage | fire | `frost_ring` (Vòng Băng) = water; `aether_beam` = light (đã có) | Vòng Băng → Hỏa Cầu = Hơi nước |
   | ranger | wood | `multi_shot` (Loạn Tiễn) = fire | đòn Mộc → Loạn Tiễn Hỏa = Cháy lan |
   | barbarian | earth | `heavy_chop` (Trảm Nặng) = metal | đòn Thổ → Trảm Nặng Kim = Vỡ giáp |
   Kiểm tra skill có hành phụ (rogue `whirlwind` = skill_two, rogue dùng định nghĩa ở đầu file) thực sự truyền hành đó qua đường gây sát thương runtime; VFX hit dùng màu hành phụ.
3. UI: tab Kỹ năng (`prototype/ui/character_menu.gd`) và màn chọn nhân vật (`prototype/ui/character_select.gd`) hiện hành của từng kỹ năng bằng viên thuốc tên hành (dùng `Elements.display_name/color`), và một dòng gợi ý combo của class (vd "Combo: đòn thường Thủy → Lốc Xoáy Kim = Điện lan").
4. `tools/element_test.gd`: thêm case mỗi class tự kích được phản ứng của mình qua đường runtime (đòn thường rồi kỹ năng); alias đảo thứ tự đều kích đúng.

## B. C2 — Dữ liệu quái tách ra file + nhân bản biến thể (plan mục 5.2, 5.3, 5.6)
1. Tách `prototype/rpg/enemy_db.gd` DEFS + `prototype/rpg/enemy_skills.gd` DEFINITIONS sang `data/enemies/archetypes.json` và `data/enemies/skills.json`; `EnemyDB`/`EnemySkills` đọc json (giữ API cũ để code khác không vỡ). Mỗi archetype: `name`, `family`, `role`, `model`, `texture` (tuỳ chọn), `tint` (màu recolor, tuỳ chọn), `aura` (hành của hào quang VFX, tuỳ chọn), `scale`, `weapon` {model, hand, scale} (tuỳ chọn), `offhand` (tuỳ chọn), `element`, `base_hp`, `base_attack`, `base_exp`, `move_speed`, `skills` (id trong skills.json), `ai` (tham số hành vi).
2. Hệ biến thể ngoại hình (`prototype/vfx/enemy_look.gd` hoặc trong `prototype_enemy.gd`):
   - Shader recolor cho model KayKit: nhân màu `tint` + viền rim phát sáng màu hành (shader mới `prototype/shaders/enemy_recolor.gdshader`, KHÔNG `no_depth_test`). Duplicate material mỗi instance.
   - `scale` toàn thân (collision/hitbox, thanh máu, telegraph theo scale).
   - Gắn vũ khí/khiên KayKit lên xương tay (dùng cách gắn vũ khí đang có cho người chơi `KayKitCharacter.attach_weapon`).
   - Hào quang hành: VFX vòng/hạt nhẹ dưới chân + quanh thân theo `aura` (dùng `BinbunFX`/`KenneyFX`, giữ `LIGHT_SCALE`, nhẹ cho mobile — tối đa 1 hệ hạt/quái).
3. Vai trò AI mới dùng chung state machine hiện có (`prototype_enemy.gd`): `ranged_kite` (giữ khoảng cách, lùi khi bị áp sát), `charger` (lao tới), `support` (hồi máu/buff đồng minh gần, ưu tiên đứng sau), `summoner` (gọi quái nhỏ, giới hạn số lượng), `exploder` (chạy tới, telegraph rồi tự nổ), `tank` (đỡ đòn chính diện: giảm 60% sát thương từ phía trước). Mỗi vai trò có telegraph đỏ trước đòn như hiện tại.
4. Thêm archetype (mỗi loại khác nhau ít nhất 2 thứ: màu+hào quang / vũ khí / scale, và hành vi/kỹ năng riêng):
   - Xương: `bone_fire` (Xương Lửa, fire, recolor đỏ cam + aura fire), `bone_frost` (Xương Băng, water), `bone_storm` (Xương Sét, metal), `bone_crossbow` (Xương Nỏ, ranged_kite, Minion + nỏ KayKit), `bone_bomber` (Xương Nổ, exploder, fire, scale 0.8), `bone_giant` (Xương Khổng Lồ, elite, earth, Warrior scale 2.0, dậm đất), `bone_necromancer` (Pháp Sư Triệu Hồi, summoner, dark, Mage áo tím), `bone_swarm` (Lũ Xương Con, scale 0.6, HP thấp, xuất hiện theo bầy).
   - Người (model `assets/kaykit/adventurers/characters/*`, texture tối/recolor): `bandit_axe` (Sơn Tặc Rìu, Barbarian, combo 3 nhát), `bandit_archer` (Sơn Tặc Cung, Ranger, metal, ranged_kite), `bandit_knife` (Sơn Tặc Dao, Rogue_Hooded, dark, lao vòng ra sau người chơi), `cultist` (Giáo Đồ Ám, Mage, support, dark), `fallen_knight` (Hiệp Sĩ Sa Ngã, Knight giáp đen, tank, metal, elite).
   Tổng ≥ 18 archetype kể cả 4 loại cũ. Cân bằng chỉ số theo vai trò, không làm `combat_balance_test` vỡ.
5. Rải quái: cập nhật spawn trong `data/world/regions.json` (spawn zone hiện có ở làng/nghĩa địa) để có 2–3 trại trộn vai trò (vd 2 cận chiến + 1 đánh xa + 1 hỗ trợ). Hầm Hải Đăng: phòng 1 xương thường + Xương Nỏ, phòng 2 thêm Xương Nổ + Pháp Sư Triệu Hồi. Không tăng quá 12 quái hoạt động cùng lúc.
6. Tool review (KHÔNG chạy, Claude chạy): `tools/_review_bestiary.gd` — xếp mọi archetype thành hàng trong một scene sáng, mỗi con có nhãn tên + hành, chụp 2 ảnh (toàn cảnh + cận) vào thư mục đối số; và chụp cảnh 1 trại quái đang đánh người chơi.
7. Test mới `tools/enemy_archetype_test.gd` (headless): mọi archetype trong json load được model, áp recolor/scale/vũ khí không lỗi; mỗi vai trò AI chạy hành vi đặc trưng (kite giữ khoảng cách, exploder tự nổ có telegraph trước, summoner không vượt giới hạn, support hồi máu đồng minh, tank giảm sát thương chính diện); tổng quái hoạt động ≤ 12.

## Kiểm tra cuối (báo exit code từng test, không SCRIPT ERROR/Parse Error)
`prototype_smoke`, `element_test`, `enemy_archetype_test`, `enemy_skill_test`, `boss_phase_test`, `dungeon_flow_test`, `quest_chain_test`, `combat_balance_test`, `enemy_spread_test`, `enemy_progression_test`, `class_skill_test`, `class_runtime_skill_test`, `skill_vfx_test`, `world_map_test`, `profile_runtime_test`, `character_profile_test`, `prototype_entry_test`.
Cập nhật `docs/HANDOFF.md` mục "Codex đợt 2 — C2 + hành phụ". Kết quả cuối (tiếng Việt, ngắn) ghi vào file -o.
