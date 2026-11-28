# Codex đợt 4

- A. Đã bỏ tường bờ suối, bake lại lòng suối và hai dốc nối mặt cầu. Nhân vật lội ở 60% tốc độ, có gợn nước, và được đưa về nền khô gần nhất khi mắc kẹt hoặc nạp save ở vị trí không hợp lệ. Test đạt 28 lượt leo, chậm nhất 2,30 giây. Kiểm tra 4.553 mẫu địa hình cách 1 m dọc suối và 0,5 m ngang hai bờ, góc lớn nhất 37,7° so với giới hạn 45°. Đi bộ qua cầu và đi hết đường mòn R1 đều đạt.
- B. Gộp thực vật theo cụm 2×2 chunk và loài, gộp đạo cụ lặp thành MultiMesh và các mô hình chung atlas trong trại thành một mesh. Giữ phân bố cây, rút ngắn tầm hiển thị của cỏ, hoa và bụi.
- C. Hầm Hải Đăng có sáu phòng. Lối vào nằm ở đầu phòng chiến đấu nhỏ, sau đó là hành lang, phòng câu đố, phòng chiến đấu lớn, phòng thưởng và đấu trường cũ của Vệ Binh Aether. Ba đuốc nhận hành gốc của lớp theo thứ tự 1 → 2 → 3. Rương trao Kiếm Cổ Ngữ (SSR) một lần. Save hầm cũ vào từ lối mới và giữ tiến độ nhiệm vụ.

## Ước lượng hiển thị R1

Hai lượt headless dùng cùng địa hình và scatter sau khi bake. Dò AABB trong frustum ở sáu góc của tool review, đếm surface và pass vật liệu bổ sung. Renderer headless báo 0 draw call. Mốc ≤150 draw call thực tế ở 1920×1080 còn chờ đo bằng `tools/_review_world.gd`.

| Góc | Ước lượng trước | Ước lượng sau |
|---|---:|---:|
| Cổng bắc | 112 | 53 |
| Đường mòn | 48 | 31 |
| Hố sao băng | 69 | 49 |
| Suối và cầu | 35 | 34 |
| Trại sơn tặc | 55 | 33 |
| Đồi Vọng Lam | 50 | 33 |

Số đo cửa sổ trước Wave 4 là 199 draw call ở cổng bắc và 183 ở trại sơn tặc.

## Kiểm tra cuối

Godot 4.7.2 headless. Import exit 0. 18 test exit 0, không có `SCRIPT ERROR` hay `Parse Error`. Godot còn ghi cảnh báo chứng chỉ macOS, không lưu được thiết lập editor trong sandbox và cảnh báo giải phóng tài nguyên khi thoát một số test.

| Test | Exit |
|---|---:|
| `prototype_smoke` | 0 |
| `stream_escape_test` | 0 |
| `world_stream_test` | 0 |
| `region_report` | 0 |
| `dungeon_rooms_test` | 0 |
| `dungeon_flow_test` | 0 |
| `boss_phase_test` | 0 |
| `quest_chain_test` | 0 |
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
