Wave 6 đã hoàn tất, không commit.

- Thêm 33 scene quái riêng trong `assets/characters/monsters/`, gồm KayKit ghép mảnh, Quaternius, slime, golem, Wraith và wildlife.
- Thêm `MonsterKit`, `CharacterMesh`, `BoneProportions`, retarget/procedural animation, toon/outline và texture mobile ≤1024.
- Cập nhật spawn R1, wildlife trung lập, Imp/Puglin trong hầm, hitbox theo kích thước và giới hạn 12 quái.
- Thêm `tools/monster_asset_test.gd` và `tools/_review_monsters.gd`.
- Bộ test headless Wave 6 đều exit 0, gồm `monster_asset_test` với 32 asset, 236 clip checks và tối đa 3 surface.
- Đã xác nhận PNG gốc không bị thay đổi. Review hình ảnh cần chạy `tools/_review_monsters.gd` bằng cửa sổ Godot theo yêu cầu.