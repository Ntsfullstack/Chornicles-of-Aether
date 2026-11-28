Đã hoàn tất đủ 6 giai đoạn theo `.plans/ui-polish-plan.md`.

- Giai đoạn 1–2: cải thiện theme, icon, trạng thái nhấn, joystick, minimap.
- Giai đoạn 3: nâng cấp HUD nhân vật, quest, damage number và thanh máu quái.
- Giai đoạn 4: làm lại túi đồ và preview trang bị.
- Giai đoạn 5: cải thiện shop/forge, rarity card và toast giao dịch.
- Giai đoạn 6: cải thiện modal và hội thoại có portrait.
- Đã ghi đầy đủ tiến độ tại `.plans/ui-polish-progress.md`.

Các file chính đã sửa gồm `ui/theme/palette.gd`, `ui/theme/theme_builder.gd`, `prototype/action_button.gd`, `prototype/virtual_joystick.gd`, `prototype/minimap.gd`, `prototype/prototype_main.gd`, `prototype/prototype_enemy.gd`, `prototype/ui/character_menu.gd`, `prototype/ui/character_preview.gd`, `prototype/ui/shop_menu.gd`, `ui/components/modal_popup.gd`, `prototype/dialogue_overlay.gd`.

Kiểm tra cuối:

- Smoke test sạch Parse Error và Script Error.
- `[action_overlap] none`
- `[action_arc] ok`
- `[hud_rect] all_inside=true`

Các test chụp ảnh cửa sổ chưa hoàn tất trong sandbox headless vì thiếu framebuffer và quyền ghi `user://`. Không thay đổi logic gameplay, cân bằng, API hệ thống hoặc lưu game.