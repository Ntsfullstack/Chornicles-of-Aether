Đã hoàn tất `.plans/codex-task-20261128-addendum.md`.

- Nối Binbun Vol1/Vol2 + Kenney + model KayKit cho 17 kỹ năng chủ động, đánh thường, né, quái chết, quái đánh xa và boss.
- Thêm mũi tên, sọ tím, bom khói, sách phép, 4 khiên Aether, portal triệu hồi và portal dungeon.
- Thêm lựa chọn kỹ năng KN2 và lưu/khôi phục qua save.
- Loại bỏ toàn bộ `no_depth_test`.
- Mở rộng `tools/skill_vfx_test.gd` lên 37 tình huống.
- Ghi tiến độ đầy đủ tại `.plans/codex-progress-vfx-20261128.md`.
- Giữ nguyên các file chủ ý của Claude, checksum xác nhận `binbun_fx.gd`, `kenney_fx.gd`, shader Kenney và `render_menu_background.gd` không đổi. Khung máu boss cũng khớp bản backup.

Kiểm thử headless đều exit 0, gồm `prototype_smoke`, `skill_vfx_test` (`cases=37 casts=17 shots=0`), `enemy_skill_test`, quest/dungeon/boss, class, combat và hồi quy liên quan.

Ảnh cửa sổ không tạo được vì dịch vụ cửa sổ macOS bị kẹt trong thời gian giới hạn. Bốn test cần cửa sổ đã bỏ qua theo yêu cầu. `quest_chain_test` còn một cảnh báo callback tham chiếu scene đã giải phóng, nhưng kiểm thử vẫn hoàn tất thành công.