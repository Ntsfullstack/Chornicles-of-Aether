# Codex task — Đợt 1: T0 tách thế giới + C1 hệ thuộc tính

Plan gốc: `docs/PLAN_WORLD_MAP.md` (đọc mục 2, 4, 8, 9). Làm **T0** rồi **C1**. Các quyết định "cần chốt" ở mục 11 dùng phương án đề xuất: Ngũ Hành + Quang/Ám, hành class theo bảng mục 4.5, R1 160×160 (chưa làm ở đợt này).

## Quy tắc bắt buộc
- Godot 4.7.2. GDScript typed; KHÔNG dùng `:=` với giá trị Variant (Dictionary.get, Array phần tử…) — ghi kiểu rõ.
- KHÔNG trộn tab/space trong một file. File dùng SPACE: `prototype/prototype_main.gd`, `prototype/prototype_player.gd`, `prototype/prototype_enemy.gd`, `prototype/world_map.gd`, `prototype/ui/*.gd`, `prototype/vfx/*`. File dùng TAB: `ui/theme/cozy_theme.gd`, `prototype/rpg/character_db.gd`, `prototype/rpg/skill_db.gd`, `tools/*` (kiểm tra từng file trước khi sửa). File mới: dùng 4 space.
- Thêm class_name mới → chạy `godot --headless --path . --import`.
- KHÔNG chạy Godot có cửa sổ (kẹt trên macOS). Test headless luôn có timeout: `perl -e 'alarm 300; exec @ARGV' godot --headless --path . --script res://tools/<test>.gd`.
- Các test cần cửa sổ, KHÔNG chạy: graveyard_test, character_menu_test, shop_forge_save_test, reward_click_test. kaykit_anim_test, hexagon_fit_test là tool cần đối số — bỏ qua.
- Sao lưu mọi file sẽ sửa vào `.plans/backup-before-codex-wave1/` trước khi sửa.
- Ghi tiến độ sau mỗi bước vào `.plans/codex-progress-wave1.md`. Không hỏi lại, tự quyết hợp lý và ghi chú lý do.
- Save cũ phải tải được (tương thích ngược).

## T0 — Tách thế giới khỏi `prototype_main.gd` (giữ nguyên hành vi)
1. Tạo `data/world/regions.json` với vùng `r0_village` (bounds hiện tại Rect2(-27,-27,54,54)) và `dungeon_lighthouse` (quanh `DUNGEON_ORIGIN`). Liệt kê POI thật đang có trong code: NPC (Eira, thương nhân, thợ rèn… — lấy từ `_spawn_npc`), cổng dungeon/portal, nghĩa địa, điểm hồi sinh, các vị trí quest target, spawn zone quái hiện tại. Mỗi POI: `id`, `type`, `pos` [x,y,z], `name`, `unlock_flag` (nếu có).
2. Thêm `prototype/world/world_data.gd` (`class_name WorldData`): đọc json, `poi(id) -> Dictionary`, `poi_position(id) -> Vector3`, `pois_of_type(region, type)`, `region_bounds(id) -> Rect2`.
3. `data/quests.json`: objective `reach`/`talk`/`clear_dungeon`… trỏ tới POI bằng `target` = POI id; `QuestManager` (`prototype/rpg/quest_manager.gd`) và `_quest_target()` trong prototype_main dùng WorldData để ra toạ độ. Giữ fallback cho quest chưa có target.
4. Chuyển phần dựng làng + nghĩa địa (`_build_world`, `_build_village`, `_build_graveyard` và helper liên quan) sang `prototype/world/regions/r0_village_builder.gd` (Node3D, `build(host)`), prototype_main chỉ gọi builder. Tương tự `_build_dungeon_arena` + helper → `prototype/world/regions/dungeon_lighthouse_builder.gd`. Giữ nguyên vị trí, ánh sáng, collision. (Chưa cần chuyển thành .tscn dựng tay — builder là bước trung gian; ghi chú trong HANDOFF.)
5. `player.move_bounds` lấy từ `WorldData.region_bounds`.
6. Bản đồ (`prototype/world_map.gd`, có thể đã được lượt UI trước viết lại) và minimap đọc marker NPC/cửa hàng/lò rèn/dungeon/địa danh từ WorldData thay vì hằng số.
7. Mục tiêu: `prototype_main.gd` giảm ≥ 400 dòng; mọi test headless pass như trước.

## C1 — Hệ thuộc tính (mục 4 của plan)
1. `data/elements.json`: danh sách hành `none, metal(Kim), wood(Mộc), water(Thủy), fire(Hỏa), earth(Thổ), light(Quang), dark(Ám)`; tên tiếng Việt, màu, icon glyph; bảng khắc (Kim>Mộc>Thổ>Thủy>Hỏa>Kim; Quang<->Ám hai chiều), hệ số: khắc 1.5, bị khắc 0.6, cùng hành 0.8, còn lại 1.0; dấu (mark) mỗi hành + thời lượng 6s + tham số; 7 phản ứng mục 4.3 với tham số. Mọi con số nằm trong json.
2. `prototype/rpg/elements.gd` (`class_name Elements`): `multiplier(attacker_el, defender_el) -> float`, `apply_hit(target, element, damage, source) -> Dictionary` (trả về `{damage, mult, relation, reaction}`), quản lý dấu trên mục tiêu (component/Dictionary trên enemy và player), xử lý phản ứng: Điện lan (lan sang quái Ướt bán kính 4m), Cháy lan, Hơi nước (mù 2s → đòn quái trượt), Bùn lầy (vùng chậm 40%), Vỡ giáp (×2 một lần, phá Giáp đá), Sinh trưởng (người chơi hồi máu nhỏ), Tịnh hoá.
   Trạng thái riêng: Bỏng DoT, Ướt chậm 15%, Tích điện 3 lần → choáng 1s, Rễ quấn đứng yên 1.5s (elite/boss miễn), Giáp đá, Soi sáng +10% sát thương nhận, Ăn mòn giảm giáp.
3. Người chơi: `CharacterDB` thêm `"element"` theo bảng mục 4.5 (rogue water, knight metal, mage fire, ranger wood, barbarian earth); kỹ năng mang hành class, riêng KN2 "Tia Aether" của mage là light (`skill_db.gd` thêm `element` cho skill, mặc định theo class). Đòn thường mang hành class (sau này ngọc khảm đổi — chưa làm, nhưng để chỗ `weapon_element` override trong CharacterStats).
4. Quái: `EnemySkills`/archetype thêm `element` (bone_grunt none, bone_guard earth, bone_rogue dark, bone_mage dark; boss Vệ Binh Aether: light ở phase 1, đổi dark ở phase 3 — ghi chú). Sát thương quái lên người chơi cũng qua `Elements` (người chơi có hành class để chịu hệ số).
5. Khiên nguyên tố (mục 4.4): enemy có `element_shield` {element, hp}; chỉ hành khắc chế gây 100% lên khiên, hành khác 20%; vỡ khiên → choáng 3s + nhận thêm 25% sát thương trong lúc choáng. Bật khiên cho boss hiện tại ở phase 2 (khiên Kim → Hỏa khắc… lưu ý Hỏa khắc Kim) và cho guard triệu hồi ngẫu nhiên.
6. Hiển thị:
   - Combat text: khắc chế → chữ "KHẮC CHẾ!" + số to màu vàng; bị kháng → số xám "Kháng"; phản ứng → tên phản ứng màu hành (vd "ĐIỆN LAN").
   - Thanh máu quái + boss frame: icon hành (chấm màu + glyph) bên trái; khiên = viền màu hành + thanh khiên mỏng phía trên.
   - Dấu đang có trên quái: icon nhỏ trên thanh máu.
   - VFX hit theo hành dùng `SkillVFX`/`BinbunFX`/`KenneyFX` có sẵn (fire→fire/explosion, metal→zap, water→Kenney tô lam + shatter, wood→Kenney lá/xanh lục, earth→explosion_ground nhỏ màu đất, light→flash vàng, dark→evil_*). Phản ứng có VFX riêng rõ ràng nhưng không lóa (giữ LIGHT_SCALE).
   - Màn chọn nhân vật (`prototype/ui/character_select.gd`) và tab Kỹ năng: hiện hành của class/skill.
7. Test mới `tools/element_test.gd` (headless): bảng hệ số đủ 8×8 đúng json; mỗi phản ứng kích hoạt đúng điều kiện và hiệu ứng (vd Thủy rồi Kim → quái Ướt gần đó cũng mất máu); khiên chỉ vỡ nhanh bằng hành khắc; tích điện 3 lần choáng; elite miễn rễ quấn; save/load không lỗi. Mở rộng `combat_balance_test` nếu cần để không vỡ cân bằng (thời gian hạ quái thường bằng đòn trung tính không đổi quá ±10%).

## Kiểm tra cuối (báo exit code từng test, không có SCRIPT ERROR/Parse Error)
`prototype_smoke`, `element_test`, `quest_chain_test`, `dungeon_flow_test`, `boss_phase_test`, `enemy_skill_test`, `skill_vfx_test`, `class_runtime_skill_test`, `profile_runtime_test`, `world_map_test`, `combat_balance_test`, `class_skill_test`, `prototype_entry_test`, `character_profile_test`.
Cập nhật `docs/HANDOFF.md` mục "Codex đợt 1 — T0 + C1". Kết quả cuối (tiếng Việt, ngắn) ghi vào file -o.
