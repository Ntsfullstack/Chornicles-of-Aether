# Bàn giao dự án — Chronicles of Aether (prototype)

Cập nhật: 2026-11-27. Dành cho người/agent tiếp tục làm (Codex extension, Claude...).

## Chạy & kiểm tra
- Chơi toàn bộ flow: `godot --path .` (splash, onboarding, chọn nhân vật, sau đó vào gameplay)
- Chạy thẳng gameplay để debug: `godot --path . res://prototype/prototype_main.tscn` (WASD, J đánh, K né, U/I kỹ năng, Space ulti, Tab túi đồ, E tương tác)
- Smoke test (headless, BẮT BUỘC sau mỗi thay đổi): `godot --headless --path . --script res://tools/prototype_smoke.gd`
  → phải in `[action_overlap] none`, `[action_arc] ok`, `all_inside=true`, không có SCRIPT ERROR.
- Test khác (cần cửa sổ/GPU, đối số là thư mục ảnh):
  `tools/character_menu_test.gd`, `tools/shop_forge_save_test.gd`, `tools/reward_click_test.gd`, `tools/vfx_test.gd`, `tools/capture_proto.gd`
  Headless: `tools/facing_test.gd`, `tools/combat_balance_test.gd`, `tools/enemy_spread_test.gd`
- Test tự tắt lưu game (`SaveSystem.enabled = false`); test lưu game sao lưu & khôi phục save thật.

## Kiến trúc
| Phần | File |
|---|---|
| Cảnh, HUD, NPC, quái, loot, lưu game | `prototype/prototype_main.gd` (thụt lề **4 dấu cách**) |
| Người chơi / quái | `prototype/prototype_player.gd` (tab), `prototype/prototype_enemy.gd` (4 dấu cách) |
| Chỉ số, cấp, túi đồ, rèn, cửa hàng, save | `prototype/rpg/character_stats.gd` |
| Vật phẩm / kỹ năng / lưu | `prototype/rpg/item_db.gd`, `skill_db.gd`, `save_system.gd` |
| Menu nhân vật (3 tab) / cửa hàng+lò rèn | `prototype/ui/character_menu.gd`, `prototype/ui/shop_menu.gd` |
| Nút kỹ năng / joystick / minimap / hội thoại | `prototype/action_button.gd`, `virtual_joystick.gd`, `minimap.gd`, `dialogue_overlay.gd` |
| Model KayKit + animation + toon shader | `prototype/kaykit_character.gd`, `prototype/shaders/` |
| Hiệu ứng hiện tại | `prototype/vfx.gd` |
| Theme UI "gỗ + giấy da" | `ui/theme/cozy_theme.gd` (asset `assets/ui/cozy/`) |

## Quy ước / bẫy đã gặp
- GDScript 4.7 có kiểu: tránh `:=` với giá trị Variant; key Dictionary trùng từ khoá (`if`, `set`) dùng `d["key"]`.
- Không trộn tab/dấu cách trong cùng file.
- Model KayKit quay mặt +Z, `look_at()` dùng −Z → model con xoay 180° (đã làm; `tools/facing_test.gd` kiểm tra).
- Theme không truyền qua Node3D/CanvasLayer: HUD/popup gắn theme qua `_apply_cozy_theme`.
- Font: Baloo 2 + Nunito (đủ dấu tiếng Việt). **Cinzel không có dấu tiếng Việt.** Không dùng ký tự ngoài font (●○▲▼✓✦★◆).
- Gói Binbun phải nằm đúng `res://assets/BinbunVFX_Vol2/` (đường dẫn tuyệt đối bên trong).
- MultiMesh transform không đo được ở chế độ headless.

## Review 2026-11-28 (Claude, kiểm tra bằng ảnh chụp)
Đã sửa:
- Nút ULTI của Rogue gắn nhầm vào nội tại `eagle_eye` → chiêu cuối không bao giờ dùng được. Sửa trong `prototype_player.gd::bind_stats` (lấy thứ tự skill từ `CharacterDB`). Test mới: `tools/ultimate_binding_test.gd`.
- `tools/boss_phase_test.gd` lỗi thời (không dọn 2 phòng trước phòng boss) → đã cập nhật.
Đã xử lý tiếp (cùng ngày):
1. Màn chọn nhân vật viết lại: cột thẻ class | bệ xem 3D | bảng giấy da (mô tả, chỉ số gốc, vũ khí khởi đầu, 5 kỹ năng có tên + mô tả + loại). `CharacterDB` thêm `starter_item`, `desc`. Sửa lỗi `CharacterPreview.setup` chồng model mỗi lần đổi class.
2. Splash/story/nền chuyển sang hoàng hôn ấm + Hải Đăng (`entry_backdrop.gd`), khung gỗ + giấy da. Entry layer gắn CozyTheme.
3. Dungeon thành khu riêng tại `DUNGEON_ORIGIN` (0,0,-160), dựng bằng tile KayKit Dungeon, đuốc có OmniLight, ánh sáng hầm (`_set_dungeon_mood`). Player có `move_bounds` thay cho clamp ±27. Hạ boss → nút "Về làng" (`_leave_dungeon`). Quest HUD hiển thị tiến độ phòng.
4. VFX: mesh không còn dùng texture chấm (nguyên nhân mờ), thêm `_solid()`, `ground_shade()` tạo tương phản, pháp trận có vòng trong + rune, trail chuyển MIX.
Chụp ảnh review nhanh: `tools/_review_shots.gd -- <dir>` (splash, story, chọn nhân vật, dungeon, boss) và `tools/skill_vfx_test.gd -- <dir>`.

## Việc tiếp theo
1. **Hiệu ứng kỹ năng chi tiết** — đặc tả đầy đủ: `.plans/skill-vfx-prompt.md` (dán nguyên văn cho Codex).
2. Build thử Android (chưa từng build lên máy thật) — xem `docs/PLAN_VERTICAL_SLICE.md` mục M0/M9.
3. Dungeon + boss (M7).

## Lịch sử plan/báo cáo
`.plans/` chứa prompt, plan, báo cáo các lượt trước và bản sao lưu code (`backup-*`, `ornament-attempt-*`).

## Codex 2026-11-28

### Luồng vào game
- `prototype/prototype_entry.gd` chạy splash logo/tagline, tự chuyển sau 2,5 giây hoặc chạm.
- `prototype/ui/main_menu.gd` dùng nền `assets/ui/menu/menu_background.png`, đom đóm động, Tiếp tục, Chơi mới, Cài đặt và Thoát trên desktop.
- Settings lưu `user://settings.json`. Save gameplay dùng `SaveSystem` và có `quest_manager` trong dữ liệu.
- Tạo lại nền menu bằng `godot --headless --path . --script res://tools/render_menu_background.gd`.

### Nhiệm vụ
- `data/quests.json` là nguồn dữ liệu chuỗi chương 1, mở đầu chương 2 và hai nhiệm vụ phụ.
- `prototype/rpg/quest_manager.gd` quản lý trạng thái, objective, phần thưởng, save/load và tương thích save legacy.
- `prototype/prototype_main.gd` hiển thị quest tracker, marker minimap, dấu !/? trên NPC, banner chương và tự mở dungeon theo nhiệm vụ.
- Test chuỗi gameplay và save/load: `godot --headless --path . --script res://tools/quest_chain_test.gd`.

### VFX và kỹ năng quái
- `prototype/rpg/enemy_skills.gd` định nghĩa kỹ năng normal/veteran/elite và ba phase boss.
- `prototype/prototype_enemy.gd` dùng state idle/chase/windup/active/recover, telegraph trước sát thương, gọi hộ vệ phase 2.
- `prototype/vfx/skill_vfx.gd` bổ sung telegraph đỏ mềm, dark rain, VFX class-specific và đòn đánh cơ bản theo vũ khí.
- `tools/enemy_skill_test.gd` kiểm tra telegraph, né trong windup, kỹ năng từng phase và hộ vệ. `tools/skill_vfx_test.gd` chạy kỹ năng Rogue, bốn class còn lại và boss.

### Test headless
- Smoke bắt buộc: `godot --headless --path . --script res://tools/prototype_smoke.gd`.
- Các test chính mới: `prototype_entry_test.gd`, `quest_chain_test.gd`, `enemy_skill_test.gd`, `skill_vfx_test.gd`.

## Review lượt Codex 2026-11-28 (Claude)
Đạt: menu chính + splash, QuestManager + chuỗi chương 1 → chương 2, NPC "!"/"?", kỹ năng quái/boss có vùng cảnh báo đỏ (né được), boss 3 pha (gọi hộ vệ, mưa cầu tối). Toàn bộ test headless chính exit 0.
Claude đã sửa thêm:
- Thanh máu boss chuyển thành khung cố định giữa mép trên màn hình (tên + pha), không còn vắt ngang người boss.
- Ảnh nền menu render lại bằng renderer thật từ chính làng (`tools/render_menu_background.gd`, CẦN cửa sổ; thêm thư mục để thử nhiều góc máy). Sau khi thay PNG phải chạy `godot --headless --path . --import`.
- Asset VFX mới: Kenney Particle/Smoke (`KenneyFX`, bảng tra `docs/vfx_kenney_catalog.png`), Binbun Vol1 (đạn phép, lóe sáng, portal) + Vol2 Flame/Explosion — đều khai báo trong `BinbunFX.FX`.
Lưu ý: `graveyard_test`, `character_menu_test`, `shop_forge_save_test`, `reward_click_test` CẦN cửa sổ — chạy headless sẽ treo.
Review lượt VFX của Codex (Claude, 2026-11-28): 37 tình huống VFX chụp đủ (`tools/skill_vfx_test.gd -- <dir>`, cần cửa sổ). Đã sửa:
- `BinbunFX.spawn` giảm đèn OmniLight của hiệu ứng (`LIGHT_SCALE` 0.3, qua `vfx_light_energy`/`base_energy` vì animation đặt lại `light_energy`) — trước đó nhiều hiệu ứng cùng lúc cộng dồn gây lóa trắng.
- Thành Trì Aether bỏ quả cầu `shield` (che kín nhân vật); Khiên Chấn thu nhỏ `shield`; Loạn Tiễn giảm lóe; mưa cầu tối giảm scale + màu tối hơn.
- Chữ chiến đấu hiện tên kỹ năng thật thay vì "Kỹ năng 1/2"; thanh máu quái ẩn tới khi được định vị (hết thanh lạc ở góc trái trên).

## Codex UI bản đồ + trang bị 2026-11-28
- Bản đồ dùng `prototype/map_area.gd` cho vùng X/Z chung, fallback raster theo layout thật, shader giấy da `prototype/shaders/world_map_parchment.gdshader`, fog mask lưu trong `map_exploration`, marker có icon và minimap dùng cùng dữ liệu.
- `prototype/world_map.gd` có nút Đóng 88px+, ESC qua `_input`, chạm nền đóng, kéo/zoom/căn vị trí. `tools/render_world_map.gd` chỉ chạy bằng cửa sổ để chụp `assets/ui/map/village_map_base.png` và `dungeon_map_base.png`.
- Ô trang bị trong `prototype/ui/character_menu.gd` đã chuyển sang khay một lớp, dải màu độ hiếm, cấp nâng, popup chi tiết và nút Tháo.
- Test headless đã chạy exit 0: `prototype_smoke`, `world_map_test`, `character_profile_test`, `profile_runtime_test`, `quest_chain_test`, `dungeon_flow_test`. Không chạy test cần cửa sổ.

### Review Claude — bản đồ + ô trang bị (2026-11-28)
- Chạy `tools/render_world_map.gd` (cửa sổ) → thay ảnh fallback bằng ảnh chụp top-down thật (`assets/ui/map/village_map_base.png`, `dungeon_map_base.png`).
- Làng (hub) luôn hiện đầy đủ, sương mù chỉ áp cho hầm/vùng hoang dã sau này (`map_area.gd restore`).
- Khung nhìn bản đồ bị kẹp trong ảnh (hết dải trống khi căn giữa người chơi gần mép).
- Địa danh vẽ đậm trên dải giấy, có chống đè nhãn. `world_map_test` cập nhật theo hành vi mới.
- Tool review có cửa sổ: `tools/_review_uimap.gd`.
- Binbun: xoá UID cũ trong 146 scene/material (hết cảnh báo `invalid UID`), sao lưu `.plans/backup-binbun-uid/scenes.tgz`.

## Codex đợt 1 — T0 + C1 (2026-11-28)

- T0 đã tách dữ liệu vùng/POI vào `data/world/regions.json`, API đọc dữ liệu ở `prototype/world/world_data.gd`, và builder trung gian ở `prototype/world/regions/r0_village_builder.gd` cùng `dungeon_lighthouse_builder.gd`. Builder vẫn dựng bằng code để giữ nguyên vị trí, ánh sáng và collision trước khi chuyển sang scene tay ở đợt thế giới sau.
- Quest reach/talk/clear dungeon dùng `target` là POI id, vẫn đọc được objective/save cũ có `area_id` và `pos`. Player bounds, minimap và world map dùng WorldData.
- C1 thêm `data/elements.json`, `Elements`, hành class, `weapon_element` override, hành skill/quái, dấu, 7 phản ứng, khiên boss/hộ vệ và hiển thị combat text/VFX/icon/thanh khiên.
- Giữ nguyên các sửa Claude trong UI bản đồ, map base/fog/label, dungeon riêng, boss frame, VFX LIGHT_SCALE, ultimate binding và test boss phase.
- Headless test Wave 1 đã đạt exit 0. Các dòng `get_system_ca_certificates` và RID leak là cảnh báo từ Godot headless trên macOS, không phải Parse Error hay SCRIPT ERROR.

### Review Claude — Codex đợt 1 (T0 + C1) (2026-11-28)
- Chạy lại 19 test headless: tất cả exit 0, không trộn tab/space. Logic `Elements` đúng plan (hệ số, dấu, phản ứng, khiên, choáng vỡ khiên).
- Sửa hiển thị (`prototype/ui/enemy_element_overlay.gd`): huy hiệu hành là viên thuốc có TÊN hành (chữ cái cũ Q/O/T dễ nhầm Thủy/Thổ); thanh khiên dày hơn; khung boss có gợi ý "KHIÊN KIM · Hỏa phá nhanh" dưới thanh máu.
- Combat text: đòn trúng khiên bằng hành không khắc → "Khiên chặn −N" (thay "Kháng Khiên N").
- Lỗ hổng thiết kế: mỗi class một hành → người chơi không tự tạo phản ứng. Giao đợt 2 (hành phụ cho 1 kỹ năng/class + alias phản ứng không phụ thuộc thứ tự).
- Tool review có cửa sổ: `tools/_review_elements.gd`.

## Codex đợt 2 — C2 + hành phụ (2026-11-28)

- Hành phụ đã nối đầy đủ qua runtime. Rogue `whirlwind` là Kim, Knight `shield_bash` là Thổ, Mage `frost_ring` là Thủy, Ranger `multi_shot` là Hỏa và Barbarian `heavy_chop` là Kim. UI chọn nhân vật và tab Kỹ năng hiện viên thuốc tên hành cùng gợi ý combo.
- `data/elements.json` có alias đảo thứ tự cho cả bảy phản ứng. `tools/element_test.gd` kiểm tra hai thứ tự và đường đánh thật của năm class.
- C2 tách dữ liệu vào `data/enemies/archetypes.json` và `data/enemies/skills.json`. `EnemyDB`/`EnemySkills` vẫn giữ API cũ và hỗ trợ 20 archetype.
- Quái có shader recolor riêng theo tint + viền hành, scale đồng bộ collision/hitbox/thanh máu, vũ khí hoặc khiên trên xương tay, hào quang nhẹ tối đa một hệ hạt mỗi con. Vai trò gồm ranged kite, charger, support, summoner, exploder và tank.
- Spawn làng có trại nghĩa địa và trại sơn tặc trộn vai trò. Hầm Hải Đăng dùng Xương Nỏ ở phòng đầu, Xương Nổ và Pháp Sư Triệu Hồi ở phòng hai. Giới hạn quái hoạt động là 12.
- Thêm `tools/enemy_archetype_test.gd` và `tools/_review_bestiary.gd`. Tool review cần chạy bằng cửa sổ Godot với thư mục ảnh đối số.
- Bộ test headless cuối trong `.plans/codex-result-wave2.md` đều exit 0. Cảnh báo chứng chỉ macOS và RID leak renderer dummy là cảnh báo môi trường đã có từ trước.

### Sửa Claude — VFX đòn thường cận chiến (2026-11-28)
- Lỗi: Lữ Khách quay về phía camera thì hiệu ứng chém (Binbun slash + Kenney arc) tụt sát đất thành cục trắng che chân, vì neo theo mũi vũ khí (mũi dao chĩa xuống khi vung).
- Sửa `SkillVFX.basic_attack`: rogue/knight/barbarian neo ở ngang ngực, trước thân 0.75 m theo hướng nhân vật. Không đổi đạn của mage/ranger.
- Tool chụp khung hình đòn thường: `FX=<x> FZ=<z> godot --path . --resolution 1280x720 --script res://tools/_review_basic.gd -- <dir> <class_id>`.

### Sửa Claude — vệt chém theo lưỡi kiếm (2026-11-28, thay mục "VFX đòn thường cận chiến")
- Người dùng: vệt chém luôn quét trái→phải, không theo hướng lưỡi. Nguyên nhân: Binbun "slash" + Kenney arc là hoạt ảnh dựng sẵn; vệt bám vũ khí cũ (`weapon_trail.gd`) không bao giờ hiện (mesh vẽ toạ độ thế giới nhưng node lại đặt ở vị trí người chơi → lệch gấp đôi) và lấy mũi theo trục -Z sai (lưỡi KayKit nằm trục +Y).
- `KayKitCharacter.get_weapon_blade()` đo trục lưỡi từ AABB mesh vũ khí (trục dài nhất, đầu xa chuôi là mũi), trả [gốc lưỡi, mũi] toạ độ thế giới.
- `weapon_trail.gd` viết lại: mỗi khung ghi (gốc, mũi) → dải quét giữa hai điểm, nội suy khi vung nhanh, mesh `top_level`. Gốc mờ, mũi sáng, mỗi lát sống 0.26 s.
- `SkillVFX.basic_attack` cận chiến chỉ còn vệt bám lưỡi (bỏ slash/arc dựng sẵn). `get_weapon_tip_position` giữ nguyên cho đạn mage/ranger.

### Review Claude — Codex đợt 2 (2026-11-28)
- 19 test headless exit 0; không trộn tab/space. Vệt chém + `MELEE_TRAIL` của Claude còn nguyên.
- `MELEE_TRAIL` (skill_vfx.gd): rogue ×3.0/0.32 s, knight ×2.0/0.3 s, barbarian ×2.2/0.3 s.
- Sửa `enemy_recolor.gdshader`: nhuộm giữ độ sáng (`tint_strength` 0.8, `darken_keep` 0.3) — tint tối (#323640, #44364F…) trước làm quái người đen kịt như bóng.
- Ghi chú: `tools/_review_bestiary.gd` xếp nhãn quá sát (chồng chữ) — chỉ là tool review.
- Đã giải nén + import Quaternius Stylized Nature MegaKit vào `assets/quaternius/stylized_nature/` (CC0, ghi CREDITS). Lưu ý: zip giải nén ra thư mục chỉ đọc → phải `chmod -R u+w` và xoá `.godot/editor/filesystem_cache*` để Godot import lại.

## Codex đợt 3 — T1 + R1 (2026-11-29)

- R0 rộng 70 × 70 m. Cổng Bắc nối trực tiếp với Rừng Lam Vụ rộng 160 × 160 m. Đường mòn đi qua Hố Sao Băng, nghĩa địa mở rộng, cầu Gỗ Suối Lam, Trại Sơn Tặc, Đồi Vọng Lam và cổng Hầm Hải Đăng.
- Nghĩa địa cũ vẫn phục vụ nhiệm vụ chương 1. Cổng hầm dùng lại ID `lighthouse_gate` tại R1, đấu trường hầm chuyển đến (600, 0, 600). Save cũ vẫn nạp được. Save mới ghi vị trí ngoài trời và sương khám phá R1.
- Bake R1 theo thứ tự `tools/world/gen_r1_maps.gd`, `tools/world/scatter.gd`, `tools/world/bake_terrain.gd` với Godot headless. Bake tạo 25 chunk 32 m có mesh, collision và navmesh. Streamer nạp theo bán kính 2 và giải phóng ngoài bán kính 3 trên lưới chunk. Spawn R1 theo chunk, giới hạn toàn cảnh 12 quái.
- Bản đồ lớn có ba tab. Minimap và chỉ đường đổi theo vùng. Làng luôn hiện đầy đủ. Ảnh R1 hiện lấy từ dữ liệu địa hình.
- Dùng `tools/render_world_map.gd` để chụp bản đồ và `tools/_review_world.gd -- <thư_mục_ảnh>` để chụp sáu góc và đo FPS, draw calls, primitives, objects và bộ nhớ bằng cửa sổ Godot.
- 17 test headless exit 0. Báo cáo vùng kiểm tra 39 POI, 12 mục tiêu nhiệm vụ và khoảng cách tối đa 35,61 m giữa hai mốc liên tiếp. Chỉ số renderer và ảnh review còn chờ Claude chạy bằng cửa sổ. Xem `.plans/codex-result-wave3.md`.

### Review Claude — Codex đợt 3 (T1 + R1) (2026-11-29)
- 17 test headless exit 0. Ảnh 6 góc: `tools/_review_world.gd` (cần cửa sổ).
- **Lỗi kỹ năng "mất" ngoài rừng**: `SkillVFX._ground_at` trả y = 0 cố định → vòng phép/sóng/telegraph quái bị chôn dưới đồi R1. Sửa: dò tia từ y=60 xuống, bỏ qua CharacterBody/RigidBody; `_ground()` đặt quad theo mặt đất thật. Tool kiểm: `tools/_review_forest_skills.gd`.
- **Sương quá dày** (exponential 0.023 phủ cả vật cạnh nhân vật): chuyển `FOG_MODE_DEPTH`, hằng `FOG_VILLAGE/FOG_FOREST/FOG_DUNGEON` = (độ đậm, bắt đầu m, kín m) trong `prototype_main.gd`.
- **Tán cây che nhân vật**: `world/shared/vegetation.gdshader` đục dither các pixel nằm trong ống camera→ngực người chơi (bán kính 2.2 m); global shader uniform `occlusion_target` (khai báo `[shader_globals]` trong project.godot, cập nhật mỗi khung trong `prototype_main._process`).
- Còn mở: draw call cổng bắc 199 / trại sơn tặc 183 (> ngân sách 150); `_review_world` góc 02/06 camera chui vào tán cây (lỗi tool); shader mặt đất `ground.gdshader` tô theo nhiễu chứ chưa đọc splat (R1 dùng shader khác có splat — kiểm tra lại).

### Sửa Claude — cầu gỗ R1 + chặn lòng suối (2026-11-29)
- Cầu ván BoxMesh dựng tay → cầu dựng từ asset KayKit (`r1_forest_builder._bridge`): mặt cầu 3 tấm `dungeon/floor_wood_large`, dầm `Wood_Log_A`, cọc + lan can `Wood_Log_B`, 2 cột `halloween/post_lantern`. Mỗi loại mảnh 1 MultiMesh (`_piece_multimesh`).
- Đã thử `hexagon/building_bridge_A` (cầu đá vòm): không hợp — cao độ mặt cầu cố định theo đường nên vòm chìm dưới nước, trông như phiến đá mỏng.
- Lỗi "nhân vật lún vào cầu": thực ra lội xuống lòng suối rồi đi vào gầm cầu. Thêm `_stream_banks`: tường vô hình dọc hai bờ (stream_z ± STREAM_HALF+0.35, chừa cầu) + tường hông cầu kéo xuống lòng suối.
- Tool kiểm: `tools/_review_bridge.gd` (ảnh + thử lội suối / chui gầm cầu).


## Codex đợt 4

- R1 đã bỏ tường dọc bờ, bake lại dốc suối và dốc nối mặt cầu. Cầu giữ lan can KayKit và có va chạm kín dưới sàn. Người chơi lội chậm, có gợn nước Kenney và hồi vị trí về đất khô gần nhất nếu kẹt. Quái giữ vị trí đất khô để quay lại.
- Thực vật R1 dùng MultiMesh theo loài và cụm 2×2 chunk. Chunk giữ collision và navmesh riêng. Đạo cụ trại sơn tặc dùng chung atlas được gộp thành một mesh. Ước lượng surface trong góc nhìn giảm 112 xuống 53 ở cổng bắc và 55 xuống 33 ở trại. Số draw call thực tế và ảnh R1 còn chờ đo bằng `tools/_review_world.gd`.
- `data/world/dungeons.json` lắp 6 phòng từ `world/rooms/room_library.gd`. Lối vào chung phòng chiến đấu nhỏ. Câu đố cần dùng hành gốc của lớp lên 3 đuốc theo thứ tự. Người chơi mở rương Kiếm Cổ Ngữ ở phòng thưởng. Đấu trường và các pha của Vệ Binh Aether giữ nguyên. Save hầm cũ nạp lại ở lối vào và giữ tiến độ nhiệm vụ.
- Đã cập nhật bounds và PNG sơ đồ hầm. Có thể thay bằng ảnh render thật qua `tools/render_world_map.gd`. Tool `tools/_review_dungeon.gd -- <thư_mục_ảnh>` chụp 6 phòng, cửa đóng/mở và câu đố trước/sau, đồng thời in các chỉ số Performance.
- 18 test headless exit 0, không có `SCRIPT ERROR` hoặc `Parse Error`. Xem `.plans/codex-result-wave4.md` để đối chiếu từng mã thoát.

### Review + sửa Claude — Codex đợt 4 (2026-11-29)
- 18 test headless exit 0. Draw call R1 (`_review_world`, 1920×1080): cổng bắc 199→145, trại 183→135, các góc khác 55–90 → đạt ngân sách 150.
- **Hiệu ứng bị đất đè gần Hầm Hải Đăng**: `SkillVFX.class_skill` còn `at.y = 0 / target.y = 0`. Sửa: bám `_ground_at`; `enemy_skill/dark_rain/bone_throw` bám đất ở đầu vào (logic trúng/trượt trong `prototype_enemy` vẫn tính trên mặt phẳng); portal triệu hồi của quái bám đất tại chỗ gọi (không snap trong `portal()` vì cổng hầm R1 đặt portal trong vòm — tia từ trên có thể chạm nóc vòm). `_ground()` nghiêng quad theo pháp tuyến dốc (`_ground_hit`, `_ground_basis`). Tool: `tools/_review_gate_skills.gd`.
- **Vệt cắt đường làng ↔ rừng ở cổng bắc**: `world/shared/ground.gdshader` viết lại dùng chung bảng màu/fbm/sỏi/viền răng cưa và hàm light (không chia PI) với `prototype/shaders/ground.gdshader`.
- **Tab Kỹ năng tràn màn hình**: `character_menu._build_skills` xếp nhánh dọc, mỗi nhánh GridContainer 2 cột; nhãn hiệu ứng tự xuống dòng; ESC/back đóng menu (`_close_menu`, `_unhandled_input`). Tool: `tools/_review_skilltab.gd`.
- Còn mở (đợt sau): draw call trong Hầm Hải Đăng 208–366 (mỗi mảnh dungeon là node riêng → cần gộp MultiMesh); gợi ý câu đố bị nhãn số "3" đè; tường hầm có thể che nhân vật.

## Codex đợt 5

- MultiMesh gom mảnh tĩnh theo asset/surface trong từng phòng và gom chín thanh của mỗi cửa. Cửa, đuốc và rương giữ node riêng. Chỉ phòng hiện tại cùng phòng kề hiện và bật đèn. Có 18 OmniLight, tối đa 12 cùng bật, đèn đuốc tắt bóng đổ.
- HUD câu đố dùng bảng giấy da CozyTheme, viên hành màu và thứ tự đuốc `1 → 2 → 3`. Nhãn số ngay trên đuốc. Lửa sáng theo màu hành. Sai thứ tự reset và hiện “Sai thứ tự”.
- Toon dither tường/cột theo ống camera → `occlusion_target`. Các đoạn tường nam quanh cửa thấp còn 45% chiều cao. Tool `tools/_review_dungeon.gd` chọn phòng và cập nhật điểm che khi chụp.
- Ước lượng 17–48 surface mesh dungeon được bật mỗi cảnh. Cần đo draw call và kiểm tra hình ảnh bằng renderer. Import và 18 test headless exit 0, gồm kiểm tra câu đố, hiện/ẩn phòng và save cũ. Chi tiết trong `.plans/codex-progress-wave5.md`, tóm tắt trong `.plans/codex-result-wave5.md`.

### Review Claude — Codex đợt 5 (2026-11-29)
- 18 test headless exit 0. Draw call hầm (`_review_dungeon`): trước 208–366 → sau 88–117 ở đa số cảnh; còn vượt: chiến đấu lớn 165, câu đố sau giải 187, phòng thưởng 152 — phần vượt do nhân vật (~20 calls/nhân vật: 9–10 mảnh × toon+outline). Giao đợt 6: gộp mesh nhân vật.
- Gợi ý câu đố lên HUD (CozyTheme + viên thuốc hành), số đuốc không còn đè; tường phía camera hạ thấp + dither theo `occlusion_target`.
- Khung đầu tiên của hầm fps=1 (biên dịch shader lần đầu) — cần làm ấm shader/màn loading trước khi vào hầm (đợt sau).

### Claude (song song đợt 6, 2026-11-29)
- Chụp lại ảnh nền bản đồ thật (`tools/render_world_map.gd`): làng, R1 (đường mòn/suối/cầu mới), Hầm Hải Đăng 6 phòng — trước đó R1/hầm vẫn là ảnh tạm vẽ bằng code.
- `prototype/shader_warmup.gd` (ShaderWarmup): vẽ trước nhân vật skin + toon/outline, prop + MultiMesh, các shader môi trường/VFX, mọi FX Binbun, Kenney trong SubViewport ẩn lúc splash (`prototype_entry._ready`). Đo (`tools/_measure_warmup.gd`): khựng chiêu đầu tiên 180–250 ms → 23 ms; vào hầm ~190 ms (do dựng phòng, không phải shader) → cần màn chuyển cảnh tối dần khi vào hầm (sửa `_enter_dungeon`, để sau đợt 6).

## Codex đợt 6 — asset quái ghép mảnh + kit Quaternius (2026-11-29)
- Archetype quái dùng asset scene riêng trong `assets/characters/monsters/`. `MonsterKit` ghép mảnh KayKit, graft phụ kiện, `BoneProportions` áp biến dạng sau animation, gộp mesh theo texture atlas và outline xa camera.
- Kit Quaternius thêm sói/cáo/bò, Imp, Puglin, Orc. Động vật dùng clip GLTF, Imp/Puglin/Orc có alias/retarget/procedural animation. Slime 5 hành, Bóng Ma Sương và Vệ binh đá dựng bằng mesh code. Hươu/nai trung lập tự flee.
- R1 spawn được tách theo bầy và chunk, Hầm Hải Đăng thêm Imp/Puglin nhưng vẫn giới hạn `PrototypeEnemy.MAX_ACTIVE = 12`. Texture kit runtime import BaseColor ≤1024, VRAM compressed và bỏ Normal/ORM khỏi render toon.
- Test headless Wave 6: `prototype_smoke`, `monster_asset_test`, `enemy_archetype_test`, `enemy_skill_test`, `boss_phase_test`, `dungeon_rooms_test`, `dungeon_flow_test`, `quest_chain_test`, `combat_balance_test`, `element_test`, `world_stream_test`, `skill_vfx_test`, `profile_runtime_test` đều exit 0. Review `_review_monsters.gd` cần chạy bằng cửa sổ.

## Codex đợt 7 — Làng Lam Vụ sống động

- Cổng Bắc có hai tháp canh. Quảng trường có tòa thị chính và giếng. Đền Lam Vụ hồi đầy máu, lưu tiến trình và đặt điểm hồi sinh. Xưởng, hiên quán trọ, chuồng ba ngựa và cối xay hoàn thiện các cụm sinh hoạt. Nhà và xe có va chạm hộp. MultiMesh gộp đá biên, thùng, sọt, bao và kiện rơm. Cảnh tĩnh dùng chung atlas được gộp theo khu vực.
- Làng có 14 NPC. Eira, Bram và Hagan giữ ngoại hình và tương tác nhiệm vụ. NPC phụ dùng texture alt, có người tuần tra, tập bắn bia, làm việc, ngồi hiên, kéo xe và hai trẻ chạy quanh giếng. Cư dân gần nhất trong 4 m hiện thoại luân phiên theo trạng thái `ch1_boss`. AnimationPlayer tạm dừng ngoài 25 m.
- Bản đồ lớn và minimap có biểu tượng cho đền, chuồng ngựa, quán trọ, tòa thị chính và giếng. Âm thanh 3D dùng va kim loại nhẹ ở lò rèn và tiếng gõ thủy tinh nhẹ mô phỏng giọt nước ở giếng và máng.
- 10 test Godot headless đạt. `godot --headless --path . --script res://tools/render_world_map.gd -- --validate r0_village` kiểm tra cảnh chụp. Dùng `godot --path . --script res://tools/render_world_map.gd -- r0_village` để chụp lại PNG của làng. `tools/_review_village.gd` chụp sáu góc và báo thất bại nếu một góc vượt 150 draw call. Ảnh PNG và số đo renderer còn chờ lượt review có cửa sổ.

### Review Claude — Codex đợt 7 (2026-11-29)
- 13 test headless exit 0, không lỗi "Lambda capture". Làng có công trình Hexagon EXTRA + 14 NPC.
- Claude sửa: 2 lời gọi `find_child(pattern, type, ...)` sai (Codex) → `_first_of()` dùng `find_children`; BinbunFX timer nối `fx.queue_free`; ShaderWarmup giữ 4 s; nước suối `water_toon` chỉnh bọt cho suối nông (edge_foam 0.12, foam 0.6–0.8).
- Còn mở: quảng trường làng 189 draw call, ~413k tam giác, fps 23 (vượt ngân sách) → tối ưu ở đợt 8; góc "chuồng ngựa" của `_review_village` đặt camera trong tán cây (lỗi tool).

## Codex đợt 8 — Bờ Biển Hải Đăng (2026-11-29)

- Thêm vùng `r2_coast` ở phía đông với bounds 160 × 120 m, 20 chunk 32 m, heightmap/splat/scatter/map base, streamer riêng và collider bờ biển ngăn đi xuống biển.
- Dựng bốn khu phe bằng nhóm công trình Hexagon EXTRA, cảng tàu, bến thuyền, Hải Đăng ghép tower base/A/B, đèn hiệu, vách đá, đường mòn, đền, rương, tài nguyên, 8 NPC và ba trại quái.
- Nối `ch2_opening` tới `coast_lighthouse`, thêm `side_coast_seawall` và `side_coast_training`, mở cổng Đông sau boss chương 1, lưu vị trí R2, sương, rương, đền hồi sinh và tinh anh duy nhất.
- Bản đồ lớn/minimap có tab R2, audio có vùng `coast`, biển dùng `R1ForestBuilder.toon_water_material()` với bọt/sóng sâu hơn.
- Thêm `tools/_review_coast.gd`, `tools/world/coast_stream_test.gd`, generator/baker R2. Tối ưu prop nhỏ làng bằng visibility range và tắt bóng đổ.
- `coast_stream_test` kiểm tra end-to-end cổng khóa/mở, đi bộ tới Hải Đăng, nhiệm vụ, bờ biển, shrine, rương và khôi phục save.
- Test headless đạt: `prototype_smoke`, `world/coast_stream_test`, `world_stream_test`, `world/stream_escape_test`, `region_report`, `world_map_test`, `monster_asset_test`, `quest_chain_test`, `audio_test`, `dungeon_flow_test`, `prototype_entry_test`. Review cửa sổ và đo renderer còn chờ Claude chạy.

### Review Claude — Codex đợt 8 (2026-11-29)
- 14 test headless exit 0. R2 draw call 11–61/góc; làng quảng trường 189 → 145.
- Claude sửa: biển R2 phủ 1.6 km + 2 dải phụ ngoài ranh giới (hết mép mặt nước gần), sóng thưa (wave_scale 0.05), sương biển `FOG_COAST` dày hơn.
- Còn mở: góc Hải Đăng vẫn lộ mép biển rất xa phía tây-bắc (ngoài x<80); mỏm đá Hải Đăng là mảng xám phẳng (splat đá) — cần đá/ cỏ rải; Hải Đăng tắt đèn là đúng cốt truyện ch.2 (bật khi xong quest).

## Codex đợt 9 — Vũ khí theo loại, chất liệu và hành (2026-11-29)

- Thêm 37 công thức hình dạng từ KayKit và 11 lớp chiến đấu trong `data/weapons/recipes.json` và `data/weapons/types.json`. `WeaponParts` tách phần theo UV atlas và trục dài, `WeaponForge` ghép lưỡi/cán/khiên/đầu kép/chạc rồi tạo ArrayMesh tối đa hai surface. Cache 48 model được tạo ở `assets/weapons/parts/`.
- Đòn đánh đọc lớp vũ khí đang cầm. Combo, tầm, cung, tốc độ, animation, xuyên hàng, choáng, hất tung, đâm sau lưng, giữ cung và hai tay đã nối trong `prototype/prototype_player.gd`. Nhân vật bị giới hạn lớp theo class và UI hiển thị lớp cùng chỉ số.
- `ItemDB` đăng ký bốn độ hiếm cho toàn bộ recipe. Save cũ vẫn đọc được. Lò rèn Hagan đổi chất liệu, tăng chỉ số, khảm ngọc hành và giữ dữ liệu trong save. Cửa hàng có preview vũ khí 3D xoay, so sánh, chế tạo nâng cao.
- `data/weapons/loot.json` phân vùng R1, Hầm Hải Đăng và R2, có trọng số hiếm, rơi tinh anh, boss Hầm luôn Sử thi và thiên lớp hợp class 70%. Vũ khí boss được đặt lại sau khi tải save nếu chưa nhặt.
- `weapon_material.gdshader`, `WeaponTrail`, `SkillVFX` tra ô UV và dùng màu hành vũ khí. Không có hành thì giữ màu class. `tools/weapon_forge_test.gd` kiểm recipe, mesh, handslot, combo, class restriction, loot, lò rèn, save/load và màu vệt.
- Test headless Wave 9 đạt exit 0 gồm `prototype_smoke`, `weapon_forge_test`, `class_runtime_skill_test`, `combat_balance_test`, `skill_vfx_test`, `character_profile_test`, `profile_runtime_test`, `element_test`, `audio_test`, `dungeon_flow_test`. Cảnh báo chứng chỉ macOS và log `user://logs` là cảnh báo môi trường.

### Review Claude — Codex đợt 9 (2026-11-29)
- 14 test headless exit 0. 37 recipe vũ khí (ảnh `_review_weapons`: weapon_recipes.png) đa dạng hình dạng.
- Lỗi thấy trên ảnh `weapon_classes.png` (cần sửa): lớp **polearm** (Hiệp Sĩ) không thấy vũ khí trên tay; lớp **dagger** (Lữ Khách) tay không; **khiên** của one_hand_shield lơ lửng cạnh người (chưa gắn handslot.l đúng hướng).


## Codex đợt 10 — sửa cầm vũ khí và R2

- Sửa gốc cầm vũ khí trong `KayKitCharacter` và `WeaponForge`. Giáo có điểm cầm trên cán, dao găm có tỉ lệ cầm riêng, khiên được gắn ở `handslot.l`, cung ở tay trái, song vũ khí và quyền giữ đủ hai tay. Metadata `handslot`, mesh, thể tích, khoảng cách tâm AABB và độ dài vũ khí được kiểm tra headless trong `tools/weapon_forge_test.gd`.
- Biển R2 dùng các dải plane phủ kín vùng ngoài bờ tới xa, giữ `WATER_Y`, không phủ lên R0/R1/R2 đất liền. Mỏm đá Hải Đăng dùng cụm asset mountain/hill/rock và Quaternius rock/grass, gộp thành 6 batch với 23 mảnh trong kiểm tra hình học.
- `coast_stream_test` kiểm tra dải biển, batch mỏm đá, bờ chặn, tuyến đi Hải Đăng và save/load. Góc review thêm `07_hai_dang_tay_bac` để kiểm tra hướng tây-bắc.
- Cả 9 kiểm tra headless đợt 10 đều exit 0. Log có cảnh báo chứng chỉ macOS và renderer dummy. Ảnh và draw call thực tế còn chờ Claude chạy `_review_weapons.gd` và `_review_coast.gd` bằng Godot có cửa sổ. Script biển kiểm ngưỡng 150 draw call cho từng góc.

## Codex đợt 11 — kỹ năng quái riêng theo archetype

- 34 archetype dùng 41 kỹ năng đặc trưng, không còn archetype nào chỉ dùng skill chung. Quái thường giữ tối đa 2 skill, elite/boss tối đa 3 skill theo phase.
- `SkillVFX` dùng bảng recipe riêng cho cast, projectile, impact, telegraph, beam và màu từ `Elements.color`. Telegraph có quạt, vòng nhiều nhịp, nứt đất, tia quạt và vòng xoáy. Đạn cung, nỏ, cầu phép, dao và neo bay theo quỹ đạo.
- Thêm trạng thái gameplay cháy theo tick, chậm, độc theo tick, choáng, kéo/đẩy và buff bầy sói. HUD có icon trạng thái nhỏ, nhân vật có FX trạng thái ngắn.
- Thêm `BinbunFX.beam` với màu/material cache và tự giải phóng. Toàn bộ 62 key `BinbunFX.FX` cùng beam đã được dùng trong `prototype/` và đưa vào warmup.
- Kiểm tra headless đợt 11 đạt exit 0: `prototype_smoke`, `enemy_skill_variety_test`, `enemy_skill_test`, `enemy_archetype_test`, `combat_balance_test`, `skill_vfx_test`, `element_test`, `boss_phase_test`, `dungeon_flow_test`, `monster_asset_test`. Ảnh review cần chạy bằng cửa sổ với `tools/_review_enemy_skills.gd`.

## Codex đợt 12 — RPG Weapons, Treasure và Food (2026-11-29)

- data/weapons/recipes.json có thêm 70 model nguyên khối từ assets/rpg_weapons, bậc 01–07, rarity/weapon class/grip. WeaponForge build mesh GLB, đặt grip theo polearm/dagger/two-hand, áp weapon_material cho texture riêng, rune/aurora và nâng bậc cùng nguyên liệu.
- data/weapons/loot.json có tier theo vùng. WeaponLoot ưu tiên RPG tier, boss rơi 5–7. Bram bán tier 1–2. Hagan có lò rèn nâng tier.
- Treasure dùng prototype/world/treasure_chest.gd với bottom/top GLB, tween nắp/glow. prototype_main.gd quản lý xu, đồ rơi hữu hình, hút về người chơi, cap 30, save/load pending drops, chest key, boss gate Skeleton Key, map marker treasure.
- Food/Treasure data nằm trong data/items/food_treasure.json. CharacterStats hỗ trợ ghép 5 mảnh ngọc, ring slot, nấu ăn, food effects. Foraging đặt điểm nấm, quả, rau, quặng, đào kho báu ở R1/R2 với respawn/save.
- NPC làng/R2 dùng cuốc/xẻng, bánh/cá. Quầy chợ, bàn quán trọ, kho/bếp có props Food Mega Pack. UI túi đồ có ring slot, key HUD, portrait runtime.
- Test headless Wave 12 đạt: prototype_smoke, weapon_forge_test, treasure_loot_test, food_cooking_test, character_profile_test, profile_runtime_test, quest_chain_test, dungeon_flow_test, world_map_test, audio_test, world/coast_stream_test. Review cửa sổ: tools/_review_weapons.gd, tools/_review_treasure.gd, tools/render_food_treasure_icons.gd.
- Cảnh báo môi trường: macOS get_system_ca_certificates, renderer dummy RID/resource leaks. world/coast_stream_test còn in hai dòng material=null từ renderer dummy khi đọc fixture, nhưng test kết thúc exit 0 và không có Parse Error/SCRIPT ERROR.

## Codex đợt 13 — Bảng tên quái, chiêu Orc và ba chỉnh sửa vùng/vật phẩm

- Quái thường, elite và boss có bảng tên 3D dùng font CozyTheme. Bảng tên mờ ở rìa khoảng cách, mở rộng tầm khi quái vừa bị nhắm hoặc trúng đòn và ẩn khi chết. Kiểm tra spawn ghi nhận tối đa 12 quái hoạt động.
- Orc dùng hai nhát chém rìu, đập khiên gây choáng, giữ khiên 2,5 giây và đập rìu xuống đất ba nhịp. Kỹ năng dùng clip KayKit retarget cùng VFX bám vũ khí. Đã kiểm tra loại vũ khí của 34 archetype và 44 cặp archetype–chiêu. Bảng đối chiếu nằm trong `.plans/codex-progress-wave13.md`.
- Hai cụm đồ ăn làng dùng chung một surface MultiMesh, batch prop nhỏ tắt bóng đổ và có tầm hiển thị ngắn hơn. Kiểm đếm hình học ở góc quảng trường giảm từ 51 xuống 50 surface. Ước tính riêng phần gộp đồ ăn cho khoảng 153 draw call từ mốc 154. Mục tiêu ≤140 còn mở cho lượt đo cửa sổ bằng `tools/_review_village.gd`.
- Đổi tên hiển thị 70 recipe RPG theo bậc chất liệu và giữ nguyên ID để tương thích save cũ. Biển R2 có dải chuyển màu xanh ngọc vùng nông và sương xanh hơn. Góc `08_bai_nong_tay_bac` trong `tools/_review_coast.gd` dùng để xác nhận màu từ Hải Đăng.
- 19 kiểm tra headless đạt exit 0. Chi tiết ở `.plans/codex-result-wave13.md`. Còn review cửa sổ cho màu nước, khung hình chiêu Orc và ngân sách draw call.

## Codex đợt 14b — tiến trình dài hạn (2026-11-30)

- Đường cong EXP cấp 1–100 dùng `round(150 + 40L + 6L² + 0.0021L^4.2)`, có mô phỏng mốc 20/70/150/220 giờ trong `tools/progression_sim.gd`. EXP quái thấp cấp giữ penalty tối thiểu 10% từ `EnemyDB.exp_penalty`.
- `ProgressionSystem` bổ sung 10 hạng, trần cấp 10/20/…/100, vật phẩm thăng hạng, thử thách Bóng Tối Nội Tâm, phần thưởng điểm/ô ấn chú/bậc Trường Phái và Tinh Hoa sau cấp 100. `CharacterStats` lưu/tải các trường mới và migrate save cũ theo cấp hiện có.
- `data/skills/martial_arts/<class>.json` có 3 Trường Phái × 13 nút cho rogue, knight, mage, ranger và barbarian. `MartialArtsDB` kiểm tra điều kiện, mô tả, mastery 1–30, recipe VFX duy nhất. Menu nhân vật có tab Trường Phái và ấn chú.
- `data/skills/inner_arts/books.json` có 12 quyển với hiệu ứng mốc 2/4/6 và cộng hưởng hệ. `data/skills/mystic/skills.json` khai báo Khinh Công và Hỏa Ấn. Player có API kích hoạt và hai nút mobile trong HUD.
- R3 dùng profile loot riêng, vật phẩm hạng, 8 archetype R3 có skill/VFX runtime riêng, scene riêng và test asset. `region_report` đã chờ streamer R3 nạp xong trước khi raycast.
- Test headless chính và test mới đều đạt mã thoát 0. `tools/world/stream_escape_test.gd` vẫn báo lỗi ngân hàng suối tại x=-76 trong kiểm tra cũ. Đây là điểm còn mở của pipeline R1. Renderer dummy vẫn in cảnh báo RID/material/leak môi trường.

## Codex đợt 17a — Chòm Sao + Tinh Thể Aether (2026-12-01)
- `ConstellationDB` (8 chòm × 20 sao nhỏ + 1 sao lớn), `CharacterStats.star_points`/`constellation_stars` (+1 điểm/cấp, +3/thăng hạng, +1/tinh thể; save cũ được bù `(level-1)+3·realm` một lần). Sao lớn: +12% công, +12% máu, −8% sát thương nhận, +25% hồi mana, +30% sát thương chí mạng, −15% hồi chiêu, +20% phản ứng hành, +20% hồi máu.
- Tab "Chòm Sao" (`prototype/ui/constellation_tab.gd`). Claude: hình chòm vẽ tay (`ConstellationDB.SHAPES`, rải đều 21 sao theo nét).
- 45 Tinh Thể Aether (`data/world/aether_crystals.json`, tool `tools/world/place_crystals.gd` flood-fill chỗ đi tới được), `prototype/world/aether_crystals.gd`, lưu `crystals_found`, bản đồ hiện x/15 mỗi vùng. Claude phóng to viên + quầng sáng.
- Test: `constellation_test`, `aether_crystal_test`. Review cửa sổ: `tools/_review_constellation.gd -- <dir>`.
- Còn mở: mép đông Đầm Lầy (x≈−80, z≈−35) nhìn sang R1 thấy mảng xám bạc + biển (đường nối R1/R3/biển).

## Codex đợt 17b — Tinh luyện +15 + bộ trang bị vùng (2026-12-01)
- `MAX_PLUS` 15. +1..+10 luôn thành công; +11..+15 tỉ lệ 70/60/50/40/30%, thất bại giữ đồ + mất nguyên liệu, mỗi lần thất bại +10% (`refine_fails` trong entry, lưu save). Từ +11 mỗi cấp ×1.5 hiệu lực. Nguyên liệu mới `ore_gold` (+5..+9), `aether_shard` (+10..+14, rơi tinh anh/boss R2–R3, Hagan bán 900 vàng).
- `SetDB`: Bộ Lá Rừng Lam (r1), Bộ Sóng Bạc (r2), Bộ Bùn Tối (r3), mỗi bộ 4 món (giáp, 2 phụ kiện, nhẫn), thưởng 2/4 món; rơi 8% tinh anh / 35% boss vùng.
- Claude: bake icon 13 vật phẩm mới, tên đồ ≥+10 màu vàng cả ở lò rèn, khung chi tiết lò rèn cuộn được + thu nhỏ ô xem vũ khí khi nhiều dòng nguyên liệu. Review cửa sổ: `tools/_review_refine_set.gd -- <dir>`. Test: `refine_test`, `equipment_set_test`.
- Model bộ đồ đang mượn model có sẵn (la bàn, đèn lồng, nến, nhẫn bạc) — cần model riêng sau.
