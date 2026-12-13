# IMPLEMENTATION REPORT — Nâng cấp Môi trường 3D Stylized Fantasy

> **Dự án**: Chronicles of Aether (Godot `4.7.2.stable`, Forward Mobile)  
> **Tài liệu Audit**: `PROJECT_ART_AUDIT.md`

---

## 1. Các file & scene đã thay đổi / tạo mới
| Loại | Đường dẫn | Mô tả |
|---|---|---|
| Shader (sửa) | `world/shared/water_toon.gdshader` | Phá vỡ dải bọt trắng cứng dọc bờ suối bằng `foam_texture` cuộn theo dòng chảy (`edge_ripple`), bảo vệ chia cho 0 (`max(..., 0.01)`), giữ 100% tương thích mobile renderer và `R1`..`R9`. |
| Scene Vertical Slice (mới) | `scenes/vertical_slice/forest_river_slice.tscn` | Scene thử nghiệm độc lập đại diện khu vực Rừng Lam Vụ (suối, cầu gỗ, đường mòn, bãi đá tinh thể, nhân vật Chibi & camera gốc). |
| Script Vertical Slice (mới) | `scenes/vertical_slice/forest_river_slice.gd` | Dựng địa hình 64×64m có cao độ + splat 4 kênh, nước suối, cầu gỗ + đèn lồng ấm, thảm thực vật phân cụm MultiMesh, đá đa biến thể, ánh sáng & sương độ sâu. |
| Tool review (mới) | `tools/_review_vertical_slice.gd` | Chụp 3 góc kiểm tra Vertical Slice ở 1280×720 và in chỉ số FPS, draw calls, primitives, objects. |
| Script Blender (mới) | `tools/blender/build_env_props.py` | Script Blender 5.3 dựng, apply transform, gộp 1 mesh duy nhất và xuất `.glb` 4 asset còn thiếu trong Audit: thân cây đổ rêu nấm (`fallen_log_moss.glb`), gốc cây rêu (`mossy_stump.glb`), cụm lá súng & hoa sen (`lily_pad_cluster.glb`), biển chỉ đường gỗ (`wooden_signpost.glb`). |
| Asset Blender mới | `assets/custom/environment/*.glb` | 4 model Stylized Low-poly xuất từ Blender 5.3.1, đã import vào Godot và tích hợp bằng `MultiMeshInstance3D` trong Vertical Slice. |
| Báo cáo (mới) | `PROJECT_ART_AUDIT.md`, `IMPLEMENTATION_REPORT.md` | Báo cáo audit hiện trạng, asset, hiệu năng và kết quả triển khai. |

*Không chỉnh sửa `project.godot`, không thay đổi gameplay/combat/nhân vật, không xóa hoặc di chuyển asset cũ.*

---

## 2. Asset đã tái sử dụng
- **Địa hình & Đá**: `Rock_Medium_1.gltf`, `Rock_Medium_2.gltf`, `Rock_Medium_3.gltf`, `Pebble_Round_1.gltf`, `Pebble_Round_3.gltf` (`assets/quaternius/stylized_nature/glTF/`).
- **Thảm thực vật**: `CommonTree_1..5.gltf` (kèm bản nhuộm lá thu vàng cam `CommonTree_3.gltf`), `Pine_1,3,5.gltf`, `Bush_Common.gltf`, `Bush_Common_Flowers.gltf`, `Fern_1.gltf`, `Grass_Common_Short.gltf`, `Grass_Common_Tall.gltf`, `Grass_Wispy_Short.gltf`, `Flower_3_Group.gltf`, `Flower_4_Group.gltf`, `Clover_1.gltf`.
- **Cầu gỗ & Đạo cụ**: `floor_wood_large.gltf` (`kaykit/dungeon/models/`), `Wood_Log_A.gltf`, `Wood_Log_B.gltf` (`kaykit/resources/models/`), `post_lantern.gltf` (`kaykit/halloween/models/`).
- **Nhân vật & Bảng màu**: `Rogue_Hooded.glb` (`kaykit/adventurers/characters/`), `NaturePalette`.

---

## 3. Shader, Material & Kỹ thuật Tối ưu đã áp dụng
1. **Water Shoreline Foam (`world/shared/water_toon.gdshader`)**:
   - Trước: `edge_foam_depth` đạt `1.0` ngay mép giao cắt địa hình → tạo viền trắng đặc, góc cạnh theo đa giác bờ suối (`C:/tmp/art-audit/world/04_suoi_va_cau.png`).
   - Sau: nhân `edge_foam_depth` với sóng bọt động `edge_ripple` → viền bọt tơi mềm, tự nhiên cả trong Vertical Slice (`C:/tmp/art-audit/slice-v2/03_slice_stream_bank.png`) lẫn R1 thực tế (`C:/tmp/art-audit/world-after/04_suoi_va_cau.png`).
2. **MultiMesh Batching & Visibility Range**:
   - Toàn bộ cây, bụi, dương xỉ, cỏ 2 tầng, hoa, đá, đá cuội và cầu gỗ trong Vertical Slice dùng `MultiMeshInstance3D` + `visibility_range_end` (30–85m).
   - Tắt `cast_shadow` cho bụi nhỏ, cỏ, hoa, đá cuội và tinh thể để giảm gánh nặng shadow pass (chỉ giữ bóng cho cây và đá lớn).
3. **Ground Blending (`world/shared/vegetation.gdshader`)**:
   - Áp dụng `ground_blend = 0.45–0.65` cho cỏ, hoa, dương xỉ, cỏ ba lá để gốc cây cỏ hòa mượt vào màu cỏ nền.
4. **Lighting & Depth**:
   - `DirectionalLight3D` nắng ấm (`#FFF0D2`, energy `1.12`) + ambient trời mát (`#8BA8D6`, energy `0.36`) + `TONE_MAPPER_FILMIC` + `FOG_MODE_DEPTH` (38–115m) + `OmniLight3D` ấm ở đèn lồng cầu (`shadow_enabled = false`).

---

## 4. Kết quả Kiểm tra & Đo đạc Thực tế
- **`tools/prototype_smoke.gd` (headless)**: exit `0`, `[action_overlap] none`, `all_inside=true`.
- **`tools/_review_vertical_slice.gd` (1280×720, Intel UHD Graphics 730, đã tích hợp 4 asset Blender 5.3)**:
  - `01_slice_bridge`: `calls=71`, `objects=71`, `primitives=589,777`, `err=OK`
  - `02_slice_crystal`: `calls=59`, `objects=59`, `primitives=533,536`, `err=OK`
  - `03_slice_stream_bank`: `calls=68`, `objects=68`, `primitives=565,793`, `err=OK`
  - Toàn bộ 3 ảnh (`C:/tmp/art-audit/slice-blender-v3/*.png`) đã được kiểm tra trực tiếp: cầu gỗ đúng trục đường mòn, nước suối bọt mềm tự nhiên, đá đa dạng silhouette, lá súng hoa sen nổi trên suối, thân cây đổ rêu nấm + gốc cây rêu + biển chỉ đường gỗ đồng bộ phong cách Stylized Low-poly với nhân vật Chibi, không lỗi shader/material.
- **`tools/_review_world.gd` (R1 sau khi sửa `water_toon.gdshader`)**: exit `0`, xác nhận bờ suối ở `04_suoi_va_cau.png` hết viền trắng cứng.

---

## 5. Vấn đề còn tồn đọng & Hạng mục cần bổ sung
- **Blender**: Đã sử dụng **Blender 5.3.1** (`blender --background --python tools/blender/build_env_props.py`) để dựng và xuất trực tiếp 4 model `.glb` còn thiếu vào `assets/custom/environment/` *(Blender MCP vẫn chưa cần cấu hình vì có thể chạy thẳng Blender Python CLI)*.
- **Primitives trên cây Quaternius**: mỗi cây `CommonTree`/`Pine` + lá có mật độ tam giác tương đối cao khi bật shadow 4096 trên GPU tích hợp (`~530k–587k` primitives khi 42 cây cùng trong frustum). Trên mobile thực tế nên giảm `directional_shadow/size` xuống `2048` ở preset Medium/Low hoặc tạo LOD mesh thấp hơn cho tán cây ở xa.
- **Ngân sách draw call bản chính chưa sửa**: `R0 / 02_quang_truong` (`186` draw calls) và `R1 / 01_cong_bac` (`199` draw calls) vẫn vượt ngưỡng 140–150 do chưa áp dụng batching/LOD sâu cho khu vực làng.
- **Asset đề xuất bổ sung** (keyword tìm kiếm):
  - Thân cây đổ/gốc cây rêu: *"stylized low poly fallen log mossy stump"* (Quaternius / Fab).
  - Hoa súng/bèo ven suối: *"stylized lily pad water plant low poly"* (Quaternius / Sketchfab).
  - Biển chỉ đường gỗ thủ công: *"stylized wooden signpost low poly hand painted"* (Kenney / Fab).

---

## 6. Hướng triển khai tiếp theo cho toàn bộ map
1. Áp dụng cấu hình cụm bụi hoa (`Bush_Common_Flowers`) + cỏ 2 tầng (`Grass_Common_Tall`) + đá cuội (`Pebble_Round_*`) vào `prototype/world/nature_species.gd` và `tools/world/scatter_nature.gd` / `r1_scatter.gd`.
2. Thay dần các đá xám `kaykit/hexagon/rock_single_*` ở `R0` sang `Rock_Medium_1..3` để đồng bộ phong cách với `R1`–`R4`.
3. Gộp thêm prop nhỏ ở quảng trường `R0` và điều chỉnh `canopy_range` tại `R1` cổng bắc để đưa draw calls về dưới 140–150.
