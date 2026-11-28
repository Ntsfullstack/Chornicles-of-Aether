NHIỆM VỤ: làm HIỆU ỨNG PHÉP THUẬT CHI TIẾT cho kỹ năng trong prototype (res://prototype/, Godot 4.7.2 renderer Mobile, camera 3/4 từ trên cao). UI đã chuyển sang phong cách "gỗ + giấy da" (ui/theme/cozy_theme.gd) — hiệu ứng nên tươi, tròn trịa, hợp nhân vật chibi KayKit. Hiện tại res://prototype/vfx.gd chỉ có vệt chém hình cung đơn, tia lửa, bụi, vòng lên cấp — người dùng đánh giá "các kỹ năng cần có hiệu ứng phép thuật chi tiết hơn". Đọc trước: prototype/vfx.gd, prototype/prototype_player.gd (_cast, attack, dodge, action_fired), prototype/prototype_main.gd (_on_player_action, _on_damage_number), prototype/rpg/skill_db.gd, prototype/kaykit_character.gd (attach_weapon / BoneAttachment3D handslot.r), prototype/shaders/toon.gdshader. Có thể gọi MCP ai-memory.

Chủ đề màu: Lữ Khách = ánh sao teal (#6FE3FF) + vàng (#F3D58A); chiêu cuối thêm tím (#B07CFF). ƯU TIÊN dùng gói VFX Binbun (CC0, làm riêng cho Godot 4) đã có sẵn tại res://assets/BinbunVFX_Vol2/ (KHÔNG di chuyển thư mục này — các scene bên trong tham chiếu đường dẫn tuyệt đối):
  BattleFX/effects/{slash,swing,claw,charge,shield}/*.tscn · StylizedHitFX/effects/{hit,impact,big_impact}/*.tscn · ElementalMagicFX/effects/{area,cast,projectile}/*.tscn · DarkMagicFX/effects/{area,projectile,ball}/*.tscn · ElectricFX/effects/{zap,ball}/*.tscn · StatusFX/effects/status/*.tscn
  Mở từng scene xem cấu trúc/script điều khiển (thường có hàm play/emit), đổi màu theo chủ đề Lữ Khách. Phần nào gói không có thì tự dựng bằng code/shader (mesh sinh bằng code, particles, shader unshaded additive) như mô tả bên dưới. Kiểm tra trùng tên shader/class giữa các gói.

YÊU CẦU TỪNG KỸ NĂNG (thời điểm khớp animation; damage giữ nguyên logic hiện có, chỉ thêm hình ảnh/cảm giác):
1. Đòn đánh thường (combo 3 nhát):
   - Vệt kiếm bám theo mũi vũ khí thật (lấy vị trí BoneAttachment/handslot.r + điểm mũi kiếm mỗi frame, dựng ribbon mesh 10–14 đoạn mờ dần) thay cho cung tĩnh; nhát 1/2 màu vàng, nhát 3 (đâm) có sóng xung kích hình nón phía trước + tia sáng.
   - Trúng đòn: tia lửa (đã có) + vòng loé nhỏ tại điểm chạm + hit-stop 40–60ms (Engine.time_scale hoặc tạm dừng animation) + rung camera nhẹ (biên độ theo sát thương, chí mạng mạnh hơn).
2. Nhát Chém Sao Rơi (KN1, jump_slash):
   - Chuẩn bị: lưỡi kiếm phát sáng teal (emission/ánh sáng trên vũ khí) + hạt sáng hút vào kiếm 0.15s.
   - Một ngôi sao băng lao xiên từ trên trời xuống vị trí mục tiêu (đầu sáng + đuôi ribbon teal-trắng + hạt rơi), đến nơi đúng lúc nhát chém chạm đất.
   - Va chạm: vòng sóng xung kích teal lan trên mặt đất, vết nứt phát sáng trên đất (decal/mesh sinh bằng code, mờ dần 1.5s), bùng hạt hình sao, OmniLight3D teal loé 0.2s, rung camera.
3. Lốc Xoáy Lưỡi Dao (KN2, whirlwind, AoE):
   - Vòng rune phát sáng dưới chân (shader vòng tròn có ký tự hình học xoay) trong suốt thời gian xoay.
   - 3–4 lưỡi kiếm ma pháp bán trong suốt bay quanh người chơi theo quỹ đạo tròn, để lại vệt.
   - Gió xoáy: hạt bụi/lá/hạt sáng cuộn xoắn ốc đi lên; vòng lốc mờ (mesh hình ống/nón shader cuộn UV) quanh nhân vật.
   - Mỗi kẻ địch trúng đòn bị hất nhẹ + tia lửa.
4. Vũ Điệu Thiên Không (chiêu cuối, sky_dance, AoE):
   - Mở màn: màn hình tối nhẹ (vignette/ColorRect HUD alpha 0.35) + chậm thời gian 0.25s (time_scale ~0.35) + chữ tên chiêu bay ngang màn hình (Be Vietnam Pro, ruy băng).
   - Vòng ma pháp lớn trên mặt đất (shader nhiều vòng đồng tâm xoay ngược chiều, rune, ngôi sao 8 cánh) bán kính = tầm chiêu.
   - Nhiều thanh kiếm ánh sáng (6–10, mesh kiếm đơn giản phát sáng tím/vàng) rơi từ trên xuống cắm vào kẻ địch/quanh vùng theo nhịp, mỗi thanh có vệt + loé khi cắm.
   - Kết thúc: cột sáng dựng đứng giữa vòng + nổ sóng xung kích hai lớp (tím + vàng) + rung camera mạnh + bùng hạt.
5. Né (dodge) + nội tại Bước Chân Bóng Tối: để lại 3–4 bóng mờ (afterimage) của nhân vật màu teal/tím mờ dần dọc đường lướt (bản sao mesh dùng material unshaded alpha), thêm bụi. Né thành công qua đòn quái: vòng loé + chữ "NÉ!" (đã có).
6. Nội tại Mắt Ưng: khi chí mạng, dấu hiệu tâm ngắm/ánh mắt ưng loé trên mục tiêu + số chí mạng (đã có).
7. Kỹ năng sẵn sàng: nút kỹ năng loé khi hồi xong (đã có glow — bổ sung loé ngắn lúc chuyển sang sẵn sàng).

KIẾN TRÚC:
- Tách module: res://prototype/vfx/ (vd. weapon_trail.gd, skill_vfx.gd, magic_circle.gdshader, shockwave.gdshader, camera_shake.gd, afterimage.gd); giữ VFX.hit_sparks/dust/level_up/fireflies hiện có hoạt động (có thể chuyển vào module mới nhưng giữ API cũ).
- Rung camera & hit-stop: một controller duy nhất trong prototype_main (không chồng nhiều tween lên camera_rig); hit-stop không được làm kẹt time_scale (luôn khôi phục 1.0, kể cả khi mở menu pause).
- Tham số hoá trong một chỗ (màu, thời lượng, số hạt) để dễ chỉnh.

RÀNG BUỘC: không đổi logic gameplay/cân bằng/lưu game, giữ API PrototypePlayer/CharacterStats/SkillDB; giữ test hiện có chạy được (tools/prototype_smoke.gd, combat_balance_test.gd, facing_test.gd, character_menu_test.gd, shop_forge_save_test.gd, reward_click_test.gd). Hiệu năng mobile: tổng hạt đang hoạt động < 400, mọi node VFX tự giải phóng, không tạo ShaderMaterial mới mỗi frame (cache), không blur toàn màn hình. GDScript 4.7 có kiểu, tránh `:=` với Variant, giữ kiểu thụt lề từng file. Không sửa res://assets, res://scenes, và các file UI (ui/ornate, character_menu, shop_menu) trừ khi bắt buộc.

CÁCH LÀM (mạng hay ngắt): làm lần lượt mục 1→7; sau mỗi mục chạy `godot --headless --path . --import` (nếu có file mới) và `godot --headless --path . --script res://tools/prototype_smoke.gd`, sửa đến khi không còn SCRIPT ERROR/Parse Error, ghi 3–5 dòng vào .plans/skill-vfx-progress.md. Nếu file progress đã có nội dung thì làm tiếp phần dở.

KIỂM TRA: viết tools/skill_vfx_test.gd (chạy có cửa sổ, nhận thư mục ảnh qua `--`) đặt người chơi cạnh 3 bộ xương, lần lượt dùng từng kỹ năng và chụp 3 khung hình mỗi kỹ năng (đầu/giữa/cuối hiệu ứng), đặt SaveSystem.enabled = false. Nếu sandbox không cho chạy cửa sổ thì ghi chú, Claude sẽ tự chạy. Báo cáo cuối tiếng Việt ngắn: hiệu ứng đã làm cho từng kỹ năng, file, kết quả kiểm tra, việc còn lại.
