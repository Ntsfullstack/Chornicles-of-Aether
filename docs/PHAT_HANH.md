# Cẩm nang phát hành

Tài liệu này giúp chủ dự án tự ra từng bản cập nhật mà không cần ai viết thêm mã. Nội dung của mọi bản trong bảng dưới đây đã làm xong; mỗi lần phát hành chỉ là mở thêm phần đã có sẵn.

## Lịch các bản

| Bản | Nội dung mở thêm | Cấp tối đa |
|---|---|---|
| 1.0 | Chương 1–3, Bóng Lam, Hiệp Sĩ, Pháp Sư, ba hầm ngục, Rạn Nứt, nâng cấp làng | 35 |
| 1.1 | Hành Trình Mùa, Rạn Nứt Tuần, bảng xếp hạng, trang trí, sự kiện theo lịch | 35 |
| 1.2 | Chương 4–5 (Rừng Nấm, Đỉnh Tinh Tú), Cung Thủ, hai hầm ngục | 55 |
| 1.3 | Tháp Aether, độ khó Tinh Anh, Đấu Bóng Ma | 55 |
| 1.4 | Chương 6–7 (Đồng Tuyết, Quần Đảo), Cuồng Chiến, thám hiểm | 70 |
| 1.5 | Độ khó Ác Mộng, rèn trang bị UR, thưởng sổ sưu tầm | 70 |
| 2.0 | Chương 8–9, hồi kết, hai hầm ngục | 100 |
| 2.1 | Cấp Sao (lên tiếp sau cấp 100), Liên Trảm Thủ Lĩnh | 100 |
| 2.2 | Chương 10 (Sa Mạc Gương Vỡ), trùm Nữ Hoàng Gương, Hầm Lăng Kính | 100 |
| 2.3 | Thú Đồng Hành: 11 con, độ thân, tài lẻ ngoài chiến đấu | 100 |
| 2.4 | Chương 11 Vực Thẳm (hồi kết của Nyx), Hầm Ký Ức, đấu với chính cái bóng của mình | 100 |
| 2.5 | Khế Ước Vực Thẳm: đấu lại mười trùm vùng, tự chọn điều khoản bất lợi để lấy thưởng cao hơn | 100 |

Nhân vật của bản sau vẫn hiện ở màn chọn, có ổ khoá và chữ "Sắp ra mắt". Tới bản mở thì ổ khoá tự mất, không phải sửa gì.

Chi tiết nằm trong `data/release.json`. Chơi thử trước một bản trên máy tính: `godot --path . -- --release=1.2`.

## Các bước cho mỗi bản

Chạy trong thư mục dự án, trên Mac. `godot` là đường dẫn tới Godot 4.7.2.

1. **Lấy mã mới nhất:** `git pull`
2. **Chuyển bản:** `python3 tools/set_release.py 1.1`
   - Bản vá sửa lỗi, không thêm nội dung: `python3 tools/set_release.py 1.0 --patch 1` (thành 1.0.1).
   - Riêng bản 1.1, ghi thêm ngày ra mắt để mùa đầu hiện "Mùa 1": `--season-start 2027-03-01`.
   - Lệnh tự tăng số build và tự thêm/bớt vùng đất trong gói cài. Không cần sửa tay file nào.
3. **Kiểm tra:** chạy ba lệnh, cả ba phải báo PASS.
   ```
   godot --headless --path . --script res://tools/release_gate_test.gd
   godot --headless --path . --script res://tools/events_test.gd
   godot --headless --path . --script res://tools/story_playthrough_test.gd -- --release=1.1
   ```
4. **Xuất và chạy trên iPhone thật**, chơi ít nhất 15 phút. Thử cả hai trường hợp: chơi mới, và cập nhật đè lên bản cũ đang có nhân vật.
5. **Đưa lên TestFlight**, rồi gửi duyệt.
6. **Lưu lại:**
   ```
   git add data/release.json export_presets.cfg project.godot
   git commit -m "release: 1.1.0"
   git tag v1.1.0
   git push && git push --tags
   ```
   Đừng dùng `git add .` hay `git commit -a`: Godot hay tự sửa hàng loạt file `.import`, những thay đổi đó không cần lưu.

Lỡ chuyển nhầm bản: `git checkout -- data/release.json export_presets.cfg project.godot`.

## Nội dung điền trên App Store

- Chữ cho từng bản, bảy ngôn ngữ: `docs/store/`. Có sẵn mô tả, mục "Có gì mới" và sự kiện trong ứng dụng. Muốn sửa thì sửa `tools/store_text.py` rồi chạy lại; công cụ báo nếu quá giới hạn của Apple.
- Kịch bản quảng cáo: `docs/marketing/ads_theo_ban.md`.
- Ảnh chụp: chụp lại sau mỗi bản có người hùng hoặc vùng đất mới.

## Trước khi gửi duyệt bản 1.0

- [ ] Điền `PUBLISHER_NAME` và `PRIVACY_CONTACT` trong `backend/wrangler.toml`, rồi triển khai lại (xem dưới). Trang quyền riêng tư đang để trống hai mục này.
- [ ] Chơi trên iPhone thật: độ mượt, độ nóng, bộ nhớ.
- [ ] Điền phần "App Privacy" trên App Store Connect. Game đã khai sẵn trong gói cài, điền giống vậy:
  - User ID: dùng cho App Functionality, có gắn với người dùng, không dùng để theo dõi.
  - Gameplay Content: dùng cho App Functionality, có gắn với người dùng, không dùng để theo dõi.
  - Product Interaction: dùng cho Analytics, có gắn với người dùng, không dùng để theo dõi (chỉ gửi khi người chơi đồng ý).
- [ ] Ghi công tác giả biểu tượng game-icons.net (CC BY 3.0) trên trang cửa hàng. Danh sách đầy đủ ở `CREDITS.md`.

## Máy chủ

Game chơi được hoàn toàn khi máy chủ tắt. Máy chủ chỉ dùng cho lưu đám mây, bảng xếp hạng và Đấu Bóng Ma.

- Triển khai lại: `cd backend && npx wrangler deploy`
- Không đưa file `backend/.dev.vars` lên Git; trong đó có khóa bí mật.

## Sự kiện theo lịch

Chạy từ bản 1.1, dựa vào ngày trên máy người chơi, không cần mạng. Lịch nằm ở `data/liveops/events.json`: cuối tuần, hè, Halloween, Giáng sinh, và Tết tới năm 2030. Thêm sự kiện mới thì chép một dòng có sẵn, đổi tên và ngày. Tên mới cần thêm bản dịch trong `data/i18n/`.

## Phần chưa làm

- **Thanh toán thật.** Nút mua gói mùa đang được ẩn. Khi đã nối thanh toán và thử xong, thêm `"iap"` vào `features` của bản tương ứng trong `data/release.json` để hiện lại.
- **Liên kết từ sự kiện App Store vào thẳng màn hình trong game.** Hiện sự kiện chỉ mở game bình thường.
- **Đo hiệu năng trên điện thoại thật.** Mới đo trên máy tính.
