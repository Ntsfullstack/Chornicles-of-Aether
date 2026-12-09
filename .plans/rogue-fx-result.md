# Kết quả làm lại VFX — Lữ Khách Bóng Lam (Rogue)

Đã bổ sung lớp `spirit:ghost` (bản sao ảo ảnh có bóng đổ mờ + viền fresnel, hỗ trợ `at:"caster"`, `follow`, tự hủy sạch) cùng `orbit_radius`/`dart_delay`/`roll`/`scale_xyz` trong `prototype/vfx/skill_fx_kit.gd`; chỉnh `anim` phù hợp trong `data/skills/martial_arts/rogue.json` (5 nút) và làm lại 33 công thức kỹ năng chủ động trong `data/skills/fx_variants.json` (giữ nguyên mọi chỉ số, cơ chế và mã recipe riêng biệt).

## 12 kỹ năng ưu tiên theo phản hồi người chơi
- `rogue_wave14_active_6` (**Trăng Rơi**): trước chỉ có vết chém xanh nhạt nhỏ → nay bật nhảy bóng nước, bổ lưỡi liềm dọc khổng lồ kèm cột nước và 2 vòng sóng chấn lam (`/tmp/rogue-fx/rogue_wave14_active_6.png`).
- `rogue_martial_2_08` (**Ảo Ảnh Song Sinh**): trước gần như tàng hình, không có ảo ảnh → nay hiện 2 bản sao sát thủ tím đậm đứng hai bên bám theo người chơi suốt thời gian duy trì, có vòng bóng tối và nhát chém bắt chước (`/tmp/rogue-fx/rogue_martial_2_08.png`).
- `rogue_wave14_active_4` (**Loạt Dao Bóng**): trước chỉ là vòng tròn trắng + cột sáng → nay 6+4 dao bóng xanh lam xoay quanh người chơi rồi lần lượt lao thẳng vào từng hình nộm kèm tia nổ nước (`/tmp/rogue-fx/rogue_wave14_active_4.png`).
- `rogue_wave14_active_5` (**Lướt Ảo Ảnh**): trước trùng dạng cột sáng với Loạt Dao Bóng, không có tàn ảnh → nay để lại chuỗi 4 tàn ảnh xanh lam uốn chữ S cùng vệt lướt và sương nước lạnh (`/tmp/rogue-fx/rogue_wave14_active_5.png`).
- `rogue_martial_2_07` (**Vũ Điệu Ám Sát**): trước hiệu ứng quá nhỏ → nay 5 nhát chém tím-đen lớn đa hướng kèm 2 bóng chớp hai bên và đòn xoáy kết thúc (`/tmp/rogue-fx/rogue_martial_2_07.png`).
- `rogue_martial_2_11` (**Nhát Đâm Bóng Tối · Nanh Độc**): trước mờ nhạt, loá trắng → nay song mũi đâm tím + xanh độc, chém chữ X nanh độc và vũng độc sủi bọt (`/tmp/rogue-fx/rogue_martial_2_11.png`).
- `rogue_martial_2_10` (**Nghìn Lưỡi Bóng Đêm**): trước đơn điệu → nay vực tối 7 m với 3 bóng chớp, 7 đường cắt chéo tím đậm và sóng xoáy kết liễu (`/tmp/rogue-fx/rogue_martial_2_10.png`).
- `rogue_martial_2_01` (**Nhát Đâm Bóng Tối**): trước lệch hướng/khó nhìn → nay 2 mũi đâm bóng tối tím đậm to rõ lao thẳng về trước (−Z) xuyên mục tiêu (`/tmp/rogue-fx/rogue_martial_2_01.png`).
- `rogue_martial_1_05` (**Lốc Lưỡi Kiếm**): trước cơn lốc mờ, khó nhận → nay phễu lốc gió bạc cao rõ với 3 tầng vòng chém ngược chiều và 4 kiếm xoay quanh tâm (`/tmp/rogue-fx/rogue_martial_1_05.png`).
- `rogue_martial_1_08` (**Quạt Phi Kiếm**): trước dùng anim cast và kiếm bay sát đất → đổi `anim:"attack"`, thêm nhát vung quạt và 5 phi kiếm bạc-lam lớn xoè hình quạt ngang ngực (`/tmp/rogue-fx/rogue_martial_1_08.png`).
- `rogue_martial_1_12` (**Mũi Gió Xuyên · Tàn Ảnh**): trước đơn điệu, vệt lướt ngược sau → đổi `anim:"dash"`, sửa vệt gió hướng −Z, kèm 2 tàn ảnh gió bạc và 2 nhát chém chữ X nối tiếp (`/tmp/rogue-fx/rogue_martial_1_12.png`).
- `rogue_martial_1_07` (**Chuỗi Chém Gió Bạc**): trước loá trắng đơn giản → nay 4 nhát chém chéo gió bạc tăng tiến rõ nét kèm vòng sóng chí mạng ở nhát cuối (`/tmp/rogue-fx/rogue_martial_1_07.png`).

## 21 kỹ năng chủ động còn lại đã rà soát & nâng cấp
- `rogue_martial_1_04` (**Mũi Gió Xuyên**): vệt lướt ngược sau → vệt gió hướng −Z + song mũi đâm gió bạc rõ nét (`/tmp/rogue-fx/rogue_martial_1_04.png`).
- `rogue_martial_1_11` (**Bổ Nhào · Gió Xé**): đập đơn giản → bóng lao bổ nhào + vòng lốc gió cắt 4 m (`/tmp/rogue-fx/rogue_martial_1_11.png`).
- `rogue_martial_1_13` (**Bão Kiếm Bạc**): cột sáng kiểu pháp sư → 2 tầng vòng kiếm ngược chiều, 4 đợt xoáy bạc 8 m và 6 kiếm bung toả (`/tmp/rogue-fx/rogue_martial_1_13.png`).
- `rogue_martial_2_02` (**Màn Khói Đen**): 2 lớp mỏng → vùng khói đen-tím dày có xoáy tối và làn bóng đậm (`/tmp/rogue-fx/rogue_martial_2_02.png`).
- `rogue_martial_2_04` (**Bước Ma**): vệt lướt ngược, không bóng → để lại bóng tím tại chỗ xuất phát, vệt lướt −Z và nhát chém sau lưng (`/tmp/rogue-fx/rogue_martial_2_04.png`).
- `rogue_martial_2_05` (**Xích Bóng Đêm**): chỉ 1 xích → 3 sợi xích tím xoè quạt trói kéo kèm xoáy hút tối (`/tmp/rogue-fx/rogue_martial_2_05.png`).
- `rogue_martial_2_12` (**Bước Ma · Ba Lần Chớp**): vệt lướt xoay loạn, anim attack → đổi `anim:"dash"`, 3 bóng chớp zích-zắc tím kèm 3 vết chém (`/tmp/rogue-fx/rogue_martial_2_12.png`).
- `rogue_martial_2_13` (**Nhật Thực Đen**): đơn giản → quả cầu nhật thực đen-tím lơ lửng trên cao có quầng ấn và vùng tối ~8 m (`/tmp/rogue-fx/rogue_martial_2_13.png`).
- `rogue_martial_3_01` (**Phi Tiêu Rắn Lục**): anim cast, tiêu bay sát đất → đổi `anim:"attack"`, vung tay ném 3 phi tiêu xanh độc ngang ngực + vũng độc (`/tmp/rogue-fx/rogue_martial_3_01.png`).
- `rogue_martial_3_02` (**Sương Độc**): 2 lớp đơn giản → sương độc xanh đậm xoáy cuộn nhiều tầng (`/tmp/rogue-fx/rogue_martial_3_02.png`).
- `rogue_martial_3_04` (**Bước Trườn Rắn**): vệt ngược, 1 vũng nhỏ → vệt trườn −Z, tàn ảnh độc và 3 vũng độc nối tiếp (`/tmp/rogue-fx/rogue_martial_3_04.png`).
- `rogue_martial_3_05` (**Dây Leo Độc**): đặt lệch → gai độc, hàm bẫy và vết cào xanh bung ngay dưới mục tiêu (`/tmp/rogue-fx/rogue_martial_3_05.png`).
- `rogue_martial_3_07` (**Kích Nổ Nọc**): nổ nhẹ → sóng chấn xanh lục + đám mây độc bung mạnh rõ nét (`/tmp/rogue-fx/rogue_martial_3_07.png`).
- `rogue_martial_3_08` (**Cáo Nọc Độc**): cáo chạy thẳng ra ngoài sàn đấu → cáo linh hồn độc chạy vòng quanh địch suốt 8 giây kèm đốm độc và vết cắn (`/tmp/rogue-fx/rogue_martial_3_08.png`).
- `rogue_martial_3_10` (**Mưa Axit**): 1 đợt mưa ngắn → 3 đợt mưa axit nối tiếp cùng hồ độc và sóng chấn ~8 m (`/tmp/rogue-fx/rogue_martial_3_10.png`).
- `rogue_martial_3_11` (**Phi Tiêu Rắn Lục · Tự Dẫn**): mảnh bay sát đất → 3 mảnh độc ngang ngực kèm tia xích độc nảy sang hai bên (`/tmp/rogue-fx/rogue_martial_3_11.png`).
- `rogue_martial_3_12` (**Bước Trườn Rắn · Ổ Rắn**): 3 mảnh sát đất → ổ độc trung tâm bắn 6 nanh độc toả tròn 360° (`/tmp/rogue-fx/rogue_martial_3_12.png`).
- `rogue_martial_3_13` (**Đoá Hoa Dịch Bệnh**): nổ nấm quá lớn → đoá hoa độc 2 tầng nở bung mây bào tử xanh gọn trong vòng ~8 m (`/tmp/rogue-fx/rogue_martial_3_13.png`).
- `rogue_wave14_active_1` (**Chém Chớp Nhoáng**): vệt lướt ngược → vệt lướt xanh lam hướng −Z, tàn ảnh băng chớp và nhát chém nước (`/tmp/rogue-fx/rogue_wave14_active_1.png`).
- `rogue_wave14_active_2` (**Xích Thuỷ Triều**): xoáy mảnh → xoáy thuỷ triều xanh đậm, 3 xích nước quất vòng và sóng chấn lam (`/tmp/rogue-fx/rogue_wave14_active_2.png`).
- `rogue_wave14_active_3` (**Dây Bẫy**): sai màu xanh lá cây → làm lại hoàn toàn thành bẫy dây nước xanh lam + phù văn và vũng sương lạnh (`/tmp/rogue-fx/rogue_wave14_active_3.png`).

## Kiểm thử
- `skill_fx_kit_test.gd`: đạt (205 biến thể, 0 lỗi, 0 recipe trùng giữa các kỹ năng).
- `_audit_class_skills.gd -- rogue`: đạt (36/36 kỹ năng `dmg > 0`, 0 `SCRIPT ERROR`).
- `training_grounds_test.gd`: `TRAINING GROUNDS TEST PASSED`.
