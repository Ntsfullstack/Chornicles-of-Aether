Bạn là UI/UX lead + Godot dev. Nhiệm vụ BƯỚC 1: ĐÁNH GIÁ và LÊN PLAN cải thiện giao diện prototype. KHÔNG sửa file nào ở bước này.

Bối cảnh: Action RPG fantasy mobile màn hình ngang, Godot 4.7.2 renderer Mobile, viewport 1920x1080 (stretch expand). Prototype ở res://prototype/ (chạy: godot --path . res://prototype/prototype_main.tscn). Đọc docs/PLAN_VERTICAL_SLICE.md và CREDITS.md. Có thể gọi MCP ai-memory (memory_query) lấy bối cảnh.

Người dùng (chủ dự án) nhận xét nguyên văn: "vẫn cần cải thiện tiếp giao diện. joystick, container thông tin nhân vật, nhiệm vụ, button đánh, skill vẫn quá sơ sài. Cả túi đồ nữa... hiện tại mới gọi là làm đủ tính năng chứ chưa trau chuốt". Ảnh đính kèm: (1) ảnh gameplay người dùng chụp, (2) tab Túi đồ, (3) tab Trang bị, (4) tab Kỹ năng, (5) Cửa hàng, (6) Lò rèn.

Mục tiêu chất lượng: ngang tầm UI các ARPG/gacha mobile hiện đại (tham khảo PHONG CÁCH chung, không sao chép thiết kế cụ thể của game nào): HUD gọn, có chiều sâu (gradient, bóng, viền kép, ánh kim), icon rõ, phản hồi chạm (nhấn lún, glow), hoạt ảnh nhẹ (mở menu, hồi chiêu, nhận đồ), chữ dễ đọc trên nền cảnh 3D, khu vực chạm đủ lớn cho ngón cái, tôn trọng safe area.

Hệ thống hiện có (đọc code trước khi đề xuất):
- Theme: ui/theme/theme_builder.gd + palette.gd → fantasy_theme.tres (chạy tools/build_theme.gd để sinh lại). Tông navy (#141B33/#26335C) + vàng cổ (#D9A944/#F3D58A), góc vát (StyleBoxFlat corner_detail=1).
- HUD: prototype/prototype_main.gd::_build_ui() (thanh trạng thái, minimap prototype/minimap.gd, quest tracker, 3 nút menu, joystick prototype/virtual_joystick.gd, cụm nút prototype/action_button.gd xếp vòng cung quanh nút Đánh).
- Menu: prototype/ui/character_menu.gd (3 tab), prototype/ui/character_preview.gd, prototype/ui/shop_menu.gd, ui/components/modal_popup.gd, prototype/dialogue_overlay.gd.
- Icon: assets/icons/game-icons/*.svg (CC BY 3.0, trắng, tô màu bằng modulate; có thể tải thêm icon từ https://raw.githubusercontent.com/game-icons/icons/master/<tác giả>/<tên>.svg — ghi vào CREDITS.md); icon vật phẩm prototype/icons/items/*.png (chụp từ model 3D).
- Font: Be Vietnam Pro (có dấu tiếng Việt). Cinzel KHÔNG có dấu tiếng Việt — chỉ dùng cho chữ Latin không dấu.

Ràng buộc kỹ thuật cho plan:
- Không đổi logic gameplay/cân bằng/lưu game (CharacterStats, SkillDB, ItemDB, SaveSystem giữ API).
- Không dùng ảnh bitmap bên ngoài trừ icon game-icons.net; có thể sinh texture bằng code (Image/GradientTexture2D), shader canvas_item, StyleBoxFlat/StyleBoxTexture, NinePatchRect từ texture tự sinh.
- Hiệu năng mobile: tránh BackBufferCopy/blur toàn màn hình mỗi frame.
- GDScript 4.7 có kiểu: tránh `:=` với giá trị Variant; key Dictionary trùng từ khoá dùng ngoặc vuông; giữ đúng kiểu thụt lề của từng file (prototype_main.gd, prototype_enemy.gd, prototype_player.gd... — kiểm tra file dùng tab hay 4 dấu cách).
- Tránh ký tự ngoài font (●○▲▼✓✦★).
- Kiểm tra: tools/prototype_smoke.gd (headless, in [action_overlap] none, [action_arc] ok, hud rect all_inside=true), tools/character_menu_test.gd, tools/shop_forge_save_test.gd, tools/reward_click_test.gd (các test có cửa sổ cần GPU; nếu sandbox chặn thì ghi chú).

ĐẦU RA: plan Markdown tiếng Việt gồm:
1. Đánh giá hiện trạng từng khu vực (HUD trạng thái nhân vật, minimap + 3 nút menu, quest tracker, joystick, cụm nút Đánh/kỹ năng, số sát thương/thanh máu quái, banner, túi đồ, trang bị, kỹ năng, cửa hàng, lò rèn, popup, hội thoại): vấn đề cụ thể nhìn thấy trong ảnh.
2. Ngôn ngữ thiết kế chung đề xuất (tokens: màu, bậc chữ, khoảng cách, bo/vát, viền, bóng, trạng thái nhấn/hover/disabled, chuyển động) — áp dụng nhất quán.
3. Thiết kế chi tiết từng thành phần (bố cục, kích thước px trên 1920x1080, hiệu ứng, trạng thái) — đủ cụ thể để code.
4. Danh sách file sẽ tạo/sửa + việc cụ thể trong từng file, theo thứ tự triển khai (ưu tiên HUD trước, rồi túi đồ/trang bị/kỹ năng, rồi cửa hàng/lò rèn/popup).
5. Rủi ro & cách kiểm tra (gồm tiêu chí "xong" đo được).
Viết gọn, tối đa ~1500 từ.
