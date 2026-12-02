# Codex wave 23a: overall difficulty balance, levels 1–100 (R1 → R7)

Godot 4.7.2, mobile landscape, single-player offline action RPG. Write the final summary (Vietnamese, ≤30 lines, including the before/after tables) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash` or `git clean`, and never delete or overwrite files you did not create.
  - Claude reviews this repo at the same time.
  - Diffs you did not make are not yours: leave them alone.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `prototype/rpg/enemy_db.gd`, `prototype/rpg/weapon_loot.gd`. **SPACES:** everything else.
- Typed GDScript, no `:=` with Variant.
- Back up files you edit to `.plans/backup-before-codex-wave23a/`.
- Do NOT edit:
  - `prototype/world/*`, `world/*`, `tools/world/*`, `assets/*`, `tools/model_forge.gd`;
  - quest text or dialogue in `data/quests.json` (you MAY change the numbers in `rewards`).
- Prefer data-driven changes (json multipliers, scaling constants) over new mechanics. Do not add new systems.

## Goal
The game spans levels 1–100 over seven regions:
- R1 forest 1–14, R2 coast 14–28, R3 swamp 28–42, R4 peak 42–56;
- R5 isles 56–70, R6 temple 70–85, R7 highland 85–100.

Content was added region by region, so the difficulty and reward curves are probably uneven. Measure them with a deterministic simulation, then tune them to the targets below.

## Step 1: build the simulator `tools/region_balance_sim.gd` (headless, deterministic)
- **Build a reference player for each class and each checkpoint level L** (each region's entry level, mid level and exit level):
  - stats from `CharacterStats` at level L, with attribute points auto-spent the way the class sensibly would;
  - the realm breakthroughs that are possible at L;
  - the awakening tiers that are possible at L;
  - a reasonable fraction of constellation points;
  - gear: the average roll of the previous region's loot profile, plus a weapon from that region's forge tier.
  - Read the real data. Do not hardcode stats.
- **Look up the real archetypes** of every region: camp mobs, the elite and the boss, from `regions.json` `enemy_table` and `archetypes.json`, with stats from `EnemyDB` at the zone level.
- **Compute, analytically or with a fixed-step loop and no scene tree:**
  - **TTK:** time for the player to kill the enemy, using the class's basic attack DPS plus the average skill rotation from the real skill data (mana/cooldown limited), and crit/element multipliers;
  - **TTD:** time for the enemy to kill a player who stands still and does not dodge, using the enemy's basic attack plus its skills at their cooldowns.
  - Also, for bosses: TTD where the player dodges 70% of telegraphed skills.
- **Print one row per region × rank × class:** `[balance] region rank class L ttk ttd`.
- **Print a summary per region:** the medians, and every class outside the targets.

## Step 2: targets (at the zone level, with appropriate gear)
| rank | TTK | TTD standing still | TTD with 70% dodge (boss only) |
|---|---|---|---|
| normal | 3–7 s | ≥ 20 s | — |
| elite | 15–35 s | 12–30 s | — |
| boss | 60–150 s | 10–25 s | ≥ 45 s |

- **Classes:** no class may be more than ±25% from the median TTK of its rank and region.
- **Progression across regions:** entering region N+1 at its entry level must feel a bit harder than leaving region N. Normal-mob TTK at entry should be 1.0–1.3× the exit TTK of the previous region. No region may be a spike (>1.6×) or a cliff (<0.8×).
- **EXP and hours:** keep `progression_sim` within its 15% tolerance (20/70/150/220 h).
  - After any change to enemy EXP or quest rewards, check that the main-story chain plus a normal amount of camp fighting reaches each region's entry level close to when the quest chain gets there.
  - **Underleveling check:** compute the expected level at the start of each chapter (main quests + about 1 h of camp kills per region). Report any chapter that starts more than 4 levels below its region's entry level.

## Step 3: tune
- **Use the existing knobs first:** the `EnemyDB` level scaling, archetype HP/attack multipliers in `archetypes.json`, rank multipliers, region loot profile stat ranges in `loot.json`, and the EXP/gold of quest rewards.
- Keep the special mechanics (stances, phases, resistances) working. Only touch their numbers.
- Do not make the early game (R1–R2) noticeably harder. New players must still be able to clear R1 with the starter gear.
- **Then:**
  - run `region_balance_sim` again and include before/after summary tables in the result;
  - list every knob you changed, with the old and new values.

## Tests (headless, exit 0)
- `tools/region_balance_sim.gd` must also work as a test: exit 1 if any region median is outside the targets, or if any progression spike or cliff exists.
- Re-run all of these and report any failures. Update a test's expected numbers only when the change is intended, and list those updates:
  - `progression_sim`, `enemy_progression_test`, `combat_balance_test`, `prototype_smoke`;
  - `chapter4_test` … `chapter7_test`, `quest_chain_test`;
  - `isles_combat_test`, `temple_combat_test`, `highland_combat_test`, `peak_combat_test`;
  - `realm_breakthrough_test`, `constellation_test`, `awakening_test`;
  - `equipment_set_test`, `weapon_forge_test`, `treasure_loot_test`.
