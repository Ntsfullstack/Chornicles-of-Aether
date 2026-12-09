# VFX + động tác — Hiệp Sĩ Aether (knight)

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ được đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi sát thương, hồi chiêu, mana, tầm, cơ chế (`mechanic`), chỉ số. Chỉ đổi hình ảnh và động tác.
- Không xoá/ghi đè asset gốc trong `assets/`.

## Được phép sửa
- `data/skills/fx_variants.json`: recipe của knight (thêm recipe mới được).
- `data/skills/martial_arts/knight.json`: CHỈ trường `vfx_recipe` và `anim`.
- `prototype/rpg/skill_db.gd`: CHỈ `vfx_recipe` và thêm khoá `anim` cho các mục `knight_wave14_active_*`. Ba skill wave14 dưới đây đang dùng recipe chung với lớp khác → tạo recipe riêng `knight_wave14_active_N`.
- `prototype/vfx/skill_fx_kit.gd` và `prototype/vfx/binbun_fx.gd`: chỉ THÊM loại lớp mới (vd. hình khiên, chiến mã, linh thể, lông vũ, cột sáng), không đổi hành vi lớp cũ (lớp khác đang dùng). Đã có sẵn lớp `spirit:ghost` (bản sao người tung chiêu, `at:"caster"`, `follow`, `orbit_radius`, `dart_delay`...) — dùng cho Linh Thể Hộ Vệ.

## Động tác (`anim`) — MỚI
`anim` giờ nhận thẳng tên animation KayKit. Bí danh: `attack` (đòn vũ khí), `dash` (Dodge_Forward), `cast` (Ranged_Magic_Shoot). Danh sách dùng được:
- Cận chiến: `Melee_1H_Attack_Chop`, `Melee_1H_Attack_Jump_Chop`, `Melee_1H_Attack_Slice_Diagonal`, `Melee_1H_Attack_Slice_Horizontal`, `Melee_1H_Attack_Stab`, `Melee_2H_Attack_Chop`, `Melee_2H_Attack_Slice`, `Melee_2H_Attack_Spin`, `Melee_2H_Attack_Spinning`, `Melee_2H_Attack_Stab`, `Melee_Block`, `Melee_Block_Attack`, `Melee_Block_Hit`, `Melee_Unarmed_Attack_Kick`
- Phép: `Ranged_Magic_Raise`, `Ranged_Magic_Shoot`, `Ranged_Magic_Spellcasting`, `Ranged_Magic_Spellcasting_Long`, `Ranged_Magic_Summon`
- Khác: `Throw`, `Jump_Full_Long`, `Jump_Full_Short`, `Dodge_Forward`, `Interact`, `Use_Item`
Mỗi skill knight phải có động tác hợp nội dung; KHÔNG để quá 3 skill knight dùng cùng một animation.

## Góp ý người chơi (làm hết)
| id | Skill | Vấn đề | Yêu cầu |
|---|---|---|---|
| shield_bash | Khiên Chấn | Động tác + VFX giống Phá Giáp | Đập khiên (`Melee_Block_Attack`), sóng chấn tròn quanh người có hình khiên |
| armor_break | Phá Giáp | như trên | Bổ kiếm từ trên xuống (`Melee_1H_Attack_Jump_Chop`/`Melee_2H_Attack_Chop`), mảnh giáp kim loại vỡ tung tại mục tiêu, vết nứt |
| knight_martial_1_05 | Khiên Thách Đấu | Không giống mô tả ("nện khiên xuống đất, khiêu khích địch 6 m") | Nện khiên xuống đất, vòng khiêu khích đỏ-vàng 6 m, biểu tượng khiêu khích (dấu "!" / mũi tên) trên đầu địch kéo về phía người chơi |
| knight_martial_1_11 | Đập Khiên · Ba Sóng Chấn | Thiếu động tác, không có hình khiên | Cắm kiếm/đập khiên xuống đất rồi 3 đợt sóng có HÌNH CÁI KHIÊN toả vòng ra, đợt sau rộng hơn (dùng `delay`) |
| knight_martial_1_12 | Xung Phong · Chiến Mã Ánh Sáng | Đang ra hình con SÓI | Phải là CHIẾN MÃ (ngựa) ánh sáng vàng phi cùng người chơi. Có sẵn model ngựa `assets/kaykit/hexagon_extra/horse_*.gltf` (xem thử; nếu là quân cờ quá đơn giản thì tìm thêm trong quaternius / lowpoly_packs) — nếu có, dựng thành lớp mới (vd. `spirit:mount`) tô ánh sáng; nếu không có, ghép ngựa ánh sáng từ hình khối/shader. TUYỆT ĐỐI không dùng sói |
| knight_martial_1_13 | Pháo Đài Bất Khả Xâm | Chả ra hình thù gì | Dựng thành trì 10 m: vòng tường/cột đá-thép ánh vàng mọc lên quanh người, mái vòm khiên trong suốt, cờ/khiên ở các góc |
| knight_martial_2_05 | Cột Lốc Giáo | Giống chiêu lốc xoáy của Lữ Khách | Cắm thương xuống đất (`Melee_2H_Attack_Stab`), cột lốc có nhiều NGỌN GIÁO xoay quanh trục, màu thép-xanh gió của hiệp sĩ, khác hẳn Lốc Lưỡi Kiếm (rogue_martial_1_05) |
| knight_martial_2_08 | Giáo Ném Hồi Quy | Giống Phi Tiêu Rắn Lục | `Throw`, MỘT ngọn giáo ánh sáng to bay thẳng 20 m có vệt sáng dài rồi quay vòng bay về tay |
| knight_martial_2_04 / 2_12 | Giáo Lao Vút / · Đường Chữ V | Trùng hiệu ứng với các chiêu lao khác | Mũi giáo dẫn đầu + vệt gió xoắn, kết thúc hất lên (2_04); 2_12 thấy rõ 2 đường lao tạo chữ V, mỗi đoạn có vệt giáo |
| knight_martial_2_01 / 2_11 | Mũi Giáo Xuyên Thấu / · Sét Dây Chuyền | Sơ sài | 3 mũi đâm rõ (`Melee_2H_Attack_Stab`), mũi giáo năng lượng dài 5 m xuyên; 2_11 mũi thứ 3 phóng sét dây chuyền thấy rõ |
| knight_martial_2_13 | Mưa Giáo Ánh Sáng | Sơ sài, mơ hồ | Ngàn ngọn giáo ánh sáng RƠI TỪ TRÊN TRỜI cắm xuống vùng 14 m, mỗi ngọn để vết sáng trên đất |
| knight_martial_3_01 / 3_11 | Chuỳ Phán Xử / · Vòng Chữa Lành | Không rõ; 3_11 giống chiêu khác | 2 nhát nện chuỳ rõ ràng, dấu ấn búa/thánh giá vàng trên đất; 3_11 thêm vòng sáng xanh-vàng hồi máu 4 m mỗi nhát |
| knight_martial_3_02 | Khiên Bình Minh | Không ra cái khiên | Tấm khiên ánh sáng bình minh hiện rõ trước/quanh người (hình khiên), kéo dài 6 s |
| knight_martial_3_04 / 3_12 | Cánh Thiên Thần Giáng / · Sáu Lông Vũ | Động tác trùng chiêu lao khác; 3_12 sơ sài | `Jump_Full_Long`, đôi cánh thiên thần trắng-vàng sau lưng, giáng xuống có cột sáng + vòng hồi máu; 3_12 thêm 6 lông vũ sáng rơi xoay quanh điểm đáp |
| knight_martial_3_05 | Vùng Đất Thánh | Sơ sài, mơ hồ | Vòng thánh 5 m: phù văn thánh vàng xoay trên đất, cột sáng mỏng viền, hạt sáng bay lên, kéo dài 5 s |
| knight_martial_3_07 | Ba Nhát Chuỳ Thánh | Sơ sài | 3 nhát nện tăng dần, nhát cuối cột sáng trừng phạt to từ trời |
| knight_martial_3_08 | Linh Thể Hộ Vệ | Không thấy linh thể | `Ranged_Magic_Summon`, dùng `spirit:ghost` (hoặc lớp mới) làm linh thể hiệp sĩ thánh trắng-vàng đứng cạnh người chơi, theo người chơi 10 s, có nhát chém thỉnh thoảng |
| knight_martial_3_10 | Cột Sáng Phán Quyết | Giống Đoá Hoa Dịch Bệnh khác màu | Cột sáng KHỔNG LỒ từ trời rọi xuống vùng 10 m, vòng phù văn phán xét, không có dạng nở/bung tròn kiểu hoa |
| knight_martial_3_13 | Mặt Trời Thánh | Không khác biệt | Mặt trời thánh treo trên đầu người chơi 10 s (quả cầu vàng có tia toả, tia sáng rọi xuống), khác rõ mọi chiêu khác |
| knight_wave14_active_1 | Lao Khiên | Sơ sài, mơ hồ, dùng chung recipe `weapon_switch_strike` | Recipe riêng; giơ khiên lao tới (`Melee_Block` hoặc `Dodge_Forward`), hình khiên dẫn đầu, va chạm toé tia |
| knight_wave14_active_2 | Phản Đòn Thép | như trên, chung `perfect_parry` | Recipe riêng; thế đỡ (`Melee_Block_Hit`) loé khiên thép, rồi chuỗi phản đòn quanh người |
| knight_wave14_active_6 | Kẻ Phá Lời Thề | Chỉ 1 vụ nổ, chung `knight_judgement` | Recipe riêng; ấn phán quyết hiện trên mục tiêu → xiềng/thánh giá → kích nổ các nguyên tố quanh đó theo chuỗi |

Sau đó rà nốt các skill knight còn lại (Xung Phong Khiên Thép, Đỡ Đòn Phản Công, Bốn Bức Tường Khiên, Quét Giáo Lốc Xoáy, Trăm Mũi Giáo, Rồng Gió Xé Trận, Lực Kéo Aether, Vùng Pháo Đài, Móc Đất, Thành Trì Aether...).

## Quy tắc khác biệt
- Trong knight, mỗi hiệu ứng Binbun chỉ làm lớp CHÍNH (lớp `binbun:` đầu tiên) cho tối đa 1 skill. Kiểm tra:
```
python3 -c "import json,re,collections;d=json.load(open('data/skills/fx_variants.json'))['variants'];c=collections.Counter(re.findall(r'binbun:([a-z0-9_]+)',json.dumps(v))[0] for k,v in d.items() if (k.startswith('knight') or k in ('shield_bash','armor_break','aether_citadel')) and 'binbun:' in json.dumps(v));print([x for x in c.items() if x[1]>1])"
```
- Không trùng hình dạng với skill lớp khác (đặc biệt rogue: Lốc Lưỡi Kiếm, Phi Tiêu Rắn Lục, Đoá Hoa Dịch Bệnh).
- Hiệu ứng ít dùng nên ưu tiên: `slash`, `beam`, `fire_cast`, `shield`, `swing`, `charge`, `big_flash_*`, `wide_flash_*`, `mproj_javelin_*`, `impact`, `big_impact2`, `portal`; khói `kenney_smoke`. Danh sách đủ ở `prototype/vfx/binbun_fx.gd`.

## Kiểm tra (bắt buộc)
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/_audit_class_skills.gd -- knight` (mọi skill chủ động dmg > 0, trừ skill chỉ buff/khiên)
- `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/knight-fx knight <id1,id2,...>` — XEM từng ảnh: đúng hướng (phía trước nhân vật), có hình khiên/ngựa/linh thể/lông vũ như yêu cầu, các skill khác nhau rõ.
- `godot --headless -s tools/training_grounds_test.gd`

Ghi kết quả (tiếng Việt, ≤ 50 dòng) vào `.plans/knight-fx-result.md`.
