Đã tạo prototype chơi được trong `res://prototype/`, không sửa các scene hiện có và giữ nguyên `run/main_scene`.

**Đã tạo**

- `prototype/prototype_main.tscn`, `prototype_main.gd`
- Greybox 3D 60x60 bằng primitive, nhà, cây, đá, cổng hang động, NPC
- Toon shader dùng palette và bóng tím tại `prototype/shaders/toon.gdshader`
- Player `CharacterBody3D`, di chuyển, combo 3 đòn, né có i-frame, 2 kỹ năng, ulti, tự nhắm
- 3 slime AI, vòng cảnh báo, thanh máu, nhận sát thương, loot
- HUD mobile với joystick, minimap, thanh máu/năng lượng, nhiệm vụ, nút combat
- Hỗ trợ WASD, J, K, U, I, Space, Tab
- Túi đồ/trang bị tại `prototype/inventory_panel.gd`
- `ItemData` và 8 item mẫu trong `prototype/items/`
- NPC Eira, hội thoại nhiệm vụ tiêu diệt 3 slime, phần thưởng
- Smoke test `tools/prototype_smoke.gd`
- Thêm input actions vào `project.godot`

**Cách chạy**

- Mở `res://prototype/prototype_main.tscn` trong Godot và nhấn F6.
- Hoặc chạy:

```bash
godot --path . res://prototype/prototype_main.tscn
```

**Kiểm tra**

- `godot --headless --path . --import` → mã thoát `0`
- `godot --headless --path . --script res://tools/prototype_smoke.gd` → mã thoát `0`
- Không còn `SCRIPT ERROR`, `Parse Error` hoặc `SHADER ERROR`.
- Có cảnh báo môi trường macOS về `user://logs` và chứng chỉ hệ thống, không ảnh hưởng prototype.

**Placeholder còn lại**

- Nhân vật, quái và môi trường vẫn là primitive greybox, chưa có animation hoặc asset ngoài.
- Inventory hiển thị dữ liệu mẫu, thao tác trang bị chưa thay đổi chỉ số thật.
- Hitbox/hurtbox đã có cấu trúc, combat hiện dùng kiểm tra khoảng cách để giữ prototype nhẹ.
