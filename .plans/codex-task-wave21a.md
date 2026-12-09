# Codex wave 21a: R6 Thánh Điện Nhật Nguyệt: combat content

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
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `prototype/rpg/enemy_db.gd`, `prototype/rpg/weapon_loot.gd`, `tools/bake_item_icons.gd`. **SPACES:** everything else, including new files.
- Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave21a/`.
- Do NOT edit:
  - `prototype/world/regions/r5_*`, `prototype/world/regions/r6_*`;
  - `world/*`, `tools/world/*`, `tools/model_forge.gd`, `assets/custom/*`;
  - `prototype/prototype_player.gd`.
- `data/world/regions.json`: you may ONLY fill `enemy_table` (and move `pos` by ≤3 m if needed) of the 7 R6 spawn zones below.
- `prototype/prototype_main.gd`: Claude already wired R6. Only touch the enemy spawn / loot / boss paths. Keep these functions unchanged: `_take_star_gate`, `_temple_unlocked`, `_use_temple_shrine`, `_talk_temple_npc`, `_claim_temple_chest`, `_light_temple_altar`, `_sync_star_gate`.
- Western fantasy wording, no wuxia terms.

## Where things are
- **Region `r6_temple`** (const `SANCTUARY` in `prototype_main.gd`; `r6_root`, `r6_map`, `R6Layout`):
  - floating sky islands at `R6Layout.BASE` = 70 m, levels 70–85, elements light + dark;
  - outside the islands is void: collision is raised into walls, and `R6Layout.walkable()` is false there;
  - `R6Layout.height(xz)` gives the ground height.
- **Builder** `r6_root`:
  - `both_altars_lit()` is true once both the Sun and Moon altars are lit. This also opens the seal dome over the sanctum arena.
  - `signal altars_changed`.
- **Spawn zones** in `regions.json`, `enemy_table` currently empty:
  - `temple_spawn_1` (−106, 130) lv72, Sun garden;
  - `temple_spawn_2` (−232, 196) lv75, Moon garden;
  - `temple_spawn_3` (−146, 162) lv78, temple plaza;
  - `temple_spawn_4` (−218, 216) lv81, Moon garden;
  - `temple_spawn_5` (−88, 132) lv83, Sun garden;
  - `temple_elite` (−170, 190) lv80, rank elite;
  - `temple_boss_spawn` (−200, 103) lv85, rank boss, inside the sealed sanctum arena (flat, radius ~12).
- **Copy the R5 pattern exactly** (wave 20a):
  - `isles_*` archetypes in `data/enemies/archetypes.json`, `assets/characters/monsters/isles_*.tscn`, `data/enemies/skills.json`;
  - in `prototype_main.gd`: the region lists in `_build_enemies` / `_spawn_at` / `_overworld_spawn_eligible` / streamer match / reserved slots, the boss minion cleanup, `_enemy_loot_position`, `_roll_regional_loot`, and `record_boss_defeat` for the boss;
  - loot profile `r5`, `SetDB` `coral`, fragments, `tools/isles_combat_test.gd`.
- **Models you can use:**
  - KayKit adventurers (Knight, Mage, Rogue…) and skeletons (incl. `Skeleton_Golem`);
  - `assets/quaternius/bestiary` (Imp, Puglin…), `assets/quaternius/monsters_animated`;
  - existing `aether_mote` / `stone_sentinel` / `peak_wisp` archetypes, with retints via the tint/scale fields.

## A. Enemies (theme: a temple of Sun and Moon)
| id | name | role | element | look |
|---|---|---|---|---|
| `temple_sentinel` | Lính Gác Cẩm Thạch | shield knight, slow, block | light | Knight retinted white marble + gold |
| `temple_acolyte` | Tín Đồ Nhật Thực | caster, light/dark bolts, keeps distance | dark | Mage retinted deep purple |
| `temple_moon_wraith` | Hồn Ma Nguyệt Quang | floating ranged, slows | dark | `peak_wisp` / `aether_mote` style, pale silver-blue |
| `temple_sun_gargoyle` | Tượng Gác Mặt Trời | leaping slam with a ground telegraph (≥0.8 s) | light | Skeleton_Golem (or Imp) retinted sandstone gold |

- **Camp tables:**
  - Sun garden (1, 5): sentinel, sun_gargoyle, acolyte;
  - Moon garden (2, 4): moon_wraith, acolyte, sentinel;
  - plaza (3): sentinel, acolyte, moon_wraith.
- **Elite** `temple_eclipse_knight` "Hiệp Sĩ Nhật Thực" (Knight, gold/purple split tint):
  - switches stance every 8 s, with a visible tint change and a short toast;
  - **Sun stance:** takes −50% from every element except dark;
  - **Moon stance:** takes −50% from every element except light.
- **Boss** `temple_twin_gods` "Song Thần Nhật Nguyệt", level 85, inside the sanctum arena:
  - **Phase 1 (Sun):** sweeping light beams (long rectangle telegraphs ≥1.0 s) and sun orbs that explode.
  - **Phase 2 (≤50%, Moon):** the boss changes tint to silver. It casts crescent waves (rectangles) and a big "Nhật Thực" circle telegraph (1.5 s) on the player, and summons 2 `temple_moon_wraith` adds.
  - **Spawning:** only when `r6_root.both_altars_lit()` is true, AND (quest `ch6_boss` does not exist yet, OR it is ACTIVE/COMPLETED/REWARDED). Write a helper `_twin_gods_unlocked()`.
  - **Drop:** a Bộ Nhật Nguyệt piece (~35%), `aether_shard`, gold, the realm token, fragments.
- **Spawning in general:**
  - spawn height `R6Layout.height(xz) + 0.22`;
  - eligible only when `_current_map_area() == r6_map`;
  - streamer `r6_root.streamer`;
  - loot region `r6_temple`.

## B. Loot, set and signature weapon
- `data/weapons/loot.json`: profile `r6`, a tier above `r5`, `set_id: "eclipse"`.
- **SetDB `eclipse` "Bộ Nhật Nguyệt":**
  - 2 pieces: +15% light and dark damage (or the closest existing elemental stat);
  - 4 pieces: +12% skill damage and +10% crit chance (or closest; say which in the result).
- **Items** (rarity UR, same row format as `coral_*`):
  - `eclipse_armor` "Giáp Nhật Nguyệt";
  - `eclipse_amulet` "Bùa Nhật Nguyệt";
  - `eclipse_charm` "Ấn Nhật Nguyệt";
  - `eclipse_ring` "Nhẫn Nhật Nguyệt".
  - Model paths `res://assets/custom/items/eclipse_<slot>.glb`. Claude makes the models; keep the paths.
- **Signature weapon** (follow the `ember_blade` recipe in `data/weapons/recipes.json`: `"signature": true`, `"keep_material": true`):
  - `eclipse_wand` "Đũa Nhật Thực";
  - class `wand_orb`, model `wand_B.gltf`, element `dark`, material `obsidian`, attack ~20.
- **Fragments:** add the 4 eclipse pieces and `eclipse_wand_ur` to `data/items/fragments.json` with region `r6_temple`. The wand's `boss` is `temple_twin_gods`.

## Tests (headless, exit 0)
- New `tools/temple_combat_test.gd`, modelled on `isles_combat_test.gd`:
  - the 7 zones have tables, and every archetype exists and loads;
  - spawn heights equal `R6Layout.height` ±0.5;
  - the boss is not eligible before both altars are lit, and is eligible after (use `r6_root.set_altar_lit("sun"/"moon", true, true)`);
  - phase 2 triggers at 50%;
  - the elite stance reduction works for both stances;
  - eclipse 2/4 bonuses apply;
  - r6 loot can drop an eclipse item;
  - `FragmentDB.pick("r6_temple")` is non-empty, and `eclipse_wand_ur` exists.
- Re-run:
  - `prototype_smoke`, `isles_combat_test`, `chapter5_test`, `fragment_test`;
  - `equipment_set_test`, `weapon_forge_test`, `treasure_loot_test`.
