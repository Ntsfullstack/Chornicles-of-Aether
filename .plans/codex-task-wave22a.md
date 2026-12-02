# Codex wave 22a: R7 Cao Nguyên Rồng Ngủ: finish the region and add combat content

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash` or `git clean`, and never delete or overwrite files you did not create.
  - Claude reviews this repo at the same time.
  - Diffs you did not make are not yours: leave them alone.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `prototype/rpg/enemy_db.gd`, `prototype/rpg/weapon_loot.gd`, `tools/bake_item_icons.gd`.
- **SPACES:** everything else, including new files.
- Typed GDScript, no `:=` with Variant. A ternary that returns an untyped array literal cannot be assigned to `Array[String]`; use an `if` instead.
- `const` arrays cannot contain `PackedVector2Array(...)`.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave22a/`.
- Do NOT edit: `tools/model_forge.gd`, `assets/custom/*`, the other regions' layout files (`r1`–`r6_layout.gd`).
- Western fantasy wording, no wuxia terms.

## Part A: finish the R7 region (Claude started it; it does NOT compile yet)
**What already exists (uncommitted, written by Claude; read it before changing):**
- `prototype/world/regions/r7_layout.gd`:
  - `ID "r7_highland"`, `BOUNDS Rect2(440, -340, 180, 180)`, `BASE 60`;
  - a plateau with a ridge rim, cliffs to the void (collision is raised into walls), and a caldera at `CALDERA (552, -290)` with an arena of radius 14 and a gap toward `CALDERA_GAP`;
  - functions `height`, `collision_height`, `walkable`, `in_arena`, `path_distance`.
- `tools/world/gen_r7_chunks.gd` (already baked to `world/regions/r7_highland/chunks/`), `world/shared/highland_ground.gdshader`, `world/regions/r7_highland/region.tscn`.
- `prototype/world/regions/r7_highland_builder.gd` (extends the R6 builder to reuse its helpers) builds:
  - the dawn gate (back to R6);
  - the keeper camp with a mural;
  - the stone forest, dragon bones and dwarf forge;
  - 3 rune stones: `set_rune_lit`, `next_rune`, `all_runes_lit`, `RUNE_ORDER` stone→wind→fire;
  - the caldera seal and a sleeping dragon prop (`set_dragon_sleeping`);
  - scatter, shrines, 8 chests, and NPCs `highland_keeper` "Người Giữ Lửa Brann" and `highland_smith` "Thợ Rèn Durgan".
- `data/world/regions.json` region `r7_highland`:
  - POIs `highland_*`, including 7 spawn zones with EMPTY `enemy_table`;
  - R6 POI `temple_dawn_gate` (-90, 153).
- **Wiring already added:**
  - `prototype_main.gd`: const `HIGHLAND`, `r7_root`, `r7_map`, build, stream/visibility, `_current_map_area`, `_overworld_waypoint`, save/load, respawn, mood `in_highland`, and `_take_star_gate("to_highland" / "highland_to_temple")`;
  - functions at the end of the file: `_highland_unlocked` (`ch6_epilogue` ACTIVE+), `_use_highland_shrine`, `_talk_highland_npc`, `_claim_highland_chest`, `_read_highland_mural`, `_touch_highland_rune` (`solve "highland_runes"`);
  - `prototype_player.gd`: `highland_bounds`; `map_area.gd`; `tools/world/gen_region_map_bases.gd`.

**Your tasks:**
1. **R6 dawn gate.** `_sync_star_gate()` calls `r6_root.set_dawn_gate_open(open)`, which does not exist yet. In `r6_temple_builder.gd`:
   - add `_build_east_gate(host, capture)`, called from `build()`. Name it exactly this: R7 overrides `_build_dawn_gate`.
   - Copy the star gate style from `_build_gate`, tinted dawn orange `#FFB45E`, at POI `temple_dawn_gate`.
   - Add a board "Cổng Bình Minh · tới Cao Nguyên Rồng Ngủ" with action `_take_star_gate("to_highland")`.
   - Add `set_dawn_gate_open(open)`: when closed, the ring is dim grey and there is no veil or light.
2. **Make everything parse and run.**
   - Run `--import`, then `prototype_smoke`.
   - Fix any errors in the new R7 files: the builder inherits from the R6 builder, so watch for name clashes and the parent `const Layout` usage.
   - Check the Resident `configure()` signature in `KayKitCharacter`, and that `Barbarian_Large.glb` and the textures load.
3. **Map base.** Run `tools/world/gen_region_map_bases.gd` so it writes `assets/ui/map/r7_highland_map_base.png`. Commit only the generated PNG and its import; this exception to the `assets/*` rule covers just that file.
4. **Sleeping dragon prop.** Check the scale and orientation of the `SleepingDragon` node, and that it sits inside the arena. `Dragon.fbx` has tiny mesh AABBs; measure the posed size and aim for a body about 6–8 m long. Fix the scale if needed.
5. **New test `tools/highland_region_test.gd`** (headless, exit 0):
   - All non-spawn POIs are walkable, at height ±0.6 of `R7Layout.height`.
   - The path gate→camp→bones→caldera is walkable, sampled every 2 m.
   - The arena centre is walkable and the caldera rim is higher than the arena by ≥5 m (outside the gap).
   - **Rune order:** wrong order resets the runes; stone→wind→fire records `solve highland_runes` and opens the seal (`seal_exit_for` returns INF after).
   - **Dawn gate:** closed before `ch6_epilogue` and open after. `_take_star_gate("to_highland")` puts the player on walkable R7 ground; the reverse puts them on R6 ground.
   - Save/load keeps the runes and chests, and a position in R7 is restored.

## Part B: R7 combat (copy the R6 wave 21a pattern exactly)
Follow how `temple_*` was done:
- archetypes in `data/enemies/archetypes.json`, `assets/characters/monsters/*.tscn`, `data/enemies/skills.json`;
- in `prototype_main.gd`: the region lists `[FOREST, …, SANCTUARY]` used by `_build_enemies` / `_spawn_at` / `_overworld_spawn_eligible` / `_sync_overworld_spawns` streamer match / reserved slots, the boss minion cleanup, `_enemy_loot_position`, `_roll_regional_loot`, `record_boss_defeat`;
- spawn height `R7Layout.height(xz) + 0.22`; eligible only when `_current_map_area() == r7_map`; streamer `r7_root.streamer`; loot region `r7_highland`.

**Theme:** a volcanic highland, dwarf ruins, dragon cult. Elements: fire and earth. Levels 85–100.

| id | name | role | look |
|---|---|---|---|
| `highland_drake` | Rồng Non Hỏa Ngục | fast melee + short fire breath cone (telegraph ≥0.8 s) | `Dragon.fbx` small (~1/3 boss size), red-orange tint |
| `highland_golem` | Người Đá Dung Nham | slow tank, ground slam AoE with circle telegraph | `Skeleton_Golem` retinted basalt + ember |
| `highland_cultist` | Tín Đồ Rồng | caster, fireballs, keeps distance | KayKit Mage, deep red / black |
| `highland_wyvern_rider` | Kỵ Sĩ Đá | shield knight, charge | KayKit Knight, bronze / dark |

- **Camp tables** (fill `enemy_table` in regions.json; only those fields):
  - `highland_spawn_1` (stone forest): golem, cultist, wyvern_rider;
  - `highland_spawn_2` (bones): drake, cultist, golem;
  - `highland_spawn_3` (forge): golem, wyvern_rider, cultist;
  - `highland_spawn_4` (forge): drake, golem, wyvern_rider;
  - `highland_spawn_5` (wind ridge): drake, cultist, wyvern_rider.
- **Elite** `highland_flame_warden` "Hộ Vệ Lửa Cổ":
  - a big armored knight (Knight `model_scale` ~1.5, dark bronze);
  - spawns at `highland_elite`;
  - every 10 s plants a burning ground zone (circle telegraph, 3 damage ticks);
  - takes −40% damage from fire.
- **Boss** `highland_ancient_dragon` "Rồng Cổ Ignaros", level 100, in the caldera arena:
  - **Phase 1:** a fire breath cone sweep (long rectangle/cone telegraph ≥1.0 s), and a tail swipe (half circle behind it).
  - **Phase 2 (≤60%):** it takes off. Use the `Dragon_Flying` anim and hover +3 m; it can still be hit. It rains meteors: 4–6 circle telegraphs (1.2 s) around the player, and summons 2 `highland_drake`.
  - **Phase 3 (≤25%):** it lands, enrages (+25% attack speed, glowing tint) and gets a big "Hơi Thở Diệt Vong" circle telegraph (1.6 s) on the player.
  - Model: `Dragon.fbx`, large (~3× player height), with an ember tint. Anims: `Dragon_Attack`, `Dragon_Attack2`, `Dragon_Flying`, `Dragon_Hit`, `Dragon_Death`.
  - **Spawning:** only when `r7_root.all_runes_lit()` AND (quest `ch7_boss` does not exist, OR it is ACTIVE/COMPLETED/REWARDED). Write `_dragon_unlocked()`.
  - The sleeping dragon prop (`r7_root.set_dragon_sleeping(bool)`) must be visible only while no live boss enemy from `highland_boss_spawn` exists. Hide it when the boss spawns, and show it again if the boss despawns while alive.
  - **Drop:** a Bộ Vảy Rồng piece (~40%), `aether_shard` ×3, gold, the realm token, fragments.
- `_claim_highland_chest` already uses `_drop_chest_fragments(id, at, HIGHLAND)`; make sure the `r7_highland` fragments exist.

**Loot, set and signature weapon:**
- `data/weapons/loot.json`: profile `r7`, a tier above `r6`, `set_id: "dragonscale"`.
- **SetDB `dragonscale` "Bộ Vảy Rồng":**
  - 2 pieces: +15% fire damage and +10% defense (or the closest existing stats);
  - 4 pieces: +15% max HP and +12% all damage (or closest; say which in the result).
- **Items** (rarity UR, same row format as `eclipse_*`):
  - `dragonscale_armor` "Giáp Vảy Rồng";
  - `dragonscale_amulet` "Bùa Vảy Rồng";
  - `dragonscale_charm` "Ấn Vảy Rồng";
  - `dragonscale_ring` "Nhẫn Vảy Rồng".
  - Model paths `res://assets/custom/items/dragonscale_<slot>.glb`. Claude makes the models; keep the paths. Missing models must not crash anything.
- **Signature weapon** (same as `eclipse_wand`: `"signature": true`, `"keep_material": true`):
  - `ignaros_greatsword` "Đại Kiếm Ignaros";
  - a two-handed sword class (look at the existing classes in recipes.json), element `fire`, material `obsidian`, attack ~24;
  - pick an existing greatsword model.
- **Fragments:** add the 4 dragonscale pieces and `ignaros_greatsword_ur` to `data/items/fragments.json` with region `r7_highland`. The sword's `boss` is `highland_ancient_dragon`.

## Tests (headless, exit 0)
- New `tools/highland_region_test.gd` (Part A).
- New `tools/highland_combat_test.gd`, modelled on `temple_combat_test.gd`:
  - every zone has a table, and every archetype exists and loads;
  - spawn heights equal `R7Layout.height` ±0.5;
  - the boss is not eligible before the runes are lit and is eligible after;
  - phase 2 triggers at 60% and phase 3 at 25%;
  - the elite's fire reduction works;
  - the dragonscale 2/4 bonuses apply;
  - r7 loot can drop a dragonscale item;
  - `FragmentDB.pick("r7_highland")` is non-empty;
  - the sleeping dragon is hidden while the boss is alive.
- Re-run:
  - `prototype_smoke`, `temple_combat_test`, `chapter6_test`, `chapter5_test`;
  - `fragment_test`, `equipment_set_test`, `weapon_forge_test`, `treasure_loot_test`, `awakening_test`.
