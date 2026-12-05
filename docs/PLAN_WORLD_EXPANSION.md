# Mở rộng thế giới: 2 vùng mới + lộ trình theo cấp + bản đồ liền mạch

Bản đồ hiện tại: `docs/world_overview.png`. Bố cục mới: `docs/world_overview_plan.png`
(vẽ lại: `python3 tools/render_world_overview.py docs [--plan]`).

## Vấn đề
- Rừng Lam Vụ (Lv 1–8) đi bộ thẳng sang Đầm Lầy (28–42) và Đỉnh Tinh Tú (42–56), không chặn gì.
- Bờ Biển (12–26) nhảy thẳng ra Quần Đảo (56–70): khoảng trống 26–56 chỉ có 2 vùng.
- Bản đồ nhỏ/lớn đổi ảnh theo từng vùng → qua ranh giới thấy "cắt đôi".

## Lộ trình mới (đi bộ ── , thuyền/cổng - - -)
Làng → Rừng Lam Vụ (1–8) ── Làng ── Bờ Biển Hải Đăng (10–22)
- - thuyền Bến Hải Phong → Đầm Lầy Sương Mực (22–32)
── lối mòn bắc → **Rừng Nấm Phát Quang (32–42)** [mới, rA_mushroom]
── đèo tây → Đỉnh Tinh Tú (42–50)
── đèo đông → **Đồng Tuyết Gió Bấc (50–60)** [mới, rB_snow]
- - tàu từ cảng băng → Quần Đảo Hải Tặc (60–70)
- - Cổng Sao → Thánh Điện Nhật Nguyệt (70–85) - - Cổng Bình Minh → Cao Nguyên Rồng Ngủ (85–100)

Bịt lối Rừng ↔ Đầm Lầy và Rừng ↔ Đỉnh núi (vách sương + biển chỉ đường). Mọi lối vào có
**chặn theo cấp**: cấp tối thiểu = cấp thấp nhất của vùng − 2; biển báo "Vùng cấp X–Y".

## Toạ độ (x, z, rộng, cao — mét)
| Vùng | bounds | Giáp |
|---|---|---|
| rA_mushroom | (-230, -325, 150, 180) | Đầm Lầy (nam), Đỉnh núi (đông, nới Đỉnh sang x = -80) |
| rB_snow | (80, -335, 180, 150) | Đỉnh núi (tây, nới Đỉnh sang x = 80) |

## Mỗi vùng mới (đầy đủ như vùng cũ)
- Địa hình riêng (layout + sinh chunk), cảnh quan, đường mòn, nước/băng, ánh sáng & sương riêng.
- 4 loại quái thường, 1 tinh anh, 1 boss (nhiều pha), 1 hầm ngục 4 phòng (+ boss hầm).
- 2 điểm lưu, 8 rương, 15 Tinh Thể Aether, NPC trại, bảng ủy thác, 3 dân Elf/Orc.
- Cốt truyện chính 3–5 nhiệm vụ chèn giữa chương, 3 nhiệm vụ phụ, Sổ Tay Quái Vật, thành tựu.
- Bản đồ vùng (ảnh nền), dịch 6 ngôn ngữ, test vùng + test chiến đấu.

### Rừng Nấm Phát Quang (Lv 32–42)
Nấm khổng lồ phát sáng (dựng bằng code: thân + mũ toon, phát quang xanh/tím), bào tử trôi, rễ cây,
hồ nước đen. Quái: Người Nấm, Slime Bào Tử, Giáo Đồ Đội Nấm, Nhện Bóng (ghép bộ phận).
Tinh anh: Hộ Vệ Mũ Đỏ. Boss: Nữ Hoàng Nấm Phát Quang. Hầm: Hang Bào Tử.

### Đồng Tuyết Gió Bấc (Lv 50–60)
Đồng tuyết, cây trụi phủ tuyết, làng bỏ hoang phủ băng, hồ đóng băng, bão tuyết.
Quái: Sói Tuyết, Xương Băng, Slime Băng, Người Tuyết. Tinh anh: Hiệp Sĩ Băng. Boss: Vua Người Tuyết.
Hầm: Động Băng. Có cảng → tàu ra Quần Đảo.

## Cốt truyện / chương
Chương mới chèn sau Đầm Lầy (Rừng Nấm) và sau Đỉnh núi (Đồng Tuyết). Số chương hiển thị:
1 Làng/Rừng · 2 Bờ Biển · 3 Đầm Lầy · 4 Rừng Nấm · 5 Đỉnh Tinh Tú · 6 Đồng Tuyết · 7 Quần Đảo ·
8 Thánh Điện · 9 Cao Nguyên. Id nhiệm vụ cũ giữ nguyên (ch4_* vẫn là Đỉnh núi) để không vỡ save.

## Cấp quái (cân lại)
Bờ Biển 10–22 · Đầm Lầy 22–32 · Rừng Nấm 32–42 · Đỉnh núi 42–50 · Đồng Tuyết 50–60 · Quần Đảo 60–70.
Sau đó chạy `story_playthrough_test` để cân EXP nhiệm vụ.

## Bản đồ liền mạch
Một bản đồ thế giới ghép từ ảnh các vùng theo toạ độ thật: bản đồ nhỏ trượt liên tục qua ranh giới,
bản đồ lớn xem toàn thế giới (phóng to/thu nhỏ), sương khám phá chung.

## Thứ tự làm
1. Rừng Nấm (địa hình → cảnh → quái → boss → hầm → NPC/nhiệm vụ → bản đồ).
2. Đồng Tuyết (như trên, thêm cảng tàu).
3. Lộ trình mới: bịt lối Rừng, thuyền Bờ Biển → Đầm Lầy, lối đi bộ mới, chặn theo cấp, chỉ đường nhiệm vụ.
4. Cân cấp quái + chèn chương + cân EXP (chạy thử cốt truyện).
5. Bản đồ liền mạch.
6. Tối ưu FPS rừng trên iPhone (đang ~65 FPS khi máy ấm, mục tiêu > 70).
