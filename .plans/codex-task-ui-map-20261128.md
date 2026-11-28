# Codex task — Ô trang bị + Bản đồ thế giới (2026-11-28)

Project: Godot 4.7.2, mobile màn hình ngang (1920x1080 tham chiếu), phong cách UI "gỗ + giấy da" (CozyTheme ở `ui/theme/cozy_theme.gd`).
Quy tắc GDScript: typed, KHÔNG dùng `:=` với giá trị Variant (ghi kiểu rõ). KHÔNG trộn tab/space trong một file:
`prototype/world_map.gd`, `prototype/prototype_main.gd`, `prototype/ui/character_menu.gd` dùng SPACE (4); `ui/theme/cozy_theme.gd` dùng TAB.
Sau khi thêm class_name mới chạy `godot --headless --path . --import`.
Không chạy Godot có cửa sổ (bị kẹt trên macOS) — Claude sẽ tự chụp ảnh review. Chỉ chạy test headless, có timeout: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/<test>.gd`.
Sao lưu file trước khi sửa vào `.plans/backup-before-codex-uimap-20261128/`.
Ghi tiến độ vào `.plans/codex-progress-uimap-20261128.md`, kết quả cuối (tiếng Việt, ngắn) vào file -o.

## A. Nút ESC trên bản đồ không bấm được (bug)
`prototype/world_map.gd` vẽ chữ "ESC · Đóng" bằng `draw_string` nên không bấm được; ESC bàn phím chỉ bắt trong `_gui_input` (cần focus) nên cũng hay không ăn.
- Thay bằng nút thật (Button, kiểu CozyTheme, có biểu tượng ✕ + chữ "Đóng"), vùng chạm ≥ 88x88 px cho mobile, góc trên phải panel.
- Bắt ESC/`ui_cancel` bằng `_unhandled_input` hoặc `_input` (không phụ thuộc focus), gọi `get_viewport().set_input_as_handled()`.
- Chạm ra ngoài vùng panel (phần nền tối) cũng đóng.
- Khi đóng chỉ phát `closed`; `prototype_main._close_world_map` đã queue_free — tránh free hai lần.

## B. Làm lại bản đồ cho ra một tấm bản đồ thật
Hiện tại bản đồ chỉ là hình chữ nhật be, 2 đường kẻ thẳng tuỳ tiện, các khối xám "CHƯA KHÁM PHÁ" vuông vức che gần hết, marker chữ cái khó hiểu. Yêu cầu:
1. **Nền địa hình thật từ thế giới**: chụp top-down orthographic khu làng/vùng chơi (tham khảo cách `tools/render_menu_background.gd` load `prototype_main.tscn`, ẩn HUD/quái/player/Label3D) thành ảnh, lưu `assets/ui/map/village_map_base.png` (và `dungeon_map_base.png` cho khu `DUNGEON_ORIGIN`). Viết tool `tools/render_world_map.gd` (cần cửa sổ — CHỈ viết tool, Claude sẽ chạy). Ghi rõ vùng thế giới (Rect2 theo x/z) mà ảnh bao phủ dưới dạng hằng số dùng chung, để marker khớp vị trí.
   - Trong khi chưa có ảnh (file không tồn tại) bản đồ phải fallback: vẽ địa hình theo dữ liệu thật của scene (đường, nhà, cây, nước, tường làng... lấy vị trí node từ prototype_main nếu có, hoặc các hằng số layout làng hiện có) — không được để trống.
2. **Phong cách giấy da cổ**: shader cho TextureRect ảnh nền: đổi sang tông sepia/mực, viền loang, vân giấy, mép cháy nhẹ; lưới toạ độ mờ; hoa gió (compass rose) góc dưới phải; thước tỉ lệ (vd "10 m"); cuộn giấy/viền gỗ giữ nguyên CozyTheme.
3. **Địa danh**: nhãn chữ nghiêng kiểu bản đồ cho các khu: Làng (tên hiện có trong game/quests.json), Cổng làng, Hầm Hải Đăng (cổng dungeon), Rừng Lam Vụ, Hải Đăng... — lấy tên/vị trí từ dữ liệu game thật (NPC, quest target, portal), không bịa toạ độ.
4. **Marker dạng icon rõ nghĩa** thay chữ cái: người chơi = mũi tên chỉ hướng đang quay (`player.rotation.y` / hướng visual), nhiệm vụ = dấu "!" vàng có nhịp sáng, NPC = icon người + tên khi gần/hover, cửa hàng/lò rèn = icon túi/búa, dungeon = icon cổng, quái = chấm đỏ nhỏ (chỉ trong vùng đã khám phá). Có chú giải (legend) nhỏ bên phải.
5. **Sương mù chưa khám phá mềm mại**: không phải khối chữ nhật xám. Dùng mask (Image/ImageTexture) + shader làm mép mờ, tông giấy cũ/mây mực; vùng đã đi qua tự mở dần theo vị trí người chơi (lưu discovered mask trong save — dùng SaveSystem/hệ thống save hiện có, tương thích save cũ).
6. **Tương tác mobile**: kéo để di chuyển, pinch/cuộn chuột để zoom (giới hạn min/max), nút "về vị trí của tôi". Mở bản đồ thì căn giữa người chơi.
7. **Khung bố cục**: panel bản đồ dùng đúng tỉ lệ ảnh, không có dải trống bên phải như hiện tại; tiêu đề "BẢN ĐỒ LAM VỤ" giữ; trong dungeon tiêu đề đổi "HẦM HẢI ĐĂNG".
8. Minimap trên HUD (nếu đang vẽ tay) nên dùng chung ảnh nền + marker để nhất quán (làm nếu không phá layout HUD).
9. Cập nhật `tools/world_map_test.gd`: mở/đóng bằng nút, bằng ESC (event giả qua `Input.parse_input_event` hoặc gọi `_unhandled_input`), marker trong vùng, fog mask lưu/tải. Headless exit 0, không SCRIPT ERROR.

## C. Làm lại ô trang bị (tab Trang bị trong `prototype/ui/character_menu.gd`, hàm `_build_equipment` / `_equip_slot`)
Vấn đề trong ảnh chụp người dùng:
- Cột ô bên trái bị cắt sát/tràn mép màn hình (frame dính x=0), cột phải cũng dính mép.
- Hai lớp viền chồng nhau (viền frame 2px + viền tím dày 6px của `CozyTheme.slot_box`), viền màu độ hiếm tím quá dày/chói, nhìn như placeholder.
- Ô quá to so với icon, chữ nhãn "VŨ KHÍ" nhỏ lọt thỏm; tên món nằm ngoài khung icon.
- Hai phụ kiện giống nhau nhìn y hệt, không có thông tin cấp/độ hiếm.
Yêu cầu thiết kế:
- Một lớp khung duy nhất kiểu khay gỗ/giấy da: ô icon vuông ~132px nền giấy, viền gỗ mảnh; độ hiếm thể hiện bằng **dải/góc màu nhỏ + glow mềm** và **chấm/nhãn độ hiếm**, không phải viền dày.
- Huy hiệu cấp nâng "+1" ở góc ô; icon loại ô mờ (kiếm/giáp/nhẫn/bùa) khi trống thay vì "＋".
- Nhãn loại ô làm thành ruy băng/tab nhỏ phía trên; tên món nằm dưới, tối đa 2 dòng, màu theo độ hiếm.
- Có margin an toàn ≥ 32px với mép màn hình, hai cột cân đối hai bên nhân vật; bố cục vẫn đúng ở 1920x1080 và 1600x720 (tỉ lệ điện thoại 20:9).
- Hover/focus/pressed có trạng thái nhẹ (nhấc lên/sáng viền), chạm để xem chi tiết + nút Tháo (thay vì tháo ngay khi chạm — dễ bấm nhầm trên mobile).
- Nếu cần, thêm hàm style dùng chung vào CozyTheme (TAB).
- `tools/character_menu_test.gd` cần cửa sổ — không chạy; nhưng đảm bảo script parse được: `godot --headless --path . --check-only --script res://prototype/ui/character_menu.gd` hoặc chạy smoke.

## Kiểm tra cuối
Chạy headless (có timeout) và báo exit code: `prototype_smoke`, `world_map_test`, `character_profile_test`, `profile_runtime_test`, `quest_chain_test`, `dungeon_flow_test`. Không có SCRIPT ERROR / Parse Error.
Cập nhật `docs/HANDOFF.md` mục ngắn "Codex UI bản đồ + trang bị 2026-11-28".
