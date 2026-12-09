# VFX + động tác — Xạ Thủ (ranger) + Chiến Binh (barbarian)

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ được đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi sát thương, hồi chiêu, mana, tầm, cơ chế (`mechanic`), chỉ số. Chỉ đổi hình ảnh và động tác.
- Không xoá/ghi đè asset gốc trong `assets/`.

## Được phép sửa
- `data/skills/fx_variants.json`: recipe của ranger + barbarian và kỹ năng lớp của họ (thêm recipe mới được).
- `data/skills/martial_arts/{ranger,barbarian}.json`: CHỈ trường `vfx_recipe` và `anim`.
- `prototype/rpg/skill_db.gd`: CHỈ `vfx_recipe` và thêm khoá `anim` cho các mục `ranger_wave14_active_*` và `barbarian_wave14_active_*`. Tất cả 12 skill wave14 này đang dùng recipe chung (ranger_wind_step, poison_mist, ranger_hawk_mark, bow_rain_storm, wood_thorn_burst, ranger_spirit_wolf, war_cry_quake, earth_fissure, fire_ember_dash, axe_earth_split, totem_of_flame, leap_meteor_slam) → tạo recipe riêng `<id>` cho từng cái.
- `prototype/vfx/skill_fx_kit.gd` và `prototype/vfx/binbun_fx.gd`: chỉ THÊM loại lớp mới (vd. hình khiên, chiến mã, linh thể, lông vũ, cột sáng), không đổi hành vi lớp cũ (lớp khác đang dùng). Đã có sẵn lớp `spirit:ghost` (bản sao người tung chiêu, `at:"caster"`, `follow`, `orbit_radius`, `dart_delay`...).

## Động tác (`anim`) — MỚI
`anim` giờ nhận thẳng tên animation KayKit. Bí danh: `attack` (đòn vũ khí), `dash` (Dodge_Forward), `cast` (Ranged_Magic_Shoot). Danh sách dùng được:
- Cận chiến: `Melee_1H_Attack_Chop`, `Melee_1H_Attack_Jump_Chop`, `Melee_1H_Attack_Slice_Diagonal`, `Melee_1H_Attack_Slice_Horizontal`, `Melee_1H_Attack_Stab`, `Melee_2H_Attack_Chop`, `Melee_2H_Attack_Slice`, `Melee_2H_Attack_Spin`, `Melee_2H_Attack_Spinning`, `Melee_2H_Attack_Stab`, `Melee_Block`, `Melee_Block_Attack`, `Melee_Block_Hit`, `Melee_Unarmed_Attack_Kick`
- Phép: `Ranged_Magic_Raise`, `Ranged_Magic_Shoot`, `Ranged_Magic_Spellcasting`, `Ranged_Magic_Spellcasting_Long`, `Ranged_Magic_Summon`
- Khác: `Throw`, `Jump_Full_Long`, `Jump_Full_Short`, `Dodge_Forward`, `Interact`, `Use_Item`
Mỗi skill phải có động tác hợp nội dung; KHÔNG để quá 3 skill cùng lớp dùng cùng một animation.

## VIỆC 1 (làm trước): con vật bị dựng đứng
Claude kiểm bằng ảnh: Chiến Mã Ánh Sáng (`knight_martial_1_12`, `spirit:mount`, Horse_White), Cáo Tuyết (`mage_martial_2_08`) và có thể Cáo Nọc Độc (`rogue_martial_3_08`) dùng model thật nhưng bị XOAY DỰNG ĐỨNG (thân chúc lên trời như đang chồm ngược). Từ camera mặc định (sau lưng) chúng chỉ còn là một cột trắng, người chơi không nhận ra ngựa/cáo. Bảng kiểm lần trước ghi "ĐẠT" là SAI.
Yêu cầu cho MỌI lớp dùng model con vật/người (horse, fox, wolf, ghost...):
- Bốn chân chạm đất, thân nằm ngang, đầu hướng về phía di chuyển (phía trước nhân vật, −Z cục bộ), chạy dọc mặt đất (animation Gallop/Run nếu model có).
- Đủ to để nhận ra từ camera mặc định (con ngựa ≈ cao bằng nhân vật trở lên).
- Kiểm bằng HAI góc: mặc định và nhìn ngang: `REVIEW_SIDE=1 perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/rb-side <class> <ids>` (nhân vật đứng cạnh bên hình nộm → hướng phía trước nằm ngang màn hình). Chỉ đạt khi ảnh nhìn ngang thấy rõ dáng con vật đứng/chạy bình thường.

## Bối cảnh
Người chơi đã chê 3 lớp kia: hiệu ứng sơ sài/quá nhỏ, nhiều skill giống nhau chỉ khác màu, sai hướng (con vật phóng ngược), rơi ở chân người chơi thay vì chỗ quái, triệu hồi con vật nhưng ra con khác (ngựa thành sói), hình khối màu phẳng. Đừng lặp lại các lỗi đó ở Xạ Thủ và Chiến Binh. Thư viện nền `assets/skill_fx` đã được nâng cấp (texture, dissolve, hạt) — dùng nó.

## Logic Claude đã sửa (đừng đổi) — VFX phải khớp
- Linh thể/thú triệu hồi (Đại Bàng Linh Hồn, Cóc Độc Khổng Lồ, Gọi Sói Linh Hồn, Vua Nai Giáng Thế, Golem Đá Hộ Vệ, Bầy Sói Hồn, Diều Hâu Đồng Hành) là nút tự đuổi quái gần nhất; hiệu ứng là con của nút → làm CON VẬT đặt tại gốc nút, hướng đầu theo hướng di chuyển.
- Chiêu biến hình kích hiệu ứng mỗi đòn đánh thường: Hợp Thể Thú Thần (`on_hit: ranger_spirit_wolf`), Cuồng Thần Trăng Máu (`on_hit: burst_rays`), Vua Dã Thú (`on_hit: shockwave_ring`) — được đổi `on_hit` trong `params` sang recipe đẹp hơn (CHỈ khoá `on_hit`, không đổi số). Bản thân lúc tung chiêu biến hình phải thấy nhân vật được bao bởi hào quang/hình thú suốt thời gian buff.

## Yêu cầu chung cho mọi skill
| Nhóm | Yêu cầu |
|---|---|
| Con vật (đại bàng, cóc, sói, nai, bò rừng, golem, diều hâu) | Dùng model thật trong `assets/quaternius/animals/` (Wolf, Stag, Deer, Bull, Fox, Husky, Horse...) hoặc model quái có sẵn; tô linh hồn (ghost shader) — đúng loài theo tên skill, đầu hướng về phía di chuyển/phía trước |
| Mưa tên (Mưa Tên Gai Rừng, Mưa Tên Đen, Mưa Xuyên Thấu, Mưa Sao) | Mũi tên rơi từ trời xuống vùng MỤC TIÊU, mỗi lần dùng khác nhau rõ (gai rừng: tên quấn gai xanh; đen: tên khói đen; xuyên thấu: tên ánh bạc xuyên đất; sao: tên sao sáng) |
| Bẫy (Bẫy Rune Nổ, Bẫy Độc, Bẫy Rễ, Cột Gai, Lưới Săn) | Thấy rõ vật bẫy trên đất (rune, hàm sắt, rễ cây, lưới) rồi kích hoạt khác nhau |
| Đòn rìu/búa (Ba Nhát Rìu Nặng, Năm Nhát Búa Chấn, Búa Lở Núi, Bổ Mạnh · Lưỡi Rìu Lửa) | Động tác vung 2 tay (`Melee_2H_Attack_Chop`/`Slice`/`Spin`), vết chém nặng + đá vụn/nứt đất, nhát sau mạnh hơn |
| Đất đá (Khe Nứt Địa Chấn, Rừng Cột Đá, Động Đất, Núi Sụp, Tảng Đá Lăn, Ném Tảng Đá) | Khối đá thật (mesh đá có vân), đất nứt, bụi; Ném Tảng Đá phải là TẢNG ĐÁ BAY từ tay tới mục tiêu (`Throw`), không phải khe nứt |
| Thú (Vuốt Sói, Chuỗi Cào Xé, Bò Rừng Húc, Đàn Bò Rừng Giẫm Đạp, Tiếng Gầm) | Vết cào 3 móng, bò rừng thật lao qua, sóng âm tiếng gầm thấy được |
| Lướt (Lao Khát Máu, Bước Sói, Bước Nai Rừng, Lăn Né, Nhảy Lùi Bắn, Mũi Tên Gió, Đà Máu) | Mỗi cái khác nhau rõ, hướng đúng (Nhảy Lùi Bắn lùi về SAU rồi bắn về TRƯỚC) |

## Quy tắc khác biệt
- Trong mỗi lớp, mỗi hiệu ứng Binbun chỉ làm lớp CHÍNH cho tối đa 1 skill (lệnh kiểm python ở `.plans/task-knight-fx.md`, đổi tiền tố thành `ranger`/`barbarian` + kỹ năng lớp).
- Không trùng hình dạng với skill của rogue/knight/mage.
- Biến thể (`_11`, `_12`) phải khác bản gốc rõ ràng, không chỉ màu.

## Kiểm tra (bắt buộc)
- `godot --headless --import` một lần trước.
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/_audit_class_skills.gd -- ranger` và `-- barbarian`
- `perl -e 'alarm 900; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/rb-fx <class> <id1,id2,...>` — XEM từng ảnh, ghi bảng kiểm `.plans/rb-fx-checklist.md` (id | tên | đạt/chưa | ảnh), chỉ ghi đạt khi ảnh thấy rõ.
- `godot --headless -s tools/training_grounds_test.gd`

Ghi kết quả (tiếng Việt, ≤ 50 dòng) vào `.plans/rb-fx-result.md`.
