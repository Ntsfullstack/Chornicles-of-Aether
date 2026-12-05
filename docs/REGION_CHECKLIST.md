# Checklist thêm vùng mới (mẫu: R7 r7_highland, commit 06e3015)

Dòng số theo HEAD lúc soát (09fb0c8) — có thể lệch vài dòng.

## Dữ liệu
- data/world/regions.json: id, name, bounds [x,z,w,h] (= BOUNDS layout), origin, chunk_size 32, level_range, elements, trail, routes; POI: landmark (rương = landmark `<id>_chest_01..08`), shrine, npc, camp, dungeon_gate, spawn_zone (max_alive == enemy_table.size(), level, radius, rank elite/boss, local_spawn, camp). Không có mood/music trong JSON.
- data/enemies/archetypes.json (name, family, role, element, base_hp/attack/exp, move_speed, scale, skills, ai, asset, weapon_kind, level, region, rank, phase_two/three_skills) + skills.json (telegraph fan/line/target, cooldown, windup, range, damage_mult, radius, element, projectile, strikes, zone…).
- data/weapons/loot.json (khóa vùng), recipes.json (vũ khí đặc trưng), item_db.gd set, set_db.gd, character_stats.gd set bonus, fragments.json, bounties.json, dungeons.json, mystic_caches.json (+ mystic_caches.gd REGION_LEVEL), aether_crystals.json (tiền tố id = 2 ký tự đầu id vùng — phải duy nhất), race_folk.json, quests.json + chapters, achievements.json, level_curve.json, i18n 6 ngôn ngữ.

## Code
- prototype/world/regions/rX_layout.gd: ID, DIR, BOUNDS, CHUNK_SIZE, TERRAIN_LAYER=8, height(), collision_height(), walkable(), path_distance(), PATHS, chunk_path().
- tools/world/gen_rX_chunks.gd → world/regions/<id>/chunks/chunk_X_Z.res (TerrainChunkResource: mesh màu đỉnh, HeightMapShape3D, NavigationMesh normal.y>0.72) + shader mặt đất world/shared/<id>_ground.gdshader.
- world/regions/<id>/region.tscn (Node3D + builder script). Builder extends r6_temple_builder.gd: build(host,capture), streamer (WorldStreamer.configure), _make_chunk, _terrain_layer, _grounded, scatter (chunked_multimesh), shrines, chests (TreasureChest, id cứng), NPC (Resident, quest_marker), edge walls, npcs[] {node,prompt,action,npc_name,quest_marker,home_yaw}.
- tools/world/gen_region_map_bases.gd (thêm nhánh height + màu) → assets/ui/map/<id>_map_base.png (+ .import); map_area.gd L126 whitelist id.
- world_data.gd (y POI cho vùng trên không).
- prototype_main.gd: const builder/layout/REGION, var rX_root, rX_map; _ready tạo + npcs.append_array + aether_crystals.update_map; _process streamer.update_position + visible; _update_forest_mood (ánh sáng/sương riêng); player bounds; _load_forest_floor; _build_enemies/_spawn_at/_overworld_spawn_eligible/_sync_overworld_spawns (danh sách vùng ~15 chỗ: L196, 695, 718, 760, 831–832, 1733…); boss lists (L819, 876, 1637, 1688); world map areas L1409; _current_map_area; _overworld_waypoint; loot _roll_regional_loot/_drop_regional_gear/_drop_chest_fragments; save/load (map mask, _swamp_claims cho rương); quest target; _restore_overworld_respawn; _use_X_shrine/_talk_X_npc/_claim_X_chest.
- prototype_player.gd (bounds, recovery), prototype_enemy.gd (hành vi đặc biệt boss), monster_kit.gd (.tscn: source, omit, grafts, props, tint, glow, rig, model_scale), skill_vfx.gd ENEMY_FX cho mỗi skill mới, journal_tabs.gd REGION_ORDER/tên vùng, inner_arts_db.gd L29/34, perf_probe REGIONS, _render_bestiary_portraits (ảnh Sổ Tay), tools/_place_crystals.gd/_crystal_reach.gd/_place_mystic_caches.gd, region_combat_model.gd, i18n_coverage_test.gd L124, render_world_overview.py.
- Test: <region>_region_test (POI đi được, đường mòn, cổng, lưu/tải), <region>_combat_test (spawn, quái có scene + anim, boss pha, loot/set).
