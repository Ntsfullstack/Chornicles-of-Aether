# Kết quả thay model triệu hồi cóc & đại bàng (Blender → glb)

## Đã làm
1. Viết `tools/blender/prep_summons.py` chuẩn hoá từ `assets/summons_src/` (không sửa file gốc) và xuất:
   - `assets/summons/toad.glb`: apply transform, gốc giữa chân chạm đất `y=0`, đầu hướng `-Z`, cao ~1.10 m, màu cóc độc, animation `Idle`, `Jump`, `Attack`, `Death`.
   - `assets/summons/eagle.glb`: apply transform + gom pose gốc `spine.003` vào bind pose để AABB ở tâm thân `(0,0,0)`, mỏ hướng `-Z`, sải cánh 3.0 m, animation `Fly`.
2. Chạy `godot --headless --import` thành công, kiểm tra cây node/AABB/animation trong Godot.
3. Cập nhật `prototype/vfx/skill_fx_kit.gd` (xoá toàn bộ code dựng cóc/đại bàng thủ công cũ, không đụng `_make_rock_instance`/`stone_golem` hay chỉ số):
   - `giant_toad` (`ranger_martial_2_08`): dùng `toad.glb` scale ~1.6, thân đục có viền độc nhẹ, tự quay đầu về quái, phát `Jump` khi di chuyển, `Attack` khi phun độc, `Idle` lúc đứng; giữ vũng độc, tia nọc phun từ miệng & hạt độc.
   - `spirit_eagle` (`ranger_martial_1_08`): dùng `eagle.glb` (sải ~3.4 m), lặp `Fly`, màu linh hồn xanh lục-trắng có viền `fx_ghost` rõ dáng chim, giữ quỹ đạo lượn + bổ nhào & 3 vệt sáng gắn theo cánh/đuôi.
   - `companion_hawk` (`ranger_wave14_active_3`): dùng `eagle.glb` thu nhỏ (sải ~1.7 m), màu nâu-vàng ấm, lặp `Fly` & bổ nhào.

## Kiểm tra
- `godot --headless -s tools/skill_fx_kit_test.gd`: **PASS** (`assets=50 variants=240 layers=352`).
- `godot --headless -s tools/training_grounds_test.gd`: **PASS** (`152 casts`).

## Ảnh kiểm tra & Đánh giá
- `ranger_martial_2_08` (Cóc Độc Khổng Lồ): **ĐẠT** — nhận ra ngay con cóc độc xanh mắt vàng, 4 chân chạm đất, đầu hướng quái & phun độc.
  - Mặc định: `.plans/sm-shots/ranger_martial_2_08/ranger_martial_2_08.png`
  - Góc ngang (`REVIEW_SIDE=1`): `.plans/sm-shots/ranger_martial_2_08_side/ranger_martial_2_08.png`
- `ranger_martial_1_08` (Đại Bàng Linh Hồn): **ĐẠT** — dáng đại bàng linh hồn xanh-trắng sải cánh rộng, bay lượn + vệt sáng rõ nét phía trên hình nộm.
  - Mặc định: `.plans/sm-shots/ranger_martial_1_08/ranger_martial_1_08.png`
  - Góc ngang (`REVIEW_SIDE=1`): `.plans/sm-shots/ranger_martial_1_08_side/ranger_martial_1_08.png`
- `ranger_wave14_active_3` (Diều Hâu Đồng Hành): **ĐẠT** — dáng chim săn mồi nhỏ hơn, màu nâu-vàng tách biệt hẳn đại bàng linh hồn, sà mổ rõ ràng.
  - Mặc định: `.plans/sm-shots/ranger_wave14_active_3/ranger_wave14_active_3.png`
  - Góc ngang (`REVIEW_SIDE=1`): `.plans/sm-shots/ranger_wave14_active_3_side/ranger_wave14_active_3.png`
