# Codex task — Đợt 5: tối ưu Hầm Hải Đăng + gợi ý câu đố + tường che nhân vật

Đọc mục cuối `docs/HANDOFF.md` ("Review + sửa Claude — Codex đợt 4"). Repo git nhánh `main`; KHÔNG commit (Claude review rồi commit).

## Quy tắc bắt buộc (như các đợt trước)
- Godot 4.7.2, GDScript typed, KHÔNG `:=` với Variant. KHÔNG trộn tab/space trong một file (kiểm tra trước khi sửa; file mới 4 space).
- Thêm class_name → `godot --headless --path . --import`.
- KHÔNG chạy Godot có cửa sổ. Test headless có timeout `perl -e 'alarm 300; exec @ARGV' godot --headless ...`. Không chạy: graveyard_test, character_menu_test, shop_forge_save_test, reward_click_test, kaykit_anim_test, hexagon_fit_test, mọi tool `_review_*`/`_probe_*`.
- Sao lưu file sẽ sửa vào `.plans/backup-before-codex-wave5/`. Tiến độ `.plans/codex-progress-wave5.md`. Không hỏi lại. Save cũ phải tải được.
- Nếu thấy file thay đổi ngoài phạm vi trong lúc làm: đó là Claude — giữ nguyên và làm tiếp, KHÔNG dừng lại hỏi.

## A. Draw call trong Hầm Hải Đăng (ngân sách ≤ 150, plan mục 8.8)
Claude đo bằng `tools/_review_dungeon.gd` (1920×1080): 01_combat_small 239, 01a 247, 01b 255, 02_corridor 255, 03_puzzle 254, 04_combat_large 366, 03b 334, 05_reward 268, 06_boss 208 — mỗi mảnh KayKit Dungeon (sàn, tường, cột, đuốc, banner, đá vụn…) là một node riêng, kèm outline pass.
Yêu cầu: ≤ 150 ở mọi phòng mà không đổi bố cục/hình ảnh rõ rệt.
- Gộp các mảnh tĩnh lặp lại thành MultiMesh theo (asset, surface) cho toàn hầm hoặc theo phòng (tham khảo `_piece_multimesh` trong `prototype/world/regions/r1_forest_builder.gd` và cách gộp prop R1 của đợt 4). Vật liệu toon/outline giữ như cũ (outline có thể bỏ cho mảnh nhỏ/xa như đá vụn, viền tường).
- Phòng không chứa người chơi và không kề phòng hiện tại: ẩn (visible=false) hoặc dùng `visibility_range`; cửa/song sắt/rương/đuốc động giữ là node riêng.
- Đèn: đếm OmniLight trong hầm; giới hạn số đèn bật cùng lúc (chỉ phòng hiện tại + kề), tắt bóng đổ đèn đuốc.
- Ghi số trước/sau (ước lượng số surface/instance hiển thị) vào tiến độ; Claude sẽ đo lại bằng `_review_dungeon`.

## B. Gợi ý câu đố bị nhãn số đè
Ảnh `03_puzzle_before`: dòng "Dùng đòn Thủy vào đuốc 1 …" (Label3D trên cửa) bị nhãn số "3" của đuốc đè, chữ gợi ý cắt ngang. Sửa:
- Gợi ý câu đố hiển thị rõ: tấm bia/biển gỗ (KayKit) cạnh cửa với Label3D không bị che, hoặc dòng gợi ý trên HUD khi người chơi vào phòng câu đố (kiểu cozy, `CozyTheme`), kèm thứ tự đuốc và hành cần dùng (viên thuốc hành `CozyTheme.element_pill`/màu `Elements`).
- Nhãn số đuốc đặt ngay trên từng đuốc, không chồng lên gợi ý; đuốc đã kích hoạt đổi trạng thái rõ (lửa/ánh màu hành).
- Sai thứ tự: đuốc tắt lại + gợi ý ngắn "Sai thứ tự" (không phạt nặng).

## C. Tường hầm che nhân vật
Camera nhìn chéo từ trên xuống; tường/cột giữa camera và người chơi che mất nhân vật và quái.
- Làm mờ dither các mảnh tường nằm giữa camera và người chơi, giống cây R1: dùng lại global shader uniform `occlusion_target` (đã khai báo trong `project.godot` `[shader_globals]`, cập nhật mỗi khung trong `prototype_main._process`) và logic ống camera→người chơi trong `world/shared/vegetation.gdshader`. Áp vào shader toon dùng cho mảnh dungeon (`prototype/shaders/toon.gdshader` hoặc biến thể riêng cho môi trường) — KHÔNG làm mờ nhân vật/quái/sàn.
- Tường thấp/viền phía camera (tường phía nam mỗi phòng) có thể hạ chiều cao hoặc dùng mảnh tường thấp KayKit để nhìn rõ trong phòng.
- Đảm bảo vẫn đọc được bố cục phòng (tường mờ chứ không biến mất hoàn toàn).

## Kiểm tra cuối (báo exit code từng test, không SCRIPT ERROR/Parse Error)
`prototype_smoke`, `dungeon_rooms_test`, `dungeon_flow_test`, `boss_phase_test`, `quest_chain_test`, `world/stream_escape_test`, `world/world_stream_test`, `world/region_report`, `world_map_test`, `element_test`, `enemy_archetype_test`, `enemy_skill_test`, `combat_balance_test`, `class_runtime_skill_test`, `skill_vfx_test`, `profile_runtime_test`, `character_profile_test`, `prototype_entry_test`.
Thêm vào `dungeon_rooms_test` kiểm tra: câu đố sai thứ tự reset, đúng thứ tự mở cửa; phòng xa bị ẩn/hiện đúng khi người chơi di chuyển.
Cập nhật `docs/HANDOFF.md` mục "Codex đợt 5". Kết quả cuối (tiếng Việt, ngắn) ghi vào file -o.
