# Codex wave 20b: Chapter 5 "Quần Đảo Hải Tặc" quest chain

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
- Back up files you edit to `.plans/backup-before-codex-wave20b/`.
- Do NOT edit:
  - `prototype/world/regions/*`, `world/*`, `tools/world/*`;
  - `data/world/regions.json`, `tools/model_forge.gd`, `assets/*`.
- Keep Claude's R5 functions in `prototype_main.gd` unchanged: `_take_ferry`, `_isles_unlocked`, `_use_isles_shrine`, `_talk_isles_npc`, `_claim_isles_chest`, `_pick_sea_chart`, `_kraken_unlocked`.
- Western fantasy wording only, no wuxia terms.
- Follow exactly how chapter 4 was built: `data/quests.json` `ch4_*`, `quest_manager.gd` (objective types, `chapters` titles, `talk_target`, the reach-before-talk rule for chapter ≥3), `prototype_main.gd` `_objective_label`, `_quest_target`, `_on_quest_started` (the `peak_mirrors` solved-before-start trick), and `tools/chapter4_test.gd`.

## What already exists (built by Claude)
- **Region `r5_isles`** (see the `regions.json` POIs):
  - places: `isles_dock`, `isles_port`, `isles_palm`, `isles_skull`, `isles_lagoon`, `isles_boss` (beach arena);
  - NPC POIs: `isles_captain` "Thuyền Trưởng Mira" and `isles_cartographer` "Nhà Vẽ Bản Đồ Tobin". Both use `_talk_isles_npc`, which calls `_talk_to_quest_npc`.
  - R2 NPC `coast_ferry` "Thuyền Phu Rook": talking to him goes through `_talk_to_quest_npc(name, fallback = _take_ferry("to_isles"))`. The ferry opens once `ch4_summit` is REWARDED or `ch4_epilogue` is not LOCKED.
- **Sea chart pieces:**
  - 3 pickups at POIs `isles_chart_1` (palm isle beach), `isles_chart_2` (below the fort), `isles_chart_3` (atoll east ring);
  - item `sea_chart_piece` "Mảnh Hải Đồ";
  - `_pick_sea_chart(id)` adds the item and calls `quest_manager.record_collect("sea_chart_piece")`;
  - taken ids are stored in `_swamp_claims` (key = POI id).
- **Combat** (wave 20a):
  - archetypes `isles_deckhand`, `isles_bomber`, `isles_sharkman`, `isles_gunner`, `isles_tentacle`;
  - elite `isles_ironbeard` (fort);
  - boss `isles_kraken`. It is already gated by `_kraken_unlocked()`: it spawns only when quest `ch5_kraken` is ACTIVE/COMPLETED/REWARDED (or when that quest does not exist).
  - `record_boss_defeat("isles_kraken")` is already called.
- Chapter title "5" may be missing from `quests.json` `chapters`: add `"5": "Quần Đảo Hải Tặc"`.

## Story (write the Vietnamese dialogue, 1–3 short lines per field)
- Orin's star map from chapter 4 points at a **"Sao Chìm"**: a fallen star resting under Vịnh Xác Tàu. The player is "Kẻ Rơi Từ Sao" (chapter 1), so it matters to them.
- **Ironbeard's pirates** stole Tobin's sea chart, tore it into three, and hid the pieces across the isles. They want the star's power.
- The **Kraken** (Bạch Tuộc Vực Sâu) coils around the sunken star and drags ships down.
- **Ending:** the Kraken falls. The sunken star glows and shows a vision of a temple of sun and moon. Tease chapter 6, "Thánh Điện Nhật Nguyệt", in one line.

## Quests (main, chapter 5)
1. `ch5_opening` "Hải Đồ Của Orin"
   - Prerequisite: `ch4_epilogue`. Set `ch4_epilogue.next = ["ch5_opening"]`.
   - Giver: Rook.
   - Objectives, in this order: talk `coast_ferry`; reach `isles_port` (radius 8); talk `isles_captain`.
2. `ch5_tobin` "Nhà Vẽ Bản Đồ"
   - Giver: Mira.
   - Objective: talk `isles_cartographer`.
3. `ch5_charts` "Ba Mảnh Hải Đồ"
   - Giver: Tobin.
   - Objective: `collect` `sea_chart_piece` ×3.
   - The quest marker / waypoint must point to the **first chart POI not yet taken** (`isles_chart_1..3` not in `_swamp_claims`). Add this to `_quest_target`, the same way `aether_trace` is special-cased.
   - **Picked-before-start:** when this quest starts and the player already holds charts, record that count immediately.
4. `ch5_ironbeard` "Thuyền Phó Râu Sắt"
   - Giver: Mira.
   - Objective: kill 1 `isles_ironbeard`, with `"poi": "isles_skull"`.
   - The dialogue hints that fire breaks his armor.
5. `ch5_kraken` "Bạch Tuộc Vực Sâu"
   - Giver: Tobin.
   - Objectives: reach `isles_boss` (radius 9), then `defeat_boss` `isles_kraken` (`"poi": "isles_boss"`).
   - The boss only appears once this quest is ACTIVE: the gating already exists. Check it works.
6. `ch5_epilogue` "Ngôi Sao Chìm"
   - Giver: Tobin.
   - Objective: talk `isles_cartographer`.
   - Rewards: solid exp/gold for levels 56–70, `aether_shard` ×3, `frag_ember_blade_ur` ×2, `frag_coral_ring`.
   - `next: []`.
- **Side quest** `side_isles_deckhands` "Dọn Bến Gió Muối"
  - Giver: Mira. Prerequisite: `ch5_tobin`.
  - Objective: kill 6 `isles_deckhand`.
  - Reward: gold plus `potion_*` if suitable.
- Scale rewards from chapter 4 (R5 levels 56–70).
- HUD labels must read naturally: "Nhặt Mảnh Hải Đồ 1/3", "Hạ Thuyền Phó Râu Sắt", "Hạ Bạch Tuộc Vực Sâu". Check `_objective_label` for `collect` without a target POI.
- After talking to Rook in `ch5_opening`, the ferry should still work when the player presses his talk button again: the fallback `_take_ferry` runs when he has no pending quest dialogue. Verify this.

## Tests (headless, exit 0)
- New `tools/chapter5_test.gd`, modelled on `chapter4_test.gd`:
  - drive the whole chain from `ch4_epilogue` to `ch5_epilogue`: talks, reach, 3 chart pickups through `_pick_sea_chart`, kill Ironbeard, Kraken gating before/after `ch5_kraken`, the boss defeat, rewards;
  - charts picked before the quest starts count immediately;
  - the waypoint moves to the next untaken chart;
  - save/load keeps the taken charts hidden and the quest progress;
  - every talk target POI exists, and every archetype exists.
- Re-run:
  - `chapter4_test`, `quest_chain_test`, `prototype_smoke`;
  - `isles_combat_test`, `fragment_test`.
