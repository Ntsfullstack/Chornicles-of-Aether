# Codex wave 16a: basic-attack range ring under enemies (small task)

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤20 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- `prototype_player.gd`, `prototype_enemy.gd`, `prototype_main.gd` use SPACES. Never mix tabs and spaces. Typed GDScript, no `:=` with Variant.
- Run `godot --headless --path . --import` if you add a class_name.

## Goal
Bring back the ground ring under the enemy that tells the player "a basic attack from here will hit".
- Show it only under one enemy: the current target or the nearest enemy within about reach + 4 m.
- **Red** when the enemy is outside basic-attack reach. **Orange/yellow** when it is inside reach and inside the attack arc, meaning the hit would land.
- The ring radius follows the enemy's body size. The in-range test uses the same rule as the real hit: `PrototypePlayer._in_weapon_arc(target, reach, arc)` with `weapon_profile(weapon_class)` ("reach", "arc") at `prototype/prototype_player.gd:439` and `:492`. Ranged weapons (bow, crossbow, wand_orb, staff) use their own reach. Changing weapons updates it immediately.
- It must not look like an enemy skill telegraph (those are filled red discs from `skill_telegraph_started`). Use a thin double ring with a soft inner fade and a slow pulse, no fill, slightly above the ground (decal or a flat unshaded mesh with a shader). It must follow terrain height and must not z-fight.
- One reused node: move it between enemies, no per-enemy allocation. Hide it on enemy death, in menus and cutscenes, and when no enemy is near.
- Expose a pure check `player.basic_attack_would_hit(enemy) -> bool` so the ring and the test share the logic.

## Test
`tools/reach_ring_test.gd` (headless, exit 0 on pass):
- Spawn the game and an enemy.
- Far away → ring red.
- Inside reach and facing → orange, and `basic_attack_would_hit` is true.
- Inside reach but facing away with a narrow-arc weapon → red.
- Switch to a bow → reach changes.
- Enemy dies → ring hidden.

Also run: martial_cast_test, enemy_nameplate_test, class_skill_test.
