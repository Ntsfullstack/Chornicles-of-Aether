# Báo cáo triển khai — Chặng 0 · Đợt A · Đợt B · Đợt C · Đợt D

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

---

## CHẶNG 2 — Đợt B (B1–B6)

Bốn agent làm song song: story (B1), slots (B2), items (B3 + B6), endgame (B4 + B5). File nào thuộc agent nào và quy tắc với file dùng chung ghi trong `C:/tmp/waves/WAVE_B_CONTRACTS.md`.

### Tính năng
| Hạng mục | Nội dung chính | File chính |
|---|---|---|
| B1 Cốt truyện Lyra–Nyx | `dialogue_overlay.gd` viết lại (tương thích ngược): phát beat có chân dung, có lựa chọn (`choice_made` → cờ cốt truyện).<br>15 quest có `dialogue_beats`. Lyra đồng hành ở R0, R2–R9. Nyx xuất hiện qua cue + phụ đề.<br>3 danh hiệu cốt truyện. Cờ `aether_rift_unlocked` bật khi xong `ch7_epilogue`. | `data/story/story_beats.json`, `prototype/world/story_cast.gd`, `prototype/dialogue_overlay.gd`, khối Story B1 trong `prototype_main.gd` |
| B2 5 slot + Rương Chung + Cộng Hưởng | Save v2: `account_save.json` + `slot_0..4.json`. Tự chuyển save v1 → slot 0, giữ bản `prototype_save.v1.bak.json`.<br>Màn chọn nhân vật; xoá slot (đổi tên thành `.deleted.bak.json`). Rương Chung ở làng (-11.2, 0, 2.6).<br>Cộng Hưởng: mỗi lớp đạt Lv30/60/100 cho +3% ATK / +3% HP / +2% Chí mạng. | `prototype/rpg/save_system.gd`, `shared_stash.gd`, `ui/character_slots_screen.gd`, `ui/shared_stash_popup.gd` |
| B3 Preset build + mốc cấp | 12 build gợi ý. Nút "Gợi ý Build" trong tab Chiến Kỹ chỉ tô sáng nhánh, không đổi bố cục cây. Thẻ mốc cấp trong CharacterMenu. | `data/skills/build_presets.json`, `prototype/rpg/itemization.gd` |
| B4 Rạn Nứt Aether | Mỗi ván 5 phòng: 3 quái, 1 Elite, 1 Boss biến thể. 26 Chúc Phúc chia 4 nhóm; chọn 3 thẻ sau mỗi phòng.<br>Mở khi Lv15 hoặc có cờ cốt truyện. Cổng ở làng (-17.5, 0, -19.5). | `data/world/aether_rift.json`, `prototype/world/aether_rift.gd`, `endgame_arena.gd`, `ui/rift_blessing_popup.gd` |
| B5 3 độ khó + Tháp 100 tầng | Bình Thường / Elite / Nightmare (HP ×1.8/×3, ATK ×1.45/×2, thêm affix, rơi đồ riêng). Chơi lại Hầm Hải Đăng.<br>Tháp Aether: mở Lv20, đổi theme mỗi 10 tầng, boss mỗi 5 tầng, mốc thưởng ở tầng 10/20/30/50/75/100. Cổng ở (5.0, 0, -23.5). | `data/world/dungeon_difficulty.json`, `aether_spire.json`, `prototype/world/aether_spire.gd`, khối cuối `instance_dungeon.gd` |
| B6 Đồ cực phẩm + Khóa Dòng + Codex | 5 vũ khí UR có `unique_passive`. Đá Khóa Dòng (SSR, 480 vàng ở Hagan): khóa 1 dòng, tẩy lại các dòng còn lại.<br>Thưởng Codex: Sổ Quái +ATK%, Sổ Cá +HP%, vùng 100% +Kỹ năng/+Chí mạng. | `prototype/rpg/itemization.gd`, `shop_menu.gd`, `journal_tabs.gd`, `item_db.gd` |

Mọi field save mới đều có giá trị mặc định khi thiếu (khóa `endgame`, `story`, account v2), nên save cũ vẫn load bình thường. Không đụng tư thế cưỡi ngựa, bố cục cây Chiến Kỹ, VFX Tượng Băng, `double_jump`.

### Kiểm tra giao diện bằng Gemini + sửa lỗi
- 56 ảnh trước sửa (VI 1600×900, 1280×720, EN) ở `C:/tmp/waves/shots/waveB/` kèm `REVIEW.md`. Ảnh sau sửa ở `C:/tmp/waves/shots/waveB_fix/`.
- Tôi đã tự xem lại các ảnh trước/sau sửa của mục 1, 2, 3, 4, 6, 8: đấu trường Rạn Nứt, cổng Rạn Nứt, boss tầng 5, Codex, phụ đề Nyx, lò Hagan EN.

| # | Lỗi | Sửa |
|---|---|---|
| 1 | Mặt biển R2 (±5 km, y=0) tràn qua sàn đấu trường Rạn Nứt/Tháp | `endgame_arena.gd` ẩn `CoastSea` khi vào, bật lại khi ra; mặt nền tối 400 m |
| 2 | Cổng Rạn Nứt nằm trong cây | dời tới (-17.5, 0, -19.5); cổng to hơn, mặt cổng tím phát sáng, có đèn; nhãn `no_depth_test` |
| 3 | Cổng Tháp sát cột cờ | dời tới (5.0, 0, -23.5), cùng cách làm cho dễ đọc (vàng) |
| 4 | Nhãn 3D tên đấu trường che mặt người chơi | chuyển lên tường bắc |
| 5 | Tên quái chồng thành đống (Gemini bỏ sót, tôi phát hiện) | điểm sinh so le, cách nhau ≥ 2.5 m |
| 6 | Boss Hỏa tầng 5 hiện nguyên tố "Ánh Sáng" | meta `element_override` (chỉ áp dụng khi được gắn) → ô nguyên tố hiện "Lửa" |
| 7 | Khung boss đè nút "Thăng hạng" (lỗi có từ trước, gặp với mọi boss) | ẩn nút khi khung boss đang hiện. Nút vốn đã bị khóa trong hầm |
| 8 | Panel Codex chữ mờ, đẩy nút vùng ra khỏi màn hình | gọn 2 dòng, chữ đậm, có nút "?"; nút vùng nằm trong ScrollContainer; vừa cả 1280×720 |
| 9 | Phụ đề Nyx đè HUD trái trên | neo giữa-dưới, rộng 840 px, tự né hộp thoại |
| 10 | Lò Hagan bản EN còn "phá khiên"; phần Khóa Dòng nằm dưới mép khung | dịch dòng affix; 2 nút Rèn lại / Khóa đặt cạnh nhau, thấy ngay không cần cuộn |
| 11 | Rương Chung thiếu icon | `ItemPortrait.make` |
| 12 | Loại vũ khí trên thẻ trường phái Chiến Kỹ, "TC" ở shop chưa dịch | chỉ bọc `Loc.t`, không đổi bố cục |
| 13 | Lyra ở R4 lún vào đá, đứng sát Golem Lv46; bảng tên chạm mũ | điểm đặt cố định ở R4; tự tìm chỗ phẳng, cách quái ≥ 7 m; bảng tên y 3.15 |
| 14 | Nút "Xoá" slot màu vàng | đổi sang kiểu đỏ (nguy hiểm) |
| 15 | Thiếu icon `rift_point`, `stone_affix_lock` | bake bằng `tools/bake_item_icons.gd` |

### Lỗi test ngoài Đợt B, đã sửa
- **`fishing_test`** fail từ commit e7b7011: cửa sông R2 nuốt mất chỗ đứng của `fish_r2_south`. Dời điểm từ z=23 sang z=30; chỗ đứng đi được, nước vẫn là biển.
- **`equipment_set_test`** đọc nhầm `account_save.json` thật (mage Lv100 → +3% HP Cộng Hưởng): thêm `SaveSystem.enabled = false` để test tất định.
  - Còn 6 test khác (`affix`, `appraisal_reforge`, `constellation`, `peak_combat`, `skill_tree`, `temple_combat`) cũng chưa cô lập save. Hiện chúng vẫn qua.

### i18n
- Gộp 5 nhóm (story, slots, endgame, items, fixB_ui): mỗi ngôn ngữ **3 401 mục**, 0 mục bị từ chối.
- `i18n_coverage_test` (en): PASS.

### Test
Suite `waveB2`: 53 test (27 test nền + 26 test Đợt A/B và liên quan), chạy lại sau khi sửa.
- **52/53 PASS** ở lần chạy suite. Test fail duy nhất là `equipment_set_test`; sau khi sửa, chạy lại riêng thì PASS.
- Test mới Đợt B, đều exit 0 và 0 SCRIPT ERROR: `multi_slot_save_test`, `story_beats_test`, `aether_rift_test`, `endgame_spire_difficulty_test`, `itemization_endgame_test`.
- `shop_forge_save_test` cần tham số thư mục output và cửa sổ: chạy riêng thì exit 0, `match=true`.
- `swamp_escape_test` vẫn chập chờn từ trước: PASS trong `waveB2`, fail ở `waveB`. Chạy lại 3 lần lúc máy đang bận: 1/3 PASS.
- Android `export_exclude_check`: `wrongly_excluded=0`. Các file JSON/GD mới không khớp pattern loại trừ nào.

### Cần ông kiểm bằng mắt
1. **Chuyển save:** save thật của ông (Corin, mage Lv100) đã tự chuyển sang `slot_0.json` lúc 12:11 hôm nay. Bản gốc còn ở `prototype_save.v1.bak.json`. Ông mở game xem nhân vật, đồ, quest còn đủ không.
2. **Hội thoại có lựa chọn và Lyra** ở các vùng R3, R5, R7, R9: Gemini chưa chụp những vùng này.
3. **Một ván Rạn Nứt trọn 5 phòng:** cảm giác 6–8 phút, độ khó Chúc Phúc "cursed".
4. **"Chơi lại từ đầu" trong Cài đặt:** agent slots cho biết giờ nó xoá rồi tạo lại slot đang chơi. Tôi chưa kiểm bằng mắt.
5. **Điểm Rạn Nứt** mới chỉ tích luỹ, chưa có shop để đổi. Icon đang là cục vàng vì KayKit không có model tinh thể.

---

## CHẶNG 3 — Đợt C (C1 + C2)

Bốn agent làm việc: backend, village (C1), netclient và season (C2). File nào thuộc agent nào, hợp đồng API và công thức tuần ghi trong `C:/tmp/waves/WAVE_C_CONTRACTS.md`.

### Tính năng
| Hạng mục | Nội dung chính | File chính |
|---|---|---|
| C1 Nâng Cấp Làng | 4 công trình, cấp 1 → 5 (đòi nhân vật Lv 8/15/25/35):<br>• Lò Rèn: +0–10% tinh luyện từ +10, hoàn 0–20% vàng tẩy dòng, cấp 5 mở 4 công thức UR.<br>• Vườn Dược Thảo: 0,5–1,5 món/giờ khi offline, trần 8–16 h.<br>• Đèn Hải Đăng: trần 12 → 24 h, +0–20% Trang Sách Cổ.<br>• Bến Thuyền: cử 1–2 nhân vật phụ (không phải nhân vật đang chơi) đi 4 h / 8 h, mang về vàng, Trang Sách Cổ, Đá Khóa Dòng và EXP cho chính nhân vật phụ đó (cộng khi tải khay đó).<br>Bảng ở (3.3, 0, -6.6), bến ở (28.5, 0, 6.5) có ao nhỏ. | `data/world/village_upgrades.json`, `prototype/rpg/village_meta.gd`, `ui/village_upgrade_popup.gd`, `ui/expedition_popup.gd` |
| C2 Backend | Cloudflare Workers + D1, không phụ thuộc runtime nào:<br>• auth thiết bị / mã khôi phục 8 ký tự / liên kết Game Center & Play Games;<br>• cloud save có kiểm `base_updated_at` (409), giới hạn 256 KB;<br>• đột biến tuần, leaderboard theo lớp có sanity check, ghost ±15%;<br>• thư thưởng tuần (cron thứ Hai, Top 1/5/10/50%), season, `DELETE /api/account`.<br>**CHƯA DEPLOY.** | `backend/` (README tiếng Việt), `migrations/0001_init.sql` |
| C2 Client offline-first | `net_client.gd`:<br>• `BASE_URL` rỗng = 0 request, trả `offline` ở khung sau;<br>• hàng chờ gửi lại tối đa 50 mục.<br>Cloud save tối đa 1 lần/60 s, có popup xung đột.<br>Rạn Nứt Tuần: cùng seed, 2 luật đột biến, có dòng báo trong ván.<br>Bảng Xếp Hạng: offline hiện kỷ lục cục bộ.<br>Đấu Bóng Ma: offline tự tạo bóng ma ×0,9–1,1; cột ở (-29, 0, -22.5).<br>Popup Tài Khoản (mã khôi phục / khôi phục / xoá dữ liệu) trong Menu tạm dừng. | `prototype/net/*`, `data/liveops/mutators.json` (giống từng byte `backend/mutators.pool.json`) |
| C2 Hành Trình Mùa | 30 ngày, 50 cấp, tổng 11 074 XP.<br>• Nhiệm vụ: 3 nhiệm vụ ngày + 5 nhiệm vụ tuần, lấy từ hoạt động có sẵn (Rạn Nứt, boss, rèn, câu cá, Ủy Thác, hầm, Tháp).<br>• Nhánh miễn phí hào phóng. Nhánh cao cấp chỉ có trang trí và tiện lợi; `purchase_premium()` là stub, **không có mã thanh toán**.<br>• Hết mùa thì tự nhận các ô đã đạt; chống tua đồng hồ.<br>• Nút HUD "Mùa" đặt cạnh "7 Ngày". | `data/liveops/season_pass.json`, `prototype/net/season_pass.gd`, `ui/season_pass_popup.gd` |

### Kiểm tra giao diện bằng Gemini + sửa lỗi
- 69 ảnh trước sửa (VI/EN, 1600×900, 1280×720) ở `C:/tmp/waves/shots/waveC_qa/` kèm `REVIEW.md`. Ảnh sau sửa ở `C:/tmp/waves/shots/waveC_fix/`.
- Ở bản EN, Gemini không thấy chữ tiếng Việt nào chưa dịch.
- Tôi đã tự xem lại trước/sau cho các mục 1, 2, 6, và ảnh popup Nâng Cấp Làng / Rạn Nứt EN.

| # | Lỗi | Sửa |
|---|---|---|
| 1 | Cột Đấu Bóng Ma bị cánh cối xay che | dời tới (-29, 0, -22.5), bãi cỏ trống phía tây cổng Rạn Nứt |
| 2 | Nhãn nút HUD "Hành Trình Mùa" / "Season Journey" tràn, dính "Lantern" | nhãn ngắn "Mùa" / "Season" cỡ 15; căn giữa nhãn của mọi nút HUD |
| 3 | Ô thưởng Mùa bị cắt (VI cấp 14; fr/es/pt/de) | ô rộng và cao hơn, icon nhỏ hơn: 0 ô bị cắt ở cả 7 ngôn ngữ |
| 4 | Placeholder mã khôi phục EN bị cắt | "8-character code", ô nhập 340 px |
| 5 | Banner nhận thưởng thám hiểm nằm sau popup và tràn | kết quả hiện ngay trong popup |
| 6 | Bến thuyền đặt trên cỏ khô; biển chỉ đường xuyên qua thuyền | thêm ao nhỏ và cầu tàu; dời biển chỉ đường ra bờ |
| 7 | Khung HP boss đè khung nhân vật (mọi boss, ở 1280) | `_fit_boss_frame()` co khung theo viewport |
| 8 | Ván tuần không hiện luật đang áp | dòng "Đột Biến Tuần: …" dưới tiêu đề phòng |
| 9 | Tiêu đề thẻ "Bến Thuyền Thám Hiểm" sát viền | chữ 23, tự xuống dòng, thêm lề |

**Điều phối tự sửa thêm:**
- Hành Trình Mùa không tìm thấy `NetClient`, vì node này là con của `LiveOps`. Đã sửa `_season_fetch_remote`.
- Thêm `backend/*` vào `exclude_filter` của cả iOS và Android. Godot coi `.json` là resource, nên nếu không loại thì `package.json` và pool sẽ bị đóng gói vào game.

### i18n
- Gộp village, netclient, season, fixC: mỗi ngôn ngữ **3 608 mục**, 0 mục bị từ chối.
- `i18n_coverage_test` (en): PASS.

### Test
- Suite `waveC2`: **55/56**. Chỉ fail `swamp_escape_test`, vốn đã chập chờn từ trước; chạy lại riêng 2 lần đều PASS. Lần chạy trước khi sửa (`waveC`): 56/56.
- Test mới, đều exit 0 và 0 SCRIPT ERROR:

  | Test | Số kiểm tra |
  |---|---|
  | `village_meta_test` | ~90 |
  | `liveops_offline_fallback_test` | — |
  | `season_pass_test` | 140 |

- Backend: `cd backend && npm test` (chạy `node --experimental-sqlite --test`) → **30/30 PASS**. Mock D1 dùng SQLite thật nên chạy đúng SQL migration. Latency trên mock: p95 ≤ 12 ms.
- Android `export_exclude_check`: `wrongly_excluded=0`.

### Cần ông quyết / kiểm
1. **Gói cao cấp của Mùa:** hiện tính theo từng mùa (reset khi qua mùa) và lưu theo khay. Cần chốt trước khi làm thanh toán thật.
2. **Trang trí** (khung avatar, hào quang, danh hiệu mùa/leaderboard) mới chỉ là id trong danh sách, chưa có chỗ hiển thị.
3. **Deploy backend:**
   - tạo tài khoản Cloudflare;
   - chạy `wrangler d1 create`, điền `database_id`, apply migration, rồi `wrangler deploy`;
   - đặt `BASE_URL` trong `prototype/net/net_client.gd` (hoặc `[liveops] base_url` trong `project.godot`);
   - phần online mới chỉ được kiểm với server giả, cần chạy thử bằng `wrangler dev`.
4. **Bảo mật backend:**
   - server chưa xác minh chữ ký Game Center / Play Games;
   - chưa có rate limit;
   - các hằng số sanity check của leaderboard đang là ước lượng.
5. **Cân bằng Đợt C cần ông duyệt:** chi phí nâng cấp làng, tốc độ Vườn, EXP thám hiểm, đường XP của Mùa.
6. **Popup Tài Khoản** chỉ có trong Menu tạm dừng, chưa có ở màn hình chính.
7. **Chữ thưởng Mùa** ở 1280×720 khá nhỏ (13 px).

---

## TỔNG KẾT (A + B + C)

### Commit
| Chặng | Commit | Nội dung |
|---|---|---|
| 0 | `c2d032e` | lazy race folk / lazy R2–R9; sửa exclude export |
| 1 | `4b11f60` | Đợt A |
| 2 | `ac83e74` | Đợt B |
| 3 | commit kế tiếp | Đợt C |

### Boot và RAM (headless, máy đang chạy IDE)
| Lần đo | `first_frame_ms` (mục tiêu < 5000) | RAM tĩnh cuối `_ready` (mục tiêu < 260 MB) |
|---|---|---|
| Chặng 0 (nguồn) | trung vị ~4750 | 253 MB |
| Sau Đợt C | 4834 / 4830 (một lần 13 755 khi máy bận, `load_ms` 10 s) | **262 MB** |

- RAM sau Đợt C **vượt mục tiêu 2 MB**. Phần tăng khoảng 9 MB đến từ hệ thống mới của 3 đợt: NPC/cổng/bảng ở làng, UI, LiveOps.
- Nên đo lại trên thiết bị thật. Nếu cần, thu gọn bằng cách dựng lười các popup / cổng endgame.

### Bản dịch
6 ngôn ngữ × 3 608 mục. `i18n_coverage_test` en: 0 chuỗi còn tiếng Việt.

### Kiểm tra giao diện
Mỗi đợt đều được Gemini chụp và review, sửa lỗi, rồi chụp lại. Tôi tự xem các ảnh lỗi nặng trước và sau sửa:

| Đợt | Ảnh trước sửa | Ảnh sau sửa |
|---|---|---|
| A | `C:/tmp/waves/shots/waveA/` | `waveA_fix/` |
| B | `C:/tmp/waves/shots/waveB/` | `waveB_fix/` |
| C | `C:/tmp/waves/shots/waveC_qa/` | `waveC_fix/` |

---

## CHẶNG 4 — Đợt D (nhóm 2 + phần nhóm 3–4 không cần tài khoản ngoài)

### Tính năng
| Phần | Nội dung |
|---|---|
| Shop điểm | Cửa Hàng Rạn Nứt và Cửa Hàng Đấu Trường (`data/world/endgame_shop.json`, `prototype/world/endgame_shop.gd`). Trang phục giá 8–12 lượt chơi, Đá Khóa Dòng ~2,5 lượt, nguyên liệu giới hạn theo tuần. |
| Trang phục | 19 món gồm khung avatar, hào quang, danh hiệu (`data/progression/cosmetics.json`). Mở từ Menu tạm dừng → "Trang Phục & Hào Quang". Chỉ trang trí, không cộng chỉ số, dùng chung 5 khay. |
| Mùa | Quyền Cao Cấp lưu ở cấp tài khoản, vẫn mua theo từng mùa. |
| Menu chính | Thêm nút TÀI KHOẢN. |
| Backend | Kiểm token Google/Apple, rate limit, siết kiểm tra điểm bảng xếp hạng, nhận analytics ẩn danh, trang thống kê cho admin. **Chưa deploy.** |
| Analytics trong game | Có công tắc trong bảng Tài Khoản. `BASE_URL` đang rỗng nên chưa gửi gì đi. |
| RAM | Dựng lười 6 điểm ở làng, 9 popup chỉ nạp script khi mở, icon HUD thu về 128 px. |

### Boot và RAM
Đo xen kẽ với commit `ade4f2d`, 4 lượt mỗi bản, cùng điều kiện máy (máy đang chạy cả test của dự án khác):

| | Trước Đợt D | Sau Đợt D |
|---|---|---|
| RAM tĩnh cuối `_ready` (mục tiêu < 260 MB) | 262,66 MB | **256,93 MB** |
| `first_frame_ms`, trung vị (mục tiêu < 5000) | 6536 | 5913 |

- RAM đạt mục tiêu.
- Tốc độ không tệ hơn bản cũ, nhưng **chưa đo được dưới 5000 ms** vì máy bận. Cần đo lại lúc máy rảnh hoặc trên thiết bị thật.
- R2/R3 dựng ngay sau boot vì điểm xuất phát nằm trong lề dựng vùng, như từ trước. RAM lúc đó lên khoảng 410 MB.

### i18n
6 ngôn ngữ × 3 687 mục, 0 mục bị loại.

### Test
- Game: 55/55 đạt, không có SCRIPT ERROR. `story_playthrough_test` lần đầu hết 600 giây khi máy quá tải; chạy lại riêng thì PASS 185 bước trong 261 giây.
- Backend: 45/45.
- `export_exclude_check` Android: 0 file bị loại nhầm.
- Sửa 2 lỗi trong test: `season_pass_test` phụ thuộc ngày chạy; `liveops_offline_fallback_test` trượt khi nhân vật né ngẫu nhiên.

### Kiểm tra giao diện bằng Gemini + sửa lỗi
Gemini chụp hơn 180 ảnh (VI/EN ở 1600×900 và 1280×720, thêm DE cho menu chính). Shop, menu chính, icon HUD, bản tiếng Anh: đạt. Các lỗi:

| Lỗi | Xử lý |
|---|---|
| Quà thư hiện ở dòng chữ HUD, bị lớp tối che và tràn qua minimap | Hiện ngay trong thư |
| Công tắc analytics trông như nút trống | Thu gọn, thêm chữ "Bật/Tắt" |
| Bảng Tài Khoản sát lề, ô nhập mã dính mép | Nới popup 960, thêm lề trái |
| Icon ổ khóa trắng trên nút xám (Trang Phục, Mùa) | Đổi sang màu đậm |
| Nhãn "Nâng Cấp Làng" bị lều che chữ cuối | Nâng nhãn 0,5 m |
| Bản dịch "Điểm Đấu Trường" ở số ít | Đổi sang số nhiều |
| Vương miện khung Quán Quân chạm viền thẻ | Bỏ qua, rất nhỏ |
| Cánh cối xay gió quét ngang trước cổng Rạn Nứt | Chưa sửa, do vị trí đặt cổng từ Đợt B |

Sau khi sửa, tôi chụp lại VI 1600×900 và DE 1280×720, tự xem ảnh các chỗ đã sửa, và chạy lại 8 test liên quan: đều đạt. Ảnh: `C:/tmp/waves/shots/waveD_qa/` (trước), `waveD_fix/` (sau).

### Lỗi có sẵn, chưa sửa — cần ông quyết
**Nhân vật chính lơ lửng 0,9 m trên mặt đất.** Đo ở làng: đáy mô hình y = 0,898, mặt đất y = 0. Khung va chạm cao 1,8 m có tâm ở gốc nhân vật, còn mô hình cũng đặt tại gốc thay vì ở chân. Nhánh `main` cũng như vậy. Hào quang nằm đúng mặt đất nên khoảng hở nay dễ thấy hơn. Sửa thì phải hạ mô hình 0,9 m, ảnh hưởng tư thế cưỡi ngựa và độ cao hiệu ứng, nên tôi chưa động vào.

### Cần ông quyết / cung cấp
1. **Analytics mặc định BẬT.** Tôi khuyên hỏi đồng ý một lần trước khi mở online, vì có người chơi EU.
2. **Deploy:** tài khoản Cloudflare; `GOOGLE_CLIENT_ID` và secret, `APPLE_BUNDLE_ID`, `ADMIN_TOKEN`, `ANALYTICS_SALT`.
3. **Đăng nhập:** game chưa gọi `/api/auth/link`, cần plugin Godot lấy token. Server chưa kiểm chuỗi chứng chỉ Apple tới gốc.
4. **IAP thật** chưa có.
5. **Đấu Bóng Ma không giới hạn lượt mỗi ngày,** nên điểm Đấu Trường cày được không giới hạn (nguyên liệu đã chặn theo tuần).
6. **Giá shop và các con số cân bằng Đợt C** cần ông duyệt.

---

## CHẶNG 5 — Nhân vật chạm đất + deploy backend

### Nhân vật lơ lửng 0,9 m: đã sửa
- Nguyên nhân: tâm khung va chạm đặt ở gốc nhân vật, còn mô hình, ngựa và hiệu ứng đều coi gốc là chân.
- Sửa: nâng khung va chạm lên 0,9 m (`_build_player` trong `prototype_main.gd`). Không đụng code tư thế cưỡi ngựa.
- Đo được: khoảng hở chân 0,898 m → −0,002 m; ngựa 0,892 m → −0,008 m; độ cao người cưỡi so với gốc giữ 1,837 m.
- Ảnh hưởng nhỏ: gốc nhân vật nay cùng độ cao với quái, nên khoảng cách 3D giữa hai bên ngắn hơn một chút khi đứng gần.
- Ảnh trước/sau: `C:/tmp/waves/shots/ground/` (`tools/_shot_player_ground.gd`).

### Backend: đã deploy lên Cloudflare
- Địa chỉ: `https://aether-liveops.sondevgemini.workers.dev`, database riêng `aether-liveops`, 2 lịch chạy tự động.
- Kiểm trên server thật: 20/20 bước API đạt (đăng ký, lưu, xung đột, khôi phục, bảng xếp hạng, chặn điểm gian lận, bóng ma, rate limit, quyền admin). Trễ trung vị 271 ms.
- Client Godot nối được server thật: tạo phiên, luật tuần, lưu, tải, xoá tài khoản. Đã xoá tài khoản thử.
- Lịch tự động (chia quà tuần) chưa được thấy chạy thật.
- **Game vẫn để `BASE_URL` rỗng**, tức là chưa bật online, chờ quyết định về analytics.

### Test
- Suite sau khi nâng khung va chạm: 56/57. `day0_ftue_test` trượt vì các điểm đặt nhân vật cũ cộng sẵn 0,5–1,5 m để bù lỗi, nên nhân vật rơi xuống.
- Đã hạ các điểm đó xuống sát sàn (tải save ở R2–R9, ra khỏi hầm, mở màn, đền bờ biển). Bến Quần Đảo và cửa ra hầm có sàn cao hơn toạ độ gốc nên đặt riêng theo số đo.
- Sau đó chạy lại `day0_ftue_test`, smoke và 25 test di chuyển / hầm / save / vùng: đều đạt. Chưa chạy lại toàn bộ 57 test lần nữa.
- Backend: 45/45.

---

## CHẶNG 6 — Bật online

- Game nối vào `https://aether-liveops.sondevgemini.workers.dev`: cloud save, bảng xếp hạng, bóng ma, luật tuần, hộp thư. Mất mạng vẫn chơi bình thường.
- Test và công cụ không bao giờ chạm server thật (`NetClient.live_allowed()`).
- Thống kê ẩn danh **mặc định tắt**, hỏi một lần ở menu chính, đổi được trong Tài Khoản. Không gửi gì ghi từ trước khi đồng ý.

### Lỗi tìm thấy và sửa trước khi bật
| Lỗi | Sửa |
|---|---|
| Bản Android không có quyền Internet | Thêm `permissions/internet=true` |
| Save nhân vật cấp 100 nặng 375 KB, server chỉ nhận 256 KB | Nén gzip trước khi gửi, còn ~23 KB |
| Khôi phục tài khoản trên máy mới rồi chơi: nhân vật mới ghi đè bản đám mây mà không hỏi | Server có bản máy này chưa thấy thì luôn hỏi |
| Khôi phục xong không có nhân vật nào về máy | Tải nhân vật về các khay trống, không đụng khay đang dùng |
| Thoát game trước khi nhận trả lời thì lần sau bị hỏi xung đột oan | Ghi nhớ các mốc đã gửi theo tài khoản |
| Xoá tài khoản xong, lần mở sau tự tạo lại và tải save lên | Tắt online tới khi người chơi bật lại |

### Kiểm tra
- `tools/cloud_save_test.gd` (mới): 19 bước mô phỏng nhiều máy, đạt.
- Chạy game thật với thư mục save tạm: tự đăng ký, tải save lên, bản trên server đọc lại được; đã xoá tài khoản thử. Save thật không đổi.
- Suite đầy đủ 55/55 và `cloud_save_test` đạt. Sau suite, server thật có 0 tài khoản: không test nào chạm vào.

### Còn thiếu
- Chưa thử trên điện thoại thật.
- Trước khi lên store cần khai báo dữ liệu thu thập (App Privacy / Data safety).

## CHẶNG 7 — Lưu đám mây phần tài khoản, lọc tên, giới hạn Đấu Bóng Ma

- **Phần tài khoản lên đám mây** (`prototype/net/account_sync.gd`, khay server 15): Rương Chung, trang phục, quyền Mùa, 7 Ngày + Đèn, cộng hưởng, thám hiểm, lượt Đấu Bóng Ma. Không gửi phiên đăng nhập, mã khôi phục hay cờ thống kê.
  - Tải về và gộp chỉ ở menu chính; trong game chỉ đẩy lên.
  - Máy không đổi gì thì nhận nguyên bản đám mây. Hai máy cùng đổi thì tự gộp, không hỏi: không mất đồ, quà đã nhận vẫn tính là đã nhận.
  - Giới hạn: nếu cả hai máy cùng đổi Rương Chung khi chưa đồng bộ, món đã lấy ra ở một máy có thể xuất hiện lại. Chọn vậy để không bao giờ làm mất đồ.
- **Lọc tên**: danh sách chung `data/liveops/name_filter.json`; game báo ngay ở màn đặt tên, server thay tên xấu bằng "Lữ Khách XXXX" trên bảng xếp hạng và bóng ma. Thêm từ mới phải sửa cả `backend/src/name_filter.js` (có test so khớp) rồi deploy lại.
- **Đấu Bóng Ma**: 5 trận thắng đầu mỗi ngày (UTC, tức 7 giờ sáng Việt Nam) có điểm, tính chung cả 5 khay. Hết lượt vẫn đấu được, không có điểm. Chỉnh lùi đồng hồ không mở lại lượt.

### Kiểm tra
- Suite 55 test và `cloud_save_test` đều đạt; backend 48/48; đã deploy, thử API thật đạt.
- Chạy game thật với save tạm: phần tài khoản lên server đúng, không kèm thông tin đăng nhập; đã xoá tài khoản thử.
- Tải bản sạch của nhánh, import từ đầu, chạy test và đóng gói dữ liệu iOS trên Windows. Bước tạo project Xcode và ký app chỉ làm được trên Mac, chưa thử.
- Bổ sung 103 file `.import` và 42 file `.uid` của asset/script thật chưa từng được commit.

### Chính Sách Quyền Riêng Tư
- Trang `https://aether-liveops.sondevgemini.workers.dev/privacy` (`?lang=vi|en`), nội dung ở `backend/src/privacy.js`; có nút mở trong bảng Tài Khoản.
- **Còn thiếu** tên nhà phát hành và email liên hệ: điền `PUBLISHER_NAME`, `PRIVACY_CONTACT` trong `backend/wrangler.toml` rồi deploy lại.
- Bật mua hàng thật, quảng cáo, đăng nhập Google/Apple hay SDK mới thì phải sửa trang trước.

## CHẶNG 8 — Cổng phiên bản: bản 1.0 chỉ có Chương 1–3

- **Một file quyết định nội dung**: `data/release.json`. Mỗi bản chỉ ghi phần thêm mới (cấp tối đa, chương, vùng, hầm, lớp, tính năng); `"active"` là bản sẽ phát hành, hiện là `1.0`. Code đọc qua `prototype/rpg/release_gate.gd`.
- **Bản đóng gói** dùng `active`. **Chạy từ editor** vẫn mở đủ nội dung; muốn xem bản cắt thì thêm `-- --release=1.0`.
- **Bản 1.0 còn**: Làng, Rừng, Bờ Biển, Đầm Lầy; 3 hầm; Bóng Lam, Hiệp Sĩ, Pháp Sư; cấp 35; Rạn Nứt, Nâng Cấp Làng, 7 Ngày, lưu đám mây.
- **Bản 1.0 ẩn**: Mùa, trang phục, Rạn Nứt Tuần, bảng xếp hạng, cửa hàng Rạn Nứt, Tháp, Tinh Anh/Ác Mộng, Đấu Bóng Ma, Bến Thuyền, công thức rèn UR, thưởng Codex, cùng các thành tựu, trang Sổ Tay, Ấn Ký và mốc cấp thuộc phần chưa ra.
- **Hết Chương 3**: có màn kết "còn tiếp"; ô nhiệm vụ chỉ sang Rạn Nứt, hầm ngục, ủy thác. Phía bắc Đầm Lầy và đèo bắc của Rừng có vách đá, biển báo và tường chặn.
- **Cấp 35**: thanh EXP đầy thì dừng. Lên bản 1.2 chỉ tăng ngay 1 cấp, không nhảy nhiều cấp một lúc.
- **Bản lưu không mất gì**: tiến độ thuộc phần chưa ra vẫn được giữ và ghi lại. Nhân vật đang đứng ở vùng chưa ra sẽ về làng; nhân vật vượt cấp 35 hoặc thuộc lớp chưa ra vẫn chơi được.
- **App cũ gặp bản lưu của app mới hơn**: không tải về, không ghi đè, nhắc cập nhật game.
- **Gói cài** loại 6 vùng chưa ra (`export_presets.cfg`).

### Khi phát hành bản kế
1. Đổi `active` trong `data/release.json`.
2. Bỏ các vùng vừa mở khỏi `exclude_filter` của cả iOS và Android trong `export_presets.cfg`. `tools/release_gate_test.gd` báo lỗi nếu hai file lệch nhau.
3. Viết `ending` cho chương cuối của bản đó và dịch 6 ngôn ngữ.

### Giới hạn
- Chữ của các chương sau (nhiệm vụ, tên vùng, bản dịch) vẫn nằm trong file dữ liệu của gói; người mở gói ra đọc sẽ thấy. Trong game không lộ.
