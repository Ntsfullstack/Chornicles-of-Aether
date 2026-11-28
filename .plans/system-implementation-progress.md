# Tiến độ triển khai hệ thống

- U0.1 hoàn tất: thêm `prototype/rpg/character_db.gd` với 5 profile Rogue, Knight, Mage, Ranger, Barbarian.
- U0.1 hoàn tất: mỗi profile có model, texture, vũ khí, accent, chỉ số nền và danh sách skill riêng.
- U0.1 hoàn tất: `CharacterStats` có `character_id`, configure profile và lưu/tải tương thích save cũ.
- Test `tools/character_profile_test.gd` đạt cho cả 5 class và round-trip save Mage.
- `tools/prototype_smoke.gd` đạt: `all_inside=true`, `[action_overlap] none`, `[action_arc] ok`, không có `SCRIPT ERROR`.
- U0.2 hoàn tất: thêm `prototype/rpg/enemy_db.gd` với rank Normal/Veteran/Elite/Champion/Boss và registry archetype.
- U0.2 hoàn tất: EXP cần cho level tăng theo đường cong mới, EXP quái giảm theo chênh lệch cấp, rank có multiplier riêng.
- Test `tools/enemy_progression_test.gd` đạt: curve 144/222/324/450, EXP quái cấp thấp giảm còn 8, Elite tăng lên 140.
- Smoke test sau U0.2 tiếp tục đạt.

Bước tiếp theo: màn hình chọn nhân vật và khởi tạo model/vũ khí theo profile.

- U0.3 hoàn tất: thêm `prototype/ui/character_select.gd` với 5 thẻ class, preview model 3D, vai trò, độ khó, skill list và nút bắt đầu.
- U0.3 hoàn tất: player prototype đọc model profile Rogue từ CharacterDB, sẵn sàng nối selected profile vào flow khởi tạo.
- Test `tools/character_select_test.gd` đạt: 5 card, chọn Mage và đổi sang Barbarian.
- Smoke test sau U0.3 tiếp tục đạt.

Bước tiếp theo: nối selected profile vào flow tạo game và bắt đầu skill tree class-specific.

- U0.4 hoàn tất: SkillDB có skill set riêng cho Knight, Mage, Ranger và Barbarian. CharacterStats giữ API cũ và đọc skill theo class.
- U0.4 hoàn tất: tab Kỹ năng hiển thị skill class theo ba nhánh `MỞ ĐẦU`, `LỐI CHƠI`, `TỐI THƯỢNG`.
- Test `tools/class_skill_test.gd` đạt cho 5 class.
- U0.5 hoàn tất: thêm `prototype/world_map.gd`, nút Bản đồ, fog region, marker player/quest/NPC/forge/enemy.
- U0.5 hoàn tất: quest tracker chuyển sang trái và có nút expand/collapse.
- Test `tools/world_map_test.gd` đạt, smoke test tiếp tục đạt.
- U0.6 hoàn tất: selected profile đi vào runtime qua Router params, model và starter weapon đổi theo class.
- Test `tools/profile_runtime_test.gd` đạt với Mage và `class_staff`.
- Smoke test cuối đạt `all_inside=true`, `[action_overlap] none`, `[action_arc] ok`, không có `SCRIPT ERROR`.
- U0.7 hoàn tất: player button skill dùng `active_skill_ids` theo class, không còn hardcode skill Rogue.
- U0.7 hoàn tất: cooldown, Mana và cast validation đọc dữ liệu theo `character_id`.
- Test `tools/class_runtime_skill_test.gd` đạt với Mage: `fire_bolt`, `frost_ring`, `lighthouse_fall` và cast validation.
- Smoke test sau U0.7 đạt.
- U0.8 hoàn tất: class skill VFX dispatch theo skill ID cho fire bolt, frost ring, shield bash, charged shot, traps và barbarian slam.
- Test runtime Mage tiếp tục đạt, không còn lỗi tra cooldown/Mana class skill.
- Smoke test sau U0.8 đạt.
- U0.9 hoàn tất: ba skeleton prototype hiện lấy archetype, HP, attack và EXP từ `EnemyDB` thay vì mảng hardcode trong main.
- Combat balance và enemy spread test chạy đạt sau khi đổi registry.
- U0.10 hoàn tất: profile mới tự mở CharacterSelect khi SaveSystem có save trống, xác nhận class reload scene với Router params.
- U0.10 hoàn tất: class skill VFX, starter weapon và model runtime đã nối end-to-end.
- Full headless suite cuối đạt: facing, combat balance, enemy spread, character profile, enemy progression, class skill, character select, world map, profile runtime, class runtime và prototype smoke.
- S1.1 hoàn tất: cổng dungeon có điều kiện quest reward, dựng arena dungeon, boss rank Boss và phần thưởng sau khi hạ boss.
- Boss dùng asset Skeleton Warrior scale lớn, blade, health bar riêng, EXP/vàng và state `dungeon_cleared` lưu trong quest save.
- Test `tools/dungeon_flow_test.gd` đạt: vào dungeon, spawn đúng 1 boss, hạ boss chuyển `dungeon_cleared=true`.
- Smoke test sau S1.1 đạt.
- S1.2 hoàn tất: boss có 3 phase theo ngưỡng HP, tăng attack/reaction speed và phát VFX/HUD khi chuyển phase.
- Test `tools/boss_phase_test.gd` đạt: phase 1 → 2 → 3, attack damage tăng đúng.
- Smoke test sau S1.2 đạt.
- S1.3 hoàn tất: dungeon có hai phòng encounter trước phòng boss. Dungeon guard dùng rank/HP/EXP riêng và không cộng vào quest nghĩa địa.
- Test `tools/dungeon_flow_test.gd` đạt: room 1 → room 2 → room boss → clear dungeon.
- Smoke test sau S1.3 đạt.
- Entry UI redesign: splash chuyển sang bầu trời Aether chạng vạng với sao, mặt trăng, mảnh sao rơi, silhouette rừng và glass panel có hierarchy rõ hơn.
- Test `tools/prototype_entry_test.gd` tiếp tục đạt, không còn lỗi polygon backdrop.
- Entry flow hoàn tất: `prototype/prototype_entry.tscn` hiện là main scene, gồm splash, onboarding story 3 bước, character select và mới khởi tạo gameplay.
- Save mới đi qua onboarding; save cũ hiển thị nút tiếp tục và giữ class đã chọn.
- Test `tools/prototype_entry_test.gd` đạt: onboarding đến đúng character select.
- Smoke test prototype tiếp tục đạt.
