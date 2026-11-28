# Codex task — Đợt 6: asset quái mới bằng ghép mảnh (không trùng NPC / class người chơi)

Người dùng: "cần tạo ra asset nhân vật mới từ asset cũ chứ đừng dùng lại rồi đổi màu" — "như thế bị trùng với npc, asset quái ý".
Hiện trạng: quái người (bandit_axe = Barbarian, bandit_archer = Ranger, bandit_knife = Rogue_Hooded, cultist = Mage, fallen_knight = Knight, bandit_captain = Barbarian…) dùng NGUYÊN model của class người chơi/NPC, chỉ nhuộm màu (`prototype/shaders/enemy_recolor.gdshader`, `prototype/vfx/enemy_look.gd`, `data/enemies/archetypes.json`). Quái xương cũng chỉ là 4 model xương nhuộm/scale.
Đọc `docs/HANDOFF.md` (mục cuối) và `docs/PLAN_WORLD_MAP.md` mục 5.

## Dữ kiện kỹ thuật (Claude đã kiểm)
- Mọi nhân vật KayKit (adventurers: Knight, Barbarian, Mage, Ranger, Rogue, Rogue_Hooded; skeletons: Minion, Warrior, Rogue, Mage) dùng CHUNG bộ xương 23 bone, mesh chia mảnh rời skin vào Skeleton3D: `*_Head`, `*_Body`, `*_ArmLeft/Right`, `*_LegLeft/Right`, `*_Cape/Cloak`, `Knight_Helmet`, `Knight_HelmetVisor`, `Barbarian_BearHat`, `Mage_Hat`, `Ranger_Quiver`, `RogueHooded_Mask`, `Skeleton_*_Helmet/Hat` (gắn bone head), `Skeleton_*_Eyes/Jaw/Skull`. Mỗi mảnh có texture atlas riêng của model gốc → ghép mảnh khác model vẫn giữ đúng texture.
- Props: `assets/kaykit/adventurers/props` (khiên badge/round/spikes/square, kiếm/rìu 1-2 tay, nỏ, cung, gậy, đũa, sách phép, bom khói, cốc…), Halloween (nến, sọ, đèn), Resources, RPG Tools, Weapons.
- KHÔNG dùng `Universal Base Characters` (Quaternius) — tỉ lệ người thật, lệch style chibi.

## Quy tắc thiết kế (bắt buộc)
1. Người chơi (5 class) + NPC giữ thân người KayKit hiện tại.
2. Mỗi loại quái là MỘT ASSET RIÊNG: scene `assets/characters/monsters/<id>.tscn` (hoặc builder tạo scene và lưu bằng tool `tools/build_monster_assets.gd` chạy headless → `.tscn`), ghép từ mảnh nhiều model + phụ kiện + chỉnh tỉ lệ khớp. Nhuộm màu chỉ là lớp phụ cuối, KHÔNG được là điểm khác biệt duy nhất.
3. Không quái nào được có cùng tổ hợp (đầu, thân, mũ/mặt nạ) với bất kỳ class người chơi hay NPC nào; quái người phải đọc ra "quái" từ hình dáng (silhouette) — mặt nạ/đầu xương/không mặt, tỉ lệ khác (vai u, lưng gù, tay dài, đầu nhỏ/to), phụ kiện đặc trưng.
4. Chỉnh tỉ lệ: viết `SkeletonModifier3D` (Godot 4.3+) `prototype/vfx/bone_proportions.gd` áp scale/offset theo bone SAU animation (vd vai ×1.3, tay ×1.15 dài, đầu ×0.8, cột sống cong) — animation KayKit vẫn chạy đúng.
5. Ghép mảnh: tool/lớp `prototype/vfx/monster_kit.gd` (class_name MonsterKit): lấy skeleton gốc của một model, gỡ mesh không dùng, thêm MeshInstance3D mảnh từ model khác (gán `skeleton` + `skin` đúng), gắn props qua BoneAttachment3D (`handslot.r/l`, `head`, `chest`/`spine` nếu có). Áp toon + outline như hiện tại.

## Danh sách asset quái tối thiểu (thay cho các archetype đang trùng; giữ id archetype để save/spawn không vỡ)
| id | Ý tưởng ghép |
|---|---|
| fallen_knight | Thân/tay/chân Skeleton_Warrior + `Knight_Helmet`+`Knight_HelmetVisor` + cape rách (Knight_Cape scale/rách bằng shader alpha cutout) + `shield_spikes` + `sword_2handed`; mắt xương phát sáng trong khe mũ |
| bandit_axe | Thân Barbarian + đầu nhỏ (scale 0.8) + `RogueHooded_Mask` + `Ranger_Cape` + vai u (bone proportions) + `axe_2handed` + túi/dây (props Resources) |
| bandit_archer | Thân Ranger + đầu Rogue (không trùng Ranger người chơi) + `RogueHooded_Mask` + lưng gù nhẹ + `crossbow_2handed` + `quiver` đeo lệch |
| bandit_knife | Thân Rogue (người) nhưng tay dài ×1.2, khom người (bone proportions), `RogueHooded_Mask` + `Mage_Cape` rách, 2 dao (`dagger` cả hai tay) |
| bandit_captain | Thân Barbarian ×1.35 + `Barbarian_BearHat` + `Knight_HelmetVisor` làm mặt nạ sắt + `Knight_Cape` + `shield_round_barbarian` + `axe_1handed` |
| cultist | Thân/tay Mage + đầu `Skeleton_Mage_Skull`+`Eyes`+`Jaw` + `Mage_Hat` thay bằng mũ trùm (RogueHooded hood/cape) + `spellbook_open` lơ lửng quanh (tween) |
| bone_giant | Skeleton_Warrior ×2 + `Barbarian_BearHat` + vai/tay ×1.3 + `axe_2handed` |
| bone_necromancer | Skeleton_Mage + `Knight_Cape` + `staff` + sọ nến Halloween xoay quanh |
| bone_crossbow / bone_storm / bone_fire / bone_frost / bone_bomber / bone_swarm / bone_grunt / bone_guard / bone_rogue / bone_mage | Mỗi loại ghép khác nhau (mũ/mặt nạ/vũ khí/khiên/áo choàng khác nhau giữa các loại xương), không chỉ khác màu |
| mist_wraith (mới) | Thân người Rogue_Hooded KHÔNG đầu (ẩn Head, chỉ còn mũ trùm), shader trong mờ dither + mắt phát sáng, chân mờ dần (alpha theo chiều cao) — "Bóng Ma Sương" cho R1 |
| stone_sentinel (đang có) | Làm lại thành golem ghép đá/tinh thể (Forest/Resources rocks) bám bone thân KayKit — không còn dáng xương nhuộm |
Cập nhật `data/enemies/archetypes.json`: mỗi archetype trỏ `asset` (đường dẫn .tscn) thay cho `model`/`texture`/`tint`; `enemy_look.gd` chỉ còn lo hào quang hành/nhấp nháy trúng đòn.

## Hiệu năng nhân vật (bắt buộc)
Claude đo `_review_dungeon` sau đợt 5: phòng chiến đấu lớn 165 draw call, phòng thưởng 152 — phần vượt là NHÂN VẬT: mỗi nhân vật KayKit 9–10 mảnh × 2 pass (toon + outline next_pass) ≈ 20 draw call.
- Mỗi asset quái (và người chơi/NPC nếu an toàn) gộp các mảnh skin chung skeleton thành MỘT ArrayMesh nhiều surface → rồi gộp surface cùng texture atlas (cùng model gốc) thành một surface; mục tiêu ≤ 3 surface/nhân vật.
- Outline: chỉ giữ cho nhân vật trong ~18 m quanh camera (tắt next_pass ở xa) hoặc dùng outline rẻ hơn.
- Mục tiêu: phòng chiến đấu lớn Hầm Hải Đăng ≤ 150 draw call với 6 quái + người chơi.

## Kiểm tra / công cụ
- `tools/monster_asset_test.gd` (headless): mọi asset load được, có Skeleton3D + AnimationPlayer chạy được các animation quái hiện dùng (Idle/Walk/Attack/Hit/Death/Awaken…), bone_proportions không làm NaN/bay mesh; **kiểm tra trùng lặp**: tổ hợp (head mesh, body mesh, headwear) của mỗi quái khác mọi class trong `CharacterDB` và mọi NPC đang spawn (đọc từ code/`regions.json`) → exit 1 nếu trùng.
- `tools/_review_monsters.gd` (KHÔNG chạy — Claude chạy có cửa sổ): xếp hàng 5 class người chơi + các NPC ở hàng đầu, toàn bộ quái các hàng sau, nhìn chéo từ phía trước (không nhìn sau lưng), nhãn tên KHÔNG chồng nhau (giãn cột đủ rộng), chụp toàn cảnh + cận từng hàng; thêm ảnh trại sơn tặc đang giao chiến.

## Quy tắc chung (như các đợt trước)
- Godot 4.7.2, GDScript typed, KHÔNG `:=` với Variant; KHÔNG trộn tab/space; thêm class_name → `--import`.
- KHÔNG chạy Godot có cửa sổ; test headless có timeout. Không chạy các test cần cửa sổ/tool `_review_*`.
- Sao lưu `.plans/backup-before-codex-wave6/`; tiến độ `.plans/codex-progress-wave6.md`; không hỏi lại; thấy file đổi ngoài phạm vi = Claude → giữ nguyên, làm tiếp. KHÔNG commit.
- Kiểm tra cuối: `prototype_smoke`, `monster_asset_test`, `enemy_archetype_test`, `enemy_skill_test`, `boss_phase_test`, `dungeon_rooms_test`, `dungeon_flow_test`, `quest_chain_test`, `combat_balance_test`, `element_test`, `world/world_stream_test`, `skill_vfx_test`, `profile_runtime_test`. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 6". Kết quả cuối ghi file -o.

---
# CẬP NHẬT (người dùng đã chốt 2026-11-29) — dùng kit Quaternius mới

Đã giải nén + import (Claude): `assets/quaternius/animals/*.gltf` (CC0, có 12–13 animation mỗi con, model rất to: sói dài ~5.5 m → scale ~0.35), `assets/quaternius/bestiary/{Imp,Puglin}.glb` (QAL, rigged, KHÔNG có animation), `assets/quaternius/fantasy_races/{Orc_Male,...}.glb` (QAL, rigged, KHÔNG animation), `assets/quaternius/outfits_fantasy/` (CC0 — KHÔNG dùng). Texture gốc 4096² PBR (BaseColor/Normal/ORM).
Claude đã thử (`tools/_review_newkits.gd`, chạy `TOON=1`): áp `KayKitCharacter.apply_toon` + outline thì động vật hợp style; Imp/Puglin chấp nhận được làm quái; Orc/Elf lệch tỉ lệ (người thật). Bone đầu Quaternius KHÔNG tên "Head"/"head" — tự dò tên bone.

## Phân công asset (thay/ bổ sung bảng ở trên)
| Nguồn | Dùng làm |
|---|---|
| Animals: Wolf, Fox, Bull, Stag/Deer, (Husky/Alpaca… không dùng) | **Quái thú R1**: `forest_wolf` "Sói Lam Vụ" (đi bầy 3–4, vồ cắn, hú gọi bầy — hành Mộc/Vô), `mist_fox` "Cáo Sương" (nhanh, chạy vòng cắn rồi lùi — hành Thủy), `wild_bull` "Bò Rừng Đá" (telegraph đường thẳng rồi lao húc — hành Thổ, tinh anh). Stag/Deer = **thú hoang trung lập** chạy quanh rừng (chạy trốn khi người chơi lại gần), không tấn công. Dùng animation có sẵn trong file (map tên clip: idle/walk/run/attack/hit/death…). |
| Bestiary: Imp, Puglin | **Quái trong Hầm Hải Đăng**: `imp_ember` "Tiểu Quỷ Lửa" (ném cầu lửa tầm xa, hành Hỏa), `puglin` "Puglin" (bò lén, cắn liên tục, bầy 2–3). |
| Fantasy Races: Orc_Male | `orc_chief` "Đầu Lĩnh Orc" — tinh anh/boss phụ (scale ~1.5, khiên/rìu KayKit gắn tay, đòn dậm đất + húc). Elf và Outfits: KHÔNG dùng. |
| KayKit (ghép mảnh như bảng ở trên) | Quái xương, fallen_knight, bandit_*, cultist, bone_* — vẫn theo quy tắc không trùng NPC/class. |
| Dựng bằng code | slime 5 hành, golem đá/tinh thể (`stone_sentinel`), `mist_wraith` (ma sương). |

## Yêu cầu kỹ thuật cho kit Quaternius
1. **Toon + outline** như KayKit (`KayKitCharacter.apply_toon(node, null, true, 0.012)` hoặc tương đương); bỏ normal/ORM khi render toon.
2. **Giảm texture cho mobile**: tool headless `tools/downscale_textures.gd` (hoặc import setting `size_limit`/VRAM compressed) → BaseColor ≤ 1024², bỏ dùng Normal/ORM; đảm bảo gói build không mang file 4K (exclude trong export hoặc thay file bằng bản 1024 — giữ bản gốc trong thư mục `_source/` bị `.gdignore` nếu cần).
3. **Animation cho Imp/Puglin/Orc (không có clip)**: retarget animation KayKit (`assets/kaykit/animations/...` đang dùng cho người chơi/quái) sang rig Quaternius bằng Godot retarget (BoneMap + `SkeletonProfileHumanoid` cho cả hai skeleton, hoặc map tay bone→bone bằng script). Puglin dáng bò — nếu retarget người không hợp, dùng animation thủ tục (tween/bob) đơn giản nhưng có telegraph rõ. Kiểm tra animation chạy không méo.
4. **Tỉ lệ**: chuẩn hoá chiều cao theo KayKit (người chơi ~2.17 m AABB); động vật scale theo vai trò; hitbox/telegraph/thanh máu theo scale.
5. **Gộp mesh** (mục "Hiệu năng nhân vật" ở trên) áp cho cả kit mới.
6. Spawn: R1 — bầy sói gần suối/trại, cáo sương ở bìa rừng, bò rừng gần Hố Sao Băng (tinh anh), hươu/nai trung lập rải rác; Hầm Hải Đăng — thêm Imp + Puglin vào phòng chiến đấu; `orc_chief` làm tinh anh lang thang R1 hoặc canh phòng thưởng. Giữ ≤ 12 quái hoạt động.
7. `monster_asset_test` thêm: mọi archetype kit Quaternius load được, có animation idle/move/attack/hit/death chạy được (thật hoặc retarget/thủ tục), texture ≤ 1024 khi load, scale hợp lý (chiều cao trong khoảng cho phép), không archetype nào trùng model với class/NPC.
8. `tools/_review_monsters.gd` (Claude chạy): thêm hàng động vật + Imp/Puglin/Orc, nhìn chéo phía trước, nhãn không chồng.
