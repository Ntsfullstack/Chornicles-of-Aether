# Rà lại TOÀN BỘ skill đã làm (Lữ Khách, Hiệp Sĩ, Pháp Sư) — người chơi thấy vẫn chưa sửa hết

## Bối cảnh
Hôm trước bạn đã làm lại VFX của 3 lớp rogue, knight, mage theo góp ý người chơi (bảng góp ý gốc ở `.plans/feedback/*.md`), sau đó nâng cấp thư viện hiệu ứng nền (`assets/skill_fx`, các lớp `spirit:*`). Người chơi thử trong game và báo: **vẫn chưa sửa hết**. Báo cáo cũ nói "đạt" nhưng thực tế chưa. Lần này phải kiểm từng mục bằng ẢNH, không tin báo cáo cũ.

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi gameplay: sát thương, hồi chiêu, mana, tầm, `mechanic`, `params`, `prototype/prototype_player.gd`.
- Chỉ được sửa: `data/skills/fx_variants.json`; trường `vfx_recipe`/`anim` trong `data/skills/martial_arts/{rogue,knight,mage}.json` và trong `prototype/rpg/skill_db.gd` (mục rogue/knight/mage); thêm lớp mới vào `prototype/vfx/skill_fx_kit.gd` / `binbun_fx.gd`; `assets/skill_fx/**` + `tools/gen_skill_fx*.gd`.
- Không xoá/ghi đè asset gốc trong `assets/BinbunVFX*`, `assets/vfx/kenney_*`, `assets/quaternius`.
- Ngân sách mobile như đợt trước (≤ 1 hệ hạt ≤ 64 hạt mỗi lớp, texture ≤ 256 px, material dùng chung).
- Trước khi bắt đầu chạy `godot --headless --import` một lần (texture mới cần import).

## Cách làm (bắt buộc theo thứ tự)
1. Gom MỌI dòng góp ý trong 4 file `.plans/feedback/*.md` (bảng "Góp ý người chơi", "BỔ SUNG", "Việc phải làm") thành danh sách kiểm `.plans/fx-recheck-checklist.md`: mỗi dòng = `id | tên skill | yêu cầu của người chơi | trạng thái | ảnh`.
2. Chụp ảnh HIỆN TẠI cho từng skill trong danh sách:
   `perl -e 'alarm 900; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/recheck-before <class> <id1,id2,...>`
3. XEM từng ảnh, so với yêu cầu. Ghi trạng thái trung thực: `ĐẠT` chỉ khi trong ảnh thấy rõ đúng điều người chơi yêu cầu (vd. thấy con ngựa, thấy hình cái khiên, thấy tượng băng ở chỗ cũ, sao chổi rơi từ trời xuống CHỖ QUÁI, hướng hiệu ứng đi về PHÍA TRƯỚC nhân vật, hai skill bị chê giống nhau giờ khác HÌNH DẠNG). Còn lại ghi `CHƯA` + lý do.
4. Sửa mọi mục `CHƯA`. Đặc biệt kiểm:
   - **Hướng**: mọi đòn đâm/lướt/phóng/triệu hồi con vật phải đi về phía nhân vật đang nhìn (−Z cục bộ). Người chơi đã báo ngược hướng: Nhát Đâm Bóng Tối, Cáo Nọc Độc, Cáo Tuyết.
   - **Trúng chỗ**: hiệu ứng rơi/nổ của skill nhắm mục tiêu phải nằm ở mục tiêu, không ở chân người chơi.
   - **Kích thước**: người chơi chê "quá nhỏ"/"sơ sài" → hiệu ứng phải thấy rõ ở góc camera mặc định (chiếm ≥ 1/6 chiều cao khung hình lúc mạnh nhất).
   - **Khác biệt**: các cặp bị chê giống nhau phải khác hình dạng, không chỉ màu.
   - **Không còn hình khối màu phẳng** (trụ/đĩa/nón đặc): dùng thư viện nền mới và texture.
5. Sau đó rà nốt MỌI skill chủ động còn lại của 3 lớp (kể cả skill người chơi chưa nhắc) theo 5 tiêu chí ở bước 4, sửa chỗ chưa đạt.
6. Chụp lại `/tmp/recheck-after` cho mọi skill đã sửa; cập nhật cột trạng thái + đường dẫn ảnh sau.

## Kiểm tra (bắt buộc)
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/_audit_class_skills.gd -- rogue` (và `knight`, `mage`): không skill gây sát thương nào ra 0.
- `godot --headless -s tools/training_grounds_test.gd`
- Kiểm trùng lớp Binbun chính trong từng lớp (lệnh python ở `.plans/feedback/task-knight-fx.md`, đổi tiền tố cho rogue/mage) → `[]`.

## Kết quả
- `.plans/fx-recheck-checklist.md`: bảng đầy đủ, mỗi dòng có trạng thái cuối và ảnh trước/sau.
- `.plans/fx-recheck-result.md` (tiếng Việt, ≤ 40 dòng): số mục đạt sẵn / đã sửa / còn chưa sửa được (kèm lý do).
