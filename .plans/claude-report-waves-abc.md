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
