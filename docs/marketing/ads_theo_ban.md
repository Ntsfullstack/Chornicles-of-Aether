# Kịch bản quảng cáo theo từng bản

Mỗi bản có một video 15 giây khung dọc 9:16. Chỉ dùng cảnh quay thật trong game, vì Apple và các mạng quảng cáo đều phạt video hứa thứ game không có. Video 45–60 giây cho bản 1.0 nằm ở `promo_video_prompt.md`.

**Quy tắc chung**
- Hai giây đầu phải có chuyển động mạnh, chưa cần logo.
- Chữ trên hình tối đa sáu từ, đặt ở giữa khung (mép trên và dưới bị nút của TikTok/Reels che).
- Vẫn hiểu được khi tắt tiếng.
- Hai giây cuối: logo, câu kêu gọi, biểu tượng cửa hàng.
- Quay bằng `godot --path . --resolution 1080x1920 -- --release=<bản>` để không lộ nội dung chưa ra.

## 1.0 · Ngọn Hải Đăng đã tắt

Ba bản A/B, giữ cùng đoạn kết để so sánh công bằng.

| Giây | A: Cứu thế giới | B: Chọn người hùng | C: Chơi không cần mạng |
|---|---|---|---|
| 0–2 | Trùm đầm lầy đập xuống, nhân vật lộn né. Chữ: "Né!" | Ba người hùng đứng cạnh nhau, mỗi người ra một chiêu | Biểu tượng mất mạng, rồi cắt ngay vào cảnh chém quái |
| 2–6 | Hải Đăng tối, sương tràn qua rừng | Bóng Lam lao vào chém liên tục. Chữ: "Nhanh?" | Chạy qua làng, bờ biển, đầm lầy. Chữ: "Không cần mạng" |
| 6–10 | Lửa gặp băng thành phản ứng, số sát thương lớn | Hiệp Sĩ đỡ đòn, Pháp Sư gọi thiên thạch. Chữ: "Hay mạnh?" | Rạn Nứt Aether, rương mở, trang bị rơi |
| 10–13 | Trùm gục, ánh lửa bừng lên | Cả ba cùng hướng về Hải Đăng | Nâng cấp ngôi làng. Chữ: "Không quảng cáo" |
| 13–15 | Logo · "Thắp lại Hải Đăng" | Logo · "Bạn chọn ai?" | Logo · "Tải về, chơi luôn" |

## Các bản cập nhật

| Bản | 0–2 giây | 2–10 giây | 10–13 giây | Câu kết |
|---|---|---|---|---|
| 1.1 Mùa đầu tiên | Thanh cấp mùa chạy vọt, quà bật ra | Rạn Nứt Tuần với quái tự nổ, rồi lên hạng | Khoe khung và hào quang mới | "Mùa 1 bắt đầu" |
| 1.2 Cung Thủ | Mũi tên bay sát ống kính, trúng ba quái | Rừng Nấm phát sáng ban đêm, mưa tên, bẫy rễ | Leo Đỉnh Tinh Tú, trùm Người Giữ Sao hiện ra | "Có thêm một người hùng" |
| 1.3 Tháp Aether | Số tầng nhảy 1, 10, 30 | Các phòng ngày càng khó, đấu bóng ma | Gục ở tầng cao, màn hình ghi số tầng | "Bạn lên được tầng mấy?" |
| 1.4 Cuồng Chiến | Rìu bổ xuống, đất nứt về phía ống kính | Vua Người Tuyết, thuyền ra khơi, hải tặc | Bạch Tuộc trồi lên | "Tuyết trắng. Cờ đen." |
| 1.5 Ác Mộng | Màn hình đỏ, nhân vật gục trong ba giây | Thử lại, né hoàn hảo, trùm còn ít máu | Rèn ra trang bị UR | "Khó nhất từ trước tới nay" |
| 2.0 Hồi kết | Rồng mở mắt | Cổng Sao, hai vị thần, cao nguyên rồng | Hải Đăng bừng sáng trở lại | "Hồi kết đã tới" |
| 2.1 Liên Trảm | Trùm vừa gục, trùm sau đã lao tới | Bốn trùm liên tiếp, đồng hồ chạy ở góc | Thanh Cấp Sao đầy, vòng sáng nổ ra | "Bạn trụ được mấy bậc?" |
| 2.2 Sa Mạc Gương | Chân bước lên cát, cát rạn thành kính | Bay trên lưng rồng, ba tia sáng chụm về vương điện | Nữ Hoàng Gương vỡ tan, trong mảnh cuối có khe nứt nhìn xuống | "Đừng nhìn quá lâu" |
| 2.3 Thú Đồng Hành | Chó con ngậm túi vàng chạy tới | Cho cáo ăn nấm, cáo dẫn tới rương; rồng nhí bay theo | Cả 11 con đứng quanh đống lửa | "Bạn chọn con nào?" |
| 2.4 Vực Thẳm | Khe nứt tím mở ra giữa sa mạc, người chơi bước vào | Ngôi làng quen thuộc nhưng tối đen, cửa sổ vẫn sáng; đánh nhau với chính cái bóng của mình | Nyx ngồi dưới ngọn hải đăng lộn ngược, đèn vụt sáng | "Bạn có mở cửa cho Nyx không?" |

## Lịch đăng cho một bản

| Ngày | Việc |
|---|---|
| −14 | Gửi duyệt sự kiện trong ứng dụng (chữ lấy từ `docs/store/`) |
| −7 | Đăng ảnh hé lộ: bóng của người hùng hoặc vùng đất mới |
| −3 | Đăng video 15 giây |
| 0 | Phát hành, sự kiện hiện trên App Store, bắt đầu chạy quảng cáo |
| +3 | Tắt bản quảng cáo kém nhất, dồn tiền cho bản tốt nhất |
| +7 | Đọc đánh giá, ra bản vá nếu cần |

Chưa có số liệu thì nên chạy thử với ngân sách nhỏ, mỗi bản quảng cáo một nhóm riêng. So sánh theo tỉ lệ người còn chơi ngày hôm sau, không chỉ theo giá mỗi lượt tải.
