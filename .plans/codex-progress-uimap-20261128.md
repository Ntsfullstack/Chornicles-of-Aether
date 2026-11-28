# Tiến độ Codex UI bản đồ + trang bị 2026-11-28

- Đã đọc `.plans/codex-task-ui-map-20261128.md` và kiểm tra trạng thái hiện tại.
- Đã sao lưu các file sẽ sửa vào `.plans/backup-before-codex-uimap-20261128/`.
- Thứ tự thực hiện: A (đóng bản đồ), C (ô trang bị), B (bản đồ thế giới).

## A
- Nút Đóng dùng CozyTheme, nhận thao tác cảm ứng. ESC bắt bằng hành động `ui_cancel`, chạm nền đóng và màn chơi sở hữu việc giải phóng UI.

## C
- Chuyển sang khay giấy với dải màu độ hiếm, cấp nâng và nút Tháo trong chi tiết. Hai cột đối xứng, phần chỉ số cuộn độc lập để giữ lề ở màn ngang thấp.

## B
- Dùng cùng khung tọa độ X/Z cho ảnh, nền dự phòng, fog và marker. Ảnh thật để tool có cửa sổ tạo theo yêu cầu. Không dùng ảnh sơ đồ tạm làm ảnh render.

## Kiểm tra
- `godot --headless --path . --import`: exit 0, đăng ký đủ `CharacterMenu`, `PrototypeMinimap`, `PrototypeWorldMap`.
- `prototype_smoke.gd`: exit 0.
- `world_map_test.gd`: exit 0, kiểm tra nút, ESC, chạm nền, marker, fog mask save/load.
- `character_profile_test.gd`: exit 0.
- `profile_runtime_test.gd`: exit 0.
- `quest_chain_test.gd`: exit 0.
- `dungeon_flow_test.gd`: exit 0.
- `tools/render_world_map.gd` và các script UI/map: check-only exit 0.
- Không chạy test cần cửa sổ theo quy định. Renderer ảnh nền chỉ viết tool, chưa chạy trong headless.

## Tinh chỉnh sau kiểm tra
- Minimap được chuyển sang dùng `MapArea` và shader/marker chung với bản đồ lớn.
- Runtime world đăng ký landmark thật từ NPC, cổng hầm và objective quest, đồng bộ mask làng/hầm vào `map_exploration` trong save.
- Ô trang bị đã dùng icon kiếm/giáp/nhẫn/bùa cho trạng thái trống, ruy-băng loại ô, dải rarity và panel chỉ số cuộn dọc độc lập.
- Đã sửa `world_map_test.gd` để mở từ nút HUD thật, giả lập ESC/chạm nền và kiểm tra save mask.
- Kiểm tra lại sau tinh chỉnh: toàn bộ 6 test headless bắt buộc đều exit 0. Smoke, world map, character profile, profile runtime, quest chain và dungeon flow không có SCRIPT ERROR/Parse Error.
- Ảnh `assets/ui/map/village_map_base.png` và `dungeon_map_base.png` hiện có để tránh nền trống; chưa chạy tool chụp cửa sổ theo quy định, nên cần chạy tool đó trong phiên review hình ảnh để thay ảnh fallback bằng render scene thật.
