# Codex wave 19: Ghép Đồ (fragment crafting, MVP)

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, or delete or overwrite files you did not create. Claude edits this repo at the same time. Diffs you did not make are not yours: leave them alone.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `tools/bake_item_icons.gd`, `prototype/item_data.gd`. **SPACES:** everything else, including new files. Never mix.
- Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave19/`.
- Do NOT edit:
  - `prototype/world/regions/r4_*`, `world/*`, `tools/world/*`;
  - `tools/model_forge.gd`, `assets/custom/*`.
  Claude owns those files.

## Design
Players pick up **fragments** (mảnh) of specific items. Collecting enough fragments lets them forge (ghép) the full item. Western fantasy wording: "Mảnh", "Ghép", "Ghép Đồ".

### A. Data
- New `data/items/fragments.json`: `{target_item_id: {"count": N, "shape": "blade"|"plate"|"jewel"|"rune", "regions": ["r1_forest", …], "boss": "<archetype id or empty>"}}`.
- Targets (choose about 24, covering every slot):
  - all 16 set pieces (`grove_*`, `tide_*`, `mire_*`, `star_*`);
  - every SSR/UR weapon or armor that already exists in `item_db.gd` (e.g. `sword_ancient`);
  - 2–3 rare non-gear items: `book_alchemy_2`, and a rare consumable or key you find in `item_db`/`food_treasure.json`.
- Count by target rarity: R 10, SR 20, SSR 40, UR 60.
- Shape by slot: weapon → blade, armor → plate, accessory/ring → jewel, other → rune.

### B. Fragment items
- `ItemDB` registers one fragment item per target at load time: id `frag_<target_id>`, name `"Mảnh " + target name`, category `fragment`, rarity = target rarity.
- Model by shape, all already made by Claude:
  - `res://assets/custom/items/frag_blade.glb`
  - `res://assets/custom/items/frag_plate.glb`
  - `res://assets/custom/items/frag_jewel.glb`
  - `res://assets/custom/items/frag_rune.glb`
- `model_tint` by rarity: R grey-blue, SR blue, SSR purple, UR gold. Use the existing tint field.
- Description: `"Gom đủ %d mảnh để ghép %s."`.
- Fragments stack in the bag with one inventory entry per id and a count. If stacking does not exist for materials, follow how ores/shards stack.
- Icons:
  - Bake one icon per shape × rarity if `tools/bake_item_icons.gd` supports tints. Otherwise reuse the target's own icon with a small "mảnh" overlay corner badge drawn in UI.
  - Pick the simplest that looks clear, and say which in the result.

### C. Sources (drops)
- In `prototype_main.gd` `_roll_regional_loot`:
  - normal enemies: 4% chance to drop 1 fragment of a target whose `regions` contains that region;
  - elites: 30%, 1–2 fragments;
  - bosses: 100%, 3–5 fragments, preferring targets whose `boss` matches.
- Chests (`_claim_swamp_chest`, `_claim_peak_chest`, coast/forest chest rewards): 50% chance of +2 fragments of that region.
- Fishing: 3% on any catch for a jewel-shape fragment of that region.
- Use the existing drop / pickup pipeline (`_spawn_item_drop` or `char_stats.add_item`) so pickups show the usual toast.

### D. Ghép Đồ UI
- New tab in the bag/character menu (`prototype/ui/character_menu.gd`, `TAB_NAMES`), titled "Ghép Đồ". Build it as its own file `prototype/ui/fragment_tab.gd` (class `FragmentTab`), like `constellation_tab.gd` / `martial_tab.gd`.
- **Left:** list of the fragments the player owns.
  - Each row has the fragment icon, the target name in rarity color, a progress bar `x/N`, and a dim "Đủ để ghép" badge when x ≥ N.
  - Sort ready ones first.
- **Right:** target detail.
  - Show the target's icon and stats via the existing item detail helper, the shape and region sources text, and a big button `FragmentCombine` "Ghép" (≥ 88 px). The button is disabled with "Thiếu %d mảnh" when there are not enough.
  - Combining spends N fragments and adds the target. Gear goes through the normal new-gear path: rolls affixes and needs appraisal, like drops.
  - Toast: "Đã ghép Giáp Đá Sao".
- **Exchange:** a small "Đổi mảnh" section that spends 5 fragments of one id for 1 random fragment of the same rarity (different target), button `FragmentExchange`.
- Badge on the tab when any target can be combined.
- Must fit 1280×720 and 1920×1080. Use a ScrollContainer for the list.

### E. Selling
- Hagan's shop can buy fragments at 8 / 15 / 30 / 60 gold for R / SR / SSR / UR, if the shop already has a sell flow. Otherwise skip and say so.

## Tests (headless, exit 0)
- New `tools/fragment_test.gd`:
  - every target in `fragments.json` exists, and its `frag_` item is registered with the correct count;
  - combining with N−1 fails, with N succeeds, the fragments are consumed and the target is added (gear unappraised);
  - exchange 5 → 1, same rarity, different target;
  - drop rolls with a seeded RNG: a boss always yields fragments, a normal enemy sometimes;
  - save/load keeps fragment counts;
  - the UI tab opens at 1280×720 without errors and the combine button toggles.
- Re-run:
  - `prototype_smoke`, `quest_chain_test`, `equipment_set_test`, `treasure_loot_test`;
  - `fishing_test`, `alchemy_test`, `peak_combat_test`, `refine_test`, `constellation_test`.
