# Thay cóc + đại bàng dựng bằng code bằng model thật (Blender → glb)

## Hard rules
- CẤM mọi lệnh git: `git checkout`, `git restore`, `git reset`, `git stash`, `git clean`, `git commit`, `git push`. Chỉ được đọc (`git diff`, `git status`, `git log`).
- KHÔNG đổi sát thương, hồi chiêu, mana, tầm, `mechanic`, `params`, chỉ số.
- KHÔNG sửa/ghi đè file gốc trong `assets/summons_src/` (bản tải về). Xuất bản đã xử lý ra `assets/summons/`.
- Không sửa `_make_rock_instance` và Golem Đá Hộ Vệ (`stone_golem`) — đã đạt.

## Nguồn (đã tải, license đã ghi trong CREDITS.md)
| File | Nội dung | Animation |
|---|---|---|
| `assets/summons_src/quaternius_frog.glb` | Cóc low-poly Quaternius (CC0), 4 vật liệu Green/Yellow/Red/Black, có armature | `Frog_Idle`, `Frog_Jump`, `Frog_Attack`, `Frog_Death` |
| `assets/summons_src/sherkiz_hawk.glb` | Diều hâu/đại bàng low-poly (CC BY 3.0), 1 texture, có armature | `Fly` |

Blender: `/Applications/Blender.app/Contents/MacOS/Blender --background --python <script.py> -- <args>` (Blender 5.3). Viết script vào `tools/blender/` (vd. `tools/blender/prep_summons.py`) để chạy lại được.

## Việc 1 — Blender: chuẩn hoá model
Script đọc 2 file nguồn, cho mỗi con:
- Áp dụng transform; đặt gốc ở giữa chân, chạm đất y=0 (đại bàng: gốc ở tâm thân).
- Hướng đầu về **−Z của Godot** (forward), kiểm bằng ảnh.
- Tỉ lệ: cóc cao ≈ 1.2 m (dài ≈ 1.8 m) để `giant_toad` scale lên dễ; đại bàng sải cánh ≈ 3 m.
- Giữ nguyên armature + tất cả animation, đặt tên gọn (`Idle`, `Jump`, `Attack`, `Death`, `Fly`).
- Cóc: chỉnh màu vật liệu sang cóc độc (lưng xanh lục đậm, đốm/ bụng vàng-tím) nếu cần — có thể làm ở Godot thay vì Blender.
- Xuất `assets/summons/toad.glb` và `assets/summons/eagle.glb`, rồi `godot --headless --import`.

## Việc 2 — Godot: gắn vào skill
Trong `prototype/vfx/skill_fx_kit.gd`:
- Mode `giant_toad` (`ranger_martial_2_08`, Cóc Độc Khổng Lồ): thay toàn bộ cóc dựng bằng code (`_build_giant_toad` …) bằng instance `assets/summons/toad.glb`, scale ~1.6. Phát `Jump` khi di chuyển/nhảy tới quái, `Attack` khi phun/phóng lưỡi, `Idle` lúc đứng. Giữ hiệu ứng độc đi kèm (giọt độc, vũng độc, lưỡi/phun độc) nếu đẹp. Có thể thêm viền phát sáng độc (rim/fresnel nhẹ) nhưng thân phải nhìn rõ là con cóc, KHÔNG biến thành bóng ma trong suốt.
- Mode `spirit_eagle` (`ranger_martial_1_08`, Đại Bàng Linh Hồn): thay đại bàng dựng bằng code bằng `assets/summons/eagle.glb`, phát `Fly` lặp, giữ quỹ đạo bay lượn rồi bổ nhào cũ. Tô màu linh hồn xanh lục/trắng (shader `fx_ghost` hoặc material phát sáng) nhưng vẫn đủ đục để thấy dáng chim; giữ vệt sáng theo sau.
- `companion_hawk` (Diều Hâu Đồng Hành) nếu đang dùng chung đại bàng code → cũng dùng `eagle.glb` nhỏ hơn (sải ~1.6 m), màu khác (nâu-vàng).
- Xoá code dựng cóc/đại bàng cũ không còn dùng.
- Animation: tìm `AnimationPlayer` trong instance (`find_children("*","AnimationPlayer")`), tên animation có thể có tiền tố — in ra để kiểm.

## Kiểm tra (bắt buộc)
- `godot --headless -s tools/skill_fx_kit_test.gd`
- `godot --headless -s tools/training_grounds_test.gd`
- Chụp TỪNG skill riêng, cả 2 góc (camera mặc định + `REVIEW_SIDE=1`):
  `perl -e 'alarm 600; exec @ARGV' godot --path . --resolution 1280x720 --script res://tools/_review_class_skill_frames.gd -- .plans/sm-shots/<id> ranger <id>`
  cho `ranger_martial_2_08`, `ranger_martial_1_08`, và skill dùng `companion_hawk`.
- XEM từng ảnh; chỉ ghi "đạt" khi người lạ nhìn ảnh camera mặc định gọi đúng "con cóc"/"con đại bàng", đầu hướng về quái, chân chạm đất (cóc).

Ghi kết quả (tiếng Việt, ≤ 30 dòng: đã làm gì, đường dẫn ảnh, đạt/chưa) vào `.plans/summon-models-result.md`.
