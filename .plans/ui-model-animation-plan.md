# Kế hoạch UI, model và animation

Cập nhật: 2026-11-27

## 1. Hướng hình ảnh

Giữ phong cách KayKit chibi low-poly, toon shader ba bậc, màu gỗ và giấy da cho UI, hiệu ứng ma pháp teal/gold/purple của Aether. Mọi asset mới phải đọc được ở camera 3/4 trên mobile và không làm scene vượt ngân sách draw call.

3D bổ sung sẽ ưu tiên ba cách:

1. Reuse model KayKit với vũ khí, texture, scale và pose khác nhau.
2. Ghép các prop KayKit thành biến thể NPC, quái và điểm tương tác.
3. Dựng mesh procedural nhỏ cho aura, rune, totem, projectile, trap và marker.

Asset raster mới dùng cho portrait, icon skill, map marker và texture fog. Asset gốc trong `res://assets` được giữ nguyên.

## 2. Model và nhân vật

### Nhân vật chơi được

| Class | Model | Vũ khí | Animation cần dùng |
|---|---|---|---|
| Rogue | `Rogue_Hooded.glb` | dagger, sword 1H, smoke bomb | melee, dodge, stealth, backstep |
| Knight | `Knight.glb` | sword 1H, shield | block, shield bash, heavy slash |
| Mage | `Mage.glb` | staff, wand, spellbook | cast, ranged, channel, hit |
| Ranger | `Ranger.glb` | bow, quiver | ranged attack, roll, charged shot |
| Barbarian | `Barbarian.glb` | axe 2H | heavy attack, leap, ground slam |

Nguồn hiện có:

- Model: `assets/kaykit/adventurers/characters/`.
- Vũ khí: `assets/kaykit/adventurers/props/`.
- Animation: `assets/kaykit/animations/Rig_Medium/`, bao gồm `CombatRanged`.

### NPC

- Eira dùng Mage với staff hoặc spellbook.
- Thợ rèn dùng Knight hoặc Barbarian với axe/anvil prop.
- Chủ shop dùng Ranger hoặc Rogue với túi, quầy và coin prop.
- Người dẫn đường dùng Ranger với lantern/quiver.
- Mỗi NPC có silhouette, màu áo và prop nghề riêng để nhận diện từ xa.

### Quái

- Skeleton Warrior: tank/melee, shield hoặc blade.
- Skeleton Minion: melee nhẹ, số lượng đông.
- Skeleton Rogue: flank, smoke, dash ngắn.
- Skeleton Mage: ranged projectile, area warning.
- Elite variant: đổi màu aura, thêm shoulder prop, vũ khí và effect rank.
- Champion variant: scale 1.15, silhouette lớn, banner/aura riêng, thanh máu dày hơn.

## 3. Bộ animation skill

### Pipeline chung

Mỗi skill cần một `SkillAction` data gồm:

- animation name
- wind-up
- active window
- recovery
- movement curve
- hitbox shape
- VFX start/impact/end
- camera shake
- cooldown và mana cost

Damage chỉ xảy ra trong active window. VFX và animation lấy cùng timestamp để tránh cảm giác hiệu ứng đi trước đòn đánh.

### Rogue

- KN1 Sao Rơi: crouch wind-up, jump chop, meteor trail, ground impact.
- KN2 Lốc Dao: chân trụ thấp, thân xoay liên tục, 3–4 blade orbit, vortex cone.
- Dodge: lean forward, foot dust, afterimage theo pose thật.
- Ultimate: spinning leap, sword rain, purple/gold pillar.

### Knight

- Shield Bash: đưa khiên lên, bước nặng, cone impact, stun ring.
- Guard Wall: hạ trọng tâm, shield aura, block flare khi đỡ đúng thời điểm.
- Breaker: nhấc kiếm hai tay, slam, armor crack effect.
- Ultimate: dựng khiên lớn và phản lại projectile trong vùng.

### Mage

- Fire Bolt: staff channel, projectile core, trail và impact burst.
- Frost Ring: cắm staff xuống đất, area circle, slow particles.
- Aether Beam: charge orb, beam giữ hướng, recoil khi kết thúc.
- Ultimate: constellation field, nhiều projectile rơi theo nhịp.

### Ranger

- Charged Shot: kéo dây cung, charge ring, mũi tên xuyên.
- Multi Shot: backstep, ba projectile lệch góc.
- Trap: cúi đặt bẫy, decal vòng, trigger burst.
- Ultimate: rain of arrows với vùng cảnh báo nhiều điểm.

### Barbarian

- Heavy Chop: wind-up dài, camera shake mạnh, ground crack.
- Leap Slam: gập gối, nhảy, bóng dưới chân, impact ring.
- Rage: đập ngực, aura ember, damage boost có thời lượng.
- Ultimate: spinning axe, shockwave hai lớp, knock-up.

## 4. Asset VFX và hình ảnh skill

### Asset có thể tái sử dụng

- Binbun BattleFX cho slash, swing, charge, shield.
- Binbun StylizedHitFX cho hit, impact, big impact.
- Binbun ElementalMagicFX cho cast, area, projectile.
- Binbun ElectricFX cho zap và lightning ball.
- Binbun StatusFX cho aura và trạng thái.

### Asset cần tạo bằng code/shader

- Ribbon trail bám mũi vũ khí.
- Rune circle có nhiều lớp xoay ngược chiều.
- Ground crack/decal và shockwave.
- Vortex cone cho KN2.
- Charge ring và telegraph vùng nguy hiểm.
- Rank aura cho quái elite/champion.
- Map fog noise và marker quest.

### Icon và portrait

- Mỗi skill class có icon riêng, cùng bố cục nhưng đổi silhouette và màu class.
- Portrait class render từ model KayKit trong SubViewport, nền có pattern class.
- Icon quái dùng silhouette đầu và màu rank.
- Icon NPC dùng nghề nghiệp, không dùng dấu hỏi chung cho mọi NPC.

## 5. UI cần nâng cấp

### HUD trong trận

- Quest container nằm bên trái, compact mặc định, có nút expand/collapse.
- Khi mở rộng, hiện mục tiêu, lý do, reward và khoảng cách.
- Action buttons bên phải hiển thị icon class, cooldown dạng số nguyên và progress arc.
- Thanh máu quái hiển thị rank color, level và status icon.
- Elite/champion có nameplate và aura khác nhau.

### Character select

- Carousel model 3D với preview animation và VFX signature.
- Class card có độ khó, vai trò, vũ khí, bốn skill bắt đầu.
- Nút xem skill tree mở canvas riêng.
- Background và màu accent đổi theo class.

### Skill tree

- Canvas node có đường nối, trạng thái locked/available/learned/maxed.
- Hover/tap node mở tooltip tác dụng, animation preview và prerequisite.
- Có nút reset preview, không reset gameplay nếu chưa xác nhận.
- Active skill hiển thị input, mana, cooldown và vai trò.

### Equipment

- Card slot có nhãn vai trò, icon lớn, rarity frame và item level.
- Khi chọn vật phẩm, highlight chỉ số thay đổi bằng mũi tên và màu.
- Preview model thay vũ khí/giáp ngay khi hover hoặc tap.
- Phần stats chia nhóm `Sinh tồn`, `Sát thương`, `Tiện ích` để giảm cảm giác bảng số dày.

### HUB map

- Map full world mở khi bấm nút bản đồ.
- Fog of war dùng texture noise alpha, vùng chưa mở giữ silhouette mờ.
- NPC quest marker `!`, trả quest `?`, hoàn thành tick.
- Marker shop, forge, save point, chest, dungeon và player dùng icon riêng.
- Quest marker trên map và marker ngoài world lấy cùng một model dữ liệu.

## 6. Animation implementation

1. Mở rộng `KayKitCharacter` để cache animation library ranged và expose `play_action()`.
2. Tạo `SkillAction` resource hoặc dictionary schema dùng chung cho mọi class.
3. Thêm state machine tối thiểu vào player để chặn input trong wind-up/recovery.
4. Dùng animation callback hoặc normalized time để phát hitbox/VFX.
5. Cho phép cancel hợp lệ từ recovery sang dodge ở những skill được thiết kế.
6. Bản sao afterimage lấy pose mesh hiện tại, không dùng sphere placeholder.
7. Thêm animation test riêng cho từng class và skill signature.

## 7. Hiệu năng mobile

- Tổng particle active trong encounter dưới 400.
- Không tạo ShaderMaterial mới mỗi frame.
- Cache material theo màu/class/rank.
- Model xa dùng visibility range và giảm cập nhật animation.
- UI map chỉ render marker đang nằm trong viewport.
- VFX one-shot tự giải phóng sau khi kết thúc.

## 8. Thứ tự triển khai

### U0 — Foundation

- Character profile và class data.
- Animation library ranged.
- SkillAction schema.
- Asset registry cho model, weapon, icon, portrait và VFX.

### U1 — Một class hoàn chỉnh

- Hoàn thiện Rogue từ chọn nhân vật đến HUD, skill tree và 3 skill signature.
- Thay placeholder skill VFX bằng animation-timed VFX.
- Chụp test frame đầu/giữa/cuối cho skill.

### U2 — NPC và quái biến thể

- Thêm Skeleton Mage, elite aura, champion nameplate.
- Thêm NPC nghề nghiệp bằng model/prop KayKit.
- Thêm rank bar và status marker.

### U3 — UI map và quest

- Map full world, fog, markers, quest panel expand/collapse.
- Đồng bộ marker với chapter state và save.

### U4 — Các class còn lại

- Knight, Mage, Ranger, Barbarian theo cùng pipeline.
- Mỗi class có ít nhất 3 active/passive nodes có tác dụng thật.

### U5 — Polish

- Portrait, icon, audio cue, camera shake, hit-stop và accessibility.
- Kiểm tra mobile, controller và hiệu năng.

## 9. Tiêu chí nghiệm thu

- Chọn class mới tạo đúng model, vũ khí, màu UI, skill tree và animation.
- Skill có wind-up, active window, recovery và VFX khớp nhau.
- Quái Normal/Elite/Champion nhìn và hành xử khác nhau.
- UI map hiển thị fog, NPC, quest marker và dungeon state đúng save.
- Quest panel không che action buttons và mở rộng/thu gọn ổn định.
- Smoke test cũ tiếp tục đạt, thêm test cho class profile, animation action, map markers và skill timing.

Danh sách roster quái mở rộng, asset strategy và registry dữ liệu chi tiết nằm trong phần 17–18 của `.plans/system-expansion-and-skill-tree.md`.
