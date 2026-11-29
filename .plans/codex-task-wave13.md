# Codex task — Đợt 13: bảng tên quái, chiêu Orc rìu+khiên, 3 lỗi tồn đọng

Repo git `main`, KHÔNG commit. Đọc mục cuối `docs/HANDOFF.md` (đợt 11–12). Sao lưu file sửa vào `.plans/backup-before-codex-wave13/`, tiến độ `.plans/codex-progress-wave13.md`.

## A. Tên trên đầu quái (người dùng: "sao các quái không có tên trên đầu")
- Mỗi quái (`prototype/prototype_enemy.gd`) có bảng tên Label3D billboard phía trên thanh máu (hoặc gộp chung với thanh máu nếu đã có): `name` từ `data/enemies/archetypes.json` + "Lv N".
- Màu theo rank: thường = trắng/kem, elite = vàng cam + biểu tượng ★, boss = đỏ (boss đã có thanh máu lớn trên HUD thì vẫn hiện tên trên đầu). Viền chữ tối (outline) để đọc được trên nền sáng/biển; font hệ thống `CozyTheme` nếu có font chữ Việt.
- Chỉ hiện khi trong ~18 m hoặc đang bị nhắm/đánh; mờ dần theo khoảng cách; ẩn khi chết. `no_depth_test` hợp lý để không bị cây che hoàn toàn nhưng không xuyên qua núi xa (giới hạn khoảng cách là đủ). `fixed_size` hoặc pixel_size để chữ không quá to trên mobile.
- Hiệu năng: ≤ 12 quái hoạt động → 12 Label3D, không thêm draw call quá ngân sách 150 (kiểm tra `_review_village`/`_review_coast`).
- Test: mở rộng một test sẵn có hoặc thêm `tools/enemy_nameplate_test.gd`: spawn mỗi rank, kiểm tra label có text đúng, ẩn khi xa / khi chết.

## B. Orc cầm rìu + khiên nhưng chiêu không liên quan
`orc_chief` (asset `assets/characters/monsters/orc_chief.tscn`: Orc_Male.glb + axe_1handed + shield_round_barbarian) chỉ có `orc_triple_slam` (vòng sóng đập đất 3 lần, anim "Orc_Slam" — kiểm tra anim này có thật không, nếu không thì đang fallback).
Làm bộ chiêu khớp vũ khí (data/enemies/skills.json + `prototype/rpg/enemy_skills.gd` + `prototype/vfx/skill_vfx.gd` recipe + `monster_animations.gd`):
1. `orc_axe_cleave` — chém rìu hình quạt phía trước 2 nhát (telegraph cone), vệt chém (slash trail BinbunFX) theo cung rìu, anim Melee_1H_Attack_Chop/Slice.
2. `orc_shield_bash` — lao ngắn + đập khiên (telegraph line), choáng ngắn, hiệu ứng va chạm kim loại/bụi; anim Block/shield bash (KayKit có `Melee_Block_Attack` hoặc tương tự — dùng anim thật có trong thư viện).
3. `orc_war_cry` / tư thế đỡ — giơ khiên đỡ (giảm sát thương phía trước mạnh hơn trong 2–3 s, có VFX khiên sáng) hoặc gầm tăng giận; chọn 1, ưu tiên đỡ khiên.
4. Giữ `orc_triple_slam` nhưng đổi thành đập RÌU xuống đất (anim chop xuống, nứt đất ở vị trí rìu), không phải đập tay không.
- Rà soát TẤT CẢ archetype: chiêu phải khớp vũ khí/prop đang cầm trong .tscn (vd bandit_captain rìu+khiên, fallen_knight kiếm 2 tay+khiên gai, bandit_knife dao, bone_guard khiên…). Ghi bảng đối chiếu (archetype → vũ khí → chiêu) vào progress; sửa chỗ lệch rõ ràng. Không để hai archetype khác nhau dùng cùng chiêu y hệt (đã có `enemy_skill_variety_test` — giữ pass, thêm kiểm tra "chiêu khớp loại vũ khí" nếu làm được bằng dữ liệu: thêm trường `weapon_kind` cho archetype + `requires_weapon` cho skill).
- Cập nhật `tools/_review_enemy_skills.gd` để có khung hình orc từng chiêu (KHÔNG chạy, Claude chạy).

## C. 3 lỗi tồn đọng
1. **Draw call quảng trường làng = 154 > 150** (góc plaza của `tools/_review_village.gd`, do đồ ăn bày chợ đợt 12): gộp đồ ăn/đồ chợ thành MultiMesh hoặc gộp mesh tĩnh, tắt bóng đổ prop nhỏ, visibility_range; mục tiêu ≤ 140. Ghi số đo dự kiến (Claude sẽ đo cửa sổ).
2. **Tên công cụ kỳ cục** ("Cuốc mỏ hiệp sĩ", "… hiệp sĩ"): đặt tên cuốc/xẻng theo bậc chất liệu (vd "Cuốc gỗ", "Cuốc đồng", "Cuốc sắt", "Cuốc bạc", "Cuốc vàng", "Cuốc tinh thể", "Cuốc Aether"; tương tự xẻng). Rà lại tên toàn bộ vũ khí RPG 7 bậc trong `item_db`/`weapon_loot` cho tự nhiên tiếng Việt, không lặp hậu tố vô nghĩa. Save cũ vẫn load được (giữ id, chỉ đổi tên hiển thị).
3. **Vùng nước nông tím sẫm phía tây bắc R2** (nhìn từ Hải Đăng về phía rìa rừng/R1): xác định nguồn (mặt nước toon ở độ sâu nông / splat đất / mesh nước R1 tràn sang / mép biển `r2_coast_builder.gd`), sửa để chuyển màu cát→nước nông xanh ngọc tự nhiên như phần còn lại của bờ biển, không còn mảng tím sẫm. Cập nhật `tools/_review_coast.gd` thêm góc nhìn đó nếu chưa có.

## Quy tắc
typed, không `:=` với Variant, KHÔNG trộn tab/space (file TAB: cozy_theme, character_db, skill_db, kaykit_character, enemy_db, audio_manager; còn lại SPACE), chạy `godot --headless --path . --import` sau khi thêm class_name, test headless có timeout (`perl -e 'alarm 180; exec @ARGV' godot --headless ...`), KHÔNG chạy Godot cửa sổ, không hỏi lại, KHÔNG ghi đè asset gốc. LƯU Ý: Godot exit 0 cả khi đường dẫn script không tồn tại — kiểm tra file tồn tại trước khi báo pass.
Kiểm tra cuối (đường dẫn thật trong `tools/`): prototype_smoke, enemy_skill_variety_test, enemy_skill_test, enemy_archetype_test, combat_balance_test, skill_vfx_test, boss_phase_test, monster_asset_test, world_stream_test, coast_stream_test, stream_escape_test, village_npc_test, weapon_forge_test, treasure_loot_test, food_cooking_test, character_profile_test, region_report + test mới. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 13". Kết quả cuối ghi file -o.
