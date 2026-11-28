# Bổ sung phần C (chạy sau khi xong codex-task-20261128.md)

Kho VFX hiện có: 20 hiệu ứng Binbun bản Free (đã khai báo hết trong `BinbunFX.FX`) — KHÔNG có thêm biến thể nào khác trên máy.
Để đa dạng hơn, kết hợp thêm model KayKit có sẵn làm đạn/đạo cụ phép (luôn đi kèm 1 hiệu ứng Binbun đổi màu làm đuôi/nổ):
- Cung Thủ: đạn là `assets/kaykit/adventurers/props/arrow_bow.gltf` bay theo đường cong nhẹ + vệt `fire_projectile` màu xanh lá mảnh; Loạn Tiễn bắn 3–5 mũi; Mưa Sao rơi mũi tên từ trời + `zap` xanh lá.
- Cung thủ xương / quái đánh xa: `skeletons/props/Skeleton_Arrow.gltf`.
- Lữ Khách: thêm `adventurers/props/smokebomb.gltf` ném ra khi né thành công (nổ khói = `hit2` xám + burst).
- Pháp Sư: `adventurers/props/spellbook_closed.gltf` lơ lửng xoay quanh tay khi niệm chiêu cuối; Hỏa Cầu = `fire_projectile` (giữ màu gốc), Tia Aether = `lightning_ball` teal.
- Hiệp Sĩ: Thành Trì Aether dựng 4 khiên `adventurers/props/shield_badge_color.gltf` quanh người + `shield` vàng.
- Boss Vệ Binh Aether phase 3: ném `halloween/models/skull.gltf` phát sáng tím (kèm `evil_projectile`) rơi vào vị trí telegraph.
Model đạn: tắt bóng đổ, scale phù hợp chibi, tự huỷ khi chạm/het tầm. Mở rộng `tools/skill_vfx_test.gd` chụp các kỹ năng này.

## Texture Kenney (CC0) — đã có trong dự án, dùng qua `prototype/vfx/kenney_fx.gd` (class `KenneyFX`)
Bảng tra có hình + tên: `docs/vfx_kenney_catalog.png`. Xem thử: `tools/kenney_preview.gd`.
API: `KenneyFX.sigil(parent,pos,color,radius,duration,texture,spin)` (pháp trận dưới đất), `slash_arc(parent,pos,yaw,color,size,duration,texture)`,
`sprite(...)` (billboard hoặc ground), `puff(parent,pos,color,count,group,size,duration,spread)` (khói), `flash(parent,pos,color,size,"flash"|"explosion")`, `sparks(parent,pos,color,texture,amount,lifetime,speed,size)`.
Shader đã tô màu theo alpha → đổi màu bất kỳ, đọc rõ trên nền cỏ; có depth test.
Phân loại để chọn đúng:
- Pháp trận/vòng dưới đất: `light_01/02/03` (vòng có rune), `magic_01` (ngũ giác), `magic_02` (vòng chấm), `circle_01..04` (vòng trơn/viền sáng), `twirl_01..03` (xoáy).
- Vệt chém: `slash_01..04` (trăng khuyết), `scratch_01` (3 vết cào), `twirl_*` (xoáy chém).
- Lóe sáng/ngôi sao: `magic_03/04/05`, `star_01..09`, `flare_01`, `circle_05`.
- Sét: `spark_05/06` (tia dọc), `spark_07` (tia ngang), `spark_01..04` (chớp nhỏ).
- Lửa: `flame_05/06`, `muzzle_01..05` (ngọn lửa/họng súng), `fire_01/02`, `scorch_01..03` (vụ nổ nhỏ).
- Khói/bụi: `smoke_01..10`, `dirt_01..03`; nhóm khói `white_puff`, `black_smoke`, `flash`, `explosion` (dùng `puff()`/`flash()`).
- Vệt bay: `trace_01..07` (đuôi đạn / mũi tên / tốc độ).
- KHÔNG dùng: `symbol_01` (trái tim), `symbol_02`, `window_01..04` (ô vuông) trừ khi có lý do.
Yêu cầu: mỗi kỹ năng kết hợp Binbun + Kenney + (nếu hợp) model KayKit để khác biệt rõ; né = `puff` khói trắng + `slash_arc`; quái chết = `puff` khói đen nhỏ + `sparks dirt`; đập đất = `dirt` + `puff` + `scorch`; buff = `sparks star_*` bay lên + `sigil light_*`.
Ghi nguồn vào CREDITS.md: Kenney Particle Pack + Smoke Particles (CC0).

## Binbun bổ sung (đã khai báo trong `BinbunFX.FX`, gọi bằng `BinbunFX.spawn(...)` như cũ)
- Đạn phép Vol1: `mproj_basic_1..4` (cầu năng lượng), `mproj_wave_1..4` (sóng), `mproj_javelin_1..4` (giáo phép) — dùng cho Hỏa Cầu/Tia Aether (Mage), mũi tên phép (Ranger), ném xương/cầu tối (quái, boss). Di chuyển bằng tween như `_projectile()` trong skill_vfx.gd.
- Lóe sáng Vol1: key dạng `muzzle_flash_1..6`, `short_flash_1..6`, `wide_flash_1..6`, `big_flash_1..6` — dùng khi bắn cung/niệm phép (đầu gậy, đầu cung), lúc nổ đạn, lúc chém mạnh.
- `portal` — cổng Hầm Hải Đăng (thay cổng tĩnh), boss gọi hộ vệ (portal mở rồi hộ vệ bước ra), về làng.
- `fire` (lửa cháy liên tục — bẫy lửa, vùng cháy sau thiên thạch), `explosion_ground`, `explosion_air`, `explosion_nuke` (RẤT to: scale 0.25–0.4, chỉ cho chiêu cuối/đòn kết boss).
Xem toàn bộ: `godot --path . --script res://tools/binbun_preview.gd -- <dir>`.
