# MASTER PLAN — Cốt Truyện, Day 0 & Retention (Đợt A · Đợt B · Đợt C)

**Dự án**: Chronicles of Aether (Godot 4.7.2 · Forward Mobile · Branch `r0-village-rebuild`)  
**Mục tiêu KPI thương mại Mobile ARPG**:
- **Day 0**: Time to First Combat **< 30 giây**, hoàn thành Boss Chương 1 đạt **> 45%** người chơi mới.
- **D1 Retention**: **> 40%** (nhờ Đợt A).
- **D7 Retention**: **> 18%** (nhờ Đợt A + Đợt B).
- **D30 Retention**: **12% – 18%+** (nhờ Đợt B + Đợt C).

---

## 0. LỊCH TRIỂN KHAI & ĐIỀU KIỆN CHUYỂN ĐỢT (WHEN TO RUN WHAT)

> **Nguyên tắc vàng**: Không chạy dàn trải 16 hạng mục cùng lúc. Mỗi đợt phải **chạy test xanh + build thử + nghiệm thu bằng ảnh/video** rồi mới qua đợt kế tiếp.

| Thứ tự | Giai đoạn | Thời điểm triển khai | Điều kiện mở khóa (Gate) | Mục tiêu sản phẩm |
|---|---|---|---|---|
| **0 (Đang làm)** | **Kỹ thuật nền (Giai đoạn 1 & 2)** (`.plans/claude-task-release-phase1-2.md`) | **NGAY BÂY GIỜ** | Đã có branch `r0-village-rebuild` sạch | Fix `npc_face`, nén nhạc `.ogg`, cắt `assets/` < 250 MB, lazy-load vùng boot < 4s, RAM < 260 MB. |
| **1** | **Đợt A — Day 0 & D1 Core (`#1, #2, #5, #6, #7, #8, #9`)** | **Ngay sau khi Giai đoạn 1 & 2 PASS** | Boot < 5s, gói < 250 MB, test headless 100% PASS | Đóng gói bản **Closed Beta / TestFlight / Android Internal Test** đầu tiên cho 20–50 người test thật để đo **Day 0 & D1**. |
| **2** | **Đợt B — Cốt truyện Lyra/Nyx, 5 Slot Nhân Vật & Endgame (`#3, #4, #10, #11, #12, #13, #14`)** | **Sau khi Closed Beta xác nhận D1 đạt ≥ 35% và không còn crash mobile** | Đợt A PASS + có dữ liệu phản hồi thật từ người chơi Closed Beta | Phát hành bản **Soft Launch (VN / SEA)** để đo **D7 (≥18%) & D14–D30**. |
| **3** | **Đợt C — Nâng Cấp Làng + Async LiveOps (`#15, #16`)** | **Trước Global Launch (khi Soft Launch giữ D7 ≥ 15%)** | Đợt B PASS + đã chốt pháp lý license 4 gói itch.io + Cloud account (Cloudflare Workers + D1) | Phát hành **Global Launch (App Store + Google Play)** với mục tiêu **D30 12–18%+** và doanh thu Season Pass. |

---

## ĐỢT A — DAY 0 & D1 CORE (7 HẠNG MỤC: `#1, #2, #5, #6, #7, #8, #9`)
**Thời điểm triển khai**: Ngay sau khi Claude xong `.plans/claude-task-release-phase1-2.md`.  
**Mục tiêu**: Biến 30 phút đầu thành trải nghiệm cuốn hút không điểm chết + tạo lý do quay lại vào Ngày 1.

### A1 (`#1`) — Rút gọn Intro + Nút "Thử chiêu" ở Màn Chọn Lớp
- **File chạm tới**: `prototype/ui/intro_cinematic.gd`, `prototype/prototype_entry.gd`, `prototype/ui/character_select.gd`.
- **Thay đổi cụ thể**:
  1. Trong `intro_cinematic.gd`: rút từ 6 shot (44s) xuống **3 shot cao trào (~15–18s tổng)**:
     - Shot 1 (5.5s): Hải Đăng Thiên Không & Sương Mực trườn lên (`intro_01`/`intro_02`).
     - Shot 2 (5.5s): Vì sao rơi lao xuống Rừng Lam Vụ (`intro_03`/`intro_04`).
     - Shot 3 (5.5s): Bạn mở mắt giữa cỏ cháy (`intro_06`).
  2. Trong `prototype_entry.gd`: **bỏ 2 trang chữ giấy da lặp ý `STORY_PAGES`** — kết thúc `IntroCinematic` nhảy thẳng vào `CharacterSelect`. (Cập nhật lại `tools/prototype_entry_test.gd` khớp luồng mới).
  3. Trong `character_select.gd`: thêm nút **"Thử chiêu"** ngay dưới bệ xoay 3D (`CharacterPreview`) → kích hoạt animation đánh/kỹ năng đặc trưng + hiệu ứng VFX mini của lớp đang chọn ngay trên bệ preview!

### A2 (`#2`) — Cảnh mở màn Hố Sao Băng (<30s vào đánh) + Progressive HUD
- **File chạm tới**: `prototype/prototype_main.gd`, `data/quests.json`, `prototype/rpg/character_stats.gd`.
- **Thay đổi cụ thể**:
  1. Khi `start_fresh == true` (Chơi mới): thay vì spawn giữa làng trống trơn, **spawn tại rìa Hố Sao Băng phía bắc cổng làng** (cách Eira ~28m), ngay trước mặt có **2 con Sói Lam Vụ / Xương nhỏ yếu (40 HP)** đang lao tới.
  2. Thêm quest mở màn `ch0_awakening` ("Ánh Sao Dưới Cỏ Cháy") trước `ch1_intro`:
     - Bước 1: Hạ 2 quái trước mặt (mở ngay giây thứ 5 của gameplay).
     - Bước 2: Nhặt mảnh Aether phát sáng → Eira bước tới dẫn vào cổng làng (`ch1_intro`).
  3. **Progressive HUD (`tutorial_stage` lưu trong `CharacterStats`, mặc định `99` cho save cũ để không ảnh hưởng người chơi cũ)**:
     - `stage 0` (giây 0–20): chỉ hiện **Joystick + nút Đánh thường + thanh HP** (ẩn KN1, KN2, Ulti, nhảy kép, ấn lửa, thú cưỡi, menu).
     - `stage 1` (sau khi đánh trúng 2 đòn): bật sáng **KN1 + Né** kèm pulse viền vàng nhẹ.
     - `stage 2` (sau khi gặp Eira): bật **Bình HP/Mana + nút Túi đồ + Bản đồ + Quest Tracker**.
     - `stage 3` (lên cấp 2 ở Nghĩa địa): bật **KN2 + Chiêu cuối (Ulti)**.
     - `stage 4+`: các nút phụ (Nhảy kép, Ấn lửa, Thú cưỡi) chỉ hiện khi nhân vật đã thực sự mở khóa tính năng đó!

### A3 (`#5`) — Power Spike 15 Phút Đầu (Trang Bị 1 Chạm + Mở Sớm Chiến Kỹ & Chòm Sao)
- **File chạm tới**: `prototype/prototype_main.gd`, `prototype/ui/character_menu.gd`, `data/quests.json`.
- **Thay đổi cụ thể**:
  1. **Toast "Trang bị ngay" (Quick-Equip Banner)**: Khi nhặt trang bị mới có chỉ số tổng tốt hơn đồ đang mặc (hoặc ô đang trống), hiện thẻ nhỏ gọn ở góc phải dưới 8 giây gồm icon + mũi tên xanh `+ATK/+HP` + nút **"Mặc ngay"** (1 chạm mặc luôn không cần mở túi!).
  2. **Mở Chiến Kỹ + Chòm Sao sớm ở cuối `ch1_return`**: Eira trao thêm **3 điểm kỹ năng + 1 điểm sao** và hiển thị 1 mũi tên/chấm sáng chỉ vào nút **Chiến Kỹ** → **Chòm Sao** để người chơi tự tay cộng điểm đầu tiên trước khi vào Hầm Hải Đăng.
  3. **Miễn phí cường hóa `+1` lần đầu** tại Lò Rèn Hagan (`side_forge_ore` hoặc `ch1_return`) để người chơi trải nghiệm ngay hệ thống rèn.

### A4 (`#6`) — Hành Trình 7 Ngày Sao Rơi (7-Day Starfall Milestones)
- **File mới**: `data/progression/seven_day_rewards.json`, `prototype/rpg/daily_systems.gd`, `prototype/ui/seven_day_popup.gd`.
- **Save schema** (trong `CharacterStats` hoặc mục `account` của `SaveSystem`): `first_play_date: String` (`YYYY-MM-DD`), `login_days_count: int`, `last_login_date: String`, `seven_day_claimed: Array[int]`.
- **Mốc thưởng**:
  - Ngày 1: `5x Đá Hồi Máu + 2x Trang Sách Cổ + 200 Vàng`.
  - Ngày 2: **Vũ khí Sử Thi (SR) đúng lớp nhân vật** (hook kéo D1 mạnh nhất).
  - Ngày 3: **Áo Choàng / Trang bị Rừng Lam SR + 2 Điểm Sao**.
  - Ngày 4: `3x Đá Tẩy Dòng + 500 Vàng`.
  - Ngày 5: **Mở khóa 1 Ấn Ký bậc 2 chọn trước**.
  - Ngày 6: `5x Trang Sách Cổ + 3x Mảnh Aether`.
  - Ngày 7: **Rương Chọn 2 Món Bộ Trang Bị SSR / Vũ Khí SSR theo lớp**.
- **UX**: Nút biểu tượng **"7 Ngày"** nhỏ cạnh hàng nút góc trên phải (chỉ hiện khi chưa nhận hết 7 ngày), có chấm đỏ khi có quà chờ nhận.

### A5 (`#7`) — Đèn Hải Đăng Tích Lũy Offline (Idle Lantern Chest)
- **File chạm tới**: `prototype/rpg/daily_systems.gd`, `prototype/world/regions/r0_village_builder.gd`, `prototype/prototype_main.gd`.
- **Cơ chế**:
  - Lưu `lantern_last_claim_unix: int` trong save.
  - Khi người chơi quay lại sau `>= 30 phút`, tính `elapsed = clamp(now - last, 0, 12 * 3600)` (tối đa **12 giờ**; chống tua giờ bằng kiểm tra `now < last` → reset về `now`, không âm).
  - Sản lượng theo `realm_index` & `level`: Vàng + Quặng/Đá Cường Hóa + tỷ lệ Mảnh Sách Cổ.
  - Đèn Hải Đăng ở quảng trường Làng phát sáng hào quang vàng + có icon nhận nhanh trên HUD khi tích đủ `>= 1 giờ`.

### A6 (`#8`) — Ủy Thác Ngày & Hầm Ngục Thưởng x2 Lượt Đầu Ngày
- **File chạm tới**: `prototype/world/bounty_board.gd`, `prototype/world/instance_dungeon.gd`, `prototype/rpg/daily_systems.gd`.
- **Cơ chế**:
  - Theo `last_daily_reset_date` (`YYYY-MM-DD`):
    - **3 Ủy Thác Ngày** thưởng **x2 Danh Vọng + +1 Điểm Sao** khi hoàn thành đủ cả 3/3.
    - **Lượt Hầm Ngục Đầu Ngày (`daily_dungeon_bonus_used == false`)**: đánh thắng bất kỳ hầm ngục nào nhận **x2 Mảnh Đúc Vũ Khí + +1 Trang Sách Cổ**. Hiển thị nhãn `x2 Hôm nay` trên cổng hầm ngục / popup vào hầm.

### A7 (`#9`) — Thanh "Hành Trình Trưởng Thành" & Chấm Đỏ Thông Minh (Smart Badges)
- **File mới / sửa**: `prototype/ui/growth_hint_bar.gd`, `prototype/prototype_main.gd`, `prototype/ui/character_menu.gd`.
- **Cơ chế**:
  - Tự tính chấm đỏ (badge count) trên nút Menu & từng tab:
    - Tab **Chiến Kỹ**: khi `skill_points > 0` và có ít nhất 1 ô đủ điều kiện học/nâng.
    - Tab **Chòm Sao**: khi `star_points >= next_cost`.
    - Tab **Trang bị**: khi `attribute_points >= 5` hoặc có món trong túi mạnh hơn đồ đang mặc.
    - Tab **Thành Tựu**: khi có thành tựu mới đạt / chưa xem.
  - Hiện 1 dòng gợi ý siêu gọn ngay dưới Quest Tracker khi người chơi sắp hoàn thành 1 mốc (≥ 70% tiến độ): ví dụ *"Còn 1 điểm nữa mở Biến thể · Quả Cầu Lửa"* (chạm vào mở thẳng đúng tab!).

### Tiêu chí nghiệm thu Đợt A
- Test mới: `tools/day0_ftue_test.gd` (xác nhận spawn Hố Sao Băng, đánh quái trong <30s, Progressive HUD mở đúng 4 bước, Quick-Equip 1 chạm hoạt động), `tools/daily_retention_test.gd` (7-Day milestones, Idle Lantern clamp 0–12h + chống tua ngược đồng hồ, Daily reset Ủy Thác & x2 Hầm Ngục, Smart Badges).
- Toàn bộ test cũ (`prototype_smoke`, `prototype_entry_test`, `quest_chain_test`, `martial_ui_test`, `i18n_coverage_test`) đều **PASS**; cập nhật đủ 6 ngôn ngữ cho toàn bộ chuỗi UI mới.

---

## ĐỢT B — CỐT TRUYỆN LYRA/NYX, 5 SLOT NHÂN VẬT & ENDGAME D7–D30 (7 HẠNG MỤC: `#3, #4, #10, #11, #12, #13, #14`)
**Thời điểm triển khai**: Sau khi Đợt A đã chạy Closed Beta, xác nhận D1 ≥ 35% và ổn định mobile.  
**Mục tiêu**: Kéo **D7 > 18%** và đẩy **D30 từ ~6% lên 10–14%** hoàn toàn trên nền offline-first.

### B1 (`#3` + `#4`) — Khôi Phục Trục Cốt Truyện Lyra – Nyx & Đối Thoại Có Lựa Chọn
- **File chạm tới**: `data/quests.json`, `prototype/dialogue_overlay.gd`, `prototype/world/regions/` (đặt NPC Lyra tại Làng/Bờ Biển/Đền + cảnh xuất hiện Nyx dạng bóng mờ/VFX cuối Ch1, Ch5, Ch8, Ch9), `prototype/prototype_main.gd`.
- **Cung truyện 9 Chương hoàn chỉnh**:
  - **Ch1 (Hầm Hải Đăng)**: Hạ Vệ Binh Aether → **Nyx (Kẻ Gác Vực Thẳm)** hiện hình 12 giây, lấy đi lõi mảnh sao và nói thẳng câu móc từ `ch02.json` (*"Tìm thấy rồi, vì sao lạc của ta..."*) → Eira bảo người chơi đuổi theo Lyra sang Bờ Biển.
  - **Ch2–Ch3 (Bờ Biển & Đầm Lầy)**: Hội ngộ **Lyra** (NPC đồng hành có mặt tại điểm chốt từng vùng), thu thập mảnh ký ức sao đầu tiên.
  - **Ch4–Ch5 (Đỉnh Tuyết — Mid-point Twist)**: Mảnh ký ức vỡ ra sự thật: **Bạn vốn là Linh Hồn Gác Hải Đăng tự nguyện rơi xuống phàm trần để giấu Mảnh Lõi cuối cùng khỏi tay Nyx!** (Trả lời câu hỏi lớn nhất của Intro).
  - **Ch6–Ch8 (Đảo Hải Tặc & Đền Nhật Nguyệt)**: Nyx đầu độc Song Thần; người chơi có lựa chọn đối thoại (**Nhân từ / Cương quyết**) ảnh hưởng danh hiệu & lời thoại kết.
  - **Ch9 (Cao Nguyên Rồng Ignaros — Cao trào)**: Đánh tan bóng Nyx bám trên Ignaros; cảnh kết giải quyết trọn vẹn cả 3 tuyến: **Hải Đăng bừng sáng + Thân phận bạn được khẳng định + Bạn chọn ở lại mặt đất cùng Lyra & Eira**, mở cổng **Rạn Nứt Aether (Endgame)** cho những tàn dư Vực Thẳm còn sót lại!
  - Nâng cấp `dialogue_overlay.gd`: hỗ trợ danh sách thoại nhiều lượt có tên người nói, đổi chân dung 2 bên (`NpcFace`), và nút **Lựa chọn (Choice)** đọc trực tiếp từ field `dialogue_beats` trong `quests.json` (giữ tương thích ngược với `dialogue_start` / `dialogue_complete` cũ).

### B2 (`#11`) — 5 Slot Nhân Vật + Rương Chung + Cộng Hưởng Toàn Tài Khoản (Multi-Character Roster)
- **File chạm tới**: `prototype/rpg/save_system.gd` (Save v2, tự động migrate save v1 thành Slot 0!), `prototype/ui/main_menu.gd`, `prototype/ui/character_select.gd`, `prototype/ui/character_menu.gd`, `prototype/rpg/character_stats.gd`.
- **Kiến trúc Save v2 (`user://account_save.json` + `user://slot_<0..4>.json`)**:
  - **Account Data (dùng chung 5 nhân vật)**:
    - `shared_stash: Array[Dictionary]` (Rương Chung 40 ô tại Làng Lam Vụ — cất/rút trang bị, mảnh vũ khí, trang sách cổ, đá tẩy giữa 5 lớp!).
    - `roster_summary: Dictionary` (lớp, tên, cấp, khu vực của từng slot để hiển thị thẻ chọn nhân vật).
    - `account_resonance`: mỗi nhân vật đạt **Cấp 30 / 60 / 100** cộng vĩnh viễn `+3% ATK / +3% HP / +2% Chí mạng` (tối đa 5 lớp = +15% ATK/HP, +10% Crit) cho **toàn bộ nhân vật trong tài khoản**!
    - Dữ liệu `seven_day_rewards`, `codex_bonuses`, `achievements_account` dùng chung tài khoản.
  - **UX**: Trong `MainMenu`, bấm **TIẾP TỤC** hoặc **ĐỔI NHÂN VẬT** mở màn **5 Khay Nhân Vật** (hiện model 3D, cấp, lớp, nút Chơi / Tạo nhân vật mới ở ô trống / Xóa ô có xác nhận). **Không bao giờ ghi đè nhân vật cũ khi thử lớp mới!**

### B3 (`#10`) — Preset Gợi Ý Build & Lộ Trình Mốc Cấp trong UI
- **File chạm tới**: `prototype/ui/martial_tab.gd`, `data/skills/build_presets.json`, `prototype/ui/character_menu.gd`.
- **Thay đổi**:
  - Thêm nút **"Gợi ý Build"** gọn ở góc phải trên của `MartialTab`: mở popup 2–3 build tiêu biểu theo lớp (ví dụ *Pháp Sư Băng Lửa — Kích Nổ*, *Sát Thủ Độc Bạo*) liệt kê 2 trường phái + 4 Ấn Ký nên đi kèm + nút đánh dấu nhánh gợi ý trên cây Chiến Kỹ.
  - Thêm thẻ **"Mốc Mở Khóa"** nhỏ trong tab Trang Bị/Chỉ Số: hiện rõ mốc tiếp theo (Cấp 5 / 10 / 20 / 30 / 50 / 70) sắp mở gì.

### B4 (`#12`) — Chế Độ Roguelite "Rạn Nứt Aether" (6–8 Phút/Ván)
- **File mới**: `data/world/aether_rift.json`, `prototype/world/aether_rift.gd`, `prototype/ui/rift_blessing_popup.gd`.
- **Thiết kế tái dùng 100% hầm ngục Blender**:
  - Mở khóa từ **Cấp 15** (cổng Rạn Nứt ngay gần Đền Lam Vụ trong Làng).
  - Mỗi ván gồm **5 phòng ngắn nối tiếp** (chọn ngẫu nhiên theme từ 9 hầm ngục Blender: 3 phòng quái nhanh + 1 phòng Tinh Anh + 1 Boss Biến Thể).
  - Sau mỗi phòng, hiện **3 thẻ Chúc Phúc Đột Biến (Rift Blessings)** (tối thiểu 24 chúc phúc chia 4 nhóm: *Đổi cơ chế KN1/KN2*, *Cường hóa Phản Ứng Nguyên Tố*, *Né/Phản Đòn sinh hiệu ứng*, *Mạo hiểm Cursed: +45% ST nhưng -20% HP*).
  - Thưởng: **Đá Tẩy Dòng, Mảnh Sách Cổ, Mảnh Đúc UR, Điểm Rạn Nứt**. Mỗi lượt chỉ tốn 6–8 phút, chơi lại mãi không trùng build!

### B5 (`#13`) — 3 Độ Khó Hầm Ngục + Tháp Aether 100 Tầng
- **File chạm tới**: `prototype/world/instance_dungeon.gd`, `data/world/dungeons.json`, `prototype/world/aether_spire.gd` (mới).
- **3 Độ Khó cho cả 9 Hầm Ngục**:
  - **Thường** (mặc định cốt truyện) → **Tinh Anh** (`HP ×1.8, ATK ×1.45`, +1 phụ tố quái, mở sau khi thắng Thường, rơi đồ SSR + Đá Tẩy) → **Ác Mộng** (`HP ×3.0, ATK ×2.0`, boss tăng tốc độ pha 2–3, rơi **Mảnh Vũ Khí UR + Đá Khóa Dòng**).
- **Tháp Aether (Tầng 1 → 100)**:
  - Đấu trường phòng đơn tốc độ cao (1–2 phút/tầng), cứ 5 tầng gặp 1 Boss nguyên tố luân phiên.
  - Lưu `spire_highest_floor: int` trong save; mốc tầng `10 / 20 / 30 / 50 / 75 / 100` thưởng một lần Danh Hiệu, Điểm Sao, Rương UR và Hào Quang nhân vật.

### B6 (`#14`) — Đồ Cực Phẩm Đổi Cơ Chế + Khóa Dòng Affix + Codex Stat Bonus
- **File chạm tới**: `data/weapons/recipes.json`, `prototype/rpg/character_stats.gd`, `prototype/ui/shop_menu.gd`, `prototype/ui/journal_tabs.gd`.
- **3 nâng cấp Itemization**:
  1. **Nội tại Đổi Cơ Chế trên Vũ Khí UR** (`unique_passive` trong `recipes.json` + xử lý hook trong `prototype_player.gd`): ví dụ *Đại Kiếm Ignaros UR* — mỗi đòn chí mạng tạo sóng lửa lan 4m; *Trượng Nhật Thực UR* — tung kỹ năng có 35% gọi thêm tia sáng giảm 2s hồi chiêu; *Đinh Ba Thủy Triều UR* — đòn thứ 3 gây sóng xoáy kéo quái vào tâm.
  2. **Khóa 1 Dòng Affix khi Tẩy Lại** tại Lò Rèn Hagan (`shop_menu.gd`): tốn `1 Đá Khóa Dòng` để giữ nguyên 1 dòng cực phẩm khi reroll các dòng còn lại.
  3. **Codex Stat Bonus**: trong `journal_tabs.gd` + `character_stats.derived()`:
     - Sổ Quái: mỗi 10 loài đạt mốc săn thưởng `+1% ATK` (vĩnh viễn).
     - Sổ Cá: mỗi 5 loài câu được thưởng `+2% HP tối đa`.
     - Tinh Thể Aether & Rương Bí Thuật: hoàn thành 100% mỗi vùng thưởng `+1% Sức mạnh kỹ năng & +1% Chí mạng`.

### Tiêu chí nghiệm thu Đợt B
- Test mới: `tools/multi_slot_save_test.gd` (migrate v1→v2 không mất dữ liệu, 5 slot độc lập, Rương Chung chuyển đồ giữa 2 lớp, Account Resonance cộng đúng chỉ số), `tools/aether_rift_test.gd` (chạy 5 phòng + chọn chúc phúc + áp hiệu ứng), `tools/endgame_spire_difficulty_test.gd` (3 độ khó hầm ngục + Tháp Aether + khóa dòng Affix + Codex Stat Bonus), `tools/story_beats_test.gd` (Lyra/Nyx + lựa chọn đối thoại).
- Toàn bộ test cũ + Đợt A đều **PASS**, i18n 6 ngôn ngữ đủ 100%.

---

## ĐỢT C — COZY BASE META & ASYNC LIVEOPS CHO GLOBAL LAUNCH (2 HẠNG MỤC LỚN: `#15, #16`)
**Thời điểm triển khai**: Khi Soft Launch (Đợt B) xác nhận D7 ≥ 15% và chuẩn bị Global Launch (App Store + Google Play).  
**Mục tiêu**: Đẩy **D30 lên 15%–20%+**, chống mất dữ liệu người chơi, tạo vòng lặp sự kiện tuần/mùa bền vững.

### C1 (`#15`) — Nâng Cấp Làng Lam Vụ & Cử Nhân Vật Phụ Đi Thám Hiểm Offline
- **File mới / sửa**: `data/world/village_upgrades.json`, `prototype/rpg/village_meta.gd`, `prototype/ui/village_upgrade_popup.gd`, `prototype/world/regions/r0_village_builder.gd`.
- **4 Công Trình Nâng Cấp (Cấp 1 → 5) ngay tại Làng Lam Vụ**:
  1. **Lò Rèn Hagan**: tăng tỉ lệ cường hóa thành công, mở công thức đúc UR & giảm phí tẩy dòng.
  2. **Vườn Dược Thảo**: tự sinh nguyên liệu nấu ăn / bình hồi phục cấp cao theo giờ.
  3. **Ngọn Đèn Hải Đăng**: tăng giới hạn tích lũy Đèn Offline (12h → 18h → 24h) và tỉ lệ rơi Mảnh Sách Cổ.
  4. **Bến Thuyền Thám Hiểm**: chọn **1–2 nhân vật phụ** từ 5 slot của tài khoản cử đi thám hiểm **4 giờ / 8 giờ** (vẫn đổi sang chơi nhân vật chính bình thường) → mang về Đá Khóa Dòng, Mảnh Sách Cổ, EXP cho chính nhân vật phụ đó!

### C2 (`#16`) — Async LiveOps Suite (Cloudflare Workers + D1 — Offline-First Graceful Fallback)
- **Nguyên tắc kiến trúc**: Game **vẫn chơi offline 100% mượt mà khi không có mạng**; khi có mạng sẽ đồng bộ nền không làm đơ gameplay!
- **Backend nhẹ (`backend/` — Cloudflare Workers + D1 SQLite, chi phí gần như miễn phí ở quy mô indie)**:
  1. **Cloud Save (`POST /api/save`, `GET /api/save`)**: đăng nhập ẩn danh theo Device Token + liên kết Game Center (iOS) / Play Games (Android) / Mã khôi phục 8 ký tự. Giải quyết xung đột bằng `updated_at` + popup chọn bản cục bộ hay bản đám mây.
  2. **Thử Thách Đột Biến Tuần (`GET /api/mutator/current`)**: mỗi thứ Hai 00:00 UTC tự trả seed + 2 luật biến dị tuần (ví dụ: *Hỏa Bạo x2.5*, *Quái Tự Nổ*, *Cấm Hồi Máu Thường — Hút Máu x3*) cho **Rạn Nứt Aether Tuần**. (Khi offline dùng luật dự phòng theo số tuần `week_of_year` cục bộ!).
  3. **Bảng Xếp Hạng Tuần Theo Lớp (`POST /api/leaderboard/submit`, `GET /api/leaderboard/:class`)**: xếp hạng điểm Rạn Nứt Tuần & Tầng Tháp Aether cao nhất theo từng lớp (chống gian lận cơ bản bằng sanity check chỉ số + thời gian hoàn thành); trao quà Top 1% / 5% / 10% / 50% (Khung Avatar, Hào Quang, Đá Khóa Dòng) vào hộp thư đầu tuần mới.
  4. **Đấu Bóng Ma — Ghost Arena (`POST /api/ghost/upload`, `GET /api/ghost/match`)**: tải snapshot chỉ số + trang bị + 2 trường phái của 1 người chơi thật cùng tầm lực chiến → sinh ra một "Bóng Ma Aether" do AI thông minh điều khiển đấu 1v1 trong Đấu Trường (thưởng Điểm Đấu Trường đổi trang phục / hào quang / đá tẩy).
  5. **Hành Trình Mùa 30 Ngày (Season Pass — Cấp 1 → 50)**: nhiệm vụ ngày/tuần kéo thẳng từ các hoạt động có sẵn (đi Rạn Nứt, hạ Boss, rèn đồ, câu cá, nộp Ủy Thác), chia 2 nhánh (Miễn phí hào phóng + Cao cấp mua 1 lần không pay-to-win).

### Tiêu chí nghiệm thu Đợt C
- Kiểm thử **Offline Fallback**: ngắt mạng 100%, game không treo, không lỗi đỏ, tự dùng seed tuần cục bộ và đồng bộ bù khi có mạng lại.
- Load test Worker API (Cloudflare Workers + D1) phản hồi `< 150ms`, xác thực chống ghi đè save sai tài khoản.
- Toàn bộ checklist pháp lý (Privacy Policy URL, xóa dữ liệu tài khoản theo yêu cầu Apple/Google, license 4 gói itch.io) hoàn tất trước khi submit store.
