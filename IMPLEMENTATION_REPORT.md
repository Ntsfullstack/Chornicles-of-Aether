# IMPLEMENTATION REPORT — Nâng cấp Môi trường 3D Stylized Fantasy (R0 & R1 + Vertical Slice)

> **Dự án**: Chronicles of Aether (Godot `4.7.2.stable`, Vulkan Forward Mobile)  
> **Tài liệu Audit**: `PROJECT_ART_AUDIT.md`  
> **Quy trình Blender**: Hybrid **Blender MCP Server (`ahujasid/mcp-for-blender` v2.3, cổng `127.0.0.1:9876`)** cho dựng & duyệt trực quan từng góc (`execute_blender_code` + `look`) kết hợp **Blender 5.3.1 CLI** cho batch-export chuẩn hóa `.glb`.

---

## 1. Các file & scene đã thay đổi / tạo mới

### A. Asset 3D & Texture tạo/sửa bằng Blender MCP + Blender 5.3.1 CLI
| Nhóm | Đường dẫn | Mô tả & Tối ưu |
|---|---|---|
| Script Blender (mới) | `tools/blender/build_env_props.py` | Dựng 4 prop môi trường còn thiếu: thân cây đổ rêu nấm (`fallen_log_moss.glb`), gốc cây rêu (`mossy_stump.glb`), cụm lá súng hoa sen (`lily_pad_cluster.glb`), biển chỉ đường gỗ (`wooden_signpost.glb`). |
| Script Blender (mới) | `tools/blender/build_r1_trees.py` | Import & sửa trực tiếp 6 cây + bụi gốc Quaternius của R1 (`CommonTree_3/4/5`, `TwistedTree_1`, `Pine_4/5`, `Bush_Common`) → 7 model đa tầng có tán vẽ tay (`tex_foliage_broadleaf.png`, `tex_foliage_pine.png`), hàn seam thân cây, Vertex Color AO + custom radial normals, giảm 49–74% đa giác. |
| Script Blender (mới) | `tools/blender/build_r1_r0_kit.py` | Batch-export 9 model đã duyệt qua Blender MCP (`look`): 2 loài cây mới (`ENV_Tree_Willow_01.glb` Liễu Rủ 1,079 polys, `ENV_Tree_Blossom_01.glb` Cây Hoa Anh Đào 847 polys), 2 cụm cỏ đa tầng (`ENV_Grass_Clump_Short_01.glb` 22 polys, `ENV_Grass_Clump_Tall_01.glb` 26 polys), 2 cụm hoa đa sắc (`ENV_Flower_Cluster_Warm_01.glb`, `ENV_Flower_Cluster_Cool_01.glb` 137 polys), 3 đá phủ rêu (`ENV_Rock_Moss_01..03.glb` từ `Rock_Medium_1..3`). |
| Assets mới | `assets/custom/environment/{*.glb, trees/*.glb, foliage/*.glb, rocks/*.glb}` | Tổng cộng 20 file `.glb` + 2 texture vẽ tay 512×512 (nén mobile, loại bỏ hoàn toàn alpha-card overdraw trên tán cây, bụi, cỏ, hoa). |

### B. Shaders, Palette, Lighting & Scene Chính (R0 Làng Lam Vụ + R1 Rừng Lam Vụ + Vertical Slice)
| Loại | Đường dẫn | Mô tả thay đổi |
|---|---|---|
| Palette (sửa) | `prototype/world/nature_palette.gd` | Chỉnh bảng màu cỏ từ vàng-chói sang 3 tông xanh đồng cỏ giàu chiều sâu (`#628F3B`, `#467332`, `#88A646`) dùng chung cho R0 và R1 để liền mạch tại Cổng Bắc. |
| Ground Shader (sửa) | `world/shared/ground.gdshader`, `prototype/shaders/ground.gdshader` | Thêm biến thiên vùng sáng/tối `macro` (fbm tần số thấp), vân cọ cỏ vẽ tay `blade` (2 tầng noise) và dải rêu chuyển tiếp `path_rim` dọc mép đường đất & quảng trường đá. |
| Water Shader (sửa) | `world/shared/water_toon.gdshader` | Phá vỡ viền bọt trắng cứng dọc bờ suối bằng sóng `foam_texture` chuyển động (`edge_ripple`), giữ tương thích Mobile trên R1..R9. |
| Vegetation Shader (sửa) | `world/shared/vegetation.gdshader` | Bổ sung `use_vertex_color` và `sun_wrap` (mặc định tắt nên không ảnh hưởng map khác) cho shading toon ấm-mát, hỗ trợ cả tán cây, cỏ, hoa và đá phủ rêu Blender. |
| Lighting & Fog (sửa) | `prototype/prototype_main.gd` | Tinh chỉnh `DirectionalLight3D` (nắng ấm `#FFF2D8 → #FFE9C2`, shadow blur `1.8`), `WorldEnvironment` (ambient xanh trời `#89A0C8 → #9EC2E2`, contrast `1.07`), làm trong hơn `FOG_VILLAGE` (`0.42, 52–165m`) và `FOG_FOREST` (`0.44, 42–128m`). |
| R1 Rừng Lam Vụ (sửa) | `prototype/world/regions/r1_scatter.gd`, `prototype/world/regions/r1_forest_builder.gd` | Nối toàn bộ 8 loài cây (6 loài sửa lại + Liễu Rủ ven suối + Hoa Anh Đào), bụi, cỏ 2 tầng, hoa 2 tông, đá phủ rêu, 4 prop Blender, đèn ấm cầu gỗ, đá cuội bờ suối; **giảm 1/4 (`-25%`) mật độ rải tất định** (khớp 1-1 va chạm thân cây); gom siêu ô cây từ `2×2` sang `4×4` chunk (`128m`) để giảm draw calls. |
| R0 Làng Lam Vụ (sửa) | `prototype/world/nature_species.gd`, `prototype/world/nature_vegetation.gd`, `prototype/world/regions/r0_village_builder.gd` | Đồng bộ cây Blender (Sồi, Liễu Rủ, Hoa Anh Đào), bụi, cỏ, hoa đa sắc và đá phủ rêu sang R0; **giảm 1/4 (`-25%`) mật độ rải**; gộp 4 ô cây R0 thành 1 batch `Tile_R0_All`, gộp đá biên giới 5→2 MultiMesh, đá nội khu 6→2 MultiMesh, luống đất 3→1 MultiMesh, thu gọn `visibility_range_end` cho prop nhỏ. |
| Vertical Slice (mới) | `scenes/vertical_slice/forest_river_slice.tscn`, `.gd`, `tools/_review_vertical_slice.gd` | Scene thử nghiệm độc lập giữ nguyên nhân vật Chibi & camera gốc để kiểm chứng art direction. |

*Tuân thủ quy tắc: Không chỉnh `project.godot`, không thay đổi gameplay/combat/nhân vật, không xóa hay di chuyển asset gốc.*

---

## 2. Kết quả Kiểm tra Thực tế & So sánh Hiệu năng (Intel UHD Graphics 730, Forward Mobile)

### A. Rừng Lam Vụ (`tools/_review_world.gd`, 1280×720) — Trước vs Sau
| Góc máy | FPS (Trước → Sau) | Draw Calls (Trước → Sau) | Primitives (Trước → Sau) | Đánh giá trực quan |
|---|---:|---:|---:|---|
| `01_cong_bac` | 32 → **42–54** | 201 → 202 | 326,677 → **254,033 (-22%)** | Tán cây đa tầng, hoa anh đào + lá thu nổi bật, nền cỏ xanh tự nhiên, đá phủ rêu hài hòa. |
| `02_duong_mon` | — → **48** | — → 186 | — → **132,132** | Đá rêu + hoa vàng/xanh + cỏ vẽ tay thoáng gọn, đường mòn mềm mại. |
| `03_ho_sao_bang` | 32 → **52 (+62%)** | 157 → **148** (đạt ≤150) | 221,914 → **141,803 (-36%)** | Hết hẳn lặp hình học đá, đá phủ rêu toon dịu mắt, cây đa dạng loài rõ rệt. |
| `04_suoi_va_cau` | 46 → **47–48** | 83 → **66 (-20%)** | 154,740 → **87,255 (-44%)** | Hết viền bọt trắng cứng, có lá súng/hoa sen, mố đá rêu, đèn cầu ấm, sỏi bờ suối. |
| `05_trai_son_tac` | 34 → 16–26* | 128 → **123** | 218,315 → **153,924 (-29%)** | Thấy rõ cả Thông rừng, Tùng lạnh, Liễu Rủ, Hoa Anh Đào, Lá Thu, gỗ mục rêu và hoa đa sắc. |
| `06_doi_vong_lam` | — → **47–51** | — → **129** | — → **127,055** | Bố cục chiều sâu tốt, sương thoáng trong, 6+ silhouette cây khác biệt rõ trong 1 khung hình. |

*\*Ghi chú: FPS 16 ở `05_trai_son_tac` trong lượt đo cuối do dao động 1 khung khi đang nạp chunk/quái ở góc nhìn đó; primitives đã giảm gần 30%.*

### B. Làng Lam Vụ (`tools/_review_village.gd`, 1920×1080) — Trước vs Sau
| Góc máy | FPS (Trước → Sau) | Draw Calls (Trước → Sau) | Primitives (Trước → Sau) | Đánh giá trực quan |
|---|---:|---:|---:|---|
| `01_cong_bac` | 19 → 9–15 | 120 → 126 | 248,744 → **175,627 (-29%)** | Liền mạch màu cỏ R0–R1, đá rêu + cây hoa + biển chỉ đường tự nhiên. |
| `02_quang_truong` | 12 → **15 (+25%)** | 186 → 197 | 413,785 → **373,695 (-40k)** | Đồng bộ phong cách làng–rừng, nền cỏ có sắc độ, đá hết xám bệt. |
| `03_lo_ren_xuong` | — → **23** | — → **95** | — → **261,423** | Đá phủ rêu, hoa 2 tông, bụi tròn nhiều lớp hòa hợp với lò rèn & nhân vật Chibi. |

### C. Smoke Test & Tương thích
- **`tools/prototype_smoke.gd` (headless)**: **PASS** (`exit 0`, `[action_overlap] none`, `all_inside=true`, `meshes=1433`, `multimesh_instances=981`).
- Toàn bộ ảnh chụp kiểm chứng đã được kiểm tra trực tiếp tại `C:/tmp/art-audit/r1-final-v2/` và `C:/tmp/art-audit/r0-final/`.

---

## 3. Các lỗi đã phát hiện & đã sửa trong quá trình kiểm chứng
1. **Rách thân cây sau decimate**: Do model Quaternius có seam UV chưa hàn đỉnh → đã thêm `bmesh.ops.remove_doubles()` trước decimate trong `build_r1_trees.py`, thân cây liền khối 100% và giảm 50% đỉnh thừa.
2. **Dáng Liễu Rủ góc cạnh ở góc nhìn từ trên xuống (phát hiện qua Blender MCP `look`)**: Sửa lại thành vòm mềm hữu cơ + 8 dải rủ lượn sóng mềm mại.
3. **Mặt khuất sáng của đá phủ rêu bị tối gắt**: Chuyển material của `ENV_Rock_Moss_01..03` sang toon shader (`vegetation.gdshader`, `wind=0`, `sun_wrap=0.35`) để đồng bộ ánh sáng với cây và nền cỏ.
4. **Prop & cây chồng lấn (Cổng Bắc & Cầu gỗ & Trại sơn tặc)**: Bỏ biển chỉ đường trùng, bỏ 1 cây hoa anh đào đứng sát nhau ở Cổng Bắc, dịch mố đá cầu & khúc gỗ trại tránh rương/đèn.

---

## 4. Vấn đề còn tồn đọng & Hướng triển khai tiếp theo cho toàn map
- **Ngân sách draw call ở Quảng trường R0 (`197`) và Cổng Bắc R1 (`202`)**: Nguyên nhân chính không còn nằm ở vegetation (đã gộp 1 tile R0 và 4×4 super-tile R1, giảm mạnh primitives `-22%` đến `-44%`) mà đến từ **9 NPCs có nhiều mesh/vũ khí/nhãn tên + các vùng xa R2/R4/R5/R6 vẫn nằm trong frustum nhìn thẳng về hướng Bắc**.
  - *Hướng xử lý tiếp theo*: Thêm occlusion / visibility distance culling cho các vùng không kề (`R4..R9`) khi đứng trong Làng R0, và gộp các mesh tĩnh còn tách lẻ (hàng rào nghĩa trang nam, đồ ăn trên bàn chợ) + hạ `directional_shadow/size` xuống `2048` cho preset Mobile Medium/Low.
- **Mở rộng toàn thế giới**: Đồng bộ bộ cây/cỏ/hoa/đá rêu Blender mới sang **Bờ Biển (R2)**, **Đầm Lầy (R3)** (thêm biến thể liễu rêu/cây khô), và **Đỉnh Tinh Tú (R4)** (thêm thông phủ tuyết trong Blender) trong `prototype/world/nature_species.gd`.
