# Codex wave 16b: equipment affixes + HP/Mana potion slots (MVP)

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

## Where things are
- Equipment entries: `{"item", "count", "plus", "weapon_class", "material", "weapon_element"}`.
  - Created in `character_stats.gd` `add_item` (~line 557) and `equip` (~line 611).
  - Saved in `to_dict` (~line 862). Loaded in `from_dict` (~lines 940 and 947).
- Stats: `derived()` (~line 450).
- Consumables: `item_db.gd` `stone_heal` `{"heal": 60}`, `jar_mana` `{"mana": 40}`. `consume(item_id, count)` (~line 581).
- Rarity: R / SR / SSR / UR (`item_db.gd:56`).
- Loot: `prototype/rpg/weapon_loot.gd` `choose()`.
- HUD skill buttons: `prototype/prototype_main.gd` ~line 930 (`_add_action_button`, `_arc_button_position`). Button class: `prototype/action_button.gd`.
- Elements: `prototype/rpg/elements.gd`.

## A. Affixes
1. New `prototype/rpg/affix_db.gd` (`class_name AffixDB`). Each affix has: id, name_vi (e.g. "+%d%% sát thương Hỏa"), group, cost, roll range, allowed slots (weapon / armor / accessory / ring).
   - Affix list: atk_percent, skill_power, crit, hp_percent, armor_percent, damage_<element>, resist_<element>, cooldown_rate, healing_power, shield_break, reaction_power, lifesteal.
2. Number of affixes and budget by rarity: R 1 / 8 points, SR 2 / 16, SSR 3 / 28, UR 4 / 42.
   - No two affixes from the same group on one item.
   - Allowed slots: weapon = atk / element damage / crit / shield break; armor = hp / armor / resist; accessory = cooldown / skill / healing; ring = one element or one playstyle.
3. Rolling uses a deterministic seed, so save/load never changes the result.
   - Roll when equipment is added (loot, quest reward, forge). Store `"affixes": {id: value}` in the entry.
   - Old saves with no `affixes` field load with an empty dictionary. Do not reroll them.
   - Stacking: two items with the same id but different affixes must not merge into one entry.
4. `derived()` adds the affixes of all equipped items:
   - percentages to atk / hp / armor;
   - crit;
   - per-element damage and resist, read by the existing element damage pipeline (find where element damage is computed and apply them there);
   - cooldown_rate scales skill cooldowns;
   - healing_power scales heals.
5. UI (`prototype/ui/character_menu.gd`, item detail):
   - Show affix lines under the base stats, coloured by rarity.
   - The inventory list shows only "+N chỉ số ẩn". The detail view shows everything.
   - All strings in Vietnamese.

## B. HP and Mana potion slots
1. Two round HUD buttons near the skill cluster: "Bình HP" and "Bình Mana". Each shows the assigned item icon, the count left and a cooldown sweep.
   - Keys: Q = HP, E = Mana. Check `project.godot` and existing actions first, and pick other keys if Q/E are already used.
   - Gamepad: shoulder buttons.
2. Pressing a slot:
   - consumes 1 item and applies `effect.heal` / `effect.mana`;
   - starts a 1.3 s cooldown shared by both slots;
   - does nothing (with a short toast) when HP or Mana is already full.
   - When the count reaches 0, the slot looks empty but keeps its assignment.
3. Assigning: in the inventory tab, consumables with heal or mana get a "Gán vào ô bình" button.
4. Save `quick_items: {"health": id, "mana": id}` in `to_dict`/`from_dict`.
   - Default is stone_heal / jar_mana.
   - Saves without this field load safely.
5. The buttons must not overlap the existing skill or mystic buttons at 1280×720 or 1920×1080.

## UI terms
The game was renamed to Western fantasy: use "Chiến Kỹ" (not Võ Học), "Ấn Ký" (not Tâm Pháp), "mana" (not nội lực), element names from data/elements.json (Thép, Rừng, Nước, Lửa, Đất, Ánh Sáng, Bóng Tối). Affix names must be fantasy Vietnamese, no Hán-Việt wuxia words.

## Not in this wave
Appraisal (Giám định) and forge rerolling.

## Tests (headless, exit 0)
- New `tools/affix_test.gd`:
  - the same seed gives the same affixes;
  - budget and count are correct per rarity;
  - no duplicate groups;
  - save/load round-trip;
  - an old save without affixes loads;
  - `derived()` changes when an item with affixes is equipped.
- New `tools/quick_potion_test.gd`:
  - using a potion heals and lowers the count;
  - the shared cooldown blocks a second use;
  - nothing happens when HP is full;
  - quick_items survive save/load.
- Also run: martial_cast_test, class_skill_test, realm_breakthrough_test, inner_arts_test.
