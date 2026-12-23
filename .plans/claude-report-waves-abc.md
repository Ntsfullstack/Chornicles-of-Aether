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
