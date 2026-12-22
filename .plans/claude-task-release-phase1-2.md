# Task Handoff cho Claude — Release Optimization (Giai đoạn 1 & Giai đoạn 2)

**Branch hiện tại**: `r0-village-rebuild` (HEAD mới nhất `69cfa7b`, đã push).  
**Engine**: Godot 4.7.2.stable · Forward Mobile (`project.godot` giữ nguyên tương thích mobile).  
**Mục tiêu**: Giải quyết toàn bộ blocker kỹ thuật ở **Giai đoạn 1 (Dọn lỗi, i18n, Credits, cắt dung lượng gói)** và **Giai đoạn 2 (Lazy-load vùng để giảm boot time từ ~20s → <4s và giảm RAM mobile)** mà **không làm hỏng gameplay, save cũ, hay test suite**.

---

## QUY TẮC CỨNG
- Không thay đổi cân bằng combat/skill, không làm hỏng save cũ (`SaveSystem`).
- Không xóa asset đang được tham chiếu thực tế bởi bất kỳ scene/script/json nào (phải quét reference toàn repo trước khi xóa/loại khỏi export).
- Không commit file `.import` / `.uid` nhiễu nếu không cần thiết (chỉ giữ `.import` mới thực sự cần cho file mới tạo như `.ogg`).
- Sau mỗi phần phải chạy test headless xác nhận exit 0, không có `SCRIPT ERROR` hay `Parse Error`.

---

## GIAI ĐOẠN 1 — Dọn lỗi Runtime, Bản quyền, i18n & Cắt dung lượng gói

### 1.1 Fix lỗi boot `npc_face.gd` (P0 runtime error)
- **File**: `ui/components/npc_face.gd` (dòng 46 & 68–70).
- **Lỗi hiện tại**: Khi `prototype_main._ready()` gọi `_make_portrait()` → `NpcFace.apply()` → `_capture()`, dòng `tree.root.add_child(vp)` bị lỗi:
  `ERROR: Parent node is busy setting up children, add_child() failed`
  kéo theo 3 lỗi `Condition "!is_inside_tree()" is true` ở `_face_frame()` dòng 106, 126, 127.
- **Yêu cầu sửa**:
  - Dùng `tree.root.add_child.call_deferred(vp)` và chờ `await vp.ready` (hoặc chờ `while not vp.is_inside_tree(): await tree.process_frame`) trước khi chạy animation advance và `_face_frame(body)`.
  - Kiểm tra lại bằng `prototype_smoke.gd`: phải **0 lỗi** `add_child()` và **0 lỗi** `!is_inside_tree()`.

### 1.2 Xóa cảnh báo `invalid UID` ở 5 file GLTF
- **Các file đang báo cảnh báo mỗi lần boot**:
  - `assets/quaternius/fantasy_props/Barrel_Apples.gltf`
  - `assets/quaternius/fantasy_props/Barrel.gltf`
  - `assets/quaternius/fantasy_props/Anvil_Log.gltf`
  - `assets/kaykit/dungeon/models/barrel_small_stack.gltf`
  - `assets/kaykit/dungeon/models/crates_stacked.gltf`
- **Yêu cầu sửa**: Kiểm tra `.import` / scene phụ thuộc tương ứng và reimport sạch (hoặc cập nhật UID tham chiếu texture hợp lệ) để `prototype_smoke.gd` không còn các dòng `WARNING: ... invalid UID`.

### 1.3 Bổ sung ghi công bắt buộc (CC BY 3.0) & sửa i18n
- **Credits**: `CREDITS.md` ghi `assets/summons_src/sherkiz_hawk.glb` ("Hawk Lp Rigged" — **Sherkiz**, CC BY 3.0, bắt buộc ghi công trong game), nhưng `data/credits.json` đang thiếu!
  - Thêm mục Sherkiz (`https://poly.pizza/m/RkN6MEbP6g`, CC BY 3.0, đã chỉnh sửa màu/tỉ lệ) vào `data/credits.json`.
- **i18n**:
  - Kiểm tra & sửa key trùng khác hoa/thường trong `data/i18n/en.json` (`"Cuồng Nộ"` vs `"Cuồng nộ"`, và quét cả 5 file còn lại `de.json`, `es.json`, `fr.json`, `id.json`, `pt_BR.json`).
  - Bổ sung bản dịch đầy đủ 6 ngôn ngữ cho các chuỗi mới trong `prototype/ui/martial_tab.gd`:
    `"Khởi đầu"`, `"Tinh thông"`, `"Cao cấp"`, `"Tuyệt kỹ"`, `"Chí tôn"`, `"Chưa đủ ĐK"`, `"Đã mở nhánh"`, `"Chủ động"`, `"Bị động"`, `"Biến thể"`, `"Tối thượng"` (và nhớ bọc `Loc.t(...)` cho nhãn legend nếu chưa bọc).
  - Chạy `tools/i18n_coverage_test.gd` (truyền thư mục output hợp lệ) xác nhận **0 chuỗi sót**!

### 1.4 Nén nhạc nền `.wav` → `.ogg` (tiết kiệm ~55–60 MB)
- **Hiện trạng**: `assets/audio/music/` có 5 file `.wav` không nén chiếm ~66 MB:
  `town_theme.wav` (16.4 MB), `battle_theme_a.wav` (16.1 MB), `crystal_cave.wav`, `dramatic_boss_encounter.wav`, `mysterious_ambience.wav`.
- **Yêu cầu**:
  - Convert 5 file `.wav` sang `.ogg` (Vorbis quality ~5 / 160 kbps, bật `loop=true` trong `.ogg.import`).
  - Cập nhật đường dẫn tương ứng trong `autoload/audio_manager.gd` (và kiểm tra `Sfx` / test nếu có hardcode `.wav`).
  - Xóa 5 file `.wav` cũ sau khi xác nhận `tools/audio_test.gd` **PASS**.

### 1.5 Kiểm kê & cắt dung lượng `assets/` + Cấu hình Export Mobile (`export_presets.cfg`)
- **Hiện trạng**: `assets/` nặng **1,154.9 MB** (riêng `assets/quaternius/` **759 MB**, trong đó `outfits_fantasy/` **281 MB**, `medieval_village/` **153 MB**, `fantasy_props/` **93 MB**), và `export_presets.cfg` dùng `export_filter="all_resources"` → gói export sẽ vượt xa giới hạn 200 MB của Google Play!
- **Yêu cầu**:
  - Viết script kiểm kê (`tools/audit_used_assets.py` hoặc `.gd`) quét toàn bộ đường dẫn `res://assets/...` được tham chiếu trong `*.gd`, `*.tscn`, `*.tres`, `*.json` (kể cả ghép chuỗi động như `DIR + name`).
  - Lập bảng phân loại: **Đang dùng** vs **Thừa hoàn toàn** (ví dụ texture ORM/Normal không dùng cho toon, bản sao texture trùng ở `outfits_fantasy/Outfits/` vs `Textures/` vs `Modular Parts/`, model chưa từng load).
  - Loại các asset/thư mục không dùng khỏi export (hoặc xóa an toàn file nguồn thừa nếu đã chắc chắn 100% không dùng), đồng thời kiểm tra giới hạn kích thước texture import mobile (`<= 1024px`, VRAM compressed).
  - Cập nhật `export_presets.cfg`:
    - Android: chuyển sang `gradle_build/use_gradle_build=true`, `gradle_build/export_format=1` (AAB cho Google Play), giữ `arm64-v8a=true`, exclude `tools/*, .plans/*, docs/*, output/*, assets/summons_src/*` (nếu chỉ dùng bản đã xuất trong `assets/summons/`).
  - Mục tiêu dung lượng gói export sau bước này: **< 250 MB** (lý tưởng **< 180 MB**).

---

## GIAI ĐOẠN 2 — Lazy-Load Thế giới (`prototype_main.gd`) để cắt Boot Time & RAM

### Hiện trạng đo được
Trong `prototype/prototype_main.gd` (dòng 240–309), `_ready()` dựng đồng thời **toàn bộ 10 vùng (`R0 village` + `R1`..`R9`)** trước khi vào game:
- Thời gian boot: **17–28 giây** trên PC, trên mobile sẽ còn lâu hơn và dễ bị iOS watchdog kill.
- Bộ nhớ lúc boot: **2,363 meshes**, **1,031 MultiMeshInstances**, **~500 MB static RAM**.

### Kiến trúc mục tiêu (An toàn, không vỡ save/quest/map)
1. **Dựng khi boot (Critical Path — mục tiêu < 3–4 giây)**:
   - Luôn dựng `R0 Village` + vùng hiện tại của người chơi (đọc từ `saved.world_position` / `saved.region` nếu bấm Tiếp tục; nếu Chơi mới chỉ cần `R0` + `R1`!).
   - Dữ liệu nhẹ (`WorldData`, `QuestManager`, `CharacterStats`, `InstanceDungeon` metadata, `Foraging`/`AetherCrystals`/`MysticCaches`/`BountyBoards` danh sách dữ liệu) vẫn nạp bình thường để World Map, Sổ Tay, Thành Tựu, Quest Tracker hoạt động 100%.
2. **Lazy-build vùng `R2`..`R9` theo nhu cầu**:
   - Thêm hàm `_ensure_region_built(region_id: String)` (idempotent): chỉ `load()` + `.instantiate()` + `.build(self)` khi:
     - Người chơi tiến vào bán kính biên vùng đó (ví dụ trong 90m tới ranh giới hoặc cổng/đò/dịch chuyển sang vùng đó), HOẶC
     - Dịch chuyển nhanh (Fast Travel / Shrine / Respawn) tới vùng đó, HOẶC
     - Một hệ thống/test yêu cầu vùng đó (`capture_region`, `story_playthrough_test`, `region_test`).
   - Khi build xong một vùng, tự động:
     - Nối `npcs.append_array(rX_root.npcs)` và `_style_npc_name_tags()` cho NPC mới.
     - Restore trạng thái rương đã mở (`_swamp_claims` / chest claims), đền, tinh anh, tinh thể Aether của vùng đó.
     - Cập nhật `streamer.update_position(...)` và spawn quái của vùng đó.
   - (Tùy chọn cộng điểm) Giải phóng/ẩn `visible = false` + tắt xử lý cho vùng ở rất xa (> 2 vùng cách vị trí hiện tại) để giữ RAM ổn định < 250 MB trên mobile.

### Tiêu chí nghiệm thu (Acceptance Criteria)
1. `prototype_smoke.gd`: exit 0, **0 `SCRIPT ERROR`**, **0 lỗi `npc_face.gd`**, boot time giảm rõ rệt (mục tiêu **< 5s** ở cold boot PC, static RAM lúc boot **< 260 MB**).
2. Toàn bộ các test sau đều **PASS (exit 0)**:
   - `tools/prototype_smoke.gd`
   - `tools/audio_test.gd`
   - `tools/graphics_settings_test.gd`
   - `tools/world_map_test.gd`
   - `tools/world_stream_test.gd`
   - `tools/quest_chain_test.gd`
   - `tools/dungeon_flow_test.gd`
   - `tools/instance_dungeon_test.gd`
   - `tools/martial_ui_test.gd`
   - `tools/equipment_set_test.gd`
   - `tools/i18n_coverage_test.gd`
   - Các test vùng (`r2`..`r9` region/combat tests) vẫn hoạt động đúng khi dịch chuyển hoặc đi bộ sang vùng mới!
3. Ghi lại báo cáo trước/sau (dung lượng `assets/` & gói export, thời gian boot ms, static RAM MB, số lượng mesh lúc boot) vào `.plans/release-phase1-2-report.md`.
