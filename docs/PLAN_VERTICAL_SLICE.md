# Plan kỹ thuật — Vertical Slice

> Action RPG thế giới mở (dạng vùng nối nhau), offline, nặng cốt truyện.
> Godot 4.7 · renderer Mobile · màn hình ngang · iOS + Android.
> Trạng thái: **chờ duyệt**. Chưa code phần nào trong plan này.

---

## 1. Mục tiêu của slice

Khoảng **30 phút chơi** hoàn chỉnh, chạy được trên điện thoại Android thật:

- Thị trấn hub thu nhỏ: 3–4 NPC, 1 cửa hàng, 1 lò rèn.
- **Vùng 1 – Rừng Lam Vụ**, khoảng 150×150m: quái lang thang, rương, 1 điểm dịch chuyển nhanh, 1 nhiệm vụ phụ.
- **1 dungeon chính**: 5–7 phòng, kết thúc bằng 1 boss.
- 4–5 loại quái thường và 1 boss.
- 1 loại vũ khí (kiếm), có đủ bộ chiêu.
- Cốt truyện chương 1 gồm hội thoại, 1–2 cutscene dựng trong engine và 1 tranh minh hoạ tĩnh.
- Túi đồ, trang bị, lên cấp, lưu/tải game.

**Tiêu chí "xong":** một người lạ chơi từ đầu đến khi hạ boss mà không cần hướng dẫn. Game chạy **≥ 50 fps** trên máy Android tầm trung. Không crash, không mất save.

---

## 2. Quyết định kỹ thuật chính

| Hạng mục | Lựa chọn | Lý do |
|---|---|---|
| Camera | 3/4 cố định, nghiêng ~50°, đi theo có làm mượt. Mỗi khu vực có thể chỉnh độ gần/xa riêng | Hợp cả vùng mở lẫn dungeon, rẻ về hiệu năng |
| Nhân vật | `CharacterBody3D` + state machine (Idle/Move/Attack/Dodge/Skill/Hurt/Dead) | Kiểm soát chính xác, dễ debug |
| Animation | `AnimationTree` dùng chung một skeleton cho mọi nhân vật hình người | Một bộ animation dùng cho tất cả |
| Combat | Hitbox/Hurtbox bằng `Area3D`. Thông số mỗi đòn khai báo trong `AttackData` (Resource) | Cân bằng game bằng file dữ liệu, không phải sửa code |
| AI quái | State machine + `NavigationAgent3D` trên `NavigationRegion3D` đã bake | Có sẵn trong Godot, đủ nhẹ cho mobile |
| Dữ liệu game | Item, quái, nhiệm vụ, loot table là `Resource` (`.tres`) | Sửa trực tiếp trong editor, có kiểm tra kiểu |
| Hội thoại | **Dùng lại** runner JSON đã có (đã chạy qua test), chuyển thành overlay hiện đè lên gameplay | Không phụ thuộc plugin ngoài |
| Chuyển vùng | Mỗi vùng/dungeon là một scene riêng, nạp nền bằng `ResourceLoader.load_threaded_request` kèm màn hình loading | Giữ RAM thấp, đúng với kiểu "vùng nối nhau" |
| Lưu game | JSON có đánh số phiên bản. Tự lưu khi chuyển vùng, khi ngồi ở điểm lưu và khi app chạy nền | Không cần server |
| Shader | Một toon shader dùng chung: ramp 3 bậc, rim light, màu lấy từ texture palette | Ghép asset nhiều nguồn mà vẫn đồng bộ |
| Điều khiển | Joystick ảo tự viết (multi-touch) + nút Đánh/Né/Kỹ năng ×2/Ulti, tự nhắm mục tiêu gần nhất | Bắt buộc với game mobile |

### Ngân sách hiệu năng (đo trên máy thật từ tuần đầu)
- Mục tiêu 60 fps, tối thiểu 30 fps (có tuỳ chọn "Tiết kiệm pin").
- Dưới 200k tam giác trên màn hình, dưới 300 draw call.
- 1 `DirectionalLight3D` có bóng, khoảng cách bóng ngắn. Ánh sáng tĩnh bake bằng `LightmapGI`.
- Cây cỏ vẽ bằng `MultiMeshInstance3D`, vật thể xa ẩn bằng `visibility_range`.
- Không dùng post-process nặng (SSAO, SSR, volumetric fog).

---

## 3. Nguồn asset

| Loại | Nguồn | License |
|---|---|---|
| Nhân vật + animation | Quaternius (Universal Animation Library, RPG Characters), Mixamo | CC0 / miễn phí dùng trong game |
| Môi trường | Quaternius, Kenney (Fantasy Town, Nature Kit) | CC0 |
| Môi trường bổ sung (tuỳ chọn) | Synty POLYGON | Trả phí, **cần đọc EULA về Godot trước khi mua** |
| SFX | Freesound (chỉ lấy CC0), Kenney Audio | CC0 |
| Nhạc | Tạm dùng nhạc CC0. Sau này thuê làm hoặc mua license | — |
| Portrait hội thoại | Placeholder vector đã có. **Thuê hoạ sĩ ở giai đoạn sau slice** | — |

Mọi asset bên thứ ba được ghi vào `CREDITS.md` ngay khi thêm vào project.

---

## 4. Cấu trúc thư mục

```
res://
├── autoload/          GameState, Router, AudioManager, EventBus, SaveSystem
├── core/              GameData, các class tiện ích, state machine dùng chung
├── data/
│   ├── items/         *.tres (ItemData)
│   ├── enemies/       *.tres (EnemyData)
│   ├── quests/        *.tres (QuestData)
│   ├── loot/          *.tres (LootTable)
│   └── story/         *.json (kịch bản hội thoại)
├── actors/
│   ├── player/        player.tscn, states/, abilities/
│   ├── enemies/       base_enemy.tscn, slime/, wolf/, boss_guardian/...
│   └── npc/
├── combat/            hitbox, hurtbox, attack_data, damage_number, hit_stop
├── world/
│   ├── hub/           thị trấn
│   ├── zone_forest/   vùng 1
│   ├── dungeon_01/    các phòng + boss
│   └── shared/        waypoint, rương, cửa, điểm lưu, trigger
├── ui/
│   ├── theme/         (đã có)
│   ├── hud/           thanh máu, joystick, nút kỹ năng, minimap
│   ├── menus/         túi đồ, trang bị, nhiệm vụ, bản đồ, cài đặt
│   └── dialogue/      overlay hội thoại (chuyển từ story_scene)
├── shaders/           toon.gdshader, sky (đã có)
├── assets/            models/, textures/, audio/, fonts/ (đã có)
└── tools/             smoke test, chụp màn hình, build theme
```

**Bản nháp hiện có:**
- Giữ: autoload, theme, `SafeArea`, `ModalPopup`, `SettingsPanel`, `VectorIcon`, shader trời, runner hội thoại.
- Bỏ: sảnh gacha (`scenes/home`) và màn chọn chương (`scenes/chapter`).

---

## 5. Lộ trình (milestone)

Ước tính tính theo **làm toàn thời gian**. Nếu làm bán thời gian thì nhân khoảng ×2.

### M0 — Dọn nền và build thử lên máy *(2–3 ngày)*
- Xoá sảnh gacha. Tổ chức lại thư mục theo mục 4. Thêm `EventBus`.
- Cài export template, Android SDK, tạo debug keystore.
- **Xong khi:** một scene 3D trống chạy được trên điện thoại thật qua one-click deploy.

### M1 — Di chuyển và camera *(4–5 ngày)*
- Joystick ảo, nhân vật chạy/né trên địa hình greybox, camera đi theo.
- Toon shader v1 + 1 nhân vật Quaternius đã gắn animation.
- **Xong khi:** di chuyển "cảm giác tốt" trên điện thoại, đạt 60 fps.

### M2 — Combat cốt lõi *(1–1,5 tuần)*
- Combo 3 đòn, né có khung bất tử, 2 kỹ năng hồi chiêu, 1 chiêu cuối.
- Hitbox/Hurtbox, `AttackData`, tự nhắm, hit-stop, rung camera, số sát thương.
- **Xong khi:** đánh hình nộm thấy "đã tay".

### M3 — Quái và AI *(1,5 tuần)*
- `BaseEnemy` + state machine: tuần tra → đuổi → báo trước đòn → tấn công → choáng → chết.
- 4 loại quái: cận chiến, đánh xa, lao tới, tanky. Mỗi loại có 1–2 biến thể màu.
- **Xong khi:** đánh nhóm 3–5 quái mà vẫn đọc được tình huống và né được.

### M4 — Vùng Rừng Lam Vụ *(2 tuần)*
- Greybox → dựng bằng kit asset → bake ánh sáng → bake navmesh → rải cây cỏ bằng MultiMesh.
- Rương, waypoint, điểm lưu, chu kỳ ngày đêm (dùng lại shader trời).
- **Xong khi:** đi khám phá hết vùng mất khoảng 10 phút, fps đạt ngân sách.

### M5 — Hệ thống RPG + HUD *(1,5–2 tuần)*
- Chỉ số, lên cấp, cây kỹ năng nhỏ.
- `ItemData`, túi đồ, trang bị (vũ khí, giáp, 2 phụ kiện), loot table, rèn nâng cấp.
- HUD (máu, năng lượng, kỹ năng, minimap đơn giản) và các menu.
- **Xong khi:** hạ quái → rơi đồ → mặc vào → chỉ số thay đổi đúng.

### M6 — Hub, NPC, nhiệm vụ, cốt truyện *(1,5 tuần)*
- Thị trấn nhỏ, NPC có hội thoại, cửa hàng.
- `QuestData`: các loại mục tiêu giết / nhặt / nói chuyện / đến nơi.
- Overlay hội thoại, 1–2 cutscene dựng trong engine (viền đen, camera cận), 1 tranh tĩnh.
- **Xong khi:** chuỗi nhiệm vụ chính chương 1 chơi được từ đầu đến cửa dungeon.

### M7 — Dungeon và boss *(2 tuần)*
- 5–7 phòng, cửa khoá đến khi dọn sạch phòng, 1 câu đố đơn giản, 1 phòng phần thưởng.
- Boss có 2 phase, mỗi phase 3–4 đòn có báo trước.
- **Xong khi:** hạ được boss, cutscene kết chương chạy và lưu tiến trình.

### M8 — Hoàn thiện vòng chơi *(1 tuần)*
- Màn tiêu đề, menu tạm dừng, cài đặt (âm thanh, chất lượng đồ hoạ, rung), màn hình loading.
- Kiểm tra lưu/tải ở mọi điểm, tự lưu khi app chạy nền.
- **Xong khi:** chơi từ đầu đến cuối, tắt app giữa chừng, mở lại vẫn chơi tiếp đúng chỗ.

### M9 — Tối ưu và kiểm thử trên máy *(1 tuần)*
- Profiling trên máy tầm trung và máy yếu, preset đồ hoạ Thấp/Trung/Cao.
- Gắn sẵn chỗ cho IAP "mở khoá bản đầy đủ" (chưa nối store).
- Build iOS chạy thử trên iPhone qua Xcode.
- **Xong khi:** đạt toàn bộ tiêu chí "xong" ở mục 1.

**Tổng:** khoảng **12–14 tuần** toàn thời gian.

---

## 6. Rủi ro và cách giảm

| Rủi ro | Cách giảm |
|---|---|
| Combat trên cảm ứng không đã tay | Ưu tiên M1–M2, test trên máy thật mỗi tuần, có tự nhắm |
| Asset nhiều nguồn trông lệch nhau | Ép một toon shader + một palette, đổi màu trước khi dùng |
| Hiệu năng tụt khi vùng đông | Đo fps từ M1. Đặt ngân sách cứng, có preset đồ hoạ |
| Phình phạm vi | Ngoài danh sách mục 1 thì ghi vào backlog, không làm trong slice |
| Animation retarget lỗi | Chọn một skeleton chuẩn (Quaternius) từ M1, mọi animation đều retarget về skeleton đó |

---

## 7. Cần chuẩn bị từ phía bạn
- 1 điện thoại Android để test (bật Developer Options + USB debugging).
- Nếu cần build iOS: iPhone + Xcode. Tài khoản Apple Developer chỉ cần khi lên TestFlight/store.
- Blender 4.x (miễn phí) để chỉnh và ghép model.
