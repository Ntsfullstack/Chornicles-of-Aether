# Báo cáo triển khai — Chặng 0 · Đợt A · Đợt B · Đợt C

Nhánh `r0-village-rebuild`, xuất phát từ HEAD `e6c94ce`.

Máy đo: Intel UHD 730, chạy `--headless`. CPU nền đang tải ~70–80 % (IDE), nên số đo thời gian dao động ±0,5 s. Mỗi số đo chạy nhiều lần và ghi cả khoảng.

---

## CHẶNG 0 — Dứt điểm tồn đọng Giai đoạn 1–2

### Số đo boot (`tools/boot_profile.gd`)

| Chỉ số | Trước (`e6c94ce`) | Sau | Mục tiêu |
|---|---:|---:|---:|
| `first_frame_ms`, chạy mã nguồn (`--path .`) | 5 084–5 452 | **4 342–5 270, trung vị ~4 750** | < 5 000 |
| `first_frame_ms`, gói export (`--main-pack`, script binary token) | — | **3 226–4 967**³ | < 5 000 |
| RAM tĩnh cuối `_ready()`, mã nguồn | 268 MB | **253 MB** | < 260 MB |
| RAM tĩnh cuối `_ready()`, gói export | — | **249 MB** | < 260 MB |
| Mesh / node (khung 30) | 1 922 / 6 065 | 1 791 / 5 826 | — |

³ Các lần nhanh (3,2–3,5 s) đo trước khi sửa `exclude_filter`. Sau khi trả lại 53 texture bị loại nhầm, đo được 4,1–5,0 s lúc máy đang tải nặng.

### Thay đổi
1. **Dân Elf/Orc (`race_folk`) sinh lười theo vùng.**
   - Boot chỉ sinh dân của làng, rừng và vùng chứa save. Dân của R2–R9 sinh khi vùng dựng (`_build_region` → `RaceFolk.spawn_region`).
   - Tiết kiệm **~38 MB → 12 MB** và ~300 ms lúc boot.
   - NPC giao nhiệm vụ phụ ở vùng chưa dựng vẫn có mũi tên chỉ đường (`RaceFolk.pending_position` trong `_npc_poi_position`).
   - Sửa: `prototype/world/race_folk.gd`, `prototype/prototype_main.gd`, `tools/_shot_folk.gd` (gọi `ensure_all_regions_built`).
2. **Bỏ `preload` 8 builder R2–R9 và scene R2.** Script chỉ được nạp khi vùng dựng lần đầu.
   - Biến `_rN_root`/`rN_root` chuyển sang kiểu động. Hằng `R7Builder.RUNE_*` đọc qua `_r7_root`.
3. **Làng R0: cache chữ ký vật liệu khi gộp mesh tĩnh** (`r0_village_builder.gd::_batch_static_scenery`). Bớt ~70 ms.
4. Đã thử và **gỡ bỏ** việc sinh LOD trên luồng nền (`WorkerThreadPool`): RAM tăng 27 MB vì phải giữ bản sao mảng đỉnh, và luồng nền tranh CPU với luồng chính.
5. Đã thử nạp scene bằng `load_threaded_request` có sub-threads: không nhanh hơn, nên không đổi.

### Kiểm `exclude_filter` — phát hiện và sửa lỗi export
- **Công cụ mới** `tools/export_exclude_check.gd`. Nó dùng `ResourceLoader.get_dependencies` (phụ thuộc thật của Godot, gồm cả scene đã import) để tìm file bị loại mà file được giữ vẫn cần tới. Exit 1 nếu có.
  - Lệnh: `godot --headless --path . --script res://tools/export_exclude_check.gd -- Android [out.txt]`.
- **Phát hiện 53 file bị loại nhầm.** Godot tách texture nhúng của `.glb` ra file `*_Texture.png`, và scene đã import phụ thuộc vào file đó. Script Python không thấy tầng phụ thuộc này.
  - 39 texture đồ ăn + 12 texture kho báu: từ bước loại thêm chưa commit ở phiên trước.
  - `Imp_T_Imp_BaseColor_1.png`, `Puglin_T_Puglin_BaseColor_1.png`: **đã có trong commit `c0abd85`**. Hệ quả: bản export hiện tại thiếu texture quái `swamp_bat`, `imp_ember`, `puglin`.
- Đã tách các mẫu loại trừ liên quan thành từng file và chừa 53 file cần giữ. Cả preset Android và iOS giờ báo `wrongly_excluded=0`.
- **Xác nhận trên gói export thật:** export tạm một gói PC (gồm `tools/`, preset gốc không đổi), chạy bằng `--main-pack`. 8 test chạy từ gói đều exit 0, 0 SCRIPT ERROR, **0 lỗi "Failed loading resource"**:
  - prototype_smoke, world_stream, chapter2, story_playthrough (180 bước), food_cooking, treasure_loot, mushroom_region, swamp_escape.
  - Trước khi sửa: 63–130 lỗi nạp tài nguyên mỗi test.
- Asset `assets/vfx/custom/ice_decoy_*.glb` không bị loại (đã kiểm).
- Gói Android: **435,5 MB thô → ~238,5 MB sau nén deflate** (ước lượng, chưa build AAB thật).

### Test Chặng 0
- Bộ nghiệm thu 27 test: **26/27 exit 0, 0 SCRIPT ERROR / Parse Error**.
- `swamp_escape_test` là test chập chờn có sẵn từ trước, không do thay đổi này.
  - Đối chứng: code HEAD `e6c94ce` fail 3/8 lần, code Chặng 0 fail 0/8 lần.
  - Thông báo lỗi luôn là `player did not wade at (-208.0, 1.21, -97.3)`.
- `boot_profile`: 0 SCRIPT ERROR.
- `export_exclude_check` (Android, iOS): `wrongly_excluded=0`.

---

## CHẶNG 1 — ĐỢT A: Day 0 & D1 Core

Đợt A được chia cho 3 agent làm song song (a1, ftue, daily). Sau đó Gemini chụp ảnh giao diện thật (38 ảnh, cả VI và EN) và tìm ra 7 lỗi hình ảnh. Một agent sửa riêng đã xử lý hết, rồi chụp lại để xác nhận.

### A1 — Intro 3 shot + "Thử chiêu"
- **`prototype/ui/intro_cinematic.gd`:** phim mở đầu còn 3 shot × 5,5 s, tổng **17,1 s** (trước đây 6 shot, 44 s).
  - Shot 1: intro_01→02. Shot 2: intro_03→04. Shot 3: intro_06.
  - Có hàm `total_duration()`.
- **`prototype/prototype_entry.gd`:** bỏ `STORY_PAGES` (2 trang giấy da). Hết phim vào thẳng màn Chọn lớp.
- **`prototype/ui/character_select.gd` + `character_preview.gd`:** nút **"Thử chiêu"** dưới bệ 3D. Mỗi lớp có animation đặc trưng và VFX nhỏ, đặt ở tay cầm vũ khí, sát đất hoặc sau lưng.
- **`tools/prototype_entry_test.gd`:** cập nhật cho luồng mới.

### A2 — Mở màn Hố Sao Băng + Progressive HUD (`prototype/ui/ftue_director.gd`)
- **Chơi mới:** spawn ở rìa Hố Sao Băng. Eira đón ở cổng Bắc, cách **26,9 m**.
  - 2 Sói Lam Vụ 40 HP lao tới. Chỉ 2 con này bị chỉnh HP; archetype gốc giữ nguyên.
  - Đòn trúng đầu tiên sau **0,58 s** mô phỏng (mục tiêu: vào đánh trong < 30 s).
- **Quest mới `ch0_awakening`** "Ánh Sao Dưới Cỏ Cháy": hạ 2 sói → nhặt Mảnh Aether → `ch1_intro`.
  - Save cũ và Phòng Tập coi ch0 là đã xong (`quest_manager.reset()`).
- **`tutorial_stage`** lưu trong CharacterStats. Save cũ, Phòng Tập và save thiếu field đều nhận **99** (hiện đủ HUD). Stage chỉ tăng.

  | Stage | Mở khi | Hiện thêm |
  |---|---|---|
  | 0 | bắt đầu | joystick, Đánh, HP |
  | 1 | trúng 2 đòn | KN1, Né (viền vàng) |
  | 2 | trả `ch1_intro` | bình, Túi, Bản đồ, Quest, Menu, "7 Ngày" |
  | 3 | lên cấp 2 | KN2, Ulti |
  | 4 | trả `ch1_return` | nút phụ, vẫn cần mở khoá thật |

- **Nút Cưỡi / Ấn Lửa:** chỉ hiện khi đủ stage **và** `can_use_mystic`. **Không** thêm lại `double_jump`; test khẳng định nút này không tồn tại.

### A3 — Power spike 15 phút đầu
- **Thẻ "Mặc ngay"** (`prototype/ui/quick_equip_banner.gd`): hiện 8 giây ở góc phải dưới, chạm 1 lần là mặc.
- **Quà Eira cuối `ch1_return`:** +3 điểm kỹ năng, +1 điểm sao, kèm viền vàng dẫn đường Túi đồ → Chiến Kỹ → Chòm Sao. Chỉ nhận 1 lần.
- **Lò rèn Hagan:** **+1 miễn phí lần đầu** (`shop_menu.gd`, `character_stats.upgrade_free()`).

### A4 / A5 / A6 — Retention (`prototype/rpg/daily_systems.gd`, khoá save mới `"daily"`)
- **7 Ngày Sao Rơi** (`data/progression/seven_day_rewards.json`, `prototype/ui/seven_day_popup.gd`):
  - Ngày 2: vũ khí SR đúng lớp.
  - Ngày 5: mở sớm Ấn Ký bậc 2.
  - Ngày 7: chọn 2 món SSR. Game không có vũ khí SSR riêng theo lớp, nên dùng bản `_ssr` của công thức vũ khí đúng lớp cộng mảnh bộ SSR có thật.
- **Đèn Hải Đăng offline:**
  - Trần 12 h, đọc từ `lantern_cap_hours()` để Đợt C nâng lên.
  - Dưới 30 phút không có thưởng.
  - Đồng hồ tua ngược thì đặt `last = now`, không thưởng.
  - Thêm cột đèn mới ở góc tây bắc quảng trường làng (quảng trường chưa có hải đăng nào). Đèn phát sáng khi đã tích ≥ 1 h.
- **Ủy Thác Ngày 3/3** → x2 danh vọng + 1 Điểm Sao, một lần mỗi ngày.
- **Hầm ngục:** lượt thắng đầu ngày → x2 mảnh boss + 1 Trang Sách Cổ, có nhãn "x2 Hôm nay".
  - Chỉ áp cho 8 hầm vùng. Hầm Hải Đăng là hầm cốt truyện, đánh một lần, nên không áp.

### A7 — Smart Badges + Hành Trình Trưởng Thành
- **`prototype/ui/smart_badges.gd`:** chấm đỏ có số trên nút Túi đồ (nút này mở CharacterMenu) và trên từng tab: Trang bị, Kỹ năng, Chiến Kỹ, Chòm Sao, Mảnh, Thành Tựu.
- **`prototype/ui/growth_hint_bar.gd`:** dòng gợi ý dưới Quest Tracker khi tiến độ tới mốc ≥ 70%. Chạm vào mở đúng tab.

### Kiểm tra giao diện bằng Gemini + sửa lỗi
Ảnh trước sửa ở `C:/tmp/waves/shots/waveA/` (kèm `REVIEW.md`), ảnh sau sửa ở `C:/tmp/waves/shots/waveA_fix/`.

| # | Lỗi Gemini tìm ra | Sửa |
|---|---|---|
| 1 | Chấm đỏ trên tab CharacterMenu không hiện (co về 0×0) | đặt `custom_minimum_size` và offset sau preset |
| 2 | Hộp chọn 2 món Ngày 7 không có trạng thái "đã chọn" | viền vàng, nền sáng, dấu ✓ |
| 3 | Popup cổng hầm bản EN còn chữ tiếng Việt | dịch từng câu trước khi ghép |
| 4 | VFX "Thử chiêu" làm trắng mặt nhân vật | flash nhỏ và dịu hơn, đặt lệch khỏi mặt |
| 5 | Banner quest che người chơi và sói; nút "Hái Lá Bạc" bật ngay chỗ spawn; glow đè chữ KN1; "Mana Potion" tràn nút | banner nhỏ phía trên; ẩn tương tác trong 10 m khi đang làm ch0; dời Nimrel; glow tròn ôm nút; sửa neo nhãn nút |
| 6 | Nhãn 3D "Đèn Hải Đăng" bị cột che | nâng nhãn, bật `no_depth_test` |
| 7 | Growth hint cắt chữ giữa từ | 2 dòng, ellipsis theo ranh giới từ |
| 8 | EN hiện "1 days left" | mẫu số ít riêng |

**Còn tồn (ngoài phạm vi, để sau):**
- Nút "Equipment" lẽ ra là "Equip", do dùng chung msgid "Trang bị".
- Đồ chưa giám định hiện "1 stats ???".
- Mô tả kỹ năng bị cắt ở màn Chọn lớp.

### i18n
- Gộp 3 + 1 nhóm bản dịch vào 6 ngôn ngữ: mỗi file **3 019 mục**, 0 mục bị từ chối.
- `i18n_coverage_test` (en): **0 chữ còn tiếng Việt / 2 445**.

### Cần ông kiểm bằng mắt
1. **Chơi mới, đoạn mở màn:** sói lao tới; HUD mở dần theo từng stage.
2. **Eira đi bộ về nhà sau `ch1_intro`:** xem có xuyên vật cản không.
3. **Thẻ "Mặc ngay" trên màn dọc/19.5:9:** xem có đè nút kỹ năng không.
4. **Cột Đèn Hải Đăng:** vị trí ở quảng trường có hợp mắt ông không.
5. **"Chơi lại từ đầu" trong menu Cài đặt:** hiện chưa vào màn mở đầu ch0, vì luồng này không đặt `start_fresh`. Nút "Chơi mới" ở màn chính thì có vào màn mở đầu.
