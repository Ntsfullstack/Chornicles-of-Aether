# Codex wave 22b: Chapter 7 "Cao Nguyên Rồng Ngủ", the final awakening at level 100, and the ending

Godot 4.7.2, mobile landscape. Write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Any command that can print a lot ends with `| head -60`.
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20`
- Do not read docs/HANDOFF.md, docs/PLAN_*.md or skills.

## Code rules
- **NEVER** run `git checkout`, `git restore`, `git reset`, `git stash` or `git clean`, and never delete or overwrite files you did not create.
  - Claude reviews this repo at the same time.
  - Diffs you did not make are not yours: leave them alone.
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`. **SPACES:** everything else, including new files.
- Typed GDScript, no `:=` with Variant.
- Back up files you edit to `.plans/backup-before-codex-wave22b/`.
- Do NOT edit:
  - `prototype/world/regions/*`, `world/*`, `tools/world/*`;
  - `data/world/regions.json`, `tools/model_forge.gd`, `assets/*`.
- In `prototype_main.gd`, keep these functions unchanged: `_take_star_gate`, `_highland_unlocked`, `_touch_highland_rune`, `_dragon_unlocked`, `_sync_star_gate`.
- Western fantasy wording only. Never use wuxia / cultivation words.
- Write natural, atmospheric Vietnamese dialogue, 2–4 sentences per line. Do not write terse one-liners.
- Follow exactly how chapter 6 and the awakening quests were built:
  - `data/quests.json` (`ch6_*`, `class_awakening_*`, `chapters`);
  - `quest_manager.gd`;
  - `prototype_main.gd` (`_objective_label`, `_quest_target`, `_on_quest_started` with the solved-before-start trick, `_npc_quest`, `_on_quest_completed`);
  - `tools/chapter6_test.gd`, `tools/awakening_test.gd`.

## What exists (R7, wave 22a, committed)
- **Region `r7_highland`** (const `HIGHLAND`): you get there through the Dawn Gate (`temple_dawn_gate` in R6 ↔ `highland_gate`). The gate opens when `ch6_epilogue` is ACTIVE/COMPLETED/REWARDED.
- **POIs:**
  - `highland_dock`, `highland_camp`, `highland_mural`, `highland_stone_forest`, `highland_bones`, `highland_forge`, `highland_wind_ridge`;
  - `highland_rune_stone` / `_wind` / `_fire`, `highland_caldera`;
  - NPCs `highland_keeper` "Người Giữ Lửa Brann" (`_talk_highland_npc`) and `highland_smith` "Thợ Rèn Durgan".
- **Rune puzzle:**
  - `_touch_highland_rune(id)` follows the order stone → wind → fire; a wrong order resets the runes.
  - All three lit records `quest_manager.record_event("solve", "highland_runes")` and opens the caldera seal.
  - The lit state is stored in `_swamp_claims` keys `highland_rune_<id>`.
  - `r7_root.all_runes_lit()` and `r7_root.next_rune()` report it.
  - `_on_quest_started` already records `solve highland_runes` for any quest whose objective targets it when the runes are already lit.
- **Combat:**
  - camps `highland_drake`, `highland_golem`, `highland_cultist`, `highland_wyvern_rider`;
  - elite `highland_flame_warden` (POI `highland_elite`);
  - boss `highland_ancient_dragon` "Rồng Cổ Ignaros", which spawns only when `_dragon_unlocked()` is true: all runes lit AND (no `ch7_boss`, or `ch7_boss` ACTIVE+).

## Story
- Brann is the last Keeper of the Sky Lighthouse flame. He has guarded the last ember here for 300 years.
- The ancient dragon Ignaros once carried the lighthouse's great flame across the sky. When the light faded, Ignaros fell into a cursed sleep inside the volcano and the Ink Mist (Sương Mực) seeped into its dreams.
- The player, "Kẻ Rơi Từ Sao", carries the star fragment. Waking the dragon and freeing it from the Mist lets it carry the flame back to the lighthouse.
- **Ending:** after Ignaros is freed, it flies with Brann's ember to the Sky Lighthouse, which blazes again. The Ink Mist recedes from all regions.
  - Show a big end-of-story banner: "Hải Đăng Thiên Không bừng sáng" (reuse `_show_progress_banner`).
  - Show a short epilogue toast sequence (3 lines, 3 s each).
  - The player can keep playing afterwards (free roam). Set a save flag `story_complete: true`.

## Part A: quests (main, chapter 7, levels 85–100)
1. `ch7_opening` "Cổng Bình Minh"
   - Prerequisite `ch6_epilogue`; set `ch6_epilogue.next = ["ch7_opening"]`.
   - Giver: Aurel (`temple_priest`).
   - Objectives: reach `temple_dawn_gate` (radius 6); reach `highland_dock` (radius 8); talk `highland_keeper`.
2. `ch7_runes` "Ba Đá Rune"
   - Giver: Brann.
   - Objective: `solve highland_runes`. HUD label "Đánh thức ba Đá Rune".
   - The waypoint points at the next rune from `r7_root.next_rune()` (`highland_rune_<id>`).
   - Brann's dialogue tells the player to look at the mural in the camp. Do not give the answer directly.
3. `ch7_warden` "Hộ Vệ Lửa Cổ"
   - Giver: Brann.
   - Objective: kill 1 `highland_flame_warden` (`poi` `highland_elite`).
   - The dialogue warns that it resists fire.
4. `ch7_boss` "Rồng Cổ Ignaros"
   - Giver: Brann.
   - Objectives: reach `highland_caldera` (radius 12); `defeat_boss` `highland_ancient_dragon` (`poi` `highland_caldera`).
5. `ch7_epilogue` "Hải Đăng Bừng Sáng"
   - Giver: Brann.
   - Objective: talk `highland_keeper`.
   - Rewards: big exp/gold for levels 85–100, `aether_shard` ×6, `frag_ignaros_greatsword_ur` ×2, `frag_dragonscale_ring`.
   - `next: []`.
   - When it is REWARDED, run the ending (banner and epilogue toasts, set `story_complete`). Run it only once, and keep the flag across save/load.
- **Side quest** `side_highland_forge` "Lửa Lò Rèn"
  - Giver: Durgan (`highland_smith`); prerequisite `ch7_opening`.
  - Objective: kill 8 `highland_golem`.
  - Reward: gold, `aether_shard` ×2, `frag_dragonscale_charm`.
  - Durgan needs a talk action. Add `_talk_highland_npc` support for him, and make sure quest markers work for both NPCs.
- **Chapter title:** `"7": "Cao Nguyên Rồng Ngủ"`.

## Part B: awakening at level 100
- `class_awakening_100` "Thức Tỉnh: Huyền Thoại"
  - `type: "awakening"`, giver Brann, `min_level` 100.
  - Objectives: kill `highland_ancient_dragon` (any kill counts, including a repeat), then talk Brann.
- Extend tier 5 the same way as tiers 1–4:
  - `CharacterStats` max tier 5 and its bonuses;
  - title "Huyền Thoại";
  - the aura color for tier 5 is radiant white-gold with a stronger glow;
  - the character menu shows "Đã đạt bậc tối đa".

## Tests (headless, exit 0)
- New `tools/chapter7_test.gd`, modelled on `chapter6_test.gd`:
  - the full chain `ch6_epilogue` → `ch7_epilogue`: the dawn gate, the runes through `_touch_highland_rune` including one wrong-order reset, the warden kill, the boss gating before and after `ch7_boss`, and the boss defeat;
  - the solved-before-start case for the runes;
  - the rune waypoint;
  - the ending runs once and `story_complete` survives save/load;
  - the side quest.
- Extend `tools/awakening_test.gd` for tier 5.
- Re-run:
  - `chapter6_test`, `chapter5_test`, `quest_chain_test`, `prototype_smoke`;
  - `highland_region_test`, `highland_combat_test`, `realm_breakthrough_test`, `constellation_test`.
