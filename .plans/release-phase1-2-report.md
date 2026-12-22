# Báo cáo phát hành — Giai đoạn 1 & 2

Nhánh `r0-village-rebuild` · Godot 4.7.2 · Forward Mobile · máy đo: Intel UHD 730, chạy `--headless`.
Thực hiện theo `.plans/claude-task-release-phase1-2.md`. Trạng thái: **chưa commit**.

## Tóm tắt trước / sau

| Chỉ số | Trước | Sau | Mục tiêu | Đạt? |
|---|---:|---:|---:|:---:|
| Gói Android (`--export-pack`, chưa nén) | ~727 MB¹ | **397.6 MB** | — | — |
| Gói Android ước lượng sau nén deflate (như zip trong AAB) | — | **~234 MB**² | < 250 MB (lý tưởng < 180) | ✅ (ước lượng) |
| Số file trong gói | 12 054 | 10 112 | — | — |
| Nhạc `assets/audio/music` | 69 MB | 14 MB | — | — |
| `_ready()` (dựng thế giới) | 5 539 ms | **1 921–2 098 ms** | — | — |
| Boot tới khung hình đầu (`first_frame_ms`) | 10 430 ms | **5 084–5 452 ms** | < 5 s | ⚠️ sát, chưa đạt |
| RAM tĩnh cuối `_ready` | 500 MB | **268 MB** | < 260 MB | ⚠️ gần đạt |
| RAM tĩnh tại khung 30 (đã dựng thêm R2, R3 vì spawn làng nằm trong tầm) | 573.1 MB | **403–405 MB** | — | — |
| Mesh / MultiMesh instance / node (khung 30) | 2 363 / 1 031 / 8 888 | **1 922 / 386 / 6 065** | — | — |
| Cảnh báo UID gltf không hợp lệ (smoke) | 10 | **0** | 0 | ✅ |
| Lỗi `add_child` / `!is_inside_tree` của `npc_face` | 1 / 3 | **0 / 0** | 0 | ✅ |
| i18n còn tiếng Việt (en) | có (martial_tab, trùng hoa/thường) | **0 / 2 421** | 0 | ✅ |
| Bộ nghiệm thu (27 test) | — | **27/27 exit 0, 0 SCRIPT ERROR** | 100 % | ✅ |

¹ Gói "trước" đo được là 677 MB, nhưng đã đổi sang .ogg. Cộng ~50 MB WAV đã bỏ thì ra khoảng 727 MB.
Gói sau khi chỉ đổi ogg và đổi preset lần 1: 586 MB.
² Không build được AAB thật: máy không có export template và Android build template (`res://android/build`).
Con số này lấy từ việc nén deflate mức 6 toàn bộ PCK, nên chỉ là ước lượng. Cần xác nhận bằng AAB thật trên máy có template.

Boot đo bằng `tools/boot_profile.gd` (mới), 2 lần, khi đi tiếp từ làng.
`load_ms` (nạp script + scene trước `_ready`) giảm từ ~3.7 s xuống ~3.0–3.2 s. Phần này chủ yếu là chi phí engine và GDScript.
Phần `_ready()` giảm ~65 %.

---

## Giai đoạn 1

### 1.1 Lỗi `add_child` của `npc_face.gd`
- [ui/components/npc_face.gd](../ui/components/npc_face.gd): đổi sang `tree.root.add_child.call_deferred(vp)`, chờ `process_frame` tới khi viewport vào cây, và thoát nếu node đã bị giải phóng.
- Smoke: 0 lỗi `add_child`, 0 `!is_inside_tree`, 0 dòng `npc_face`.

### 1.2 Cảnh báo UID không hợp lệ
- Nguyên nhân: cache scene gltf cũ trong `.godot/imported`.
  - Xoá `.md5` không đủ; phải xoá chính file `.scn` rồi `--import` lại.
  - Đã reimport 1 409 gltf, sau đó thêm 172 gltf/glb cùng thư mục (gồm pirate và `Puglin.glb`).
- 43 file `.import` có thay đổi thật ở máy local: UID mới, `compress/mode=0`, `size_limit=0`. Các thay đổi này làm mất thiết lập VRAM/1024 đã commit.
  - Đã `git checkout` để trả lại thiết lập đã commit, rồi reimport.
- ~4 600 file `.import` còn lại chỉ lệch CRLF (nhiễu), **không commit**.
- Smoke: 0 cảnh báo UID (trước là 10).

### 1.3 Credits và i18n
- `data/credits.json`: thêm dòng Sherkiz — *Hawk Lp Rigged · CC BY 3.0 (recolored, rescaled)*.
  - Có một bên khác cũng thêm dòng này cùng lúc. Đã gộp để chỉ còn 1 dòng.
- Khoá trùng hoa/thường: thống nhất bản dịch ở cả 6 ngôn ngữ (de, en, es, fr, id, pt_BR) cho 3 cặp:
  - "Cuồng Nộ" / "Cuồng nộ";
  - "Xương chết đuối" / "Xương Chết Đuối";
  - "Cổng hầm" / "cổng hầm".
- [prototype/pattern_translation.gd](../prototype/pattern_translation.gd): bảng `_upper` không còn bị biến thể hoa/thường ghi đè.
- Thêm bản dịch 6 ngôn ngữ cho các chuỗi của martial_tab: Khởi đầu, Tinh thông, Cao cấp, Tuyệt kỹ, Chí tôn, Chưa đủ ĐK, Đã mở nhánh, PHÒNG TẬP.
  - Chủ động, Bị động, Biến thể, Tối thượng đã có sẵn.
- Chú giải trong [prototype/ui/martial_tab.gd](../prototype/ui/martial_tab.gd) giờ bọc `Loc.t`.
- `tools/i18n_coverage_test.gd`: bỏ qua tên ngôn ngữ trong bộ chọn ngôn ngữ (ví dụ "Tiếng Việt" là chủ ý).
- Kết quả: `[i18n] 2421 chữ hiển thị, 0 còn tiếng Việt` · mỗi file 2 953 mục.

### 1.4 Nhạc WAV → OGG
- 5 bài chuyển bằng Blender sequencer mixdown (máy không có ffmpeg): town_theme, battle_theme_a, crystal_cave, dramatic_boss_encounter, mysterious_ambience.
  - Độ dài khớp đúng bản WAV.
  - `loop=true`, riêng `dramatic_boss_encounter` để `loop=false` như bản WAV cũ.
- Tổng dung lượng: 54.8 MB → 5.3 MB.
- `data/audio.json` đã trỏ sang `.ogg`. `audio_test` PASS (`files=198 events=34`).
- Sau khi test qua mới `git rm` 5 file `.wav` và `.wav.import`. Giữ các `.ogg.import` mới (cần commit).

### 1.5 Asset và export
- **Script quét mới** [tools/audit_used_assets.py](../tools/audit_used_assets.py) (~15 s). Nó quét:
  - chuỗi đường dẫn: đường dẫn đầy đủ, tiền tố, mẫu `%s`/`%02d`, tên file trần, mảnh đường dẫn tương đối như `"Bread/Loaf/Loaf_01"`;
  - phụ thuộc bắc cầu: uri trong gltf và khối JSON của glb, ext_resource trong tscn/tres, `#include` của shader, .gd/.json nằm trong assets, subresource trong `.import`, mtl.
  - Gốc thư mục dùng để nối chuỗi (`assets/food/`, `assets/treasure/`) đã kiểm tay trong `item_models.gd` và `food_treasure.gd`. Hai gốc này không bị tính cả thư mục là "dùng".
  - Lệnh chạy: `py -I -X utf8 tools/audit_used_assets.py --out <dir> --write-exclude`.
- **Kết quả quét:**

  | | File | MB |
  |---|---:|---:|
  | Tất cả asset | 7 592 | 1 100.4 |
  | Được dùng | 6 333 | 771.3 |
  | Thừa | 1 259 | 329.1 |

  - Thư mục thừa trọn vẹn lớn nhất: `outfits_fantasy` Textures/Modular Parts (~203 MB), `stylized_nature/Textures` (37), `lowpoly VillagePack` (16), `Asian_Pack` (phần lớn), `Medieval_Pack`, `Fishing_village_pack`, food/treasure không dùng.
  - `food`/`treasure`: model `.glb` đã **nhúng sẵn texture**, nên các file `*_Texture.png` đứng riêng là bản trùng, không được tham chiếu.
- **Không xoá asset nào.** Chỉ loại khỏi export qua `exclude_filter` (cả 2 preset):
  - `tools/*`, `.plans/*`, `docs/*`, `output/*`, `build/*`;
  - 349 + 260 mẫu từ kết quả quét.
  - Chủ động **giữ**:
    - BinbunVFX: dùng gián tiếp qua shader/ptex, khó quét chắc chắn;
    - file license `*.txt` và `*.md`;
    - `assets/summons/eagle_Albedo.png`;
    - `lowpoly_packs/catalog.json`.
  - `summons_src` không loại cả thư mục vì `r2_river_life.gd` dùng `quaternius_frog.glb`. Chỉ loại các file hawk nguồn.
- **Android preset:**
  - `gradle_build/use_gradle_build=true`, `export_format=1` (AAB), `export_path` đuôi `.aab`;
  - giữ arm64-v8a.
  - Bản gốc trước khi sửa được lưu ngoài repo.
- **Texture:**
  - 1 710 texture đang dùng.
  - 12 ảnh > 1024 px không giới hạn, đều là ảnh UI toàn màn (key art, intro_01–06, nền menu, nền bản đồ; 26 MB). Giữ lossless có chủ ý.
  - Texture 3D đều nén VRAM, ≤ 1024, trừ 3 bảng màu nhỏ (giữ nguyên).

## Giai đoạn 2 — dựng lười R2–R9

Thay đổi trong [prototype/prototype_main.gd](../prototype/prototype_main.gd).

**Boot**
- Chỉ dựng R0 + R1 + vùng chứa vị trí đã lưu, hoặc vùng chụp khi chạy tool. Game mới chỉ dựng R0 + R1.

**`_ensure_region_built(id)`** (idempotent)
- `rN_root` giờ là property: getter tự dựng vùng, setter cho test gán builder giả. Code nội bộ kiểm tra biến `_rN_root`.
- Kích hoạt khi:
  - người chơi đến gần (lề 80–130 m tuỳ vùng, mỗi khung tối đa 1 vùng; R6/R7 là đảo trời, chỉ dựng khi ở đủ cao);
  - dịch chuyển, shrine hoặc hồi sinh (`_restore_overworld_respawn`, `_load_forest_floor`);
  - hệ thống hoặc test cần vùng: API `ensure_region_built(id)` và `ensure_all_regions_built()`.

**Sau khi dựng một vùng** (`_on_region_built`)
- nối NPC và gọi `_style_npc_name_tags`;
- khôi phục trạng thái:
  - rương; hải đồ R5; bàn thờ R6 (kèm `record_event`); rune R7 (kèm `record_event`);
  - gương R4 và ấn đỉnh; cổng sao; ấn lửa R3; tiến độ bờ biển R2; rồng ngủ R7;
  - graphics R9;
- đưa người chơi ra khỏi phong ấn R6/R7 nếu đang tải game ở đó;
- cuối cùng `streamer.update_position`.

**Tương thích save**
- Định dạng save **không đổi**. Dữ liệu claim vẫn đọc trong `_load_game`, chỉ áp vào cảnh khi vùng được dựng.
- Vùng dựng lúc boot cũng chờ tới sau `_load_game` rồi mới khôi phục.
- Lỗi tìm ra và đã sửa: ban đầu vùng dựng lúc boot bỏ sót bước khôi phục, làm fail chapter4–7.

**Quái và nhiệm vụ**
- Spawn overworld vốn chỉ hợp lệ khi người chơi đang ở bản đồ của vùng đó, nên an toàn với dựng lười. **Không đổi cân bằng combat/skill.**
- Đánh dấu nhiệm vụ: nếu NPC giao nhiệm vụ ở vùng chưa dựng, lấy vị trí POI của NPC (`_npc_poi_position`) để mũi tên vẫn chỉ đúng.

## Bộ test nghiệm thu (lần chạy cuối `after3`)

Tất cả **exit 0, 0 SCRIPT ERROR / Parse Error**:

- prototype_smoke, audio_test, graphics_settings_test, world_map_test, world_stream_test, quest_chain_test,
  dungeon_flow_test, instance_dungeon_test, martial_ui_test, equipment_set_test, i18n_coverage_test;
- world_route_test, story_playthrough_test (180 bước), chapter2/4/5/6/7;
- test vùng: swamp_escape (R3), peak_mirror và peak_combat (R4), isles_combat (R5), temple_combat (R6),
  highland_combat và highland_region (R7), mushroom_region (R8), snowfield_region (R9);
- R2 được phủ bởi chapter2, story_playthrough và world_route.

**Sửa test kèm theo**
- 24 script trong `tools/` ghi save vào `/tmp/...`, đường dẫn này lỗi 7 trên Windows. Đã đổi sang `OS.get_temp_dir()`.
- Các test duyệt NPC hoặc rương của mọi vùng gọi `ensure_all_regions_built()` ngay sau `add_child`.

**Ghi chú trung thực**
- `swamp_escape_test` **chập chờn có sẵn từ trước**: HEAD gốc fail 2/14 lần với đúng thông báo `player did not wade at (-208.0, 1.21, -97.3)`. Bản hiện tại cũng cùng tỉ lệ. Test để nguyên.
- Chưa kiểm tra bằng mắt trên máy thật hay điện thoại. Mọi số đo đều chạy headless trên PC.
- Chưa chạy test với `--main-pack` từ gói đã export. Rủi ro còn lại: một asset bị loại nhầm chỉ lộ ra khi chạy bản export. Nên chơi thử bản AAB trước khi phát hành.

## Việc còn lại / đề xuất
1. **Boot < 5 s:** còn ~3 s là nạp script và scene trước `_ready`. Hướng xử lý tiếp:
   - preload bất đồng bộ (`ResourceLoader.load_threaded_request`) cho các builder lớn;
   - tách preload R2.
2. **RAM tĩnh 268 MB → < 260 MB:** làng (R0) chiếm ~108 MB. Có thể hoãn dựng đồ trang trí xa hoặc dùng MultiMesh nhiều hơn.
3. **Gói nhỏ hơn nữa:** 249 texture 1024² chiếm 166 MB trong gói.
   - Hạ `size_limit` xuống 512 cho prop nhỏ sẽ tiết kiệm ~120 MB, nhưng ảnh hưởng chất lượng hình. Cần ông duyệt mắt trước khi làm.
   - Ảnh UI toàn màn có thể chuyển WebP lossy (~20 MB).
4. Build AAB thật trên máy có export template và Android build template, rồi đo lại dung lượng tải về.
