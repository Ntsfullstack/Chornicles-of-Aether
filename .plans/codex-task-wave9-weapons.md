# Codex task — Đợt 9: vũ khí đa dạng về LOẠI (hình dạng + cách đánh), không chỉ màu

Người dùng: "muốn khác nhau về loại chứ không phải mỗi màu sắc". Repo git `main`, KHÔNG commit. Đọc mục cuối `docs/HANDOFF.md`.

## Dữ kiện (Claude đã kiểm)
- `assets/kaykit/weapons/models/`: 48 model KayKit Fantasy Weapons (FREE + 17 mới từ bản SOURCE): sword_A–G, axe_A–D, hammer_A–D, dagger_A–C, spear_A–B, halberd, scythe, staff_A–D (+staff_D_shards trong .blend), wand_A–B, bow_A–C(+withString), arrow_A–C, shield_A–D, fistweapon_A/B(+stacked), fistweapon_C_left/right/stacked. Thêm vũ khí trong `adventurers/props`, `skeletons/props`, `skeletons_extra` (Skeleton_Scythe, Mace, Mace_Large, Blade), `hexagon_extra` (sword/spear/bow/shield/hammer/shovel).
- Mỗi model là MỘT mesh liền (file .blend gốc `assets/kaykit/weapons/_source/` cũng không tách phần). Texture chung `weapons_bits_texture.png` là **bảng màu 8×4 ô gradient** → phân loại tam giác theo ô UV: ô nâu = gỗ/da (chuôi, cán), ô xám/bạc = kim loại (lưỡi, đầu), ô sặc sỡ = đá quý/rune.
- Shader `prototype/shaders/weapon_material.gdshader` (Claude, bản thử) đổi chất liệu theo ô — giữ làm lớp phụ (chất liệu/hành), nhận diện ô kim loại còn yếu: sửa lại bằng cách tra bảng ô theo toạ độ UV (cell = floor(UV*vec2(8,4))) thay vì đoán theo HSV.
- Animation KayKit Rig_Medium có: Melee_1H_Attack_*, Melee_2H_Attack_*, Melee_Dualwield_*, Melee_Unarmed_*, Melee_Block*, Ranged_Bow_*, Spellcast_* (kiểm danh sách thật trong `assets/kaykit/animations/Rig_Medium/*.glb`).

## A. WeaponForge — ghép vũ khí mới từ phần
1. `prototype/weapons/weapon_parts.gd`: tách mesh mỗi model thành phần theo ô UV + trục dài: `head` (kim loại/đá ở đầu xa chuôi), `grip` (cán/chuôi gỗ-da), `guard` (phần kim loại giữa head và grip nếu có), `gem`. Lưu điểm nối (đỉnh grip, đáy head) theo trục dài. Chạy headless, cache ra `assets/weapons/parts/*.res` (tool `tools/build_weapon_parts.gd`).
2. `WeaponForge.build(recipe) -> Node3D`: ghép head + guard + grip (+ gem/ phụ kiện) theo công thức, scale từng phần (kéo dài cán, phóng to lưỡi), mirror (đầu kép), lặp (đinh/ chạc). Gộp thành 1 ArrayMesh (≤ 2 surface) để rẻ draw call. Áp `weapon_material` cho chất liệu/hành.
3. `data/weapons/recipes.json`: ≥ 30 LOẠI vũ khí mới khác hình dạng, ví dụ:
   - Kiếm: đoản kiếm, trường kiếm, **đại kiếm 2 tay** (lưỡi ×1.6, cán dài), kiếm lưỡi lửa (sword_F), kiếm lưỡi cong, **kiếm đôi** (2 tay mỗi tay 1 lưỡi ngắn).
   - Rìu/búa: rìu tay, **rìu chiến đầu kép** (mirror head axe), búa tạ, **chuỳ gai** (đầu búa + đinh từ fistweapon/Skeleton_Mace), cuốc chiến (war pick).
   - Cán dài: giáo, **thương ba chạc (trident)** (3 head spear), **đao cán dài/glaive** (head sword trên cán staff), kích (halberd), **lưỡi hái chiến** (scythe head trên cán dài hơn), thương kỵ binh.
   - Dao/găng: dao găm, **dao đôi**, **móng vuốt/găng đấm** (fistweapon A/B/C), **katar**.
   - Phép: gậy phép (staff A–D), **gậy phép có lưỡi** (staff + head dao), đũa (wand), **quả cầu phép lơ lửng** (gem + VFX), sách phép (props spellbook).
   - Tầm xa: cung ngắn, cung dài (bow ×1.3), **cung đôi**, nỏ (crossbow props).
   - Khiên: khiên tròn/vuông/gai/khiên tháp (shield ×1.4) — đi kèm vũ khí 1 tay.

## B. Loại vũ khí = cách đánh khác nhau (gameplay)
`data/weapons/types.json` định nghĩa "lớp vũ khí" (weapon_class): `one_hand`, `one_hand_shield`, `two_hand`, `polearm`, `dual`, `fist`, `dagger`, `staff`, `wand_orb`, `bow`, `crossbow`. Mỗi lớp có:
- tốc độ đánh, tầm với (reach), góc quạt trúng (arc), số đòn combo, hệ số sát thương, đòn cuối combo đặc biệt (vd polearm đâm xuyên hàng, two_hand chém rộng + choáng, dual 5 đòn nhanh, fist có đòn đấm liên hoàn + hất tung, dagger đâm sau lưng ×1.5, bow giữ để bắn mạnh).
- bộ animation (map sang clip KayKit: 1H/2H/Dualwield/Unarmed/Stab/Bow/Spellcast) — `prototype_player.gd` chọn animation combo theo weapon_class của vũ khí đang cầm thay vì theo class nhân vật.
- vệt chém (`MELEE_TRAIL`) theo weapon_class + độ dài lưỡi thật (đã có `get_weapon_blade()` đo AABB).
- Ràng buộc class: mỗi class dùng được 3–4 lớp vũ khí (rogue: dagger/dual/fist/one_hand; knight: one_hand_shield/two_hand/polearm; mage: staff/wand_orb; ranger: bow/crossbow/dagger; barbarian: two_hand/polearm/fist/dual). Hiển thị lớp + chỉ số khác nhau trong túi đồ/so sánh.
- Hành của vũ khí (đã có `weapon_element` override) gắn theo công thức/chất liệu → rune sáng màu hành.

## C. Đưa vào game
- `prototype/rpg/item_db.gd`: thêm vũ khí từ recipes (≥ 40 item: loại × độ hiếm), tên tiếng Việt hay, mô tả ngắn; bảng rơi đồ theo vùng (R1/hầm/R2) + độ hiếm; cửa hàng Bram bán cơ bản, lò rèn Hagan rèn loại nâng cao từ nguyên liệu.
- Icon túi đồ: render chân dung vũ khí tự động (`tools/render_weapon_icons.gd`, KHÔNG chạy — Claude chạy) hoặc dùng icon sẵn có tạm.
- Save cũ: vũ khí cũ map sang weapon_class tương ứng.

## D. Test + review
- `tools/weapon_forge_test.gd` (headless): mọi recipe build được, mesh ≤ 2 surface, có điểm cầm (grip) gắn đúng `handslot`, độ dài hợp lý; mỗi weapon_class chạy combo đúng số đòn/tầm/animation; class không cầm được lớp cấm.
- `tools/_review_weapons.gd` (đã có — Claude) mở rộng: lưới tất cả recipe + nhân vật cầm mẫu mỗi lớp (KHÔNG chạy).
- Kiểm tra cuối: `prototype_smoke`, `weapon_forge_test`, `class_runtime_skill_test`, `combat_balance_test`, `skill_vfx_test`, `character_profile_test`, `profile_runtime_test`, `element_test`, `audio_test`.

## Quy tắc (như các đợt trước)
typed, không `:=` Variant, không trộn tab/space, `--import`, không chạy Godot cửa sổ, test có timeout, sao lưu `.plans/backup-before-codex-wave9/`, tiến độ `.plans/codex-progress-wave9.md`, không hỏi lại, thay đổi ngoài phạm vi = Claude → giữ nguyên, KHÔNG ghi đè asset gốc. Cập nhật `docs/HANDOFF.md` mục "Codex đợt 9". Kết quả cuối ghi file -o.

## E. (Người dùng đã đồng ý — bắt buộc) Chất liệu, hành, rơi đồ, lò rèn, hiệu ứng theo hành
1. **Chất liệu** (lớp phụ trên hình dạng): đồng, sắt, bạc, vàng, hắc thạch, băng, rêu cổ… qua `weapon_material.gdshader` (tra ô UV). Độ hiếm hiện trên ngoại hình: Thường = sắt mộc; Hiếm = bạc + đá quý; Sử thi = vàng/hắc thạch + rune phát sáng; Huyền thoại = chất liệu đặc biệt + hào quang nhẹ.
2. **Bảng rơi đồ theo vùng + độ hiếm** (`data/weapons/loot.json`): R1 (sắt/đồng, chủ yếu Thường/Hiếm, hành Mộc/Ám), Hầm Hải Đăng (Hiếm/Sử thi, Quang/Ám, boss rơi Sử thi chắc chắn), R2 (Thủy/Kim, Hiếm/Sử thi); quái tinh anh tăng tỉ lệ; loại vũ khí rơi ưu tiên lớp hợp class người chơi (70%).
3. **Lò rèn Hagan**: (a) đổi chất liệu vũ khí đang có (tốn nguyên liệu + vàng, tăng chỉ số theo chất liệu), (b) **khảm hành** (ngọc nguyên tố → đặt `weapon_element`, rune đổi màu), (c) nâng cấp +1..+N như hiện có. UI lò rèn cozy hiện xem trước vũ khí 3D xoay + so sánh chỉ số.
4. **Vệt chém + hiệu ứng đòn đánh đổi màu theo hành vũ khí**: `WeaponTrail` (màu), `SkillVFX.basic_attack`/`impact`/đạn cung-phép lấy màu `Elements.color(weapon_element)` thay vì màu class khi vũ khí có hành; không hành thì giữ màu class như cũ.
5. Test thêm vào `weapon_forge_test`: loot theo vùng ra đúng bảng/độ hiếm; lò rèn đổi chất liệu/khảm hành cập nhật `weapon_element` + lưu/tải; màu vệt chém = màu hành vũ khí.
