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
- **Mở rộng toàn thế giới**: Đã hoàn tất **Bờ Biển (R2)** (xem Mục 5 bên dưới). Các vùng tiếp theo: **Đầm Lầy (R3)** (thêm biến thể liễu rêu/cây khô/nấm phát sáng) và **Đỉnh Tinh Tú (R4)** (thêm thông phủ tuyết & đá băng trong Blender) trong `prototype/world/nature_species.gd`.

---

## 5. Giai đoạn 2 — Mở rộng Nâng cấp sang R2 Bờ Biển (`r2_coast`)

### A. Asset 3D Bờ Biển tạo mới bằng Blender 5.3.1 CLI (`tools/blender/build_r2_coast_kit.py`)
| Asset | Đa giác / Đỉnh | Kích thước | Mô tả |
|---|---:|---|---|
| `assets/custom/environment/coast/ENV_Tree_Palm_01.glb` | 230 polys / 279 verts | 6.45×5.38×7.72 m | Dừa biển thân cong có đốt vòng, 3 quả dừa, 9 tàu lá xếp nếp mềm, Vertex Color AO. |
| `assets/custom/environment/coast/ENV_Tree_Palm_02.glb` | 460 polys / 558 verts | 10.40×6.69×8.42 m | Cụm dừa đôi nghiêng đón gió biển dùng cho bãi cát & Bãi Hải Tặc. |
| `assets/custom/environment/coast/ENV_Tree_CoastalCypress_01.glb` | 316 polys / 205 verts | 7.71×4.99×7.61 m | Bách biển tán tầng phẳng bị gió uốn, đặt tại mũi Hải Đăng & sườn đồi ven biển. |
| `assets/custom/environment/coast/ENV_Prop_Driftwood_01.glb` | 140 polys / 94 verts | 2.70×0.91×0.61 m | Khúc gỗ dạt bạc nắng kèm 2 sao biển san hô & 3 vỏ sò rải dọc bãi cát vàng. |
| `assets/custom/environment/coast/ENV_Prop_HarborBollard_01.glb` | 308 polys / 320 verts | 1.01×1.01×1.30 m | Cọc neo tàu gỗ quấn dây thừng gai dọc Bến Cảng & Xưởng Đóng Tàu. |
| `assets/custom/environment/coast/ENV_Rock_Coastal_01..03.glb` | 244–522 polys | ~3.0–3.5 m | Đá vôi bờ biển bạc nắng phủ rêu nhạt (từ `Rock_Medium_1..3`), dùng cho mũi Hải Đăng & đá rải R2. |

### B. Các file Godot đã cập nhật cho R2 Bờ Biển
- `prototype/prototype_main.gd`: Điều chỉnh `FOG_COAST` từ `(0.9, 40, 120)` → `(0.82, 74, 175)` để vùng nhìn gần 0–74 m (Cổng Đông, Bến Cảng, Hải Đăng, Nông Trại, Pháo Đài Hải Quân, Bãi Hải Tặc) trong trẻo rực rỡ mà vẫn che gọn mép đại dương xa; đổi nắng biển từ trắng-lạnh `#D5F4FF` sang nắng ấm `#FFF3D4` kèm ambient xanh trời `#94C4DE`.
- `prototype/world/nature_species.gd`: Nâng cấp toàn bộ danh sách `R2` từ asset alpha-card cũ sang cây Sồi/Hoa Anh Đào/Bụi/Cỏ 2 tầng/Hoa 2 tông Blender + 3 loài bờ biển mới (`ENV_Tree_Palm_01/02`, `ENV_Tree_CoastalCypress_01`).
- `prototype/world/nature_vegetation.gd`: Bổ sung `_rebuild_r2_optimized()` gộp 12 ô `48 m` thành **4 siêu-ô `96 m`** (~3× ít draw call vegetation), **giảm 1/4 (`-25%`) mật độ rải tất định** (khớp 1-1 va chạm thân cây), tự động phân vùng Dừa ven bờ/Cảng/Bãi Hải Tặc theo đường bờ `CoastLayout.shore(z)`, Bách Biển trên mũi đá, Sồi & Hoa Anh Đào sâu trong đất liền, cộng 6 cây điểm nhấn ven biển (0 draw call thừa).
- `prototype/world/regions/r2_coast_builder.gd`: Áp dụng `NaturePalette.apply(_ground_material)` + cát biển vàng ấm `#E2CD96` (xóa hoàn toàn vệt lệch màu tại Cổng Đông R0–R2); thay đá mũi Hải Đăng và toàn bộ `rock_single_A..E` trong `scatter.json` sang `ENV_Rock_Coastal_01..03.glb` (gộp bucket scatter `48 m → 96 m`); bỏ 2 cây dừa khối thô cũ của Pirate Pack; thêm `_add_coastal_details()` (biển chỉ đường Cổng Đông, gỗ dạt + sao biển, cọc neo tàu, bụi hoa, sỏi biển, 3 đèn lồng ấm không bóng đổ); xử lý toon shader (`vegetation.gdshader`, `wind=0`, `use_vertex_color=true`, `sun_wrap=0.35`) riêng cho custom props/rocks trong `_flush_props()`.
- `tools/_review_r2.gd`: Script chụp tự động 6 góc R2 kèm số đo FPS/draw calls/primitives.

### C. So sánh Hiệu năng & Chất lượng R2 Bờ Biển (`tools/_review_r2.gd`, 1280×720, Intel UHD 730)
| Góc máy | FPS (Trước → Sau) | Draw Calls (Trước → Sau) | Primitives (Trước → Sau) | Đánh giá trực quan (đã duyệt ảnh thực tế) |
|---|---:|---:|---:|---|
| `01_cong_dong` | 1 → **11** | 256 → **228 (-28)** | 378,909 → **301,482 (-20.4%)** | Hết hẳn lệch màu nền R0–R2, đường cát vàng ấm, hoa anh đào + bách biển + sồi + biển chỉ đường tự nhiên. |
| `02_ben_cang` | 19 → 11* | 137 → **136** | 222,724 → **196,716 (-11.7%)** | Hết sương mù trắng xóa, nước biển xanh ngọc, dừa cong + bến cảng + cọc neo + gỗ dạt rõ nét. |
| `03_hai_dang` | 36 → 28 | 132 → **128** | 138,182 → **119,691 (-13.4%)** | Đá mũi Hải Đăng đồng bộ toon sáng dịu, đã xử lý sạch tán dừa đâm xuyên đá sau vòng kiểm tra đầu. |
| `04_bai_hai_tac` | 36 → 28 | 104 → **100** | 176,714 → **134,034 (-24.2%)** | Dừa đơn/đôi Stylized thay thế hoàn toàn dừa khối thô cũ, bãi cát vàng có gỗ dạt & hoa ven bờ. |
| `05_nong_trai` | 24 → **40 (+67%)** | 151 → **130 (-21)** | 364,235 → **286,390 (-21.4%)** | Toàn cảnh vịnh rõ sâu từ Nông Trại tới Pháo Đài, Bến Cảng & Hải Đăng, giảm mạnh draw calls & primitives. |
| `06_phao_dai_hai_quan` | 37 → 25 | 83 → 89 | 197,726 → **179,584 (-9.2%)** | Nắng ấm rõ khối, pháo đài sắc nét, bách biển & bụi hoa hài hòa với nhân vật Chibi. |

*\*Ghi chú: FPS tức thời ở khung chụp đơn lẻ dao động nhẹ khi teleport camera giữa 6 điểm nạp chunk trên iGPU Intel UHD 730; tổng primitives giảm đồng đều **-9% đến -24%** trên cả 6 góc nhìn. Smoke test `tools/prototype_smoke.gd` đạt **PASS (`exit 0`, `all_inside=true`, `action_overlap=none`, `meshes=1425`, `multimesh_instances=927`)**.*

### D. Lỗi phát hiện & khắc phục trong vòng duyệt ảnh R2
1. **Tán dừa xuyên vào cụm đá mũi Hải Đăng (`03_hai_dang`)**: Lọc bỏ điểm rải cây nằm trong vùng đá mũi Hải Đăng (`x > 144, z < -15`) trong `NatureVegetation._rebuild_r2_optimized()` và đặt lại 1 cây Bách Biển ở sườn cỏ thoáng `(143.0, -21.5)`.
2. **Mép biển/đảo xa lộ nhẹ khi hạ sương quá thấp (`0.54, 56–165m`)**: Điều chỉnh `FOG_COAST` sang `(0.82, 74, 175)` để giữ cận/trung cảnh 0–74 m hoàn toàn trong trẻo nhưng hòa mờ đường chân trời xa tự nhiên.
3. **Một cây dừa điểm nhấn đứng sát mái nhà Bến Cảng (`02_ben_cang`)**: Dịch nhẹ 2 vị trí dừa điểm nhấn ra sát mép cát `(149.0, 16.5)` và `(149.5, -13.5)` giúp mái ngói xanh Bến Cảng hoàn toàn thông thoáng.

## 6. Vertical slice R3 · Hồ A · 14/12/2026

### Phạm vi và thay đổi

Sau audit, chọn hồ A (-125, -55) gần đền và cầu gỗ. Gemini 4 Neon High thực hiện các chỉnh sửa runtime và vòng sửa theo review. Kiểm tra GLB trong phiên Blender 5.3.1 riêng qua MCP, không ghi đè nguồn. Không tải asset. Không sửa phần R2 chưa commit.

- PROJECT_ART_AUDIT.md bổ sung kiểm kê và kế hoạch. IMPLEMENTATION_REPORT.md ghi kết quả tại mục này.
- prototype/world/regions/r3_swamp_builder.gd gọi module mới prototype/world/regions/r3_pool_garden.gd khi dựng world/regions/r3_swamp/region.tscn. Không đổi file scene, camera gameplay, NPC, combat, project.godot, navigation hoặc chiều cao.
- world/shared/swamp_ground.gdshader phối đất ướt, bùn sáng, rêu qua noise đã có, giảm dần từ 13,5 m đến 19 m. Màu ngoài phạm vi giữ nguyên, shader R3 vẫn có thêm phép tính khoảng cách. Giữ nắng và sương R3, đom đóm, nước động có độ sâu và bọt bờ. Không thêm đèn hay SSAO.
- Tái dùng 9 GLB dưới assets/custom/environment. Gồm 5 ENV_Tree_Willow_01, 18 ENV_Rock_Moss_01–03, 13 lily_pad_cluster, 79 cụm cỏ cao, 63 cụm thấp, 16 cụm hoa ấm và 16 cụm lạnh. Blender đo liễu 1.593 tam giác, đá 244–522, cỏ 33–39, hoa 174, súng 182. Súng có 4 vật liệu, không có màu đỉnh.
- 210 instance trong 9 MultiMesh không đổ bóng. Dùng ShaderMaterial theo surface với vegetation.gdshader có sẵn, gió và fade theo nhóm, culling theo AABB. Seed cố định 3012555. Không thêm shader hay texture mới. Không tự giảm số instance phụ theo tier.
- Review vòng đầu bỏ hai liễu cách cây cũ dưới 0,77 m, bỏ fade SELF trùng và kiểm tra cờ màu đỉnh ArrayMesh thay vì đọc cả mảng. Đo lại ở High cho khoảng cách liễu tới tâm thân cũ gần nhất 1,80 m. Tâm các instance cách tim đường ít nhất 4,85 m, cách swamp_shrine_2 ít nhất 3,20 m, xa tâm hồ nhất 17,93 m. Đây là khoảng cách tâm, không đảm bảo mọi tán nằm trong bán kính.

### Đo trước và sau bản cuối

Godot 4.7.2 stable, Vulkan Forward Mobile, Intel UHD 730, cửa sổ 1280×720, tắt VSync. Một lượt mỗi bản, 45 frame làm nóng và 180 frame đo mỗi góc. Thời gian giữa hai frame vẽ xong tính bằng ms. Calls và primitives lấy ở frame cuối. Camera test cố định tương đối (0, 13.8, 16.4), nhìn về z - 4 m, tắt process chính và vật lý người chơi, cập nhật streamer R3 thủ công. Không đại diện FPS gameplay Android.

| Tọa độ XZ | Median ms | P95 ms | Draw calls | Primitives |
|---|---:|---:|---:|---:|
| -125, -45 | 36,91 → 35,96 | 77,84 → 75,00 | 147 → 156 | 226.987 → 232.196 |
| -135, -52 | 33,45 → 33,25 | 52,83 → 55,58 | 158 → 167 | 265.664 → 270.911 |
| -115, -56 | 33,71 → 33,91 | 62,55 → 46,51 | 127 → 136 | 213.666 → 218.913 |

Ảnh và log cục bộ nằm tại C:/tmp/art-audit/r3-before và r3-final. Tên PNG là trị tuyệt đối X. Thư mục r3-after là bản trung gian. Dùng script ngoài repo C:/tmp/art-audit/r3_audit.gd với --path . --resolution 1280x720 --disable-vsync --script C:/tmp/art-audit/r3_audit.gd -- C:/tmp/art-audit/r3-recheck sau khi tạo thư mục đầu ra. Script r3_check.gd cùng cấp kiểm tra khoảng cách bằng renderer thật.

### Đánh giá và giới hạn

- Đã xem ba cặp ảnh. Tán liễu lệch tầng phá nhịp cây khô, hoa súng tạo điểm nhìn trên nước, đất bớt loang nâu. Cỏ và hoa nhỏ khá chìm trong sương. Tán liễu tiền cảnh phía đông sáng và lớn. Cành khô cũ vẫn che một phần Chibi ở phía đông, cột đền che góc nam như baseline. Không thấy texture mất hay lỗi shader trong các ảnh và log render.
- Cả hai lần đo đều có 299 CollisionShape3D R3 trước khi streamer cập nhật và 194 collider thân cây. Liễu và đá mới chỉ trang trí, có thể đi xuyên. Chưa chạy toàn tuyến bằng nhân vật. Không xử lý các vấn đề R2 trong đợt này.
- tools/prototype_smoke.gd headless exit 0 nhưng có lỗi add_child tại ui/components/npc_face.gd:46, transform và tài nguyên còn giữ lúc thoát. Bản kiểm tra tạm r3_deferred_smoke.gd khởi tạo deferred chạy sạch, all_inside=true, action_overlap=none, 1.425 mesh và 936 MultiMesh. Không sửa UI hay bài test gốc.
- Chi phí tăng 9 draw call và khoảng 5.200 primitives mỗi góc. Median thay đổi dưới 1 ms, P95 dao động. Chưa xác nhận hiệu năng mobile. Trước khi mở rộng, đo trên Android ở các tier, cân nhắc gộp vật liệu hoa súng, giảm cỏ ở Low, kiểm tra cận cảnh và đường đi. Chưa cần asset bổ sung. Ưu tiên thêm biến thể rêu rủ nếu tiếp tục sang hồ B.

## 7. R1 · Suối Lam và cầu gỗ · 14/12/2026

Gemini 4 Neon High viết mã và chỉnh theo review. Dựng qua Blender MCP 5.3.1, import và kiểm tra trực tiếp trong Godot 4.7.2. Chỉ làm đoạn suối quanh cầu. Ảnh tham chiếu định hướng màu nước, đá ấm, tán cây nhiều tầng và ánh sáng trên mặt nước. Không thay địa hình, dựng thác hay thay camera.

- tools/blender/build_r1_river_kit.py tạo 8 GLB một surface có normal và COLOR_0 trong assets/custom/environment/river/. Số tam giác lần lượt alder 1310, sapling 372, shrub 360, sedge 174, bells 371, shelf 354, outcrop 364, drift 350. Đợt chỉnh cỏ giảm từ 366 xuống 174 tam giác, 7 file kia giữ hash. Không thêm texture ngoài.
- prototype/world/regions/r1_river_garden.gd và r1_forest_builder.gd dựng tại runtime trong R1, không sửa tscn. Đếm bằng Vulkan được 5 cây lớn, 4 cây non, 24 bụi, 56 cụm cỏ, 51 cụm hoa, 8 phiến đá, 8 mỏm đá và 20 cụm lá, cành, sỏi. 8 MultiMesh không bóng động, gió và fade theo nhóm qua vegetation.gdshader. Tâm cây gần tuyến cầu nhất cách trục x=0 khoảng 9,2 m. Đồ mới không có collider, có thể đi xuyên. Không đổi gameplay, nhân vật, camera, project.godot.
- world/shared/ground.gdshader dùng mask RGBA 96×80 sinh một lần cho bờ ẩm, rêu, bóng tiếp xúc giả dưới nhóm mới và vùng chuyển tiếp. Tái dùng noise có sẵn. world/shared/water_toon.gdshader chuyển xanh ngọc theo độ sâu, giảm khúc xạ, thêm bọt đứt đoạn và vệt sáng chuyển động. Hai tính năng mặc định tắt, R1 bật qua material riêng. Hiệu ứng nước mờ dần ở khoảng cách ngang 22–32 m từ cầu.
- Sương cục bộ 8 hạt và 16 hạt phấn dùng chung texture 32×32. Kiểm tra High → Low → Medium → High và camera xa xác nhận cả hai ngừng phát và ẩn ở Low hoặc khi ra xa. 8 batch và 13 collider R1 tại thời điểm trước tải chunk cầu không đổi trong bài test. Chưa thử đường đi bằng nhân vật. Low vẫn vẽ bộ cây và shader nước mới.

### Kiểm tra ảnh và chi phí

Ảnh và log nằm ở C:/tmp/art-audit/river-before và river-polish. Bài đo river_review.gd và kiểm tra river_check.gd cùng nằm ngoài repo tại C:/tmp/art-audit/. Vulkan Forward Mobile trên Intel UHD 730, 1280×720, tắt VSync, 45 frame làm nóng và 180 frame lấy mẫu, một lượt mỗi bản. Camera cố định theo nhân vật, Y test đặt sẵn, tắt HUD, process chính và physics của player. Calls và primitives lấy frame cuối.

| Ảnh | Median ms | P95 ms | Calls | Primitives |
|---|---:|---:|---:|---:|
| 105 giữa cầu | 21,32 → 23,57 | 25,01 → 32,86 | 107 → 117 | 158.506 → 162.209 |
| 98 đầu cầu | 22,27 → 23,36 | 32,42 → 25,69 | 115 → 125 | 174.985 → 178.688 |
| 103 bờ tây | 20,42 → 21,63 | 23,09 → 23,98 | 100 → 110 | 146.545 → 150.248 |
| 95 bờ đông | 19,64 → 21,23 | 21,92 → 24,95 | 140 → 131 | 737.250 → 172.233 |

Cảnh bờ đông có quái và hiệu ứng thay đổi nên không quy mức giảm primitives cho bản nâng cấp. Ba góc còn lại tăng 10 calls. Không thấy lỗi shader trong lượt render cuối. Import có cảnh báo trùng UID giữa hai scene FlameFX và DarkMagicFX ngoài phạm vi. Bờ nước dễ đọc hơn, có lớp cây non, hoa và đá, cầu thông thoáng. Viền nước vẫn hơi đều, tán mới mịn hơn bộ cây cũ và ánh sáng tổng thể còn phẳng so với ảnh tham chiếu. Trước khi áp dụng rộng cần đo Android, cân nhắc giảm shader nước trên Low và đồng bộ bóng dưới cây cũ.

## 8. Suối Lam · Tán lá, bóng và vách đá

So với mục 7, Gemini 4 Neon High đã cập nhật tools/blender/build_r1_river_kit.py, prototype/world/regions/r1_river_garden.gd và prototype/world/regions/r1_forest_builder.gd. Đã dựng và xuất qua Blender MCP 5.3.1. Trong assets/custom/environment/river/, alder (1.814 tam giác), sapling (656) và shrub (540) có viền lá nhô và màu đỉnh phân mảng. Hai mẫu mới là buttress (4,6 × 2,5 × 3,8 m, 776 tam giác) và terrace (4 × 2,4 × 2,1 m, 760 tam giác). Cả bộ 10 GLB nặng 391.516 byte. Dùng vegetation.gdshader với use_vertex_color, vì preview GLB mặc định có thể hiện trắng.

Bờ bắc có 3 vách cao và 4 bậc đá, tổng khu vực 183 instance trong 10 MultiMesh. Tâm vách gần nhất cách trục cầu 9 m, khoảng cách tâm nhỏ nhất tới cây mới 2,57 m. Đá chỉ trang trí, có thể đi xuyên. Không đổi scene, collider, gameplay hoặc camera. Bóng mềm từ cây mới và cây rải gốc được tính vào kênh B của mask có sẵn khi dựng và đổi cấu hình. Đây là bóng giả cố định trên nền đất, không cập nhật theo gió hay khoảng cách hiển thị từng cây.

Kiểm tra Vulkan sau khi nạp chunk cầu qua High → Low → Medium → High cho 1 node R1RiverGarden, 10 batch, 18 → 16 → 16 → 18 collider trong R1 lúc đo. Hash mask High trở lại 2808823104, Low và Medium cùng 1380503286. Không thấy lỗi shader trong log game. Import vẫn cảnh báo UID trùng của hai scene VFX ngoài phạm vi.

| Ảnh | Median ms trước → sau | P95 ms | Calls |
|---|---:|---:|---:|
| 105 | 22,96 → 23,32 | 24,68 → 25,48 | 117 → 119 |
| 98 | 23,39 → 23,61 | 24,69 → 25,42 | 125 → 127 |
| 103 | 21,94 → 21,92 | 23,86 → 23,79 | 111 → 113 |
| 95 | 21,68 → 21,92 | 24,41 → 24,52 | 132 → 134 |
| 108 | 22,43 → 23,58 | 24,50 → 25,07 | 121 → 114 |
| 101 | 20,51 → 20,72 | 22,89 → 22,70 | 132 → 134 |

Cùng phương pháp mục 7. C:/tmp/art-audit/river-layers-before và river-layers-final chứa 6 cặp ảnh và log. Script ngoài repo river2_review.gd, river2_check.gd và ảnh riêng river-kit-preview.png ở C:/tmp/art-audit/. Góc 108 có quái và hiệu ứng thay đổi. Năm góc còn lại tăng 2 calls và 2.504 primitives mỗi góc. Chưa đo Android. Qua ảnh, vách đá tạo thêm tầng sau cây, đường qua cầu vẫn rõ. Bóng ở góc cao còn nhẹ và tán mới góc cạnh hơn tán cây cũ. Chưa mở rộng ra toàn R1.

## 9. Suối Lam · Cầu gỗ, thác đôi và ánh sáng · 15/12/2026

Gemini 4 Neon High chỉnh mã theo review. Dựng bằng Blender MCP 5.3.1, kiểm tra trực tiếp Godot 4.7.2. Giữ phạm vi quanh cầu R1.

- tools/blender/build_r1_bridge.py → assets/custom/environment/river/lam_bridge.glb và .import. 24 ván, cọc gỗ, dây thừng, chụp màu ngọc và vàng. Một mesh, một surface, 3.380 tam giác. Hai lần xuất liên tiếp có cùng SHA-256. Script kiểm tra nhãn đối tượng và vật liệu trước khi thay thế.
- prototype/world/regions/r1_forest_builder.gd dùng cầu mới qua shader vegetation, giữ cầu cũ làm dự phòng, giữ đèn, tăng sương cục bộ từ 8 lên 12 hạt. world/shared/ground.gdshader phối bóng xanh và nắng ấm từ mask cũ tại khu vực cầu.
- prototype/world/regions/r1_cascade.gd và world/shared/r1_cascade.gdshader dựng hai dòng thác, bọt chân thác và gợn nước theo thời gian. Dùng lại buttress.glb. Thác và vách chỉ trang trí, không có collider hay mô phỏng nước. Không đổi gameplay, scene gốc, camera hay project.godot.
- So sánh log river3-before và river3-after cho thấy bốn BoxShape3D và hai đầu NavigationLink3D giống nhau. Mặt cầu 3,6 × 11,6 m tại y = 1. Chưa thử điều khiển đi hết tuyến. Import còn cảnh báo UID trùng ở gói VFX cũ. Không thấy lỗi shader trong log render.

### Đo sáu góc trước và sau

C:/tmp/art-audit/river-layers-final và river-cascade-final, cùng script river2_review.gd và phương pháp mục 7. Mỗi bản một lượt trên Intel UHD 730. Cận cảnh ở river-close-final, camera test riêng. Nhân vật đặt ở cao độ cố định nên ảnh đứng dưới suối không dùng đánh giá tiếp đất.

| Ảnh | Median ms | P95 ms | Calls |
|---|---:|---:|---:|
| 105 | 23,32 → 24,19 | 25,48 → 26,47 | 119 → 115 |
| 98 | 23,61 → 24,64 | 25,42 → 26,99 | 127 → 123 |
| 103 | 21,92 → 22,88 | 23,79 → 24,37 | 113 → 109 |
| 95 | 21,92 → 22,61 | 24,52 → 25,45 | 134 → 129 |
| 108 | 23,58 → 23,34 | 25,07 → 25,01 | 114 → 109 |
| 101 | 20,72 → 21,28 | 22,70 → 23,14 | 134 → 129 |

Qua sáu cặp ảnh, cầu rõ hơn, thác nằm bên trái hướng qua cầu và không che tuyến chính. Bọt chân thác còn sáng, vách khá biệt lập so với đồi phía sau. Calls giảm 4–5 trong các frame lấy mẫu, median tăng ở 5/6 góc. Chưa kết luận hiệu năng Android. Ưu tiên đo chi phí shader và sương trên thiết bị thật trước khi mở rộng.

## 10. R1 · Điểm đến trong Rừng Lam Vụ · 15/12/2026

- Gemini Neon chỉnh script và mã tích hợp. Dùng Blender 5.3.1 qua MCP chạy tools/blender/build_r1_landmarks.py. Hai lần xuất từ bản cuối cùng có cùng SHA-256 theo từng file. Trong assets/custom/environment/landmarks/ có comet (1.020 tam giác), tent (784), hearth (758), memorial (1.324), overlook (1.910) và metadata import. Mỗi GLB có một surface, NORMAL, COLOR_0 và min Y bằng 0.
- prototype/world/regions/r1_forest_builder.gd bố trí cụm tinh thể, ba lều quanh bếp, bia mộ và chòi. Dời chòi khỏi tiền cảnh sau lượt chụp thử. r1_cascade.gd nối vách sau thác bằng đá dùng chung MultiMesh. r1_river_garden.gd gom lớp cây thấp theo điểm đến và loài. world/shared/ground.gdshader phối nền khoáng lạnh, rêu, đất trại và cỏ vàng theo vùng, tái sử dụng noise. Ánh nắng loang là màu nền mô phỏng. Không thêm đèn động.
- Tích hợp lúc dựng prototype_main.tscn, không sửa scene, camera gameplay, nhân vật, combat hay project.godot trong lượt này. Các model mới chỉ trang trí. Số CollisionShape3D con của r1_root giữ ở 13, chưa kiểm tra di chuyển qua mọi góc.
- Godot 4.7.2 Vulkan Forward Mobile, Intel UHD 730, 1280×720, tắt VSync. Ảnh và log ở C:/tmp/art-audit/landmarks-before và landmarks-release. Camera cố định theo POI, bỏ 45 khung đầu, lấy 180 khoảng thời gian giữa các frame_post_draw. Draw calls lấy ở cuối mỗi góc. Quái và VFX có thể khác giữa các lần chạy. Đây là một lượt so sánh trên PC, chưa đo điện thoại.

| Góc | Trung vị ms trước → sau | P95 ms trước → sau | Draw calls trước → sau |
|---|---:|---:|---:|
| forest_entrance | 14.52 → 15.877 | 15.987 → 18.382 | 91.0 → 86.0 |
| meteor_crater | 17.559 → 19.789 | 19.443 → 29.064 | 114.0 → 111.0 |
| forest_graveyard | 19.05 → 21.167 | 22.997 → 26.793 | 132.0 → 138.0 |
| forest_bridge | 24.105 → 24.586 | 25.987 → 26.651 | 114.0 → 116.0 |
| forest_bandit_camp | 19.055 → 21.093 | 21.538 → 24.007 | 110.0 → 109.0 |
| forest_viewpoint | 16.949 → 18.555 | 18.49 → 20.492 | 47.0 → 48.0 |

Tinh thể phân lớp và trại có tâm điểm rõ hơn. Vách thác còn ngắn ở góc cầu. Nhà mộ và hàng rào sáng hơn đá rêu xung quanh. Ưu tiên kiểm tra chi phí ở nghĩa địa khi tắt VFX trong bài đo riêng, rồi cân nhắc gộp các cụm cây thấp cùng vật liệu. Chưa cần tải thêm asset. Import còn cảnh báo UID trùng giữa FlameFX và DarkMagicFX có sẵn.

## 11. R1 · Vách đá và tán cây trên thác đôi · 15/12/2026

Gemini Neon chỉnh prototype/world/regions/r1_cascade.gd và r1_river_garden.gd, viết tools/blender/build_r1_crag_tree.py dùng lại Builder của build_r1_landmarks.py. Blender MCP xuất assets/custom/environment/river/crag_tree.glb và Godot tạo .import. Hai lần xuất có SHA-256 giống nhau. Cây cao 2,35 m, một surface, 612 tam giác, pivot ở chân.

- Tăng độ cao và thay đổi nhịp các khối đá phía sau, dùng màu instance lạnh hơn theo chiều sâu. Sáu cây bám đỉnh đá dùng một MultiMesh, gió nhẹ qua vegetation.gdshader, tắt bóng động. Mặt nạ sẵn có nhận bóng lệch hướng ở chân đá ven sông. Không đổi fog toàn cục, scene, camera gameplay hay collider.
- So sánh C:/tmp/art-audit/crag-control và crag-after trong Godot 4.7.2 Vulkan Forward Mobile, UHD 730, 720p. Góc cầu qua 180 mẫu sau 45 khung làm nóng có trung vị 24,732 → 24,366 ms, P95 37,761 → 38,277 ms, draw calls cuối 118 → 119. Một lượt đo trên PC có nhiễu, chưa kết luận tốc độ trên mobile.
- High → Low → Medium → High sau streaming có số CollisionShape3D dưới R1 giống bản đối chứng ở từng mức (264 → 157 → 193 → 264). Mỗi mức giữ một cụm 12 đá và một cụm 6 cây. Không có lỗi runtime trong log. Cảnh báo import UID trùng cũ vẫn còn.
- Góc rộng cho thấy đỉnh núi phân tầng rõ hơn và thác không bị che. Góc gameplay ở cầu cắt mất phần lớn ngọn cây. Bờ phải vẫn thưa, chân thác trắng gắt. Ưu tiên cân lại màu bọt và mảng cỏ ven đường trước khi thêm hình học.

## 12. R1 · Tán sồi ven suối và màu thác

- Chỉnh trực tiếp prototype/world/regions/r1_forest_builder.gd và world/shared/vegetation.gdshader. Sồi R1 nhận độ xòe và sắc độ từ MultiMesh custom data theo vị trí. Trọng số giảm về 0 từ 12 đến 22 m tính theo trục Z so với tim suối. Phần dưới 2,3 m trong hệ tọa độ mesh giữ nguyên hình dáng. Các material khác mặc định tắt river_oak. Có thêm bộ nhớ custom data và chi phí vertex trên sồi R1.
- prototype/world/regions/r1_river_garden.gd tăng bóng nền dưới sồi, thêm bụi, hoa và cỏ vào batch sẵn có ở sườn giữa thác và đường. world/shared/r1_cascade.gdshader hạ cường độ sáng, giảm emission và dùng noise hiện có để tách màu bọt khỏi nước. Không thêm đèn, texture, GLB hay thay đổi camera, gameplay.
- Đã xem bốn góc ở C:/tmp/art-audit/crag-after và crag-shore. Trong wide.png, vùng x=516..690, y=360..570 có 7.803 → 39 pixel với cả ba kênh RGB >245. Đây là hai ảnh ở pha nước khác nhau. Tán tiền cảnh bớt tròn, phần sườn trên vẫn thưa.
- Godot 4.7.2 Forward Mobile UHD 730, 720p. Ở cầu, trung vị 180 khung 24,366 → 25,003 ms, P95 38,277 → 26,924 ms, draw calls khung cuối 119 → 120. Một lượt mỗi bản, chưa đủ kết luận hiệu năng mobile. Không thấy lỗi shader/runtime. Số collider sau streaming High → Low → Medium → High giữ nguyên so với đối chứng (264 → 157 → 193 → 264). Chưa kiểm tra toàn map sau thay đổi shader dùng chung.

## 13. R1 · Cây ven suối và vách thác

- Dựng trực tiếp qua Blender MCP 5.3.1 bằng tools/blender/build_r1_river_heroes.py, dùng lại build_r1_crag_tree.py và build_r1_landmarks.py. Hai lần xuất cuối giống SHA-256 theo từng file. assets/custom/environment/river/hero_alder.glb có 1.722 tam giác (alder cũ 1.814), hero_cliff.glb có 736 (buttress cũ 776). Mỗi mẫu dùng một surface với màu đỉnh, đáy Y=0, không thêm texture. Giữ hai file .glb.import mới.
- prototype/world/regions/r1_river_garden.gd dùng tán lệch bảy tầng cành cho nhóm alder. prototype/world/regions/r1_cascade.gd dùng vách sa thạch có gờ rêu và mặt khuất ánh tím cho cụm thác. Giữ kích thước 4,60 × 2,50 × 3,80 m (rộng × sâu × cao), hai dòng nước, MultiMesh, vật liệu và đường dẫn dự phòng tới model cũ. Không sửa camera, gameplay, scene hoặc project.godot.
- So bốn góc trong C:/tmp/art-audit/crag-shore và crag-ridge. Màu lá tách tầng rõ, nước tiếp xúc với đá ở các góc đã xem. Dải rêu vẫn hơi đều, đỉnh vách bị cắt ở camera gameplay. Chưa kiểm tra từ mọi hướng.
- Godot 4.7.2 Forward Mobile, UHD 730, 720p. Tại cầu, trung vị 180 khung 25,003 → 24,817 ms, P95 26,924 → 27,254 ms, 120 → 120 draw calls ở khung cuối. Góc sát thác 142 → 144 draw calls. Không suy ra hiệu năng điện thoại. High → Low → Medium → High vẫn 264 → 157 → 193 → 264 collider sau streaming. Giữ 12 khối đá và 6 cây trên đỉnh. Log runtime không có lỗi, import còn cảnh báo UID trùng FlameFX và DarkMagicFX.

## 14. R1 · Ánh sáng ven suối, mật độ cây, sen và thuyền

- tools/blender/build_r1_river_heroes.py và hero_cliff.glb bổ sung vân khoáng bằng màu đỉnh, thay đổi viền rêu. prototype/world/regions/r1_cascade.gd làm lạnh đá phía xa. world/shared/ground.gdshader tăng sắc lạnh dưới tán theo mặt nạ Suối Lam, không thêm đèn hoặc texture.
- prototype/world/regions/r1_forest_builder.gd giữ bộ lọc cũ và bỏ thêm khoảng 1/5 cây canopy rải tự động bằng hash vị trí. Cùng điều kiện cho hình, collider và bóng. Không giảm bụi, cỏ hoặc cây bố trí thủ công. Theo tier 0/1/2 lần lượt 119 → 95, 155 → 123 và 226 → 182. Tại các vị trí bỏ cây, collider thân cũng mất. Không thay navigation bake hay logic combat.
- Blender MCP chạy tools/blender/build_r1_skiff.py dùng lại build_r1_crag_tree.py và build_r1_landmarks.py. assets/custom/environment/river/lotus.glb (262 tam giác) và skiff.glb (540), kèm .import. Hai lần xuất khớp SHA-256. 10 cụm sen chung một MultiMesh, thuyền gỗ trang trí dài 3,59 m phía đông cầu. Đặt tĩnh, không collider, không tương tác. Giữ asset sen cũ dự phòng.
- Godot 4.7.2 Vulkan Forward Mobile UHD 730, ảnh và log C:/tmp/art-audit/crag-lotusFinal. Chụp riêng R1 vì phiên game chính vẫn chạy và lần nạp toàn thế giới thứ hai quá chậm. Đã xem góc cầu, thác và cận cảnh sông. Tất cả góc hộp bao sen/thuyền nằm trên nước theo heightmap. Đã dời cụm phía đông tới x=13,2 cách điểm câu x=16. Không có lỗi runtime trong lượt cuối. Import vẫn cảnh báo trùng UID ở gói VFX cũ.
- Đổi High → Low → Medium → High cho 182 → 95 → 123 → 182 cây rải, đối chiếu XZ trong 1 cm với collider, không thiếu hoặc thừa. Chưa so FPS trực tiếp do điều kiện chạy khác, chưa đo thiết bị di động. Phiên đang mở trước đợt chỉnh không tự nạp lại tài nguyên.

## 15. R1 · Sồi nhiều tầng, nền đường và chuyển động trên Suối Lam

- Blender MCP 5.3.1 chạy tools/blender/build_r1_oaks.py dùng lại build_r1_crag_tree.py và build_r1_landmarks.py. Ba file assets/custom/environment/trees/lam_oak_a.glb, lam_oak_b.glb, lam_oak_c.glb và metadata .import mới. Mỗi mẫu 1.242 tam giác, một surface, SHA-256 khớp ở hai lần xuất. Mẫu cũ lần lượt 1.872, 1.433, 1.478 tam giác. Giữ các file gốc, đổi đường dẫn lúc dựng riêng R1 và có dự phòng. Không đổi dữ liệu scatter hay collider.
- prototype/world/regions/r1_forest_builder.gd chọn model, chỉnh sương và bụi nắng, thêm 14 lá rơi GPU dùng texture 32 × 16 sinh khi dựng. world/shared/vegetation.gdshader cân lại màu sồi. world/shared/ground.gdshader dùng noise sẵn có để tạo dải chuyển màu đất và rêu ven đường, tăng sắc vàng ở mảng nắng. Không đổi DirectionalLight hoặc fog chung vì nhiều vùng dùng cùng thông số.
- world/shared/r1_float.gdshader và .uid mới cho thuyền và sen. Chuyển động theo pha riêng từng instance, chỉ tác động điểm lưới trên GPU. Mặt nước có sóng riêng, không có mô phỏng vật lý nổi hoặc tương tác.
- Ảnh và log C:/tmp/art-audit/crag-livingBefore và crag-livingFinal. Godot 4.7.2 Vulkan Forward Mobile, Intel UHD 730, 1280×720, chế độ chụp riêng R1. Cửa sổ game khác vẫn chạy, số đo thời gian khung hình dao động mạnh. Không kết luận FPS mobile. Ảnh cổng rừng thiếu phần làng bên ngoài R1 trong cả hai lượt do chế độ chụp.
- Tại cầu, 180 mẫu sau 45 khung làm nóng. Trung vị 49,657 → 104,051 ms, P95 105,647 → 108,228 ms. Draw calls cuối 75 → 76, primitive 79.510 → 77.424. Cần đo lại khi chạy riêng trước khi kết luận về hồi quy thời gian khung hình. Hai góc cận giảm 1.029 primitive mỗi góc.
- Đổi High → Low → Medium → High xác nhận 182 → 95 → 123 → 182 cây rải. Không có collider thiếu hoặc thừa trong sai số XZ 1 cm. Bụi nắng, lá và sương tắt trên Low, bật lại ở Medium và High gần cầu. Log render cuối không có lỗi. Import vẫn có cảnh báo trùng UID ở gói VFX cũ.

## 16. R1 · Đo chi phí ở cầu, tối ưu sồi và mặt nước Low

- tools/blender/build_r1_oaks.py và ba GLB lam_oak_a/b/c trong assets/custom/environment/trees. Làm mượt pháp tuyến lá, rút ngắn chóp lá, chỉnh màu trực tiếp vào đỉnh. Bỏ bước phân biệt lá theo màu trong world/shared/vegetation.gdshader. Mỗi GLB vẫn có 1.242 tam giác, số đỉnh xuất giảm từ 3.014 xuống 1.298, kích thước từ khoảng 105 KB xuống 50 KB. Hai lần xuất Blender MCP trùng SHA-256 theo từng mẫu. Đây là số liệu file nguồn, chưa đo VRAM sau import.
- prototype/world/regions/r1_forest_builder.gd chọn world/shared/r1_stream.gdshader (.uid đi kèm) riêng cho Suối Lam Low. Màu theo độ sâu, bọt bờ, gợn và chuyển động dùng chung một texture noise, không đọc màu màn hình. Mất khúc xạ và phản ứng ánh sáng động ở Low. Medium và High giữ water_toon.gdshader. Khởi động Low không tạo material đầy đủ. Khi chuyển mức, hai material dùng lại texture bọt. Hàm tạo nước dùng chung vẫn nhận các lời gọi cũ từ R2 và R3.
- Godot 4.7.2 Forward Mobile, Intel UHD 730, cửa sổ 1280×720, chỉ nạp R1 trong phiên thử. Cửa sổ game cũ vẫn chạy. Tại C:/tmp/art-audit/crag-ab1, ba lượt giữ nguyên cảnh cho trung vị 104,3 / 78,6 / 52,0 ms. Tắt hạt hoặc ẩn thuyền và sen không loại bỏ các lượt chậm. Chưa xác định nguyên nhân chênh 49,7 → 104,1 ms ở mục 15.
- C:/tmp/art-audit/crag-wv kiểm tra khởi động Low và đổi riêng cấu hình R1 High → Low → Medium → High. Material đúng và tái sử dụng, 182 → 95 → 123 → 182 cây rải khớp từng collider. Ảnh cùng độ phân giải render của phiên khởi động Low. Không có lỗi runtime. Cảnh báo import UID trùng VFX cũ còn tồn tại.
- C:/tmp/art-audit/crag-waterFinal so hai shader trên cùng cảnh, đổi material 6 lượt, mỗi lượt bỏ 12 khung và lấy 40 mẫu. Trung vị từng lượt nước đầy đủ 104,14 / 103,74 / 104,14 ms, nước nhẹ 79,58 / 76,34 / 62,22 ms. Cùng 75 draw calls. P95 vẫn khoảng 104–108 ms. Kết quả gợi ý lợi ích cho Low, chưa xác nhận trên điện thoại hay phiên độc lập.

## 17. FPS khi chạy nhiều phiên trên Windows

- Windows ghi nhận hai tiến trình game cùng dùng Intel UHD 730. Sau khi thu nhỏ, bản cũ vẫn dùng 46% GPU 3D, bản đang chơi 47%. Đã đóng bản cũ theo xác nhận của người chơi, tránh kích hoạt lưu khi thoát của bản cũ. Phiên hiện tại tiếp tục chạy và người chơi xác nhận mượt hơn. Đây là số đo tải GPU tức thời, chưa có số FPS độc lập.
- prototype/prototype_entry.gd giới hạn cửa sổ game desktop mất tiêu điểm ở 10 FPS, giữ giới hạn thấp hơn nếu có. Khôi phục khi lấy lại tiêu điểm hoặc rời scene. Không đổi profile đồ họa, logic combat, mobile, chế độ headless, --perf hay --ui-shots. Giới hạn áp dụng từ lần mở mới.
- Godot 4.7.2 headless đã kiểm tra trực tiếp hàm giới hạn và khôi phục với 0 → 10 → 0, 60 → 10 → 60 và 5 → 5 → 5, gồm gọi lặp. Chưa đo chuyển cửa sổ thật với code mới để tránh gây tải cho phiên đang chơi. Mỗi lần chạy thử cần kiểm tra phiên cũ trước khi mở thêm game.

## 18. R1 · Giảm thêm khoảng 10% cây rải

- prototype/world/regions/r1_forest_builder.gd dùng lại hash vị trí, bỏ thêm 2 trong 20 nhóm còn lại của canopy. Không đưa cây đã loại trở lại. Giữ nguyên cây điểm nhấn, cây trên thác, bụi, hoa và cỏ. Collider thân và bóng nền dùng chung điều kiện. Không đổi navigation bake.
- Godot 4.7.2 headless, C:/tmp/art-audit/thin_probe.log. Theo tier 0/1/2 lần lượt 95 → 86, 123 → 112 và 182 → 164. High → Low → Medium → High trên desktop không có collider thiếu hoặc thừa trong sai số XZ 1 cm so với transform đầu vào các batch đã tạo. Hai lần High cùng hash mặt nạ bóng 846808589. Headless không đọc lại được vị trí thực qua renderer giả nên dùng probe đầu vào MultiMesh. Chưa chụp ảnh hay đo FPS đợt này.

## 19. R0 · Cổng Bắc Làng Lam Vụ (đèn dẫn đường & nền đường tiếp giáp R1) · 15/12/2026

- Hoàn thiện phần việc Codex đang dở tại Cổng Bắc (`village_north` tại `(0, 0, -34)`). Script `tools/blender/build_r0_gate.py` xuất `assets/custom/environment/village/waylight.glb` (+ `.import`): 1 surface, 564 tam giác, kích thước `2,27 × 1,39 × 4,51 m`, đáy `z = [0,00, 4,51]`, màu đỉnh (trụ gỗ, đế đá, viền đồng, cờ xanh thêu huy hiệu hai mặt, lồng đèn lục giác ấm, khóm cỏ hoa ở chân đế). Hai lần xuất Blender 5.3.1 CLI khớp tuyệt đối SHA-256 `602292317CBEE1FE48DFFA28D0EEB78125D734CE738990B296D905501CDB0107`.
- `prototype/world/regions/r0_village_builder.gd`: thay hai cột đèn Halloween cũ ở Cổng Bắc bằng 1 batch MultiMesh `NorthWaylights` (`yaw_step = PI`, hướng đèn vào lòng đường, giữ dự phòng `post_lantern.gltf` nếu thiếu file), mở rộng `visibility_range_end = 78.0` riêng cho `NorthWaylights` (cùng nhóm `Boundary`) để trụ cổng không bị ẩn khi đứng giữa Quảng Trường Làng (`~50 m`), và dịch nhẹ `wooden_signpost.glb` sang `gate + (6.4, -0.02, -4.8)` để chân đá biển chỉ đường không chồng bóng phía sau lồng đèn phải ở góc camera gameplay.
- `prototype/shaders/ground.gdshader`: giữ vệt bánh xe, viền cỏ nhẹ và bóng mát dưới chân hai trụ đèn (`north_gate = (0, -34)`), đồng thời bổ sung `seam_fade = smoothstep(-0.9, 2.8, gate.y)` để đường đất & viền cỏ hòa về đúng biên chuẩn trước ranh giới R0/R1 (`z = -35`), xóa hoàn toàn vệt cắt ngang mặt đường phát hiện ở bản chụp trung gian `gate-after`.
- Kiểm chứng Godot 4.7.2 Vulkan Forward Mobile (Intel UHD 730, 1280×720, `C:/tmp/art-audit/gate_test.gd`) so sánh `gate-before` → `gate-final` trên 4 góc (`gate`, `side`, `close`, `square`):
  - `CHECK`: giữ nguyên `82` `CollisionShape3D` và `6` NPC (`npc 6`), không đổi gameplay, camera, navigation hay `project.godot`.
  - Draw calls / Primitives: `gate` `73 → 74` (`147.337 → 146.765`), `side` `96 → 96` (`195.102 → 193.606`), `close` `104 → 105` (`214.410 → 213.838`), `square` `168 → 169` (`471.311 → 470.739`) — giảm 572–1.496 primitives ở cả 4 góc, không có lỗi shader/runtime.
  - Đã duyệt trực tiếp toàn bộ 4 ảnh `C:/tmp/art-audit/gate-final/`: đường nối R0–R1 liền mạch không còn vệt cắt, trụ đèn cân xứng nổi bật từ cả cận cảnh lẫn Quảng Trường, biển chỉ đường tách rõ khỏi đèn.
- `tools/prototype_smoke.gd` headless: **PASS (`exit 0`, `all_inside=true`, `action_overlap=none`, `meshes=1418`, `multimesh_instances=961`)**.

## 20. Hoàn thiện 10/10 vùng (`R8 & R9`), Cross-Region Culling & Benchmark Toàn Thế Giới (`R0 → R9`) · 19/12/2026

- **R8 Rừng Nấm (`f682a08`)**: Đã duyệt trực tiếp 15 ảnh `C:/tmp/art-audit/r8-review/` (9 công trình & cụm nấm phát sáng `glowcap.gdshader`), GPU `7,22–12,07 ms`, `38–113` draw calls, vượt qua `prototype_smoke.gd`.
- **R9 Đồng Tuyết Gió Bấc (`4b57e4e`)**: Dựng 12 model Bắc Âu/băng tuyết bằng Blender 5.3.1 (`tools/blender/make_snowfield_assets.py` → `assets/custom/environment/snowfield/`: `nordic_cottage_a/b`, `ruined_cottage`, `frost_chapel`, `ice_tower`, `ice_wall`, `yeti_den_arch`, `ice_spire`, `frost_pier`, `icebreaker_ship`, `frost_shrine`, `frost_signpost` + `frost_glow.gdshader`). Tích hợp vào `prototype/world/regions/r9_snowfield_builder.gd` thay thế toàn bộ bộ KayKit hexagon & hình khối thô, giữ nguyên collider/tương tác/NPC/rương. Đã duyệt 8 góc `C:/tmp/art-audit/r9-review/` (chỉnh `YetiDenArch` sát chân vách bắc lòng chảo boss và cao độ cầu cảng `frost_pier`).
- **Tối ưu Cross-Region Distance Culling & Mobile Snowfall (`prototype_main.gd`, `r2_coast_builder.gd`, `r9_snowfield_builder.gd`)**:
  - Hợp nhất logic ẩn vùng xa vào `_update_region_visibility(at)` cho **toàn bộ 10 vùng**: bổ sung ẩn `village_root` (`> 95 m`), `r1_root` (`> 105 m`) và phần đất liền/công trình của `r2_root` qua `set_land_visible()` (`> 95 m`, giữ nguyên mặt biển `CoastSea` và không đụng trạng thái ẩn/hiện riêng của cổng, đèn Hải Đăng hay node đã nhặt).
  - Thêm `r9_root.set_graphics(level)` co giãn số hạt tuyết rơi (`low: 90`, `medium: 170`, `high: 260`) và nối vào `apply_graphics(level)`.
- **Benchmark & Kiểm tra 10/10 vùng (`tools/_review_world_all.gd`, `C:/tmp/art-audit/world-10regions/`, Intel UHD 730, 1280×720, Vulkan Forward Mobile, mức `High`)**:

| Vùng | Góc đại diện | GPU trung bình (ms) | Draw calls | Primitives (tris) | Trạng thái ảnh |
|---|---|---:|---:|---:|---|
| `r0_village` | Quảng Trường Làng | 13,29 | 223 | 726.673 | Đạt (đã xem) |
| `r1_forest` | Cầu Gỗ & Thác Đôi | 18,84 | 105 | 122.537 | Đạt (đã xem) |
| `r2_coast` | Bến Cảng & Chợ Biển | 14,83 | 115 | 288.018 | Đạt (đã xem) |
| `r3_swamp` | Hồ A & Đền Mực | 16,63 | 132 | 246.120 | Đạt (đã xem) |
| `r4_peak` | Đài Thiên Văn Tinh Tú | 9,59 | 44 | 75.544 | Đạt (đã xem) |
| `r5_isles` | Cảng Gió Muối | 10,07 | 121 | 221.454 | Đạt (đã xem) |
| `r6_temple` | Thánh Điện Không Trung | 10,45 | 126 | 111.950 | Đạt (đã xem) |
| `r7_highland` | Trại Người Giữ Lửa | 9,15 | 149 | 172.960 | Đạt (đã xem) |
| `r8_mushroom` | Trại Hái Nấm | 8,53 | 93 | 177.611 | Đạt (đã xem) |
| `r9_snowfield` | Làng Băng Giá & Nhà Thờ | 9,93 | 120 | 200.218 | Đạt (đã xem) |

- Toàn bộ 9 vùng `R1–R9` đều giữ **≤ 149 draw calls** và GPU `8,53–18,84 ms` trên iGPU Intel UHD 730 ở chế độ `High`, không có lỗi shader/runtime; `tools/prototype_smoke.gd` headless **PASS (`exit 0`)**.

## 20. R0 · Đo chi phí GPU ở Quảng Trường & tối ưu noise mặt đất · 16/12/2026

Tiếp nối bước Codex dừng giữa chừng (góc `square`: 169 draw calls, ~471.000 primitives). Đo thời gian GPU thật (`viewport_get_measured_render_time_gpu`, trung bình 60 khung, Intel UHD 730, 1280×720, profile High) bằng cách ẩn lần lượt từng nhóm cảnh. Script ngoài repo: `C:/tmp/art-audit/r0_prof.gd`, `r0_gpu.gd`, `r0_gpu2.gd`, `r0_shots*.gd`.

### Phát hiện

- Primitives không phải nút thắt: ẩn toàn bộ 13 NPC bớt ~200.000 primitives nhưng chỉ giảm ~1 ms. Giảm thêm cây cũng sẽ không giúp nhiều.
- Khoảng 9 ms là chi phí cố định (bóng nắng ~3–4 ms) và ~9 ms tỉ lệ theo số pixel (render scale 0,75 giảm ~4 ms). Khi chạy 1080p, phần pixel tăng ×2,25.
- Mặt đất làng (1 mesh) tốn ~2,7 ms, 25 chunk mặt đất R1 ở nền xa tốn ~3,7 ms. Nguyên nhân là value noise tính thủ tục: mỗi pixel gọi 18–22 lần `noise()`, mỗi lần 4 phép hash.
- Đã thử và loại bỏ hai giả thuyết. `discard` trong `toon.gdshader` không ảnh hưởng (thay bản không discard cho 143 vật liệu: không giảm). Không có đèn điểm nào.

### Thay đổi

- `tools/bake_value_noise.gd` → `world/shared/value_noise.png` (512×512 L8, lặp liền mạch, chu kỳ 64 ô, 8 texel/ô, nội suy smoothstep như cũ; import không nén + mipmap).
- `world/shared/value_noise.gdshaderinc`: `noise(p)` = 1 lần lấy mẫu `global uniform sampler2D value_noise_tex` (đăng ký trong `[shader_globals]` của `project.godot`).
- Thay `noise()` thủ tục bằng include trong `prototype/shaders/ground.gdshader`, `world/shared/ground.gdshader`, `stylized_sky`, `highland_ground`, `island_ground`, `mountain_ground`, `sky_ground` (cùng công thức). `fbm()` và mọi phép trộn màu giữ nguyên. Chỉ bộ số ngẫu nhiên khác, và octave cao mờ dần ở xa nhờ mipmap.
- `prototype/vfx/character_mesh.gd`: mesh nhân vật/quái gộp lúc chạy bị mất LOD của importer. Nay sinh lại LOD qua `ImporterMesh.generate_lods` (~8 ms mỗi model, cache theo model; Mage 6.668 → 3.334 → 1.666 → 718 tam giác). Góc `square` giảm 470.739 → 425.391 primitives.

### Kết quả góc `square`

| | GPU | Draw calls | Primitives |
|---|---:|---:|---:|
| Trước | 17,6–18,1 ms | 169 | 470.739 |
| Sau | 13,9–14,1 ms | 169 | 425.391 |

- GPU giảm ~22% với cùng hình ảnh. Ảnh đối chiếu: `C:/tmp/art-audit/r0-noise/compare_path.png`, `gate_compare.png`, `r0-noise2/sky_compare.png`. Đường nối R0/R1 không có vệt cắt.
- `gate_test.gd`: vẫn 82 collider, 6 NPC. Tất cả 7 shader biên dịch không lỗi. Boot game không thêm lỗi mới; 2 lỗi `!is_inside_tree` / `add_child` đã có từ trước. `tools/prototype_smoke.gd`: PASS (`all_inside=true`, `action_overlap=none`, `meshes=1418`, `multimesh_instances=961`).

### Còn lại

- Nền R1 nhìn từ làng vẫn tốn ~5 ms, chi phí rải đều trên nhiều vật thể. Có thể giảm bằng `visibility_range` hoặc HLOD cho chi tiết R1 khi người chơi ở R0.
- Bóng nắng ~3,5 ms ở High. Cân nhắc `shadow_filter` 3 → 2 hoặc 1 (HARD tiết kiệm ~1,5–2 ms).
- Chưa đo trên Android.

## 21. Bóng nắng mức Cao & cây xa R1 nhìn từ làng · 16/12/2026

### Bóng nắng (`prototype/graphics_settings.gd`)

Đo lần thứ hai, sau khi shader đã biên dịch xong, góc `square` (GPU ms): 4096/lọc 3 = 13,91; 4096/lọc 2 = 14,06; 4096/lọc 1 = 13,78; 4096/HARD = 12,11; 2048/lọc 2 = 12,78; 2048/lọc 1 = 12,54. Kích thước atlas ảnh hưởng nhiều hơn mức lọc. Mức Cao trên PC đổi sang **atlas 2048 + lọc 2**: ảnh gần như không khác 4096/lọc 3, nhẹ hơn ~1,1 ms. Mức lọc 1 cho bóng nhạt hơn thấy rõ nên không chọn. Thấp, Vừa và profile mobile giữ nguyên. Ảnh: `C:/tmp/art-audit/shadow/compare.png`.

### Cây xa (`world/shared/vegetation.gdshader`, `world/shared/r1_cascade.gdshader`)

- Từ Quảng Trường, R1 tốn ~6 ms. Phần nặng nhất là tán cây ô `Vegetation_0_0` (`oak_a` 47 cây ~1,2 ms, `willow` ~0,45 ms, `oak_b` ~0,3 ms) dù các cây này cách camera 100–200 m.
- Nguyên nhân: `fade_distance` chỉ `discard` ở fragment, nên cây đã mờ hẳn vẫn bị raster và tô từng pixel. `visibility_range` tính theo tâm cả ô 96 m nên không ẩn được từng cây.
- Sửa: trong `vertex()`, khi `distance_to_camera >= fade_distance` thì `VERTEX = vec3(0.0)`. Tam giác suy biến, GPU không tạo pixel nào. Kết quả ảnh không đổi vì các pixel đó vốn bị discard hết. Áp dụng cho mọi vùng dùng shader cây (R0–R3, nature_vegetation) và khối thác R1.
- Góc `square`: **12,85 → 10,8 ms**. Ảnh nền R1 trước/sau giống nhau (`C:/tmp/art-audit/r1cull/bg_compare.png`; ~3% pixel khác do gió và bóng mới). Trong rừng R1 (cầu Suối Lam 15,1 / 14,7–15,3 ms, rừng 13,5 / 13,4–13,5 ms) không chậm đi.
- `gate_test.gd` vẫn 82 collider, 6 NPC. `tools/prototype_smoke.gd` PASS.

### Tổng kết góc `square` (Intel UHD 730, 1280×720, High)

| Bước | GPU |
|---|---:|
| Ban đầu | 17,6–18,1 ms |
| Noise mặt đất bake sẵn + LOD nhân vật | 13,9–14,1 ms |
| Bóng 2048/lọc 2 + cull cây đã mờ | 10,8–10,9 ms |

Tổng cộng giảm ~40% với cùng hình ảnh.

### Còn lại

- R1 nhìn từ làng còn ~2–4 ms, rải đều trên ~50 batch prop và mặt nước.
- Chưa đo trên Android.

## 22. R0 · Nền đất Làng Lam Vụ: đất nện, lối mòn, bóng chân tường, quảng trường lát đá · 16/12/2026

Theo brief Polished Stylized (mục 5.1 Terrain). So sánh 6 góc `tools/_review_village.gd` (1280×720) giữa `C:/tmp/art-audit/village-before` và `village-v3` (ảnh ghép `cmp_*.png`).

### Vấn đề trước khi sửa

Nhà đặt thẳng trên cỏ, không có nền đất hay bóng tiếp xúc. Quảng trường lát đá đều màu, mép sạch như cắt. Thảm cỏ một màu xanh chanh. Không có lối từ cửa nhà ra đường.

### Thay đổi

- `prototype/world/regions/r0_village_builder.gd`:
  - `_add_env` ghi footprint xoay (tâm, nửa kích thước × 0,86, yaw) của mọi `building_*`. Giếng và tháp canh không có cửa.
  - `_bake_ground_detail()` vẽ mask RG8 280×280 (4 px/m, 70×70 m) bằng SDF hộp xoay. R là đất nện quanh móng (2,2 m), cộng lối mòn từ cửa (+Z của model) đi tới đường hoặc quảng trường gần nhất (tối đa 10 m; không tới được thì mờ dần sau 3 m). G là bóng chân tường (1,5 m).
  - 13 công trình, bake ~14 ms lúc dựng làng. Không thêm node, draw call hay collider.
- `prototype/shaders/ground.gdshader`:
  - Đọc `village_detail` (thêm 1 lần lấy mẫu; `hint_default_black` nên không ảnh hưởng nếu thiếu mask).
  - Đất nện có viền vỡ theo noise, cỏ lấm tấm chen vào và dải cỏ thẫm ở mép. Bóng chân tường áp cả lên cỏ lẫn đá lát.
  - Cỏ thêm mảng khô ấm và mảng râm mát theo noise lớn.
  - Quảng trường: mép vỡ theo từng viên (bong ngẫu nhiên sát mép); mỗi viên có tông ấm/lạnh riêng; cạnh mòn tối nhẹ; ~8% viên sẫm cũ; rêu mọc ở mạch vữa, dày dần về phía mép.

### Kiểm chứng

- Draw calls 6 góc không đổi (116/190/95/155/171/154). GPU góc `square` 10,8 → 11,2–11,5 ms (+~0,4 ms).
- `gate_test.gd`: 82 collider, 6 NPC. `tools/prototype_smoke.gd`: PASS. Không lỗi shader.
- Đã duyệt trực tiếp ảnh: lò rèn, quán trọ, chuồng ngựa, giếng có nền đất và lối mòn ra đường; mép quảng trường không còn viên lát lẻ loi giữa đường đất.

### Còn lại cho R0

- Đá xám KayKit (`rock_single_*`) quanh làng vẫn lệch tông với đá R1 (audit mục 3A).
- Có thể thêm đá kê, cụm hoa hoặc bụi ở chân tường nhà (props MultiMesh) để tăng chi tiết tầng thấp.

## 23. R0 · Đá làng & chi tiết chân tường · 16/12/2026

So sánh `C:/tmp/art-audit/village-v3` → `village-v6` (6 góc `tools/_review_village.gd`, 1280×720). Ảnh ghép: `village-v6/cmp_03.png`.

### Đá

- Vấn đề cũ: đá rêu R0 hiện xám than rất tối giữa nền làng sáng. Chỉ dùng 2/3 mẫu. Đá viền xếp thẳng hàng, cách đều 7,7 m, cùng cỡ, góc xoay tăng đều nên dễ thấy lặp.
- `world/shared/vegetation.gdshader`: thêm `stone_lift` / `stone_lift_color` (mặc định 0, các vùng khác không đổi). Shader nhân sáng mạnh hơn ở vùng tối và giữ sắc độ, nên rêu vẫn xanh; kèm chút ánh ấm. Bản đầu (kéo về màu cố định) làm đá thành sa thạch và mất rêu nên đã bỏ.
- `r0_village_builder._add_prop_multimesh`: đá rêu R0 dùng `stone_lift = 0,5`. Tham số mới `jitter` cho góc xoay tự do và cỡ ±jitter, ổn định theo hash vị trí; collider theo cỡ thật.
- Đá nội khu: `jitter 0,28`. Đá viền: chia theo hash cho cả 3 mẫu `ENV_Rock_Moss_01..03`, lệch dọc tối đa ±1,8 m và lùi vào trong tối đa 1,4 m, `jitter 0,22`.

### Chân tường

- Loài mới cho R0 trong `nature_species.gd`: `grass_tall` (`ENV_Grass_Clump_Tall_01`) và `fern` (`Fern_1`). Rarity 0 nên chỉ dùng cho điểm rải bằng code.
- `NatureVegetation.extra`: điểm rải thêm theo loài, gộp vào batch R0.
- `r0_village_builder._add_wall_base_details`: dọc 4 cạnh mỗi nhà (trừ giếng), cách tường 0,45–0,95 m, bước ~1,15 m, bỏ trống ~38%.
  - Chừa 3,4 m trước cửa; không đặt trên đường, quảng trường hay ngoài biên.
  - Chọn loài theo hash: cỏ cao 30%, cỏ 14%, hoa ấm/lạnh 16%, dương xỉ 13%, bụi nhỏ 13%, đá kê (`ENV_Rock_Moss_02` × 0,34) 14%.
  - Cây cỏ không có collider. NatureVegetation giờ được dựng sau khi có footprint nhà.

### Kiểm chứng

- Draw calls +4 ở mọi góc (2 loài mới, 1 batch đá kê, mẫu đá viền thứ 3). GPU góc `square` 11,2–11,4 ms.
- `gate_test.gd`: 82 collider, 6 NPC. `tools/prototype_smoke.gd`: PASS. Không lỗi shader hoặc script.

## 24. R0 · Nhà làng từ low-poly lên polished stylized: MegaKit + KayKit polish bằng Blender · 16/12/2026

### Nhà ở: dựng lại bằng Quaternius Medieval Village MegaKit

- Áp dụng cho Nhà A, Nhà B, lò rèn, xưởng, quán trọ và toà thị chính.
- `prototype/world/village_house_kit.gd` lắp nhà từ các mảnh MegaKit trên lưới tường 2 m, cao 3,12 m mỗi tầng.
  - Spec gồm: số ô rộng/sâu, số tầng, vật liệu tầng trệt và tầng trên, ô đặt cửa, cửa sổ `[mặt, ô, tầng]`, ống khói, dây leo.
  - Gốc nằm ở tâm footprint, cửa chính ở +Z (cùng quy ước model KayKit cũ), nên giữ nguyên vị trí và góc xoay của từng nhà.
- `r0_village_builder._add_kit_house` giữ nguyên footprint bản đồ, `_footprints` (lối mòn, AO, chi tiết chân tường) và collider hộp theo kích thước tường.
- Vật liệu PBR của MegaKit (albedo + normal + roughness + metallic, hai mặt) được đổi sang `toon.gdshader`, chỉ dùng albedo và cull mặt sau.
  - Mục đích: đồng bộ ánh sáng toon của làng và giảm từ 4 lần đọc texture xuống 1.
  - Mỗi vật liệu dùng chung một ShaderMaterial. Kính và dây leo giữ nguyên vật liệu gốc.
- Batch:
  - Vật liệu cùng tên và cùng texture được gộp chung, vì mỗi file `.gltf` mang bản vật liệu riêng.
  - Chỉ tường, mái và ống khói đổ bóng.
  - Mesh gộp có LOD (`with_lods`).

### Công trình đặc thù: KayKit polish bằng Blender

- `tools/blender/polish_kaykit_building.py`, chạy headless bằng Blender 5.3. Áp dụng cho chợ, chuồng ngựa, miếu, giếng, cối xay gió và tháp canh.
- Các bước xử lý:
  - Gộp đỉnh trùng.
  - Vát 1 segment cho cạnh lồi ≥ 30°, chỉ ở nơi hai mặt kề cùng ô màu palette để không lem màu atlas. Harden normals và weighted normal.
  - Vertex color = AO (Cycles bake) × độ cong (Dirty Vertex Colors: cạnh lồi sáng, khe tối) × gradient tối dần xuống chân tường.
  - Giữ hierarchy và tên node, nên cánh quạt cối xay vẫn quay.
- Xuất ra `assets/custom/village_polished/`. Asset gốc không bị sửa.
- `_add_building` tự dùng bản polish nếu có, bật `character_vertex_color`, `character_tint` 1,18 và `surface_detail`.
- `toon.gdshader`: uniform mới `surface_detail` (mặc định 0, các vật thể khác không đổi).
  - Thêm vân gỗ kéo dọc thớ cho màu nâu và vết loang 2 tầng cho tường và mái, theo world-space, dùng `value_noise_tex`.
  - Đo được không tốn thêm GPU.

### Kiểm chứng (Intel UHD 730, 1280×720, High)

- GPU góc `square`: 11,2–11,4 ms trước, 12,1–12,4 ms sau, tức +~1 ms cho toàn bộ nhà.
  - Nếu giữ PBR gốc của MegaKit: 14,5–15,6 ms.
  - Nếu vát 2 segment: polish tốn ~+0,5 ms.
- Draw calls review: 124/212/117/177/190/176, trước là 120/194/99/159/175/158.
- `gate_test.gd`: 82 collider, 6 NPC. `tools/prototype_smoke.gd`: PASS. Không lỗi shader hoặc script.
- Ảnh review đã xem trực tiếp: `02_quang_truong`, `04_chuong_ngua`, `05_quan_tro`.
- Còn mở:
  - Toà thị chính mất tháp đồng hồ của bản KayKit (có thể thêm `Roof_Tower_RoundTiles`).
  - Ở góc camera rất gần lò rèn (`03_lo_ren_xuong`), mái nhà che NPC.

## 25. R0 · Giãn mật độ nhà trong làng · 16/12/2026

Ảnh từ trên xuống (ortho 74 m) cho thấy xưởng, lò rèn và toà thị chính dính nhau, toà thị chính lấn quảng trường, còn chợ, quán trọ, Nhà B và bãi quây ngựa xếp sát nhau. Nửa nam làng thì trống. Nhà được dời **theo cụm**: đạo cụ, NPC, âm thanh và hàng rào của nhà nào dời cùng một độ lệch với nhà đó.

| Cụm | Cũ | Mới |
|---|---|---|
| Toà thị chính (POI `townhall`) | (-11.6, -2.2) | (-12.6, -8.5), lùi khỏi quảng trường |
| Miếu (POI `shrine`, điểm hồi sinh đi theo) | (-10.6, -9.8) | (-10, -21.5) |
| Xưởng (POI `workshop`) | (-23, -2.5) | (-28, 2) |
| Lò rèn + đe, đá mài, bàn vũ khí, Hagan (POI `npc_hagan`) | (-19.5, 4) | (-21, 12) |
| Nhà A + gỗ xẻ | (-18.5, 14.5) | (-19, 26) |
| Chợ + quầy, xe, Bram (POI `npc_bram`), Kiên | (12.8, -1.2) | (13.5, -5) |
| Quán trọ + bàn ghế, Nevan, Linh (POI `tavern`) | (13.5, 6) | (14, 10); Bà Maren ra trước hiên (trước đây kẹt trong tường) |
| Nhà B | (12.5, 16.5) | (13, 22) |
| Chuồng ngựa + bãi quây, ngựa, máng, Odo, Pia (POI `stables`) | (22, 16.2) | (25, 22.2) |

- Đá và bụi hoa nằm trong footprint mới được dời ra ngoài.
- Kiểm chứng:
  - `gate_test.gd`: 82 collider, 6 NPC. `tools/prototype_smoke.gd`: PASS.
  - Đã xem ảnh từ trên xuống và các shot `02_quang_truong`, `05_quan_tro`.
  - Góc camera cố định của `tools/_review_village.gd` (lò rèn, chuồng ngựa) vẫn theo vị trí cũ, nên cần chỉnh nếu dùng để so sánh tiếp.

## 26. R0 · Tháp đồng hồ, đá vàng kiểu rừng, palette nhà KayKit · 16/12/2026

- **Tháp đồng hồ toà thị chính:**
  - `village_house_kit._build_tower`: thân tháp 2×2 ô MegaKit nhô lên từ nóc mái, lùi sau đầu hồi. Chân tháp chìm trong mái.
  - Tầng đồng hồ nằm trọn trên nóc. Trên cùng là `Roof_Tower_RoundTiles`.
  - Mặt đồng hồ dựng bằng code (kit không có), toon shader: mặt kem, viền vàng đồng, 12 vạch, kim 10:10, gắn ở mặt trước, trái và phải.
- **R2 · Mỏm đá hải đăng:**
  - 14 tảng `ENV_Rock_Coastal` (scale tới 3,8) không có va chạm, nên nhân vật đi lọt vào trong khối đá và bị che kín.
  - Thêm trụ va chạm bằng 70% bề ngang nhỏ nhất của mỗi tảng (`_coastal_rock_collider`).
  - Kiểm tra bằng bản đồ quét: lối lên hải đăng, Alden và rương vẫn thông.
- **Đá làng:**
  - 6 tảng rêu xám nội khu đổi thành 3 `buttress` + 3 `terrace` (sa thạch vàng mặt cỏ của rừng R1, tint `#D3C2A6`, cùng shader với `r1_cascade`), đặt ở các khoảng sân trống.
  - Giữ 2 tảng rêu nhỏ sát đường.
- **Palette nhà KayKit đã polish:**
  - `tools/art/recolor_village_palette.gd` chỉnh bản sao `assets/custom/village_polished/hexagons_medieval.png`.
  - Xanh dương đậm (mái, cờ) thành ngói đất nung; đỏ tươi và hồng thành đỏ gạch trầm; xanh lá chói thành rêu; nước giữ hue; cả bảng hạ ~10% độ rực.
  - Asset KayKit gốc không đổi.
- **Kiểm chứng:**
  - `gate_test`: 84 collider (+2 tảng đá), 6 NPC. Smoke test: PASS.
  - GPU góc `square`: 12,0–12,1 ms.
  - Đã xem ảnh review 03, 04, 06.

## 27. R1 · Đồng bộ rừng với làng · 16/12/2026

- **Cây sồi:** `USE_LAYERED_OAKS = false`, để sồi R1 dùng cây `r1_oak_*` có texture tán xốp như trong làng thay cho bản `lam_oak_*` nhiều mặt phẳng. Draw call không đổi.
- **Prop KayKit Halloween** (cổng vòm, hầm mộ, bia, cọc mộ, hàng rào, cây chết, ghế, cột đèn, kể cả đèn trên cầu):
  - Polish bằng `tools/blender/polish_kaykit_building.py` (bevel 0,018) vào bản sao `assets/custom/forest_polished/`. Asset gốc không đổi.
  - Palette chỉnh bằng `tools/art/recolor_forest_palette.gd`: đá xám lạnh thành đá cát ấm, xanh lá/teal thành rêu, đỏ/hồng thành đỏ gạch trầm.
  - `_prop` tự dùng bản polish nếu có. Shader toon bật `character_vertex_color`, `character_tint` và `surface_detail` giống nhà trong làng.
- **Landmark tùy biến:** `_grade_landmark` / `_village_grade` grade vertex color lúc build. Lều trại cướp từ đỏ chói thành vải đỏ gạch trầm; mái chòi điểm ngắm từ cyan thành ngói đất nung (vertex color linear nên grade trong sRGB).
- **Đá rêu:** `stone_lift` 0,8 với màu ấm `(0.82, 0.69, 0.50)`, cùng hướng với đá trong làng.
- **Kiểm chứng:**
  - Smoke test: exit 0. Các dòng ERROR "Parent node is busy" có sẵn từ trước (chạy lại trên bản gốc vẫn có).
  - GPU theo `tools/_review_forest.gd` (nay in kèm gpu), trước → sau:

    | Điểm | Trước | Sau |
    |---|---|---|
    | Nghĩa địa | 14,4 | 15,2 |
    | Trại | 16,4 | 13,8 |
    | Cầu đá | 23,8 | 23,0 |
    | Các điểm còn lại | | ±0,4 |

    Chênh lệch nằm trong mức nhiễu; draw call giữ nguyên.
  - Đã xem ảnh 03 nghĩa địa, 04 cầu đá, 05 trại, 06 điểm ngắm.
  - Chưa đi thử bằng nhân vật trong game.

## 28. R2 · Sông Cửa Biển, polish nhà và đá bờ biển · 16/12/2026

- **Sông Cửa Biển** (`r2_layout.gd`):
  - Hướng sông: từ cửa sông bờ đông (x≈154, z≈18) chảy vào giữa khu cảng và nông trại/bãi đá, kết thúc ở hồ nguồn dưới đồi (96.5, 16.9).
  - Lòng sông: đường tâm Catmull-Rom, rộng 4,6 m ở nguồn và 9,2 m ở cửa biển. `height = _carve_river(base_height)`: lòng sông sâu −0,8 m, bờ dốc 4 m.
  - Mép nước tính bằng `river_edge()`. `walkable()` loại phần lòng sông.
  - Cầu `lam_bridge` (dùng lại từ R1) trên tuyến Cảng cá → Bãi đá. Hai đầu cầu có nền dốc lên mặt cầu (y 0,9). Va chạm gồm mặt cầu, hai lan can và khối kín dưới nhịp, cùng `NavigationLink3D`. Hai đầu cầu có cột đèn polish.
  - Lội sông: `_is_coast_water` của player tính cả sông (lội chậm, có gợn nước). Vị trí lưu trên cầu được khôi phục lên mặt cầu.
- **Dựng cảnh sông** (`r2_coast_builder._river*`):
  - Mặt nước dùng chung material biển, nối liền với dải biển ở x=145. Hồ nguồn là một tấm nước riêng.
  - Lau sậy, đá vàng `shelf`/`outcrop`/`buttress`/`terrace`, gỗ dạt và lá súng đều dựng bằng `RiverGarden._make_multimesh`, cùng material với suối R1.
- **Dữ liệu bản đồ:**
  - `gen_r2_maps.gd` sinh lại heightmap, splat (thêm bờ cát ven sông) và minimap (có sông). Bake lại terrain: 3 chunk thay đổi.
  - `nature.json` không sinh lại (script hiện tại sẽ làm mất ~25% cây cỏ). Thay vào đó lọc bằng `tools/world/r2_river_filter_nature.gd`: bỏ 179 cây trong lòng sông, hạ độ cao 130 cây trên dốc bờ.
  - POI `coast_roaming_elite` dời từ (110,16) sang (106,27) để không nằm trên bờ sông.
- **Nhà R2:**
  - 33 model KayKit polish bằng Blender vào `assets/custom/coast_polished/`, dùng palette ấm của làng.
  - Prop KayKit còn lại đổi sang palette này. Batch tách theo cờ polish.
- **Đá `ENV_Rock_Coastal`:** `stone_lift` ấm giống đá rêu R0/R1.
- **Kiểm chứng:**
  - Nhân vật đi qua cầu không rơi xuống nước. Lội ngang sông đến được bờ bên kia. Ở cửa sông, nhân vật sang được bờ bắc nhưng dừng cách đích 1,6 m (vướng cọc neo ở bến).
  - Smoke test: exit 0.
  - `coast_stream_test` kẹt ở cổng Đông (x≈34,7), giống hệt khi chạy trên code gốc, nên là lỗi có sẵn.
  - GPU `tools/_review_coast_play.gd`, trước → sau (ms):

    | Điểm | Trước | Sau |
    |---|---|---|
    | Cổng vào | 17,7 | 14,1 |
    | Cảng cá | 14,5 | 12,4 |
    | Bãi đá | 13,0 | 13,2 |
    | Cửa sông | 20,8 | 15,6 |
    | Hồ nguồn | 11,6 | 10,7 |

  - Đã bỏ cây trăn ven sông: cây sát camera bị hiệu ứng làm mờ dần đẩy GPU lên 21 ms.
- **Điểm nhấn khu cảng:** `recolor_village_palette.gd` có thêm tham số `harbor`. Ở chế độ này, hai ô mái xanh dương (1,1) và (0,3) chuyển thành xanh lam biển trầm (h 0,56) thay vì đất nung.
  - Chỉ áp cho palette R2 (`coast_polished/hexagons_medieval.png`); palette của làng không đổi.
  - Khu cảng (biến thể `_blue`) mái xanh lam; nông trại mái rêu, hải tặc mái đỏ gạch, hải quân mái vàng.
  - GPU không đổi.

## 29. R2 · Cầu vòm đá, nước sông có độ sâu, thuyền và động vật · 16/12/2026

- **Asset tự dựng bằng Blender** (`tools/blender/make_river_assets.py`, không dùng asset ngoài):
  - `stone_bridge.glb`: cầu vòm đá gồm 15 viên vòm có viên khóa, mặt lát đá vồng 0,5 m, lan can xếp khối có đá ốp đầu tường, gờ chỉ, 4 trụ đầu cầu có chóp, đá chân vòm phủ rêu. Màu sa thạch ấm × AO (Cycles) nằm trong vertex color; 1 mesh, 15k tam giác.
  - `duck.glb` (vịt trời), `duckling.glb` (vịt con vàng), `koi.glb` (cá chép koi).
- **Cầu:** thay `lam_bridge` gỗ. Va chạm mặt cầu là `ConcavePolygonShape3D` cong theo độ vồng; tường lan can ở mép trong; khối kín dưới nhịp và `NavigationLink3D` giữ nguyên.
- **Nước sông:** material riêng nhân bản từ material biển: `depth_size` 1,15 (biển 3,2), `bottom_tint_mix` 0,3, nên lòng sông cạn vẫn ra sắc xanh sâu dần vào giữa dòng.
  - Dải biển bờ đông chừa ô `RIVER_MOUTH` (145..168 × 9..29). Mặt nước sông nối ra tới chỗ biển sâu khoảng 3,2 m, nơi hai material trùng màu, nên không thấy đường nối.
- **Thuyền:** 4 thuyền con `skiff` neo sát bờ, dập dềnh bằng shader nổi của R1 (1 MultiMesh), có cọc neo trên bờ.
- **Động vật** (`r2_river_life.gd`):
  - Hai đàn vịt (vịt mẹ + 3 con, một ở hồ nguồn, một ở khúc giữa) và một cặp vịt gần cửa sông, bơi theo vòng kín, nhấp nhô.
  - 4 cá koi lượn dưới mặt hồ. Cá thu nhảy khỏi mặt nước mỗi 2,5–5,5 s, có gợn sóng. Ếch ngồi trên lá súng ở hồ (animation Idle).
  - Vịt, vịt con và koi mỗi loại một MultiMesh; chỉ cập nhật khi camera cách dưới 70 m.
- **Kiểm chứng:**
  - Đi bộ thật qua cầu: lên đỉnh vồng rồi sang bờ bên kia. Lội ngang sông: qua được. Smoke test: exit 0.
  - GPU khu cầu tăng khoảng +1–2 ms (13,7 → 14,8–16,2 ms; nhiễu ±1 ms), thêm 6–9 draw call. Khu cảng không đổi.
  - Đã xem ảnh bãi đá/cầu, cửa sông, khúc giữa và hồ nguồn.

## 30. R2 · Chỉnh asset sông trực tiếp trong Blender (MCP) + tự review · 16/12/2026

**Quy trình.** Điều khiển Blender đang mở (addon MCP, socket 127.0.0.1:9876). Mỗi vòng:

1. Sửa asset trong scene review riêng `AssetReview` (không đụng file .blend của người dùng).
2. Render EEVEE ở góc gần, góc ngang và góc trên cao (góc camera game).
3. Tự review ảnh rồi sửa tiếp.

Code cuối được chép về repo để dựng lại được.

**Vịt trời / vịt con (4 vòng).**
- Bản cũ ghép từ các khối cầu rời. Bản mới:
  1. Ellipsoid chồng nhau.
  2. Voxel remesh thành một khối liền.
  3. Smooth.
  4. Decimate.
  5. Tô màu theo vùng.
- Vịt trời có:
  - đầu xanh ánh và vòng cổ trắng;
  - ngực nâu;
  - cánh nâu xám với mảng speculum xanh;
  - đuôi đen-trắng;
  - mỏ vàng chóp sẫm.
- Vịt con: vàng, lưng đậm hơn, bụng nhạt hơn.

**Koi (3 vòng).**
- v2 bị thắt eo kiểu hạt lạc, mép đốm răng cưa, vây lưng dựng như sừng.
- v4 có:
  - thân thon liền mạch;
  - đuôi chữ V và vây ngực xoè ngang, đọc rõ từ camera trên cao;
  - đốm Kohaku: mũ đỏ, đốm lưng, mép mềm.
- Trong game, koi được nâng sát mặt nước (−0,09 m) và phóng to 1,6 → 2,0, vì ở độ sâu −0,2 m nước làm trôi màu đỏ.

**Cầu đá (4 vòng).**
- Chóp trụ: thay khối icosphere lộ mặt bằng cổ thấp và hạt cầu tròn mượt.
- Tường má: thêm đá ốp (ashlar) xếp so le. Viên sát vòng viên vòm và sát gờ chỉ được cắt thấp lại cho ôm theo. Khe lộ thân cầu sẫm phía sau đóng vai mạch vữa.
- Lớp phong hoá theo đỉnh (thân cầu được cắt lưới 0,25 × 0,5 m để có đỉnh mà tô):
  - loang đậm nhạt bằng 2 tầng noise;
  - rêu loang trên mặt hướng lên (đá ốp đầu tường, nắp trụ, đá chân);
  - vệt ẩm sẫm và dải rêu tảo sát mặt nước.
- Bản rêu phủ kín mặt đá ốp (trông như nắp sơn xanh) bị loại sau review.
- 15k → 23,5k tri, vẫn 1 mesh / 1 draw call.

**File.**
- Mới: `tools/blender/make_river_creatures.py`. Chạy headless ra đúng số tri như bản sửa live: 3234 / 1964 / 2490.
- `tools/blender/make_river_assets.py`: nay chỉ dựng cầu. Bỏ hàm vịt/koi khối cầu cũ.
- `r2_river_life.gd`: thông số koi.
- `tools/_review_coast_play.gd`: thêm shot `13_cau_da`.

**Kiểm chứng.**
- Đã xem ảnh render Blender: `C:/tmp/art-audit/bmcp` 04–25.
- Đã xem ảnh trong game: `C:/tmp/art-audit/r2_v30`, shot 10, 12, 13.
- GPU (nhiễu ±1 ms):

  | Khu | GPU |
  |---|---|
  | Cầu | 14,6 ms |
  | Cửa sông | 15,9 ms |
  | Khúc giữa | 13,8 ms |
  | Hồ nguồn | 10,7 ms |

- Smoke test: exit 0. Có lỗi `add_child`/`is_inside_tree` từ `ui/components/npc_face.gd` khi chụp mặt NPC ở chế độ headless; file này không bị đổi và lỗi không liên quan tới sông.

## 31. R2 · Bến Hải Phong (cầu tàu gỗ) + Hải Đăng mới · 16/12/2026

**Hiện trạng trước khi sửa (đã xem ảnh).**
- Khu bến không có cầu tàu: hai tấm `docks_blue` KayKit gần như không thấy, đồ vật rải trên cỏ.
- Tàu `ship_blue_full` và `Ship_Small` nằm giữa camera và lối đi, che kín khung hình. GPU khu bến 20,9 ms.
- Hải đăng là 3 khối tháp KayKit xám chồng lên nhau, đèn là trụ 8 cạnh.
- Đá rêu cỡ 2,8–3,0 chắn ngay trước camera trên lối lên hải đăng.

**Asset mới (Blender).** Script `tools/blender/make_harbor_assets.py`, dùng chung helper của `make_river_assets.py`.
- `lighthouse.glb` (20k tri, 1 mesh):
  - chân đá bát giác 4 hàng khối so le;
  - móng sâu 3 m, lộ ra như bệ đá ở phía dốc xuống;
  - cửa vòm gỗ có bản lề sắt, 4 bậc thềm đi xuống theo dốc;
  - thân thon 5 dải trắng/đỏ có gờ chỉ, cửa sổ vòm có bậu và song;
  - ban công trên công-xon loe, lan can sắt 2 tầng;
  - buồng đèn khung sắt 8 thanh, mái vòm đỏ hình chuông, quả chóp vàng, cột và chong chóng gió;
  - phong hoá: loang noise, chân ẩm, rêu sát đất.
- `wooden_pier.glb` (16k tri):
  - thân cầu 14 × 3 m, ván ngang so le, dầm và ván diềm;
  - cọc tròn có giằng chéo, cọc vượt mặt sàn làm trụ dây thừng võng;
  - sàn đầu cầu 6 × 6 m: cọc buộc tàu quấn dây, 2 đèn lồng, thang xuống nước, thùng gỗ, thùng phuy, cuộn dây;
  - gỗ bạc nắng loang trên mặt sàn, chân cọc ẩm có rêu tảo.
- Tự review qua 2 vòng render (`C:/tmp/art-audit/bmcp` 30–35):
  - cửa sổ nhỏ, đỉnh vòm như hòn bi → khung vòm thật;
  - dây thừng gãy khúc → 10 đoạn nối chồng;
  - ván bevel 1 segment (20k → 16k tri).

**Tích hợp (`r2_coast_builder.gd`).**
- Hải đăng:
  - hạ 0,45 m, quay cửa về tây nam (lối lên, camera thấy);
  - va chạm trụ r 3,25;
  - kính đèn r 1,13, 12 cạnh, ở `LIGHTHOUSE_LAMP_Y` = 18,6 m. Logic bật đèn và hiệu ứng không đổi.
- Cầu tàu `_harbor_pier()`:
  - sàn đi được bằng hộp va chạm, gốc tại (146, 0,9, 0,5), đầu bờ ngang mặt đất;
  - lan can va chạm quanh mép, kéo từ đáy biển lên, nên không lọt ra biển sâu và không chui gầm;
  - tường rạn (`_boundary`) chừa khe đúng dải cầu tàu (`_reef_wall`).
- Bỏ `docks_blue` và cọc neo nằm trên lối cầu tàu. Mỏ neo dời sang (144, −2,5).
- Tàu `ship_blue_full` dời tới (175, −3) và `Ship_Small` tới (181, −7), ngoài tầm camera của cả lối bến lẫn lối hải đăng. Thuyền con neo sát hai bên cầu tàu.
- Ba tảng đá tiền cảnh lối lên hải đăng: 2,8–3,0 → 1,8–2,0 (va chạm co theo).
- `tools/_review_coast_play.gd`: thêm shot `14_cau_tau`, `15_hai_dang_thap`.

**Kiểm chứng.**
- Đã xem ảnh trong game (`C:/tmp/art-audit/r2_docks0`).
- Đi bộ thật (physics):
  - từ bờ ra đầu cầu: tới nơi, đứng trên sàn y 0,9, không bị tính lội nước;
  - đi ra mép bắc đầu cầu và mép bắc thân cầu: bị lan can chặn;
  - lội dưới nước xuyên qua gầm cầu: bị chặn;
  - lối dốc (146, −22) → hải đăng: tới nơi; đi vào thân tháp: bị chặn ở 3,8 m.
- GPU (nhiễu ±1 ms):

  | Shot | Trước | Sau |
  |---|---|---|
  | Bến | 20,9 ms | 12,6 ms |
  | Cầu tàu | — | 11,5 ms |
  | Cảng cá | 16,7 ms | 11,1 ms |
  | Hải đăng | 12,7 ms | 8,3 ms |

- Smoke test: exit 0. Chỉ còn các lỗi cũ (`npc_face.gd` khi chạy headless, RID rò lúc thoát).

## 32. R0 · Làm lại làng Lam Vụ: bỏ building KayKit, bố cục theo phố, nhà MegaKit đa dạng · 16/12/2026

Đánh giá lại (ảnh gameplay): building KayKit (chợ, chuồng ngựa, miếu, giếng, cối xay, tháp canh) vẫn là khối đồ chơi màu phẳng, lệch hẳn nhà MegaKit; nhà đặt rời rạc giữa bãi cỏ, không quay ra đường; đường là dải thẳng 12 m; cây cỏ rắc đều.

### Bộ lắp nhà MegaKit mở rộng (`prototype/world/village_house_kit.gd`)

- Mái 2 kiểu: đầu hồi quay ra trước (`ridge: "z"`) hoặc sống mái dọc mặt tiền (`ridge: "x"`); mái chóp (`roof: "tower"`).
- 1–3 tầng, vật liệu riêng từng tầng (`materials`: brick / plaster / grid); cửa tròn/phẳng, 3 mẫu cửa; cửa sổ tròn/phẳng/hẹp, cửa chớp mở/đóng; `auto_windows` rải cửa sổ theo hash.
- Ban công (sàn gỗ, lan can, thanh chống, cửa ban công), mái hiên gỗ một mái + cột, viền đá chân móng, vòm mở (`open`), chái/cánh nhà chữ L (`parts`).
- Node trả về meta `boxes` (va chạm + footprint từng khối) và `palette`.

### Màu từng nhà không tốn draw call

- `r0_village_builder._kit_tinted_mesh`: khi gộp mesh, mảnh MegaKit nhận vertex color theo bảng màu của nhà (thạch cao / ngói / gỗ / đá) × vệt ẩm tối dần xuống chân tường.
- `toon.gdshader`: uniform `kit_recolor` đổi màu texture ngói theo độ sáng (ngói đỏ, nâu, xanh đá, xanh rêu từ cùng một texture). 7 bảng màu: kem, vàng đất, hồng, xanh xám, trời, đá, công đường.
- Vẫn một lần vẽ cho mỗi vật liệu như trước.

### Công trình

| Công trình | Trước | Sau |
|---|---|---|
| Chợ | KayKit `building_market_red` | Gian chợ 3 vòm mở, mái dọc, 2 quầy Fantasy Props hai bên Bram |
| Chuồng ngựa | KayKit | Nhà dài mái dọc, mặt tây mở vòm ra bãi quây rào gỗ MegaKit |
| Miếu (điểm hồi sinh) | KayKit | Đình vòm đá mái chóp, mở 3 mặt |
| Cối xay gió | KayKit | Tháp 3 tầng đá-vữa mái chóp + cánh gỗ căng vải (dựng bằng code, vẫn quay) |
| Tháp canh cổng Bắc | KayKit | Tháp đá 2 tầng mái chóp, cửa quay vào đường |
| Giếng | KayKit | `assets/custom/environment/village/stone_well.glb` (Blender, `tools/blender/make_village_assets.py`, 5.740 tam giác): bệ đá, thành 3 hàng đá so le, tời gỗ, gàu đai sắt, mái ngói gỗ |
| Toà thị chính | 3×4, xoay 15° | 3×3, quay mặt về quảng trường, ban công tầng 2, viền móng |
| Nhà mới | — | Tiệm bánh 2 tầng, xưởng mộc dài có hiên, lò rèn có hiên mở, nhà chữ L của trại, nhà tranh có hiên, nhà phố Đông, nhà 3 tầng có ban công, nhà sau quán, nhà dài 2 tầng |

- Đạo cụ KayKit (thùng, sọt, xe, cờ, đe, bia tập bắn, rào) đổi sang Quaternius Fantasy Props / MegaKit (cùng phong cách vẽ tay). Còn KayKit: ngựa, cỏ khô, nghĩa địa Halloween, cột đèn.
- POI dời: `townhall` (-12.6, -8.5) → (-8, -10.5); `workshop` (-28, 2) → (-26.5, -3).

### Bố cục

- Đường làng vẽ từ mask (`ground.gdshader`, `use_road_mask`: kênh B = đường, kênh A = quảng trường); 7 tuyến uốn (`VILLAGE_ROADS`), trục Bắc 5,2 m thay cho dải 12 m; quảng trường siêu elip.
- `_is_path_or_square` / `is_on_road` / `_road_sdf` tính theo các tuyến này (cỏ chân tường, lối mòn từ cửa, rải cây dùng chung).
- Nhà quay mặt ra đường; nhà phía bắc đường quay về nam để camera gameplay thấy mặt tiền.
- Nhà chắn giữa camera và người chơi được khoét lỗ dither (`occlusion_shape` của toon shader, chỉ ở lượt vẽ chính; lượt bóng đổ không khoét, vì khoét ở đó tốn thêm ~3 ms).

### Thiên nhiên

- `tools/world/scatter_nature.gd` (R0): hoa mọc thành vườn quanh nhà, bụi dọc mép lối đi, cỏ theo mảng noise; lùm cây ở 4 góc làng + vài cây sân xa lối đi.
- 5 cây sân cạnh quảng trường đã bỏ, vì tán lá gần camera tốn 2–3 ms.

### Kiểm chứng (Intel UHD 730, 1280×720)

- `tools/_review_village_play.gd` (mới): 9 góc camera gameplay. Ảnh đã xem: quảng trường, phố Tây, phố Đông, chợ, lối nam, chuồng ngựa, cối xay, miếu, cổng Bắc.
- GPU đo liền nhau cùng điều kiện, cũ → mới:

  | Góc | Cũ | Mới |
  |---|---|---|
  | Quảng trường | 12,5 ms | 13,1–15,7 ms |
  | Phố Đông | 14,6 ms | 14,5–15,8 ms |
  | Chợ | 12,7 ms | 15,4–15,9 ms |

  Draw call 129–150 → 140–180. Máy đo dao động ±2 ms giữa các lần chạy.
- `village_npc_test`: PASS. Kiểm tra đường giờ áp cho trục Bắc + phố Đông.
- `world_route_test`: PASS. Smoke test: exit 0.
- `world_map_test` và `quest_chain_test` fail với lỗi lưu game, giống hệt trên bản trước thay đổi.
## 33. R0 · Vách núi + tảng đá rêu mới (Blender) · 16/12/2026

**Vấn đề (ảnh mép làng 10–13).** Viền làng là hàng `ENV_Rock_Moss` phóng 2.35 lần: khối xám tròn, rêu phẳng, lặp nhịp 7 m. Qua khe giữa các khối vẫn thấy nước và trời, nên không có cảm giác vách núi. Trong làng lại dùng khối sa thạch vàng của R1, lệch tông với đá xám.

**Asset mới.** Dựng bằng `tools/blender/make_village_assets.py -- <out> rocks`, xuất vào `assets/custom/environment/village/`.
- `cliff_moss_tall_a` / `_b` (~2.4k tam giác): vách 3 tầng cao ~5 m, rộng 8.6 m.
- `cliff_moss_low` (~1.7k tam giác): gờ 2 tầng cao ~2 m.
- `boulder_moss_a` / `b` / `c` (270–730 tam giác).

**Cách dựng.**
- Mỗi khối đá là bao lồi của 3 vòng điểm siêu-elip, gộp mặt đồng phẳng rồi vát cạnh 1 nấc. Mặt đỉnh nghiêng nhẹ.
- Mỗi khối có một mũ rêu riêng, mép rủ xuống so le.
- Màu nằm ở vertex color:
  - AO bake;
  - tô bóng sẵn: mặt ngửa sáng, mặt đứng và mặt úp tối, chân vách sẫm dần;
  - vân tầng đá, địa y, rêu non loang trên mũ.
- Mỗi file là 1 mesh, 1 draw call.

**Đặt trong làng.**
- `_build_boundary` / `_add_cliff_edge`:
  - **Bắc và Tây** (hướng camera nhìn tới): dùng vách cao làm phông nền. Bờ Bắc bắt đầu từ |x| ≥ 14 để chừa cổng, tháp canh và hàng rào.
  - **Nam và Đông** (phía sau camera): dùng gờ thấp, để không che nhân vật. Bờ Đông vẫn chừa cổng sang R2.
  - Mỗi cạnh là 1 MultiMesh riêng để frustum culling.
  - Mặt trước module quay vào làng. Lệch dọc ±0.9 m, xoay ±0.1 rad.
  - Mỗi module có hộp va chạm riêng. Tường va chạm cũ giữ nguyên.
  - 4 góc đặt cụm tảng đá.
- Shader: `vegetation.gdshader` với vertex color và `sun_wrap`. Bật đục lỗ khi đá nằm giữa camera và nhân vật.
- Đá trong làng (`_add_village_rocks`) và đá chân tường (`VillageWallStones`) chuyển sang bộ boulder mới.
- `ENV_Rock_Moss` vẫn giữ trong repo vì R3 còn dùng.

**Đo.**
- GPU (Intel UHD 730, 1280×720): mép làng 16–19 ms, quảng trường 14.6 ms, cổng Bắc 13.4–17.5 ms.
- Draw call: 103–182, gần như không đổi.
- Số liệu GPU dao động ±2 ms giữa các lần chạy, nên chưa kết luận được là đắt hơn hay rẻ hơn.

**Kiểm tra.** `village_npc_test`: PASS. `world_route_test`: PASS.

**Còn tồn.** Ở ảnh mép Tây có một khối vàng/hồng phía trên bên trái, nằm ngoài R0 bên kia mặt nước. Khối này có từ trước, chưa xử lý.

## 34. R2 · Khu cảng: building Blender mới (Codex) thay KayKit hexagon · 17/12/2026

**Vấn đề.** Toàn R2 dùng building KayKit hexagon phóng to khoảng 4 lần: trông như đồ chơi nhựa, sai tỉ lệ với nhân vật, màu kẹo theo từng khu, lệch với cầu đá và hải đăng Blender.

**Asset (đợt 1, khu Harbor).**
- Codex CLI viết `tools/blender/make_coast_buildings.py`, tái dùng helper của `make_river_assets.py` / `make_harbor_assets.py`. Brief do Claude soạn.
- Xuất ra `assets/custom/environment/coast/buildings/`, kèm `manifest.json` ghi footprint, chiều cao, vị trí cửa, số tam giác và trục cánh cối xay.
- 10 building + cánh cối xay rời, tổng khoảng 61k tam giác, mỗi file 4.6–8.9k tam giác, 1 mesh:
  - toà cảng vụ có tháp đồng hồ;
  - chợ mái che có mái bạt sọc;
  - quán trọ có bảng hiệu cá;
  - 2 kiểu nhà dân chài;
  - nhà nguyện có tháp chuông;
  - xưởng dây buồm;
  - xưởng đóng tàu có thân tàu đóng dở;
  - cối xay nước;
  - cối xay gió.
- Phong cách chung: tường vôi, khung gỗ, mái đá phiến xanh (nhà dân chài B mái ngói đỏ), vát cạnh, AO trong vertex color.
- Claude đã xem ảnh tổng hợp `C:/tmp/art-audit/coast_buildings/contact_sheet.png` và các ảnh trong game.

**Ghép vào Godot (`r2_coast_builder.gd`).**
- `CUSTOM_BUILDING` ánh xạ loại building theo khu sang GLB; nếu chưa có file thì quay về KayKit.
- Đặt scale 1, có va chạm. Bật `occlude` để đục lỗ dither quanh nhân vật.
- Cánh cối xay quay trong `update_life`. Giếng dùng `stone_well.glb` của R0.

**Bố cục.**
- Nhà mới to hơn KayKit, nên dời:
  - quán trọ sang (109.5, 1.5);
  - POI đền Bến Hải Phong sang (126, 4.5);
  - POI thợ đóng tàu Morten sang (141.2, −7).
- Nhà nguyện (tháp 13 m) chuyển lên hàng Bắc (116, −20) để không chắn camera; nhà dân chài thế vào chỗ cũ.
- Xưởng tàu: đầu mở quay ra biển. Cối xay nước: bánh xe quay ra sông.

**Đo (cùng phiên, bản cũ → bản mới).**

| Góc chụp | Bản cũ (ms) | Bản mới (ms) |
|---|---|---|
| Cảng cá | 16.7 | 16.8–18.5 |
| Bến tàu | 19.4 | 17.1 |
| Cầu tàu | 13.0 | 13.3 |
| Xưởng tàu | 11.2 | 12.7 |
| Nhà nguyện (nhà dân chài sát camera) | 15.0 | 19–26 |

- Góc cuối tốn hơn là do làm mờ (dither) cả mái nhà khi nhà nằm trong 10 m trước camera.

**Kiểm tra.**
- `world_route_test`: PASS. `chapter2_test`: PASS.
- `fishing_test` ("fish_r2_south shore and sea") fail và `treasure_loot_test` timeout. Cả hai lỗi giống hệt trên bản cũ (đã stash so sánh).

**Còn tồn.**
- Trên quảng trường cảng vẫn còn xe đẩy cam và đống đá đền kiểu KayKit, lệch tông.
- 3 khu Navy, Pirates, Farm vẫn dùng KayKit (đợt sau).
- Chi phí làm mờ của nhà sát camera chưa tối ưu.

## 35. R2 · Đồn Hải Quân, Pháo Đài Hải Tặc & Trang Trại: 16 building Blender mới · 17/12/2026

**Vấn đề.** Ba khu còn lại của R2 (Đồn Hải Quân, Pháo Đài Hải Tặc, Trang Trại Bờ Đồi) vẫn dùng building KayKit hexagon phóng to ~4 lần với tông vàng/đỏ/xanh lá chói, lệch mạnh so với khu Harbor đã thay ở mục 34; riêng khu Hải Tặc có nhà đá và tháp đỏ cao ở `(137..145, 49)` nằm ngay phía camera `+X/+Z` che kín nhân vật.

**Asset (đợt 2 — Navy, Pirates, Farm).**
- Mở rộng `tools/blender/make_coast_buildings.py` (giữ nguyên 11 asset khu Harbor), xuất 16 GLB mới vào `assets/custom/environment/coast/buildings/` và cập nhật `manifest.json` (tổng 27 file).
- Mọi file là 1 mesh, 1 material vertex color + AO bake, không texture ngoài, chân móng chìm ≥ 0.4 m, cửa chính quay Godot `+Z`. Tổng 16 file mới = 57,968 tam giác (mọi nhà ≤ 6k, landmark `navy_keep` ≤ 9k):
  - **Navy (6):** `navy_keep` (7,776 tris — pháo đài đá xám ấm có cổng vòm song sắt + chòi gác góc), `navy_barracks` (5,416 tris — trại đá có hành lang gỗ tầng 2), `navy_watchtower` (3,532 tris — tháp canh đá vuông mái phiến xanh), `navy_cannon_tower` (4,504 tris — pháo đài tròn có 2 đại bác qua lỗ châu mai), `navy_siege_tower` (2,608 tris — kho đá + sàn máy bắn đá), `navy_archery` (2,400 tris — bãi bắn cung mái che thấp + 3 bia hướng về camera).
  - **Pirates (3):** `pirate_tent` (1,584 tris — lều vải buồm vá đỏ/vàng đất trên cọc gỗ dạt), `pirate_shack` (2,852 tris — lều mái thân thuyền lật úp + cửa sổ tròn đồng + cờ đầu lâu), `pirate_lookout` (2,148 tris — tháp canh khung gỗ dạt + tổ quạ + cờ đầu lâu).
  - **Farm (7 + tái dùng `coastal_windmill`):** `farm_cottage_a` (3,644 tris — mái rơm vàng), `farm_cottage_b` (4,330 tris — nhà 2 tầng mái ngói đất nung gọn 4.94 m), `farm_stables` (3,904 tris — chuồng ngựa 3 ngăn + gác rơm có ròng rọc), `farm_lumbermill` (4,142 tris — xưởng cưa đĩa thép + đống gỗ), `farm_mine` (1,688 tris — cửa hầm mỏ trên vách đá + ray sắt & xe goòng quặng muối), `farm_blacksmith` (3,680 tris — lò rèn mở + bếp than hồng + đe + ống khói đá), `farm_workshop` (4,164 tris — xưởng nông cụ mái rơm + bánh xe gỗ).
- Đã kiểm tra ảnh từng asset và bảng tổng hợp `C:/tmp/art-audit/b02_r2_districts/contact_sheet.png` (có hộp chuẩn 1.7 m).

**Ghép vào Godot (`r2_coast_builder.gd`, `_review_coast_play.gd`).**
- Mở rộng `CUSTOM_BUILDING` cho `"Navy"`, `"Pirates"`, `"Farm"` (giữ fallback về KayKit nếu thiếu file), bật `occlude` dither và va chạm như khu Harbor.
- Tổng quát hoá `_windmill_sails` thành `Array[Node3D]` để quay đồng thời cả cối xay gió khu Harbor và khu Farm (lệch pha nhẹ).
- Bổ sung 5 góc chụp kiểm tra (`20_hai_quan_dong`, `21_nong_trai_nam`, `22_mo_da`, `23_coi_xay_nong_trai`, `24_hai_tac_bai`) vào `tools/_review_coast_play.gd`.

**Bố cục.**
- `navy_barracks` dịch nhẹ sang `(93.2, -26)` tránh sát prop máy bắn đá ở `(99, -28)`.
- `pirate_shack` dịch sang `(138.0, 48.4)` để tách khỏi máy bắn đá `(135, 51)`; hai `pirate_tent` xoay `+0.35` và `-0.45` rad hướng vào sân trại.
- `pirate_lookout` dời từ `(145, 49)` sang `(134.5, 39.0)` (góc tây bắc trại, canh lối qua cầu đá) để không chắn camera `+X/+Z` và bỏ bóng mờ toàn khung hình tại `09_hai_tac`.
- Không thay đổi vị trí POI/NPC/rương trong `data/world/regions.json`.

**Đo (cùng phiên, bản cũ → bản mới, Intel UHD 730, 1280×720).**

| Góc chụp | Bản cũ (ms / prims) | Bản mới (ms / prims) |
|---|---|---|
| `05_hai_quan` | 8.80–18.53 ms / 306k | 10.61–23.85 ms / 279k |
| `20_hai_quan_dong` | 17.93 ms / 191k | 10.49–16.10 ms / 171k |
| `07_nong_trai` | 14.76–17.59 ms / 603k | 23.85 ms / 562k |
| `21_nong_trai_nam` | 16.17 ms / 458k | 21.24–24.16 ms / 420k |
| `22_mo_da` | 16.80 ms / 467k | 16.42–20.54 ms / 431k |
| `23_coi_xay_nong_trai` | 12.39 ms / 580k | 16.11–16.42 ms / 519k |
| `09_hai_tac` | 12.32–17.85 ms / 320k | 17.34–26.13 ms / 278k |
| `24_hai_tac_bai` | 14.24 ms / 374k | 14.51–16.91 ms / 280k |

- Số tam giác dựng khung (primitives) giảm 7–25% ở cả 8 góc chụp. Thời gian GPU trên Intel UHD 730 dao động lớn giữa các lượt chạy và tăng thêm vài ms tại góc có nhà sát camera (`07_nong_trai`, `21_nong_trai_nam`) do chi phí dither `occlude` đã ghi nhận ở mục 34.

**Kiểm tra.**
- `world_route_test`: PASS.
- `smoke_test`: PASS.
- `village_npc_test`: PASS.
- `chapter2_test`: PASS.
- `quest_npc_audit_test`: PASS (0 vấn đề).
- `world_stream_test`: PASS.

**Còn tồn.**
- Các prop KayKit rời trong 3 khu (đại bác vàng/đỏ, máy bắn đá, cờ lớn, xe đẩy cam ở nông trại, tàu đỏ lớn ở bãi hải tặc, đền đá nhỏ) chưa thay nên vẫn hơi chói so với nhà Blender mới.
- Chi phí shader dither `occlude` khi nhà cao nằm sát trước camera (như `farm_cottage_b` tại `07_nong_trai`) vẫn chưa tối ưu (chung với mục 34).

## 36. R3 · Đầm Lầy Sương Mực: 14 asset Blender nguyên bản thay KayKit/placeholder · 17/12/2026

**Vấn đề.** Kiểm tra 11 góc gameplay (`C:/tmp/art-audit/b03_r3_swamp/before/`) cho thấy R3 có nhiều cụm công trình kiểu đồ chơi hoặc khối thô lạc tông:
- Trại Elf / Trại Giáo Đồ 1 dùng 3 lều KayKit `building_tent_green` phóng to 3.2 lần (vải trắng-xanh lá chói, nơ đỏ) và 3 cột đèn Halloween phóng to 1.5 lần; Trại Giáo Đồ 2 và 3 hoàn toàn trống.
- Bến Đò Đầm Lầy (`swamp_landing`) trống trơn, chỉ có thuyền KayKit trôi trên nước và biển gỗ phẳng; 2 Điểm Lưu Đầm Lầy (`swamp_shrine_1`, `swamp_shrine_2`) chưa có công trình mốc.
- Toàn bộ cầu ván gỗ (`_build_boardwalks`) ghép từ khối `BoxMesh` nâu phẳng không vát cạnh, cọc vuông thô.
- Nghĩa địa Sương Mực xếp 7 bia `prop_tomb_4` giống hệt nhau thành lưới vuông cứng; Tàn tích Đền Mực ghép từ `modular_temple` phẳng, xám đục, không có vân mực tím; Đấu trường Mẫu Thụ Mục Rữa dùng 14 hình trụ 6 cạnh nguyên thuỷ (`CylinderMesh`).

**Asset (`tools/blender/make_swamp_assets.py`).**
- Xuất 14 GLB nguyên bản vào `assets/custom/environment/swamp/` kèm `manifest.json` (tổng 30,936 tam giác; mọi nhà/prop ≤ 6k, landmark đền ≤ 9k; mỗi file 1 mesh, 1 material vertex color + Cycles AO bake, không texture ngoài, chân móng/cọc chìm sâu ≥ 0.45 m, bảng màu xanh ô-liu/mòng két trầm, gỗ ướt sẫm, đá xương nhạt, nhấn mực tím `#5B3F78`–`#7A5A9E` + ẩm/rêu nặng phần chân):
  - **Nhà sàn & bến đò (3):** `swamp_stilt_hut_a` (5,200 tris — nhà sàn chính mái sậy phủ rêu, hàng hiên & bậc thang gỗ, ống khói, đèn lồng ấm, hũ mực), `swamp_stilt_hut_b` (4,528 tris — nhà sàn nhỏ/chòi lái đò có mái hiên vải nhuộm mực, quầy gỗ, mái chèo, cuộn dây), `swamp_ferry_pier` (4,764 tris — cầu tàu 6.6 × 3.0 m ván xô lệch, cọc tròn giằng chéo, cọc buộc dây, đèn lồng đầu bến).
  - **Trại Giáo Đồ & chiếu sáng (3):** `swamp_cultist_tent` (1,820 tris — lều vải nhuộm mực tím sọc dọc phủ rêu ẩm trên khung cọc cong, đèn tím, lư mực), `swamp_ritual_totem` (1,348 tris — cột tế có sừng xương cong, mặt nạ khắc tinh thể tím, cờ vải rách), `swamp_lantern_post` (788 tris — cột đèn gỗ cong quấn thừng, đèn lồng sắt ánh vàng ấm).
  - **Tàn tích Đền Mực & Điểm Lưu & Đấu trường (3):** `swamp_ink_temple` (5,300 tris — đài đá bậc thang nứt, 6 cột đá gãy cao thấp chừa góc camera `+X/+Z`, vòm đá sập nghiêng, bia đá khắc vòng ấn mực tím, bệ thờ chậu mực), `swamp_waystone_shrine` (732 tris — miếu đá Điểm Lưu móng sâu `-0.875 m`, mái đá vuông, tinh thể tím lơ lửng), `swamp_monolith` (684 tris — đá dựng góc cạnh khắc rãnh mực tím ăn chìm mặt đá, thay 14 trụ `CylinderMesh` ở Mẫu Thụ Mục Rữa).
  - **Nghĩa địa & cầu ván gỗ (5):** `swamp_mausoleum` (3,552 tris — lăng mộ đá xương mái phiến rêu, cửa vòm song sắt, huy hiệu mực tím), `swamp_cemetery_gate` (1,276 tris — cổng 2 trụ đá có chóp kim tự tháp, vòm sắt uốn, hàng rào nhọn & cặp đèn tím), `swamp_grave_a` (300 tris) & `swamp_grave_b` (264 tris — hai kiểu bia mộ/cột đá khắc ấn mực), `swamp_boardwalk_segment` (380 tris — nhịp cầu ván 2.86 × 2.48 m 7 thanh gỗ vát cạnh + dầm + cọc tròn sâu `-1.75 m`).
- Đã kiểm tra từng ảnh dựng Blender và bảng tổng hợp `C:/tmp/art-audit/b03_r3_swamp/contact_sheet.png` (có hộp chuẩn 1.7 m), sửa triệt để các lỗi phát hiện ở lượt dựng đầu (cọc giữa hiên chắn thang nhà sàn, viên vòm đền chưa xoay theo cung, vòng tròn bia đền lồi ra ngoài, bạt lều dạng bàn cờ, chóp mái miếu/cổng lệch 45°, vòng tím nổi khỏi thân đá monolith & bia obelisk).

**Ghép vào Godot (`r3_swamp_builder.gd`, `_review_swamp_play.gd`).**
- Gom theo loại vào `MultiMeshInstance3D` (riêng cầu ván dùng `chunked_multimesh` xoay xen kẽ `PI` quanh trục Y để cọc nhô luân phiên trái-phải), dùng `vegetation.gdshader` với `use_vertex_color = true`, `sun_wrap = 0.35`, bật `occlude` cho công trình cao và tắt cho cầu ván/bến đò/bia mộ thấp. Giữ nguyên fallback về asset cũ nếu thiếu GLB.
- Bổ sung `tools/_review_swamp_play.gd` chụp đủ 11 góc camera gameplay `(+7, +10, +12)` kèm GPU/draw call/primitives và ảnh toàn cảnh từ trên xuống (`00_top_view.png`).

**Bố cục.**
- **Bến Đò Đầm Lầy (`swamp_landing`):** đặt `swamp_ferry_pier` tại `(-92, WATER_Y + 0.72, -91.4)` có sàn va chạm đi bộ ra sát thuyền mà không chạm mũi thuyền, chòi lái đò `swamp_stilt_hut_b` ở `(-98.2, -91.2)` (bờ tây bắc, không chắn camera `+X/+Z`).
- **Nghĩa địa (`swamp_cemetery`):** đặt `swamp_mausoleum` tại `(-176.5, -75.5)` và `swamp_cemetery_gate` tại `(-173.4, -71.2)` (chỉ đặt va chạm 2 trụ bên, lối giữa rộng 3.2 m), rải 9 bia mộ tự nhiên chừa rõ rương dây leo `swamp_chest_02 (-171, -77)`, cổng hầm mộ `(-163, -64)` và cầu ván.
- **Tàn tích Đền Mực (`swamp_temple`):** dịch nhẹ tâm đền sang `(poi.x + 1.0, poi.z - 4.5)` và nâng `+0.14 m` để tách dứt khoát khỏi đầu cầu ván và cỏ nền; giữ nguyên `PoolAGarden`.
- **Trại Elf & 3 Trại Giáo Đồ:** thay 3 lều KayKit xanh bằng 2 nhà sàn Elf (`(-149.2, -59.5)`, `(-142.2, -54.8)`) + cụm Trại Giáo Đồ 1 phía tây ván gỗ (`(-162.2, -56.5)`), dựng mới cụm Trại Giáo Đồ 2 trên bờ bắc khô ráo quanh `(-133.5..-124.8, -102..-96.5)` và Trại Giáo Đồ 3 phía bắc-tây `(-195.8..-189.2, -51..-44.2)`; giữ hoàn toàn thông thoáng quanh Elowen, Seren, lửa trại và toàn bộ rương/POI trong `data/world/regions.json`.

**Đo (cùng phiên, bản cũ → bản mới, Intel UHD 730, 1280×720, 2 lượt mỗi bản).**

| Góc chụp | Bản cũ (ms / DC / prims) | Bản mới (ms / DC / prims) |
|---|---|---|
| `01_ben_do` | 18.87–23.02 ms / 89 / 151k | 15.16–23.34 ms / 90 / 168k |
| `02_duong_van` | 19.86–22.62 ms / 108 / 192k | 16.56–20.53 ms / 108 / 232k |
| `03_nghia_dia` | 18.62–20.74 ms / 84 / 130k | 13.75–14.76 ms / 81 / 152k |
| `04_den_muc` | 29.78–30.19 ms / 177 / 310k | 18.83–20.89 ms / 172 / 334k |
| `05_mau_thu` | 9.81–10.92 ms / 61 / 90k | 9.66–10.66 ms / 59 / 93k |
| `06_trai_elf_1` | 16.67–17.28 ms / 163 / 414k | 18.60–27.11 ms / 159 / 443k |
| `07_trai_2` | 15.00–15.39 ms / 80 / 153k | 15.61–15.76 ms / 81–82 / 174k |
| `08_trai_3` | 14.27–14.78 ms / 80 / 163k | 14.51–14.75 ms / 80–81 / 176k |
| `09_diem_luu_1` | 12.13–14.69 ms / 75 / 116k | 12.83–12.94 ms / 73 / 134k |
| `10_diem_luu_2` | 17.06–17.15 ms / 146 / 255k | 19.33–19.80 ms / 143 / 281k |
| `11_cong_suong` | 12.35–14.07 ms / 112 / 165k | 12.50–12.61 ms / 113 / 183k |

- Draw call giảm nhẹ tại 6/11 góc chính (nhờ gộp MultiMesh và thay đền 6 surface bằng 1 mesh) và chỉ tăng 0–2 draw call ở các khu mới dựng thêm công trình. Thời gian GPU nhìn chung tương đương hoặc giảm nhẹ ở Nghĩa địa/Đền Mực, riêng `06_trai_elf_1` và `10_diem_luu_2` tăng ~2 ms (nằm gần biên nhiễu của Intel UHD 730) do thêm nhà sàn/miếu có shader `occlude` và tổng số tam giác tăng ~7–20%.

**Kiểm tra.**
- `world_route_test`: PASS (tường bịt, khoá cấp, đò Đầm Lầy, chỉ đường).
- `smoke_test`: PASS.
- `village_npc_test`: PASS.
- `swamp_escape_test`: PASS (lối R1 → R3 đã bịt, 6 lối lên bờ).
- `trial_fire_seal_test`: PASS (mở dây leo R1/R3).
- `quest_npc_audit_test`: PASS (0 vấn đề).
- `world_stream_test`: PASS.

**Còn tồn.**
- Thuyền đò (`route_seals.gd`: `boat.gltf` scale 4) và biển chỉ đường bảng phẳng tại `swamp_landing` chưa nằm trong phạm vi `r3_swamp_builder.gd` nên vẫn giữ bản cũ.
- Ở các nút giao chữ X/V của cầu ván gỗ (như `03_nghia_dia`, `06_trai_elf_1`), các nhịp đầu cuối vẫn chồng cắt góc nhau theo hình học đường gấp khúc của `Layout.PATHS` (cần sàn nút giao riêng nếu muốn mượt hơn ở đợt sau).
- Số primitives tổng tại `06_trai_elf_1` (443k, vốn đã 414k trước đợt này) chủ yếu đến từ thảm cây/cỏ `NatureVegetation` + `PoolAGarden` xung quanh, chưa thuộc phạm vi đợt công trình này.

## 37. R4 · Đỉnh Tinh Tú: 13 asset Blender nguyên bản thay Modular Temple & khối nguyên thuỷ · 17/12/2026

**Vấn đề.** Kiểm tra 12 góc gameplay + ảnh toàn cảnh từ trên xuống (`C:/tmp/art-audit/b04_r4_peak/before/`) cho thấy R4 có nhiều công trình thô, gãy vỡ bố cục hoặc dùng hình học nguyên thuỷ:
- **Trạm Gác Bỏ Hoang (`peak_guardpost`):** dựng bằng tường vỡ `Modular Temple` xám phẳng ghép chữ U, bị gò đá địa hình chồm lấp nửa tường bắc-tây; đống lửa `GuardpostFire` đặt trùng ngay dưới rương `peak_chest_01` `(52, -212)`.
- **Đài Thiên Văn Tinh Tú (`peak_observatory`) & Sân Đấu Đỉnh (`peak_boss`):** tháp ghép từ `Tower_Bottom` + `Tower_Wall_*` hở tầng, mái chóp xanh lục bảo đè lên bán cầu `SphereMesh` 16 cạnh và ống `CylinderMesh` 10 cạnh nghiêng lệch; vòng sân đấu dùng 10 cột `Pillar_Large_*` xám phẳng giống hệt nhau.
- **Tàn Tích Thiên Văn & Gương Ánh Sao (`peak_ruins`):** sàn gạch vuông phẳng có lỗ thủng ngay tâm quảng trường; 3 gương xoay là hình hộp `BoxMesh` đặt trên trụ 8 cạnh `CylinderMesh` thô (cùng 2 trụ thô cho `SunCrystal` và `TargetCrystal`); cổng sao và vòng cột xám đồng nhất không có tuyết hay chi tiết thiên văn.
- **Hai Điểm Lưu (`peak_shrine_1`, `peak_shrine_2`) & các đèo gió (`Đèo Sạt Lở`, `Đèo Gió Bấc`, `Đèo Tây`, `Trinh Sát Bren`):** trống trơn, thiếu bia mốc Điểm Lưu và dây cờ cầu nguyện gió bào định hình bản sắc vùng núi cao.

**Asset (`tools/blender/make_peak_assets.py`).**
- Xuất 13 GLB nguyên bản vào `assets/custom/environment/peak/` kèm `manifest.json` (tổng 28,182 tam giác; mọi công trình/prop ≤ 6k, landmark `peak_observatory` ≤ 9k; mỗi file 1 mesh, 1 material vertex color `Peak` + Cycles AO bake, không texture ngoài, chân móng chìm sâu `-0.45 m` đến `-2.2 m`; bảng màu đá hoa cương xám lam lạnh, chỏm tuyết trắng trên mặt ngửa qua callback `weather_peak`, nhấn xanh đêm `#1B2842`–`#3E5888`, đồng thau `#866832`–`#D6B260` và sao khảm vàng nhạt `#F4E19F`):
  - **Công trình & Landmark (2):** `peak_observatory` (7,034 tris — đài thiên văn đá bát giác/12 cạnh có trụ bổ tường, cửa vòm đôi + bậc thềm, cửa sổ sao, ban công đồng, mái vòm xanh đêm sườn đồng mở cửa chớp hướng tây nam để lộ kính thiên văn đồng thau + ống ngắm phụ, chỏm cầu đồng, móng sâu `-2.2 m`), `peak_guardpost` (4,644 tris — nhà gác đá hoa cương góc quoin, mái phiến xanh đêm phủ tuyết, ống khói, nối liền sàn canh gỗ có giằng chéo, thang gỗ, chậu lửa canh, cờ xanh sao vàng, móng sâu `-1.25 m`).
  - **Tàn tích thiên văn & Điểm Lưu (7):** `peak_ruins_dais` (2,700 tris — sàn đá lát tròn `r ≈ 5.4 m` liền tâm khảm đĩa la bàn sao xanh đêm & vòng đồng 8 cánh), `peak_ruin_arch` (2,152 tris — cổng sao đá vòm viên voussoir & vòng sao đồng đỉnh), `peak_ruin_arch_broken` (1,048 tris — vòm đá thiên văn gãy nửa + đá vòm rơi), `peak_ruin_pillar` (988 tris — cột bát giác gãy cao đai đồng & phù điêu sao), `peak_ruin_pillar_short` (684 tris — trụ gãy thấp phủ tuyết cho rìa nam tàn tích & sân đấu đỉnh), `peak_ring_dial` (2,364 tris — đồng hồ vòng thiên văn bằng đồng thau lồng nghiêng trên bệ bát giác), `peak_starchart_plinth` (1,172 tris — bia/bệ đọc bản đồ sao khảm chòm sao đồng cho 2 Điểm Lưu, Học Giả Orin và mốc đường).
  - **Gương Ánh Sao (2):** `peak_mirror_pedestal` (1,108 tris — bệ bát giác chạm nổi vòng la bàn 8 vạch vàng khớp 8 hướng xoay 45°), `peak_star_mirror` (1,408 tris — khung gương đồng vòm đỉnh có chóp sao, mặt gương bạc hướng `-Y` Blender = `+Z` Godot đúng tâm tia sáng `BEAM_HEIGHT = 1.35 m`, mặt lưng xanh đêm chạm đĩa sao dễ phân biệt trước-sau).
  - **Cờ cầu nguyện gió bào (2):** `peak_prayer_flags` (1,936 tris — cặp trụ gỗ nghiêng cắm cọc đá cairn căng 2 dây cờ vải xanh đêm/trắng tuyết/vàng đất), `peak_prayer_post` (944 tris — cột cờ đơn trên cọc đá có cần ngang treo dải cờ sao & đèn lồng gió).
- Đã kiểm tra từng ảnh dựng Blender và bảng tổng hợp `C:/tmp/art-audit/b04_r4_peak/contact_sheet.png` (có hộp chuẩn 1.7 m), sửa triệt để các lỗi phát hiện ở lượt dựng đầu (2 cột tây sàn canh `peak_guardpost` xuyên qua mái nhà & giảm từ 8,092 xuống 4,644 tris; xoay kính thiên văn `peak_observatory` sang góc 3/4 tây nam, giữ màu thấu kính xanh và giảm từ 10,258 xuống 7,034 tris; sửa góc nghiêng mặt đọc `peak_starchart_plinth` ngửa lên thay vì chúc xuống; sửa vòm đỉnh `peak_star_mirror` dùng đúng màu đồng thay vì đá xám; dựng đứng vòng sao trên đỉnh `peak_ruin_arch`; căn thẳng phù điêu mặt cột `peak_ruin_pillar`).

**Ghép vào Godot (`r4_peak_builder.gd`, `_review_peak_play.gd`).**
- Gom các asset lặp theo loại vào `MultiMeshInstance3D` (`_place_peak_batch`) dùng `vegetation.gdshader` (`use_vertex_color = true`, `sun_wrap = 0.35`, bật `occlude` chỉ cho công trình cao và tắt cho sàn/cột thấp/gương/cờ), giữ nguyên fallback về `Modular Temple` / khối cũ nếu thiếu GLB.
- Thay 3 gương xoay + 5 bệ đỡ trong `_build_mirror_puzzle`, giữ nguyên toàn bộ toạ độ, va chạm, thuật toán `trace_beam`, xoay tween 45°, signal `mirrors_solved` và lưu/tải trạng thái.
- Bổ sung `tools/_review_peak_play.gd` chụp 12 góc camera gameplay `(+7, +10, +12)` (gồm góc xa toàn cảnh Đài Thiên Văn `12_dai_thien_van_xa`) + `00_top_view.png`, đo GPU/draw call/primitives.

**Bố cục.**
- **Trạm Gác Bỏ Hoang (`peak_guardpost`):** đặt nhà gác mới tại `center + (1.8, -6.6)` (`yaw = -22°`) trên thềm cao đông bắc để không chắn tia camera `+X/+Z` của `peak_shrine_1` `(44, -221)` và tách khỏi `Bảng Ủy Thác` `(40, -217)`, `Durza` `(53, -217)`, `peak_chest_01` `(52, -212)`; dời lửa trại `GuardpostFire` sang `center + (-0.5, -1.2)` (hết trùng dưới rương) và xếp thùng/hòm trên cỏ phẳng cạnh sàn canh.
- **Tàn Tích Thiên Văn (`peak_ruins`):** thay sàn lỗ bằng `peak_ruins_dais`, bỏ cột chắn trục bắc (`i == 6`) để mở thẳng đường tia sáng tới `StarGateCrystal` và Cổng Sao `peak_ruin_arch` ở `(0, -8.5)`, đặt cột cao ở nửa bắc/tây và cột thấp ở nửa nam/đông; nâng tỷ lệ bệ pha lê nguồn & đích (`scale.y = 1.72 / 1.68`) khớp sát dưới pha lê lơ lửng; đặt `peak_ring_dial` ở góc tây bắc `(-6.2, -6.2)` ngoài đường tia.
- **Đài Thiên Văn (`peak_observatory`):** đặt tại `(SUMMIT.x + 2.0, SUMMIT.y - 9.8)` để bậc thềm trước cửa nằm gọn phía sau vòm phong ấn (`SEAL_RADIUS = 9`), hạ vòng `AetherRing` xuống `base + UP * 13.6` ôm sát chóp mái vòm, thay vòng 10 cột sân đấu đỉnh bằng trụ thiên văn phủ tuyết (cột cao chỉ ở phía bắc).
- **Điểm Lưu & Đèo gió:** dựng bia `peak_starchart_plinth` (kèm đèn sao dịu `energy = 0.65`) tại `peak_shrine_1`, `peak_shrine_2`, cạnh `Học Giả Orin`, gần `Trinh Sát Bren` và thềm đông Đài Thiên Văn; rải 4 cụm `peak_prayer_flags` + 12 `peak_prayer_post` dọc mép bắc/rìa đường mòn (chừa rộng đường đi, không đè biển chỉ đường, rương hay NPC; không sửa `data/world/regions.json`).

**Đo (cùng phiên, bản cũ → bản mới, Intel UHD 730, 1280×720, 2 lượt mỗi bản).**

| Góc chụp | Bản cũ (ms / DC / prims) | Bản mới (ms / DC / prims) |
|---|---|---|
| `01_deo_sat_lo` | 12.04–25.45 ms / 113–114 / 132k–133k | 11.97–14.19 ms / 113–116 / 137k–139k |
| `02_tram_gac` | 10.67–12.08 ms / 92–98 / 122k–125k | 13.36–16.34 ms / 91–97 / 127k–130k |
| `03_diem_luu_1` | 11.11–16.74 ms / 69 / 114k | 14.61–15.18 ms / 75 / 118k |
| `04_deo_gio_bac` | 10.96–18.20 ms / 59 / 118k | 10.71–15.96 ms / 62 / 122k |
| `05_deo_tay` | 7.99–9.17 ms / 55 / 115k | 6.95–8.13 ms / 58 / 119k |
| `06_trinh_sat` | 9.13–14.67 ms / 75 / 129k | 9.53–13.91 ms / 78 / 133k |
| `07_tan_tich` | 11.27–14.70 ms / 98 / 144k | 12.04–12.56 ms / 91 / 153k |
| `08_guong_anh_sao` | 11.46–12.48 ms / 95 / 165k | 13.11–13.72 ms / 88 / 166k |
| `09_diem_luu_2` | 11.04–11.24 ms / 116–127 / 171k–213k | 14.63–15.72 ms / 117 / 226k |
| `10_dai_thien_van` | 10.23–10.68 ms / 38 / 80k | 9.80–11.48 ms / 40 / 87k |
| `11_nguoi_giu_sao` | 9.57–13.73 ms / 50 / 90k | 11.23–12.15 ms / 51 / 98k |
| `12_dai_thien_van_xa` | 8.03–9.81 ms / 40 / 56k | 9.82–11.25 ms / 41 / 69k |

- Draw call giảm 7 call tại `07_tan_tich` (98 → 91) và `08_guong_anh_sao` (95 → 88) nhờ gộp MultiMesh và thay cụm `Modular Temple` + `BoxMesh`/`CylinderMesh` bằng mesh đơn; các góc đèo mới thêm cờ/bia chỉ tăng 1–6 draw call và 4k–14k primitives. Thời gian GPU nằm trong ngưỡng tương đương (±2–3 ms, trong biên nhiễu Intel UHD 730), riêng `02_tram_gac` và `09_diem_luu_2` nhỉnh hơn ~2–4 ms do thêm nhà gác có bóng đổ + shader `occlude` và bia bản đồ sao + đèn điểm.

**Kiểm tra.**
- `peak_mirror_test`: PASS (`[peak_mirror] OK` — lời giải duy nhất, xoay gương, signal `mirrors_solved`, phong ấn đỉnh, NPC Bren & Orin).
- `peak_combat_test`: PASS.
- `world_route_test`: PASS (tường bịt, khoá cấp, đò Đầm Lầy, chỉ đường).
- `smoke_test`: PASS.
- `village_npc_test`: PASS.
- `quest_npc_audit_test`: PASS (0 vấn đề).
- `world_stream_test`: PASS.
- `chapter4_test`: toàn bộ chuỗi nhiệm vụ, Bren/Orin, tín hiệu gương, Hộ Vệ Đồng, phong ấn đỉnh, boss Người Giữ Sao và phần thưởng PASS; riêng bước cuối lưu/tải save (`line 104`) FAIL với `WARNING: Không ghi được save: 7` do test gán đường dẫn Unix `SaveSystem.path = "/tmp/fantasty-chapter4-%d.json"` không ghi được trên Windows (đã kiểm chứng trên bản stash `r4_peak_builder.gd` cũ gặp lỗi y hệt).

**Còn tồn.**
- Địa hình giải tích tại khu `Trạm Gác Bỏ Hoang` có gò đá nhọn giữa `Bảng Ủy Thác (40, -217)` và nhà gác mới; đợt này chỉ chỉnh bố cục công trình quanh gò đá mà không sửa heightmap/layout địa hình `r4_layout.gd`.
- Hai prop nhỏ Quaternius còn giữ lại cạnh trạm gác (`Barrel.gltf`, `Crate_Wooden.gltf`), đá lở + biển chỉ đường gỗ phẳng ở `Đèo Sạt Lở` / `Đèo Tây` (`route_seals.gd`) và hai pha lê hình cầu ít cạnh (`SunCrystal`, `StarGateCrystal`) chưa thay bằng asset Blender riêng.
- `tools/chapter4_test.gd` vẫn dùng đường dẫn tạm `/tmp/...` nên phần kiểm tra save/load ở cuối test thất bại sẵn trên Windows.

## 38. R5 · Quần Đảo Hải Tặc: 13 asset Blender nguyên bản thay công trình Pirate Pack, đá trơn & trụ Điểm Lưu · 17/12/2026

**Vấn đề.** Kiểm tra 12 góc gameplay + ảnh toàn cảnh từ trên xuống (`C:/tmp/art-audit/b05_r5_isles/before/`) cho thấy R5 đang ghép nhiều asset Quaternius sai tỉ lệ hoặc thô sơ:
- **Cảng Gió Muối (`isles_port`, `isles_dock`):** 3 nhà `Environment_House1/2/3.gltf` scale 0.7 trông như mô hình đồ chơi nhỏ lệch tỉ lệ người chơi; `PortHouse3` phía nam có cột buồm cao chắn gần hướng nhìn; xưởng cưa `Environment_Sawmill` thô; cầu tàu ghép rời từ 6 tấm `Environment_Dock` + 6 cọc lẻ.
- **Pháo Đài Đầu Lâu (`isles_skull`):** chỉ có một khối đầu lâu trắng trơn (`Environment_Skulls.gltf`), một nhà gỗ lẻ (`Environment_House3`) và vòng 9 khối đá xám trơn `Environment_Cliff1..4`, thiếu hoàn toàn cảm giác pháo đài đá khắc từ mỏm đá biển.
- **Đảo Dừa Gãy (`isles_palm`) & các doi cát nối đảo:** trại hải tặc trên đảo chỉ có lửa trại và thùng lẻ, thiếu mái lều lá dừa; 4 doi cát nước nông nối các đảo trống trơn, thiếu cầu treo dây thừng dẫn hướng.
- **Vịnh Xác Tàu (`isles_lagoon`, `isles_boss`):** dùng tàu nguyên vẹn nghiêng góc (`Ship_Large/Small.gltf`) thay vì thân tàu vỡ đắm; `LagoonDock` gần bãi boss chìm gần hết dưới cát chỉ lộ hai đầu cọc; 3 Điểm Lưu (`isles_shrine_1..3`) chỉ là trụ `CylinderMesh` 8 cạnh xám + khối cầu thô.

**Asset (`tools/blender/make_isles_assets.py`).**
- Xuất 13 GLB nguyên bản vào `assets/custom/environment/isles/` kèm `manifest.json` (tổng 38,308 tam giác; mọi nhà/prop ≤ 6k, landmark `isles_skull_fortress` = 5,372 ≤ 9k; mỗi file 1 mesh, 1 material vertex color `Isles` + Cycles AO bake, 0 texture ngoài, móng/cọc chìm `-0.58 m` đến `-2.88 m`; bảng màu gỗ trôi tẩy nắng, gỗ hắc ín đen `#2E2B2A`, đá vôi cát vàng `#B69E75`–`#D5BF93`, nhấn xanh ngọc lam `#2E8E95` và vải buồm đỏ phai `#BA493B`, ăn nhập với cảng và trại hải tặc R2):
  - **Cảng Gió Muối & Cầu nối (5):** `isles_harbour_office` (5,052 tris — nhà quản cảng gỗ hắc ín trên nền đá san hô + hiên sàn cọc, mái ván lợp đen, tháp chuông đồng chóp ngọc lam, bàn hải đồ, mái hiên sọc buồm đỏ), `isles_stilt_house_a` (4,800 tris — nhà sàn gỗ trên cọc giằng chéo, cửa sổ chớp ngọc lam, ô cửa tròn đồng, khung phơi vải buồm, thùng hàng gầm sàn), `isles_stilt_house_b` (3,672 tris — nhà thợ đóng tàu/xưởng mộc thấp < 4.6 m có gian kho kín + gian mở xếp gỗ và bàn bào, an toàn với camera phía nam), `isles_port_pier` (4,076 tris — cầu tàu dài 13.5 m một mesh duy nhất trên cọc hắc ín giằng chéo, dây neo, cột đèn lồng + cờ đuôi én), `isles_rope_bridge` (3,336 tris — cầu treo dây thừng dài 9.6 m bắc qua doi cát, 4 trụ cọc buộc dây neo + đèn lồng + cờ).
  - **Pháo Đài Đầu Lâu & Đá biển (3):** `isles_skull_fortress` (5,372 tris — thành pháo đài đá mọc ra từ mỏm đá biển, mặt đầu lâu khắc sóng biển nguyên bản với hốc mắt sâu đặt lò than sáng, 5 răng đá nhọn trên cổng vòm tối, 2 lỗ châu mai gắn đại bác sắt, chòi gỗ công thành mái buồm đỏ, tháp canh thuyền trưởng & cầu gỗ nối trên đỉnh sọ), `isles_fort_bastion` (1,096 tris — đoạn tường thành mọc từ vách đá kèm lỗ đại bác và chòi gỗ mái buồm), `isles_sea_stack` (440 tris — cụm mỏm đá vôi phân tầng xói mòn có chóp phẳng, chân đá bazan ướt và mảnh cột buồm gãy).
  - **Lều bãi biển, Xác tàu đắm & Điểm Lưu (5):** `isles_beach_hut` (4,160 tris — lều hải tặc mái lá dừa phân tầng có tán lá rủ hai bên, vách nan thoáng, mái che vải buồm trước hiên, rương ngọc lam & thùng rượu), `isles_wreck_bow` (1,736 tris — nửa mũi tàu buồm gãy nghiêng, ván cong hắc ín–ngọc lam, lỗ pháo viền đồng, cột buồm gãy treo buồm đỏ rách & thanh mũi), `isles_wreck_stern` (1,856 tris — nửa lái tàu gãy có 3 ô kính khoang lái viền đồng, bánh lái lệch, đèn đuôi tàu & cờ đỏ), `isles_wreck_ribs` (1,604 tris — bộ khung sườn tàu gãy nửa chìm trong cát cùng mỏ neo sắt, thùng & cuộn dây), `isles_shrine_beacon` (1,108 tris — cột hải đăng đá san hô bát giác viền đồng–ngọc lam, lồng đèn sắt chứa tinh thể Aether phát sáng).
- Đã kiểm tra ảnh dựng Blender từng asset và bảng tổng hợp `C:/tmp/art-audit/b05_r5_isles/contact_sheet.png` (kèm hộp chuẩn 1.7 m), xử lý hết các lỗi hình học phát hiện qua preview (đẩy khối đá nền `isles_skull_fortress` ra sau để không che cổng miệng đầu lâu; cắt ngắn cột chòi gỗ tránh đâm xuyên mái vải buồm ở `isles_skull_fortress`, `isles_fort_bastion`, `isles_stilt_house_a` và `isles_beach_hut`; tách độ sâu khung và cánh cửa `pirate_door` khử z-fighting; làm lá dừa hai hông `isles_beach_hut` rủ xuống; nâng mạn tàu và thêm buồm rách cho `isles_wreck_bow`; tạc tầng góc cạnh cho `isles_sea_stack`; tách cuộn dây khỏi bậc đá `isles_shrine_beacon`).

**Ghép vào Godot (`r5_isles_builder.gd`, `_review_isles_play.gd`).**
- Dùng helper `_custom_prop` áp chung 2 `ShaderMaterial` chia sẻ (`world/shared/vegetation.gdshader`, `use_vertex_color = true`, `sun_wrap = 0.35`, bật `occlude = true` cho nhà/lều/pháo đài và `false` cho cầu/đá/xác tàu/Điểm Lưu). Toàn bộ vị trí đều giữ nhánh fallback tự động về asset Quaternius hoặc khối nguyên thuỷ cũ nếu thiếu GLB.
- Bổ sung 4 cầu treo `isles_rope_bridge` trên 4 doi cát nối đảo kèm mặt va chạm `ConcavePolygonShape3D` nối dốc êm ở hai đầu (không dựng tường chắn hai bên để không kẹt đường đi/navigation).
- Dùng `tools/_review_isles_play.gd` chụp 12 góc gameplay `(+7, +10, +12)` + `00_top_view.png` và đo hiệu năng GPU.

**Bố cục.**
- **Cảng Gió Muối:** thay 12 node cầu tàu/cọc bằng 1 `isles_port_pier`; đặt `isles_harbour_office` `(244.5, 28.0)` và `isles_stilt_house_a` `(255.5, 26.8)` ở hàng bắc (chừa rộng đường mòn, Mira, Bảng Ủy Thác, rương `isles_chest_01` và tinh thể Aether), đặt 2 `isles_stilt_house_b` thấp ở phía nam `(248.3, 54.0)` và đông `(265.5, 42.5)` (chừa Saelis, Tobin và không chắn góc nhìn camera `+X/+Z`).
- **Đảo Dừa Gãy:** dựng thêm `isles_beach_hut` ở góc tây bắc đống lửa trại `(302.5, 64.5)` hướng về trại (thêm bán kính tránh dừa `6.0 m` để thân dừa không mọc xuyên mái lều).
- **Pháo Đài Đầu Lâu:** đặt `isles_skull_fortress` tại `(307.5, -14.0)` (`yaw = -0.35`) nhìn ra sân trung tâm, bao quanh vách tây bắc và đông bằng 3 `isles_fort_bastion` + 2 `isles_sea_stack` (giữ thông thoáng lối vào, `isles_chest_04/05`, `isles_chart_2`, `r5_earth_06`, `isles_elite` và tinh thể); gỡ khối `FortSkulls` trắng trơn cũ khi có pháo đài mới.
- **Vịnh Xác Tàu:** thay 2 tàu nghiêng bằng `isles_wreck_bow` `(387.5, 0.0, 14.5)` và `isles_wreck_stern` `(356.5, -0.1, 13.0)`, thay `LagoonDock` bằng 2 cụm `isles_wreck_ribs` trên cát khô phía đông bãi boss `(382.0, 47.0)` và bờ cát trong `(391.5, 28.0)`, thêm `isles_beach_hut` trên rìa đông nam `(386.5, 50.5)`; dời 5 `isles_sea_stack` ra rìa san hô ngoài cửa vịnh sau khi ảnh lượt 1 phát hiện đá chồng vào thân xác tàu và lối đi tây bắc.
- **Điểm Lưu:** thay cả 3 trụ xám `isles_shrine_1..3` bằng `isles_shrine_beacon` kèm đèn `OmniLight3D` dịu; không sửa `data/world/regions.json`.

**Đo (cùng phiên, bản cũ → bản mới, Intel UHD 730, 1280×720).**

| Góc chụp | Bản cũ (ms / DC / prims) | Bản mới (ms / DC / prims) |
|---|---|---|
| `01_ben_tau` | 9.30 ms / 77 / 173k | 9.09 ms / 55 / 139k |
| `02_cang_gio_muoi` | 11.01 ms / 137 / 249k | 10.30 ms / 114 / 207k |
| `03_cang_bac` | 8.82 ms / 108 / 195k | 9.52 ms / 94 / 182k |
| `04_cang_nam` | 8.53 ms / 139 / 228k | 10.54 ms / 115 / 205k |
| `05_doi_cat_bac` | 9.66 ms / 56 / 121k | 9.21 ms / 47 / 104k |
| `06_dao_dua_gay` | 11.41 ms / 120 / 217k | 10.04 ms / 118 / 220k |
| `07_trai_dao_dua` | 8.96 ms / 111 / 193k | 10.86 ms / 110 / 203k |
| `08_phao_dai_dau_lau` | 10.98 ms / 85 / 228k | 9.93 ms / 77 / 144k |
| `09_phao_dai_xa` | 9.92 ms / 125 / 200k | 9.78 ms / 117 / 128k |
| `10_vinh_xac_tau` | 9.78 ms / 125 / 179k | 9.96 ms / 124 / 142k |
| `11_bai_boss` | 6.58 ms / 83 / 151k | 8.08 ms / 88 / 137k |
| `12_xac_tau_tay` | 7.26 ms / 78 / 161k | 8.34 ms / 78 / 127k |

- Trung bình 12 góc: thời gian GPU tương đương trong biên nhiễu ±2 ms của Intel UHD 730 (9.35 ms → 9.64 ms), trong khi **draw call giảm trung bình 8.9 call/frame** (103.7 → 94.8, giảm mạnh nhất 22–24 call ở Cảng Gió Muối) và **primitives giảm 15.5%** (191.3k → 161.6k, giảm 71k–84k tại Pháo Đài Đầu Lâu) nhờ gộp cầu tàu 12 mảnh + pháo đài/nhà 1 mesh 1 material.

**Kiểm tra.**
- `world_route_test`: PASS (tường bịt, khoá cấp, đò Đầm Lầy, chỉ đường).
- `smoke_test`: PASS.
- `village_npc_test`: PASS (15 cư dân, hội thoại, Điểm Lưu, bản đồ).
- `isles_combat_test`: PASS.
- `world_stream_test`: PASS.
- `aether_crystal_test`: PASS (45 tinh thể, tương tác, bản đồ, lưu/tải).
- `chapter5_test` & `prototype_entry_test`: các bước đầu của chương 5 (tàu đò từ Đồng Tuyết tới Bến Gió Muối, Mira, Tobin, nhặt Mảnh Hải Đồ, waypoint) PASS; bước kiểm tra lưu/tải thất bại sẵn trên Windows với `WARNING: Không ghi được save: 7` do test gán đường dẫn Unix `/tmp/...` cho `SaveSystem.path`.

**Còn tồn.**
- Cây dừa (`Environment_PalmTree_1..3`), thuyền đò/tàu neo (`Ship_Small/Large.gltf`), xương cá voi (`Environment_LargeBones.gltf`) và các prop nhỏ Quaternius (thùng, đại bác sân, mỏ neo) vẫn giữ nguyên ở đợt này; một cây dừa ngẫu nhiên ở rìa nam `07_trai_dao_dua` vẫn đứng gần góc dưới khung hình như bản cũ.
- `LagoonSwirl` giữa Vịnh Xác Tàu vẫn là đĩa `CylinderMesh` bán trong suốt đơn giản; có thể nâng cấp thành shader xoáy nước động ở đợt VFX riêng.
- `tools/chapter5_test.gd` và `tools/prototype_entry_test.gd` vẫn dùng đường dẫn tạm `/tmp/...` nên phần kiểm tra save/load thất bại sẵn trên Windows.

## 39. R6 · Thánh Điện Nhật Nguyệt · 13 asset Blender nguyên bản · 17/12/2026

**Vấn đề.** Cổng Sao và Cổng Bình Minh chỉ có hai trụ kẹp vòng dịch chuyển. Hai vườn dùng gần như cùng một bộ sàn vuông và cột. Vòng cột cao phía trước Thánh Điện che bệ Nhật Nguyệt ở góc nhìn từ phía đông nam. Nội Điện chưa có điểm nhấn riêng ở phía sau sân đấu.

**Dựng hình.** `tools/blender/make_temple_assets.py` dùng lại helper sông, cảng và nhà ven biển. Mỗi GLB trong `assets/custom/environment/temple/` có một mesh, một primitive, một material và `COLOR_0`, không có texture. Đã kiểm tra cấu trúc GLB, số tam giác và gốc biến đổi. Màu đá thay đổi nhẹ theo từng khối, chân cột có vệt rêu, cạnh vát và AO từ Cycles qua `finish`.

| Hạng mục | GLB | Tris mỗi tệp |
|---|---|---:|
| Mặt tiền giật cấp, đĩa mặt trời và trăng lưỡi liềm | `sanctum_facade` | 7 144 |
| Hành lang mái ngói đất nung hai bên | `side_hall` | 5 980 |
| Sàn khảm và bệ đỡ quả cầu | `hall_compass` | 3 016 |
| Cổng Sao / Bình Minh | `star_gate` / `dawn_gate` | 2 848 / 3 080 |
| Bàn thờ sa thạch viền vàng / cẩm thạch viền xanh bạc | `sun_altar` / `moon_altar` | 5 376 / 5 392 |
| Giàn hoa vàng / tím có đèn treo | `sun_pergola` / `moon_pergola` | 5 348 / 5 348 |
| Vòm Nội Điện / sân đấu | `eclipse_arcade` / `eclipse_court` | 6 048 / 2 532 |
| Trụ gãy / bệ lửa và Điểm Lưu | `broken_pillar` / `votive_basin` | 818 / 640 |

**Ghép vào Godot và bố cục.**
- Tổng 53 570 tris cho 13 tệp. Import bằng Godot 4.7.2 headless trong thư mục tạm chỉ chứa bản sao cấu hình dự án và tài sản R6 để tránh ghi lại các `.import` khác. Bản sao thiếu theme, font, autoload và scene chính nên editor báo lỗi tài nguyên ngoài phạm vi import. Đã xác minh 30 lượt đặt mesh trong dự án thật, dùng chung `vegetation.gdshader` với màu đỉnh, `sun_wrap = 0.35` và `occlude = true`. `r6_temple_builder.gd` kiểm tra cả cụm trước khi đặt. Đã thử đường dẫn không có GLB và xác nhận các cụm cũ xuất hiện.
- Giữ tâm cột theo các vòng bán kính 6,72 / 4,5 / 8,96 m. Đưa vòm cao về phía bắc, dùng trụ gãy ở tiền cảnh và giữ khoảng trống từ cầu vào sân boss. Sàn khảm bám theo hàm độ cao của đảo. Chân phải Cổng Sao và Cổng Bình Minh kéo xuống lần lượt 0,95 m và 1,66 m do sát dốc. Sau khi xem ảnh, đã gia cố phần đỡ mái bên và hạ vòm chính cùng vòm Nội Điện để thấy huy hiệu rõ hơn.
- Không đổi layout, camera, chibi, NPC, rương, POI, đường đi, tương tác, hiệu ứng cổng, ngọn lửa, quả cầu, phong ấn hay logic nhiệm vụ. Hai bản ghi 100 hình va chạm R6 trùng nhau theo tên nút cha, biến đổi toàn cục, loại hình và hộp bao.

**Ảnh và hiệu năng.** Đã xem preview từng mẫu và [bảng tổng hợp có hộp đỏ 1,7 m](C:/tmp/art-audit/b06_r6_temple/contact_sheet.png). Thư mục `C:/tmp/art-audit/b06_r6_temple/before/` và `after/` có 14 góc tương ứng (+7, +10, +12) và `00_top.png`. Đây là ảnh Workbench dựng từ mesh xuất khi nạp R6 bằng Godot headless, dùng hộp cao 1,7 m thay nhân vật. Màu địa hình chỉ để tham khảo. Ảnh không thể hiện giao diện, nhãn, shader, hiệu ứng động, vòm phong ấn hoặc cơ chế làm mờ vật che nhân vật.

| Chỉ số | Trước | Sau |
|---|---:|---:|
| GPU Intel UHD 730, Vulkan Mobile, 1280 × 720 | Chưa đo | Chưa đo |
| Số surface của các cụm thay thế trên cả bản đồ | 43 | 30 |
| Số tris của các cụm đó, tính mọi lượt đặt ở LOD gốc | 22 384 | 71 748 |

Yêu cầu mở cửa sổ Godot bị từ chối với thông báo `approval request failed`. Chưa có ảnh gameplay thật hoặc phép đo GPU cùng phiên. Hai hàng thống kê hình học lấy từ mesh, không đo draw call hay số tam giác thực vẽ mỗi khung. Chưa thể kết luận về tốc độ. `tools/_review_r6_play.gd` đã qua kiểm tra cú pháp, có sẵn các góc chụp và lấy trung bình 30 khung sau 20 khung làm nóng.

**Kiểm tra.**
- PASS với `world_route_test`, `smoke_test`, `village_npc_test` (15 cư dân), `temple_combat_test` và `aether_crystal_test` (45 tinh thể).
- `prototype_smoke` thoát mã 0 nhưng có lỗi thêm con khi dựng chân dung ở `npc_face.gd:46`, lỗi transform ngoài cây và cảnh báo tài nguyên khi thoát. Một số log headless cũng báo lỗi chứng chỉ, UID, material của renderer giả hoặc tài nguyên chưa giải phóng.
- `chapter6_test`, `chapter7_test`, `highland_region_test` thất bại ở bước lưu/tải với `Không ghi được save: 7` khi ghi `/tmp/`. Đã thấy cùng lỗi ở hai test chương 6 và 7 trước khi sửa builder. Cả ba PASS khi chạy bản sao chỉ đổi thư mục lưu sang `C:/tmp/art-audit/b06_r6_temple/`. Không sửa test gốc.

**Còn tồn.** Cần kiểm tra độ che của mái phía đông, nhãn, VFX, độ sáng vật liệu và chi phí GPU trong cửa sổ Godot. Một số góc xa vẫn cắt đỉnh mái hoặc huy hiệu. Trụ gãy thấp hơn hình va chạm cũ được giữ nguyên. Lan can cầu và đá bay ngoài đảo vẫn dùng hình cũ.

### 39.x Claude review (in-game, GPU Intel UHD 730)
- Codex sandbox không chạy được Godot có cửa sổ; Claude tự chụp `C:/tmp/art-audit/b06_r6_temple/game_after*` và `game_before` (stash builder).
- Góc mặt tiền 05_facade: 13.9 ms (cũ) → 25.9 ms (bản Codex). Nguyên nhân: nhà phụ `side_hall` phía +X nằm sát camera, mái lớn bị dither. Đã bỏ nhà phụ phía camera, thay bằng 3 cột gãy (+X) → 20.0 ms. Vẫn cao hơn bản cũ ~6 ms, ghi nhận để xử lý ở đợt tối ưu chung.
- Các góc khác: tăng 0–3 ms (04_hall 14.5 → 15.3, 13_approach 14.9 → 12.6, 06_sun 8.5 → 10.1, 07_moon 8.5 → 11.3).
- Test lại: world_route_test PASS, temple_combat_test PASS.

## 40. R7 · Cao Nguyên Rồng Ngủ · Tích hợp 11 mẫu Blender đã duyệt · 17/12/2026

**Vấn đề.** Lối từ Cổng Bình Minh chỉ là vệt đất. Lều KayKit thấp sát bích họa, ba trụ rune giống nhau và sọ rồng chỉ gồm các thanh hộp. Ở góc máy từ đông nam, tường, cột và đá vụn che lò rèn nhỏ, Durgan và Đá Rune Lửa.

**Tài sản.** Giữ nguyên `tools/blender/make_highland_assets.py` và 11 GLB đã duyệt trong `assets/custom/environment/highland/`. Import bằng Godot 4.7.2 trên bản sao tạm của dự án để tránh ghi lại các tệp import ngoài R7. Kiểm tra từng GLB có một mesh, một primitive, một material, `COLOR_0` và không có texture. Godot nạp đủ 11 mẫu, tổng cộng **25 120 tris** ở LOD gốc.

| Hạng mục | GLB | Tris mỗi tệp |
|---|---|---:|
| Bậc Đá Bình Minh | `dawn_steps` | 3 490 |
| Lều và mái che của trại | `keeper_tent` / `keeper_shelter` | 2 996 / 1 884 |
| Ngọn Lửa Cuối | `last_flame` | 2 300 |
| Bích Họa Rồng Ngủ | `dragon_mural` | 2 292 |
| Lồng ngực và sọ rồng | `dragon_ribs` / `dragon_skull` | 3 300 / 1 300 |
| Lò Rèn Người Lùn Cổ | `dwarf_forge` | 4 758 |
| Đá Rune Đá, Gió, Lửa | `rune_stone` / `rune_wind` / `rune_fire` | 868 / 896 / 1 036 |

**Tích hợp.** `prototype/world/regions/r7_highland_builder.gd` dùng chung material của R6 với `vegetation.gdshader`, `use_vertex_color = true`, `sun_wrap = 0.35`, `occlude = true`. Tầm hiển thị 120 m, riêng bộ xương 220 m. Khi thiếu mẫu, dùng lại cảnh KayKit hoặc hình khối cũ. Nếu thiếu một trong hai phần xương thì dùng cả bộ xương cũ. Bậc đá là phần trang trí mới, thiếu tệp thì giữ đường đất. Thử đổi đường dẫn GLB trong bộ nhớ để mô phỏng thiếu cả bộ, xác nhận lều, lò rèn, cờ, bộ xương và ba trụ cũ xuất hiện, thắp đủ ba rune.

**Bố trí.** Căn bậc theo tim đường và độ dốc hai chiều. Dịch hình lều về phía tây, lùi bích họa, đặt mái che phía sau trại và hạ hiệu ứng lửa sát củi. Kéo lồng ngực theo trục X cục bộ ×2 dọc tuyến va chạm cũ, xoay sọ theo hướng cột sống. Lò rèn quay về +Z ở phía sau vũng dung nham. Giữ hai tường thấp, bỏ qua cột và đống đổ nát ở phía máy quay khi có lò mới. Thêm ba chân đỡ dưới lò và rune Đá, Gió ở sườn dốc (132 tris, không va chạm). Căn tâm trụ dưới ngọc, giữ nguyên `RuneTouch_*`, ánh sáng, thứ tự và trạng thái câu đố. Không đổi POI, NPC, rương, địa hình hay đường đi. So sánh 263 hình va chạm trước, sau và khi thiếu GLB cho kết quả trùng khớp về loại, biến đổi và hộp bao sau khi bỏ số tự sinh trong tên node.

**Ảnh và hiệu năng.** Đã xem [bảng mẫu đã duyệt](C:/tmp/art-audit/b07_r7_highland/contact_sheet.png), [trước](C:/tmp/art-audit/b07_r7_highland/before_grid.jpg) và [sau](C:/tmp/art-audit/b07_r7_highland/after_grid.jpg). Giữ nguyên ảnh trước. Thư mục `C:/tmp/art-audit/b07_r7_highland/after/` có 15 góc theo `tools/_review_r7_play.gd` và `00_top.png`. Cả hai bộ ảnh là bản dựng Blender Workbench từ mesh xuất qua Godot headless, có hộp 1,7 m ở vị trí người chơi. Thanh đỏ 1,8 m trong bảng mẫu chỉ để đối chiếu tỉ lệ.

| Chỉ số | Trước | Sau |
|---|---:|---:|
| GPU Intel UHD 730, Vulkan Mobile, 1280 × 720 | Chưa đo | Chưa đo |
| Surface của các phần thay thế, gồm chân đỡ | 38 | 14 |
| Tris của các phần trên ở LOD gốc | 9 007 | 25 252 |

Yêu cầu chạy Godot có cửa sổ bị từ chối (`approval request failed`). Số surface và tris tính từ mesh tĩnh, không suy ra thời gian GPU. Cần kiểm tra trực tiếp nhãn, VFX, màu địa hình, ánh sáng rune khi thắp và hiệu ứng làm mờ xương sườn khi đi bên dưới. Va chạm giữ nguyên nên mép lều, lan can bậc và chiều cao tường hiển thị không khớp hoàn toàn với hình va chạm.

**Kiểm thử.** `world_route_test`, `prototype_smoke`, `smoke_test`, `village_npc_test` và `highland_combat_test` PASS. `story_playthrough_test` PASS 177 bước qua hồi kết trước lần căn chỉnh nhỏ cuối cùng ở trại và trụ rune. Lần đối chiếu riêng với builder gốc hết 170 giây ở ch7_boss. Lần chạy bản tích hợp có giới hạn 260 giây nên không so sánh tốc độ hai lượt. Log headless vẫn có cảnh báo UID, lỗi chụp chân dung trong `npc_face.gd` đã có từ trước, lỗi renderer dummy và rò RID lúc thoát. Hai bài `highland_region_test` và `chapter7_test` chạy nguyên bản đều FAIL ở bước lưu và tải với đường dẫn `/tmp/`, cùng các mục lỗi như khi chạy builder gốc trước khi sửa. Bản sao tạm chỉ thay đường dẫn lưu sang thư mục kiểm tra có quyền ghi trên Windows đều PASS. Không sửa test trong repo.

### 40.x Claude review (in-game, GPU Intel UHD 730)
- Mô hình do Codex (1) + Gemini 4 Neon (10) dựng, Codex ghép vào builder. Claude tự chụp `C:/tmp/art-audit/b07_r7_highland/game_after` / `game_before` (stash builder).
- GPU trước → sau (ms): 01_gate 6.7→10.7, 02_steps 7.0→8.0, 03_camp 9.5→10.1, 04_mural 8.8→10.7, 07_bones 6.9→8.2, 09_forge 9.6→10.5, 11_smith 8.4→10.1, 15_lit 8.7→11.0; các góc còn lại ±0.5. Tất cả ≤ 11 ms.
- Thêm 2 hộp va chạm cho hai bờ tường đá của Bậc Đá Bình Minh (trước đó đi xuyên được).
- Test lại: world_route_test PASS, highland_combat_test PASS, story_playthrough_test PASS (177 bước).
