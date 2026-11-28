Bạn là dev Godot. Nhiệm vụ: tạo một PROTOTYPE CHƠI ĐƯỢC tập trung vào UI và định hướng asset cho game Action RPG fantasy, mobile, màn hình ngang, Godot 4.7.2 (renderer Mobile). Đọc trước: docs/PLAN_VERTICAL_SLICE.md (plan đã duyệt, art style = 3D low-poly stylized, camera 3/4 cố định nghiêng ~50°, palette trong plan và bên dưới). Có thể gọi MCP ai-memory (memory_query/memory_status) để lấy bối cảnh dự án.

Project hiện có (KHÔNG xoá, KHÔNG sửa các file sẵn có trừ khi ghi rõ dưới đây):
- project.godot (viewport 1920x1080, stretch canvas_items/expand, sensor landscape, autoload GameState/AudioManager/Router)
- ui/theme/theme_builder.gd + palette.gd + fantasy_theme.tres (theme navy/vàng góc vát; type variation: PrimaryButton, GhostButton, IconButton, ChoiceButton, MenuTile, GlassPanel, DialoguePanel, NamePlate, CurrencyPill, TitleLabel, HeaderLabel, MutedLabel, GoldLabel, NameLabel)
- ui/components/: safe_area.gd (SafeArea), modal_popup.gd (ModalPopup), settings_panel.gd, vector_icon.gd (VectorIcon, icon vẽ vector), sky_background.gd, character_portrait.gd, aether_motes.gd
- scenes/story/story_scene.gd: runner hội thoại JSON (data/story/*.json)
Hãy TÁI SỬ DỤNG theme và các component này.

YÊU CẦU PROTOTYPE (đặt toàn bộ code mới trong res://prototype/, scene chính res://prototype/prototype_main.tscn; chỉ được sửa project.godot để thêm input actions nếu cần — KHÔNG đổi run/main_scene):
1. Thế giới 3D greybox nhỏ (~60x60m) dựng HOÀN TOÀN bằng primitive mesh của Godot (Box/Cylinder/Capsule/Prism/Sphere) — không tải asset ngoài: mặt đất, cây low-poly (thân cylinder + tán prism/sphere), đá, vài ngôi nhà, một cổng dungeon. Toon shader dùng chung (res://prototype/shaders/toon.gdshader): ramp 3 bậc, rim light, tham số màu theo palette. Một DirectionalLight3D có bóng, WorldEnvironment có fog nhẹ, bóng đổ ngả tím (#4A3B5C).
   Palette: navy #141B33, navy trung #26335C, vàng cổ #D9A944, kem #F2E6C9, rêu #5E8C4A, đất nung #C2633D, teal #6FB3B8, tím bóng #4A3B5C.
2. Nhân vật người chơi ghép từ primitive (thân, đầu, mũ trùm, kiếm) cao ~3,5 đầu, CharacterBody3D: chạy, né lướt (có i-frame), combo đánh 3 đòn (hitbox Area3D), 2 kỹ năng có hồi chiêu, tự quay về quái gần nhất khi đánh. Camera 3/4 cố định đi theo mượt.
3. 3 con quái primitive (slime/sói) AI đơn giản: đuổi theo, báo trước đòn (vòng đỏ dưới đất), tấn công, nhận sát thương, chết rơi loot. Số sát thương bay lên, hit-stop ngắn, rung camera nhẹ.
4. HUD mobile (dùng theme + SafeArea): joystick ảo multi-touch góc trái; cụm nút góc phải (Đánh lớn, Né, Kỹ năng 1, Kỹ năng 2, Ulti) có overlay hồi chiêu; góc trái trên: chân dung + thanh máu + năng lượng + level; góc phải trên: minimap tròn (vẽ bằng _draw, chấm người chơi/quái) + nút Túi đồ, Nhiệm vụ, Menu; tracker nhiệm vụ bên phải ("Tiêu diệt slime 0/3"); thanh máu nổi trên đầu quái. Hỗ trợ cả bàn phím trên PC (WASD, J đánh, K né, U/I kỹ năng, Space ulti, Tab túi đồ).
5. Menu Túi đồ/Trang bị (mở bằng nút, tạm dừng game): lưới ô vật phẩm có viền màu độ hiếm, panel chi tiết, 4 ô trang bị (vũ khí, giáp, 2 phụ kiện) + chỉ số. Dữ liệu item mẫu bằng Resource (ItemData) 6–8 món.
6. Một NPC trong làng: lại gần hiện nút "Nói chuyện", mở overlay hội thoại dùng lại phong cách DialoguePanel/NamePlate (có thể viết DialogueOverlay mới tái dùng logic runner), giao nhiệm vụ giết 3 slime; hoàn thành thì nhận thưởng (popup ModalPopup).
7. Mọi text tiếng Việt. Không dùng ký tự đặc biệt ngoài font Be Vietnam Pro (tránh ✦ ✓ ★).
8. Chỉ dùng GDScript có kiểu rõ ràng (Godot 4.7). Tránh `:=` với giá trị Variant (lỗi suy luận kiểu). Dictionary key trùng từ khoá/method (`if`, `set`) phải dùng ngoặc vuông.
9. Viết tools/prototype_smoke.gd (extends SceneTree) nạp prototype_main.tscn chạy ~120 frame rồi quit, để kiểm tra không lỗi.

KIỂM TRA: nếu chạy được, chạy `godot --headless --path . --import` rồi `godot --headless --path . --script res://tools/prototype_smoke.gd` và sửa đến khi không còn SCRIPT ERROR. Nếu sandbox không cho chạy godot, ghi rõ trong báo cáo.

BÁO CÁO CUỐI (tiếng Việt): danh sách file đã tạo/sửa, cách chạy prototype (mở scene nào / lệnh nào), kết quả kiểm tra, những gì chưa làm được hoặc là placeholder.
