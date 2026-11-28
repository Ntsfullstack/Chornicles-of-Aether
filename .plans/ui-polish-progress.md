Giai đoạn 1 hoàn tất.
Đã sửa ui/theme/palette.gd, ui/theme/theme_builder.gd và sinh lại ui/theme/fantasy_theme.tres.
Đã thêm token trạng thái, bóng panel và outline chữ/nút.
Smoke test sạch, action_overlap none, action_arc ok, all_inside=true.

Giai đoạn 2 hoàn tất.
Đã sửa prototype/action_button.gd, prototype/virtual_joystick.gd và prototype/minimap.gd.
Đã thêm cache icon, phản hồi nhấn, cooldown/ready rõ hơn, joystick active ring và marker nhiệm vụ.
Smoke test sạch, action_overlap none, action_arc ok, all_inside=true.

Giai đoạn 3 hoàn tất.
Đã sửa prototype/prototype_main.gd và prototype/prototype_enemy.gd tích hợp HUD player/quest, label HP/Mana, tiến độ nhiệm vụ, damage offset và neo thanh máu.
Không đổi gameplay, API hoặc logic lưu game.
Smoke test sạch, action_overlap none, action_arc ok, all_inside=true.

Giai đoạn 4 hoàn tất.
Đã sửa prototype/ui/character_menu.gd và prototype/ui/character_preview.gd.
Túi đồ có tiêu đề/sức chứa, lưới 5 cột ô lớn hơn và preview 3D có bệ kim loại.
Smoke test sạch, action_overlap none, action_arc ok, all_inside=true.

Giai đoạn 5 hoàn tất.
Đã sửa prototype/ui/shop_menu.gd với card giao dịch lớn hơn, icon rarity rõ hơn và toast mua/bán/cường hóa.
Forge vẫn dùng CharacterStats hiện có, không thay đổi giá/cân bằng.
Smoke test sạch, action_overlap none, action_arc ok, all_inside=true.

Giai đoạn 6 hoàn tất.
Đã sửa ui/components/modal_popup.gd và prototype/dialogue_overlay.gd.
Modal vào/ra ổn định hơn, hội thoại có portrait và bố cục nameplate/nội dung rõ hơn.
Smoke test sạch, action_overlap none, action_arc ok, all_inside=true.

Kiểm tra cuối.
`godot --headless --path . --import` và `res://tools/prototype_smoke.gd` hoàn tất không có SCRIPT ERROR/Parse Error.
Kết quả smoke: `[action_overlap] none`, `[action_arc] ok`, `[hud_rect] all_inside=true`.
Các test chụp ảnh cửa sổ chưa chạy hoàn tất trong sandbox headless vì thiếu framebuffer và quyền ghi user://.
