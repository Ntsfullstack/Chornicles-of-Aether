# Lộ trình cấp 100 — Chronicles of Aether

Wave 14 establishes the shared progression contract for levels 1–100. Region content is delivered in three waves so save data, skill trees and weapon tiers can evolve without breaking older profiles.

## Dải cấp và nội dung vùng

| Vùng | Cấp đề xuất | Vai trò | Pack chủ đạo |
|---|---:|---|---|
| R0 Làng Lam Vụ | hub | nâng cấp, chế tạo, NPC | Medieval Village MegaKit, Fantasy Props |
| R1 Rừng Lam Vụ | 1–15 | chương 1, học cơ chế | Stylized Nature, KayKit Forest |
| R2 Bờ Biển Hải Đăng | 15–28 | chương 2, hải đăng | Hexagon EXTRA, Pirate Kit, Fishing Village |
| R3 Đầm Lầy Sương Mực | 28–42 | chương 3, nguyên tố Ám/Mộc/Thổ | Cementery, Trees, Rocks, Halloween, Animated Monsters |
| R4 Đỉnh Tinh Tú | 42–56 | đài quan sát, puzzle | Modular Temple, Rocks |
| R5 Quần Đảo Hải Tặc | 56–70 | tàu, đảo, boss biển | Pirate Kit |
| R6 Thánh Điện Nhật Nguyệt | 70–85 | dungeon conduit, chuyển chức | Modular Temple |
| R7 Cao Nguyên Phương Đông | 85–100 | endgame, world boss | Asian Pack, Animated Dragon |

Mỗi vùng ngoài hub có ít nhất một dungeon phụ, một boss vùng, điểm hồi sinh, tuyến đường chính và tuyến phụ. Wave 14 tạo nền dữ liệu và R3. R4–R5 và R6–R7 dùng cùng schema ở các wave tiếp theo.

## EXP và sức mạnh

`CharacterStats.exp_to_next(level)` dùng đường cong lũy tiến `round(150 + 40 × level + 6 × level² + 0.0021 × level^4.2)`, bị kẹp ở cấp 100. Mô phỏng `tools/progression_sim.gd` phân bổ EXP/giờ giảm dần theo giai đoạn để đạt khoảng 20 giờ ở cấp 30, 70 giờ ở cấp 60, 150 giờ ở cấp 90 và 220 giờ ở cấp 100.

| Cấp | EXP tới cấp tiếp | Cấp | EXP tới cấp tiếp |
|---:|---:|---:|---:|
| 1 | 196 | 10 | 1183 |
| 20 | 3962 | 30 | 10108 |
| 40 | 22593 | 50 | 45851 |
| 60 | 85874 | 70 | 150282 |
| 80 | 248382 | 90 | 391224 |
| 99 | 568609 | 100 | tối đa |

HP, ATK và DEF tăng tuyến tính chậm theo cấp. Trang bị, tinh luyện, ngọc và hành chiếm phần lớn khác biệt sức mạnh. Quái đọc `level` theo archetype và rank, scale HP/ATK theo cấp vùng. Khi người chơi cao hơn quái từ 8 cấp, sát thương gây ra giảm mạnh. Tier vũ khí 1–7 tương ứng khoảng cấp 1, 15, 29, 43, 57, 71 và 85.

## Chuyển chức

Mốc cấp 20, 40, 60, 80 và 100 mở một nhánh kỹ năng, danh hiệu và aura. Quest cấp 20 có dữ liệu đầy đủ ở Wave 14. Các mốc sau lưu điều kiện và phần thưởng để quest hoàn thiện ở wave sau. Save cũ giữ nguyên cấp, EXP, điểm và kỹ năng. Các kỹ năng cũ được giữ nguyên ID và ánh xạ vào cây mới.

## Hợp đồng dữ liệu

- `data/progression/level_curve.json` là nguồn đọc được cho công cụ cân bằng.
- `data/progression/class_advancement.json` mô tả mốc chuyển chức.
- `data/world/regions.json` giữ bounds, POI, tuyến và `level_range` của từng vùng.
- `prototype/rpg/skill_db.gd` cung cấp 18–22 nút cho mỗi lớp, cấp tối đa 10 và recipe VFX duy nhất.
