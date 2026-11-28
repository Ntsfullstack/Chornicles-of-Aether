# Tiến độ Codex 2026-11-28

- Bắt đầu kiểm tra repo. Chưa có file tiến độ cũ. Baseline hiện tại có splash/story/chọn nhân vật, quest hardcode và chưa có menu chính/QuestManager/kỹ năng quái.
- Baseline `tools/prototype_smoke.gd` có đủ ba mốc HUD và không có SCRIPT ERROR.
- A1. Splash chỉ còn logo và tagline, nhận chạm hoặc chờ 2,5 giây. Bỏ nhãn chương khỏi onboarding và nút chọn nhân vật. Smoke đạt.
- B1/B2. Thêm `data/quests.json` và `QuestManager` với objective talk/reach/kill/collect/clear_dungeon/defeat_boss, trạng thái, save/load tương thích legacy và tự nối chương.
- B3. Nối QuestManager vào gameplay HUD, minimap, NPC marker, dungeon và boss. `quest_chain_test` đạt `chapter_2_opening=active save_load=ok`; smoke giữ `[action_overlap] none`, `[action_arc] ok`, `all_inside=true`.
- C1. Thêm EnemySkills, state idle/chase/windup/active/recover, telegraph đỏ mềm trước sát thương, charge/fan/ground slam, summon hộ vệ và dark rain theo phase. `enemy_skill_test` đạt `phases=1,2,3 telegraph_before_damage=true two_guards=true dodged=true`.
- C2. Rà VFX toàn bộ class, thêm VFX riêng cho đòn cơ bản, đạn cung/cầu phép, màu theo class, VFX kỹ năng boss và mở rộng `skill_vfx_test`. Smoke và test VFX headless exit 0.
- C3. Render lại `assets/ui/menu/menu_background.png` bằng mesh KayKit và bộ rasterizer headless 1920x1080. Cập nhật HANDOFF. Còn cảnh báo UID cũ trong scene Binbun và cảnh báo hệ thống macOS về chứng chỉ khi chạy headless, không có SCRIPT ERROR trong các test chính.
