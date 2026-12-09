# Kết quả phân biệt VFX kỹ năng lớp (33 công thức đã sửa, 0 trùng lặp)
Kiểm tra: `.plans/check_skill_fx.py` (0 recipe dùng chung, 0 nhóm trùng trên 165 chiêu chủ động/biến thể), 5/5 test Godot headless PASS (`skill_fx_kit`, `martial_all`, `martial_cast`, `class_runtime_skill`, `martial_arts`).
Lưu ý tách `chain_grapple`: dùng lại id chưa dùng `tide_vortex` cho `rogue_wave14_active_2` (đã có `assets/icons/skills/tide_vortex.png`, giữ nguyên `assets/*` và pass `skill_fx_kit_test`).

- `knight_wave14_active_3` Lực Kéo Aether (`chain_grapple`): `chain_hook` đứng yên → `chain_hook` bay thẳng bạc-lam + `mproj_javelin_1` + `hit` tại đích (đúng đạn kéo Aether hệ kim).
- `rogue_wave14_active_2` Xích Thuỷ Triều (`tide_vortex` ← tách từ `chain_grapple`): `chain_hook` dùng chung → `vortex` + 3 `chain_hook` quất 360° + `mproj_wave_2` xanh nước (tách riêng, đúng quất vòng thuỷ triều).
- `ranger_martial_2_07` Loạt Nỏ Liên Hoàn: 4 `arrow_spectral` → `aura_shadow` + 6 `arrow_spectral` quạt hẹp tím-độc + `muzzle_flash_5` (đậm chất xả loạt nỏ tối).
- `ranger_martial_3_01` Mũi Tên Ánh Sáng: `arrow_spectral` xanh lơ → `arrow_spectral` vàng quang + `shockwave_ring` & `short_flash_2` tại đích (đúng hệ sáng nảy mục tiêu).
- `ranger_martial_2_01` Mũi Nỏ Độc: `arrow_spectral` + `evil_projectile` → thêm `mark_glyph` tím tại đích (hiện ấn giảm giáp + độc).
- `rogue_wave14_active_6` Trăng Rơi (`spear_sweep_moon`): `slash_whirl` → `slash_crescent` bổ dọc + `downward_smash` + `mproj_wave_4` + `big_impact` (đúng nhát trăng lưỡi liềm giáng xuống hệ nước).
- `knight_wave14_active_1` Lao Khiên (`weapon_switch_strike`): `slash_whirl` → `dash_streak` + `parry_glyph` + `binbun:shield` + `wide_flash_1` (đúng cú húc khiên thép).
- `mage_wave14_active_1` Nhịp Phép Thuật (`fire_phoenix_bolt`): 1 `orb_energy` → 3 `orb_energy` bay nối nhịp + `shockwave_ring` & `explosion_air` tại đích (đúng 3 nhịp cầu lửa nổ cuối).
- `mage_martial_3_01` Đạn Sao: 3 `orb_energy` tím → `orb_energy` + `crystal_shard` xoắn (`spin`) vàng ánh sao + `mproj_basic_3` (tách khỏi cầu lửa, đúng hệ sáng).
- `knight_martial_2_07` Trăm Mũi Giáo: 4 `thrust_streak` → `thrust_streak` + `spirit_sword` phóng liên hoàn (dày đặc trăm mũi thương hơn `knight_martial_2_01`).
- `rogue_martial_2_01` Nhát Đâm Bóng Tối: 2 `thrust_streak` → `aura_shadow` + 2 `slash_cross` tím chéo (đúng đâm lén sát thủ thay vì thương hiệp sĩ).
- `mage_wave14_active_2` Giáo Băng (`frost_shard_volley`): 3 `crystal_shard` → 3 `crystal_shard` xuyên hàng + `ice_spikes` & `shatter` tại đích (khác `mage_martial_2_01` đơn lẻ).
- `rogue_martial_3_01` Phi Tiêu Rắn Lục: 3 `crystal_shard` (mảnh băng) → 3 `spirit_sword` xanh lục + `zone_poison` nhỏ tại đích + `evil_projectile` (đúng phi tiêu độc, bỏ pha lê băng).
- `barbarian_wave14_active_2` Ném Tảng Đá (`earth_fissure`): 2 `earth_plates` mặt đất → `meteor_rock` bay xoáy (`travel`, `spin`) + `explosion_ground` & `shatter` tại đích (đúng đạn ném tảng đá).
- `barbarian_wave14_active_4` Địa Chấn Dây Chuyền (`axe_earth_split`): 1 `earth_plates` → `slash_wave` bổ rìu dọc + 2 `earth_plates` nối chuỗi + `explosion_ground` (đúng bổ rìu gây địa chấn dây chuyền).
- `rogue_wave14_active_1` Chém Chớp Nhoáng (`storm_step`): chỉ `dash_streak` → `dash_streak` + `slash_crescent` nước lạnh + `zap` (đúng lướt chớp để lại vết chém nước).
- `barbarian_wave14_active_3` Đà Máu (`fire_ember_dash`): `dash_streak` cam → `dash_streak` đỏ máu + `burst_rays` cuồng nộ + `binbun:fire` (mượn ý `berserk_blood_rage`, đúng đà máu).
- `knight_martial_2_12` Giáo Lao Vút · Đường Chữ V: 2 `dash_streak` → thêm `spirit_sword` phóng theo nhánh chữ V (khác các chiêu lướt khác).
- `rogue_martial_1_12` Mũi Gió Xuyên · Tàn Ảnh: 2 `dash_streak` → thêm `slash_cross` gió lục (thể hiện chém hai lần cùng tàn ảnh).
- `rogue_martial_2_12` Bước Ma · Ba Lần Chớp: 3 `dash_streak` → thêm `claw_triple` tím (thể hiện chém ba lần xuyên địch).
- `ranger_wave14_active_2` Bẫy Độc (`poison_mist`): chỉ `zone_poison` → `trap_rune` + `zone_poison` + `explosion_ground` (mượn `ranger_rune_mine`, phân biệt bẫy với `Sương Độc`).
- `knight_wave14_active_5` Móc Đất (`shield_bash_quake`): `parry_glyph` + `shockwave_ring` → `trap_rune` + `earth_spikes` + `chain_hook` nâu đất (đúng dậm đất móc đá ghim chân).
- `ranger_martial_2_04` Lăn Né: `dash_streak` + `aura_shadow` → thêm 2 `arrow_spectral` bắn khi lăn + `muzzle_flash_5` (đúng mô tả lăn + 2 mũi nỏ, khác `Bước Ma`).
- `mage_martial_3_05` Hố Trọng Lực: `vortex` tím + `shockwave_ring` → `vortex` + `rune_circle` + `burst_rays` vàng sáng (đúng hệ sáng, khác `Giếng Trọng Lực`).
- `mage_wave14_active_4` Giếng Trọng Lực (`gravity_well`): `vortex` + `shockwave_ring` → thêm `zone_shadow` + `evil_ball` (mượn `dark_curse_field`, đậm vùng giếng tối).
- `rogue_martial_3_07` Kích Nổ Nọc: `burst_rays` + `shockwave_ring` → `burst_rays` + `zone_poison` + `explosion_air` + `evil_area` (đúng kích nổ tầng độc, khác `Tiếng Gầm Dã Thú`).
- `rogue_martial_1_04` Mũi Gió Xuyên: `dash_streak` + `thrust_streak` → thêm `aura_wind` xanh gió (phân biệt rõ với `Giáo Lao Vút` hệ kim).
- `ranger_wave14_active_5` Cột Gai (`wood_thorn_burst`): `earth_spikes` → thêm `trap_rune` gieo hạt + `earth_spikes` xanh gai (phân biệt bẫy gai với `Rừng Cột Đá`).
- `ranger_martial_1_12` Nhảy Lùi Bắn · Bóng Cung Thủ: `dash_streak` + `arrow_spectral` → thêm `aura_wind` + quạt 3 mũi tên (mượn `bow_scatter_fan`, khác bản gốc `_1_04`).
- `mage_martial_3_11` Đạn Sao · Bảy Ngôi: `orb_energy` + `burst_rays` → thêm `rune_circle` chòm sao vàng (tách khỏi `Cầu Lửa · Tách Ba`).
- `mage_martial_2_12` Tượng Băng · Ba Bản Sao: `ice_spikes` + `dash_streak` → thêm `zone_frost` + `shatter` (hiện vệt băng đóng băng, khác bản gốc `_2_04`).
- `barbarian_martial_3_12` Bước Sói · Sói Ảo: `spirit:wolf` + `dash_streak` → thêm `claw_triple` + `binbun:claw` (hiện đòn cắn của sói ảo, khác bản gốc `_3_04`).
- `knight_martial_2_08` Giáo Ném Hồi Quy: `spirit_sword` → thêm `chain_beam_link` dây ánh sáng hồi quy (mượn `aether_prism_beam`, khác `Quạt Phi Kiếm`).
