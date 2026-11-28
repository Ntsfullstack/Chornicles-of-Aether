# Codex task — Đợt 3: T1 hệ thống thế giới + vùng Rừng Lam Vụ (R1) chơi được

Plan gốc: `docs/PLAN_WORLD_MAP.md` (mục 2, 2.1, 8.1–8.8, lộ trình T1 + phần greybox/dựng cảnh của T2). Đọc `docs/HANDOFF.md` (các mục review/sửa của Claude — giữ nguyên, đặc biệt: vệt chém `weapon_trail.gd`/`get_weapon_blade`, `MELEE_TRAIL`, shader `enemy_recolor` nhuộm giữ độ sáng, overlay hành, map làng luôn hiện).
Người dùng phàn nàn: "map world quá nhỏ". Mục tiêu đợt này: đi bộ từ làng sang một khu rừng lớn 160×160 m có địa hình thật, cây cỏ dày, đường mòn, suối, mốc định hướng — chạy mượt.

## Quy tắc bắt buộc (như các đợt trước)
- Godot 4.7.2, GDScript typed, KHÔNG `:=` với Variant. KHÔNG trộn tab/space trong một file (kiểm tra kiểu thụt lề trước khi sửa; file mới 4 space).
- Thêm class_name → `godot --headless --path . --import`.
- KHÔNG chạy Godot có cửa sổ. Test headless có timeout `perl -e 'alarm 300; exec @ARGV' godot --headless ...`. Không chạy: graveyard_test, character_menu_test, shop_forge_save_test, reward_click_test, kaykit_anim_test, hexagon_fit_test.
- Sao lưu file sẽ sửa vào `.plans/backup-before-codex-wave3/`. Tiến độ `.plans/codex-progress-wave3.md`. Không hỏi lại.
- Save cũ phải tải được (vị trí cũ trong làng vẫn hợp lệ).
- Asset: `assets/quaternius/stylized_nature/glTF/*.gltf` (Quaternius Stylized Nature MegaKit, CC0, đã import: cây CommonTree/Pine/TwistedTree/DeadTree, Bush, Fern, Flower, Grass, Mushroom, Plant, Pebble, Rock, RockPath…) + `assets/kaykit/forest` (105 model) + halloween/resources.

## A. Bố cục thế giới
- Làng R0 giữ nguyên ở gốc toạ độ, mở rộng bounds làng lên 70×70 (−35..35).
- **R1 Rừng Lam Vụ 160×160 m nằm phía BẮC làng**: x −80..80, z −35..−195, nối liền với cổng bắc làng bằng đường mòn.
- `DUNGEON_ORIGIN` hiện là (0,0,−160) — TRÙNG R1 → dời hầm ra xa, vd `Vector3(600, 0, 600)` (scene riêng/vùng riêng, vào bằng cổng như hiện tại). Cập nhật `data/world/regions.json`, map area hầm, test.
- R1 gồm (mỗi thứ là POI trong `regions.json`, tên tiếng Việt): **Hố Sao Băng** (mốc lớn phát sáng lam — tinh thể/đá + VFX nhẹ, nhìn thấy từ xa), **Nghĩa Địa Lam Vụ mở rộng** (dời/nhân bản phần nghĩa địa từ làng ra R1 hoặc làm khu nghĩa địa mới lớn hơn ở R1 — nếu dời thì cập nhật quest `ch1_graveyard` qua POI id), **Suối + cầu gỗ**, **Trại Sơn Tặc** (đặt các trại quái trộn vai trò của đợt 2 ở đây), **Cổng Hầm Hải Đăng** dời sang rìa bắc R1 (quest `ch1_gate` trỏ POI mới), 1 **điểm ngắm cảnh** trên đồi. Khoảng cách giữa các POI ≤ 40 m (quy tắc mật độ), đường mòn nối chúng.
- Ranh giới tự nhiên: vách đá/đồi cao + rừng rậm ở mép R1, không tường vô hình lộ liễu (có collision ẩn phía sau vách là được).

## B. Hệ thống nền (thư mục theo plan 8.1: `world/` cho scene/asset vùng, `prototype/world/` cho script)
1. **Heightmap + splat cho R1**: tool `tools/world/gen_r1_maps.gd` (headless) sinh `world/regions/r1_forest/heightmap.png` (1 px = 0.5 m) và `splat.png` (R=cỏ, G=đất/đường mòn, B=đá, A=cát bờ suối) bằng noise + vẽ chủ đích: đồi thoải giữa, vách cao ở mép, lòng suối thấp chạy chéo, nền phẳng ở POI, đường mòn phẳng từ cổng làng tới từng POI. Độ cao mép nối mượt với mặt phẳng làng (y=0 ở biên z=−35).
2. **Bake terrain theo chunk 32×32 m**: `@tool`/headless `tools/world/bake_terrain.gd` sinh mesh low-poly mỗi chunk (`world/regions/r1_forest/chunks/chunk_x_z.res`) + `HeightMapShape3D` collision. Shader mặt đất toon `world/shared/ground.gdshader` đọc splat, màu phẳng chuyển mềm, hợp style KayKit (tham khảo màu cỏ/đất của làng hiện tại để liền mạch).
3. **Nước**: `world/shared/water.gdshader` toon (viền bọt mép, sóng nhẹ, depth-tested) cho suối.
4. **Scatter**: tool `tools/world/scatter.gd` rải Poisson-disk theo density map/splat, tránh đường mòn, POI, lòng suối; lưu kết quả theo chunk. Runtime dùng `MultiMeshInstance3D` theo chunk × loài (cây lớn có collision trụ đơn giản; cỏ/hoa không collision). `visibility_range_end` + fade cho cỏ/hoa (~35 m), bụi (~60 m); cây lớn luôn hiện trong bán kính nạp. Mật độ: rừng rậm ở mép, thưa ở đường mòn và quanh POI. Áp toon shader/outline như vật thể khác (`KayKitCharacter.apply_toon` hoặc tương đương) để đồng bộ style.
5. **WorldStreamer** (`prototype/world/world_streamer.gd`, class_name WorldStreamer): nạp chunk trong bán kính 2 quanh người chơi, giải phóng ngoài bán kính 3, dùng `ResourceLoader.load_threaded_request`; spawn zone quái chỉ hoạt động khi chunk của nó được nạp; giới hạn 12 quái hoạt động vẫn giữ.
6. **Người chơi/camera**: bỏ kẹp `move_bounds` hình chữ nhật cho thế giới mở — đứng trên terrain bằng collision (snap mặt đất), ranh giới bằng vách/collision. Trong hầm vẫn dùng bounds như cũ. Camera không xuyên đồi (nếu cần nâng nhẹ khi bị che).
7. **Sương Lam Vụ**: fog/ánh sáng R1 hơi lam, mép xa mờ để che chunk chưa nạp.
8. **Bản đồ**: `MapArea` thêm vùng R1 (bounds, ảnh `assets/ui/map/r1_forest_map_base.png`); tool `tools/render_world_map.gd` chụp cả R1 (KHÔNG chạy — Claude chạy). Bản đồ lớn có tab/chuyển vùng Làng ↔ Rừng Lam Vụ ↔ Hầm; R1 dùng sương khám phá (làng vẫn luôn hiện). Minimap theo vùng đang đứng. Marker POI R1 từ `regions.json`.
9. **Hiệu năng**: tool `tools/_review_world.gd` (KHÔNG chạy — Claude chạy có cửa sổ): đặt camera 6 góc (cổng làng nhìn ra rừng, đường mòn, Hố Sao Băng, suối+cầu, trại sơn tặc, điểm ngắm cảnh), chụp ảnh vào thư mục đối số, và in `Performance` (FPS, draw calls `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, primitives, object count, memory) ở mỗi góc. Ngân sách plan 8.8: ≤150 draw calls, ≤250k tam giác.

## C. Test (headless)
- `tools/world_stream_test.gd`: chunk nạp/giải phóng đúng bán kính khi người chơi di chuyển; người chơi đi bộ từ làng → Hố Sao Băng → trại → cổng hầm theo đường mòn không rơi khỏi terrain (raycast/collision), không kẹt; spawn zone chỉ hoạt động khi chunk nạp; số quái hoạt động ≤ 12.
- `tools/region_report.gd` (plan 8.2): mọi POI nằm trên đất đi được, khoảng trống giữa POI ≤ 40 m, mọi quest target tồn tại → in báo cáo, exit 1 nếu vi phạm.
- Cập nhật test liên quan tới vị trí (quest, dungeon flow, world map) theo bố cục mới.

## Kiểm tra cuối (báo exit code từng test, không SCRIPT ERROR/Parse Error)
`prototype_smoke`, `world_stream_test`, `region_report`, `quest_chain_test`, `dungeon_flow_test`, `boss_phase_test`, `world_map_test`, `element_test`, `enemy_archetype_test`, `enemy_skill_test`, `enemy_spread_test`, `combat_balance_test`, `class_runtime_skill_test`, `skill_vfx_test`, `profile_runtime_test`, `character_profile_test`, `prototype_entry_test`.
Cập nhật `docs/HANDOFF.md` mục "Codex đợt 3 — T1 + R1". Kết quả cuối (tiếng Việt, ngắn) ghi vào file -o.
