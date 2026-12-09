# Kết quả rà soát và sửa VFX 3 lớp (Lữ Khách, Hiệp Sĩ, Pháp Sư)

## Tổng hợp số liệu (106 kỹ năng chủ động, đã đối chiếu ảnh trực tiếp)
- **Tổng số mục kiểm tra**: 106 (70 mục từ 4 file `.plans/feedback/*.md` + 36 kỹ năng chủ động còn lại; không tính 3 skill legacy Rogue).
- **Đạt sẵn (xác nhận qua `/tmp/recheck-before`)**: **62** (44 trong góp ý người chơi + 18 trong nhóm còn lại).
- **Đã sửa và kiểm chứng đạt (qua `/tmp/recheck-after`)**: **44** (26 trong góp ý người chơi + 18 trong nhóm còn lại):
  - Lữ Khách (`rogue`): **9** skill (`1_08`, `2_01`, `2_05`, `2_11`, `3_01`, `3_05`, `3_10`, `3_11`, `wave14_active_3`).
  - Hiệp Sĩ (`knight`): **17** skill (`armor_break`, `1_04`, `1_07`, `2_01`, `2_04`, `2_05`, `2_07`, `2_11`, `2_12`, `3_01`, `3_02`, `3_07`, `3_11`, `wave14_active_1/3/5/6`).
  - Pháp Sư (`mage`): **18** skill (`fire_bolt`, `1_04`, `1_07`, `1_11`, `1_12`, `2_01`, `2_05`, `2_07`, `2_11`, `3_01`, `3_02`, `3_05`, `3_07`, `3_08`, `wave14_active_1/2/3/5`).
- **Còn chưa sửa được**: **0**.

## Nguyên nhân chính đã khắc phục
- Tăng cường độ sáng additive của `_make_fx_mat` để hiệu ứng đọc rõ trên sàn sáng Phòng Tập; loại bỏ khối phẳng ở `knight_martial_2_05`, `knight_martial_2_12`, `mage_martial_3_02`.
- Thêm lớp `spirit:rogue_blades` (8 chế độ) cho các skill phi kiếm/đâm/xích/phi tiêu/mưa axit/bẫy của Rogue; đổi `anim` của `rogue_martial_1_08` sang `Throw`.
- Nghiêng mặt khiên về phía camera 3/4 (`-34°`) cho 4 skill khiên Hiệp Sĩ; sửa lỗi ghi đè `scale` ở `_SpearFx` và rút ngắn đuôi cầu lửa để không thò sau lưng Pháp Sư.
- Tôn trọng ngân sách mobile (≤ 1 hệ hạt ≤ 36 hạt/lớp, shader/material dùng chung); không sửa gameplay hay asset gốc.

## Kiểm định bắt buộc (đều ĐẠT)
- `godot --headless --path . --script res://tools/skill_fx_kit_test.gd`: **PASS** (`assets=50 variants=224 layers=335`, exit 0).
- `godot --headless --path . --script res://tools/_audit_class_skills.gd -- rogue/knight/mage`: **PASS** (0 skill gây sát thương có `dmg=0`; 4 skill `dmg=0` của Knight đều là buff/counter/tường phòng thủ).
- `godot --headless --path . --script res://tools/training_grounds_test.gd`: **TRAINING GROUNDS TEST PASSED (152 casts)**.
- Kiểm trùng lớp Binbun chính trong mỗi lớp (`rogue`, `knight`, `mage`): **`[]`** cho cả 3 lớp.

## Chi tiết
- Bảng đối chiếu đầy đủ 106 mục + ảnh trước/sau: `.plans/fx-recheck-checklist.md`.
- Chỉ sửa đúng 3 file trong phạm vi cho phép: `prototype/vfx/skill_fx_kit.gd`, `data/skills/fx_variants.json`, `data/skills/martial_arts/rogue.json`.
