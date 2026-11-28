# Codex task — Đợt 7: làng Lam Vụ sống động (Hexagon EXTRA + NPC EXTRA)

Đọc mục cuối `docs/HANDOFF.md` + `docs/PLAN_WORLD_MAP.md` mục 6 (NPC). Repo git `main`, KHÔNG commit.
Asset mới (Claude đã chép + import, đều CC0):
- `assets/kaykit/hexagon_extra/`: nhà `building_*_blue.gltf` (townhall, shrine, stables, watchtower, workshop, tent, docks, shipyard, tavern, market, well, windmill, watermill, lumbermill, mine, church…), đồ vật (cart_merchant_blue_accent, cart, wheelbarrow, haybale, trough, trough_long, sack, barrel, crate_*, weaponrack, target, ladder, bucket_*, flag_*, resource_lumber/stone, anchor, boat, boatrack, tent), ngựa `horse_A..G` + `horse_saddle`.
  ⚠ Model Hexagon thiết kế cho ô lục giác nhỏ: đo AABB và scale cho khớp tỉ lệ nhân vật KayKit (~2.2 m) và nhà làng hiện có (tham khảo cách `r0_village_builder.gd` đang scale nhà hexagon FREE).
- `assets/kaykit/adventurers_extra/`: Druid.glb, Engineer.glb, Barbarian_Large.glb (rig Large — `KayKitCharacter` đã tự chọn animation Rig_Large khi tên có "_Large"/"Golem") + texture thay thế `*_texture_alt_A/B/C.png` cho mọi class (knight/mage/ranger/rogue/barbarian/druid/engineer).
NPC chính đã đổi (Claude): Eira = Druid, Bram = Engineer alt A, Hagan = Barbarian_Large (`r0_village_builder.gd` NPC_* consts).

## Quy tắc (như các đợt trước)
Godot 4.7.2, typed, không `:=` với Variant, không trộn tab/space, `--import` khi thêm class_name; không chạy Godot có cửa sổ; test headless có timeout; sao lưu `.plans/backup-before-codex-wave7/`; tiến độ `.plans/codex-progress-wave7.md`; không hỏi lại; thay đổi ngoài phạm vi = Claude → giữ nguyên, làm tiếp; KHÔNG ghi đè file asset gốc.

## A. Bố cục làng (giữ đường chính, quảng trường, cổng bắc, POI quest hiện có)
- Thêm nhà/công trình EXTRA hợp lý: tháp canh hai bên cổng bắc (nhìn ra Rừng Lam Vụ), tòa thị chính ở quảng trường, đền thờ nhỏ (shrine) — điểm lưu/hồi máu, chuồng ngựa + 2–3 ngựa (idle, không cưỡi), xưởng (workshop) cạnh lò rèn Hagan, quán trọ (tavern) có bàn ghế ngoài trời (KayKit furniture), giếng giữa làng, cối xay gió ở rìa ruộng (haybale, wheelbarrow, sack).
- Xe hàng thương nhân (cart_merchant) đặt cạnh Bram; giá vũ khí (weaponrack) + target cạnh Hagan; thùng/ sọt rải tự nhiên.
- Không chặn đường đi chính/NPC; collision đơn giản (box) cho nhà/xe; prop nhỏ không collision. Gộp MultiMesh cho prop lặp (barrel/crate/sack/haybale) như cách R1/hầm đã làm. Draw call cảnh làng ≤ 150.
- Cập nhật `data/world/regions.json` (POI mới: shrine, stables, tavern, townhall, well) để bản đồ/minimap hiện icon; chụp lại ảnh bản đồ làng do Claude làm (chỉ cần tool `render_world_map` chạy được).

## B. 12–15 NPC làng (plan mục 6)
- Ngoài Eira/Bram/Hagan, thêm 9–12 NPC phụ, KHÔNG dùng nguyên model+texture mặc định của 5 class người chơi: dùng Druid/Engineer/Rogue (không hood)/Barbarian/Knight/Mage/Ranger với **texture alt A/B/C**, scale trẻ em ×0.75, phụ kiện (mũ/giỏ/búa/cần câu/xô từ hexagon_extra, furniture, rpg tools, resources) để phân biệt rõ.
- Mỗi NPC có hoạt động tại chỗ bằng animation KayKit sẵn có (General/MovementBasic/Simulation/Tools nếu có trong `assets/kaykit/animations`): gác cổng (đứng nghiêm, đi tuần ngắn), thợ cày quét sân, trẻ con chạy vòng quanh giếng, người ngồi quán (Sit nếu có), lính tập bắn bia, người chăm ngựa, người kéo xe… Đi tuần dùng đường điểm đơn giản, tránh chặn người chơi (nhường đường/đi xuyên nhẹ).
- Bong bóng câu nói ngắn (Label3D cozy) khi người chơi đi ngang trong 4 m, xoay vòng 2–3 câu/NPC, thay đổi theo tiến độ quest (đọc QuestManager: trước/sau hạ boss chương 1). Viết câu tiếng Việt ngắn, hợp bối cảnh Lam Vụ.
- `tools/monster_asset_test.gd` (đã có kiểm trùng NPC/class/quái): mở rộng để quét CẢ NPC phụ — không NPC nào trùng tổ hợp (model+texture) với class người chơi; không quái nào trùng NPC.
- Hiệu năng: NPC dùng `CharacterMesh` gộp mesh như quái; NPC xa > 25 m dừng animation (`AnimationPlayer` pause) để tiết kiệm.

## C. Âm thanh làng (AudioManager đã có, dùng `Sfx.at/ui` trong `prototype/sfx.gd`)
- Tiếng môi trường nhẹ gắn vào công trình: búa rèn (impactMetal_light lặp ngẫu nhiên 2–5 s) ở lò rèn, nước giếng/máng (ít), ngựa (nếu không có file thì bỏ). Khai báo sự kiện mới trong `data/audio.json` từ file Kenney đã có trong `assets/audio/sfx/`.

## D. Tool + test
- `tools/_review_village.gd` (KHÔNG chạy — Claude chạy có cửa sổ): 6 góc làng (cổng bắc, quảng trường, lò rèn+xưởng, chuồng ngựa, quán trọ, giếng) + in Performance draw calls.
- `tools/village_npc_test.gd` (headless): đủ ≥ 12 NPC, không NPC nào đứng trên đường chính chặn lối (raycast/khoảng cách), câu nói hiện khi lại gần và đổi theo quest, NPC xa pause animation.
- Kiểm tra cuối: `prototype_smoke`, `village_npc_test`, `monster_asset_test`, `quest_chain_test`, `world_map_test`, `world/world_stream_test`, `audio_test`, `prototype_entry_test`, `character_profile_test`, `dungeon_flow_test`. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 7". Kết quả cuối ghi file -o.
