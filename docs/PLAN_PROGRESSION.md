# Thiết kế tiến trình & cơ chế dài hạn — Chronicles of Aether

Yêu cầu người dùng (2026-11-30): 40–60 giờ là quá ít; càng về sau lên cấp càng chậm. Cơ chế hiện tại (lên cấp + nâng kỹ năng) quá đơn giản. Muốn hệ kỹ năng theo nhóm/cây kiểu "Where Winds Meet": ngoài kỹ năng gốc, nâng kỹ năng X tới cấp mốc thì mở khoá kỹ năng chủ động/bị động khác; cộng thêm nhiều tính năng để kéo dài giờ chơi.
Nguyên tắc: game offline một người chơi → KHÔNG dùng thể lực/năng lượng giới hạn theo ngày hay cơ chế ép nạp tiền. Kéo dài bằng chiều sâu (build, khám phá, sưu tầm, thử thách), không bằng cày lặp vô nghĩa.

## 1. Mục tiêu thời lượng
| Giai đoạn | Cấp | Giờ chơi mục tiêu (cộng dồn) | Cảm giác |
|---|---|---|---|
| Khởi đầu | 1–30 | ~20 h | Lên cấp nhanh, mở cơ chế liên tục |
| Trung kỳ | 30–60 | ~70 h | Build bắt đầu định hình, võ học thứ 2–3 |
| Hậu kỳ | 60–90 | ~150 h | Đột phá khó, tâm pháp cao cấp |
| Đỉnh | 90–100 | ~220 h | Mỗi cấp là một cột mốc |
| Hậu cấp 100 | Tu Vi ∞ | 300 h+ | Tháp thử thách, khe nứt Aether, sưu tầm 100% |

- Đường cong EXP: `exp_to_next(L) = round(150 + 40·L + 6·L² + 0.0021·L^4.2)` (Codex tinh chỉnh để khớp bảng giờ chơi bằng mô phỏng EXP/giờ: quái đúng vùng + quest + dungeon). Kèm `tools/progression_sim.gd` in bảng giờ chơi theo cấp.
- Quái thấp hơn người chơi ≥ 6 cấp cho EXP giảm dần tới 10% → buộc tiến vùng mới thay vì cày chỗ cũ.
- **Cảnh giới & Đột phá**: mỗi 10 cấp (10, 20, …, 90) EXP bị chặn ở trần cảnh giới; muốn qua phải làm **Thử thách đột phá** (đánh một trận solo với "tâm ma"/boss mini có cơ chế riêng + nộp vật phẩm cảnh giới rơi ở vùng tương ứng). 10 cảnh giới có tên (Phàm Thể → Ngưng Khí → … → Aether Thánh Cảnh). Đột phá thưởng: điểm Kinh Mạch, ô tâm pháp, mở bậc võ học.
- **Tu Vi (sau cấp 100)**: EXP tiếp tục đổ vào cấp Tu Vi vô hạn, mỗi cấp cho 1 điểm Tu Vi (chỉ số nhỏ, có trần mềm).

## 2. Võ Học (nhóm kỹ năng theo vũ khí) — thay cây kỹ năng phẳng
- Mỗi lớp có **3 Võ Học** (vd Hiệp sĩ: Kiếm Khiên Thủ Hộ / Trường Thương Phá Trận / Chuỳ Thánh Quang; Pháp sư: Hoả Thuật / Băng Lam / Aether Tinh Tú; …). Trang bị 2 Võ Học cùng lúc (chính + phụ), đổi trong trận có **đòn chuyển thế** (switch attack) và bonus nối combo.
- Mỗi Võ Học = đồ thị ~12–14 nút: 2 chủ động gốc + 1 tối thượng gốc, còn lại **mở khoá theo điều kiện nâng cấp**:
  - "Nâng *Trảm Nặng* lên Lv5 → mở chủ động *Liên Trảm Tam Thức*"
  - "*Trảm Nặng* Lv8 + *Địa Chấn* Lv5 → mở bị động *Dư Chấn*"
  - "Kỹ năng X Lv10 → **Biến thức**: chọn 1 trong 2 biến thể (vd hoả cầu nổ lan / hoả cầu xuyên thấu)" — lựa chọn đổi được ở NPC tốn vàng.
  - Một số nút yêu cầu điều kiện ngoài: hạ boss vùng, nhặt **Bí Kíp** tàn quyển (rơi dungeon, rương ẩn, NPC đố), đột phá cảnh giới.
- Tổng mỗi lớp: 3 × ~13 ≈ **40 kỹ năng** (≈ 15 chủ động, 18 bị động, 3 tối thượng, 4–6 biến thức), 5 lớp ≈ 200 kỹ năng.
- Kỹ năng lv tối đa 10 (bậc 6–10 cần **Võ Học Tâm Đắc** — vật phẩm nâng cấp kiếm từ dùng kỹ năng đó trong chiến đấu (thông thạo) + rơi đồ). → người chơi phải thực sự dùng kỹ năng để mở nhánh.
- Thông thạo Võ Học (mastery level 1–30, tăng khi đánh bằng võ học đó) mở ô kỹ năng, chỉ số vũ khí.
- UI: tab "Võ Học" — chọn võ học bên trái, đồ thị nút ở giữa (đường nối, khoá + điều kiện hiển thị rõ), chi tiết bên phải; ô trang bị 4 chủ động + 1 tối thượng mỗi võ học.

## 3. Tâm Pháp (bị động sưu tầm)
- Sách tâm pháp tìm được khi khám phá/boss/quest/thương nhân hiếm (~40 quyển). 4 ô (mở thêm qua đột phá, tối đa 6).
- Mỗi quyển bậc 1–6, nâng bằng trang trùng/"Tâm Pháp Tàn Trang"; bậc 2/4/6 mở hiệu ứng đặc biệt (vd "đỡ đòn hoàn hảo hồi 5% mana", "đòn chí mạng để lại dấu hành Hoả").
- **Cộng hưởng**: 2–3 quyển cùng hệ (Cương / Nhu / Ảo / Nguyên tố) trang bị cùng lúc kích hoạt bonus bộ.

## 4. Bí Thuật (kỹ năng khám phá — metroidvania nhẹ)
Học từ NPC, câu đố, đền thờ; dùng ngoài chiến đấu (một số có dùng trong trận):
- Khinh Công (nhảy đôi/lướt trên không), Lướt Thuỷ (đi trên nước ngắn), Hoả Ấn (đốt bụi gai chặn đường), Thổ Ấn (dựng bậc đá), Linh Nhãn (thấy rương/vết ẩn), Thuần Thú (cưỡi/gọi thú), Khai Khoá (rương khoá cao cấp).
- Vùng cũ có khu vực/rương chỉ vào được khi có bí thuật sau → quay lại vùng cũ có ý nghĩa.

## 5. Kinh Mạch (bảng chỉ số)
- Bảng 8 mạch × ~40 huyệt (≈ 320 nút) chỉ số nhỏ + 8 "đại huyệt" hiệu ứng lớn ở cuối mỗi mạch. Điểm từ lên cấp, đột phá, thành tựu, sưu tầm Tinh Thể Aether (mỗi vùng 40–60 viên giấu khắp map).

## 6. Trang bị sâu hơn
- Tinh luyện +0 → +15 (từ +10 có tỉ lệ, không mất đồ — chỉ mất nguyên liệu), lỗ ngọc (ngọc hành từ đợt 12), dòng phụ ngẫu nhiên + đổi dòng (reforge), set 2/4 món theo vùng, vũ khí huyền thoại có chuỗi nhiệm vụ riêng, nâng tier (đợt 12).

## 7. Nội dung kéo dài khác
- **Đời sống**: câu cá (bộ Fish của Food pack + cần câu), nấu ăn (có), hái lượm/khai thác (có điểm đào), luyện đan (thuốc/buff), chế tạo đồ (Fantasy Props đe/bàn).
- **Nhà riêng**: một mảnh đất ở làng, xây/mở rộng bằng Medieval Village MegaKit, bày nội thất Fantasy Props; buff nghỉ ngơi, kho đồ, trưng chiến lợi phẩm/boss trophy.
- **Danh vọng phe**: 4 phe R2 (xanh dương/vàng/đỏ/xanh lá) + phe các vùng sau; bảng nhiệm vụ truy nã/ủy thác theo phe, cấp danh vọng mở cửa hàng/bí kíp.
- **Đồng hành**: Lyra/Kael/Nyx — độ thân thiết, nhiệm vụ cá nhân, gọi hỗ trợ trong trận.
- **Sưu tầm**: Bestiary (giết đủ N con mỗi loại → chỉ số vĩnh viễn + lore), sách truyện, bản đồ kho báu, danh hiệu, thành tựu.
- **Endgame**: Tháp Thử Thách 100 tầng (modifier mỗi tầng), Khe Nứt Aether (dungeon ngẫu nhiên ghép từ module Modular Temple/Dungeon + modifier + phần thưởng tâm pháp/bí kíp), boss thế giới, **Cấp Thế Giới** (World Level 1–8 tăng độ khó + chất lượng đồ), NG+.

## 8. Lộ trình triển khai
| Đợt | Nội dung |
|---|---|
| 14 (tiếp) | Đường cong mới + Cảnh giới/Đột phá + Tu Vi; Võ Học (3/lớp, đồ thị mở khoá, thông thạo, biến thức) + UI; Tâm Pháp (khung + 12 quyển đầu); Bí Thuật khung + Khinh Công + Hoả Ấn; hoàn tất pack C và R3 đang dở |
| 15 | Kinh Mạch, Tinh Thể Aether (R1–R3), trang bị tinh luyện/reforge/set, câu cá + luyện đan, R4 |
| 16 | Nhà riêng, danh vọng phe + bảng ủy thác, đồng hành, Bestiary bonus, R5 |
| 17 | Tháp Thử Thách, Khe Nứt Aether, World Level, R6 |
| 18 | R7 + boss rồng, NG+, cân bằng tổng bằng `progression_sim` |
