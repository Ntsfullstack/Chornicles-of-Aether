# Codex wave 18b: Chapter 3 ending and Chapter 4 "Đỉnh Tinh Tú" quest chain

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
- **TABS:** `prototype/rpg/character_stats.gd`, `prototype/rpg/item_db.gd`, `prototype/rpg/enemy_db.gd`. **SPACES:** everything else, including new files. Never mix.
- Typed GDScript, no `:=` with Variant.
- Back up files you edit to `.plans/backup-before-codex-wave18b/`.
- Do NOT edit:
  - `prototype/world/regions/r4_*`, `world/*`, `tools/world/*`;
  - `tools/model_forge.gd`, `assets/custom/*`;
  - `data/world/regions.json`.
  Claude owns these files and is building the R4 NPCs and the mirror puzzle right now (API below).
- Western fantasy wording only (no wuxia / luyện đan terms).

## Context
- Quests live in `data/quests.json` and are run by `prototype/rpg/quest_manager.gd`.
  - Objective types: `talk` (by POI `target` → name), `reach`, `kill` (`archetype` or `tag`), `collect`, `clear_dungeon`, `defeat_boss`.
  - A quest becomes available via `prerequisites`, and `next` auto-starts main quests (`reward()`).
- Story gaps today:
  - `ch2_opening` and `ch3_swamp_opening` are single-step with `next: []`.
  - The R3 boss `swamp_root_mother` never calls `quest_manager.record_boss_defeat`. Only `aether_guardian` does (`prototype_main.gd` ~2863).
  - The chapter banner in `_on_chapter_started` always says "Hải Đăng Tắt Lửa".
- HUD objective text: `_objective_label` in `prototype_main.gd` (~2084). Reach names are hard-coded there; extend it with a fallback that uses the POI `name` from `world_data.poi(target)`.
- NPC talk flow: `_talk_to_quest_npc(npc_name, fallback)` and `_npc_quest`. The swamp example is `_talk_swamp_elf`.

## Claude's R4 API (being added now in `r4_peak_builder.gd`; use it, don't edit it)
- **NPCs.** POIs `peak_scout` "Trinh Sát Bren" (guardpost) and `peak_scholar` "Học Giả Orin" (ruins).
  - The builder appends them to `npcs` with `"npc_name": <poi name>` and `"action": Callable(host, "_talk_peak_npc").bind(id)`.
  - **You implement** `func _talk_peak_npc(id: String) -> void` in `prototype_main.gd`. It calls `_talk_to_quest_npc(name, fallback)`; the fallback shows a short ambient line per NPC.
- **Mirror puzzle** at the ruins (POI `peak_mirrors`). The player rotates 3 mirrors until a light beam hits the star gate crystal. The builder exposes:
  - `signal mirrors_solved`
  - `var mirror_solved: bool`
  - `func set_mirrors_solved(value: bool) -> void` (restore from save, no signal)
  - `func set_summit_seal(open: bool) -> void` (a glowing star-seal dome over the summit arena; visual only)
- **In `prototype_main.gd`:**
  - connect `r4_root.mirrors_solved` to `_on_peak_mirrors_solved()`, which records `quest_manager.record_event("solve", "peak_mirrors")`, shows a toast and saves;
  - save and load `peak_mirrors_solved`;
  - when a quest that has a solve objective starts while the puzzle is already solved, record it immediately (same trick as `side_forge_ore` + ore count).

## A. New objective type `solve`
- `quest_manager._matches`: `type == "solve"` matches `target`.
- HUD label for `solve`: "Giải câu đố %s" with the POI name.

## B. Chapter 3 ending
- `ch3_swamp_boss` "Mẫu Thụ Mục Rữa": main quest.
  - Prerequisite: `ch3_swamp_opening`. Wire it into `ch3_swamp_opening.next`.
  - Objective: `defeat_boss` `swamp_root_mother`.
  - Rewards: exp/gold in line with ch3.
- `ch3_after_boss`: talk to the elf guide.
  - Dialogue: the elf mentions star lights / bells on the northern peak beyond the R1 north pass.
  - `next: ["ch4_opening"]`.
- Call `quest_manager.record_boss_defeat(archetype_id)` for the R3 and R4 overworld bosses when they die (find the boss death path near `_roll_regional_loot` / line ~1402).

## C. Chapter 4 "Đỉnh Tinh Tú" (main, chapter 4)
Story outline (write the Vietnamese dialogue, 1–3 short lines per field):
- **Hook.** The Star Keeper, an ancient guardian of the observatory, woke up when the Aether Guardian fell. Since then the sky-mirrors have gone dark, and cold winds pour down the mountain.
- **Characters.**
  - Bren is a scout from the village garrison stationed at the abandoned guardpost.
  - Orin is an old astronomer-scholar who reads the ruins.
- **Ending.** Defeating the Star Keeper calms the wind. Orin finds a star chart pointing to the next land. Tease chapter 5 in one line, without naming new mechanics.

Quests:
1. `ch4_opening` "Tiếng Chuông Trên Đỉnh"
   - Prerequisite: `ch3_after_boss`.
   - Objectives: reach `peak_gate` (radius 9), then talk to `peak_scout`.
2. `ch4_guardpost` "Trạm Gác Lạnh Giá"
   - Objectives: kill 3 `peak_hunter` and 2 `peak_golem`.
   - Giver and turn-in: Bren.
   - Reward includes `potion_warmth` ×2 (check that the id exists in `food_treasure.json`).
3. `ch4_ruins` "Học Giả Ở Tàn Tích"
   - Objectives: reach `peak_ruins`, talk to `peak_scholar`.
4. `ch4_mirrors` "Gương Của Người Xưa"
   - Objective: `solve` `peak_mirrors`.
   - Giver: Orin. The dialogue hints: "xoay gương để dẫn ánh sáng tới viên pha lê trên cổng sao".
5. `ch4_bronze` "Hộ Vệ Đồng Thức Giấc"
   - Objective: kill 1 `peak_bronze_guard`.
   - Hint in the dialogue: break its armor with an elemental reaction.
6. `ch4_summit` "Người Giữ Sao"
   - Objectives: reach `peak_observatory`, `defeat_boss` `peak_star_keeper`.
7. `ch4_epilogue` "Bản Đồ Sao"
   - Objective: talk to Orin.
   - Reward: a solid chunk of exp and gold, `aether_shard` ×3, plus one fragment of a starstone piece (`frag_star_ring`) via items if the reward pipeline supports item ids.
   - `next: []`.

Levels and rewards should scale from ch3 (R4 levels 42–56).

## D. Gating
- **Boss gating.** The overworld boss `peak_star_keeper` must not spawn until `ch4_summit` is ACTIVE, COMPLETED or REWARDED. Old saves that already killed it are fine.
  - Find the spawn eligibility function (`_overworld_spawn_eligible` or the boss camp spawn).
  - Call `r4_root.set_summit_seal(open)` whenever that state changes (on load, on quest start).
- **Bronze guard** spawns normally (no gating).

## E. Chapter banner
- Add `"chapters": {"1": "...", "2": "Hải Đăng Tắt Lửa", "3": "Sương Mực Trỗi Dậy", "4": "Đỉnh Tinh Tú"}` to `quests.json`, and give ch1 a fitting title.
- `QuestManager` loads it (`chapter_title(n)`), and `_on_chapter_started` uses it.

## F. Quest markers
- Make sure the tracked-quest waypoint / marker works for the new reach and talk targets in R4.
  - Talk targets use POI positions.
  - Check `objective_position` and any map marker code.
- `_overworld_waypoint` already handles `peak_gate`.

## Tests (headless, exit 0)
- New `tools/chapter4_test.gd` drives a QuestManager plus fake events through the whole chain:
  - `ch3_swamp_opening` → … → `ch4_epilogue`;
  - the `solve` objective;
  - the solved-before-start case;
  - chapter titles;
  - every talk target POI exists in `regions.json`;
  - every archetype in kill objectives exists in `archetypes.json`.
- Re-run:
  - `quest_chain_test`, `prototype_smoke`, `peak_combat_test`;
  - `fragment_test`, `fishing_test`, `alchemy_test`.
- If `prototype_smoke` fails because `_talk_peak_npc` or the builder API isn't there yet, report it. Do not stub inside `r4_peak_builder.gd`.
