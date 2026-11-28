# Định hướng gameplay và cốt truyện

Cập nhật: 2026-11-27

## 1. Tầm nhìn cần khóa

`Chronicles of Aether` là action RPG offline trên mobile, thiên về cốt truyện, camera 3/4 cố định và nhân vật chibi KayKit.

Người chơi vào vai một Lữ Khách rơi xuống rừng Lam Vụ, mất ký ức và mang theo một mối liên hệ bất thường với Aether. Eira, người giữ cổng, là nhân vật dẫn đường đầu tiên. Chương 1 phải đưa người chơi từ lúc tỉnh dậy đến khi mở được dungeon và hạ boss, thay vì chỉ dừng ở nhiệm vụ hạ ba bộ xương.

Ba trụ cột trải nghiệm:

1. **Khám phá có mục đích** — mỗi khu vực giải thích vì sao người chơi phải đi tới đó.
2. **Chiến đấu có nhịp** — người chơi đọc báo trước, chọn đánh thường, kỹ năng, né và dùng địa hình.
3. **Phần thưởng làm thay đổi cách chơi** — trang bị, kỹ năng và vật phẩm phải mở ra lựa chọn mới.

## 2. Vòng lặp chơi chính

```text
Nhận mục tiêu từ NPC
  -> đi tới khu vực được đánh dấu
  -> quan sát và chiến đấu
  -> thu thập vật phẩm / manh mối
  -> quay về hoặc mở đường mới
  -> hội thoại / nâng cấp / trang bị
  -> mở đoạn truyện kế tiếp
```

Mỗi nhiệm vụ cần trả lời được ba câu hỏi trong HUD hoặc hội thoại:

- Đang cần làm gì?
- Vì sao phải làm việc đó?
- Làm xong sẽ mở ra điều gì?

## 3. Chương 1 đề xuất — Kẻ Rơi Từ Sao

### Beat 1 — Tỉnh dậy giữa vệt sao băng

- Mở đầu bằng một đoạn ngắn cho thấy Lữ Khách rơi xuống rừng Lam Vụ.
- Người chơi học di chuyển, đánh thường và nhặt vật phẩm.
- Một mảnh Aether phản ứng với nhân vật rồi tắt.

### Beat 2 — Gặp Eira ở cổng làng

- Eira giải thích rừng đang có hiện tượng bộ xương trồi lên từ nghĩa địa.
- Nhiệm vụ đầu tiên là kiểm tra nghĩa địa, không chỉ hiện một bộ đếm giết quái.
- HUD hiển thị điểm đến và lý do nhiệm vụ.

### Beat 3 — Nghĩa địa Lam Vụ

- Người chơi gặp ba loại tình huống nhỏ gồm bộ xương thường, quái đánh xa và vòng cảnh báo.
- Hạ quái để lấy mảnh xương / quặng và tìm dấu vết Aether.
- Khi đủ manh mối, một đoạn hội thoại ngắn giải thích bộ xương đang bị kéo dậy bởi tín hiệu từ dungeon.

### Beat 4 — Trở về làng

- Eira xác nhận dấu vết trùng với cổng dungeon.
- Người chơi nhận phần thưởng đầu tiên và được giới thiệu cửa hàng, lò rèn, trang bị và nâng kỹ năng.
- Kiếm Lam Vụ phải có lý do xuất hiện trong truyện, ví dụ được rèn từ mảnh Aether thu được.

### Beat 5 — Mở cổng dungeon

- Cổng chỉ mở khi nhiệm vụ nghĩa địa đã hoàn thành và người chơi nói chuyện lại với Eira.
- Hiện mục tiêu mới rõ ràng là `Vào Hầm Hải Đăng`.
- Trước cổng có điểm lưu và màn hình xác nhận vào dungeon.

### Beat 6 — Dungeon và boss chương 1

- Dungeon gồm 5–7 phòng ngắn, mỗi phòng dạy một quy tắc.
- Phòng cuối có boss gác mảnh Aether, có ít nhất hai pha và báo trước đòn rõ ràng.
- Hạ boss kích hoạt cutscene, xác nhận chương 1 hoàn thành và mở chương 2 `Hải Đăng Tắt Lửa`.

## 4. Vai trò của hệ thống hiện có

| Hệ thống | Vai trò trong trải nghiệm |
|---|---|
| Đánh thường / né | Nhịp chiến đấu cơ bản, dùng để học khoảng cách và báo trước đòn |
| KN1 Nhát Chém Sao Rơi | Công cụ áp sát mục tiêu đơn và phá nhịp quái |
| KN2 Lốc Xoáy Lưỡi Dao | Công cụ dọn nhóm, buộc người chơi áp sát và quản lý vị trí |
| Chiêu cuối | Phần thưởng cho việc gom nhóm quái hoặc xử lý pha boss |
| Trang bị | Cho cảm giác tiến bộ sau nhiệm vụ, không phải màn hình độc lập |
| Rèn / cửa hàng | Quyết định sử dụng quặng và vàng trước dungeon |
| Nhiệm vụ | Dẫn đường xuyên suốt, mở cổng và các mốc truyện |
| Hội thoại Eira | Giải thích mục tiêu, phản hồi kết quả, mở bước tiếp theo |

## 5. Những điểm prototype hiện đang lệch hướng

- Nhiệm vụ bộ xương chưa nối thành chuỗi `nhận nhiệm vụ -> điều tra -> quay về -> mở dungeon`.
- Cổng dungeon hiện mới là cảnh trang trí, chưa phải điểm tiến triển.
- Reward, trang bị và skill tree chưa được giới thiệu tại đúng thời điểm người chơi cần chúng.
- UI hiển thị nhiều chỉ số nhưng chưa giải thích quyết định nào chúng hỗ trợ.
- VFX đang được làm trước khi chốt nhịp animation và mục đích chiến đấu của từng kỹ năng.
- Chương 1 trong `data/chapters.json` và prototype chưa dùng chung một trạng thái tiến trình rõ ràng.

## 6. Kế hoạch triển khai theo thứ tự

### P0 — Khóa thiết kế

- Tạo bảng trạng thái chương 1 gồm `intro`, `quest_active`, `graveyard_cleared`, `return_to_eira`, `dungeon_unlocked`, `boss_cleared`.
- Viết lại mục tiêu và phần thưởng của từng bước thành dữ liệu thay vì rải trong `prototype_main.gd`.
- Chốt tên vật phẩm, manh mối, boss và lý do cốt truyện của từng phần thưởng.

### P1 — Làm cho prototype chơi thành một chuyến đi

- Thêm mục tiêu dẫn đường tới nghĩa địa và phản hồi khi vào đúng khu vực.
- Tách rõ hoàn thành nhiệm vụ và nhận thưởng.
- Cho Eira mở bước tiếp theo sau khi người chơi quay lại nói chuyện.
- Khóa / mở cổng dungeon bằng trạng thái nhiệm vụ.
- Lưu và tải toàn bộ trạng thái chương 1.

### P2 — Xây dungeon tối thiểu

- Tạo scene dungeon riêng với điểm vào, điểm lưu, 5–7 phòng và lối ra.
- Mỗi phòng có một mục tiêu nhỏ như dọn quái, né bẫy hoặc tìm chìa khóa.
- Thêm boss có state machine, phase, telegraph và phần thưởng liên quan đến chương 2.

### P3 — Đồng bộ combat với thiết kế

- Chốt thời lượng wind-up, active frame, recovery và cooldown cho từng kỹ năng.
- KN1 tập trung vào áp sát và đánh trúng mục tiêu đơn.
- KN2 tập trung vào kiểm soát không gian quanh người chơi.
- Chiêu cuối tập trung vào khoảnh khắc kết thúc một nhóm quái hoặc một phase boss.
- Sau khi nhịp chơi đúng mới tinh chỉnh VFX, camera shake và hit-stop.

### P4 — UI theo ngữ cảnh

- HUD ưu tiên mục tiêu hiện tại, điểm đến, tiến độ và trạng thái nhận thưởng.
- Màn hình trang bị giải thích món đồ giúp người chơi chuẩn bị cho thử thách kế tiếp.
- Màn hình kỹ năng hiển thị vai trò kỹ năng và thời điểm nên dùng.
- Cooldown dùng số nguyên đếm lùi ở giai đoạn cuối, vòng quét và pulse chỉ hỗ trợ đọc nhanh.

### P5 — Kiểm tra người chơi mới

- Một người chưa biết dự án phải hiểu mục tiêu đầu tiên mà không cần giải thích ngoài game.
- Người chơi phải biết quay lại Eira sau khi hoàn thành nghĩa địa.
- Người chơi phải biết cổng dungeon đã mở vì lý do gì.
- Người chơi phải nhận ra khác biệt giữa đánh thường, KN1, KN2 và chiêu cuối.
- Chạy smoke, test combat, test save và một lượt chơi có cửa sổ từ đầu tới boss.

## 7. Tiêu chí hoàn thành vertical slice

- Chơi liên tục khoảng 30 phút từ mở đầu đến hạ boss chương 1.
- Không có bước tiến triển nào chỉ phụ thuộc vào việc người chơi tự đoán.
- Mọi phần thưởng quan trọng đều gắn với một mốc truyện hoặc quyết định chuẩn bị.
- Có thể lưu giữa hub, nghĩa địa và dungeon rồi tải lại đúng trạng thái.
- Người chơi hiểu mục tiêu tiếp theo qua hội thoại hoặc HUD mà không cần tài liệu bên ngoài.

## 8. Việc nên làm tiếp theo

1. Chốt P0 bằng một file dữ liệu nhiệm vụ/chương 1.
2. Nối Eira, nhiệm vụ nghĩa địa và cổng dungeon vào cùng trạng thái tiến trình.
3. Viết flow test cho hành trình từ nhận nhiệm vụ đến mở dungeon.
4. Sau khi flow chạy đúng mới tiếp tục chỉnh VFX, container trang bị và các màn hình phụ.

Phần mở rộng hệ thống và thiết kế skill tree được ghi tại `.plans/system-expansion-and-skill-tree.md`.
