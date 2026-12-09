# Task: make every class skill look visually distinct (skill VFX recipes)

Godot 4.7.2 game "Chronicles of Aether", mobile landscape, offline action RPG, western fantasy.
You work ALONE in this git worktree (your current directory). Another agent does the same task in a different
copy — do not look outside your current directory.

At the end, write a summary in Vietnamese (≤40 lines) to `.plans/skillfx-result.md` in your worktree. List
every recipe you changed: skill id, skill name, old look → new look, and why.

## Hard rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`, `git worktree`.
  Do not delete files you did not create.
- Only edit: `data/skills/fx_variants.json`, `prototype/rpg/skill_db.gd` (only `vfx_recipe` values; this file
  uses TABS), `data/skills/martial_arts/*.json` (only `vfx_recipe` values). Do NOT edit `assets/*`, `prototype/vfx/*`,
  `prototype/prototype_player.gd`, UI files.
- Keep `fx_variants.json` formatting the same (1-space indent JSON, `ensure_ascii=False`). Do not reorder keys.
- Token budget: never `cat` whole big files; use `rg -n … | head -40` / `sed -n 'A,Bp'` (≤80 lines).
  Godot tests: `perl -e 'alarm 300; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL|ERROR" | head -20`

## How skill VFX work
- A recipe in `data/skills/fx_variants.json` → `variants[<id>] = {"name", "tags", "layers": [...]}` played by
  `SkillFxKit.play()` (`prototype/vfx/skill_fx_kit.gd`). Layer keys: `fx` (asset id from
  `assets/skill_fx/catalog.json`, or `binbun:<key>` from `prototype/vfx/binbun_fx.gd`), `scale`, `color`, `delay`,
  `offset` [x,y,z] (−z = forward), `yaw`, `tilt`, `travel` (flies forward), `spin`, `rise`, `lifetime`,
  `"at": "target"` (spawn at hit point instead of caster).
- Which skill uses which recipe:
  - Martial skills: `data/skills/martial_arts/<class>.json` → node `vfx_recipe` (recipe id = e.g. `mage_martial_1_07`).
  - "wave14" class skills: `prototype/rpg/skill_db.gd` → `"vfx_recipe": "<id>"` (ids like `fire_phoenix_bolt`).
- The skill's `mechanic` (projectile, combo, dash, field, trap, control, reaction, summon, buff, ultimate…) decides
  where the recipe plays (`prototype/prototype_player.gd` `_run_mechanic`). A `projectile` skill needs a layer with
  `travel`; a field/trap plays on the ground at the target; dash plays at the caster.
- Size guide: a character is ~1.8 m tall. Projectile body (travel layers) scale ≥ 1.3 for skill_fx assets.
  Single-target `binbun:explosion_*` ≤ 0.6; `binbun:*_flash_*` ≤ 0.8. Don't make anything cover the screen.
- Colors: layers may have `"color": "#RRGGBB"`. Match the skill's element (fire orange/red, water/ice blue/cyan,
  wood/poison green, earth brown/amber, metal silver/white, light gold, dark purple, storm/lightning cyan-violet).

## The problem (found by review)
1. `chain_grapple` is used by TWO skills of different classes: `knight_wave14_active_3` "Lực Kéo Aether"
   (metal, projectile: Aether chain pulls target in) and `rogue_wave14_active_2` "Xích Thuỷ Triều" (water, combo,
   arc 360: tidal chain whips everyone around). **Split** into two recipes: keep/adjust one for the knight, create a new
   recipe for the rogue (suggested id `rogue_tide_chain`) and point the rogue skill at it. Every class skill must
   end up with its own recipe id.
2. Groups of skills that look the same (same set of non-binbun assets). Make each skill in a group clearly
   different (different main asset or clearly different composition), fitting its name/description/element/mechanic:
   - arrow_spectral: ranger_martial_2_07 Loạt Nỏ Liên Hoàn (dark, 8 bolts), ranger_martial_3_01 Mũi Tên Ánh Sáng
     (light, bounces 3 enemies), ranger_martial_2_01 Mũi Nỏ Độc (dark poison), ranger_martial_1_07 Ba Mũi Xuyên Rừng (wood).
   - slash_whirl: barbarian_martial_1_05 Lốc Rìu (keep), spear_sweep_moon (rogue "Trăng Rơi", water, leaps and brings
     down a crescent-moon slash), weapon_switch_strike (knight "Lao Khiên", shield charge).
   - orb_energy: mage_martial_1_07 Ba Cầu Lửa Phượng (keep), fire_phoenix_bolt (mage "Nhịp Phép Thuật", fire,
     projectile), mage_martial_3_01 Đạn Sao (light, three small stars spiral).
   - thrust_streak: knight_martial_2_07 Trăm Mũi Giáo, knight_martial_2_01 Mũi Giáo Xuyên Thấu, rogue_martial_2_01
     Nhát Đâm Bóng Tối (dark backstab).
   - crystal_shard: frost_shard_volley (mage "Giáo Băng"), mage_martial_2_01 Mũi Băng, rogue_martial_3_01 Phi Tiêu
     Rắn Lục (wood poison darts — ice crystals do not fit).
   - earth_plates: earth_fissure (barbarian "Ném Tảng Đá" — projectile, throws a boulder: should be a flying rock),
     axe_earth_split (barbarian "Địa Chấn Dây Chuyền"), barbarian_martial_2_02 Khe Nứt Địa Chấn.
   - dash_streak: storm_step (rogue lightning dash), fire_ember_dash (barbarian "Đà Máu", blood-rage charge).
   - zone_poison: rogue_martial_3_02 Sương Độc, poison_mist (ranger "Bẫy Độc", trap).
   - parry_glyph+shockwave_ring: knight_martial_1_05 Khiên Thách Đấu, shield_bash_quake (knight "Móc Đất":
     stamps sword, rock hooks rise and pin).
   - aura_shadow+dash_streak: rogue_martial_2_04 Bước Ma, ranger_martial_2_04 Lăn Né (roll + 2 bolts).
   - vortex+shockwave_ring: mage_martial_3_05 Hố Trọng Lực (light), gravity_well (mage, dark).
   - burst_rays+shockwave_ring: barbarian_martial_3_05 Tiếng Gầm Dã Thú (roar fear), rogue_martial_3_07 Kích Nổ Nọc
     (detonate poison stacks).
   - dash_streak+thrust_streak: knight_martial_2_04 Giáo Lao Vút, rogue_martial_1_04 Mũi Gió Xuyên (wind).
   - earth_spikes: barbarian_martial_2_05 Rừng Cột Đá, wood_thorn_burst (ranger "Cột Gai", thorn seed trap).
3. ~25 recipes in fx_variants.json are used by NO skill. Reuse them (point a skill at the id, or copy/adapt their
   layers) where they fit and look different from what the skill has now. Unused ids: sword_dawn_arc,
   sword_triple_form, sword_wave_qi, shield_bulwark, spear_piercing_dragon, mace_sanctify, axe_cleave_storm,
   berserk_blood_rage, iron_skin_guard, fire_meteor_rain, fire_inferno_ring, tide_vortex, tidal_wave_crash,
   water_mirror_shield, aqua_heal_rain, storm_chain_bolt, storm_judgement, aether_prism_beam, aether_gate_blink,
   bow_pierce_comet, bow_scatter_fan, ranger_rune_mine, dark_curse_field, dark_soul_tether, wood_bloom_heal,
   earth_golem_call, totem_of_ward, wisp_companion, cyclone_lift, realm_breakthrough, knight_oath_aura.
   Do NOT touch `reaction_*`, `inner_demon_spawn`, `shadow_backstab`, `frost_lotus` (used by other systems).
   Recipes that stay unused may stay in the file.

Write a small Python check (keep it in `.plans/`) that lists, for all class skills (martial json + skill_db), the
recipe id and its sorted set of non-binbun `fx`, and prints any duplicates. Goal: no two class skills share a
recipe id, and no duplicate groups of size ≥ 2 among ACTIVE skills except where you explain why in the summary.

## Verify (must pass)
- `tools/skill_fx_kit_test.gd`, `tools/martial_all_test.gd`, `tools/martial_cast_test.gd`,
  `tools/class_runtime_skill_test.gd`, `tools/martial_arts_test.gd` (headless).
- Every `fx` you use must exist in `assets/skill_fx/catalog.json` or as a key in `prototype/vfx/binbun_fx.gd`.
- Optional screenshots (needs a window, not headless):
  `REVIEW_CAM=behind godot --path . --resolution 960x540 --script res://tools/_review_projectile_fx.gd -- <outdir> id1,id2 0.3,0.8`
