# Kết quả sửa hình 3 con triệu hồi

## Đã sửa (chỉ `prototype/vfx/skill_fx_kit.gd` & `data/skills/fx_variants.json`)
- **Golem Đá Hộ Vệ** (`barbarian_martial_2_08`, `stone_golem`):
  - Dùng model `assets/characters/monsters/highland_golem.tscn` (`Skeleton_Golem.glb`, Rig_Large), phóng cao ~1,8× nhân vật, đặt lệch trước-phải `[2.15, 0.0, 1.85]` để hoàn toàn lộ rõ trước camera mặc định.
  - Gắn tinh thể rune vàng phát sáng trên ngực/lưng/vai/mắt, vòng rune + mảnh đá bay quanh thân; phát animation `Melee_Unarmed_Punch` / `Melee_Unarmed_Idle` / `Walking_A` (luôn đứng thẳng vung nắm đấm, không nằm sấp).
- **Đại Bàng Linh Hồn** (`ranger_martial_1_08`, `spirit_eagle`):
  - Dựng riêng `_build_spirit_eagle` nhiều mảnh 3D có độ dày (`_build_sculpted_feather_3d`, `_build_eagle_torso_mesh`) + shader `fx_ghost.gdshader` viền fresnel xanh lục/trắng phát sáng: thân thuôn, đầu trắng mỏ khoằm vàng 2 đốt, chân vuốt, đuôi quạt 7 lông, hai cánh 2 khớp sải > 3,5 m (lông sơ cấp xoè ngón).
  - Sửa lỗi xoay trục khiến lông cũ dựng đứng; bổ sung bay lượn nghiêng cánh trên cao rồi bổ nhào xuống quái kèm 3 dải vệt sáng `ImmediateMesh` sau đầu cánh và đuôi (giữ nguyên `companion_hawk`).
- **Cóc Độc Khổng Lồ** (`ranger_martial_2_08`, `giant_toad`):
  - Kiểm tra `swamp_toxic_frog.tscn` và `assets/ui/bestiary/swamp_toxic_frog.png`: scene này thực chất dùng `generated_body = "slime_wood"` (hình cầu slime có 2 lá, không phải cóc), nên dựng giải phẫu cóc 3D rõ nét trong `_build_giant_toad` bằng các đốt chân nối khớp chính xác (`_add_limb_segment`).
  - Dáng cóc gù lưng xanh đậm/tím độc, 2 mắt vàng lồi có đồng tử ngang, túi họng tím phập phồng, tuyến nọc + mụn độc, 4 chân chạm đất (2 chân sau gập chữ Z 3 ngón xoè rộng), nhảy + phun nọc + phóng lưỡi hồng-tím dài có giọt độc rơi; đặt lệch `[1.85, 0.0, 2.15]` quay chếch về phía mục tiêu.

## Kiểm tra bắt buộc
- `godot --headless --import`: OK.
- `godot --headless -s tools/skill_fx_kit_test.gd`: PASS (`assets=50 variants=240 layers=352`).
- `godot --headless -s tools/training_grounds_test.gd`: PASS (`152 casts`).

## Ảnh chụp & đánh giá (đã mở xem từng ảnh)
- Golem Đá Hộ Vệ: `.plans/sfx-shots/barbarian_martial_2_08/barbarian_martial_2_08.png` & `.plans/sfx-shots/barbarian_martial_2_08-side/barbarian_martial_2_08.png` — **ĐẠT** (golem đá khổng lồ vung đấm, rune vàng sáng, tách rõ khỏi nhân vật).
- Đại Bàng Linh Hồn: `.plans/sfx-shots/ranger_martial_1_08/ranger_martial_1_08.png` & `.plans/sfx-shots/ranger_martial_1_08-side/ranger_martial_1_08.png` — **ĐẠT** (thấy rõ dáng đại bàng sải cánh rộng, mỏ khoằm, đuôi xoè, bổ nhào + vệt sáng).
- Cóc Độc Khổng Lồ: `.plans/sfx-shots/ranger_martial_2_08/ranger_martial_2_08.png` & `.plans/sfx-shots/ranger_martial_2_08-side/ranger_martial_2_08.png` — **ĐẠT** (thấy rõ dáng cóc gập chân chữ Z, mắt lồi, mụn độc xanh-tím, túi họng, phóng lưỡi độc).
