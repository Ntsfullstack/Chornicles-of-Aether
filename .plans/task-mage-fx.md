# VFX + động tác — Pháp Sư (mage)

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ được đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi sát thương, hồi chiêu, mana, tầm, cơ chế (`mechanic`), chỉ số. Chỉ đổi hình ảnh và động tác.
- Không xoá/ghi đè asset gốc trong `assets/`.

## Được phép sửa
- `data/skills/fx_variants.json`: recipe của mage + kỹ năng lớp pháp sư (fire_bolt, frost_ring, aether_beam, lighthouse_fall) (thêm recipe mới được).
- `data/skills/martial_arts/mage.json`: CHỈ trường `vfx_recipe` và `anim`.
- `prototype/rpg/skill_db.gd`: CHỈ `vfx_recipe` và thêm khoá `anim` cho các mục `mage_wave14_active_*`. Các skill mage_wave14 đang dùng recipe chung (fire_phoenix_bolt, frost_shard_volley, fire_flame_pillar, gravity_well, storm_orb_field, aether_starfall) → tạo recipe riêng `mage_wave14_active_N` cho từng cái.
- `prototype/vfx/skill_fx_kit.gd` và `prototype/vfx/binbun_fx.gd`: chỉ THÊM loại lớp mới (vd. ngôi sao, tượng băng, mây giông, mặt đồng hồ, tinh linh), không đổi hành vi lớp cũ (lớp khác đang dùng). Đã có sẵn lớp `spirit:ghost` (bản sao người tung chiêu, `at:"caster"`, `follow`, `orbit_radius`, `dart_delay`...).

## Động tác (`anim`) — MỚI
`anim` giờ nhận thẳng tên animation KayKit. Bí danh: `attack` (đòn vũ khí), `dash` (Dodge_Forward), `cast` (Ranged_Magic_Shoot). Danh sách dùng được:
- Cận chiến: `Melee_1H_Attack_Chop`, `Melee_1H_Attack_Jump_Chop`, `Melee_1H_Attack_Slice_Diagonal`, `Melee_1H_Attack_Slice_Horizontal`, `Melee_1H_Attack_Stab`, `Melee_2H_Attack_Chop`, `Melee_2H_Attack_Slice`, `Melee_2H_Attack_Spin`, `Melee_2H_Attack_Spinning`, `Melee_2H_Attack_Stab`, `Melee_Block`, `Melee_Block_Attack`, `Melee_Block_Hit`, `Melee_Unarmed_Attack_Kick`
- Phép: `Ranged_Magic_Raise`, `Ranged_Magic_Shoot`, `Ranged_Magic_Spellcasting`, `Ranged_Magic_Spellcasting_Long`, `Ranged_Magic_Summon`
- Khác: `Throw`, `Jump_Full_Long`, `Jump_Full_Short`, `Dodge_Forward`, `Interact`, `Use_Item`
Mỗi skill mage phải có động tác hợp nội dung; KHÔNG để quá 3 skill mage dùng cùng một animation.

## Logic Claude đã sửa (đừng đổi) — VFX phải khớp
- Mưa Thiên Thạch Lửa (1_13), Sao Băng Rơi (3_10), Sao Chổi Hư Không (mage_wave14_active_6) giờ có `ground_target`: vùng/vụ nổ ở CHỖ QUÁI (tham số target/`aimed`), không quanh chân người chơi. VFX phải rơi đúng tại đó.
- Ba Cầu Lửa Phượng (1_07) và Cầu Lửa · Tách Ba (1_11) giờ là đạn bay 11–12 m (1_11 toả hình quạt 3 mảnh ~35°). VFX phải là cầu lửa bay tới mục tiêu.
- Linh thể triệu hồi (Tinh Linh Lửa 1_08, Cáo Tuyết 2_08, Triệu Tinh Linh Sao 3_08) giờ là một nút di chuyển tự đuổi quái gần nhất; hiệu ứng là con của nút đó nên tự đi theo — thiết kế VFX là "con vật/tinh linh" đặt tại gốc nút, không phải vòng tròn dưới đất.

## Góp ý người chơi (làm hết)
| id | Skill | Vấn đề | Yêu cầu |
|---|---|---|---|
| mage_wave14_active_6 | Sao Chổi Hư Không | Quá nhỏ; rơi từ ngay trên đầu pháp sư xuống chân | Recipe riêng; sao chổi TO có đuôi lửa tím-đen rơi chéo từ trời cao (≥ 15 m) xuống điểm mục tiêu, hố nổ hư không |
| mage_martial_1_05 | Vòng Lửa Cháy | Vòng kỹ năng của mọi lớp hao hao nhau, chỉ đổi màu | Tường lửa thật bốc cao thành vòng 5 m (ngọn lửa `fire`/`fire_area`, lưỡi lửa liếm lên), không dùng vòng phép chung |
| mage_martial_1_07 | Ba Cầu Lửa Phượng | (logic đã sửa) | 3 cầu lửa bay lần lượt, quả 3 nổ lan |
| mage_martial_1_11 | Cầu Lửa · Tách Ba | | Cầu lửa bay rồi tách 3 mảnh toả quạt |
| mage_martial_1_08 | Tinh Linh Lửa | Không giống tinh linh | 3 tinh linh lửa nhỏ có hình (thân lửa + mắt sáng / đốm lửa có đuôi) bay quanh nút, thỉnh thoảng bắn tia lửa nhỏ |
| lighthouse_fall | Thiên Thạch Hải Đăng | Trùng hiệu ứng | Làm khác hẳn Mưa Thiên Thạch: một thiên thạch duy nhất có cột sáng "hải đăng" dẫn đường rọi xuống trước rồi mới rơi |
| mage_martial_1_13 | Mưa Thiên Thạch Lửa | Rơi dưới chân người chơi, trùng hiệu ứng nổ | Nhiều thiên thạch rơi chéo khắp vùng 14 m quanh MỤC TIÊU, mỗi quả nổ khác kích cỡ, đất cháy |
| mage_martial_2_01 | Mũi Băng | Giống phi tiêu rắn của Lữ Khách | Băng trùy pha lê dài, lấp lánh, vệt sương lạnh; khác hẳn phi tiêu |
| mage_martial_2_11 | Mũi Băng · Hoa Tuyết | Y hệt Mũi Băng | Khi trúng nở bông hoa tuyết 6 cánh to 3 m, đóng băng |
| mage_martial_2_02 | Mặt Đất Đóng Băng | Chỉ là vòng tròn dưới chân | Mặt đất trong vùng 5 m phủ lớp băng thật (mặt băng phẳng phản sáng, vết nứt, gai băng nhỏ, hơi lạnh bốc lên) |
| mage_martial_2_04 | Tượng Băng Thế Thân | Sơ sài | Để lại một bức TƯỢNG BĂNG hình người chơi (`spirit:ghost` tô băng) tại chỗ cũ rồi mới dịch chuyển; vệt băng dọc đường |
| mage_martial_2_12 | Tượng Băng · Ba Bản Sao | Y hệt Tượng Băng | 3 tượng băng bản sao dọc đường dịch chuyển, vỡ vụn lần lượt |
| mage_martial_2_08 | Cáo Tuyết | Cáo bị ngược | Cáo băng hướng đầu về phía di chuyển/phía trước (xem cách Gemini sửa Cáo Nọc Độc rogue_martial_3_08: `model_flip`, `pounce_from_caster`) |
| mage_martial_2_13 | Ngục Băng Vĩnh Cửu | Giống thành trì của Hiệp Sĩ | Các cột/gai băng khổng lồ trồi lên giam từng quái (khối băng bọc quanh địch), rồi vỡ vụn; không dựng tường vòng |
| mage_martial_3_01 | Đạn Sao | Không ra hình ngôi sao | Đạn hình NGÔI SAO 5 cánh sáng (mesh/billboard hình sao) bay xoắn ốc |
| mage_martial_3_11 | Đạn Sao · Bảy Ngôi | Giống bản gốc | 7 ngôi sao xếp thành chòm sao có đường nối sáng, từng sao nổ riêng |
| mage_martial_3_02 | Vòng Sét | Trùng VFX | Mây giông nhỏ trên vùng 5 m, sét đánh từ trên xuống (`zap`/`lightning_ball`), không dùng vòng phép chung |
| mage_martial_3_04 | Cổng Sao | Giống dịch chuyển khác | Cổng sao hình vòm/vòng sao (`portal`) mở ở chỗ đi và chỗ đến, người chơi bước qua |
| mage_martial_3_12 | Cổng Sao · Đôi Cổng | Giống bản gốc | Hai cổng sao rõ ràng, có tia sao bắn giữa hai cổng gây sát thương |
| mage_martial_3_07 | Sét Dây Chuyền | Sơ sài | Tia sét to nảy rõ từ địch này sang địch kia, mỗi điểm nảy loé sáng |
| mage_martial_3_08 | Triệu Tinh Linh Sao | Sơ sài | Tinh linh sao (quả cầu sao có cánh sáng/vòng quỹ đạo) bắn tia sáng liên tục vào địch |
| mage_martial_3_10 | Sao Băng Rơi | Rơi vào nhân vật | Thiên thạch sao rơi từ trời cao xuống MỤC TIÊU, nổ 12 m, để lại vùng trọng lực tím |
| mage_martial_3_13 | Ngưng Đọng Thời Gian | Ra cột sáng | Mặt đồng hồ/phù văn thời gian khổng lồ trên đất 10 m, kim đồng hồ dừng, hạt bụi lơ lửng đứng yên, màu xám-lam bạc; KHÔNG cột sáng |
| mage_wave14_active_1 | Nhịp Phép Thuật | Trùng VFX skill khác | Recipe riêng, khác mọi cầu lửa |
| mage_wave14_active_2 | Giáo Băng | Trùng VFX skill khác | Recipe riêng: một ngọn giáo băng lớn, khác Mũi Băng |

Sau đó rà nốt các skill mage còn lại (Lồng Băng, Ba Lưỡi Trăng Băng, Bão Tuyết, Hố Trọng Lực, Dịch Chuyển Lửa..., Tường Lửa, Giếng Trọng Lực, Ký Hiệu Bão).

## Quy tắc khác biệt
- Trong mage, mỗi hiệu ứng Binbun chỉ làm lớp CHÍNH cho tối đa 1 skill. Kiểm tra:
```
python3 -c "import json,re,collections;d=json.load(open('data/skills/fx_variants.json'))['variants'];c=collections.Counter(re.findall(r'binbun:([a-z0-9_]+)',json.dumps(v))[0] for k,v in d.items() if (k.startswith('mage') or k in ('fire_bolt','frost_ring','aether_beam','lighthouse_fall')) and 'binbun:' in json.dumps(v));print([x for x in c.items() if x[1]>1])"
```
- Không trùng hình dạng với skill lớp khác (rogue, knight). Vòng tròn dưới đất chỉ được làm lớp phụ, không làm lớp chính.

## Kiểm tra (bắt buộc)
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/_audit_class_skills.gd -- mage`
- `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/mage-fx mage <id1,id2,...>` — XEM từng ảnh.
- `godot --headless -s tools/training_grounds_test.gd`

Ghi kết quả (tiếng Việt, ≤ 50 dòng) vào `.plans/mage-fx-result.md`.
