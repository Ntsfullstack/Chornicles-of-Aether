Đã hoàn tất Wave 12, không commit.

- Tích hợp 70 RPG weapon model, tier 01–07, rarity, grip, loot theo vùng, nâng bậc, công cụ cuốc/xẻng.
- Thêm rương mở nắp tween/glow, xu, ngọc, nhẫn, chìa, cuộn giấy, loot save/load, key gate và marker kho báu.
- Thêm Food Mega Pack, buff hồi máu/mana/kháng, 7 công thức nấu, điểm hái/đào respawn và save, NPC/props food.
- Thêm `tools/treasure_loot_test.gd` và `tools/food_cooking_test.gd`.
- Các test headless chính đều đạt, gồm smoke, weapon forge, treasure, food, profile, quest, dungeon, map, audio và coast stream.
- Đã cập nhật `.plans/codex-result-wave12.md`, `.plans/codex-progress-wave12.md` và `docs/HANDOFF.md`.

Review cửa sổ chưa chạy theo quy tắc repo. Headless vẫn có cảnh báo môi trường macOS và `material=null` từ renderer dummy trong coast test, nhưng không có Parse Error hay SCRIPT ERROR.