Đã hoàn tất A trước B.

- A: alias phản ứng hai chiều, hành phụ cho 5 class, UI viên thuốc hành + combo, test runtime.
- B: tách dữ liệu thành `data/enemies/archetypes.json` và `skills.json`, 20 archetype, recolor/scale/vũ khí/hào quang, 6 vai trò AI, spawn trại và giới hạn 12 quái.
- Thêm `tools/enemy_archetype_test.gd`, `tools/_review_bestiary.gd`.
- Cập nhật [docs/HANDOFF.md](/Users/apple/fantasty/docs/HANDOFF.md:121), báo cáo tại [.plans/codex-result-wave2.md](/Users/apple/fantasty/.plans/codex-result-wave2.md).
- Toàn bộ 17 test headless exit 0, không có `SCRIPT ERROR` hoặc `Parse Error`.
- Đã sao lưu tại [.plans/backup-before-codex-wave2](/Users/apple/fantasty/.plans/backup-before-codex-wave2). Tool chụp bestiary được kiểm tra cú pháp, chưa chạy chụp ảnh vì task giao Claude chạy bằng cửa sổ Godot.