Đã hoàn tất prototype trong phạm vi yêu cầu.

- Camera hạ/gần hơn, smoke test đạt `[char_height_pct] 13.71`.
- Cụm nút kỹ năng chuyển sang nút tròn, icon vector, viền vàng, cung tròn bán kính 220px.
- Xoá cỏ PrismMesh gây mảnh vuông, dùng grass/bush asset và MultiMesh.
- Nhà đổi sang tường kem, mái đất nung, cửa, cửa sổ, đuốc/banner.
- Eira quay mượt về phía người chơi trong bán kính 6m.
- Smoke test sạch script error và in:
  - `[action_overlap] none`
  - `[action_arc] ok`
  - `[scene_stats] meshes=99 multimesh_instances=1`
  - `[anim] ...`

Đã sửa: `prototype/prototype_main.gd`, `prototype/action_button.gd`, `tools/prototype_smoke.gd`.