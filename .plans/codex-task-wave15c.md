# Codex wave 15c: R3 Đầm Lầy polish (small task)

Godot 4.7.2. Commit `3aff4a1` already has your earlier R3 work (mossy ground, channels, dead trees, boardwalks, fog). Only polish is left. Do NOT redo what exists.

## Token rules (mandatory)
- Do not `cat` whole files or docs. Use `rg -n <pattern> <file> | head -40` and `sed -n 'A,Bp'` with ≤80 lines.
- Every shell command that can print a lot ends with `| head -60` (or `tail`).
- Godot tests: `perl -e 'alarm 240; exec @ARGV' godot --headless --path . --script res://tools/X.gd 2>&1 | grep -E "^\[|SCRIPT ERROR|Parse Error|FAIL" | head -20; echo rc=$?`
- Do not read docs/HANDOFF.md, docs/PLAN_PROGRESSION.md or skills. Everything you need is here.
- No progress file; write the final summary (Vietnamese, ≤30 lines) to the -o file.

## Code rules
- Files you touch use SPACES (r3_layout.gd, r3_swamp_builder.gd, r1_forest_builder.gd, gen_r3_chunks.gd, gen_r1_maps.gd). character_stats.gd uses TABS. Never mix.
- Typed GDScript, no `:=` with Variant.
- `r3_layout.height()` is the single source of terrain height; rebake with `godot --headless --path . --script res://tools/world/gen_r3_chunks.gd`. Keep edge-chunk clipping.

## Files
- `prototype/world/regions/r3_layout.gd` (POIs, height, BOUNDS, GATE_Z)
- `prototype/world/regions/r3_swamp_builder.gd` (props, landmarks, water)
- `tools/_review_swamp.gd` (windowed shots + draw calls + triangles)

## Tasks
1. **Grey slab at the gate.** Shot `01_cong_dam` (player at (-82,0,-80)) shows a huge flat grey-blue untextured slab on the R1 side. Find its source (likely the R1 terrain edge/skirt or a cliff mesh near x≈-78) and fix it: textured cliff, or hide it behind trees/rock.
2. **Ruined temple** at the `den_co` POI: currently a single pillar. Build a small ruin from `assets/quaternius/modular_temple` (floor, 4–6 broken columns, stairs, one arch), partly sunk with moss tint. Collision on columns.
3. **Elf camp** (`trai_1`, `tinh_linh_elf`): add 3 tents and a campfire. Make sure the Elf NPCs are actually visible there (check they spawn in R3). Lanterns already exist.
4. **Height variation:** the ground is still flat. Add low hummocks (0.3–1.2 m) and slightly sunken areas around pools in `height()`. Do not create slopes > 35° or stuck spots. Rebake.
5. **Water rim:** the white foam outline on pools is too thick and bright. Make it about half as wide and tint it pale green-grey.
6. **Triangles:** shots report ~700k triangles. Find the biggest contributors (print the top 5 MeshInstance/MultiMesh by triangle count in one shot) and reduce them: LOD/visibility range, lower-poly tree variants, smaller far instances. Target ≤ 350k per shot. Draw calls must stay ≤ 150.
7. **HUD:** the "KHINH CÔNG" label overflows its round button. Shrink the font or wrap it so it fits (`prototype/action_button.gd`).

## Tests (all must exit 0)
- world/swamp_stream_test, swamp_escape_test, world/stream_escape_test, trial_fire_seal_test, martial_cast_test
- Run `godot --path . --resolution 1280x720 --script res://tools/_review_swamp.gd -- /tmp/sw15c 2>&1 | grep review_swamp`, and report draw calls and triangles per shot in the summary.
