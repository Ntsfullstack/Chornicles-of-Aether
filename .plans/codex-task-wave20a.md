# Codex wave 20a: R5 Quần Đảo Hải Tặc: combat content

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, or delete or overwrite files you did not create.
  - Claude edits this repo at the same time.
  - Diffs you did not make are not yours: leave them alone.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `prototype/rpg/enemy_db.gd`, `tools/bake_item_icons.gd`. **SPACES:** everything else, including new files. Never mix.
- Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave20a/`.
- Do NOT edit:
  - `prototype/world/regions/r5_*`, `world/*`, `tools/world/*`;
  - `tools/model_forge.gd`, `assets/custom/*`;
  - `prototype/prototype_player.gd`.
- `data/world/regions.json`: you may ONLY fill `enemy_table` (and change `pos` by ≤3 m if needed) of the 7 R5 spawn zones listed below. Nothing else.
- `prototype/prototype_main.gd`: Claude has already wired R5 (map, ferry, shrines, chests, save). Only touch the enemy spawn / loot / boss code paths listed below, and keep Claude's R5 functions (`_take_ferry`, `_use_isles_shrine`, `_claim_isles_chest`, `_talk_isles_npc`, `_isles_unlocked`) unchanged.
- Western fantasy wording, no wuxia terms.

## Where things are
- **R5 region** (`r5_isles`, level 56–70, elements water + fire): islands east of the coast, reached by ferry.
  - Layout: `prototype/world/regions/r5_layout.gd`.
    - `height(Vector2)`: deep sea is −4, and sandbars are shallow water around −0.35.
    - `WATER_Y = 0`, `walkable()`, `is_wading()`.
    - Points: `PORT`, `PALM`, `SKULL`, `ATOLL`, `LAGOON` (deep lagoon center), `BOSS_BEACH` (flat sand arena, r≈10).
  - In `prototype_main.gd`: `ISLES`, `r5_root` (has `.streamer`, `.chests`), `r5_map`, `R5Layout`.
- **Spawn zones** (already in `regions.json`, `enemy_table` currently empty):
  - `isles_spawn_1` (300, 82) lv57 and `isles_spawn_2` (314, 68) lv60: Đảo Dừa Gãy (palm isle);
  - `isles_spawn_3` (296, −10) lv63: Pháo Đài Đầu Lâu (fort);
  - `isles_spawn_4` (350, 36) lv66 and `isles_spawn_5` (394, 40) lv69: the atoll ring around Vịnh Xác Tàu;
  - `isles_elite` (306, −4) lv66, rank elite: the fort;
  - `isles_boss_spawn` (372, 30) lv70, rank boss: in the lagoon water, just north of the boss beach.
- **Copy the R4 pattern exactly:**
  - `peak_*` archetypes in `data/enemies/archetypes.json`;
  - `assets/characters/monsters/peak_*.tscn`;
  - in `prototype_main.gd`: `_build_enemies` region list, `_spawn_at`, `_overworld_spawn_eligible`, the streamer match, `_roll_regional_loot`, boss handling (`peak_star_keeper`), and `record_boss_defeat` (add the R5 boss id there);
  - `data/weapons/loot.json` profile `r4`, `SetDB` `starstone`, `FragmentDB` / `data/items/fragments.json`.
- **Pirate models:** `assets/quaternius/pirate/`
  - `Characters_Skeleton.gltf`, `Characters_Skeleton_Headless.gltf`, `Characters_Shark.gltf`, `Characters_Sharky.gltf`, `Characters_Mako.gltf`, `Characters_Captain_Barbarossa.gltf`, `Characters_Tentacle.gltf`, `Enemy_Tentacle.gltf`;
  - weapons: `Weapon_Cutlass`, `Weapon_Pistol`, `Prop_Bomb`.
  - Check how these gltf scenes expose animations (an AnimationPlayer with names like Idle/Run/Sword/Death…) and map them in the monster `.tscn` the same way existing non-KayKit monsters do (`rg -l "quaternius" assets/characters/monsters | head`).
  - Do not use `Characters_Anne` or `Characters_Henry`: they are R5 NPCs.

## A. Enemies (Western pirate fantasy)
| id | name | role | element | model |
|---|---|---|---|---|
| `isles_deckhand` | Thủy Thủ Xương | melee cutlass | water | Characters_Skeleton |
| `isles_bomber` | Lính Ném Bom Không Đầu | ranged, lobs bombs with a ground telegraph circle (≥0.8 s), fire | fire | Characters_Skeleton_Headless |
| `isles_sharkman` | Ngư Nhân Cá Mập | tank brute, charge | water | Characters_Shark (or Sharky) |
| `isles_gunner` | Xạ Thủ Hải Tặc | ranged pistol shots | fire | Characters_Mako |
| `isles_tentacle` | Xúc Tu Vịnh | stationary (no movement) slam in an arc, only near water | water | Enemy_Tentacle |

- **Camp tables:**
  - spawn 1–2: deckhand, gunner, sharkman;
  - spawn 3: deckhand, bomber, gunner;
  - spawn 4–5: sharkman, tentacle, bomber.
- **Elite** `isles_ironbeard` "Thuyền Phó Râu Sắt" (Captain_Barbarossa model, rank elite) at `isles_elite`.
  - Cutlass combo plus "Pháo Yểm Trợ": every 10 s, 3 cannon-shot circles (1.0 s telegraph) land around the player.
  - Takes −40% damage while not burning; any fire hit or fire reaction makes him burn and removes the reduction for 5 s. Reuse the R4 bronze-guard armor approach.
- **Boss** `isles_kraken` "Bạch Tuộc Vực Sâu" (Characters_Tentacle scaled up ~3×, or Enemy_Tentacle cluster), level 70, at `isles_boss_spawn`.
  - It is **immobile** at the water surface: spawn y = max(`R5Layout.height`, `WATER_Y` − 0.2), no navigation. The player fights it from `BOSS_BEACH`.
  - **Phase 1:** tentacle slams on the beach (rectangular or circle telegraphs ≥1.0 s) and an ink spit projectile.
  - **Phase 2 (≤50%):** 2–3 `isles_tentacle` adds emerge on the beach edge, plus a "Sóng Thần" wave telegraph (a long rectangle across the beach, 1.2 s, the player must dodge sideways).
  - **Drop:** a Bộ San Hô Đỏ piece (~35%), `aether_shard`, gold, the realm token (same as the R3/R4 bosses), and fragments via the existing boss path.
- **Spawning:**
  - spawn height `maxf(R5Layout.height(xz), R5Layout.WATER_Y - 0.4) + 0.22`;
  - eligible only when `_current_map_area() == r5_map` (same as PEAK);
  - streamer `r5_root.streamer`;
  - loot region `r5_isles`.
- **Boss gating:** `isles_kraken` spawns only when quest `ch5_kraken` exists and is ACTIVE/COMPLETED/REWARDED, OR when there is no `ch5_kraken` quest in `quests.json` yet (quests come in a later wave). Write a helper `_kraken_unlocked()`.

## B. Loot and set Bộ San Hô Đỏ (set id `coral`)
- `data/weapons/loot.json`: profile `r5`, a tier above `r4`, `set_id: "coral"`.
- `SetDB` `coral` "Bộ San Hô Đỏ":
  - 2 pieces: +15% fire damage (or the closest existing elemental-damage stat);
  - 4 pieces: +10% damage while standing in water / wading. If that's not feasible, use +12% damage to burning enemies, or the closest existing pipeline. Say which in the result.
- Items in `item_db.gd`, same row format as `star_*`, rarity SSR/UR:
  - `coral_armor` "Giáp San Hô Đỏ";
  - `coral_amulet` "Bùa San Hô Đỏ";
  - `coral_charm` "Ấn San Hô Đỏ";
  - `coral_ring` "Nhẫn San Hô Đỏ".
  - Model paths `res://assets/custom/items/coral_<slot>.glb`. Claude makes these models; keep the paths even if the files are missing during your run.
- **Fragments:** add the 4 coral pieces plus one R5 UR weapon (pick an existing UR weapon id not used yet, or `cutlass`-like if one exists) to `fragments.json` with region `r5_isles`. `FragmentDB.pick("r5_isles")` must work.
- R5 chests (`_claim_isles_chest`) already call `_drop_chest_fragments(..., ISLES)`. Make sure that works.

## Tests (headless, exit 0)
- New `tools/isles_combat_test.gd`:
  - the 7 zones have non-empty tables, and every archetype exists and loads its scene;
  - spawn heights equal `max(height, -0.4)` ±0.5;
  - the boss is immobile and phase 2 triggers at 50%;
  - the elite's damage reduction is removed by fire;
  - coral 2/4 bonuses apply;
  - r5 loot can drop a coral item;
  - `FragmentDB.pick("r5_isles")` is non-empty.
- Re-run:
  - `prototype_smoke`, `quest_chain_test`, `chapter4_test`, `peak_combat_test`;
  - `fragment_test`, `equipment_set_test`, `treasure_loot_test`.
