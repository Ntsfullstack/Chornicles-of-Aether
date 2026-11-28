Đã hoàn thành Wave 5, không commit.

- A: Gộp dungeon bằng MultiMesh, ẩn phòng xa, giới hạn đèn đuốc, hạ tường phía camera.
- B: Gợi ý câu đố chuyển lên HUD CozyTheme, có hành màu, thứ tự đuốc, lửa đổi màu và reset khi sai.
- C: Dither tường/cột theo `occlusion_target`, không áp cho sàn/nhân vật.
- Bổ sung kiểm tra phòng, đèn, reset/giải câu đố trong `dungeon_rooms_test`.
- Cập nhật `docs/HANDOFF.md`, `.plans/codex-progress-wave5.md`, `.plans/codex-result-wave5.md`.
- Import và toàn bộ 18 test headless đều exit `0`, không có `SCRIPT ERROR`/`Parse Error`.
- Ước lượng active surface còn `17–48` mỗi cảnh. Draw call thực tế bằng renderer cửa sổ chưa đo, Claude có thể chạy `tools/_review_dungeon.gd`.

Các file ngoài phạm vi của Claude vẫn được giữ nguyên.