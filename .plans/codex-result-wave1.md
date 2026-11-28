Đã hoàn tất T0 + C1 theo task.

- T0: tách POI/vùng vào `data/world/regions.json`, thêm `WorldData`, builder làng/hầm, quest target POI, bounds player, map/minimap dùng dữ liệu chung.
- C1: thêm `data/elements.json`, hệ số 8×8, dấu, 7 phản ứng, khiên nguyên tố, hành class/skill/quái, combat text, VFX và HUD hành.
- Giữ nguyên các sửa Claude trong world map, dungeon, boss frame, VFX và boss phase test.
- `prototype_main.gd` giảm từ 2146 xuống 1651 dòng.
- Đã cập nhật `.plans/codex-progress-wave1.md`, `.plans/codex-result-wave1.md` và `docs/HANDOFF.md`.
- 14 test headless đều exit 0, không có Parse Error/SCRIPT ERROR. Godot vẫn in cảnh báo chứng chỉ macOS và RID leak khi thoát headless.