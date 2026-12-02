# Codex wave 23b: calibrate `region_balance_sim` against real combat, then fix R1–R2

Godot 4.7.2. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines. Never print more than 80 lines of a file.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash` or `git clean`, and never delete or overwrite files you did not create.
- **TABS:** `prototype/rpg/character_stats.gd`, `item_db.gd`, `enemy_db.gd`, `weapon_loot.gd`. **SPACES:** everything else.
- Typed GDScript, no `:=` with Variant.
- Back up files you edit to `.plans/backup-before-codex-wave23b/`.
- Do NOT edit: `prototype/world/*`, `world/*`, `tools/world/*`, `assets/*`, or quest dialogue text.

## Problem
Wave 23a (committed) added `tools/region_balance_sim.gd` and tuned R3–R7. The sim says R1–R2 are trivially easy:
- R1 normal TTK 1.3 s, R1 boss 7 s;
- R2 normal TTK 0.55 s, R2 boss 1.9 s.

But the real-scene test `tools/combat_balance_test.gd` at level 1 shows the player needs about 40 s for 1 kill. That enemy has 320 HP, and the player hits for 6–48 per hit (18 hits, 15 casts). So the sim's player model, its gear assumption, or its enemy stat lookup disagrees with the real game at least at low level. It may disagree elsewhere too.

## Tasks
1. **Write `tools/real_combat_probe.gd`** (headless, real `prototype_main` scene, like `combat_balance_test.gd` / `*_combat_test.gd`).
   - For checkpoints R1 (L1, L7), R2 (L14, L21), R4 (L49), R7 (L92):
     - set the player level;
     - equip the same reference gear the sim assumes (reuse the sim's builder functions; refactor them into a shared helper if needed);
     - spawn the region's normal camp archetype at that level next to the player;
     - let the player auto-fight with basic attack plus skills on cooldown for up to 60 s, using the same input path the bots/tests use.
   - Measure the real TTK and the real damage taken per second.
   - Print `[probe] region L class real_ttk sim_ttk ratio real_dps_in sim_dps_in ratio`. Use 2 classes (knight, mage) to keep it fast.
2. **Find and fix the cause of the mismatch in the sim.** Candidates:
   - starter gear vs the assumed gear;
   - how the real attack formula applies defense and level difference;
   - attack speed / animation lock;
   - skill damage scaling;
   - enemy HP lookup: does the scene use `EnemyDB` with the same rank and level? Check overworld zones without a `level` field.
   - Target: the sim is within ±30% of the probe at every checkpoint.
3. **After calibration, re-run the sim and tune R1–R2** to the same targets as wave 23a (normal 3–7 s, elite 15–35 s, boss 60–150 s; TTD targets).
   - **Constraint:** R1 at L1–3 with starter gear must stay forgiving. A normal mob TTK of up to 8 s is fine, and TTD standing still must be ≥ 30 s.
   - Use the existing knobs only (the archetype `hp_per_level` / `attack_per_level` / `hp_scale_by_level`, rank multipliers, base stats).
   - **Recheck R3–R7.** If calibration changed the sim's numbers for them, re-tune them so all regions pass.
4. **Make the sim a strict test:** exit 1 if any region median misses a target, the transition band is broken, or the sim drifts from the probe by more than 30%. The probe can export its numbers into a small json under `tools/` that the sim reads, or the sim can just document the calibration constants.

## Tests (headless, exit 0)
- New: `real_combat_probe`, and `region_balance_sim` (must now exit 0).
- Re-run and report:
  - `progression_sim`, `enemy_progression_test`, `combat_balance_test`, `prototype_smoke`;
  - `chapter4_test` … `chapter7_test`, `quest_chain_test`;
  - `isles_combat_test`, `temple_combat_test`, `highland_combat_test`, `peak_combat_test`;
  - `realm_breakthrough_test`, `constellation_test`, `awakening_test`;
  - `equipment_set_test`, `weapon_forge_test`, `treasure_loot_test`.
