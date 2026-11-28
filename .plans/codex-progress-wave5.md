# Codex đợt 5

- A. Gộp mesh tĩnh KayKit theo asset và surface trong từng phòng. Mỗi cửa sắt gom chín thanh vào một MultiMesh giữ nguyên animation và va chạm. Đuốc và rương vẫn có node riêng. Chỉ phòng hiện tại và phòng kề hiện cùng đèn của chúng. Tất cả đèn đuốc tắt bóng đổ. Sàn giữ vật liệu toon và bóng như cũ.
- B. Gợi ý trên HUD CozyTheme hiển thị hành cần dùng và thứ tự đuốc. Nhãn số nằm ngay trên mỗi đuốc. Lửa mang màu hành. Đánh sai reset cả ba đuốc và hiện “Sai thứ tự” hoặc “Sai hành”.
- C. Dither tường/cột trong ống camera → `occlusion_target`. Shader giữ lại một phần pixel ở tâm vùng mờ để thấy bố cục. Các đoạn tường phía nam quanh cửa cao 45% và giữ kích thước va chạm cũ.
- Sao lưu các file sửa trong `.plans/backup-before-codex-wave5/`.

## Ước lượng hiển thị

Đếm surface mesh KayKit và song cửa trong các phòng được bật. Số trước tái dựng từ số instance tương ứng nếu mỗi mảnh là một mesh riêng, dùng cùng tập phòng để so sánh riêng tác dụng của batching. Số sau tính một lần mỗi surface MultiMesh. Chưa tính frustum, lượt vẽ bóng, nhân vật, HUD và VFX. Draw call gốc 1920×1080 do Claude đo, số draw call thực tế sau sửa và hình ảnh còn chờ review bằng renderer.

| Cảnh | Draw call gốc | Surface trước → sau | Đèn bật |
|---|---:|---:|---:|
| 01_combat_small | 239 | 51 → 18 | 4 |
| 01a_gate_closed | 247 | 51 → 18 | 4 |
| 01b_gate_open | 255 | 42 → 17 | 4 |
| 02_corridor | 255 | 82 → 30 | 6 |
| 03_puzzle_before | 254 | 102 → 30 | 6 |
| 04_combat_large | 366 | 124 → 39 | 6 |
| 03b_puzzle_after | 334 | 87 → 31 | 6 |
| 05_reward | 268 | 134 → 48 | 12 |
| 06_boss | 208 | 105 → 39 | 10 |

Có 18 OmniLight trong hầm. `tools/_review_dungeon.gd` chọn phòng hiện tại và cập nhật `occlusion_target` khi chụp từng góc. Ảnh câu đố trước khi giải có gợi ý HUD.

## Kiểm tra cuối

Godot 4.7.2. Import exit 0. Toàn bộ test headless dưới đây không có `SCRIPT ERROR` hoặc `Parse Error`. Godot vẫn ghi thông báo chứng chỉ macOS, không lưu được thiết lập editor trong sandbox và thông báo tài nguyên khi thoát một số test. `dungeon_rooms_test` xác nhận phòng xa ẩn và hiện lại khi đi bộ qua các phòng, đèn theo vùng, gợi ý HUD, đuốc tắt sau khi đánh sai thứ tự, cửa mở sau chuỗi đúng, rương và save cũ.

| Test | Exit |
|---|---:|
| `prototype_smoke` | 0 |
| `dungeon_rooms_test` | 0 |
| `dungeon_flow_test` | 0 |
| `boss_phase_test` | 0 |
| `quest_chain_test` | 0 |
| `world/stream_escape_test` | 0 |
| `world/world_stream_test` | 0 |
| `world/region_report` | 0 |
| `world_map_test` | 0 |
| `element_test` | 0 |
| `enemy_archetype_test` | 0 |
| `enemy_skill_test` | 0 |
| `combat_balance_test` | 0 |
| `class_runtime_skill_test` | 0 |
| `skill_vfx_test` | 0 |
| `profile_runtime_test` | 0 |
| `character_profile_test` | 0 |
| `prototype_entry_test` | 0 |
