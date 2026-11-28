# Plan mở rộng thế giới và nội dung

> Bổ sung và thay phần "vùng", "quái", "dungeon" trong `docs/PLAN_VERTICAL_SLICE.md` (M3, M4, M6, M7) bằng lộ trình chi tiết.
> Ngày lập: 2026-11-28.

## 1. Hiện trạng

| Hạng mục | Hiện tại | Vấn đề |
|---|---|---|
| Thế giới mở | **54 × 54 m**, đi hết chiều ngang trong ~10 giây; mặt phẳng | Quá nhỏ, không có gì để khám phá |
| Cách dựng | Làng + nghĩa địa dựng bằng code trong `prototype/prototype_main.gd` (2041 dòng) | Mỗi vùng mới làm file phình thêm, không dựng tay được |
| Dungeon / map phụ | 1 phòng đấu boss ở `DUNGEON_ORIGIN (0,0,-160)` | Chỉ có một nơi để đi |
| Quái | 4 loại, **toàn bộ là xương** (`bone_grunt`, `bone_guard`, `bone_rogue`, `bone_mage`) + 1 boss | Đơn điệu, đánh 5 phút là hết mới mẻ |
| NPC | Vài NPC đứng yên dùng model nhân vật người chơi | Làng không có sức sống |
| Cơ chế | Combo, né, 2 kỹ năng, chiêu cuối, quái có đòn báo trước | Không có lý do đổi cách đánh theo từng loại quái |
| Dữ liệu vị trí | Toạ độ viết cứng trong code và `data/quests.json` | Quest, bản đồ, minimap không dùng chung nguồn |

Plan này giải quyết bốn mảng cùng lúc: **thế giới rộng hơn**, **nhiều nơi để đi**, **quái và NPC đa dạng**, **cơ chế chiều sâu** (khắc chế thuộc tính là trụ cột).

---

## 2. Thế giới: các vùng mở

Một thung lũng ven biển bị sương Aether (sương lam) bao phủ. Mỗi chương mở thêm một vùng, các vùng nối liền, đi bộ xuyên suốt. Dungeon và map phụ là scene riêng, vào qua cổng (có màn loading).

```
                 N
        ┌───────────────────────┐
        │  R4 Đỉnh Tinh Tú      │   chương 4+ (Kim · Quang)
        │  núi, đài quan sát     │
  ┌─────┴──────┐  ┌─────────────┴─────┐
  │ R3 Đầm Lầy │  │ R1 RỪNG LAM VỤ    │   chương 1 (Mộc · Ám)
  │ Sương Mực  │──│ hố sao băng ★      │
  │ (Thổ · Ám) │  │ nghĩa địa, suối    │
  └────────────┘  │ cổng Hầm Hải Đăng  │
                  └──┬────────────┬───┘
            ┌────────┴──┐   ┌─────┴──────────────┐
            │ R0 LÀNG    │   │ R2 BỜ BIỂN         │   chương 2 (Thủy · Kim)
            │ LAM VỤ     │───│ HẢI ĐĂNG           │
            │ (hub)      │   │ vách đá, xác tàu   │
            └────────────┘   └────────────────────┘
```

| Vùng | Chương | Kích thước | Thuộc tính chủ đạo | Nội dung chính | Mốc nhìn từ xa |
|---|---|---|---|---|---|
| R0 Làng Lam Vụ | 1 | 70 × 70 m | — | Hub: Eira, cửa hàng, lò rèn, nhà trọ, bảng nhiệm vụ | Tháp chuông |
| **R1 Rừng Lam Vụ** | 1 | **160 × 160 m** | Mộc, Ám | Hố sao băng (nơi tỉnh dậy), nghĩa địa, trại sơn tặc, suối, cổng Hầm Hải Đăng | Hố sao băng phát sáng lam |
| R2 Bờ biển Hải Đăng | 2 | 160 × 120 m | Thủy, Kim | Vách đá, bãi cát, xác tàu, làng chài bỏ hoang, hải đăng tắt lửa | Hải đăng |
| R3 Đầm Lầy Sương Mực | 3 | 140 × 140 m | Thổ, Ám | Đầm lầy, nhà sàn giáo phái, cây chết khổng lồ | Cây chết khổng lồ |
| R4 Đỉnh Tinh Tú | 4+ | 140 × 120 m | Kim, Quang | Đường núi, đài quan sát, tàn tích Aether | Đài quan sát |

Tổng khi đủ 5 vùng ≈ **450 × 400 m**, cỡ hợp lý cho một người làm và cho điện thoại tầm trung. Mỗi vùng thiên về hai thuộc tính, nên người chơi phải chuẩn bị đồ và đội hình khác nhau khi sang vùng mới.

### 2.1 Nguyên tắc thiết kế vùng
- **Mật độ:** cứ 30–40 m (20–30 giây đi bộ) có một thứ đáng dừng lại: rương, quái, NPC, câu đố, cảnh đẹp, cổng map phụ.
- **Mốc định hướng:** đứng ở đâu cũng thấy ít nhất một mốc lớn.
- **Đường dẫn mềm:** đường mòn, suối, hàng rào dẫn về mục tiêu chính; đường rẽ phụ dẫn tới phần thưởng.
- **Ranh giới tự nhiên:** vách đá, nước sâu, rừng rậm, sương dày. Không có tường vô hình lộ liễu.
- **Mỗi vùng R1–R4 có:**
  - 3 waypoint (dịch chuyển nhanh).
  - 10–15 rương, chia ba loại: thường, ẩn, câu đố.
  - 4–5 trại quái và 2 quái tinh anh lang thang.
  - 3 câu đố môi trường dùng thuộc tính (mục 6.4).
  - 1 điểm ngắm cảnh, mở bản đồ khu đó.
  - 2–3 nhiệm vụ phụ, 1 vật phẩm sưu tầm.
  - **3–4 cổng map phụ** (mục 3).
- **Cấp độ:** R1 cấp 1–10, R2 cấp 8–18, R3 cấp 16–26, R4 cấp 24–35. Cấp quái theo spawn zone.

---

## 3. Dungeon và map phụ

Mỗi vùng có nhiều loại "nơi để đi". Mọi map phụ dựng từ **thư viện phòng dùng lại** làm bằng KayKit Dungeon (211 model), Halloween, Forest và Resources. Mỗi phòng là một scene mẫu có điểm nối cửa chuẩn. Ghép phòng theo danh sách trong `data/world/dungeons.json`, nên tạo thêm map gần như chỉ là viết dữ liệu.

| Loại | Quy mô | Lặp lại? | Mục đích | Phần thưởng |
|---|---|---|---|---|
| **Dungeon cốt truyện** | 5–7 phòng, câu đố, boss | Không | Kết thúc chương | Vật phẩm cốt truyện, đồ hiếm |
| **Dungeon phụ** | 4–5 phòng, boss phụ | Không | Nhiệm vụ phụ, lore | Đồ hiếm, công thức rèn |
| **Hang động** | 1–3 phòng | Không | Khám phá nhanh, rương ẩn | Rương, nguyên liệu |
| **Đền thử thách** | 1 phòng | Không | Một câu đố hoặc một thử thách combat (hạ quái dưới 60 giây, không bị đánh trúng…) | Mảnh Aether (tăng máu/năng lượng) |
| **Bí cảnh nguyên tố** | 3 tầng ngắn | **Có**, giới hạn lượt mỗi ngày trong game | Farm. Quái chỉ một thuộc tính, mỗi tầng có một "luật" (sàn băng trơn, mưa làm Ướt…) | Ngọc nguyên tố, nguyên liệu nâng cấp |
| **Trường đấu** | 1 sân, 10 đợt quái | **Có** | Thử build, bảng điểm cá nhân | Tiền, danh hiệu |
| **Hầm boss tuần** | 1 phòng boss khó | **Có**, mỗi tuần | Endgame nhẹ | Đồ hiếm nhất |

### 3.1 Danh sách map phụ theo vùng (giai đoạn đầu)

| Vùng | Map | Loại | Boss / điểm nhấn |
|---|---|---|---|
| R1 | **Hầm Hải Đăng** | Cốt truyện ch.1 | Vệ Binh Aether (đã có), mở rộng thành 6 phòng + câu đố |
| R1 | Hầm Mộ Nghĩa Địa | Dungeon phụ | Lão Đào Mộ: triệu hồi xương, thuộc tính Ám |
| R1 | Hang Sơn Tặc | Hang động | Thủ lĩnh sơn tặc (tinh anh) |
| R1 | Đền Rễ Cổ | Đền thử thách | Câu đố đốt dây leo (Hỏa khắc Mộc) |
| R1 | Bí cảnh Mộc | Bí cảnh | Quái Mộc, sàn mọc gai |
| R0 | Trường đấu làng | Trường đấu | 10 đợt quái hỗn hợp |
| R2 | **Tháp Hải Đăng** | Cốt truyện ch.2 | Leo 5 tầng, boss Người Gác Đèn Sa Ngã (Kim) |
| R2 | Xác Tàu Chìm | Dungeon phụ | Thuyền Trưởng Chết Đuối (Thủy) |
| R2 | Hang Sóng | Hang động | Thuỷ triều lên xuống mở/đóng lối đi |
| R2 | Bí cảnh Thủy | Bí cảnh | Mưa làm Ướt liên tục, quái Kim gây Giật lan |

Đến hết chương 2 có **10 map phụ**, so với 1 phòng boss hiện tại. R3 và R4 theo cùng công thức.

---

## 4. Hệ thuộc tính và khắc chế (trụ cột cơ chế)

### 4.1 Năm hành + cặp Quang/Ám

Dùng **Ngũ Hành** vì người chơi Việt đã quen quy luật tương khắc, không cần giải thích dài. Bộ VFX đang có cũng phủ đủ các hành: Binbun Flame/Electric/DarkMagic/Status, Kenney tô màu, KayKit đá và lá.

```
        Kim (Lôi/Kim loại)
       ↗              ↘ khắc
   Hỏa                  Mộc
    ↑ khắc                ↓ khắc
   Thủy  ←── khắc ──   Thổ
```

- Kim khắc Mộc → Mộc khắc Thổ → Thổ khắc Thủy → Thủy khắc Hỏa → Hỏa khắc Kim.
- **Quang ↔ Ám** khắc nhau hai chiều. Quang là hành của Aether và của người chơi; Ám là hành của giáo phái và boss lớn.
- **Vô** (không thuộc tính): đòn thường của quái cơ bản, không khắc ai.

| Quan hệ | Hệ số sát thương | Hiển thị |
|---|---|---|
| Đánh vào hành bị mình khắc | ×1.5 | Số sát thương to, màu vàng, chữ "KHẮC CHẾ!" |
| Đánh vào hành khắc mình | ×0.6 | Số xám, chữ "Kháng" |
| Cùng hành | ×0.8 | Số bình thường |
| Quang ↔ Ám | ×1.5 cả hai chiều | Như khắc chế |

### 4.2 Trạng thái nguyên tố

Mỗi đòn có thuộc tính để lại **dấu** trên mục tiêu trong 6 giây:

| Hành | Dấu | Tác dụng riêng |
|---|---|---|
| Hỏa | Bỏng | Mất máu theo thời gian |
| Thủy | Ướt | Chậm 15%, dễ bị Giật |
| Kim | Tích điện | Đủ 3 lần thì choáng 1 giây |
| Mộc | Rễ quấn | Đứng yên 1,5 giây (quái tinh anh và boss miễn) |
| Thổ | Giáp đá | Quái được giáp; đòn nặng phá giáp gây choáng |
| Quang | Soi sáng | Lộ điểm yếu, nhận thêm 10% sát thương |
| Ám | Ăn mòn | Giảm hồi máu và giảm giáp |

### 4.3 Phản ứng (đánh hành B lên mục tiêu đang mang dấu hành A)

| Kết hợp | Phản ứng | Hiệu ứng |
|---|---|---|
| Thủy + Kim | **Điện lan** | Giật lan sang quái Ướt trong bán kính 4 m |
| Hỏa + Mộc | **Cháy lan** | Lửa lan qua cỏ và quái gần, đốt dây leo |
| Thủy + Hỏa | **Hơi nước** | Nổ hơi, quái bị mù (đánh trượt) 2 giây |
| Thổ + Thủy | **Bùn lầy** | Vùng bùn làm chậm 40% |
| Kim + Thổ | **Vỡ giáp** | Phá Giáp đá ngay lập tức, sát thương ×2 lần đó |
| Mộc + Thủy | **Sinh trưởng** | Người chơi hồi máu nhỏ |
| Quang + Ám | **Tịnh hoá** | Xoá mọi buff của quái, sát thương lớn |

### 4.4 Khiên nguyên tố

- Quái tinh anh và boss có thể mang **khiên một hành**, hiện thành vòng màu quanh thanh máu. Chỉ đòn khắc chế mới phá khiên nhanh; các hành khác gây 20%.
- Phá khiên làm quái choáng 3 giây và nhận thêm sát thương. Đây là khoảnh khắc "đã tay" chính của hệ thuộc tính.

### 4.5 Người chơi có thuộc tính từ đâu

- **Class có hành gốc**, quy định thuộc tính của kỹ năng. Năm class phủ đủ Ngũ Hành:

  | Class (`id`) | Hành gốc | Lý do |
  |---|---|---|
  | Lữ Khách Bóng Lam (`rogue`) | Thủy | Sương lam |
  | Hiệp Sĩ Aether (`knight`) | Kim | Giáp thép, phá giáp |
  | Pháp Sư Hải Đăng (`mage`) | Hỏa; nhánh KN2 "Tia Aether" là Quang | Ngọn lửa hải đăng |
  | Cung Thủ Lam Vụ (`ranger`) | Mộc | Rừng |
  | Cuồng Chiến Đất Nung (`barbarian`) | Thổ | Đất nung |
- **Ngọc khảm ở lò rèn:** đổi hành của đòn đánh thường. Nhờ đó mọi class đều xử lý được mọi loại quái nếu chuẩn bị đồ.
- **Đồ ăn và thuốc** tăng kháng một hành trong 10 phút. Nguyên liệu hái ở thế giới mở.
- **Sổ tay quái:** hạ đủ 5 con một loại thì ghi lại điểm yếu. Khi đó thanh máu của loại quái đó hiện icon hành khắc chế. Người chơi vừa có lý do săn quái, vừa được dạy hệ thống mà không cần hướng dẫn chữ.

### 4.6 Thuộc tính dùng trong khám phá

- **Hỏa:** đốt dây leo chắn lối, châm đuốc theo thứ tự để mở cửa.
- **Thủy:** dập lửa chắn đường, làm đầy chậu nước để nâng bệ.
- **Kim:** bắn vào cột thu lôi để cấp điện cho cửa, cầu.
- **Mộc:** làm mọc dây leo để leo lên chỗ cao.
- **Thổ:** dựng cột đá làm bậc hoặc chặn dòng nước.
- **Quang:** soi lộ rương và đường ẩn trong sương.

Mỗi đền thử thách và mỗi dungeon có ít nhất một câu đố kiểu này.

---

## 5. Quái: phát triển từ model có sẵn

### 5.1 Nguyên liệu đang có
- **4 model xương** KayKit: Minion, Warrior, Rogue, Mage.
- **6 model người** KayKit: Knight, Barbarian, Mage, Ranger, Rogue, Rogue_Hooded.
- **Vũ khí** KayKit: kiếm, rìu, cung, nỏ, dao, khiên, gậy phép.
- **Đạo cụ:** Dungeon (rương, thùng), Forest (gốc cây, đá), Resources (quặng, tinh thể), Halloween (bia mộ, quan tài, nến).
- **VFX:** Binbun (lửa, điện, ám, băng vỡ, nổ), Kenney (hạt tô màu được).

### 5.2 Cách nhân bản đa dạng (rẻ, không cần model mới)

| Kỹ thuật | Làm gì | Ví dụ |
|---|---|---|
| Đổi màu theo hành | Shader tô lại texture + viền phát sáng màu hành | Xương Lửa (đỏ cam), Xương Băng (lam trắng) |
| Đổi tỉ lệ | Phóng to ×1.6–2.2 làm tinh anh hoặc khổng lồ; thu nhỏ ×0.6 làm bầy đàn | Xương Khổng Lồ, Lũ Xương Con |
| Đổi vũ khí, phụ kiện | Gắn vũ khí và khiên khác lên xương tay, mũ, áo choàng | Xương Nỏ, Xương Khiên Tháp |
| Hào quang VFX | Lửa, điện, sương tím quấn quanh thân | Mọi biến thể nguyên tố |
| Ghép đạo cụ thành sinh vật | Lắp đá, gốc cây, tinh thể, rương thành thân quái, thêm chuyển động bằng code (tween, nảy, xoay) | Golem Đá, Người Cây, Tinh Thể Sống, Rương Bẫy |
| Thân bằng VFX | Quả cầu Binbun làm thân, bay lơ lửng | Hồn Lửa, Cầu Sét, Bóng Ma |
| Mesh thủ tục | Khối cầu bóp méo + shader toon, mắt là decal | Slime năm hành |

### 5.3 Bảng quái (đề xuất ~30 loại cho R0–R2)

| Họ | Loại | Vai trò | Hành | Model gốc |
|---|---|---|---|---|
| **Xương** (đã có 4) | Xương Lính / Lính Khiên / Đạo Tặc / Pháp Sư | Cận chiến / tanky / lao tới / đánh xa | Vô, Ám | Skeleton ×4 |
| | Xương Lửa, Xương Băng, Xương Sét | Biến thể nguyên tố, đòn để lại dấu | Hỏa / Thủy / Kim | Recolor + hào quang |
| | Xương Nỏ | Bắn xa, lùi khi bị áp sát | Vô | Minion + nỏ |
| | Xương Nổ | Chạy tới rồi tự nổ (có báo trước) | Hỏa | Minion ×0.8, thân đỏ |
| | Xương Khổng Lồ | Tinh anh, đòn dậm đất | Thổ | Warrior ×2 |
| | Pháp Sư Triệu Hồi | Hỗ trợ, gọi xương con, phải ưu tiên giết | Ám | Mage + áo choàng tím |
| | Lũ Xương Con | Bầy 6–8 con yếu | Vô | Minion ×0.6 |
| **Người** (mới) | Sơn Tặc Rìu | Cận chiến, combo 3 nhát | Vô | Barbarian, texture tối |
| | Sơn Tặc Cung | Đánh xa, núp sau vật cản | Kim | Ranger |
| | Sơn Tặc Dao | Ẩn thân, đánh lén từ sau | Ám | Rogue_Hooded |
| | Giáo Đồ Ám | Hồi máu và buff đồng đội | Ám | Mage, áo tím |
| | Hiệp Sĩ Sa Ngã | Tinh anh, đỡ đòn chính diện, phải đánh vòng sau | Kim | Knight, giáp đen |
| | Thủ Lĩnh Sơn Tặc | Tinh anh hang động | Thổ | Barbarian ×1.4 |
| **Nguyên tố** (mới) | Slime ×5 hành | Bầy, tách đôi khi chết | Theo hành | Mesh thủ tục |
| | Hồn Lửa | Bay, bắn cầu lửa | Hỏa | VFX fire_projectile |
| | Cầu Sét | Bay nhanh, nổ điện khi chạm | Kim | VFX lightning_ball |
| | Bóng Ma | Xuyên tường, chỉ đánh được khi có Quang | Ám | VFX evil_ball |
| **Sinh vật ghép** (mới) | Golem Đá | Tanky, Giáp đá | Thổ | Đá Forest/Resources |
| | Người Cây | Quấn rễ, hồi máu trên cỏ | Mộc | Gốc cây + cành Forest |
| | Tinh Thể Sống | Đứng yên, bắn tia, phản đòn khi có khiên | Quang | Tinh thể Resources |
| | Rương Bẫy | Giả làm rương, cắn khi mở | Vô | Rương Dungeon |
| | Giáp Rỗng | Bộ giáp tự đi, chỉ đánh được khi chưa phục hồi | Kim | Knight không đầu |
| **Biển** (R2) | Xương Chết Đuối | Ướt sẵn, kéo người chơi | Thủy | Skeleton + rong biển xanh |
| | Cua Đá | Mai cứng, chỉ hở khi giơ càng | Thổ | Ghép đá + tween |

### 5.4 Quái tinh anh có thuộc tính ngẫu nhiên

Mỗi quái tinh anh mang 1–2 thuộc tính ngẫu nhiên trong danh sách sau, hiện tên trên thanh máu:
- **Nhanh nhẹn:** tốc độ ×1.3.
- **Phản đòn:** phản 20% sát thương cận chiến.
- **Hút máu:** hồi máu bằng một phần sát thương gây ra.
- **Khiên nguyên tố:** mang khiên một hành (mục 4.4).
- **Triệu hồi:** gọi quái nhỏ khi máu xuống 50%.
- **Nổ khi chết:** để lại vùng nổ có báo trước.
- **Bất khuất:** hồi sinh một lần với 30% máu.

### 5.5 Boss (mỗi map có boss một con riêng)
- **Cách làm:** mỗi boss có 2–3 phase, mỗi phase 3–4 đòn có báo trước, ít nhất một **cơ chế riêng** phải hiểu mới thắng. Ví dụ Lão Đào Mộ chỉ bị thương khi đã phá bia mộ hồi máu; Người Gác Đèn mang khiên Kim, phải dùng Hỏa để phá.
- **Danh sách:** Vệ Binh Aether (đã có), Lão Đào Mộ, Thủ Lĩnh Sơn Tặc, Thuyền Trưởng Chết Đuối, Người Gác Đèn Sa Ngã, và boss tuần.

### 5.6 Hệ dữ liệu quái

- Tách `EnemySkills.DEFINITIONS` và danh sách archetype thành `data/enemies/*.json`. Mỗi loại khai báo: model, recolor, scale, vũ khí, hành, vai trò, chỉ số, danh sách kỹ năng, loot.
- **Vai trò AI** dùng chung state machine hiện có, thêm các hành vi: giữ khoảng cách, núp, hỗ trợ (hồi máu/buff), triệu hồi, tự nổ, bay, ẩn thân.
- Trại quái trộn vai trò (2 cận chiến + 1 đánh xa + 1 hỗ trợ), để người chơi phải chọn mục tiêu ưu tiên.

### 5.7 Nguồn model nên tải thêm (tuỳ chọn)

Nếu muốn có động vật và quái hình thù khác hẳn (dơi, nhện, sói, rồng nhỏ), nên tải thêm gói quái low-poly CC0 của Quaternius, cùng tác giả và cùng phong cách với Stylized Nature MegaKit. Kiểm tra license từng gói trước khi nhập. Không bắt buộc: bảng 5.3 làm được hoàn toàn bằng asset đang có.

---

## 6. NPC: đa dạng và có sức sống

| Kỹ thuật | Chi tiết |
|---|---|
| **Biến thể ngoại hình** | 6 model người × texture recolor (áo, tóc) × tỉ lệ (trẻ em ×0.75, người to ×1.15) × phụ kiện (mũ, giỏ, búa, cần câu từ kit Furniture/RPG Tools/Resources) → hàng chục NPC khác nhau |
| **Hoạt động tại chỗ** | Dùng KayKit Character Animations: rèn ở lò, quét sân, ngồi ghế, câu cá, gánh hàng, trẻ con chạy vòng |
| **Lịch ngày đêm** | Ban ngày ở chợ/ruộng, tối về nhà trọ (khi có chu kỳ ngày đêm W6) |
| **Câu nói ngẫu nhiên** | Bong bóng chữ ngắn khi người chơi đi ngang, đổi theo tiến độ cốt truyện |
| **Vai trò** | Giao nhiệm vụ; bán thuốc / vũ khí / ngọc; lò rèn khảm ngọc; người dạy (đặt lại điểm kỹ năng); thương nhân lưu động theo đường; người kể chuyện (lore); lính gác cổng; hiệp hội thợ săn (nhận truy nã quái tinh anh) |
| **NPC ngoài làng** | Lữ khách cầu cứu giữa đường (sự kiện ngẫu nhiên), ẩn sĩ trong rừng dạy câu đố, ngư dân R2 |

Mục tiêu slice: R0 có **12–15 NPC** (hiện có vài người), trong đó 5–6 người có chức năng, phần còn lại tạo không khí.

---

## 7. Cơ chế bổ sung để tăng trải nghiệm

| Cơ chế | Mô tả | Ưu tiên |
|---|---|---|
| **Khắc chế thuộc tính** | Mục 4: hệ số, dấu, phản ứng, khiên | **Cao, làm đầu tiên** |
| **Né hoàn hảo** | Né đúng lúc trước đòn: chậm thời gian 1 giây, hồi năng lượng chiêu cuối | Cao |
| **Thanh choáng (poise)** | Đòn nặng và phá khiên làm đầy thanh choáng; đầy thì quái gục, nhận thêm sát thương | Cao |
| **Sổ tay quái** | Ghi điểm yếu, lore, số lượng đã hạ; mở icon khắc chế | Trung |
| **Ngọc khảm và rèn** | Khảm ngọc nguyên tố vào vũ khí, nâng cấp ngọc từ nguyên liệu bí cảnh | Trung |
| **Hái lượm, nấu ăn** | Thảo dược, quặng, cá; nấu món tăng kháng hoặc hồi máu | Trung |
| **Câu đố môi trường** | Mục 4.6 | Trung |
| **Truy nã quái tinh anh** | Bảng ở hiệp hội thợ săn, quái tinh anh có tên xuất hiện ở vị trí ngẫu nhiên | Trung |
| **Sự kiện thế giới** | Mưa sao băng ban đêm rơi mảnh Aether; đoàn sơn tặc cướp thương nhân | Thấp |
| **Thử thách, thành tựu** | Hạ boss không bị trúng đòn, khám phá 100% vùng… | Thấp |

---

## 8. Kỹ thuật thế giới

### 8.1 Cấu trúc thư mục

```
world/
  regions/r0_village/, r1_forest/, …   region.tscn, heightmap.png, splat.png, density_*.png, map_base.png
  rooms/                               thư viện phòng dungeon dùng lại
  shared/                              ground.gdshader, water.gdshader, waypoint.tscn, chest.tscn, …
  streamer/                            world_streamer.gd, chunk.gd
data/world/    regions.json, dungeons.json
data/enemies/  archetypes.json, skills.json, elites.json, loot.json
data/elements.json                     bảng khắc chế, dấu, phản ứng (chỉnh cân bằng không cần sửa code)
tools/world/   bake_terrain.gd, scatter.gd, render_world_map.gd, region_report.gd
```

### 8.2 Dữ liệu vùng (`data/world/regions.json`)

- **Mỗi vùng khai báo:** bounds, chunk, POI và spawn zone.
  - POI gồm `id`, `type`, `pos`, `name`, `unlock_flag`. Các loại POI: waypoint, chest, camp, npc, dungeon_gate, viewpoint, landmark, secret, shop, shrine.
  - Spawn zone gồm `pos`, `radius`, `enemy_table`, `level`, `max_alive`.
- **Ai đọc dữ liệu này:** quest trỏ tới POI bằng `id` thay vì toạ độ. Bản đồ, minimap, dịch chuyển nhanh và cổng map phụ cũng đọc từ đây.
- **Kiểm tra:** `tools/world/region_report.gd` kiểm tra POI nằm trên đất đi được, khoảng trống giữa các POI không quá 40 m, mọi quest target tồn tại.

### 8.3 Chunk và nạp dần

- Lưới chunk 32 × 32 m. `WorldStreamer` nạp các chunk trong bán kính 2 quanh người chơi và giải phóng chunk ngoài bán kính 3, dùng `ResourceLoader.load_threaded_request`.
- Sương Lam Vụ che mép xa. Cây cỏ đặt `visibility_range`, mốc lớn có model LOD thấp.

### 8.4 Địa hình, nước, cây cỏ

- **Địa hình:** mỗi vùng có `heightmap.png` (1 px = 0.5 m). Tool `@tool bake_terrain.gd` sinh mesh low-poly cho từng chunk, va chạm dùng `HeightMapShape3D`. Shader mặt đất kiểu toon đọc `splat.png` (cỏ/đất/đường/cát/đá).
  - Phương án dự phòng: plugin Terrain3D.
- **Nước:** shader nước toon dùng chung cho suối, hồ, biển R2.
- **Cây cỏ:** `MultiMeshInstance3D` theo chunk; tool `scatter.gd` rải kiểu Poisson-disk theo density map.
- **Asset:** KayKit Forest (đã có) và **Quaternius Stylized Nature MegaKit**. Gói này đã tải (`~/Downloads/Stylized Nature MegaKit[Standard].zip`), license **CC0** (đã kiểm tra, bản FREE 68/116 model), chưa nhập vào game.

### 8.5 Quái trong thế giới mở

- Spawn zone chỉ chạy khi chunk của nó được nạp. Quái có dây xích (leash): đuổi xa quá thì quay về và hồi máu.
- Mỗi chunk bake `NavigationRegion3D`; quái dùng `NavigationAgent3D` để đi vòng vật cản.

### 8.6 Lưu game (tương thích save cũ)

Lưu thêm: vùng và vị trí, mask khám phá từng vùng, rương đã mở, waypoint đã kích hoạt, câu đố đã giải, map phụ đã xong, sổ tay quái, lượt bí cảnh trong ngày.

### 8.7 Bản đồ

- Mỗi vùng có `map_base.png` chụp top-down. Lượt Codex hiện tại đang làm tool này cho làng; sẽ tổng quát hoá cho mọi vùng.
- Bản đồ có tab theo vùng, icon cổng map phụ, và hiện đã xong hay chưa. Chạm waypoint để dịch chuyển nhanh.

### 8.8 Ngân sách hiệu năng (đo trên máy thật, chỉnh sau M0)

| Chỉ số | Giới hạn |
|---|---|
| Draw call trong khung | ≤ 150 |
| Tam giác hiển thị | ≤ 250k |
| Quái hoạt động cùng lúc | ≤ 12 (xa hơn thì ngủ) |
| Nạp chunk trên luồng chính | < 4 ms/khung |
| Bộ nhớ | < 1 GB |
| FPS | ≥ 50 trên Android tầm trung |

---

## 9. Lộ trình

Chia ba **nhánh** chạy xen nhau: **T** thế giới, **C** cơ chế và quái, **D** dungeon và map phụ. Ước tính theo làm toàn thời gian.

| # | Giai đoạn | Nội dung | Ước tính | Xong khi |
|---|---|---|---|---|
| 1 | **T0 — Tách thế giới khỏi code** | Làng + nghĩa địa thành `region.tscn`; `regions.json`; quest dùng POI id | 3–4 ngày | Game chơi y như cũ, mọi test headless qua |
| 2 | **C1 — Hệ thuộc tính** | `elements.json`; hành cho đòn người chơi và quái; hệ số; dấu; 7 phản ứng; số sát thương "KHẮC CHẾ"; khiên nguyên tố cho boss hiện tại | 1,5 tuần | Test tự động xác nhận từng phản ứng; đánh boss bằng hành khắc chế nhanh hơn rõ rệt |
| 3 | **C2 — Dữ liệu quái + nhân bản biến thể** | Tách sang `data/enemies`; shader recolor + hào quang; scale; đổi vũ khí; 8 biến thể xương + 6 quái người | 1,5 tuần | 18 loại quái chạy được, mỗi loại nhìn và đánh khác nhau |
| 4 | **T1 — Hệ thống nền thế giới** | Streamer, terrain, shader đất/nước, scatter, nhập Nature MegaKit | 1,5 tuần | Vùng thử 160 × 160 m đi mượt, **đo FPS trên điện thoại thật** (cần M0) |
| 5 | **D1 — Thư viện phòng + Hầm Hải Đăng 6 phòng** | Phòng mẫu, `dungeons.json`, cửa khoá, câu đố thuộc tính, phòng thưởng | 1,5 tuần | Hầm Hải Đăng có 6 phòng chơi trọn vẹn tới boss |
| 6 | **T2 — Greybox + dựng cảnh R1** | Heightmap, POI, cây cỏ, mốc, suối, sương lam | 3 tuần | Đi theo quest không lạc, khám phá hết ~10 phút |
| 7 | **C3 — Quái nguyên tố + ghép + tinh anh** | Slime, hồn, golem, người cây, rương bẫy; thuộc tính tinh anh ngẫu nhiên; trại quái trộn vai trò | 1,5 tuần | R1 có ≥ 15 loại quái, 2 tinh anh lang thang |
| 8 | **D2 — Map phụ R1** | Hầm Mộ (boss Lão Đào Mộ), Hang Sơn Tặc, Đền Rễ Cổ, Bí cảnh Mộc, Trường đấu | 2 tuần | 5 map phụ chơi được, có mặt trên bản đồ |
| 9 | **C4 — NPC + cơ chế phụ** | 12–15 NPC làng, hoạt động tại chỗ, câu nói; né hoàn hảo; thanh choáng; sổ tay quái; khảm ngọc | 1,5 tuần | Làng có sức sống; sổ tay hiện điểm yếu sau 5 lần hạ |
| 10 | **T3 — Nội dung khám phá R1** | Waypoint, rương, câu đố môi trường, điểm ngắm cảnh, nhiệm vụ phụ, bản đồ đa vùng | 1,5 tuần | **Tiêu chí slice:** người lạ chơi R0 + R1 + Hầm Hải Đăng ~45 phút không cần hướng dẫn |
| 11 | **Chương 2** | R2 + Tháp Hải Đăng + Xác Tàu + Hang Sóng + Bí cảnh Thủy + quái biển | 4–5 tuần | Chương 2 chơi trọn vẹn |
| 12 | **T4 — Không khí** | Ngày đêm, lịch NPC, thời tiết, âm thanh môi trường | 1 tuần | Mỗi vùng có cảm giác riêng |

- **Slice (bước 1–10):** khoảng **16–18 tuần**. Dài hơn plan gốc 12–14 tuần vì phạm vi đã tăng: nhiều map, quái, cơ chế.
- **Có thể cắt nếu cần:** Trường đấu, hái lượm/nấu ăn, sự kiện thế giới, thuộc tính tinh anh ngẫu nhiên. Cắt mấy thứ này không làm hỏng vòng chơi chính.
- **Phụ thuộc:** T1 cần **M0** (build Android) để đo hiệu năng thật, nên làm M0 trước T1. C1 và C2 không phụ thuộc thế giới, làm được ngay sau T0.

---

## 10. Rủi ro

| Rủi ro | Cách giảm |
|---|---|
| Tách `prototype_main.gd` làm vỡ quest/dungeon/save | T0 giữ nguyên hành vi; chạy toàn bộ test headless sau mỗi bước; sao lưu |
| Hệ thuộc tính khó hiểu trên mobile | Icon hành to trên thanh máu, chữ "KHẮC CHẾ!", sổ tay quái tự dạy; khu đầu R1 chỉ có quái Mộc để người chơi thử Hỏa |
| Hệ số khắc chế làm lệch cân bằng | Mọi con số nằm trong `elements.json`; `combat_balance_test` mở rộng theo hành |
| Quái recolor nhìn "rẻ" | Mỗi biến thể đổi ít nhất 2 thứ: màu + hào quang, hoặc vũ khí, hoặc scale; mỗi loại có một hành vi riêng |
| Thế giới to nhưng trống | Quy tắc mật độ 30–40 m; `region_report.gd`; greybox đo thời gian đi trước khi trang trí |
| Tụt FPS khi đông quái + VFX | Giới hạn 12 quái hoạt động; đèn VFX đã giảm (`LIGHT_SCALE`); preset đồ hoạ |
| Khối lượng nội dung quá lớn cho một người | Thư viện phòng dùng lại, quái sinh từ dữ liệu, tool scatter; danh sách cắt giảm sẵn ở mục 9 |
| Style lệch giữa các gói asset | Chỉ dùng KayKit + Quaternius (cùng low-poly); shader và ánh sáng chung |

## 11. Cần chốt từ phía bạn

1. **Hệ thuộc tính Ngũ Hành + Quang/Ám** (đề xuất), hay bộ khác (ví dụ Lửa/Băng/Sét/Gió)?
2. **Hành gốc của class** như bảng ở mục 4.5 có ổn không?
3. **Kích thước R1:** 160 × 160 m.
4. **Thứ tự sau T0:** đề xuất làm **C1 hệ thuộc tính** trước, vì nó ảnh hưởng thiết kế mọi quái và map sau đó.
5. Có tải thêm gói quái low-poly (mục 5.7) không, hay chỉ dùng asset đang có.
