# Codex wave 21b: Chapter 6 "Thánh Điện Nhật Nguyệt" and the Chuyển Chức (class awakening) system

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, or delete or overwrite files you did not create.
  - Claude edits this repo at the same time.
  - Diffs you did not make are not yours: leave them alone.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`. **SPACES:** everything else, including new files.
- Typed GDScript, no `:=` with Variant.
- Back up files you edit to `.plans/backup-before-codex-wave21b/`.
- Do NOT edit:
  - `prototype/world/regions/*`, `world/*`, `tools/world/*`;
  - `data/world/regions.json`, `tools/model_forge.gd`, `assets/*`.
- In `prototype_main.gd`, keep these functions unchanged: `_take_star_gate`, `_temple_unlocked`, `_light_temple_altar`, `_sync_star_gate`, `_take_ferry`, `_pick_sea_chart`, `_twin_gods_unlocked`.
- Western fantasy wording only. Never use wuxia / cultivation words (no "tu luyện", "đột phá cảnh giới", "luyện đan").
- Follow how chapters 4–5 were built:
  - `data/quests.json` (`ch5_*`, `chapters` titles);
  - `quest_manager.gd` (`solve` objectives, the reach-before-talk rule for chapter ≥3, `talk_target`);
  - `prototype_main.gd` (`_objective_label`, `_quest_target`, `_on_quest_started` with the solved-before-start trick, `_npc_quest`);
  - `tools/chapter5_test.gd`.

## Part A: Chapter 6 (main, chapter 6, levels 70–85)
- **What already exists (Claude):**
  - region `r6_temple` (const `SANCTUARY`), reached through the Star Gate at `isles_star_gate` (R5). The gate opens when `ch5_epilogue` is ACTIVE/COMPLETED/REWARDED.
  - POIs: `temple_dock`, `temple_gate`, `temple_hall`, `temple_sun`, `temple_moon`, `temple_sun_altar`, `temple_moon_altar`, `temple_sanctum`, and NPC `temple_priest` "Tư Tế Aurel". Aurel's talk action is `_talk_temple_npc`, which calls `_talk_to_quest_npc`.
  - **Altar puzzle:** `_light_temple_altar(id)` calls `quest_manager.record_event("solve", "temple_altars")` once both altars are lit. The lit state is stored in `_swamp_claims` keys `temple_altar_sun` / `temple_altar_moon`, and `r6_root.both_altars_lit()` reports it.
  - **Combat (wave 21a):** elite `temple_eclipse_knight` and boss `temple_twin_gods`. The boss spawns only when `_twin_gods_unlocked()` is true: both altars lit AND (no `ch6_boss` quest, or `ch6_boss` ACTIVE/COMPLETED/REWARDED).
- **Story:**
  - The Sunken Star (chapter 5) showed this temple.
  - **Aurel** is the last priest of the Sun and Moon. Long ago two twin guardians, Sun and Moon, kept the Sky Lighthouse burning together. When the lighthouse began to fail they were corrupted, fused into one being ("Song Thần Nhật Nguyệt") and sealed inside the sanctum.
  - The player, "Kẻ Rơi Từ Sao", carries a fragment of the lighthouse light, so only they can relight both altars.
  - **Ending:** freeing the twins releases a beam of light toward the Sky Lighthouse. Aurel says it is still not enough: the last keeper waits on a high eastern plateau where the old dragon sleeps. Tease chapter 7 in one line and keep it Western fantasy, e.g. "Cao Nguyên Rồng Ngủ".
- **Quests:**
  1. `ch6_opening` "Cổng Sao"
     - Prerequisite `ch5_epilogue`; set `ch5_epilogue.next = ["ch6_opening"]`.
     - Giver: Tobin (`isles_cartographer`).
     - Objectives: reach `isles_star_gate` (radius 6); reach `temple_dock` (radius 8); talk `temple_priest`.
  2. `ch6_altars` "Nhật và Nguyệt"
     - Giver: Aurel.
     - Objective: `solve` `temple_altars`.
     - Solved-before-start: if `r6_root.both_altars_lit()`, record it immediately.
     - HUD label "Thắp hai Bàn Thờ"; the waypoint points to the first altar not yet lit (`temple_sun_altar` / `temple_moon_altar`).
  3. `ch6_knight` "Hiệp Sĩ Nhật Thực"
     - Giver: Aurel.
     - Objective: kill 1 `temple_eclipse_knight` (`poi` `temple_hall`).
     - The dialogue explains the stances: hit the Sun stance with dark, the Moon stance with light.
  4. `ch6_boss` "Song Thần Nhật Nguyệt"
     - Giver: Aurel.
     - Objectives: reach `temple_sanctum` (radius 10); `defeat_boss` `temple_twin_gods` (`poi` `temple_sanctum`).
  5. `ch6_epilogue` "Lời Tiên Tri Phương Đông"
     - Giver: Aurel.
     - Objective: talk `temple_priest`.
     - Rewards: big exp/gold for levels 70–85, `aether_shard` ×4, `frag_eclipse_wand_ur` ×2, `frag_eclipse_ring`.
     - `next: []`.
- **Side quest** `side_temple_wraiths` "Hồn Ma Nguyệt Quang"
  - Giver: Aurel. Prerequisite: `ch6_opening`.
  - Objective: kill 6 `temple_moon_wraith`.
- **Chapter title:** add `"6": "Thánh Điện Nhật Nguyệt"` to `chapters`.

## Part B: Chuyển Chức (class awakening)
- **Data:** `data/progression/class_advancement.json` has milestones 20/40/60/80/100 with `title_suffix`, `aura` and `quest`. Nothing uses it yet. Implement milestones 20, 40, 60 and 80; leave 100 for later.
- **`CharacterStats`:**
  - add `awakening_tier: int` (0–4), saved and loaded (old saves default to 0);
  - add `awakening_title() -> String`, which returns the last unlocked `title_suffix` or "";
  - add `can_awaken(tier) -> bool`, true when the level is ≥ the milestone level and the previous tier is done;
  - **Bonus per tier,** through the existing `derived()` pipeline: +4% max HP, +4% attack, +2% crit chance. Use the closest existing stats and say which.
- **Quests** (`type: "awakening"`; not main, so they don't change the chapter or the tracked main quest unless nothing else is tracked):
  - availability needs a level gate. Add an optional `"min_level"` field to quests. `QuestManager` needs the player level; pass it in through a setter such as `set_player_level(n)`, called on level up and on load, and refresh availability.
  - `class_awakening_20` "Thức Tỉnh: Kẻ Khai Mở"
    - Giver: Eira (village). `min_level` 20.
    - Objectives: kill 1 elite in R1 or R2 (pick an existing elite archetype; check `archetypes.json` for `rank: elite`), then talk Eira.
  - `class_awakening_40` "Thức Tỉnh: Người Thức Tỉnh"
    - Giver: Eira. `min_level` 40.
    - Objectives: kill 1 R3 elite, then talk Eira.
  - `class_awakening_60` "Thức Tỉnh: Bậc Thầy Vùng Đất"
    - Giver: Học Giả Orin (`peak_scholar`). `min_level` 60.
    - Objectives: kill `isles_ironbeard`, then talk Orin.
  - `class_awakening_80` "Thức Tỉnh: Hộ Vệ Aether"
    - Giver: Tư Tế Aurel. `min_level` 80.
    - Objectives: kill `temple_eclipse_knight`, then talk Aurel.
  - Completing a quest grants the tier: show a big banner "Chuyển Chức · <title_suffix>" (reuse the chapter banner style) and play a stinger.
- **Visible result:**
  - the HUD player name shows the title, e.g. "Lữ Khách · Người Thức Tỉnh";
  - the character menu shows the current tier, the next milestone level, and the bonuses;
  - a subtle looping aura at the player's feet (a ring or particles tinted by tier: green, blue, purple, gold). Reuse an existing VFX helper (`prototype/vfx.gd`, `skill_fx_kit.gd`); no new assets.
- Players who are already over level 20/40/… just see the quests become available; no auto-grant.

## Tests (headless, exit 0)
- New `tools/chapter6_test.gd`, modelled on `chapter5_test.gd`:
  - the full chain `ch5_epilogue` → `ch6_epilogue`, including the star gate, both altars through `_light_temple_altar`, the knight kill, the boss gating before and after `ch6_boss`, and the boss defeat;
  - the solved-before-start case for the altars;
  - the waypoint for the altars;
  - save/load.
- New `tools/awakening_test.gd`:
  - the quests are unavailable below their level and available at it;
  - completing them raises `awakening_tier` and adds the bonus;
  - the title appears;
  - save/load keeps the tier;
  - an old save without the field loads at tier 0.
- Re-run:
  - `chapter5_test`, `chapter4_test`, `quest_chain_test`, `prototype_smoke`;
  - `temple_combat_test`, `realm_breakthrough_test`, `constellation_test`.
