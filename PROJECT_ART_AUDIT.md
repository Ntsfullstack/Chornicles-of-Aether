# PROJECT ART AUDIT — Chronicles of Aether

> **Ngày kiểm tra**: 2026-12-13  
> **Phiên bản Godot**: `4.7.2.stable` (`config/features = ["4.7", "Mobile"]` trong `project.godot`)  
> **Renderer**: `renderer/rendering_method = "mobile"` (Vulkan Forward Mobile), `import_etc2_astc = true`, `msaa_3d = 0`, `screen_space_aa = 1` (FXAA), `directional_shadow/size = 4096`, `soft_shadow_filter_quality = 3`.  
> **Công cụ 3D**: Thực hiện trực tiếp trên Godot 4.7.2 (lưu ý: Blender MCP chưa được kết nối trong môi trường hiện tại và Blender chưa cài cục bộ trên máy).

---

## 1. Kiến trúc Scene & Pipeline Môi trường Hiện tại

### 1.1 Luồng Scene Chính
- `prototype/prototype_entry.tscn` (`run/main_scene`) → splash, main menu, chọn nhân vật → nạp `prototype/prototype_main.tscn`.
- `prototype/prototype_main.gd` dựng toàn bộ môi trường runtime bằng code:
  - `_setup_environment()`: `WorldEnvironment` (shader trời `world/shared/stylized_sky.gdshader`, `AMBIENT_SOURCE_COLOR` `#8C91B8` energy `0.32`, `FOG_MODE_DEPTH`, `TONE_MAPPER_FILMIC` exposure `0.95`, `adjustment_contrast = 1.05`, `adjustment_saturation = 0.95`, `glow_enabled = false`), `DirectionalLight3D` (`#FFF0D6`, energy `1.0`, `SHADOW_PARALLEL_2_SPLITS`, `max_distance = 48.0`), `Camera3D` (góc cao `pos=(0, 13.8, 16.4)`, `fov=50°`).
  - Các vùng thế giới (`world/regions/r1_forest` .. `r9_snowfield`) có `region.tscn`, `terrain_chunk_resource`, và builder riêng trong `prototype/world/regions/r*_builder.gd` được điều phối bởi `prototype/world/world_streamer.gd`.
  - Làng khởi đầu (`R0`) dựng từ `prototype/world/regions/r0_village_builder.gd` trên nền phẳng 70×70m (`BoxMesh` + `prototype/shaders/ground.gdshader`).
  - Thảm thực vật (`R0, R2, R3, R4`) dựng qua `prototype/world/nature_vegetation.gd` (`MultiMeshInstance3D` theo ô 48m × loài) dựa trên cấu hình `prototype/world/nature_species.gd`.

### 1.2 Thống kê Định dạng Asset (`assets/`)
- `.png`: 1,757 | `.gltf`: 1,664 | `.glb`: 385 | `.obj`: 214 | `.fbx`: 4 | `.gdshader`: 87 | `.tres`: 128 | `.tscn`: 606.

---

## 2. Đánh giá Thực tế (Ảnh chụp & Hiệu năng Baseline)

Đã chạy `tools/_review_village.gd` (1920×1080) và `tools/_review_world.gd` (1280×720) trên GPU Intel UHD Graphics 730:

| Scene / Góc máy | FPS | Draw Calls | Primitives | Nhận xét trực quan |
|---|---:|---:|---:|---|
| `R0 / 01_cong_bac` | 19 | 120 | 248,744 | Đường đất + cỏ 3 tông khá ổn, cổng bắc gọn nhưng nền phẳng. |
| `R0 / 02_quang_truong` | **12** | **186** (>140) | **413,785** (>250k) | Vượt ngân sách draw call & tam giác; đá xám KayKit viền làng lệch tông so với đá R1. |
| `R0 / 05_quan_tro` | 24 | **160** (>150) | 405,224 | Cụm prop quán trọ dày, vượt draw call. |
| `R1 / 01_cong_bac` | 32 | **201** (>150) | 326,677 | Nhiều chunk + cây giao nhau tại cổng bắc làm draw call cao. |
| `R1 / 03_ho_sao_bang` | 32 | 157 | 221,914 | **Lặp hình học rõ**: 5 tảng đá quanh tinh thể dùng cùng 1 silhouette; mặt đất phẳng quanh tinh thể. |
| `R1 / 04_suoi_va_cau` | 46 | 83 | 154,740 | **Lỗi bọt nước**: `water_toon.gdshader` tạo viền bọt trắng đặc/góc cạnh dọc bờ suối; cầu gỗ thiếu mố đá và cỏ/lau sậy ven bờ. |
| `R1 / 05_trai_son_tac` | 34 | 128 | 218,315 | Cỏ & bụi phân bố khá đều, thiếu cụm tầng lớp (cỏ cao + dương xỉ + hoa + đá nhỏ). |

---

## 3. Asset Audit (Phase 2)

### A. Terrain (`ground.gdshader`, `world/shared/*_ground.gdshader`, `Rock_Medium_*`, `Pebble_*`)
- **Giữ nguyên**: `world/shared/ground.gdshader` (splat 4 kênh R/G/B/A, cỏ 3 tông, đất sỏi, vách đá strata + rêu, lighting toon đồng bộ).
- **Cần nâng cấp**:
  - `R0` đang dùng `BoxMesh` phẳng 70×70m → thiếu micro-variation cao độ nhẹ và chi tiết tiếp giáp quanh công trình.
  - Ranh giới bờ suối `R1` thiếu dải chuyển tiếp cát/sỏi/đá cuội (`Pebble_Round_*`, `Pebble_Square_*` đã có sẵn trong `assets/quaternius/stylized_nature/glTF/` nhưng chưa được tận dụng tối đa).
- **Không đồng bộ phong cách**: Đá xám trơn `kaykit/hexagon/rock_single_*` ở `R0` đặt cạnh đá `quaternius/stylized_nature/Rock_Medium_*` tạo cảm giác lệch shader/tông màu.

### B. Vegetation (`assets/quaternius/stylized_nature/glTF/`)
- **Đang dùng**: `CommonTree_1,2,3,5`, `Pine_1,3,5`, `Bush_Common`, `Fern_1`, `Flower_3_Group`, `Flower_4_Group`, `Grass_Common_Short`, `Grass_Wispy_Short`, `Grass_Wispy_Tall`.
- **Có sẵn trong project nhưng chưa tận dụng hết**:
  - `Bush_Common_Flowers.gltf` (bụi cây có hoa — rất hợp tạo điểm nhấn cụm bụi).
  - `Grass_Common_Tall.gltf` (tạo tầng cỏ cao ven gốc cây/bờ suối).
  - `Clover_1.gltf`, `Clover_2.gltf`, `Petal_1..5.gltf`, `Mushroom_Common.gltf` (chi tiết nền dưới tán cây).
  - `CommonTree_4.gltf`, `Pine_2.gltf`, `Pine_4.gltf` (tăng biến thể silhouette cây).
- **Thiếu / Cần cải thiện**: Thiếu biến thể phân cụm tự nhiên (tầng cao: cây + tán; tầng trung: bụi hoa + dương xỉ; tầng thấp: cỏ cao/thấp + hoa + đá cuội) và thiếu lớp tối nhẹ dưới gốc cây/bụi để tăng chiều sâu.

### C. Environment Props (`kaykit/hexagon`, `kaykit/hexagon_extra`, `kaykit/dungeon`, `quaternius/medieval_village`, `quaternius/fantasy_props`)
- **Giữ nguyên**: Nhà cửa, chợ, lò rèn, cầu gỗ `dungeon/floor_wood_large` + `Wood_Log_A/B` + `post_lantern`.
- **Cần cải thiện**: Đuốc/đèn lồng đầu cầu thiếu ánh sáng ấm nhẹ; đầu cầu tiếp giáp đất còn trơ, có thể bổ sung đá kê (`RockPath_*` / `Rock_Medium_*`) và hàng rào gỗ (`Fence_*` / `Wood_Log_*`).
- **Tối ưu hiệu năng**: Một số cụm bàn ghế/đồ ăn/prop nhỏ ở quảng trường `R0` cần batching/LOD chặt hơn để đưa `02_quang_truong` từ 186 xuống ≤ 140 draw calls.

### D. Environment Effects (`water_toon.gdshader`, `stylized_sky.gdshader`, `WorldEnvironment`, `DirectionalLight3D`)
- **Water (`water_toon.gdshader`)**: Bọt bờ (`edge_foam_depth`) đang bị bệt trắng thành dải cứng theo cạnh đa giác bờ suối. Cần phá vỡ viền bọt bằng noise/wave UV, thêm độ chuyển màu nông-sâu mượt và gợn sáng bề mặt nhẹ (mobile-friendly).
- **Lighting & Fog**: Fog hiện tại hơi đục/xám tím ở cự ly trung bình (`FOG_FOREST = (0.55, 34, 110)`), làm giảm độ tương phản ấm-lạnh giữa nắng và bóng râm. Cần điều chỉnh góc nắng, màu ambient/sky, và chiều sâu sương để giữ bảng màu tươi sáng nhưng có chiều sâu rõ rệt.

### E. Danh sách Asset Đề xuất Bổ sung (nếu mở rộng toàn map sau này)
*(Không tự ý tải về; chỉ ghi nhận từ khóa tìm kiếm phù hợp phong cách Stylized Low-poly)*
1. **Thân cây đổ / gốc cây rêu phong**: *"stylized low poly fallen log mossy stump"* (Quaternius / Fab).
2. **Hoa súng / bèo ven suối**: *"stylized lily pad water plant low poly"* (Quaternius / Sketchfab).
3. **Cọc gỗ / biển chỉ đường gỗ thủ công**: *"stylized wooden signpost low poly hand painted"* (Kenney / Fab).

---

## 4. Kế hoạch Nâng cấp & Vertical Slice (Phase 3–5)

Để không làm hỏng gameplay hay phá vỡ `prototype_main.tscn`, ta triển khai **Vertical Slice** tại một scene độc lập đại diện cho khu vực đặc trưng nhất của game: **Bờ Suối & Cầu Gỗ Rừng Lam Vụ + Bãi Đá Tinh Thể** (`scenes/vertical_slice/forest_river_slice.tscn` & `.gd`):

1. **Terrain & Ground Shader (`world/shared/ground.gdshader` + lưới địa hình có cao độ)**:
   - Địa hình có lòng suối trũng, bờ cát-sỏi chuyển tiếp, gò đồi nhẹ hai bên đường mòn và bãi đá.
   - Bổ sung micro-detail & ambient darkening nhẹ ở vùng chuyển tiếp, giữ nguyên 100% tương thích với `R1`..`R9`.
2. **Water Upgrade (`world/shared/water_toon.gdshader`)**:
   - Phá vỡ viền bọt cứng ven bờ bằng noise chuyển động theo dòng chảy, làm mềm chuyển tiếp nông-sâu và thêm gợn sáng stylized nhẹ (giữ tương thích `mobile` renderer).
3. **Vegetation & Rocks Clustering (`MultiMeshInstance3D`)**:
   - Dùng `MultiMeshInstance3D` + `world/shared/vegetation.gdshader` cho toàn bộ cây, bụi (`Bush_Common` + `Bush_Common_Flowers`), dương xỉ (`Fern_1`), cỏ 2 tầng (`Grass_Common_Short` + `Grass_Common_Tall`), hoa (`Flower_3_Group` + `Flower_4_Group`), đá cuội (`Pebble_Round_*`) và hoa rơi (`Petal_*`) theo cụm tự nhiên thay vì rải đều.
   - Đa dạng hóa đá (`Rock_Medium_1, 2, 3` với xoay/tỉ lệ khác nhau + rêu/cỏ quanh chân đá) thay vì lặp 1 mẫu.
4. **Lighting, Sky & Atmosphere**:
   - Tinh chỉnh `DirectionalLight3D` (nắng vàng ấm nhẹ, góc chiếu tạo khối rõ) + `WorldEnvironment` (Filmic tonemap, ambient xanh trời dịu, depth fog thoáng trong ở gần và xanh lam dịu ở xa) + đèn lồng đầu cầu ấm áp + hạt đom đóm nhẹ.
5. **Giữ nguyên Gameplay, Nhân vật & Camera**:
   - Dùng đúng nhân vật Chibi KayKit (`Rogue_Hooded` / `KayKitCharacter`), đúng góc camera (`pos=(0, 13.8, 16.4)` offset, `fov=50°`) và điều khiển WASD để kiểm chứng trực tiếp.
