BƯỚC 2: TRIỂN KHAI plan tại .plans/ui-polish-plan.md (do bạn viết ở bước trước). Đọc lại plan + code trước khi sửa. Có thể gọi MCP ai-memory.

Cách làm BẮT BUỘC (môi trường hay mất kết nối giữa chừng):
- Làm tuần tự đúng 6 giai đoạn trong mục 4 của plan. Sau MỖI giai đoạn: (a) chạy `godot --headless --path . --import` nếu có file mới, (b) chạy `godot --headless --path . --script res://tools/prototype_smoke.gd` và sửa đến khi KHÔNG còn SCRIPT ERROR / Parse Error, (c) ghi thêm 3–6 dòng vào .plans/ui-polish-progress.md: giai đoạn nào xong, file nào đã sửa, còn gì dở. Không để code ở trạng thái biên dịch lỗi khi chuyển giai đoạn.
- Nếu .plans/ui-polish-progress.md đã có nội dung (lượt trước bị ngắt), đọc nó và LÀM TIẾP từ giai đoạn dở, không làm lại phần đã xong.

Ràng buộc (nhắc lại):
- Không đổi logic gameplay/cân bằng/lưu game; giữ API CharacterStats, SkillDB, ItemDB, SaveSystem, PrototypePlayer, PrototypeEnemy; giữ tên node HUD mà tools/prototype_smoke.gd và các test dựa vào (action_buttons dict với key attack/dodge/skill_one/skill_two/ultimate, bag_badge, npc_prompt, quest_label, character_menu, shop_menu, các hàm _open_inventory/_interact/_save_game...). Nếu đổi bố cục nút kỹ năng phải giữ cung bán kính 220px quanh tâm nút Đánh (test [action_arc]) và không chồng nhau.
- Font Be Vietnam Pro cho mọi chữ tiếng Việt; không dùng ký tự ngoài font (●○▲▼✓✦★). Icon: assets/icons/game-icons/*.svg (tải thêm từ raw.githubusercontent.com/game-icons/icons/master/<tác giả>/<tên>.svg nếu cần, bỏ path nền `<path d="M0 0h512v512H0z"/>`, ghi tên vào CREDITS.md).
- GDScript 4.7 có kiểu; tránh `:=` với Variant; giữ kiểu thụt lề của từng file (tab hoặc 4 dấu cách, không trộn).
- Hiệu năng mobile: không blur/BackBufferCopy mỗi frame; texture tự sinh nên cache static.
- Không sửa res://assets/kaykit, res://scenes (bản nháp cũ).

Kiểm tra cuối: smoke test sạch lỗi và in `[action_overlap] none`, `[action_arc] ok`, `all_inside=true`. Nếu được phép chạy cửa sổ thì chạy thêm tools/character_menu_test.gd, tools/shop_forge_save_test.gd, tools/reward_click_test.gd (cần đối số thư mục ảnh, vd `-- /tmp/ui_shots`); nếu sandbox chặn thì ghi rõ.
Báo cáo cuối tiếng Việt ngắn gọn: giai đoạn đã xong, file đã sửa, kết quả kiểm tra, việc còn lại.
