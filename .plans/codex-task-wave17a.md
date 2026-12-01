# Codex wave 17a: Chòm Sao board + Tinh Thể Aether collectibles (MVP)

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`. **SPACES:** everything else, including new files. Never mix.
- Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave17a/`.

## Where things are
- Level-up: `character_stats.gd` `add_exp` (~line 316). Realm: `realm_index`, breakthrough code near `breakthrough_item()` (~line 161).
- Stats: `derived()` (~line 467). Affixes are added there too (see `active_affixes`): follow the same pattern.
- Save: `to_dict` / `from_dict` in `character_stats.gd`.
- Character menu tabs: `prototype/ui/character_menu.gd` `TAB_NAMES` (line 7) and `match _tab` (~line 151). The Chiến Kỹ tab is a separate class `prototype/ui/martial_tab.gd` (`MartialTab.create(stats)`): build the new tab the same way, as its own file.
- Collectible interaction pattern: `prototype/world/foraging.gd` (build / interactions / refresh / restore / update_map), wired in `prototype/prototype_main.gd` (~lines 170, 194, 1851).
- Region layouts: `prototype/world/regions/r1_layout.gd` (`baked_height`), `r2_layout.gd` (`walkable`, `baked_height`), `r3_layout.gd` (`walkable`, `height`). POIs: `game.world_data.region_pois(region)`.
- Crystal model: `assets/quaternius/pirate/UI_Gem_Blue.gltf`.
- UI theme: `CozyTheme`, buttons ≥ 88 px tall for touch.

## A. Chòm Sao (constellation stat board)
1. New `prototype/rpg/constellation_db.gd` (`class_name ConstellationDB`). Data lives in code (no JSON).
   - 8 constellations. Each one has 20 minor stars in a fixed order, then 1 major star at the end (21 stars, 168 in total).
   - Minor stars give a small stat. Alternate between the main stat and a secondary stat. Use only stat keys that `derived()` already supports.
   - Generate deterministic 2D positions per star (0..1 range) so the shape looks like a constellation: a winding chain, not a straight line.

   | id | name_vi | main / secondary stat | major star (name_vi: effect) |
   |---|---|---|---|
   | lion | Chòm Sư Tử | atk / crit | Nanh Sư Tử: +12% công |
   | bear | Chòm Gấu | hp / armor | Tim Gấu: +12% máu tối đa |
   | turtle | Chòm Rùa | armor / hp | Mai Rùa: giảm 8% sát thương nhận vào |
   | owl | Chòm Cú | mana / skill power | Mắt Cú: +25% hồi mana |
   | eagle | Chòm Đại Bàng | crit / atk | Vuốt Đại Bàng: +30% sát thương chí mạng |
   | fox | Chòm Cáo | agi-based stat (move/attack speed if it exists, else crit) / mana | Bước Cáo: −15% thời gian hồi kỹ năng |
   | dragon | Chòm Rồng | element damage (all) / atk | Hơi Thở Rồng: +20% sát thương phản ứng hành |
   | deer | Chòm Hươu | healing power / hp | Gạc Hươu: +20% hồi máu |

   - If a major effect has no existing pipeline (e.g. damage taken, crit damage, mana regen, reaction power), find where that value is computed and apply a multiplier there. If you truly cannot, use the closest stat and write it in the result.
2. Points (`star_points` in CharacterStats):
   - +1 per level gained;
   - +3 per realm breakthrough;
   - +1 per Tinh Thể Aether found.
   - Costs: minor star 1 point, major star 5 points. Stars unlock in order inside a constellation.
3. Save `stars: {constellation_id: unlocked_count}` and `star_points`.
   - Old saves without these fields: grant `(level - 1) + 3 * realm_index` points retroactively, once.
4. `derived()` adds the totals from all unlocked stars.

## B. Chòm Sao tab (new file `prototype/ui/constellation_tab.gd`, class `ConstellationTab`)
- Add a 6th tab "Chòm Sao" to `TAB_NAMES`. Show a badge when `star_points > 0`.
- Left: 8 constellation cards (`Constellation_<id>`), each with name, progress x/21 and main stat.
- Right: dark night-sky canvas for the selected constellation.
  - Stars are drawn at their positions, joined by thin lines.
  - Unlocked stars are bright gold, the next star pulses, locked stars are dim.
  - The major star is bigger, with a halo.
- Under the canvas: the next star's bonus, its cost and the available points, plus a button `UnlockStar` ("Thắp sáng" / "Thiếu điểm sao").
- Total bonus summary for the constellation (all stars so far).
- Must fit at 1280×720 and 1920×1080 without scrolling the canvas.

## C. Tinh Thể Aether (collectibles)
1. New tool `tools/world/place_crystals.gd` (same approach as `tools/world/scatter_nature.gd`: instantiate the game, load the streamers, raycast down).
   - Place 15 crystals each in R1, R2 and R3 (45 total) on walkable, reachable ground.
   - At least 3 per region must be in "hidden" spots: far from paths or POIs, behind rocks, or on high ground. Keep them ≥ 25 m apart.
   - Output: `data/world/aether_crystals.json` → `{region: [[x, y, z], ...]}`.
2. New `prototype/world/aether_crystals.gd`, built like `foraging.gd`:
   - floating, slowly spinning `UI_Gem_Blue` with a soft cyan glow;
   - interaction "Nhặt Tinh Thể Aether";
   - collecting gives +1 `star_points`, shows a toast "Tinh Thể Aether x/45 · +1 điểm sao" and removes the crystal for good;
   - save `crystals_found` as a list of ids such as `r1_04`;
   - the world map shows found/total per region (e.g. "Tinh Thể 3/15"). Do not show markers for unfound crystals.
   - Keep the draw-call cost low: crystals stay hidden beyond 60 m (`visibility_range_end`) and have no shadow.

## UI terms
Western fantasy wording: "Chòm Sao", "điểm sao", "Thắp sáng", "Tinh Thể Aether", "mana". No Hán-Việt wuxia words such as kinh mạch, huyệt, nội lực or chân khí.

## Tests (headless, exit 0)
- New `tools/constellation_test.gd`:
  - unlock order is enforced;
  - point costs are right;
  - `derived()` changes after unlocking;
  - the major star effect is applied;
  - save/load round-trip;
  - an old save gets the retroactive points exactly once.
- New `tools/aether_crystal_test.gd`:
  - 45 crystals load;
  - collecting one gives a point and persists through save/load;
  - a collected crystal does not respawn.
- Re-run: `prototype_smoke`, `affix_test`, `appraisal_reforge_test`, `martial_ui_test`, `quest_chain_test`, `graphics_settings_test`.
