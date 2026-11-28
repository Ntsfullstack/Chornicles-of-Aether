Đã hoàn thành task theo thứ tự A → C → B.

- A: nút Đóng thật, vùng chạm 88px+, ESC không cần focus, chạm nền để đóng.
- C: ô trang bị dạng khay gỗ/giấy, rarity mảnh + glow, huy hiệu cấp, icon ô trống, popup chi tiết và nút Tháo.
- B: bản đồ và minimap dùng chung dữ liệu, marker theo NPC/quest/cổng/quái/người chơi, fog mask lưu save, kéo/zoom/căn giữa, shader giấy da, fallback địa hình và tool render top-down.
- Đã cập nhật `.plans/codex-progress-uimap-20261128.md`, `.plans/codex-result-uimap-20261128.md`, `docs/HANDOFF.md`.
- Đã sao lưu trước sửa tại `.plans/backup-before-codex-uimap-20261128/`.

Kiểm tra đều exit 0:

`prototype_smoke`, `world_map_test`, `character_profile_test`, `profile_runtime_test`, `quest_chain_test`, `dungeon_flow_test`, `godot --headless --import`.

Tool `tools/render_world_map.gd` đã viết nhưng chưa chạy bằng cửa sổ theo quy định môi trường. PNG hiện tại là fallback để bản đồ luôn có nền.