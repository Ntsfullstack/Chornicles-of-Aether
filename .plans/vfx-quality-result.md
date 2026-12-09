# Kết quả nâng chất lượng VFX

## 1. Nền tảng shader, texture & vòng đời 3 pha
- Thêm 8 texture 256×256 liền mạch trong `assets/skill_fx/textures/` (`noise_fbm`, `noise_streaks`, `noise_voronoi`, `slash_arc_mask`, `shockwave_ring`, `rune_arcane`, `soft_glow`, `flame_wisp`) kết hợp texture đọc-chỉ từ `assets/vfx/kenney_particles/`.
- Nâng cấp 4 shader nền (`fx_energy`, `fx_rune`, `fx_crystal`, `fx_ghost`) và thêm 3 shader mới (`fx_slash`, `fx_particle`, `fx_particle_alpha`): cuộn UV động, méo UV theo noise, dissolve vỡ vụn theo `progress`, gradient lõi trắng sáng → màu `tint` → viền đậm, mềm mép trụ (`cyl_soft`) và fresnel.
- Nâng `SkillFxNode` (`assets/skill_fx/skill_fx_node.gd`): giữ nguyên API/uniform `tint` & `progress`, thêm pha bùng mở overshoot nhẹ, tự dừng phát hạt khi bắt đầu tan, thêm `refresh_geoms()` cho lớp `spirit:*`.

## 2. Thay đổi theo từng nhóm asset (50 scene sinh lại từ `tools/gen_skill_fx.gd`)
- **Vệt chém (`slash_*`, `claw_triple`, `thrust_streak`, `dash_streak`, `downward_smash`)**: dùng `fx_slash` với `slash_arc_mask`/`slash_03`/`trace_01`, nhọn hai đầu, quét & tan theo noise, cân bằng cường độ (hết cháy trắng ở `slash_whirl`) + hạt tia lửa/bụi `CPUParticles3D`.
- **Vòng/sóng (`shockwave_ring`, `rune_circle*`, `buff_rise`)**: thay hình xuyến/vành phẳng bằng quad mặt đất có texture `shockwave_ring`/`rune_arcane` + méo UV cuộn + hạt bung toả.
- **Cột/trụ & lốc (`sky_pillar`, `tornado`, `vortex`, `lightning_strike_ground`, `chain_beam_link`)**: nhiều lớp trụ trong suốt dùng `cyl_soft` xoá cạnh ống cứng + noise cuộn xoắn ngược chiều + tia sét texture Kenney + hạt cuốn.
- **Đạn (`orb_energy`, `crystal_shard`, `meteor_rock`, `arrow_*`, `spirit_sword`, `sword_ring`, `burst_rays`)**: lõi sáng + quầng `billboard_quad` (`soft_glow`/`flare_01`/`star_08`) + đuôi hạt `local_coords=false` theo hướng bay.
- **Khối cứng (`earth_spikes`, `ice_spikes`, `earth_plates`, `totem_ward`, `summon_golem_core`, `trap_*`, `chain_hook`)**: thêm mảnh đá/băng biến thể kích thước & góc xoay, vân nứt voronoi phát sáng + cắt mọc/vỡ theo noise + hạt bụi/tuyết.
- **Zone & Aura (`zone_*`, `aura_*`, `shield_dome`, `barrier_wall`, `parry_glyph`, `heal_bloom`, `mark_glyph`)**: nền trận pháp/xoáy méo UV, bỏ vách trụ cứng bằng màn sương `cyl_soft` + hạt nguyên tố bay lên.

## 3. Lớp `spirit:*` dựng bằng code (`prototype/vfx/skill_fx_kit.gd`)
- Dùng bộ `ShaderMaterial` chia sẻ (`_get_shared_mat` + instance uniform `tint`/`progress`, không nhân bản material), nâng `_make_fx_mat` với vân noise triplanar & rim lighting, thêm UV cho `_build_ring_mesh`, `_build_kite_shield_mesh`, `_build_crescent_mesh`, dựng lại `_build_flame_tongue_mesh` dạng chữ thập uốn cong có UV.
- Nâng chuyên sâu các lớp hay dùng: `spirit:holy_pillar` (bỏ ống trụ + BoxMesh, dùng cột ánh sáng nhiều lớp `cyl_soft` + `rune_arcane` + hạt), `spirit:shield_emblem` (khiên năng lượng caustic + sóng chấn méo UV + tia lửa), `spirit:comet_fall` (thiên thạch đá nứt + đuôi plasma `cyl_soft` + quầng billboard + sóng nổ), `spirit:fire_wall` (ngọn lửa `flame_wisp` cuộn động + hạt lửa), `spirit:ice_crystal` (mặt băng nứt/sương lạnh hạt mềm, bão tuyết `fx_slash` + 1 hệ 36 hạt thay 42 draw calls).

## 4. Kiểm tra & ngân sách mobile
- `godot --headless -s tools/skill_fx_kit_test.gd`: **PASS** (`assets=50 variants=224 layers=338 alive_after=195`, 0 lỗi).
- `godot --headless -s tools/training_grounds_test.gd`: **PASS** (`TRAINING GROUNDS TEST PASSED (152 casts)`).
- Hiệu năng (`mage_martial_1_13,mage_martial_2_10`): hoàn tất mượt trong 23s (không in FPS từ tool), 50 scene đạt ngân sách: ≤ 1 `CPUParticles3D`/asset, tối đa 26 hạt (≤ 36 ở `spirit:*`), 0 đèn động mới, texture 256×256.

## 5. Đường dẫn ảnh trước / sau / hiệu năng
- **Trước**: `/tmp/vfxq-before/{rogue_martial_1_05,rogue_martial_2_10,rogue_wave14_active_6,knight_martial_1_11,knight_martial_3_10,shield_bash,mage_martial_1_05,mage_martial_2_02,mage_wave14_active_6}.png`
- **Sau**: `/tmp/vfxq-after/{rogue_martial_1_05,rogue_martial_2_10,rogue_wave14_active_6,knight_martial_1_11,knight_martial_3_10,shield_bash,mage_martial_1_05,mage_martial_2_02,mage_wave14_active_6}.png`
- **Hiệu năng**: `/tmp/vfxq-perf/{mage_martial_1_13,mage_martial_2_10}.png`
