# Codex task — Đợt 14: nền tảng cấp 100 (tiến trình, bộ kỹ năng lớn, dải cấp theo vùng) + áp dụng các pack chưa dùng + vùng R3

Người dùng: "level người chơi có thể đến cấp 100, nên gameplay, bộ skill cần nhiều, đa dạng và world map đủ lớn, đủ nhiều để cover hết. Áp dụng hết các pack mới; kiểm tra stylized megakit, modular character outfit, fantasy race, bestiary… đã được dùng chưa."
Repo git `main` (đã có remote, KHÔNG commit/push). Đọc `docs/HANDOFF.md` (mục đợt 11–13), `docs/PLAN_WORLD_MAP.md`. Sao lưu `.plans/backup-before-codex-wave14/`, tiến độ `.plans/codex-progress-wave14.md`.
Đây là đợt 1/3 của lộ trình cấp 100 — đợt sau làm R4–R5, rồi R6–R7. Viết lộ trình vào `docs/PLAN_LV100.md` (mục A) trước khi code.

## A. Lộ trình + dữ liệu tiến trình cấp 1–100 (`docs/PLAN_LV100.md` + data)
- Dải cấp vùng (gợi ý, chỉnh nếu thấy cần):
  | Vùng | Cấp | Pack chủ đạo |
  |---|---|---|
  | R0 Làng | hub | Medieval Village MegaKit (nâng cấp nhà), Fantasy Props |
  | R1 Rừng Lam Vụ | 1–15 | Stylized Nature, KayKit forest |
  | R2 Bờ Biển Hải Đăng | 15–28 | Hexagon EXTRA, Pirate Kit, Fishing village pack |
  | **R3 Đầm Lầy Sương Mực** (đợt này) | 28–42 | lowpoly_packs/CementeryPack + TreesPack + RocksPack, Halloween, Stylized Nature (DeadTree), Animated Monster Pack (Bat/Slime/Skeleton) |
  | R4 Đỉnh Tinh Tú | 42–56 | Modular Temple (đài quan sát/tàn tích), RocksPack |
  | R5 Quần Đảo Hải Tặc | 56–70 | Pirate Kit (tàu, đảo, cọ, cướp biển, cá mập, xúc tu) |
  | R6 Thánh Điện Nhật Nguyệt | 70–85 | Modular Temple (puzzle conduit, cờ/thảm Nhật–Nguyệt–Sao) |
  | R7 Cao Nguyên Phương Đông | 85–100 + endgame | lowpoly_packs/Asian_Pack, Animated Monster Pack Dragon (boss cuối) |
- Dungeon/map phụ mỗi vùng ≥ 1 (đợt sau), boss vùng, boss thế giới tuần.
- Đường cong EXP tới 100 (`CharacterStats.exp_to_next`): thời gian chơi mục tiêu ~40–60 giờ; bảng giá trị in vào plan. Chỉ số theo cấp (HP/ATK/DEF) không bùng nổ: dùng công thức mềm + trang bị/tinh luyện chiếm phần lớn sức mạnh lớn.
- Quái theo cấp vùng: `enemy_db`/archetypes có `level` theo vùng + biến thể elite; sát thương/HP scale theo cấp; chênh lệch cấp ≥ 8 thì giảm sát thương gây ra (khuyến khích đi đúng vùng). Map tier vũ khí RPG 1–7 vào dải cấp (tier N ≈ cấp 1 + 14·(N-1)).
- Bậc thăng cấp lớp ("chuyển chức") ở cấp 20/40/60/80/100: mỗi mốc mở 1 nhánh kỹ năng + danh hiệu + hiệu ứng aura (dùng BinbunFX). Quest thăng cấp ngắn ở cấp 20 làm đầy đủ; các mốc sau tạo dữ liệu + điều kiện (quest đầy đủ ở đợt sau).
- Save cũ: nhân vật giữ cấp/EXP, kỹ năng cũ map sang cây mới (không mất điểm).

## B. Bộ kỹ năng lớn và đa dạng (`prototype/rpg/skill_db.gd` + data, `character_menu.gd` tab Kỹ năng)
- Hiện có 29 kỹ năng, `SkillDB.MAX_LEVEL = 5`. Nâng lên: mỗi lớp/nhân vật chơi được (lyra, kael, nyx, … — kiểm tra danh sách thật) có **cây kỹ năng ~18–22 nút**: 8–10 chủ động (2 ô kỹ năng + tối thượng chọn từ pool), 8–10 bị động, 2–3 tối thượng. Mở dần theo cấp 1→100 và theo bậc chuyển chức. Kỹ năng lv tối đa 10; điểm kỹ năng/cấp.
- Đa dạng thật về cơ chế, không chỉ đổi số: lướt/dịch chuyển, chuỗi combo, đặt bẫy/totem, triệu hồi, khiên/phản đòn, kéo/đẩy/hất tung, vùng sát thương duy trì, buff đội, phản ứng nguyên tố (dùng `rpg/elements.gd`: khi trúng mục tiêu mang dấu hành khác → phản ứng), đổi tư thế (stance), tích nộ/năng lượng riêng lớp.
- Mỗi kỹ năng có VFX riêng từ BinbunFX/beam/magic_projectiles/muzzle_flash/portal + Kenney particles (không 2 kỹ năng cùng recipe VFX), anim KayKit phù hợp vũ khí, icon (có sẵn `assets/icons/game-icons` hoặc ô màu + glyph nếu thiếu).
- UI cây kỹ năng: nút, đường nối, khoá theo cấp, preview mô tả số liệu theo level, nút học/nâng, gán ô. Mobile ngang, chạm dễ, cuộn được.
- Test `tools/skill_tree_test.gd`: mỗi lớp ≥ 18 kỹ năng, mở đúng mốc cấp, không trùng recipe VFX, mọi kỹ năng chủ động thi triển được không lỗi (headless), save/load điểm kỹ năng, migrate save cũ.

## C. Áp dụng các pack chưa dùng (Claude đã chép + import, xem ảnh mẫu `tools/_review_newprops.gd`)
Hiện trạng kiểm tra: **Modular Character Outfits** (`assets/quaternius/outfits_fantasy`) CHƯA dùng trong game; **Fantasy Races** chỉ dùng Orc_Male (orc_chief) — Elf_Male/Elf_Female/Orc_Female chưa dùng; Bestiary (Imp, Puglin) đã dùng; Stylized Nature dùng ở R1/R2; Animals dùng 4/12 (Cow, Horse, Horse_White, Donkey, Alpaca, Husky, ShibaInu, Deer chưa dùng).
Pack mới (đường dẫn trong `assets/`):
- `quaternius/medieval_village/` (Medieval Village MegaKit, CC0: tường gỗ/gạch/vữa, mái, cửa, ban công, cửa sổ, cây leo, cầu thang, hàng rào, cổng sắt — modular) → nâng cấp nhà R0 làng (thay vài nhà Hexagon bằng nhà ghép modular lớn hơn: quán trọ 2 tầng, nhà trưởng làng, lò rèn có mái ngói) giữ draw call ≤ 150 (gộp mesh tĩnh theo texture như `_batch_static_scenery`).
- `quaternius/fantasy_props/` (CC0: đe, bao, cờ treo, thùng, sách, nến, nồi, xe đẩy, khiên, kệ, bình…) → nội thất/đạo cụ làng, quán trọ, lò rèn, trại sơn tặc, dungeon.
- `quaternius/pirate/` (CC0: nhân vật Anne, Barbarossa, Henry, Mako, Shark, Sharky, Skeleton(+Headless), Tentacle + tàu, đảo đá, cọ, rương vàng, đại bác, súng, kiếm cong) → thay placeholder pháo đài hải tặc R2: quái hải tặc mới (đủ archetype: cướp biển kiếm cong, xạ thủ súng hoả mai, người cá mập, xúc tu biển từ nước, thuyền trưởng Barbarossa làm boss phụ thay/cùng coast_captain) với chiêu khớp vũ khí (theo quy ước `weapon_kind`/`requires_weapon` đợt 13); NPC Anne/Henry ở làng chài; tàu + cọ + rương vàng trang trí.
- `quaternius/monsters_animated/` (FBX có anim: Bat, Dragon, Skeleton, Slime; CC0) → Dơi + Slime cho R3, Dragon làm boss cuối R7 (đợt sau; đợt này tạo archetype + test model load + anim).
- `quaternius/modular_temple/` (OBJ + .mtl: tường/cột/sàn/ban công/cầu thang, puzzle conduit/lever/track) → tàn tích nhỏ trong R3 và chuẩn bị bộ ghép cho R4/R6 (helper ghép module).
- `lowpoly_packs/` — mỗi file là MỘT scene chứa nhiều model đặt hàng ngang: `VillagePack/VillagePack.glb`, `Fishing_village_pack/fishing_village_pack.glb`, `CementeryPack/CementeryPack.glb`, `TreesPack/TreesPack.glb`, `RocksPack/RocksPack.glb`, `Asian_Pack/AsianPack.glb`, `Medieval_Pack/medieval_village_pack.dae` (dae thiếu texture "Untitled.00x.png" → dùng ColorPalette*.png cho material, hoặc bỏ nếu không sửa được). Viết tool tách theo node con thành từng `PackedScene` riêng (`assets/lowpoly_packs/<pack>/split/*.tscn`, KHÔNG sửa file gốc) + catalog JSON (tên, AABB). Fishing village → làng chài R2; Cementery/Trees/Rocks → R3; Asian → R7 (đợt sau).
- **Outfits** → NPC đa dạng (ghép Body/Arms/Legs/Feet/Head trên rig chung của pack, Peasant/Ranger nam nữ) cho dân làng R0/R2/R3 và người chơi xem thử ở menu nhân vật nếu rig tương thích; **Elf_Male/Elf_Female** → NPC tộc Elf (người dẫn đường R3, thương nhân); **Orc_Female** → quái/thủ lĩnh orc nữ (archetype mới, chiêu riêng); **Animals** còn lại → động vật thả ở làng/trang trại R2 (bò, ngựa, lừa, alpaca, chó), Deer → R1/R3 động vật hoang (chạy khi lại gần).
- Mọi model: scale khớp nhân vật KayKit (~2.2 m), shader toon chung (`KayKitCharacter.apply_toon`), collision cho vật lớn, gộp MultiMesh/mesh tĩnh.
- Ghi `assets/CREDITS.md` các pack mới (Quaternius CC0; lowpoly_packs + modular_temple: "nguồn/giấy phép cần xác nhận").
- Tool review `tools/_review_wave14.gd` (KHÔNG chạy — Claude chạy): làng nâng cấp, pháo đài hải tặc, R3 4 góc, NPC outfits/elf, cây kỹ năng UI, quái mới.

## D. Vùng R3 Đầm Lầy Sương Mực (cấp 28–42, theo `docs/PLAN_WORLD_MAP.md` §2)
- 140×140 m, phía TÂY R1 (nối qua lối mòn rừng, mở sau chương 2 / cấp ≥ 26 có barrier + gợi ý). Pipeline như R1/R2 (heightmap/splat/scatter, chunk 32 m, `WorldStreamer`, `region_report`, nước toon cho đầm lầy màu xanh rêu/đục, sương dày tím-xanh).
- Nội dung: nhà sàn giáo phái, cây chết khổng lồ (mốc nhìn từ xa), nghĩa địa đầm lầy (CementeryPack), tàn tích đền nhỏ (modular_temple), 3 trại quái, 1 tinh anh lang thang, boss vùng "Mẫu Thụ Mục Rữa" hoặc tương tự (dùng model sẵn có ghép), rương 8–12, 3 điểm lưu, NPC Elf dẫn đường + quest chương 3 mở đầu (`data/quests.json`, nối chuỗi tự động như các chương trước).
- Quái R3 (≥ 8 archetype mới, cấp 28–42): dơi (Bat), slime đầm (Slime anim pack + màu), xương đầm lầy, giáo đồ, orc nữ, người cây mục, ếch/độc (dùng model có sẵn nếu hợp)… mỗi loại chiêu riêng khớp vũ khí, VFX hành Thổ/Ám/Mộc.
- Bản đồ: tab R3 + sương khám phá + minimap; save R3.
- Test: `tools/world/swamp_stream_test.gd` (đi R1→R3 không kẹt/không rơi), mở rộng `region_report` cho R3, draw call ≤ 150 mỗi góc review, ≤ 12 quái hoạt động.

## Quy tắc
typed, không `:=` với Variant, KHÔNG trộn tab/space (file TAB: cozy_theme, character_db, skill_db, kaykit_character, enemy_db, audio_manager; còn lại SPACE), `godot --headless --path . --import` sau khi thêm class_name/asset, test headless có timeout (`perl -e 'alarm 300; exec @ARGV' godot --headless ...`), KHÔNG chạy Godot cửa sổ, không hỏi lại, KHÔNG ghi đè asset gốc. Godot exit 0 cả khi script không tồn tại — kiểm tra file tồn tại.
Nếu không kịp hết, ưu tiên: A → B → C (pirate, outfits/elf, animals, fantasy_props, medieval_village) → D; ghi rõ phần còn lại trong kết quả.
Kiểm tra cuối (`tools/`): prototype_smoke, skill_tree_test (mới), class_runtime_skill_test, character_profile_test, profile_runtime_test, enemy_skill_variety_test, enemy_weapon_skill_test, enemy_archetype_test, enemy_nameplate_test, combat_balance_test, monster_asset_test, world_stream_test, world/coast_stream_test, world/stream_escape_test, world/swamp_stream_test (mới), region_report, quest_chain_test, world_map_test, village_npc_test, weapon_forge_test, treasure_loot_test, food_cooking_test, dungeon_flow_test. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 14". Kết quả cuối ghi file -o.
