# Codex wave 25a: fix skill VFX sizes and placement (all 5 classes)

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`, or delete/overwrite files you did not create.
  - Claude edits this repo at the same time. Diffs you did not make are not yours: leave them alone.
- SPACES for indentation in all files you touch here (`prototype/rpg/skill_db.gd` uses TABS — keep tabs there).
- Typed GDScript, no `:=` with Variant.
- Back up files you edit to `.plans/backup-before-codex-wave25a/`.
- Do NOT edit `assets/*`, `prototype/ui/*`, `ui/*`, `prototype/prototype_main.gd`.

## Context
- Legacy skills: `SkillVFX.class_skill` in `prototype/vfx/skill_vfx.gd` (~line 745). `_projectile()` (~868) uses ONE `scale_factor` for both the flying projectile and the impact → fireball projectile is tiny while the explosion is huge.
- Martial skills: recipes in `data/skills/fx_variants.json` played by `SkillFxKit.play()` (`prototype/vfx/skill_fx_kit.gd` ~97). Layer keys: `fx`, `scale`, `color`, `delay`, `offset`, `yaw`, `tilt`, `travel`, `spin`, `rise`, `lifetime`. `binbun:*` → `BinbunFX` (`prototype/vfx/binbun_fx.gd`).
- Runtime: `prototype/prototype_player.gd` `_run_mechanic` / `_martial_projectile` (~line 730–1130). Check how each mechanic (projectile, combo, variant, field, ultimate, dash, control, reaction) positions the recipe: caster origin vs. target/hit point.
- Review harness (yours to use): `tools/_review_projectile_fx.gd` — mage at origin facing −Z, dummy at (0,0,−7).
  `godot --path . --resolution 960x540 --script res://tools/_review_projectile_fx.gd -- <outdir> id1,id2,legacy:fire_bolt 0.3,0.8`
  (needs a window, not headless; it writes PNGs. You cannot judge images reliably, so rely on numbers; Claude will review screenshots.)

## Visual review findings (Claude looked at every skill, frames at 0.3 s and 0.8 s)
Reference size: a character is ~1.8 m tall. Goal: projectile body clearly visible (~0.5–0.9 m), single-target impact ≤ ~1.5× character height, AoE rings ≈ the skill's real `radius`, ultimates may be big but must not cover the whole screen.

### 1. Projectile too small vs. impact too big
- Legacy `fire_bolt` (mage): projectile invisible (fire_projectile ×0.62, travel 0.24 s) while `explosion_air` is taller than the dummy. Split `_projectile` into `proj_scale` and `impact_scale`; make projectiles ~1.6–2× bigger and travel slower (~0.35–0.45 s for 7 m), impacts ~0.6× current. Apply to every legacy caller of `_projectile` (fire_bolt, charged_shot, multi_shot, etc.).
- Tiny travel layers in fx_variants.json — raise to ≥1.2 (orb_energy/crystal_shard/spirit_sword/arrow_spectral ≥1.3):
  mage_martial_1_07 (orb_energy 0.8), mage_martial_3_01 (0.5), mage_martial_3_11 (0.4), mage_martial_2_01 (crystal shard), mage_martial_1_08 (almost invisible),
  rogue_martial_1_08 (spirit_sword 0.55), rogue_martial_3_01 / 3_11 (crystal_shard 0.6), rogue_martial_3_12 (0.4),
  ranger_martial_1_12 / 2_07 / 1_04 / 1_07 / 1_11 / 2_01 / 3_01 / 3_11 (arrow_spectral 0.7–0.8; arrows are thin slivers),
  barbarian_martial_2_04 (meteor_rock 0.8), knight_martial_1_04 (barrier_wall 0.7), knight_martial_2_01 / 2_04 / 2_07 / 2_08 (spear streaks thin).
- Ensure every projectile-type layer fires toward the target (−Z local / facing). **mage_martial_1_07 orbs fly BACKWARD (+Z)**; barbarian_martial_1_11 projectile flies off to the upper-left; knight_martial_2_12 streak goes sideways/back. Fix the yaw/direction.

### 2. Oversized binbun effects (reduce scale to ~0.45–0.7, ultimates ≤0.9)
explosion_nuke: barbarian 1_13, 2_13, knight 3_10 (white mushroom fills the screen), mage 1_13, rogue 3_13.
explosion_ground: barbarian 2_02, 2_10 (1.6), 3_13 (1.6), ranger 2_13 (1.4).
shatter: mage 2_04, 2_10 (1.6, giant white tornado), 2_11, 2_13 (2.0, giant white dome).
evil_area: barbarian 3_05, ranger 2_05, rogue 2_02, 3_02, 3_10 (1.6).
flashes: knight 2_07 (wide_flash_2), 2_13 (big_flash_2), 3_07 (big_flash_1), mage 3_10 (big_flash_4 ×1.4), ranger 3_10 (wide_flash_5), rogue 1_13 (wide_flash_4).
fire_area: mage 1_05, barbarian 2_11. explosion_air: mage 1_11, rogue 3_07.
Also visually overblown (non-binbun): knight_martial_1_13 golden dome covers half the screen; barbarian_martial_3_13 / 3_10 / ranger 3_10 spirit animals huge (cap ~1.3); legacy `lighthouse_fall` ring very large; rogue_martial_2_13 and 3_10 rings larger than their radius.
Prefer: one global cap in `BinbunFX.spawn` or in `SkillFxKit._play_layer` for binbun layers (e.g. per-effect max scale table) PLUS fixing the worst JSON values. Keep relative ordering (ultimate > normal).

### 3. Impact spawned at the caster instead of the target
mage_martial_1_11 (explosion at caster), mage_martial_2_11 (shatter at caster), ranger_martial_2_05 (evil_area at caster), ranger_martial_3_10, mage_martial_3_07 (lightning beams fall on the caster, not the target).
Fix: when a recipe has a `travel` layer, its impact layers (binbun explosion/shatter/evil_area, beams) must spawn at the hit point. Implement this generically: e.g. a layer key `"at": "target"` honoured by `SkillFxKit.play` (pass target position via a new optional arg) and by `_run_mechanic` for projectile/variant/combo mechanics; set `"at": "target"` on those layers in fx_variants.json. Check with the runtime code which position the mechanic already uses so you don't double-offset.

### 4. Skills that show nothing
Legacy self-buffs show no visual in the harness: mage `mana_shield`, barbarian `iron_skin`, `rage`, knight `guard_wall`, `aether_oath`, ranger `wind_step`, `eagle_eye`, rogue `shadow_step`. Check whether the runtime path draws something (aura on player). If nothing is drawn anywhere, add a short visible aura via existing SkillFxKit fx (e.g. an `aura_*`/ring fx at the player, element colour, ~1.2 s). Also knight `aether_oath` and `guard_wall` nothing; mage_martial_1_08 nearly invisible.
mage_martial_1_13 meteor looks like a weird cone; mage_martial_3_01/3_11 stars tiny.

### 5. Hang
Capturing `barbarian_martial_1_05` ("Lốc Rìu": 3× `slash_whirl` with delays + `binbun:swing`) freezes the review harness (process stops producing frames). Find out why (infinite loop / await on freed node / tween with 0 duration / spin without end?) and fix it in the runtime code, not only in the harness.

## Verify
- Run: `tools/skill_fx_kit_test.gd`, `tools/skill_vfx_test.gd`, `tools/vfx_test.gd`, `tools/martial_all_test.gd`, `tools/martial_cast_test.gd`, `tools/class_skill_test.gd`, `tools/class_runtime_skill_test.gd` (whichever exist; `ls tools/*skill* tools/*vfx* tools/martial*`).
- Run the review harness once for `barbarian_martial_1_05` to prove it no longer hangs (wrap with `perl -e 'alarm 120; exec @ARGV'`).
- Summary: list every file changed, the scale/position rules you applied, and anything you could not fix.
