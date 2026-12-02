# Codex wave 24a: small UI/logic polish (4 items)

Godot 4.7.2. Write a final summary (Vietnamese, ≤20 lines) to the -o file.

## Token rules (mandatory, stricter than before)
- **One shell command per tool call.** Never batch reads with `Promise.allSettled`, arrays of commands, or `;`-chained `sed`s. Batching is the main reason past waves cost 5–10M tokens: every batched read stays in context for every later request.
- Every command output ≤ 3000 chars: end commands with `| head -c 3000`. Read code with `sed -n 'A,Bp'` (≤ 60 lines) or `rg -n pattern file | head -20`.
- Do not re-read a range you already read. Do not read docs/, .plans/ (except this file), skills, or ~/.codex.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -15`
- Target: finish in ≤ 30 tool calls.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, or `git push`. Do not delete or overwrite files you did not create.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/skill_db.gd`, `item_db.gd`, `enemy_db.gd`, `weapon_loot.gd`. **SPACES:** everything else.
- Typed GDScript, no `:=` with a Variant right-hand side (warnings are errors).
- Only edit the files named below. Do NOT touch `prototype/prototype_player.gd`, `prototype/prototype_enemy.gd`, `data/`, `tools/region_*`, or `world/`.

## Tasks
1. **Fractional stats shown raw.** The martial (Chiến Kỹ) and skill tabs show passive bonuses like "+0.03 Sức mạnh kỹ năng" and "+0.012 Sát thương chí mạng". Show fractional stats as percent ("+3% Sức mạnh kỹ năng", "+1,2% Sát thương chí mạng").
   - Keys that are fractions: `skill_power`, `crit_dmg`, `damage_reduction`, `lifesteal`, `healing_power`.
   - Note: the martial data stores `damage_reduction` as a percent value (0.3 = 0.3%) and `CharacterStats.derived()` multiplies it by 0.01. Display it as "+0,3%".
   - Look in `SkillDB.effect_text_for` / `BONUS_LABELS` (`prototype/rpg/skill_db.gd`) and in `prototype/ui/martial_tab.gd` (`rg -n "bonus_per_level" prototype/ui/martial_tab.gd`).
2. **Martial casts show no skill name.** In `prototype/prototype_main.gd`, `_on_player_action` (or whatever handles `"skill_1"`, `"skill_2"`, `"ultimate"` around `rg -n '"skill_1", "skill_2", "ultimate"' prototype/prototype_main.gd`) returns early when a martial profile is bound. Before returning, show the node name (`martial_profile.name_vi`) through the same combat label/banner path used for class skills. The ultimate banner already does this; do the same for skill_1/skill_2.
3. **A new non-rogue character can't cast KN2.** For knight/mage/ranger/barbarian, the default KN2 skill (`CharacterStats.equipped_skill_two()`) starts at level 0. Fix it in `prototype/rpg/skill_db.gd` by giving the second non-ultimate active of each `CLASS_DEFS` class `"start_level": 1`. Example: knight `armor_break`. Check which one `equipped_skill_two()` picks on a fresh character. Verify with a fresh `CharacterStats.new()` + `configure_character(id)`: `skill_level(equipped_skill_two()) >= 1` for all 5 classes. Add that check to `tools/skill_tree_test.gd`.
4. **crit_dmg has no cap.** In `CharacterStats.derived()` (`rg -n "crit_dmg" prototype/rpg/character_stats.gd | head`), clamp the final `crit_dmg` multiplier to at most 3.5. Add a one-line assertion to `tools/skill_tree_test.gd`: a character with a huge `crit_dmg` bonus stays ≤ 3.5.

## Tests (headless, all exit 0)
`skill_tree_test`, `martial_ui_test`, `prototype_smoke`, `combat_balance_test`.
