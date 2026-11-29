# Kết quả Codex đợt 13

- **A — Bảng tên quái.** Mỗi quái có một bảng tên billboard dùng font CozyTheme, hiện tên và cấp. Quái thường dùng màu kem, elite màu vàng cam có ★, boss màu đỏ. Chữ mờ theo khoảng cách, giới hạn 18 m hoặc 24 m khi vừa bị nhắm hay đánh, và ẩn khi chết. Kiểm tra spawn ghi nhận tối đa 12 quái hoạt động.
- **B — Orc rìu và khiên.** Orc chém hai nhát có vệt bám lưỡi rìu, lao ngắn đập khiên gây choáng, đỡ đòn chính diện 2,5 giây và đập rìu xuống đất ba nhịp. Các động tác dùng clip KayKit đã retarget. Shader/VFX có telegraph hình quạt và đường, tia lửa kim loại, bụi, khiên sáng và vết nứt dưới đầu rìu. Đã đối chiếu 34 archetype và 44 cặp archetype–chiêu. Bảng chi tiết nằm trong `codex-progress-wave13.md`.
- **C1 — Quảng trường.** Gộp hai cụm đồ ăn vào một surface MultiMesh, tắt bóng đổ và rút tầm hiển thị batch prop nhỏ. Kiểm đếm hình học headless ở góc quảng trường giảm từ 51 xuống 50 surface. Từ mốc 154 draw call trước sửa, riêng việc gộp hai cụm cho ước tính khoảng **153 draw call** nếu các pass khác giữ nguyên. Mục tiêu **≤140** còn cần tối ưu hoặc xác nhận bằng số đo renderer.
- **C2 — Tên vật phẩm.** 70 recipe RPG dùng tên tiếng Việt theo bậc chất liệu. Đã đối chiếu với HEAD và xác nhận chỉ trường tên hiển thị thay đổi, toàn bộ ID và trường dữ liệu khác giữ nguyên.
- **C3 — R2.** Dải biển tây bắc được render bằng vật liệu nước toon của R2. Vật liệu cũ dùng màu sâu nơi ngoài địa hình thiếu đáy và sương R2 vẫn lấy tông tím từ làng. Đã thêm dải chuyển xanh ngọc vùng nông, giảm ảnh hưởng của refraction và đổi màu sương R2. Góc Hải Đăng nhìn bãi nông nằm trong `tools/_review_coast.gd` với tên `08_bai_nong_tay_bac`. Màu trong cảnh thực tế còn chờ review cửa sổ.

## Kiểm thử

`godot --headless --path . --import` trả exit 0. Tất cả 19 script bên dưới tồn tại trong `tools/` và trả exit 0 khi chạy headless với timeout 180 giây.

| Script trong `tools/` | Exit |
| --- | ---: |
| `prototype_smoke.gd` | 0 |
| `enemy_skill_variety_test.gd` | 0 |
| `enemy_skill_test.gd` | 0 |
| `enemy_archetype_test.gd` | 0 |
| `combat_balance_test.gd` | 0 |
| `skill_vfx_test.gd` | 0 |
| `boss_phase_test.gd` | 0 |
| `monster_asset_test.gd` | 0 |
| `world_stream_test.gd` | 0 |
| `world/coast_stream_test.gd` | 0 |
| `world/stream_escape_test.gd` | 0 |
| `village_npc_test.gd` | 0 |
| `weapon_forge_test.gd` | 0 |
| `treasure_loot_test.gd` | 0 |
| `food_cooking_test.gd` | 0 |
| `character_profile_test.gd` | 0 |
| `region_report.gd` | 0 |
| `enemy_nameplate_test.gd` | 0 |
| `enemy_weapon_skill_test.gd` | 0 |

Log test không có `Parse Error` hay `SCRIPT ERROR`. Một số test in cảnh báo RID/resource khi thoát và coast stream in hai dòng `material=null` từ renderer dummy.

Các script review cửa sổ `_review_enemy_skills.gd`, `_review_coast.gd` và `_review_village.gd` đã cập nhật. Việc xác nhận khung hình Orc, màu nước và số draw call thực tế dành cho lượt review có cửa sổ. Hai file probe tạm và phần thử gộp batch xuyên các góc làng đã được dọn khỏi cây làm việc. `git diff --check` đạt. Không có commit mới.
