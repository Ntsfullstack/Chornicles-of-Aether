# Kết quả hoàn thiện VFX — Xạ Thủ (`ranger`) & Chiến Binh (`barbarian`)

## Tóm tắt thực hiện
- Đã chạy `godot --headless --import` và chụp lưới khung hình toàn bộ **73 kỹ năng chủ động** (37 `ranger`, 36 `barbarian`) ở góc mặc định (`C:/tmp/rb-fx`) và **17 kỹ năng thú/linh thể** ở góc nhìn ngang `REVIEW_SIDE=1` (`C:/tmp/rb-side`).
- Đã xem trực tiếp toàn bộ ảnh chụp và kiểm tra tư thế con vật: sói, nai, cóc, đại bàng, diều hâu, bò rừng, golem đều đúng loài, đứng 4 chân nằm ngang trên mặt đất, đầu hướng về phía di chuyển.

## Các điểm đã sửa và chụp lại kiểm chứng
1. **`root_trap` (Bẫy Rễ)**: thêm mode `root_trap` trong `prototype/vfx/skill_fx_kit.gd` (vòng bẫy xanh + 8 rễ cây trồi lên ôm chặt mục tiêu), thêm recipe `ranger_root_trap_vines` trong `data/skills/fx_variants.json`, cập nhật `vfx_recipe` trong `data/skills/martial_arts/ranger.json` và thêm icon `assets/icons/skills/ranger_root_trap_vines.png`.
2. **`ranger_martial_2_08` (Cóc Độc Khổng Lồ)**: tăng tỉ lệ thân cóc (`1.15` → `1.65`) để thấy rõ từ camera mặc định.
3. **`ranger_martial_3_08` (Vua Nai Giáng Thế)**: tăng tỉ lệ Vua Nai (`0.72` → `1.02`) để nổi bật rõ gạc và dáng nai 4 chân trên mục tiêu.
4. **`barbarian_wave14_active_2` (Ném Tảng Đá)**: tăng kích thước tảng đá bay (`1.15` → `1.45`) và thời gian bay (`0.36s` → `0.44s`), thấy rõ quỹ đạo ném từ tay tới mục tiêu trước khi vỡ 12 mảnh.
5. **`barbarian_martial_3_01` (Vuốt Sói)**: tăng cỡ và thời lượng 3 vết cào (`1.85` → `2.35`, `0.42s` → `0.52s`) để nổi rõ hơn.
6. **`barbarian_martial_2_01` (Búa Lở Núi)**: chụp lại tách biệt khỏi hào quang Trăng Máu, xác nhận sóng chấn động + mảnh đá rõ ràng.

## Kết quả kiểm tra bắt buộc
- `skill_fx_kit_test.gd`: **PASS** (exit 0, `assets=50 variants=240 layers=352 alive_after=124`).
- `_audit_class_skills.gd -- ranger`: **PASS** (exit 0, 37 kỹ năng; chỉ `ranger_martial_3_13` buff `dmg=0`).
- `_audit_class_skills.gd -- barbarian`: **PASS** (exit 0, 36 kỹ năng; chỉ `barbarian_martial_3_13` buff `dmg=0`).
- `training_grounds_test.gd`: **PASS** (exit 0, `TRAINING GROUNDS TEST PASSED (152 casts)`).
- Kiểm tra trùng hiệu ứng Binbun chính trong `ranger` và `barbarian`: **0 trùng lặp**.
- Bảng kiểm chi tiết: [rb-fx-checklist.md](file:///c:/Users/hotbo/.gemini/antigravity/scratch/Chornicles-of-Aether/.plans/rb-fx-checklist.md).
