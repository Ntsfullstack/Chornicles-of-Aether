Hoàn thiện prototype trong res://prototype/ (các lượt trước: .plans/prototype-*.md; lượt polish vừa rồi đạt yêu cầu). Ảnh chụp hiện tại đính kèm. CHỈ sửa trong res://prototype/ và tools/prototype_smoke.gd; KHÔNG sửa res://assets/. Giữ nguyên mọi thứ đang ổn (camera 13.7%, cụm nút vòng cung, HUD, animation).

VIỆC CẦN LÀM:
1. ICON KỸ NĂNG RIÊNG: hiện 5 nút đều dùng icon ngôi sao. Dùng VectorIcon (res://ui/components/vector_icon.gd) hoặc vẽ thêm icon trong prototype: ĐÁNH = sword, NÉ = mũi tên lướt/dodge (vẽ 2–3 vạch chéo + mũi tên), KN1 = nhảy chém (lưỡi kiếm chém xuống + vệt cong), KN2 = xoay (vòng xoáy/arc có mũi tên), ULTI = summon/ngôi sao lớn phát sáng. Nếu cần icon mới thì vẽ trong file riêng res://prototype/skill_icon.gd, không sửa vector_icon.gd. Ulti hiển thị trạng thái "sẵn sàng" (viền sáng nhấp nháy) khi đủ năng lượng.
2. CỎ: không rải cỏ/bụi trên đường đất và quảng trường (ảnh còn cỏ trên đường). Lọc vị trí theo vùng chữ nhật của đường/quảng trường + lề 0.5m, và tránh đặt chồng lên nhà/đá/cổng. Rải dày hơn một chút ở vùng cỏ, có biến thiên scale/xoay.
3. NHÀ: thêm chi tiết — nền móng đá, khung gỗ (dầm) trên tường kem, ống khói, mái có viền, cửa gỗ + bậc thềm, cửa sổ có khung, 1–2 thùng gỗ/thùng tô-nô cạnh nhà (dựng từ primitive hoặc props KayKit Dungeon pack như barrel/crate nếu có — tự ls res://assets/kaykit/dungeon/models). Nhà có collision để người chơi không đi xuyên.
4. THANH MÁU QUÁI: bám đúng ngay trên đầu từng skeleton (hiện lệch cao), thu nhỏ ~80px, có viền tối; ẩn khi đầy máu và chưa giao chiến, hiện khi bị đánh.
5. PHẢN HỒI ĐÒN ĐÁNH: khi trúng quái thêm hiệu ứng nháy trắng ngắn trên model (tăng emission/albedo mix trong toon shader qua uniform hit_flash), số sát thương nảy lên rồi mờ; khi người chơi né thành công qua đòn quái, hiện chữ "NÉ!" nhỏ.
6. Dọn code: xoá biến/hàm không còn dùng từ thời primitive (slime, mesh tạm), đảm bảo không còn warning về biến không dùng nếu dễ sửa.

KIỂM TRA: smoke test headless sạch SCRIPT ERROR, vẫn in [char_height_pct] (12–15), [action_overlap] none, [action_arc] ok, [scene_stats]; thêm "[grass_on_path] 0" (đếm instance cỏ nằm trong vùng đường/quảng trường). Báo cáo cuối tiếng Việt, ngắn.
