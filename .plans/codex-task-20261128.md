# Nhiệm vụ cho Codex — 2026-11-28

Bạn là lập trình viên chính của dự án Godot 4.7 `Chronicles of Aether` (action RPG offline, mobile, màn ngang).
Claude sẽ review bằng test + ảnh chụp sau khi bạn xong. Làm TUẦN TỰ theo 3 phần A → B → C.
Sau MỖI bước nhỏ: chạy smoke test và ghi 1–2 dòng vào `.plans/codex-progress-20261128.md` (để nối tiếp được nếu bị ngắt).

## Đọc trước (bắt buộc)
- `docs/HANDOFF.md` — cách chạy, kiến trúc, quy ước, bẫy đã gặp, mục "Review 2026-11-28".
- `.plans/gameplay-story-direction.md` — cốt truyện chương 1 (beat 1–6).
- `prototype/vfx/binbun_fx.gd`, `prototype/vfx/skill_vfx.gd` — API hiệu ứng hiện tại.

## Quy ước bắt buộc
- GDScript có kiểu; tránh `:=` với Variant; không trộn tab/space trong một file (kiểm tra file trước khi sửa: `prototype_main.gd`, `prototype_player.gd`, `prototype_enemy.gd`, `prototype_entry.gd`, `ui/character_select.gd` dùng 4 dấu cách; `cozy_theme.gd`, `character_db.gd`, `skill_db.gd` dùng tab).
- UI: chỉ dùng `CozyTheme` (gỗ + giấy da). Không dùng style navy/glass. Không dùng ký tự ngoài font (●○▲▼✓✦★◆). Mọi chữ hiển thị là tiếng Việt có dấu, không hiện ID thô.
- VFX: KHÔNG bật `no_depth_test` cho hiệu ứng; vòng dưới đất dùng `SkillVFX.magic_circle/shockwave` (shader mềm). Không dựng hiệu ứng bằng BoxMesh/TorusMesh trơn.
- Thêm class_name mới → chạy `godot --headless --path . --import` trước khi test.
- Test tắt save: `SaveSystem.enabled = false`.
- Không xoá test cũ; sửa test nếu hành vi đổi có chủ đích.

## A. Luồng vào game: Splash → Menu chính
1. `prototype/prototype_entry.gd`: splash chỉ là logo + tagline, tự chuyển sau ~2.5s hoặc khi chạm. Bỏ chữ "Chương 1"/"Bắt đầu chương 1" khỏi splash, story và nút chọn nhân vật (đổi thành "BẮT ĐẦU HÀNH TRÌNH").
2. Menu chính (file mới `prototype/ui/main_menu.gd`): logo, các nút **Tiếp tục** (ẩn/mờ nếu chưa có save; hiện tên class + cấp + nhiệm vụ đang làm), **Chơi mới** (nếu đã có save → ModalPopup xác nhận ghi đè), **Cài đặt** (popup: âm lượng nhạc/hiệu ứng, rung — lưu vào `user://settings.json`), **Thoát** (chỉ hiện trên desktop).
3. Ảnh nền menu: viết `tools/render_menu_background.gd` dựng một cảnh bằng asset KayKit có sẵn (làng nhỏ, ngọn hải đăng/tháp trên mỏm đá, cây rừng, nhân vật Rogue đứng nhìn xa, hoàng hôn ấm, đom đóm) và render ra `assets/ui/menu/menu_background.png` (1920x1080, có thể render 2x rồi thu nhỏ). Menu dùng ảnh này + lớp đom đóm/ánh sáng động nhẹ vẽ bằng Control. Chạy tool để tạo ảnh thật và commit ảnh vào assets.
4. Chơi mới → story onboarding (3 trang) → chọn nhân vật → gameplay. Tiếp tục → vào thẳng gameplay.
5. Cập nhật `tools/prototype_entry_test.gd` cho luồng mới (splash → menu → chơi mới → story → chọn nhân vật; và nhánh tiếp tục khi có save giả).

## B. Hệ thống nhiệm vụ dạng chuỗi (kiểu Genshin) + chương tự chuyển
Mục tiêu: không có màn hình "chọn chương". Chương chỉ là nhãn của chuỗi nhiệm vụ chính; xong nhiệm vụ cuối chương → banner chương mới hiện TRONG GAME và nhiệm vụ kế tiếp tự được giao.
1. Dữ liệu: `data/quests.json` (hoặc `prototype/rpg/quest_db.gd`). Mỗi quest: `id, chapter, title, type ("main"|"side"), giver_npc, prerequisites[], objectives[], rewards{exp,gold,items[]}, next[], dialogue_start[], dialogue_complete[]`.
   Loại objective: `talk(npc)`, `reach(area_id, pos, radius)`, `kill(archetype|tag, count)`, `collect(item_id, count)`, `clear_dungeon(id)`, `defeat_boss(id)`.
2. `prototype/rpg/quest_manager.gd`: trạng thái từng quest (locked/available/active/completed/rewarded), tiến độ objective, signal `quest_started/quest_updated/quest_completed/chapter_started`, `to_dict/from_dict` lưu vào SaveSystem (tương thích save cũ: map `quest_count/quest_accepted/quest_rewarded/dungeon_cleared` sang quest tương ứng).
3. Chương 1 "Kẻ Rơi Từ Sao" theo `.plans/gameplay-story-direction.md`: tỉnh dậy → gặp Eira → điều tra nghĩa địa (reach + kill 3 + nhặt manh mối) → quay về Eira → (nhận thưởng, giới thiệu lò rèn) → mở cổng Hầm Hải Đăng → dungeon 2 phòng → hạ Vệ Binh Aether → hội thoại kết → tự chuyển "Chương 2 · Hải Đăng Tắt Lửa" với 1 quest mở đầu (có thể chỉ là talk + reach làm placeholder).
   Thêm 2 nhiệm vụ phụ: thợ rèn (thu thập quặng → rèn +1 miễn phí), thương nhân (giao đồ / diệt quái quanh làng).
4. Nối vào `prototype_main.gd`: thay logic quest hardcode (`quest_count`, `_quest_text`, cổng dungeon dùng `quest_rewarded`) bằng QuestManager. HUD quest panel hiện quest đang theo dõi + mục tiêu + tiến độ; marker mục tiêu trên minimap/world map; NPC có dấu "!" (có quest) / "?" (trả quest) bằng Label3D hoặc icon.
5. Banner chuyển chương (overlay giấy da + chữ lớn, tự ẩn sau ~3s) và toast "Nhiệm vụ mới".
6. Test mới `tools/quest_chain_test.gd`: chạy hết chuỗi chương 1 tới khi `chapter_started(2)` bắn ra; test save/load giữa chuỗi khôi phục đúng quest và tiến độ. Giữ `dungeon_flow_test`, `boss_phase_test` chạy được.

## C. VFX kỹ năng + kỹ năng quái/boss
Bộ Binbun (CC0) đã có trong `assets/BinbunVFX_Vol2` với 20 hiệu ứng (xem `BinbunFX.FX`): hit/impact/big_impact, slash/swing/claw/charge/shield, fire area/cast/projectile, zap/lightning ball, evil area/ball/projectile, status shatter. Dùng `BinbunFX.spawn(parent, key, pos, [primary, secondary, tertiary], scale, yaw, lifetime, speed)` — mọi hiệu ứng đổi màu được.
1. Rà toàn bộ kỹ năng chủ động của 5 class (`SkillDB`) — mỗi kỹ năng có VFX riêng phân biệt được (kết hợp 2–3 hiệu ứng Binbun + vòng mềm), màu theo class (Rogue teal, Knight vàng, Mage cam/tím/băng, Ranger xanh lá, Barbarian cam đất). Đánh thường dùng `hit`, chí mạng `impact`. Đòn đánh thường của từng class có vệt/hit hợp vũ khí (cung bắn đạn, trượng bắn cầu nhỏ).
2. Kỹ năng quái (file mới `prototype/rpg/enemy_skills.gd` hoặc mở rộng `EnemyDB`): mỗi archetype có 0–2 kỹ năng với `cooldown, windup, range, damage_mult, telegraph`.
   - Telegraph BẮT BUỘC: vòng/khu vực đỏ mềm dưới đất hiện trong thời gian windup (dùng shader `soft_ground_fx` hoặc thêm mode mới "cảnh báo" — vùng đỏ lấp đầy dần theo thời gian) → người chơi có thể né.
   - Quái thường: không kỹ năng hoặc 1 đòn mạnh. Veteran/Elite: 1–2 kỹ năng (lao tới, chém vòng, ném xương). 
   - Boss Vệ Binh Aether: phase 1 đập đất AOE + chém quạt phía trước; phase 2 thêm lao tới + gọi 2 hộ vệ; phase 3 mưa cầu tối (`evil_projectile`/`evil_ball`) rơi vào vị trí người chơi + vùng `evil_area`. Mỗi kỹ năng có telegraph, VFX Binbun, rung camera nhẹ khi trúng.
   - Logic trong `prototype_enemy.gd` (state: idle/chase/windup/active/recover), không phá `phase_changed`, `defeated`.
3. Test: `tools/enemy_skill_test.gd` (boss dùng được ít nhất 1 kỹ năng mỗi phase, telegraph xuất hiện trước sát thương, né trong windup → không mất máu). Mở rộng `tools/skill_vfx_test.gd` để chụp thêm kỹ năng các class khác và kỹ năng boss.

## Kiểm tra cuối (bắt buộc trước khi báo xong)
- Toàn bộ test headless trong HANDOFF + test mới đều exit 0, không có `SCRIPT ERROR`.
- Smoke in `[action_overlap] none`, `[action_arc] ok`, `all_inside=true`.
- Cập nhật `docs/HANDOFF.md` (kiến trúc mới, cách chạy test mới) và `.plans/codex-progress-20261128.md` (tóm tắt + việc còn dở).
