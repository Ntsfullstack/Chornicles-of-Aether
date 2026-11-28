# Codex task — Đợt 8: mở vùng R2 "Bờ Biển Hải Đăng" dùng TOÀN BỘ KayKit Medieval Hexagon EXTRA

Người dùng: "Bộ công trình Hexagon EXTRA cần áp dụng toàn bộ nên hãy mở map thêm". Plan gốc: `docs/PLAN_WORLD_MAP.md` mục 2 (R2 chương 2 "Hải Đăng Tắt Lửa", 160×120 m, Thủy/Kim), quest `ch2_opening` đã có trong `data/quests.json`.
Repo git `main`, KHÔNG commit. Đọc mục cuối `docs/HANDOFF.md`. Tái dùng pipeline R1 (đợt 3–4): `tools/world/gen_r1_maps.gd`, `bake_terrain.gd`, `scatter.gd`, `WorldStreamer`, `region_report`, shader đất `world/shared/ground.gdshader` (đã thống nhất màu với làng), nước `water.gdshader`, `MapArea` + `render_world_map.gd`, `_piece_multimesh` (gộp MultiMesh), `SkillVFX._ground_at`.

## Asset (Claude đã chép + import, CC0) — `assets/kaykit/hexagon_extra/`
- 9 nhà mới × 4 màu: townhall, shrine, stables, watchtower, workshop, tent, docks, shipyard, tower_cannon; + nhà cũ × 4 màu: castle, barracks, archeryrange, blacksmith, church, home_A/B, lumbermill, market, mine, tavern, tower_A/B/base, tower_catapult, watermill, well, windmill.
- Đồ vật: boat, boatrack, anchor, ship (+4 màu), cart, cart_merchant, wheelbarrow, catapult, cannon, cannonball_pallet, haybale, trough(_long), sack, barrel, crate_*, pallet, ladder, bucket_*, weaponrack, target, flag_* (4 màu), tent, resource_lumber/stone, horse_A–G, horse_saddle.
- Cảnh vật: mountain_A/B/C(_grass/_trees), hill_single_*, hills_*, trees_*_medium/large/cut, tree_single_*, rock_single_*, waterlily, waterplant, cloud_small/big.
- `tiles/`: hex_* (coast, river, road, grass, water…) — dạng ô lục giác.
- `unit_*` (quân cờ lính nhỏ) — dùng làm tượng/đồ trang trí (bàn cờ chiến thuật trong doanh trại, tượng nhỏ) hoặc bỏ nếu không hợp.
⚠ Model Hexagon nhỏ (ô lục giác): đo AABB, scale khớp nhân vật KayKit (~2.2 m) và nhà làng hiện có.

## Màu cờ = phe (dùng hết 4 màu)
- **Xanh dương** — Làng chài Hải Đăng (đồng minh): docks, shipyard, market, tavern, homes, well, windmill/watermill, church/shrine, boats + ships neo ở bến.
- **Vàng** — Đồn Hải Quân / tiền đồn quân sự: castle (nhỏ) hoặc barracks + archeryrange + watchtower + tower_cannon + tower_catapult + cannon/catapult + weaponrack/target (NPC lính, điểm lưu, nhiệm vụ phụ huấn luyện).
- **Đỏ** — Pháo Đài Hải Tặc / Sơn Tặc Biển (thù địch): tent, barracks đỏ, tower đỏ, flag_red, cannon, crates, ship đỏ mắc cạn — trại quái tinh anh + boss phụ "Thuyền Trưởng Chết Đuối" (plan mục 3.1, có thể dùng model sẵn có + Skeleton EXTRA).
- **Xanh lá** — Trang trại & xưởng gỗ ven đồi: farm homes, windmill, lumbermill, mine, stables + horses, haybale, cart, wheelbarrow, resource_lumber/stone (nhiệm vụ phụ thu thập).

## Bố cục R2 (160×120 m, phía ĐÔNG làng/R1 — nối với R1 qua đường ven suối hoặc với làng qua cổng đông; dời POI nếu trùng)
- Bờ biển ở rìa đông: bãi cát, mặt biển (water shader, sóng nhẹ, viền bọt), mỏm đá có **Hải Đăng** (dựng từ tower_A/B/base + đèn + VFX, mốc nhìn từ xa — đã có trong backdrop menu), bến tàu + tàu neo.
- Đồi/vách tự nhiên làm ranh giới (dùng mountain/hills của kit làm cảnh xa ngoài ranh giới, LOD/visibility xa).
- Đường mòn nối 4 khu phe + Hải Đăng; mật độ POI ≤ 40 m; 3 waypoint/điểm lưu (shrine), rương 8–12, 3 trại quái (dùng archetype có sẵn: bandit_*, quái biển nếu làm được: bone + rong/xanh, cua đá ghép đá), 1 tinh anh lang thang.
- Ô `tiles/` hex: có thể dùng hex_road/hex_coast làm mảnh mặt đường/bến lát đá (scale lớn, đặt phẳng) nếu hợp, KHÔNG bắt buộc.
- NPC: ≥ 8 NPC R2 (ngư dân, thợ đóng tàu, lính gác vàng, nông dân xanh lá, thương nhân) dùng adventurers_extra + texture alt (giống cách đợt 7 làm cho làng — nếu đợt 7 đã viết hệ NPC phụ/hoạt động/câu nói thì TÁI DÙNG).
- Âm thanh: nhạc vùng mới `coast` trong `data/audio.json` (tạm dùng `town_theme` hoặc `mysterious_ambience` — Claude sẽ tìm nhạc biển CC0 sau); tiếng sóng nếu có file, không thì bỏ.

## Kỹ thuật
- Heightmap/splat/scatter riêng cho R2 (`world/regions/r2_coast/`), chunk 32 m, streamer; gộp MultiMesh nhà/prop lặp; draw call mỗi góc ≤ 150; ≤ 12 quái hoạt động.
- `data/world/regions.json`: vùng `r2_coast` + POI; bản đồ thêm tab R2 (sương khám phá); minimap theo vùng.
- Quest: nối `ch2_opening` (đến Hải Đăng / nói chuyện người gác) và 1–2 nhiệm vụ phụ R2; mở R2 sau khi hạ boss chương 1 (cổng/đường bị chặn bởi barrier + gợi ý trước đó).
- Save: vị trí R2, sương khám phá, rương — tương thích save cũ.
- Tool `tools/_review_coast.gd` (KHÔNG chạy — Claude chạy): 6 góc (cổng vào R2, làng chài + bến, đồn quân sự, pháo đài hải tặc, trang trại, Hải Đăng) + Performance.
- Test: mở rộng `world/region_report` cho R2; `world/coast_stream_test.gd` (đi bộ làng/R1 → R2 → Hải Đăng không kẹt, không rơi xuống biển — biển có bờ chặn/ nước nông đẩy lại).

## Quy tắc (như các đợt trước)
typed, không `:=` Variant, không trộn tab/space, `--import`, không chạy Godot cửa sổ, test có timeout, sao lưu `.plans/backup-before-codex-wave8/`, tiến độ `.plans/codex-progress-wave8.md`, không hỏi lại, thay đổi ngoài phạm vi = Claude → giữ nguyên, KHÔNG ghi đè asset gốc.
Kiểm tra cuối: `prototype_smoke`, `world/coast_stream_test`, `world/world_stream_test`, `world/stream_escape_test`, `world/region_report`, `quest_chain_test`, `world_map_test`, `monster_asset_test`, `audio_test`, `dungeon_flow_test`, `prototype_entry_test`. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 8". Kết quả cuối ghi file -o.

## Thêm (Claude review đợt 7)
- Tối ưu làng: góc quảng trường `_review_village` 189 draw call / 413k tam giác / fps 23 → ≤ 150 calls, ≤ 250k tam giác (gộp MultiMesh nhà/prop lặp, LOD/visibility_range cho NPC/prop xa, tắt bóng đổ prop nhỏ). Sửa góc "04_chuong_ngua" của `_review_village` (camera trong tán cây).
- Nước biển R2: dùng `R1ForestBuilder.toon_water_material(surface, deep)` (shader `world/shared/water_toon.gdshader`, Godot Water của Binbun, CC0) — chỉnh `depth_size`, `edge_foam_depth_size`, sóng lớn hơn cho biển; xem cách chỉnh cho suối nông trong `r1_forest_builder.gd`.
