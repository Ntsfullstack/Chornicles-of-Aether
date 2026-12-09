# Nâng chất lượng VFX: bỏ cảm giác "hình khối dựng bằng code"

## Vấn đề (góp ý người chơi)
Hiệu ứng skill trông như các hình khối hình học (trụ, vòng, đĩa, nón tô màu phẳng) chứ không giống VFX game thật.
Đo thực tế trong `data/skills/fx_variants.json`: 810 lớp, trong đó 476 lớp dùng thư viện tự dựng `assets/skill_fx/scenes/*.tscn` (sinh bởi `tools/gen_skill_fx.gd`, mesh cơ bản + 4 shader `assets/skill_fx/shaders/`) và 151 lớp `spirit:*` dựng bằng code trong `prototype/vfx/skill_fx_kit.gd`. Chỉ 183 lớp là hiệu ứng vẽ sẵn của Binbun.
=> Sửa TẬN GỐC thư viện nền thì cả 224 recipe đều đẹp lên, KHÔNG sửa từng skill.

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi gameplay (sát thương, tầm, cơ chế, `prototype/prototype_player.gd`, các file `data/skills/martial_arts/*.json`, `skill_db.gd`).
- GIỮ NGUYÊN id của 50 asset và tên lớp `spirit:*`, giữ API của `SkillFxNode` (grow/hold/fade/spin/rise/travel/billboard, `dismiss()`, `lifetime = 0` = tồn tại tới khi dismiss) và các instance uniform `tint`/`progress` — recipe hiện có phải chạy y nguyên.
- Không xoá/ghi đè asset gốc trong `assets/BinbunVFX*`, `assets/vfx/kenney_*`. Texture mới tự sinh thì đặt trong `assets/skill_fx/textures/`.
- Game chạy trên iPhone, renderer `mobile`. Ngân sách: mỗi asset ≤ 1 hệ hạt ≤ 64 hạt (GPUParticles3D hoặc CPUParticles3D), không dùng ánh sáng động mới, không nhân bản material theo từng hiệu ứng (dùng instance uniform), texture ≤ 256 px.

## Được phép sửa
- `tools/gen_skill_fx.gd` rồi chạy lại để sinh lại `assets/skill_fx/scenes/*.tscn`.
- `assets/skill_fx/shaders/*.gdshader` (nâng cấp) + thêm shader mới.
- `assets/skill_fx/skill_fx_node.gd` (thêm tính năng, không phá API).
- `prototype/vfx/skill_fx_kit.gd`: các hàm dựng `spirit:*` (nâng chất lượng hình ảnh, không đổi tên/tham số).
- Thêm texture vào `assets/skill_fx/textures/` (sinh bằng NoiseTexture2D/GradientTexture lưu ra .png/.tres, hoặc chép-chỉnh từ `assets/vfx/kenney_particles` — 161 texture: circle dirt fire flame flare light magic muzzle scorch scratch slash smoke spark star symbol trace twirl window — hiện gần như chưa dùng).

## Kỹ thuật bắt buộc áp dụng
1. **Shader có texture thay cho màu phẳng**: mọi shader nền phải nhân với texture (noise/khói/vệt chém) và có:
   - UV cuộn theo thời gian (scrolling) để bề mặt "chảy" chứ không đứng yên.
   - Dissolve/erosion theo `progress`: lúc tan biến thì vỡ vụn theo noise, không mờ đều.
   - Mép mềm (soft edge) và fresnel/rim cho khối 3D; KHÔNG để lộ cạnh mesh sắc.
   - Gradient màu lõi trắng-sáng → viền màu nguyên tố (`tint`) thay vì một màu.
2. **Vệt chém (slash_*/thrust/dash/claw)**: dải mesh cong mỏng dùng texture vệt chém Kenney (`slash_*`, `trace_*`), alpha nhọn hai đầu, cuộn UV dọc dải, thêm hạt tia lửa (spark) văng ra theo hướng chém.
3. **Vòng/sóng (shockwave_ring, rune_circle, zone_*)**: dùng quad nằm trên đất với texture + shader méo (distortion) thay cho hình xuyến; zone có khói/hạt bay lên mỏng.
4. **Cột/trụ (sky_pillar, tornado, vortex)**: nhiều lớp mặt trụ trong suốt có noise cuộn xoắn, mép trên/dưới mờ dần, kèm hạt; không còn trông như ống trụ đặc.
5. **Đạn (orb_energy, crystal_shard, meteor_rock, arrow_*)**: lõi sáng + quầng billboard + đuôi hạt (trail) theo hướng bay.
6. **Khối cứng (earth_spikes, ice_spikes, crystal, totem)**: giữ mesh nhưng thêm chi tiết: biến thể kích thước/xoay ngẫu nhiên, vân noise, bụi/mảnh vụn khi trồi lên và khi vỡ.
7. **Mọi asset có 3 pha**: bùng mở (anticipation nhanh, scale overshoot), duy trì, tan (dissolve + hạt rơi). Không bật/tắt đột ngột.

## Thứ tự làm
1. Chụp "trước": `perl -e 'alarm 900; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/vfxq-before rogue rogue_martial_1_05,rogue_martial_2_10,rogue_wave14_active_6` và tương tự cho `knight knight_martial_1_11,knight_martial_3_10,shield_bash`, `mage mage_martial_1_05,mage_martial_2_02,mage_wave14_active_6`.
2. Nâng shader + texture, rồi từng nhóm asset (vệt chém → vòng/sóng → cột → đạn → khối → zone/aura), sinh lại scene.
3. Nâng các lớp `spirit:*` dựng bằng code có dùng mesh phẳng.
4. Chụp "sau" cùng bộ skill vào `/tmp/vfxq-after`, đặt cạnh nhau so sánh. Nếu chỗ nào vẫn thấy rõ hình khối mép sắc/màu phẳng → làm tiếp.

## Kiểm tra (bắt buộc)
- `godot --headless -s tools/skill_fx_kit_test.gd` (0 lỗi, `alive_after` không tăng bất thường).
- `godot --headless -s tools/training_grounds_test.gd`
- Hiệu năng: `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/vfxq-perf mage mage_martial_1_13,mage_martial_2_10` và ghi FPS nếu công cụ in ra; không được tạo hiệu ứng nặng hơn rõ rệt.

Ghi kết quả (tiếng Việt, ≤ 40 dòng) vào `.plans/vfx-quality-result.md`: đã đổi gì cho từng nhóm, đường dẫn ảnh trước/sau.
