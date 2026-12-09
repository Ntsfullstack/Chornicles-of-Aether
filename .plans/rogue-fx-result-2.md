# Kết quả Đợt 2 — VFX Lữ Khách Bóng Lam

## 7 kỹ năng trọng tâm đã làm lại & đối chiếu ảnh (`/tmp/rogue-fx2`)
- `rogue_martial_2_02` **Màn Khói Đen** (`/tmp/rogue-fx2/rogue_martial_2_02.png`): Bỏ `evil_area`/`evil_ball`/vòng tối; thay bằng `spirit:smoke` dùng `kenney_smoke` (`black_smoke` + `white_puff`) cuộn dày thấp màu đen-xám lan quanh người chơi, che khuất rõ từ khung 2–6.
- `rogue_martial_2_13` **Nhật Thực Đen** (`/tmp/rogue-fx2/rogue_martial_2_13.png`): Bỏ `evil_area`, giữ làm chiêu DUY NHẤT dùng đĩa tối + `binbun:evil_ball` (quả cầu đen che mặt trời) kèm quầng sáng/tia tím.
- `rogue_martial_3_02` **Sương Độc** (`/tmp/rogue-fx2/rogue_martial_3_02.png`): Bỏ `evil_area`/`vortex`/`zone_poison`; thay bằng `spirit:mist` sương xanh lục mỏng sát đất trôi lững lờ lan rộng + hạt bào tử lấp lánh lơ lửng, không bùng nổ.
- `rogue_martial_3_07` **Kích Nổ Nọc** (`/tmp/rogue-fx2/rogue_martial_3_07.png`): Bỏ `evil_area`/`explosion_air`/đĩa vòng; thay bằng `spirit:venom_burst` + `binbun:explosion_ground` xanh độc: giọt nọc văng theo cung parabol, bong bóng phồng vỡ, vũng độc loang không đều trên đất.
- `rogue_martial_3_05` **Dây Leo Độc** (`/tmp/rogue-fx2/rogue_martial_3_05.png`): Bỏ `earth_spikes`/`trap_jaws`/`zone_poison`; thêm `spirit:vine` phóng dây leo xoắn có gai tím & lá xanh theo đường cong từ tay độ cao ngực tới địch phía trước rồi quấn quanh thân mục tiêu (kèm `binbun:claw`).
- `rogue_martial_3_08` **Cáo Nọc Độc** (`/tmp/rogue-fx2/rogue_martial_3_08.png`): Sửa hướng ngược (`model_flip` + `pounce_from_caster` + `binbun:mproj_basic_4`); khung 1–2 cáo xuất hiện trước mặt người chơi, đầu hướng thẳng về trước (−Z) phóng tới địch rồi mới chạy vòng quanh theo đúng chiều đầu tiến.
- `rogue_martial_3_13` **Đoá Hoa Dịch Bệnh** (`/tmp/rogue-fx2/rogue_martial_3_13.png`): 2 nhịp với `spirit:flower` — (1) 0–0.7 s bông hoa 3D cánh tím/xanh độc mọc từ đất và xoè nở theo `delay`, hoàn toàn không khói che; (2) ~0.7 s hoa nổ (`binbun:big_impact2`), cánh hoa 3D văng tung toé + phấn độc + khói tím-xanh vừa phải.

## Loại trùng lớp Binbun chính (≤ 1 skill/hiệu ứng)
- Thay `evil_area`/`evil_ball` trên 7 skill còn lại (đã xem ảnh `/tmp/rogue-fx2`): `2_04`→`wide_flash_6`, `2_05`→`charge`, `2_07`→`swing`, `2_08`→`fire_cast`, `2_10`→`slash`+`big_flash_3`, `2_11`→`impact`, `3_10`→`big_flash_6`.
- Đã thêm các lớp mới thuần hình ảnh vào `prototype/vfx/skill_fx_kit.gd`: `spirit:smoke`, `spirit:mist`, `spirit:venom_burst`, `spirit:vine`, `spirit:flower`, và chế độ `pounce_from_caster`/`model_flip`.

## Kiểm tra bắt buộc
- Trùng Binbun chính (python): `[]` (0 hiệu ứng > 1); `check_skill_fx.py`: `Validation: OK` (0 trùng công thức, 0 trùng nhóm non-binbun).
- `tools/skill_fx_kit_test.gd`: đạt (`assets=50 variants=205 layers=314`, 0 lỗi).
- `tools/_audit_class_skills.gd -- rogue`: đạt 36/36 skill có `dmg > 0`.
- `tools/training_grounds_test.gd`: `TRAINING GROUNDS TEST PASSED (152 casts)`.
- Đối chiếu hình dạng: Màn Khói Đen, Sương Độc, Kích Nổ Nọc, Đoá Hoa Dịch Bệnh khác hẳn hình dạng so với Nhật Thực Đen.
