# Đợt 2 — VFX Lữ Khách Bóng Lam (sửa các góp ý bị sót ở đợt 1)
Đọc lại phần "Hard rules" và "Allowed edits" trong `.plans/task-rogue-fx.md` — vẫn áp dụng y nguyên (CẤM mọi lệnh git: checkout/restore/reset/stash/clean/commit/push; chỉ sửa `vfx_recipe`/`anim`/fx_variants.json/thêm lớp mới vào skill_fx_kit.gd).

Đợt 1 làm tốt 12 skill ưu tiên, nhưng BỎ SÓT các mục dưới đây. Kiểm tra cho thấy `evil_area` giờ là lớp chính của 6 skill rogue và `evil_ball` của 4 skill → người chơi thấy các chiêu giống nhau.

## Việc phải làm
| id | Skill | Yêu cầu |
|---|---|---|
| rogue_martial_2_02 | Màn Khói Đen | Khói dày cuộn thấp lan rộng quanh người chơi, che khuất. KHÔNG dùng `evil_area`/`evil_ball`, không đĩa/vòng tối. Dùng `kenney_smoke` (xem prototype/vfx/kenney_fx.gd) nhiều cụm khói xám-đen chồng nhau, nở dần |
| rogue_martial_2_13 | Nhật Thực Đen | Giữ làm chiêu DUY NHẤT dùng đĩa tối: quả cầu đen che mặt trời + quầng viền sáng tím. Có thể giữ `evil_ball`; bỏ `evil_area` |
| rogue_martial_3_02 | Sương Độc | Sương xanh lục MỎNG trôi lững lờ sát đất, lan rộng, kéo dài vài giây, hạt li ti lơ lửng. KHÔNG `evil_area`, không bùng nổ |
| rogue_martial_3_07 | Kích Nổ Nọc | Vụ nổ độc: giọt/bọt nọc xanh văng ra theo cung, bong bóng vỡ, vũng độc loang trên đất. KHÔNG `evil_area`. Có thể dùng `explosion_ground`/`big_impact2`/`hit2` tông xanh độc |
| rogue_martial_3_05 | Dây Leo Độc | Dây leo PHÓNG từ tay nhân vật (độ cao ngực) bay đường cong tới địch phía trước, có gai/lá dọc dây, tới nơi thì quấn quanh mục tiêu. KHÔNG mọc gai từ đất dưới chân người chơi hay dưới mục tiêu |
| rogue_martial_3_08 | Cáo Nọc Độc | Người chơi thấy hướng VFX bị ngược. Cáo phải xuất hiện tại tay/trước mặt người chơi rồi phóng VỀ PHÍA TRƯỚC (−Z cục bộ, hướng nhân vật đang nhìn) tới địch, rồi mới chạy vòng quanh. Kiểm tra trên khung 1–2 |
| rogue_martial_3_13 | Đoá Hoa Dịch Bệnh | 2 nhịp: (1) 0–0.7 s: bông hoa độc to mọc lên từ đất tại điểm đích, cánh tím/xanh độc từ từ xoè nở (dùng `delay`), KHÔNG có khói che hoa; (2) ~0.7 s: hoa nổ — cánh hoa văng ra, phấn độc, khói vừa phải |

## Quy tắc khác biệt
- Trong lớp rogue, mỗi hiệu ứng Binbun chỉ được làm lớp CHÍNH (lớp đầu tiên có `binbun:`) cho tối đa 1 skill. Sau khi sửa, chạy đoạn python dưới để kiểm tra, không có hiệu ứng nào > 1 thì mới đạt:
```
python3 -c "import json,re,collections;d=json.load(open('data/skills/fx_variants.json'))['variants'];c=collections.Counter(re.findall(r'binbun:([a-z0-9_]+)',json.dumps(v))[0] for k,v in d.items() if k.startswith('rogue') and 'binbun:' in json.dumps(v));print([x for x in c.items() if x[1]>1])"
```
- Ưu tiên hiệu ứng ít dùng: `slash`, `beam`, `fire_cast`, `mproj_wave_1`, `mproj_basic_4`, `big_flash_3/5/6`, `muzzle_flash_6`, `wide_flash_6`, `swing`, `claw`, `charge`, `lightning_ball`, `impact`, `big_impact2` (danh sách đủ ở prototype/vfx/binbun_fx.gd), cộng khói `kenney_smoke`.

## Kiểm tra (bắt buộc)
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/_audit_class_skills.gd -- rogue` (36/36 dmg > 0)
- `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- /tmp/rogue-fx2 rogue <id1,id2,...>` cho 7 skill trên + Nhật Thực Đen; XEM từng ảnh, so Màn Khói/Sương Độc/Kích Nổ/Đoá Hoa với Nhật Thực Đen — phải khác hình dạng.
- `godot --headless -s tools/training_grounds_test.gd`

Ghi kết quả (tiếng Việt, ≤ 30 dòng) vào `.plans/rogue-fx-result-2.md`.
