# Tiến độ Codex đợt 11

- Đã đọc kế hoạch và phần BẮT BUỘC, đối chiếu bàn giao và sao lưu file trước khi sửa.
- Đã tách 34 archetype khỏi kỹ năng rank dùng chung và thêm 41 skill recipe đặc trưng, giữ tối đa 2 skill thường và 3 skill boss.
- Đã nối telegraph theo màu hành, animation windup/release theo rig, projectile bay theo quỹ đạo, beam light/dark/metal, status burn/slow/poison/stun, kéo/đẩy và HUD icon trạng thái.
- Đã thêm `BinbunFX.beam`, dùng đủ 62 key FX trong gameplay, làm ấm beam/FX trong `ShaderWarmup`, thêm kiểm tra catalogue FX và status expiry.
- Đã thêm `tools/enemy_skill_variety_test.gd` và `tools/_review_enemy_skills.gd`.
- Đã chạy `godot --headless --path . --import`, kiểm tra cú pháp review tool và toàn bộ 10 bài test cuối, tất cả exit 0.
