# Codex wave 18a: R4 Đỉnh Tinh Tú: combat content (enemies, elites, boss, loot, Bộ Đá Sao, Gió Lạnh)

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, or delete or overwrite files you did not create.
  - Claude edits this repo at the same time.
  - Diffs you did not make are not yours: leave them alone, even if they look unrelated or break your `git status` view.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `prototype/rpg/enemy_db.gd`, `tools/bake_item_icons.gd`. **SPACES:** everything else, including new files. Never mix.
- Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave18a/`.
- Do NOT edit:
  - `prototype/world/regions/r4_layout.gd`;
  - `world/regions/r4_peak/*`;
  - `tools/world/*`;
  - `tools/model_forge.gd`;
  - `assets/custom/*`.
  Claude owns those files.
- In `prototype/world/regions/r4_peak_builder.gd` you may only *add* code (e.g. an elite/boss arena hook). Do not change existing functions.

## Where things are
- **Region R4** (already built by Claude and wired into the game):
  - layout `prototype/world/regions/r4_layout.gd`: `ID = "r4_peak"`, `BOUNDS`, `height(Vector2)`, `path_distance`, `SNOW_LINE = 27.0`, `PLATEAU`, `SUMMIT`;
  - builder `r4_peak_builder.gd`: `streamer`, `chests`, `warm_points`, `is_warm(at)`, `WARM_RADIUS`;
  - in `prototype/prototype_main.gd`: `PEAK`, `r4_root`, `r4_map`, `_claim_peak_chest`;
  - POIs in `data/world/regions.json` region `r4_peak`: `peak_gate`, `peak_guardpost`, `peak_pass`, `peak_ruins`, `peak_observatory`, `peak_boss` (summit arena center, flat r≈12 m), `peak_shrine_1/2`, `peak_chest_01..08`;
  - level range 42–56, elements metal + light.
- **How R3 does it (copy the pattern):**
  - archetypes `data/enemies/archetypes.json` (`swamp_*`, boss `swamp_root_mother`), skills `data/enemies/skills.json`;
  - spawn zones `swamp_spawn_1..4` in `regions.json`;
  - `prototype_main.gd`: `_build_enemies` region list `[FOREST, COAST, SWAMP]` (~line 560), `_spawn_at` (~575), `_overworld_spawn_eligible` (~593), `_roll_regional_loot` (~1390), realm token (~1409);
  - weapon loot: `prototype/rpg/weapon_loot.gd`, `data/weapons/loot.json` (`r3` profile with `set_id`).
- Sets: `prototype/rpg/set_db.gd` (`DATA`, `counts`, `roll_loot`), bonuses in `character_stats.gd` `derived()`.
- Food buffs and flags: `prototype_player.gd` `food_buffs`, `has_buff_flag("warmth")`, `_damage_bonus`.
- Models available:
  - KayKit skeletons: `assets/kaykit/skeletons*`, including `Skeleton_Golem.glb` in `skeletons_extra`;
  - KayKit adventurers (Knight, …) with texture variants;
  - `assets/quaternius/bestiary` Imp, Puglin;
  - existing `aether_mote` / `stone_sentinel` archetypes.
  - Retint with the existing tint/scale fields; look at how archetypes set model and tint.

## A. Enemies (archetypes, Western fantasy names)
| id | name | role | element | look |
|---|---|---|---|---|
| `peak_golem` | Golem Đá Núi | slow tank, ground slam | metal | Skeleton_Golem retinted grey-blue stone |
| `peak_warden` | Hộ Vệ Tàn Tích | shield + spear knight | metal | Knight (silver) |
| `peak_wisp` | Tinh Linh Ánh Sao | ranged light bolts, floats | light | aether_mote style, gold-white |
| `peak_hunter` | Kẻ Săn Sao | fast melee, dash | light | Rogue variant, dark-blue cloak |

- Elite `peak_bronze_guard` "Hộ Vệ Đồng": rank `elite`, wanders around `peak_ruins`. Heavy armor: takes −50% damage until broken by an elemental reaction (reuse the reaction pipeline: break armor on any reaction for 6 s).
- Boss `peak_star_keeper` "Người Giữ Sao" at `peak_boss`, level 56. Use the R3 boss flow as reference.
  - Phase 1: light orb volleys + melee sweep.
  - Phase 2 (≤50% HP): "Mưa Sao Băng". Telegraphed circles (≥1.0 s warning) rain on the arena, plus 2 `peak_wisp` adds.
  - Drop: Bộ Đá Sao piece (~35%), `aether_shard`, gold, and the chapter token used for R3 bosses (realm token).

## B. Spawns (`regions.json`, region `r4_peak`)
- 5 camps (`peak_spawn_1..5`, `max_alive` 3, `local_spawn` true, levels 43/46/49/52/54).
  - Candidate positions (x, z): (20, −208), (−12, −244), (−52, −262), (22, −266), (−30, −290).
  - Verify each with `R4Layout.height`: the slope over 2 m must be < 0.6 and the point must be ≥ 6 m from the path (`path_distance`). Nudge within 8 m if needed.
- 1 elite zone near `peak_ruins`.
- Boss camp at `peak_boss`.
- Wire `PEAK` into the region lists in `prototype_main.gd` the same way as `SWAMP`:
  - spawn height `R4Layout.height`;
  - eligible only when `current == r4_map`;
  - streamer `r4_root.streamer`;
  - regional loot region `r4_peak`.

## C. Loot + Bộ Đá Sao (set `starstone`, region r4)
- In `data/weapons/loot.json` add an `r4` profile (tier above r3, `set_id: "starstone"`).
- `SetDB` set `starstone` "Bộ Đá Sao":
  - 2 pieces: +15% sát thương chí mạng;
  - 4 pieces: +15% sát thương kỹ năng và −10% mana tiêu hao kỹ năng.
  - Follow the existing derived pipeline. If crit damage or mana cost has no pipeline, use the closest existing stat and say so in the result.
- Items in `item_db.gd`, SSR/UR, same row format as `grove_*`:
  - `star_armor` "Giáp Đá Sao";
  - `star_amulet` "Bùa Đá Sao";
  - `star_charm` "Ấn Đá Sao";
  - `star_ring` "Nhẫn Đá Sao".
  - Model paths `res://assets/custom/items/star_armor.glb` etc. Claude is creating these models now; if a file is missing when you test, keep the path anyway.
- Run `tools/bake_item_icons.gd` (windowed) for the 4 items if you can. Otherwise say so.

## D. Gió Lạnh (cold mechanic, R4 only)
- When the player is in `r4_peak` and `global_position.y > R4Layout.SNOW_LINE - 3.0`:
  - not near a fire (`r4_root.is_warm(pos)` false);
  - not under a `warmth` buff (`player.has_buff_flag("warmth")` false);
  → gain 1 stack of **Lạnh** every 6 s, max 5.
- Each stack: −6% move speed and −5% damage dealt.
- Being near a fire removes 1 stack per second. Drinking `potion_warmth` clears all stacks and blocks new ones while the buff lasts.
- HUD: a small status chip near the HP bar, "❄ Lạnh x3" (reuse an existing status/buff display if there is one). Show a toast the first time: "Gió lạnh trên núi · Đứng gần lửa trại hoặc uống Thuốc Giữ Ấm".
- Stacks are not saved. Reset them on leaving R4.

## UI terms
Western fantasy. No wuxia words.

## Tests (headless, exit 0)
- New `tools/peak_combat_test.gd`:
  - the 5 spawn zones load and their spawn heights match `R4Layout.height` ±0.5;
  - the archetypes exist;
  - the boss phase 2 triggers at 50%;
  - the elite armor breaks on a reaction;
  - starstone 2/4 bonuses apply;
  - r4 loot can drop a starstone item;
  - cold stacks grow above the snow line, are blocked by `potion_warmth`, and melt near a warm point.
- Re-run:
  - `prototype_smoke`, `quest_chain_test`, `equipment_set_test`, `treasure_loot_test`;
  - `fishing_test`, `alchemy_test`, `aether_crystal_test`;
  - any existing enemy/boss tests you touch (`rg -l "swamp_root_mother" tools`).
