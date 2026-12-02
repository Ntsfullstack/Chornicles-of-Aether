# Codex wave 24b: make `tools/enemy_skill_variety_test.gd` pass

Godot 4.7.2. Write a final summary (Vietnamese, ≤20 lines) to the -o file.

## Token rules (mandatory)
- **One shell command per tool call.** Never batch reads (no `Promise.allSettled`, no command arrays, no `;`-chained `sed`s).
- Every command output ≤ 3000 chars: end with `| head -c 3000`. Read code with `sed -n 'A,Bp'` (≤ 60 lines) or `rg -n pattern file | head -20`. Lines in `data/*.json` and `skill_db.gd` are long, so always pipe through `cut -c1-300`.
- Do not re-read ranges you already read. Do not read docs/, .plans/ (except this file), skills, or ~/.codex.
- Run the test like this: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/enemy_skill_variety_test.gd 2>&1 | grep -E "^ERROR: [a-z]|enemy_skill_variety" | head -25`
- Target: ≤ 40 tool calls.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, or `git push`. Do not delete or overwrite files you did not create.
- Typed GDScript, no `:=` with a Variant right-hand side.
- Allowed files only:
  - `data/enemies/skills.json`, `data/enemies/archetypes.json` (keep the 2-space JSON format; edit with Python `json` + `json.dumps(indent=2, ensure_ascii=False)`);
  - `prototype/vfx/skill_vfx.gd` (`ENEMY_FX` table);
  - `tools/enemy_skill_variety_test.gd`.
- Do NOT touch `prototype/prototype_player.gd`, `prototype/prototype_enemy.gd`, `prototype/rpg/*`, or any balance numbers (hp, attack, damage_mult, cooldown).

## Current failures
```
bone_grunt / bone_crossbow / bandit_axe / bandit_archer / cultist has no exclusive runtime skill
coast_raider_axe / coast_raider_archer / coast_cultist / coast_bone_crossbow has no exclusive runtime skill
isles_deckhand / temple_sentinel / temple_eclipse_knight has no exclusive runtime skill
isles_shark_charge and isles_tentacle_slam share their FX and color
isles_bomb_lob and isles_cannon_support share their FX and color
isles_tentacle_slam and isles_kraken_slam share their FX and color
slime_magma_drop and highland_drake_breath share their FX and color
highland_drake_breath and highland_warden_zone share their FX and color
isles_cutlass_combo has no impact FX
isles_cutlass_combo has no VFX recipe
temple_sun_gargoyle missing windup Jump_Start
```

## How to fix
1. **The `coast_*` archetypes are deliberate R2 re-skins** of `bandit_axe`, `bandit_archer`, `cultist`, and `bone_crossbow`: same skills, different stats.
   - Add `"variant_of": "<base id>"` to each of the four `coast_*` archetypes.
   - In the test, when counting skill owners, skip archetypes that have `variant_of`. For a variant, require that its base archetype has an exclusive skill, instead of requiring one of its own.
2. **For the other "no exclusive runtime skill" cases** (`bone_grunt`, `isles_deckhand`, `temple_sentinel`, `temple_eclipse_knight`, …), find which other archetype shares the skill:
   - `rg -n '"<skill id>"' data/enemies/archetypes.json | cut -c1-200`
   - If it is also a deliberate copy, mark it `variant_of` the same way.
   - Otherwise, give one of the two archetypes a distinct existing skill that fits its theme and is not used elsewhere, or clone the skill under a new id with a different FX recipe. Do not change damage numbers.
3. **"share their FX and color":** change the `ENEMY_FX` entry (`prototype/vfx/skill_vfx.gd`, `rg -n "ENEMY_FX" prototype/vfx/skill_vfx.gd`) of the second skill in each pair to a different existing `hit` recipe or a different `accent`, so every pair differs.
4. **`isles_cutlass_combo` has no VFX recipe / impact FX:** add an `ENEMY_FX` entry for it with a slash-type hit, following other melee combo skills such as `combo_slash`.
5. **`temple_sun_gargoyle missing windup Jump_Start`:** the gargoyle model has no `Jump_Start` animation. Look at which animations the skill's other users have, and change that skill's `windup_animation`/`animation` in `skills.json` to one the gargoyle has. Check `rg -n "sun_gargoyle" assets/characters/monsters/*.tscn | head`, or reuse the animation names its other skills already use.

## Done when
`enemy_skill_variety_test` exits 0, and these also exit 0: `enemy_skill_test`, `isles_combat_test`, `temple_combat_test`, `highland_combat_test`, `prototype_smoke`.
