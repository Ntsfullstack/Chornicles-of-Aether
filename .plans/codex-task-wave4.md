# Codex task — Đợt 4: sửa kẹt dưới suối + tối ưu draw call + D1 Hầm Hải Đăng nhiều phòng

Plan gốc: `docs/PLAN_WORLD_MAP.md` (mục 3, 8.8, lộ trình bước 5 "D1"). Đọc mục cuối `docs/HANDOFF.md` (các sửa của Claude: sương depth `FOG_*`, `occlusion_target` + `vegetation.gdshader`, `SkillVFX._ground_at` dò tia, cầu gỗ KayKit `_bridge`/`_piece_multimesh`, `_stream_banks`, vệt chém, nhuộm quái) — giữ nguyên tinh thần các sửa đó.
Repo đã là git (nhánh `main`). KHÔNG commit/push — Claude sẽ review rồi commit.

## Quy tắc bắt buộc (như các đợt trước)
- Godot 4.7.2, GDScript typed, KHÔNG `:=` với Variant. KHÔNG trộn tab/space trong một file (kiểm tra trước khi sửa; file mới 4 space).
- Thêm class_name → `godot --headless --path . --import`.
- KHÔNG chạy Godot có cửa sổ. Test headless có timeout `perl -e 'alarm 300; exec @ARGV' godot --headless ...`. Không chạy: graveyard_test, character_menu_test, shop_forge_save_test, reward_click_test, kaykit_anim_test, hexagon_fit_test, các tool `_review_*`/`_probe_*`.
- Sao lưu file sẽ sửa vào `.plans/backup-before-codex-wave4/`. Tiến độ `.plans/codex-progress-wave4.md`. Không hỏi lại. Save cũ phải tải được.

## A. (ƯU TIÊN) Người chơi bị kẹt dưới suối không lên được
Người dùng báo: xuống lòng suối R1 rồi không leo lên được. Nguyên nhân khả dĩ:
- `r1_forest_builder._stream_banks()` (Claude thêm) dựng 2 tường vô hình dọc bờ (stream_z ± STREAM_HALF+0.35, cao 4 m). Chỉ chặn người ở ngoài; ai đã ở trong (save cũ trong suối, bị quái đánh bật, né/dash xuyên, rơi từ cầu…) thì bị nhốt.
- Bờ suối dốc (lòng −1.7 m, bờ ~+1 m trong ~3 m) có thể vượt `floor_max_angle`.
Yêu cầu (chọn giải pháp chắc chắn, không chỉ vá một chỗ):
1. Bỏ tường dọc bờ. Cho phép lội suối nông: lòng suối đi được, người chơi đi chậm hơn (vd ×0.6) khi ở trong nước, có VFX gợn nước/tóe nhẹ dưới chân (Kenney/Binbun có sẵn, nhẹ), không dash xuyên địa hình.
2. Bờ suối luôn leo lên được: làm thoải độ dốc bờ trong heightmap R1 (`tools/world/gen_r1_maps.gd` → bake lại `heightmap`/chunk/`stream.res`) hoặc đặt các dải dốc/bậc đất ra vào suối mỗi ~10–15 m dọc hai bờ; đảm bảo góc dốc < `floor_max_angle` của người chơi. Kiểm tra cả hai bờ trên toàn chiều dài suối.
3. Vẫn không được chui vào gầm cầu: giữ tường hông cầu (đã kéo xuống lòng suối) và chặn hai đầu khoảng gầm cầu theo dòng chảy sao cho đi dọc lòng suối cũng không vào được gầm.
4. Lưới an toàn chung: nếu người chơi đứng yên vị trí (không tiến được) trong vùng nước/hố > 3 s, hoặc y thấp hơn mặt đất hợp lệ, đưa về điểm đất đi được gần nhất (dò tia/`WorldData`), không chỉ `respawn_point` xa. Áp dụng cả khi tải save có vị trí nằm trong lòng suối/trong vách.
5. Quái cũng không kẹt dưới suối (navigation/leash xử lý được, hoặc quái không xuống suối).
6. Test `tools/world/stream_escape_test.gd` (headless): đặt người chơi ở nhiều điểm trong lòng suối dọc chiều dài (ít nhất 10 điểm, cả gần cầu) → điều khiển đi về phía bờ gần nhất → phải lên được bờ trong ≤ 4 s; thử đi dọc lòng suối vào gầm cầu → không lọt vào vùng dưới mặt cầu; tải save có vị trí trong suối → không kẹt.

## B. Tối ưu draw call R1 (ngân sách plan 8.8 ≤ 150)
Đo của Claude (`tools/_review_world.gd`, 1920×1080): cổng bắc 199 calls, trại sơn tặc 183 (các góc khác 83–133). Giảm xuống ≤ 150 ở mọi góc mà không làm rừng thưa đi rõ rệt: gộp MultiMesh theo loài trên nhiều chunk gần nhau, giảm số surface/vật liệu (cỏ/hoa dùng chung atlas/material), `visibility_range` hợp lý cho bụi/cỏ, tắt bóng đổ cho cỏ/hoa/bụi nhỏ, prop trại sơn tặc gộp MultiMesh hoặc bỏ outline pass cho vật nhỏ ở xa. Ghi số trước/sau vào tiến độ (đo bằng Performance trong headless nếu được; nếu headless không đo được draw call, ghi ước lượng số node hiển thị và để Claude đo bằng `_review_world`).

## C. D1 — Thư viện phòng + Hầm Hải Đăng 6 phòng (plan mục 3, lộ trình bước 5)
1. Thư viện phòng dùng lại: `world/rooms/*.tscn` (hoặc builder script) dựng từ KayKit Dungeon (`assets/kaykit/dungeon`, 211 model), mỗi phòng có điểm nối cửa chuẩn (N/S/E/W), kích thước lưới chuẩn. Ít nhất 6 mẫu: phòng chiến đấu nhỏ, phòng chiến đấu lớn, hành lang, phòng câu đố, phòng thưởng, phòng boss (dùng lại sàn đấu hiện có).
2. `data/world/dungeons.json`: định nghĩa Hầm Hải Đăng = danh sách phòng + nối cửa + quái mỗi phòng (dùng archetype đợt 2) + câu đố. Builder ghép phòng từ json (thay `_build_dungeon_arena` hiện tại; giữ phòng boss + boss Vệ Binh Aether như cũ).
3. Hầm Hải Đăng 6 phòng: lối vào → phòng chiến đấu (xương + Xương Nỏ) → hành lang → **phòng câu đố thuộc tính** (vd: châm 3 đuốc bằng đòn Hỏa theo thứ tự / bắn Kim vào cột thu lôi để mở cửa — dùng `Elements` và hành class/hành phụ đã có; có gợi ý chữ trên tường/bia) → phòng chiến đấu lớn (Xương Nổ + Pháp Sư Triệu Hồi) → **phòng thưởng** (rương có đồ hiếm) → phòng boss.
4. Cửa khoá: cửa phòng đóng (song sắt/cửa KayKit) khi có quái, mở khi dọn sạch; cửa câu đố mở khi giải xong. Có telegraph/âm thanh hình ảnh khi cửa mở (VFX nhẹ).
5. Quest: `ch1_room_1`, `ch1_room_2` hiện có — cập nhật chuỗi `data/quests.json` theo phòng mới (dùng POI/room id), giữ `ch1_boss` và các bước sau; tương thích save cũ (save đang ở giữa hầm cũ → đưa về lối vào hầm mới).
6. Bản đồ hầm (`MapArea` dungeon) cập nhật bounds/ảnh theo bố cục mới; tool `tools/render_world_map.gd` vẫn chụp được (Claude chạy).
7. Tool review `tools/_review_dungeon.gd` (KHÔNG chạy): chụp mỗi phòng 1 ảnh + phòng câu đố trước/sau khi giải + cửa đóng/mở, in Performance.
8. Test `tools/dungeon_rooms_test.gd` (headless): ghép đủ 6 phòng không chồng lấn, cửa khoá/mở đúng điều kiện, câu đố giải được bằng đúng hành (sai hành không mở), đi từ lối vào tới boss được, rương thưởng cho đồ.

## Kiểm tra cuối (báo exit code từng test, không SCRIPT ERROR/Parse Error)
`prototype_smoke`, `world/stream_escape_test`, `world/world_stream_test`, `world/region_report`, `dungeon_rooms_test`, `dungeon_flow_test`, `boss_phase_test`, `quest_chain_test`, `world_map_test`, `element_test`, `enemy_archetype_test`, `enemy_skill_test`, `combat_balance_test`, `class_runtime_skill_test`, `skill_vfx_test`, `profile_runtime_test`, `character_profile_test`, `prototype_entry_test`.
Cập nhật `docs/HANDOFF.md` mục "Codex đợt 4". Kết quả cuối (tiếng Việt, ngắn) ghi vào file -o.
