# Task: rework the VFX of every skill of the rogue class "Lữ Khách Bóng Lam"

Godot 4.7.2 game "Chronicles of Aether", mobile landscape, offline action RPG, western fantasy.
You work ALONE in this git worktree (your current directory). Do not look outside it.

The player tested every rogue skill by hand in the new Training Grounds and was unhappy with many of them.
Your job: make each of the rogue's skills look **rich, readable and clearly distinct**, matching its name,
description, element and mechanic. Visuals only: gameplay (damage, cooldown, mana, mechanic, range) is already
fixed and must not change.

At the end, write a summary in Vietnamese (≤50 lines) to `.plans/rogue-fx-result.md`: for every skill you touched,
id, name, what it looked like before → what it looks like now, and which review image you checked.

## Hard rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`,
  `git worktree`. Do not delete files you did not create.
- You may edit:
  - `data/skills/fx_variants.json` (recipes). Keep its formatting (1-space indent, `ensure_ascii=False`), don't reorder keys.
  - `data/skills/martial_arts/rogue.json`: ONLY the `vfx_recipe` and `anim` fields of rogue nodes.
  - `prototype/rpg/skill_db.gd`: ONLY `vfx_recipe` values of `rogue_wave14_*` entries (file uses TABS).
  - `prototype/vfx/skill_fx_kit.gd`, `prototype/vfx/binbun_fx.gd`: you may ADD new layer features (e.g. a ghost copy
    of the caster, see below). Keep every existing recipe working; don't change behaviour for other classes.
- Do NOT edit: `assets/*` (never overwrite asset originals), `prototype/prototype_player.gd`, `prototype/prototype_main.gd`,
  `prototype/rpg/character_stats.gd`, UI files, other classes' json, damage/cooldown/mana numbers, `mechanic`, `params`.
- Every rogue skill must keep its own recipe id (no recipe shared with another skill). Run
  `python3 .plans/check_skill_fx.py` if present, otherwise verify by grep.
- Token budget: never `cat` big files; use `rg -n … | head -40` / `sed -n 'A,Bp'` (≤80 lines).

## How skill VFX work
- A recipe in `data/skills/fx_variants.json` → `variants[<id>] = {"name", "tags", "layers": [...]}` played by
  `SkillFxKit.play()` (`prototype/vfx/skill_fx_kit.gd`). Layer keys: `fx` (asset id from
  `assets/skill_fx/catalog.json`, or `binbun:<key>` from `prototype/vfx/binbun_fx.gd`), `scale`, `color`, `delay`,
  `offset` [x,y,z] (−z = forward), `yaw`, `tilt`, `travel` (flies forward), `spin`, `rise`, `lifetime`,
  `"at": "target"` (spawn at hit point instead of caster). Read `skill_fx_kit.gd` for the full list.
- Martial nodes: `data/skills/martial_arts/rogue.json` → node `vfx_recipe`, `anim`, `mechanic`.
  `vfx_recipe: "legacy:<id>"` = the original class skill (its VFX is in `prototype/vfx/skill_vfx.gd` — leave those
  three alone: jump_slash, whirlwind, sky_dance).
  How `anim` is used: `_cast_martial` in `prototype/prototype_player.gd` (read only) — check which values it accepts.
- wave14 rogue skills: `prototype/rpg/skill_db.gd` `EXTRA_DEFS["rogue_wave14_active_N"]["vfx_recipe"]`.
- The `mechanic` decides where the recipe plays (`_run_mechanic` in `prototype_player.gd`, read only): projectile needs
  a `travel` layer; field/trap/summon play on the ground at the target; dash plays at the caster at the start.
- Size guide: character ≈ 1.8 m tall. Projectile body scale ≥ 1.3 for skill_fx assets. Big ultimates may cover a
  ~8 m circle but never the whole screen. Rogue colours: water skills blue/cyan, dark skills deep purple/violet with
  black, poison skills sickly green, silver-wind skills white/silver/pale cyan.

## Player feedback (fix ALL of these first)
| Skill id | Name | Feedback |
|---|---|---|
| rogue_wave14_active_6 | Trăng Rơi (ultimate, water) | far too plain — should leap up and bring down a big crescent-moon slash with a splash/shockwave |
| rogue_martial_2_08 | Ảo Ảnh Song Sinh (summon, dark) | no illusions appear — must show 2 ghost copies of the rogue beside the player for the duration |
| rogue_wave14_active_4 | Loạt Dao Bóng (summon, water) | no shadow blades appear — must show blades orbiting the player then darting at enemies |
| rogue_wave14_active_5 | Lướt Ảo Ảnh (field, water) | no afterimages — must leave a trail of afterimages / mist along the dash |
| (the 3 above) | | they look almost identical — make them clearly different from each other |
| rogue_martial_2_07 | Vũ Điệu Ám Sát | effect too small |
| rogue_martial_2_11 | Nhát Đâm Bóng Tối · Nanh Độc | lacks detail |
| rogue_martial_2_10 | Nghìn Lưỡi Bóng Đêm (ultimate) | too plain |
| rogue_martial_2_01 | Nhát Đâm Bóng Tối | VFX points the wrong direction (must thrust FORWARD, toward −Z of the caster) |
| rogue_martial_1_05 | Lốc Lưỡi Kiếm | the whirlwind is not readable as a whirlwind |
| rogue_martial_1_08 | Quạt Phi Kiếm | no throwing/slashing motion — pick a fitting `anim` and make a fan of flying blades |
| rogue_martial_1_12 | Mũi Gió Xuyên · Tàn Ảnh | too plain |
| rogue_martial_1_07 | Chuỗi Chém Gió Bạc | too plain |

Illusions / ghost copies: if no existing layer can show a copy of the caster, add one to `skill_fx_kit.gd`
(for example a layer `"ghost": true` that duplicates the caster's character model, tints it with the layer colour,
makes it semi-transparent, places it at `offset`, and fades it out after `lifetime`). The player node is in the
scene tree under the recipe's parent; find it safely (e.g. via a group or the nearest `PrototypePlayer`) and do
nothing if not found. It must be purely visual (no collision, no AI, freed when done).

## Then review the rest
After the table above, look at every other active rogue skill (3 martial schools in `rogue.json` + the
`rogue_wave14_active_1..6` skills) and improve any that look plain, wrong-direction or too similar to another.

## How to check your work (do this for every skill you change)
- Recipe sanity test (headless):
  `perl -e 'alarm 300; exec @ARGV' godot --headless --path . --script res://tools/skill_fx_kit_test.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Damage must still work: `perl -e 'alarm 500; exec @ARGV' godot --headless --path . --script res://tools/_audit_class_skills.gd -- rogue 2>&1 | grep -E "\[audit\]|SCRIPT ERROR"`
  — every line must have dmg > 0.
- Look at it in the real game camera (needs a window, ~6 s per skill), 6 frames per skill in a 2×3 grid:
  `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/rogue-fx rogue <id1,id2,...>`
  then open `/tmp/rogue-fx/<id>.png` and LOOK at it. Check: correct direction (forward = where the rogue faces,
  toward the 3 stone dummies), readable size, not covering the screen, distinct from the other rogue skills.
- Final: `perl -e 'alarm 600; exec @ARGV' godot --headless --path . --script res://tools/training_grounds_test.gd 2>&1 | grep -E "TRAINING|SCRIPT ERROR"`
  must print `TRAINING GROUNDS TEST PASSED`.

## BỔ SUNG (người chơi góp ý thêm — làm cùng đợt này, đọc lại file này trước khi viết kết quả)
| Skill (rogue.json) | Vấn đề | Yêu cầu |
|---|---|---|
| Màn Khói Đen | Hao hao giống Nhật Thực Đen | Màn khói phải là khói dày cuộn thấp lan rộng quanh người chơi (che khuất), KHÔNG có vòng/đĩa nhật thực. Nhật Thực Đen giữ đĩa tối + quầng sáng viền |
| Cáo Nọc Độc | Hướng VFX bị ngược | Sửa yaw/hướng để hiệu ứng bay/phóng về phía trước mặt nhân vật (giống lỗi hướng Nhát Đâm Bóng Tối) |
| Kích Nổ Nọc | Hao hao Nhật Thực Đen, chỉ khác màu + chút khói | Phải là vụ nổ độc: bùng bọt/giọt nọc xanh độc văng ra, vũng độc loang trên đất, bong bóng vỡ — không dùng hình đĩa/vòng tối |
Sau khi sửa, so khung hình của 3 skill trên với Nhật Thực Đen để chắc chắn khác hẳn về hình dạng (không chỉ màu).
| Sương Độc | Cũng hao hao Nhật Thực Đen / Kích Nổ Nọc | Phải là màn sương độc xanh lục mỏng, trôi lững lờ, lan rộng sát mặt đất kéo dài vài giây, hạt li ti lơ lửng — không có đĩa/vòng tối, không bùng nổ |
| Dây Leo Độc | Đang là gai đâm lên từ dưới chân nhân vật | Phải là dây leo độc PHÓNG từ tay nhân vật bay tới địch phía trước (đường cong, có gai/lá), quấn lấy mục tiêu ở điểm cuối. Không mọc gai tại chân người chơi |
| Đoá Hoa Dịch Bệnh | Nổ ngay ra đầy khói | Diễn theo 2 nhịp: (1) ~0.5–0.7 s đầu một bông hoa độc to mọc lên từ đất tại điểm đích, các cánh hoa tím/xanh độc từ từ xoè nở (dùng lớp hẹn giờ `delay`); (2) sau đó hoa mới nổ: cánh hoa văng ra + phấn độc + khói vừa phải. Khói KHÔNG được che mất bông hoa ở nhịp 1 |

## NGUYÊN NHÂN TRÙNG (Claude đã kiểm): Màn Khói Đen, Sương Độc, Kích Nổ Nọc đều dùng chung `binbun:evil_area`; Nhật Thực Đen dùng `binbun:evil_ball`.
Quy tắc: trong một lớp, KHÔNG để quá 1 skill dùng cùng một hiệu ứng Binbun làm lớp CHÍNH. Ưu tiên các hiệu ứng ít/chưa dùng: `slash`, `beam`, `fire_cast`, `mproj_wave_1`, `mproj_basic_4`, `big_flash_3/5/6`, `muzzle_flash_6`, `wide_flash_6`, `swing`, `claw`, `charge`, `lightning_ball`, `impact`, `big_impact2`, cộng `kenney_smoke` cho khói thật. Danh sách đủ ở `prototype/vfx/binbun_fx.gd`.
