# Mở rộng hệ thống game và cây kỹ năng

Cập nhật: 2026-11-27

Tài liệu này bổ sung cho `.plans/gameplay-story-direction.md`. Mục tiêu là biến prototype thành một action RPG có vòng lặp, build và lý do quay lại chơi, trong phạm vi phù hợp với game offline thiên về cốt truyện.

## 1. Nguyên tắc phạm vi

- Ưu tiên hệ thống làm thay đổi quyết định trong lúc chơi.
- Mỗi hệ thống phải gắn với khám phá, chiến đấu, tiến trình truyện hoặc chuẩn bị dungeon.
- Không thêm gacha, năng lượng chờ, battle pass hoặc hệ thống online vào vertical slice.
- Dữ liệu cân bằng nằm trong data/resource, không rải số liệu trong UI.
- Mỗi tính năng mới phải có trạng thái lưu, phản hồi HUD và test flow tương ứng.

## 2. Các lớp hệ thống cần bổ sung

### Lớp A — Vòng lặp nền tảng

1. **Chapter state**
   - `intro`
   - `quest_active`
   - `graveyard_clues_found`
   - `graveyard_cleared`
   - `return_to_eira`
   - `dungeon_unlocked`
   - `boss_cleared`

2. **Quest system**
   - Quest có id, mục tiêu, khu vực, điều kiện, phần thưởng, bước kế tiếp.
   - Có quest chính, quest phụ và mục tiêu khám phá.
   - HUD chỉ hiển thị một mục tiêu chính cùng một mục tiêu phụ để tránh nhiễu.

3. **World interaction**
   - Điểm tương tác gồm NPC, cổng, rương, điểm lưu, mảnh Aether và bảng manh mối.
   - Mỗi điểm tương tác có trạng thái trước/sau nhiệm vụ.
   - Cổng dungeon chỉ mở khi state cho phép, có phản hồi hình ảnh và âm thanh.

### Lớp B — Khám phá và phần thưởng

1. **Rương và vật phẩm ẩn**
   - Rương thường, rương nhiệm vụ và rương thử thách.
   - Rương chỉ mở một lần và lưu trạng thái.
   - Phần thưởng gồm vàng, quặng, vật phẩm, điểm kỹ năng hoặc mảnh lore.

2. **Manh mối và codex**
   - Nhặt mảnh Aether, ghi chép về Hải Đăng và nhật ký Eira.
   - Codex giải thích lore và có thể trao phần thưởng nhỏ khi hoàn thành bộ.

3. **Điểm lưu và điểm dịch chuyển**
   - Điểm lưu hồi HP/Mana, lưu game và làm mốc quay lại.
   - Điểm dịch chuyển chỉ mở sau khi người chơi đã tới nơi bằng đường bộ.

### Lớp C — Chiến đấu có chiều sâu

1. **Combat state rõ ràng**
   - Idle, Move, Attack, Recovery, Dodge, Skill, Hurt, Dead.
   - Mỗi đòn có wind-up, active frame, recovery và cancel rule.

2. **Telegraph và phản ứng**
   - Quái đánh gần có hướng đánh và vòng cảnh báo.
   - Quái đánh xa có đạn nhìn thấy được.
   - Đòn mạnh có vùng nguy hiểm và thời gian né rõ ràng.

3. **Hiệu ứng trạng thái tối thiểu**
   - Choáng ngắn, làm chậm, đẩy lùi, phá giáp.
   - Mỗi trạng thái có biểu tượng, màu và thời lượng rõ ràng.

4. **Encounter design**
   - Nhóm quái có vai trò tank, melee, ranged, support.
   - Encounter không chỉ tăng số lượng quái, mà thay đổi thứ tự ưu tiên mục tiêu.

### Lớp D — Tiến trình nhân vật

1. **Level và thuộc tính**
   - Giữ STR, VIT, INT, AGI hiện có.
   - Điểm thuộc tính tạo thay đổi dễ đọc, không cộng quá nhiều chỉ số phụ.

2. **Trang bị và rèn**
   - Vũ khí, giáp, phụ kiện có vai trò rõ.
   - Rèn tăng chỉ số ổn định, không phụ thuộc xác suất phá đồ trong vertical slice.
   - Mỗi mốc truyện có ít nhất một món đồ giải quyết thử thách sắp tới.

3. **Build identity**
   - Build Sao Rơi tập trung áp sát và sát thương mục tiêu đơn.
   - Build Lốc Xoáy tập trung AoE, đẩy lùi và kiểm soát vị trí.
   - Build Bước Bóng tập trung né, chí mạng và phản công.

## 3. Cây kỹ năng đề xuất

### Cấu trúc

Skill tree có một nút trung tâm và ba nhánh. Người chơi nhận 1 điểm kỹ năng mỗi cấp, mỗi nút có điều kiện mở khóa và tối đa 3 cấp trong vertical slice. Sau khi có đủ nội dung, có thể mở rộng lên 5 cấp.

```text
                         [Lữ Khách]
                              |
        [Sao Rơi] -------- [Aether] -------- [Bước Bóng]
             |                 |                   |
       [Mũi Sao]         [Lốc Xoáy]          [Mắt Ưng]
             |                 |                   |
       [Thiên Thạch]     [Kiếm Vòng]         [Phản Kích]
                              |
                       [Vũ Điệu Thiên Không]
```

### Nhánh 1 — Sao Rơi

| Nút | Loại | Tác dụng |
|---|---|---|
| Nhát Chém Sao Rơi | active | Lao tới mục tiêu và chém xuống |
| Mũi Sao | modifier | Tăng tầm lao, thêm xuyên mục tiêu đầu tiên |
| Thiên Thạch | modifier | Tạo vùng va chạm sau khi chạm đất |
| Sao Vỡ | modifier | Kẻ địch bị trúng chịu thêm sát thương chí mạng trong thời gian ngắn |

### Nhánh 2 — Lốc Xoáy

| Nút | Loại | Tác dụng |
|---|---|---|
| Lốc Xoáy Lưỡi Dao | active | Xoay quanh người, gây AoE và đẩy lùi |
| Kiếm Vòng | modifier | Thêm một lưỡi kiếm ma pháp bay quanh người |
| Tâm Lốc | modifier | Tăng bán kính và kéo nhẹ kẻ địch vào tâm |
| Gió Ngược | modifier | Khi kết thúc, tạo cú hất lùi lớn hơn và giảm sát thương nhận trong lúc xoay |

### Nhánh 3 — Bước Bóng

| Nút | Loại | Tác dụng |
|---|---|---|
| Bước Chân Bóng Tối | passive | Dodge để lại afterimage và tăng cửa sổ miễn nhiễm |
| Mắt Ưng | passive | Tăng chí mạng và tạo dấu mục tiêu khi chí mạng |
| Phản Kích | modifier | Né thành công hoàn lại một phần cooldown đòn áp sát |
| Bóng Săn Mồi | modifier | Đánh vào mục tiêu có dấu gây thêm sát thương |

### Nút trung tâm và chiêu cuối

- `Aether Resonance` là nút trung tâm, mở sau khi hoàn thành nhiệm vụ nghĩa địa.
- `Vũ Điệu Thiên Không` mở sau khi đạt cấp 3 và hoàn thành một nhánh active.
- Chiêu cuối có thể nâng theo ba hướng, thiên về phạm vi, số kiếm hoặc sát thương kết thúc.

## 4. Quy tắc mở khóa

- Nút đầu nhánh mở theo chapter hoặc cấp nhân vật.
- Nút modifier yêu cầu nút cha đạt cấp 1.
- Nút cuối nhánh yêu cầu hai nút cha đạt cấp 2.
- Không cho cộng điểm vào nút bị khóa mà không giải thích lý do.
- UI phải vẽ đường nối giữa các nút và đổi màu đường khi nút cha đã mở.
- Tooltip phải hiển thị điều kiện, tác dụng hiện tại và thay đổi ở cấp tiếp theo.

## 5. Dữ liệu kỹ thuật cần đổi

### Skill definition

Mỗi skill cần thêm:

- `tree_branch`
- `parent_ids`
- `required_level`
- `required_chapter_state`
- `max_level`
- `tags`
- `modifiers`
- `ui_position`

### CharacterStats

- Đổi `skill_levels` thành dictionary vẫn tương thích với save cũ.
- Thêm kiểm tra prerequisite trong `can_upgrade_skill`.
- Lưu tree version để cập nhật dữ liệu mà không làm hỏng save.
- Có hàm `respec_skill_tree` dùng vật phẩm hoặc tính năng respec sau này.

### UI

- Tab Kỹ năng chuyển từ danh sách dọc sang canvas tree có zoom nhẹ và kéo ngang.
- Nút active hiển thị input, Mana, cooldown và vai trò.
- Nút passive hiển thị chỉ số được thay đổi.
- Trạng thái locked, available, learned, maxed dùng bốn kiểu hiển thị khác nhau.

## 6. Roadmap triển khai

### S0 — Chốt hệ thống

- Tạo data model cho chapter state, quest và skill node.
- Chuyển các con số skill hiện có vào dữ liệu.
- Viết test prerequisite và save migration.

### S1 — Làm cây kỹ năng chạy được

- Giữ API `skill_level`, `can_upgrade_skill`, `upgrade_skill` cho caller cũ.
- Thêm parent requirement và branch metadata.
- Render tree tối thiểu trong tab Kỹ năng.
- Cho KN1 và KN2 có ít nhất hai modifier thực sự thay đổi gameplay.

### S2 — Bổ sung vòng lặp game

- Quest state và objective marker.
- Rương, manh mối, điểm lưu và cổng dungeon.
- Reward theo mốc truyện.
- Flow test từ nhận nhiệm vụ đến mở dungeon.

### S3 — Combat và encounter

- State machine combat.
- Quái ranged/support.
- Status effect tối thiểu.
- Boss hai phase.

### S4 — Polish và kiểm thử

- VFX bám đúng active frame.
- Âm thanh phản hồi cho skill, rương, level up và unlock node.
- Test save/load, UI mobile, controller và hiệu năng.

## 7. Tiêu chí hoàn thành bản đầu

- Người chơi có thể nhận ra mình đang theo build nào sau 3–5 điểm kỹ năng.
- Nâng một nút làm thay đổi hành vi hoặc nhịp chiến đấu, không chỉ đổi số sát thương.
- Một lượt chơi từ Eira đến dungeon có ít nhất ba quyết định chiến đấu và hai quyết định build.
- Quest, reward, equipment và skill tree cùng dùng một tiến trình chương.
- Save cũ không mất cấp, thuộc tính, item hoặc skill hiện có.
- Smoke test cũ tiếp tục đạt, thêm test cho prerequisite, tree state và flow nhiệm vụ.

## 8. Thứ tự ưu tiên thực tế

1. Chapter state + quest data.
2. Skill tree data model tương thích save cũ.
3. Hai nhánh KN1/KN2 với modifier có tác dụng thật.
4. Objective marker, rương, điểm lưu và dungeon gate.
5. Encounter mới và boss.
6. UI tree hoàn chỉnh, VFX và âm thanh theo active frame.

## 9. Chọn nhân vật khi bắt đầu

### Mục tiêu

Người chơi chọn nhân vật trước khi vào chương 1. Lựa chọn này quyết định model, vũ khí khởi đầu, chỉ số nền, bộ kỹ năng và cách xử lý encounter. Không biến lựa chọn thành skin đổi màu.

### Nhân vật và asset hiện có

| Nhân vật | Vai trò | Model | Vũ khí | Nhịp chơi |
|---|---|---|---|---|
| Lữ Khách / Rogue | áp sát, chí mạng, né | `assets/kaykit/adventurers/characters/Rogue_Hooded.glb` | `dagger.gltf` hoặc `sword_1handed.gltf` | đánh nhanh, đánh dấu mục tiêu, phản kích |
| Hiệp Sĩ | chống chịu, phá giáp | `Knight.glb` | `sword_1handed.gltf` + `shield_round.gltf` | đỡ đòn, phản đòn, giữ vị trí |
| Pháp Sư | phép tầm xa, kiểm soát | `Mage.glb` | `staff.gltf` hoặc `spellbook_open.gltf` | tích tụ phép, vùng ảnh hưởng, làm chậm |
| Cung Thủ | tầm xa, đặt bẫy | `Ranger.glb` | `bow.gltf` + `arrow_bow.gltf` | giữ khoảng cách, đánh dấu, bắn xuyên |
| Cuồng Chiến | sát thương cận chiến, cuồng nộ | `Barbarian.glb` | `axe_2handed.gltf` | đổi HP lấy sát thương, đòn nặng, hất tung |

### Flow chọn nhân vật

1. Màn hình mở đầu hiển thị năm nhân vật theo hàng ngang hoặc carousel.
2. Mỗi thẻ có model 3D đang Idle, tên, vai trò, độ khó và ba thanh mô tả `Cận chiến`, `Tầm xa`, `Độ khó`.
3. Bên phải hiển thị bốn kỹ năng bắt đầu và một đoạn mô tả lối chơi.
4. Nút `Xem cây kỹ năng` mở preview tree riêng của nhân vật.
5. Nút `Bắt đầu chương 1` tạo profile mới với `character_id`.
6. Sau khi bắt đầu, nhân vật được khóa trong profile vertical slice. Đổi nhân vật là tạo profile mới, tránh làm save bị nhập nhằng.

### Asset hình ảnh cần chuẩn bị

- Portrait 2D của từng nhân vật để dùng trong chọn nhân vật, hội thoại và HUD.
- Icon vũ khí, icon bốn kỹ năng bắt đầu và biểu tượng vai trò.
- Nền preview khác nhau theo vai trò, ví dụ bụi sao, vòng lửa, rune băng hoặc bóng lá.
- VFX preview chạy ngắn 1.5–2 giây khi người chơi chọn thẻ.
- Nếu chưa có portrait vẽ tay, render model KayKit trong SubViewport với pose riêng và nền màu theo class.

## 10. Bộ kỹ năng riêng theo nhân vật

Mỗi nhân vật có một tree riêng, dùng chung schema nhưng khác node, màu, animation và VFX.

### Rogue — Bóng Lam Vụ

- Nhánh `Sao Rơi`: dash slash, meteor, execute.
- Nhánh `Lốc Dao`: spin AoE, blade orbit, kéo mục tiêu.
- Nhánh `Bước Bóng`: afterimage, chí mạng, hoàn cooldown khi né.
- Màu hình ảnh: teal, trắng sao, tím tối.
- Asset/VFX: dagger, smoke bomb, slash ribbon, afterimage, star projectile.

### Knight — Khiên Aether

- Nhánh `Thành Lũy`: block, shield bash, giảm sát thương.
- Nhánh `Phá Giáp`: heavy slash, armor break, stagger.
- Nhánh `Lời Thề`: bảo vệ, hồi phục khi đỡ đòn, taunt.
- Màu hình ảnh: vàng đồng, xanh thép, trắng sáng.
- Asset/VFX: sword, shield, guard ring, stone impact, gold barrier.

### Mage — Tàn Lửa Hải Đăng

- Nhánh `Tinh Hỏa`: fire bolt, burn, meteor.
- Nhánh `Băng Kính`: slow, ice zone, freeze ngắn.
- Nhánh `Aether Pulse`: chain spell, mana shield, reset kỹ năng khi hạ mục tiêu.
- Màu hình ảnh: cam lửa, xanh băng, tím Aether.
- Asset/VFX: staff, spellbook, elemental projectile, area shader, beam.

### Ranger — Mũi Tên Sao

- Nhánh `Xạ Kích`: charged shot, pierce, weak-point damage.
- Nhánh `Bẫy Rừng`: snare, poison, trap chain.
- Nhánh `Gió Lam`: dash backward, multi-shot, speed buff.
- Màu hình ảnh: xanh lá, vàng nhạt, cyan.
- Asset/VFX: bow, arrows, quiver, ground trap, leaf trail.

### Barbarian — Nộ Đất Nung

- Nhánh `Cuồng Nộ`: rage meter, heavy hit, damage scaling theo HP thiếu.
- Nhánh `Địa Chấn`: ground slam, knock-up, shockwave.
- Nhánh `Da Thép`: armor, poise, giảm stagger.
- Màu hình ảnh: đỏ đất nung, cam nóng, nâu sẫm.
- Asset/VFX: two-handed axe, dust burst, ground crack, ember particles.

## 11. Cấp bậc và sức mạnh quái

### Cấp quái

Mỗi quái có `level`, `rank`, `role` và `elite_modifiers`.

| Rank | Dấu hiệu | HP | Sát thương | EXP | Vai trò |
|---|---|---:|---:|---:|---|
| Normal | thanh máu thường | 1.0x | 1.0x | 1.0x | quái nền |
| Veteran | viền bạc, tên rõ | 1.8x | 1.35x | 1.8x | quái có kỹ năng phụ |
| Elite | viền vàng, aura | 3.2x | 1.8x | 3.5x | mini encounter |
| Champion | biểu tượng riêng | 5.0x | 2.4x | 6.0x | thử thách khu vực |
| Boss | thanh boss nhiều lớp | theo phase | theo phase | phần thưởng chương | boss |

### Công thức sức mạnh

```text
level_scale = 1 + 0.12 * (enemy_level - 1)
hp = base_hp * level_scale * rank_hp_multiplier
attack = base_attack * (1 + 0.09 * (enemy_level - 1)) * rank_attack_multiplier
defense = base_defense + 1.5 * (enemy_level - 1)
```

Elite không chỉ là số máu lớn. Mỗi elite nhận 1–2 modifier như `Nhanh`, `Khiên`, `Độc`, `Gọi viện`, `Nổ khi chết` hoặc `Hút Aether`.

### Quy tắc khu vực

- Mỗi khu vực có khoảng cấp đề xuất, ví dụ Rừng Lam Vụ 1–3, Nghĩa địa 2–4, Dungeon 3–5.
- Quái xuất hiện trong khoảng cấp của khu vực, có thể cộng hoặc trừ 1 cấp để encounter không lặp lại.
- Boss luôn có cấp cố định theo chapter và không tự tăng vô hạn theo người chơi.

## 12. Level và EXP chi tiết

### EXP cần cho cấp tiếp theo

Dùng đường cong tăng dần, dễ đọc trong 10 cấp đầu:

```text
xp_to_next(level) = round(90 + 42 * level + 12 * level * level)
```

Ví dụ:

| Cấp | EXP cần |
|---:|---:|
| 1 → 2 | 144 |
| 2 → 3 | 222 |
| 3 → 4 | 324 |
| 4 → 5 | 450 |
| 5 → 6 | 600 |
| 6 → 7 | 774 |
| 7 → 8 | 972 |
| 8 → 9 | 1,194 |
| 9 → 10 | 1,440 |

### EXP nền của quái

```text
base_enemy_exp = round(24 + 8 * enemy_level + 3 * enemy_level * enemy_level)
rank_exp = [1.0, 1.8, 3.5, 6.0]
```

### Giảm EXP theo chênh lệch cấp

Đặt `delta = player_level - enemy_level`.

```text
delta <= 0  -> 100%
delta == 1  -> 90%
delta == 2  -> 75%
delta == 3  -> 55%
delta == 4  -> 35%
delta == 5  -> 20%
delta >= 6  -> 10%
```

```text
final_exp = max(1, round(base_enemy_exp * rank_exp * level_penalty * party_or_bonus_multiplier))
```

Quái cao hơn người chơi không bị phạt EXP. Khi `enemy_level > player_level`, người chơi nhận 100% và có thể nhận thêm bonus nhỏ ở mốc chênh lệch 2 cấp để khuyến khích mạo hiểm.

### Level reward

- Mỗi cấp: 5 điểm thuộc tính và 1 điểm skill tree.
- Cấp 2: mở nhánh phụ class.
- Cấp 3: mở skill signature hoặc ultimate.
- Cấp 5: mở modifier cuối nhánh trong vertical slice.
- Level up hồi đầy HP/Mana chỉ ở mốc truyện hoặc điểm lưu, tránh biến giao tranh thành nút hồi máu miễn phí.

### Chống farm quái yếu

- EXP giảm theo bảng chênh lệch cấp.
- Quái respawn trong vùng đã dọn có timer dài hơn và giảm loot.
- Mỗi ngày chơi không có reset online. Đây là game offline nên chống farm chỉ nhằm giữ nhịp tiến trình, không khóa người chơi.

## 13. HUB map chi tiết

### Mở bản đồ

- Nút `Bản đồ` trên HUD mở một panel toàn màn hình có thể đóng bằng nút hoặc phím Tab.
- Map hiển thị toàn bộ world layout, nhưng vùng chưa khám phá phủ sương mù.
- Sương mù không chỉ là lớp đen. Dùng texture noise alpha, viền mềm và silhouette địa hình mờ để giữ cảm giác bản đồ thật.
- Khu vực được mở khi người chơi bước qua cổng, nhìn thấy điểm cao hoặc hoàn thành mốc truyện.
- Save lưu `discovered_regions`, `visited_points` và `map_markers`.

### Marker trên map

| Marker | Hiển thị |
|---|---|
| Người chơi | mũi tên xoay theo hướng nhân vật |
| Eira / NPC chính | portrait nhỏ hoặc icon riêng |
| NPC có nhiệm vụ | dấu `!` vàng nhấp nháy |
| NPC đang chờ trả nhiệm vụ | dấu `?` xanh |
| NPC đã hoàn thành | dấu tick nhỏ, độ sáng thấp |
| Quest chính | đường vàng đứt đoạn tới mục tiêu |
| Quest phụ | đường xanh lam |
| Cổng dungeon | biểu tượng cổng, khóa hoặc mở |
| Điểm lưu | lửa trại / tinh thể |
| Rương chưa mở | rương vàng |
| Rương đã mở | rương xám mờ |
| Shop / Forge | icon túi và búa |

Marker trong HUD thế giới và marker trên map dùng cùng một nguồn dữ liệu. Khi NPC có nhiệm vụ mới, cả icon trên đầu NPC, marker minimap và marker world map cập nhật cùng lúc.

### Cấu trúc HUB

- Trung tâm là làng và quảng trường.
- Phía đông bắc là nghĩa địa Lam Vụ.
- Phía bắc là cổng dungeon Hải Đăng.
- Phía tây là shop và lò rèn.
- Phía nam là đường trở về điểm rơi của Lữ Khách.
- Mỗi khu vực có tên, cấp đề xuất, tiến độ khám phá và một màu nền bản đồ riêng.

## 14. Container nhiệm vụ bên trái

- Quest tracker chuyển sang cạnh trái màn hình để không cạnh tranh với action buttons bên phải.
- Trạng thái mặc định là compact, hiển thị icon quest, tên ngắn, tiến độ và một nút mũi tên.
- Bấm vào mở rộng thành panel có mục tiêu, lý do, phần thưởng đã biết và khoảng cách tới điểm đến.
- Bấm lần nữa thu gọn, trạng thái được giữ khi mở map hoặc đổi khu vực.
- Chỉ một quest chính được mở rộng tự động khi có mục tiêu mới.
- Khi quest hoàn thành, panel đổi sang màu xanh/vàng, hiện nút `Quay về Eira` hoặc `Nhận thưởng`.
- Quest phụ nằm trong nhóm thu gọn bên dưới, không chiếm cùng mức chú ý với quest chính.

## 15. Asset và hình ảnh cần bổ sung

### Có thể dùng ngay từ repository

- Nhân vật: các file `*.glb` trong `assets/kaykit/adventurers/characters/`.
- Vũ khí: dagger, sword, axe, bow, staff, spellbook, shield trong `assets/kaykit/adventurers/props/`.
- Quái: Warrior, Minion, Rogue, Mage trong `assets/kaykit/skeletons/characters/`.
- Vũ khí quái: blade, axe, crossbow, staff, shield trong `assets/kaykit/skeletons/props/`.
- VFX: Binbun VFX Vol 2 cho elemental, impact, battle, electric và status effects.

### Cần tạo thêm bằng code hoặc render

- Portrait nhân vật và portrait NPC.
- Icon rank quái normal/veteran/elite/champion/boss.
- Map texture nền, noise fog và icon marker.
- Skill icon riêng cho từng class, tránh dùng chung icon generic.
- VFX preview card trong màn hình chọn nhân vật.
- Aura và health bar riêng cho elite/boss.

## 16. Thứ tự triển khai mới

1. Character profile và màn hình chọn nhân vật.
2. Skill data theo class, tree prerequisite và save migration.
3. Level curve, EXP penalty và enemy rank data.
4. HUB map, fog of war, marker NPC/quest và quest panel bên trái.
5. Quest/chapter state nối với Eira, dungeon gate và reward.
6. Thay combat runtime theo class và bộ animation tương ứng.
7. VFX, portrait, icon và polish hình ảnh.

## 17. Mở rộng roster quái

Bốn skeleton chỉ nên là một họ quái trong khu nghĩa địa. Roster vertical slice nên có ít nhất 12 archetype và 20 biến thể nhìn thấy được.

### Họ Undead — Nghĩa địa Lam Vụ

1. **Bone Grunt** — melee cơ bản, dùng Skeleton Minion và blade ngắn.
2. **Bone Guard** — tank, Warrior + shield, block phía trước.
3. **Bone Rogue** — flank, Rogue + axe, dash ngắn và smoke.
4. **Bone Archer** — ranged, dùng Rogue/Minion + bow skeleton, bắn cảnh báo đường thẳng.
5. **Bone Mage** — ranged magic, Mage + staff, area curse.
6. **Grave Hound** — procedural quadruped từ bone pieces, lao tới rồi quay về.
7. **Ribcage Swarm** — nhóm xương nhỏ ghép từ `ribcage`, ưu tiên số lượng.
8. **Gravekeeper Elite** — Warrior scale lớn, shield vàng, summon Bone Grunt.

### Họ Lam Vụ — Rừng và vùng ngoài làng

9. **Moss Spriggan** — procedural plant creature từ bush, trunk và crystal, root slow.
10. **Thorn Crawler** — low-poly creature ghép từ rock, branch và leaf, trap trên mặt đất.
11. **Aether Mote** — orb bay bằng mesh sphere + particle, teleport ngắn và bắn zap.
12. **Mist Stalker** — silhouette Rogue recolor, tàng hình trong fog, đánh dấu người chơi.
13. **Wild Boar** — procedural capsule/body với tusk prop, charge.
14. **Lantern Wisp** — lantern prop bay, heal support cho quái gần đó.

### Họ Dungeon — Hầm Hải Đăng

15. **Aether Turret** — tháp crystal procedural, bắn projectile theo nhịp.
16. **Stone Sentinel** — ghép pillar, shield và dungeon wall fragment, slam AoE.
17. **Cursed Knight** — Knight recolor với sword_shield dungeon, guard và counter.
18. **Chain Warden** — Barbarian/Knight scale lớn, vùng xích kéo người chơi.
19. **Void Caster** — Mage + DarkMagicFX, teleport và projectile.
20. **Aether Colossus** — boss chapter 1, ghép sentinel body, crystal core và banner.

### Biến thể theo rank

Mỗi archetype có thể tạo nhiều variant mà không cần model mới:

- **Normal**: màu vật liệu nền, không aura.
- **Veteran**: texture tint, vũ khí khác, thêm một skill.
- **Elite**: aura màu rank, phụ kiện silhouette, modifier combat.
- **Champion**: scale, nameplate riêng, hai modifier và drop riêng.
- **Boss**: mesh phụ, core phát sáng, phase VFX, thanh máu nhiều lớp.

### Registry dữ liệu quái

Mỗi loại quái cần khai báo:

- `id`, `family`, `role`, `model_scene`, `weapon_scene`, `texture_tint`
- `level_range`, `rank`, `hp_base`, `attack_base`, `defense_base`, `exp_base`
- `skills`, `telegraph_style`, `loot_table`, `arena_behavior`
- `elite_modifiers`, `boss_phases`, `portrait/icon`

Prototype enemy hiện tại sẽ chuyển dần từ các giá trị hardcode sang registry này. API `take_damage`, `damage_number` và `defeated` được giữ để không phá combat/UI hiện có.

### Asset strategy

- Skeleton body dùng làm base cho undead, elite và Cursed Knight.
- Adventurer body dùng làm base cho humanoid enemy, NPC và boss silhouette.
- Halloween bone, skull, coffin, shrine và tree dead dùng cho undead props, nest, trap và boss arena.
- Dungeon pillar, shield, sword, torch, crystal-like resource và banner dùng cho construct/dungeon family.
- Forest bush, rock, tree và resource chunk dùng cho procedural plant/rock creatures.
- Orb, rune, crystal core và aura dựng bằng mesh/shader trong `prototype/vfx/`.
- Các model mới cần có icon silhouette để map, health bar và codex nhận diện được.

## 18. Tài liệu roster và kiểm thử

- Tạo `data/enemies/` hoặc registry tương đương, mỗi archetype có fixture test.
- Mỗi khu vực có bảng encounter gồm đội hình, cấp, rank và mục tiêu dạy người chơi.
- Test phải xác nhận model, animation, telegraph, loot và EXP multiplier của từng rank.
- Capture test chụp một frame idle, wind-up, active và death cho từng họ quái.
- Mục tiêu đầu tiên là 8 archetype khác hành vi trong vertical slice. 20 variant hoàn thiện theo từng chapter.

## 17. Tiêu chí nghiệm thu

- Tạo profile mới, chọn class và vào chương 1 với đúng model, vũ khí, chỉ số và skill tree.
- Hai profile khác class có cách đánh và bộ skill khác nhau.
- Quái cùng một khu vực có cấp, rank, modifier và phần thưởng hợp lý.
- EXP cấp tiếp theo tăng theo level và EXP quái thấp cấp giảm theo bảng chênh lệch.
- Mở map thấy toàn world, vùng chưa khám phá có fog, NPC/quest marker đúng trạng thái.
- Quest panel bên trái mở rộng/thu gọn được và không che joystick/action buttons.
- Save/load giữ đúng class, tree, level, EXP, map discovery, quest state và rank reward.
