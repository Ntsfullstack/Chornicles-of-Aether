# Codex đợt 6

- Đã đọc yêu cầu gốc, phần cập nhật, lịch sử handoff và thiết kế quái.
- Đã sao lưu các file runtime, cấu hình và test dự kiến sửa vào `backup-before-codex-wave6/`.

- Wave 6 asset runtime hoàn tất. Archetype dùng scene `assets/characters/monsters/*.tscn`, MonsterKit hỗ trợ ghép mảnh, BoneProportions, toon/outline, texture mobile và animation aliases/retarget/procedural.
- Bổ sung quái R1 Quaternius (`forest_wolf`, `mist_fox`, `wild_bull`, `imp_ember`, `puglin`, `orc_chief`), slime 5 hành, `mist_wraith`, stag trung lập, spawn gating và đội hình hầm.
- Thêm `tools/monster_asset_test.gd` và `tools/_review_monsters.gd`. Asset test headless đạt exit 0. Không chạy review cửa sổ theo quy định.
- Import texture kit mới chỉ giới hạn 1024 + VRAM ở BaseColor/eye dùng runtime. Ảnh gốc không bị sửa. Export pack Android headless đạt exit 0.
