# Codex wave 17c: Câu cá + Giả Kim (MVP)

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `tools/bake_item_icons.gd`. **SPACES:** everything else, including new files. Never mix.
- Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` after adding a class_name.
- Back up files you edit to `.plans/backup-before-codex-wave17c/`.
- Do NOT touch:
  - `prototype/world/regions/r1_*`, any `r4_*` file;
  - `prototype/world/world_streamer.gd`, `prototype/world/world_data.gd`, `data/world/regions.json`;
  - `world/shared/*.gdshader`.
  Claude is building region R4 in those files at the same time.

## Setting
Western/European fantasy. This is **alchemy (Giả Kim)**: brewing potions in a cauldron. Never use wuxia words (luyện đan, đan dược, linh thảo, tu luyện, nội lực…). Wording: "Giả Kim", "Vạc Giả Kim", "pha chế", "bình thuốc", "công thức", "mana".

## Where things are
- Foraging points and the interaction pattern: `prototype/world/foraging.gd`.
  - `POINTS` rows: `[id, region, X, Z, item, respawn, tool, gold]`.
  - Wiring: `build` / `interactions` / `refresh` / `restore` / `snapshot` / `update_map`, hooked up in `prototype/prototype_main.gd`.
- Crafting:
  - cooking UI `shop_menu.gd` `_build_cooking()` (~line 211);
  - data `data/items/food_treasure.json` keys `items` / `cooking` / `fisher_stock`;
  - `character_stats.gd` `cook(id)` → `craft_item(item, cost)` (~line 988).
  - Alchemy should reuse `craft_item`.
- Timed consumable effects: `prototype/prototype_player.gd` `apply_food_effect` / `food_buffs` / `_tick_food` / `food_resistance` / `_damage_bonus` (~line 834).
  - `effect` keys today: `heal`, `mana`, `duration`, `heal_per_second`, `resist{element}`, `attack`.
- Fish today: `food_salmon`, `food_halibut` (fisher shop on R2, NPC `coast_fisher` in `r2_coast_builder.gd`). You may edit `r2_coast_builder.gd` for the fishing spots only.
- Village NPCs: `prototype/world/regions/r0_village_builder.gd` `_add_npcs` (~line 539).
  - Example with a shop: Nevan → `_register_resident(nevan, "Chủ quán trọ", "Nấu ăn", Callable(host, "_open_shop").bind("cook"))`.
- Props:
  - `assets/quaternius/fantasy_props/`: `Cauldron.gltf`, `Potion_1/2/4.gltf`, `Bottle_1.gltf`, `SmallBottle.gltf`, `Shelf_Small_Bottles.gltf`, `Book_5.gltf`;
  - fish models: see `food_salmon` in the JSON.
- Item icons: `tools/bake_item_icons.gd` (windowed) takes item ids as args. Run it for the new items, or say in the result that it could not open a window.
- Region water:
  - R1 creek (see `r1_layout.gd`; read-only);
  - R2 sea and pier (`r2_layout.gd`);
  - R3 swamp water (`r3_layout.gd`, `walkable`).

## A. Câu cá (fishing)
1. New `prototype/world/fishing.gd` (`class_name Fishing`, built like `foraging.gd`).
   - Spots: R1 creek ×2, R2 pier/shore ×3, R3 swamp ×2.
   - Each spot is a small ripple ring on the water plus a floating bobber, with the interaction "Câu cá".
   - Spots must stand where the player can reach the shore edge.
2. New fishing minigame UI `prototype/ui/fishing_minigame.gd`. Touch-friendly, ≤10 s.
   - Wait 1–3 s; then "Cá cắn câu!" and the player taps.
   - Then a horizontal tension bar: a moving marker and a green zone. Tap or hold to keep the marker in the zone until a catch meter fills.
   - Rarer fish have a smaller zone and a faster marker.
   - Fail → "Cá thoát mất".
   - It must work with a single big button ≥ 88 px. Pause player input while it is open.
3. Fish table per region in `food_treasure.json` (new key `fishing`: `{region: [[item_id, weight, difficulty], ...]}`).
   - Add about 8 new fish/catch items: common/rare/very rare per region.
   - Also add an alchemy material: `scale_glimmer` "Vảy Lấp Lánh" (rare drop from any fish catch, ~10%).
   - Night time (if a day/night value is easy to read) boosts the rare fish weight. Otherwise skip it.
   - Fish can be sold to the fisher and cooked. Add 2 cooking recipes using the new fish.
4. A fishing rod is required (`tool_fishing_rod` "Cần Câu Gỗ"). The fisher sells it cheaply, and it is a key item.
5. Save: catches total per fish id (for a small "Sổ Cá" counter in the item description or the map: keep it minimal).

## B. Giả Kim (alchemy)
1. New NPC in the village: **"Bà Maren"**, herbalist and alchemist.
   - Put her near a free spot by the inn or market, with a `Cauldron.gltf` and a potion shelf next to her.
   - Interaction "Giả Kim" opens the alchemy screen (new shop mode `alchemy` in `shop_menu.gd`, built like `_build_cooking`).
   - She also sells basic herbs and empty bottles.
2. Data: new key `alchemy` in `food_treasure.json`.
   - Each recipe: `{ingredients: {...}, gold: N, unlock: "" | "book_<id>"}`.
   - New ingredients:
     - `herb_silverleaf` "Lá Bạc";
     - `herb_emberroot` "Rễ Than Hồng";
     - `herb_frostbloom` "Hoa Sương Giá";
     - `herb_marshcap` "Nấm Đầm Lầy";
     - `bottle_empty` "Bình Rỗng" (bought).
   - Also reuse `food_mushroom`, `scale_glimmer` and the new fish items.
   - Add herb foraging points to `foraging.gd` `POINTS`: R1 ×4, R2 ×3, R3 ×4.
3. Potions (category `consumable`, rarity R/SR, model `Potion_*` / `SmallBottle` / `Bottle_1` with a tint):

   | id | name | effect |
   |---|---|---|
   | `potion_heal` | Thuốc Hồi Máu | heal 120 |
   | `potion_heal_greater` | Thuốc Hồi Máu Lớn | heal 300 (needs book) |
   | `potion_mana` | Thuốc Mana | mana 80 |
   | `potion_regen` | Thuốc Hồi Sức | `heal_per_second` 8 for 30 s |
   | `potion_antidote` | Thuốc Giải Độc | `resist {earth: 0.35, dark: 0.2}` for 120 s, good for the swamp |
   | `potion_fire_oil` | Dầu Hoả Công | `attack` 0.15 for 60 s |
   | `potion_warmth` | Thuốc Giữ Ấm | new effect key `warmth: 1` for 240 s; also `resist {water: 0.2}` |

   - `warmth`: Claude's R4 will read it as `player.food_buffs` containing `warmth`. Just add a helper `has_buff_flag(key: String) -> bool` in `prototype_player.gd`.
4. Recipe books, which unlock the advanced recipes:
   - `book_alchemy_1` "Sổ Tay Giả Kim I": in the R2 chest loot or sold by Maren for a high price.
   - `book_alchemy_2` "Sổ Tay Giả Kim II": R3 boss/elite drop.
   - Using a book learns it. Save `known_recipes`.
5. Alchemy UI:
   - left: list of recipes; locked ones are dim with the hint "Cần Sổ Tay Giả Kim I";
   - right: potion icon, effect text, ingredients with have/need counts, and a big "Pha chế" button;
   - x1 / x5 brew;
   - toast "Đã pha chế Thuốc Hồi Máu ×5".
6. Potions can be put in the quick item slots (`QUICK_ITEM_EFFECTS` health/mana) like other consumables.

## Tests (headless, exit 0)
- New `tools/fishing_test.gd`:
  - spots load per region;
  - the fish roll uses the region table (seeded RNG);
  - the rod is required;
  - a catch adds the item and updates the counter;
  - save/load.
- New `tools/alchemy_test.gd`:
  - brewing consumes ingredients and gold and gives the potion;
  - a locked recipe fails until the book is used;
  - x5 brewing;
  - every recipe ingredient exists in ItemDB;
  - `has_buff_flag("warmth")` after drinking `potion_warmth`;
  - save/load of `known_recipes`.
- Re-run: `prototype_smoke`, `quest_chain_test`, `treasure_loot_test`, `refine_test`, `equipment_set_test`, `aether_crystal_test`.
