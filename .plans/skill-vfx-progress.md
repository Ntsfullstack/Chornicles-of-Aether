# Tiến độ Skill VFX

- Mục 1: đã thêm `prototype/vfx/weapon_trail.gd` và `prototype/vfx/skill_vfx.gd`, nối trail theo mũi vũ khí, vòng loé, shockwave, hit-stop và rung camera.
- Đã nâng cấp luồng đánh thường, dodge và va chạm trong `prototype/prototype_main.gd`, bổ sung đầu mũi vũ khí trong `prototype/kaykit_character.gd`.
- Import và `godot --headless --path . --script res://tools/prototype_smoke.gd`: đạt, có `[action_overlap] none`, `[action_arc] ok`, `all_inside=true`, không có `SCRIPT ERROR`.
- Mục 2–4: đã nối VFX KN1/KN2/chiêu cuối trong `SkillVFX`, thêm banner chiêu cuối, vòng pháp trận, thiên thạch, lưỡi kiếm xoay, kiếm rơi, cột sáng và shockwave hai lớp.
- Đã thêm `tools/skill_vfx_test.gd` để chụp 3 khung đầu/giữa/cuối cho từng kỹ năng. Smoke test sau thay đổi tiếp tục đạt.
- Mục 5–7: đã thêm afterimage mesh mờ dần, vòng loé + bụi khi né thành công, tâm ngắm chí mạng, và pulse khi nút chuyển sang sẵn sàng.
- `skill_vfx_test.gd` tự ghi chú khi chạy headless, vẫn chạy toàn bộ kịch bản nhưng bỏ qua lưu ảnh vì chụp ảnh cần cửa sổ. Smoke test sau thay đổi tiếp tục đạt.
- Kiểm tra cuối: `prototype_smoke.gd`, `facing_test.gd`, `combat_balance_test.gd`, `enemy_spread_test.gd` đều chạy đạt. `skill_vfx_test.gd` đã chạy toàn bộ kịch bản headless, chỉ bỏ qua việc lưu PNG vì không có cửa sổ.
- Smoke cuối sau chỉnh closure kiếm rơi: đạt `[action_overlap] none`, `[action_arc] ok`, `all_inside=true`, không có `SCRIPT ERROR`.
- Phản hồi bổ sung: KN2 đã có khóa xoay thân 1.2s và vortex mesh xoay rõ, dodge có wind-up 0.12s trước khi lao 0.34s, cooldown button có nền tối, quạt tiến trình và viền vàng theo thời gian hồi. Smoke sau chỉnh sửa đạt.
- Bổ sung UI nhiệm vụ và trang bị: trạng thái 3/3 hiện ngay là `ĐÃ HOÀN THÀNH · Nhận thưởng`, có banner hoàn thành và thanh tiến trình cập nhật. Cooldown hiển thị số nguyên đếm lùi. Ô trang bị dùng khung riêng theo độ hiếm, nhãn vai trò và trạng thái trống rõ hơn. Smoke test sau thay đổi đạt.
- Thử tạo banner raster fantasy nhưng bản preview local bị loại vì không đạt chất lượng key art. Image API trả `401 Invalid API key`, nên chưa có asset banner đạt yêu cầu để nối vào splash.
