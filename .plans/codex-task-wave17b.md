# Codex wave 17b: refining up to +15 + regional equipment sets (MVP)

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
- Back up files you edit to `.plans/backup-before-codex-wave17b/`.
- Do NOT touch `prototype/world/regions/r3_*`, `prototype/world/regions/r2_coast_builder.gd` or `prototype/world/regions/r1_*`. Claude is editing them at the same time.

## Where things are
- Refining today, in `character_stats.gd`:
  - `PLUS_BONUS`, `PLUS_FLAT`, `MAX_PLUS = 5` (~line 405);
  - `entry_stat` applies the plus bonus;
  - `upgrade_cost` (~line 854), `can_upgrade`, `upgrade` (~line 879).
- Forge UI: `prototype/ui/shop_menu.gd`, forge options; the default `_:` branch upgrades (~line 430).
  - Other forge options already exist: appraisal (6), affix reforge (7).
  - Reuse their panel style (`_affix_panel`, `_forge_text`).
- Quest reward that does +1: `prototype/prototype_main.gd` (~line 1745).
- Equipment slots: `equipped = {weapon, armor, accessory_1, accessory_2, ring}`.
- Items: `item_db.gd` `DEFS` rows `[id, name, rarity, category, slot, stats, effect, model_path, description]`, plus JSON in `data/items/*.json`.
- Item icons: `tools/bake_item_icons.gd` (windowed) accepts item ids as args. Run it for the new items and say so in the result, or note it if it cannot open a window.
- Loot: `prototype/rpg/weapon_loot.gd`, `data/weapons/loot.json` (regions r1 / r2 / r3, elite and boss weights).
- Stats: `derived()` (`active_affixes` is added there: follow the same pattern).

## A. Refining +0 → +15
1. Set `MAX_PLUS = 15`. Keep `PLUS_BONUS`/`PLUS_FLAT` for +1..+10. From +11 to +15 each level gives 1.5× the per-level bonus.
2. Success rate:
   - +1..+10: always succeeds.
   - Then +11 = 70%, +12 = 60%, +13 = 50%, +14 = 40%, +15 = 30%.
   - A failure keeps the item and its plus level, but the materials and gold are spent.
   - Pity: each failure adds +10% to the next try on that item (`refine_fails` in the entry, reset on success).
   - Use a seeded RNG so tests are deterministic. Do not use the global randf.
3. Cost tiers:
   - +0..+4 keep today's costs.
   - +5..+9 use `ore_silver` + `ore_gold` (add the items if they don't exist) and more gold.
   - +10..+14 add `aether_shard`. New material: dropped by elites and bosses in R2/R3, sold by Hagan at a high price.
   - The gold cost grows with rarity like today.
4. The forge UI shows:
   - current → next stats;
   - the cost;
   - the success rate with the pity bonus, e.g. "Tỉ lệ 60% (+20% bù)";
   - the result: a toast "Tinh luyện thành công +12" or "Thất bại — giữ nguyên +11".
5. The item name shows `+N`. +10 and above gets a gold name colour in the bag and the detail view.
6. Save `refine_fails`. Old saves load unchanged.

## B. Regional equipment sets
1. New `prototype/rpg/set_db.gd` (`class_name SetDB`).
   - 3 sets, one per region. Each set has 4 pieces: armor, 2 accessories and a ring. Weapons are not part of sets.
   - Bonuses at 2 and 4 pieces. Names in fantasy Vietnamese:

   | id | name | region | 2 pieces | 4 pieces |
   |---|---|---|---|---|
   | grove | Bộ Lá Rừng Lam | r1 | +10% máu | +15% hồi máu, hồi 1% máu mỗi 5 giây |
   | tide | Bộ Sóng Bạc | r2 | +12% sát thương Nước | +20% sát thương phản ứng hành |
   | mire | Bộ Bùn Tối | r3 | +12% giáp | −10% thời gian hồi kỹ năng |

2. Add 12 new items (rarity SR/SSR, slots armor / accessory / accessory / ring).
   - Use existing models from `assets/` (the treasure jewelry pack for rings, existing armor/accessory models): look at how current armor/accessory items set `model_path`.
   - Add a `set_id` field to `ItemData` (or a lookup in SetDB by item id: your choice, keep it simple).
3. Drops:
   - set pieces of that region drop from its elites (~8%) and bosses (~35%);
   - they roll affixes and need appraisal like other gear.
4. `derived()` counts the equipped pieces per set and adds the active bonuses. The 4-piece regen runs in the player's process. The damage and reaction bonuses use the same pipelines as the affixes (`affix_bonus`/`elemental_bonus`, `Elements._react` `_source_affix`).
5. UI (`character_menu.gd` item detail and equipment tab):
   - the item detail shows the set name, "x/4" and both bonus lines: active ones bright, inactive ones dim;
   - the equipment tab shows a small list of active set bonuses under the slots.

## UI terms
Western fantasy wording: "Tinh luyện", "Bộ trang bị", "mana". No wuxia words.

## Tests (headless, exit 0)
- New `tools/refine_test.gd`:
  - +1..+10 always succeed;
  - the success rate and pity at +11..+15;
  - a failure keeps the item and spends the cost;
  - +15 is the cap;
  - save/load keeps `plus` and `refine_fails`;
  - `entry_stat` grows faster after +10.
- New `tools/equipment_set_test.gd`:
  - 2 pieces activate the 2-piece bonus;
  - 4 pieces activate both bonuses;
  - unequipping removes the bonus;
  - every set item exists and has a valid slot;
  - set loot appears in the right region.
- Re-run: `prototype_smoke`, `affix_test`, `appraisal_reforge_test`, `constellation_test`, `quest_chain_test`, `weapon_forge_test`, `treasure_loot_test`.
