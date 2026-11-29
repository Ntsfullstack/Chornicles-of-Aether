Đã hoàn thành wave8 và các mục “Thêm”.

- Dựng R2 `r2_coast` 160×120 m với 20 chunk, heightmap/splat/scatter, streamer, biển toon, collider bờ, 4 khu phe, cảng, Hải Đăng, 8 NPC, rương, shrine và quái biển.
- Nối cổng Đông, mở vùng sau boss chương 1, `ch2_opening` tới Hải Đăng/người gác, thêm 2 nhiệm vụ phụ, map/minimap/fog/audio/save.
- Tối ưu làng bằng culling prop/NPC, giảm cỏ, tắt bóng prop nhỏ và sửa góc review chuồng ngựa.
- Thêm `tools/world/coast_stream_test.gd`, `tools/_review_coast.gd`, generator/baker R2 và scene riêng cho quái biển.
- Đã chạy đạt 0: `prototype_smoke`, `coast_stream_test`, `world_stream_test`, `stream_escape_test`, `region_report`, `quest_chain_test`, `world_map_test`, `monster_asset_test`, `audio_test`, `dungeon_flow_test`, `prototype_entry_test`.
- Cập nhật `.plans/codex-result-wave8.md`, `.plans/codex-progress-wave8.md`, `docs/HANDOFF.md`.
- Không commit. Không ghi đè asset gốc.

Các thay đổi chính nằm ở `prototype/prototype_main.gd`, `prototype/world/regions/r2_coast_builder.gd`, `data/world/regions.json`, `data/quests.json` và `world/regions/r2_coast/`.

Review FPS/draw call thực tế vẫn cần chạy bằng Godot có cửa sổ qua `tools/_review_coast.gd` và `tools/_review_village.gd`.