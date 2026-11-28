Đã sửa prototype trong phạm vi `res://prototype/`.

- `prototype/prototype_main.gd`
  - Neo lại toàn bộ HUD bằng anchor + offset.
  - Thêm minimap, nút menu, quest tracker, joystick, action cluster và nút NPC đúng vị trí.
  - In rect HUD sau 2 frame. Smoke test báo `all_inside=true` trong `Rect2(0,0,1920,1080)`.
  - Thêm procedural sky, camera 3/4 lùi xa, hàng cây biên giới và 48 bụi cỏ bằng `MultiMeshInstance3D`.
  - Giảm năng lượng ánh sáng và đổi quảng trường sang màu kem dịu.

- `prototype/shaders/toon.gdshader`
  - Ramp ánh sáng chỉ dùng cường độ theo bậc nhân `ATTENUATION * LIGHT_COLOR`, không nhân lại `base_color`.

Kiểm tra:

- `godot --headless --path . --script res://tools/prototype_smoke.gd` chạy thành công.
- Full `tools/smoke_test.gd` chạy qua toàn bộ scene và chương truyện.
- Lệnh capture có cửa sổ không tạo ảnh do dịch vụ GUI macOS bị treo trong môi trường hiện tại. PNG thực tế chưa được xác minh lại.
- Các cảnh báo ghi log/save là giới hạn môi trường sandbox, không phải lỗi prototype.