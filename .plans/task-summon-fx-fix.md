# Sửa hình con triệu hồi — Golem Đá Hộ Vệ, Đại Bàng Linh Hồn, Cóc Độc Khổng Lồ

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ được đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi sát thương, hồi chiêu, mana, tầm, `mechanic`, `params`, chỉ số. Chỉ đổi hình ảnh.
- Không xoá/ghi đè asset gốc trong `assets/`.
- Không sửa `_make_rock_instance` (Claude vừa sửa: đá dùng `TEX_FBM` triplanar — đừng quay lại `TEX_VORONOI` làm albedo; `noise_voronoi.png` là texture nhiều kênh xanh/tím, KHÔNG được dùng làm màu).

## Được phép sửa
- `prototype/vfx/skill_fx_kit.gd`: lớp `spirit:` của 3 con dưới (mode `stone_golem`, `spirit_eagle`, `giant_toad`) — hàm `_build_stone_golem_node`, `_build_giant_toad`, nhánh `spirit_eagle` (~dòng 8878–9210, 10140–10215). Không đổi hành vi mode khác.
- `data/skills/fx_variants.json`: chỉ recipe của 3 skill này.

## Lỗi Claude thấy trong ảnh (bản 0d44ec2)
1. **Golem Đá Hộ Vệ** (`barbarian_martial_2_08`, mode `stone_golem`): golem xuất hiện ngay SAU LƯNG nhân vật và nhỏ, từ camera mặc định (sau lưng) gần như bị nhân vật che mất — người chơi không thấy golem.
   - Đặt golem đứng PHÍA TRƯỚC/cạnh nhân vật (lệch ≥ 1.5 m về phía trước-bên), cao ≥ 1.5 lần nhân vật, dáng người đá rõ (đầu, vai, hai tay to, chân), mắt/rune phát sáng.
   - Nên thử dùng model có sẵn `assets/characters/monsters/highland_golem.tscn` hoặc `peak_golem.tscn` (instantiate, tô ánh rune; xem `assets/ui/bestiary/*golem.png` để biết hình). Nếu model có animation đi/đánh thì phát.
2. **Đại Bàng Linh Hồn** (`ranger_martial_1_08`, mode `spirit_eagle`): hiện chỉ như một chùm lông vũ vàng-xanh, không nhận ra con chim.
   - Phải thấy rõ dáng ĐẠI BÀNG: thân, đầu có mỏ khoằm, hai cánh dang rộng (sải ≥ 2.5 m), đuôi xoè; cánh vỗ; bay lượn trên cao rồi bổ nhào xuống quái. Màu linh hồn xanh lục/trắng phát sáng, viền rõ, có vệt sáng theo sau.
   - Không có model chim → dựng bằng mesh nhiều mảnh (thân thuôn, cánh nhiều lông tầng) + shader ghost/fresnel từ `assets/skill_fx`, không dùng khối phẳng.
3. **Cóc Độc Khổng Lồ** (`ranger_martial_2_08`, mode `giant_toad`): hiện chỉ là một khối cầu xanh, không nhận ra con cóc.
   - Dùng model `assets/characters/monsters/swamp_toxic_frog.tscn` (xem `assets/ui/bestiary/swamp_toxic_frog.png`), phóng to ~1.6, tô màu độc xanh/tím phát sáng, có túi họng phồng, nhảy về phía quái và phun/ phóng lưỡi độc; giọt độc rơi.
   - Bốn chân chạm đất, đầu hướng theo hướng di chuyển (−Z cục bộ).

Cả 3 là nút tự đuổi quái gần nhất (logic Claude, đừng đổi); hình là con của nút, đầu hướng theo hướng di chuyển.

## Kiểm tra (bắt buộc)
- `godot --headless --import` một lần trước.
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/training_grounds_test.gd`
- Chụp TỪNG skill riêng (chụp chung nhiều skill thì con triệu hồi trước còn sót sang ảnh sau), cả 2 góc:
  - `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- .plans/sfx-shots/<id> <class> <id>`
  - `REVIEW_SIDE=1 perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- .plans/sfx-shots/<id>-side <class> <id>`
- XEM từng ảnh. Chỉ ghi "đạt" khi người lạ nhìn ảnh camera mặc định gọi đúng tên con vật. Không đạt thì sửa và chụp lại.

Ghi kết quả (tiếng Việt, ≤ 30 dòng: đã đổi gì, đường dẫn ảnh, đạt/chưa) vào `.plans/summon-fx-result.md`.
