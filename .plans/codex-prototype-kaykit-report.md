Đã hoàn tất các thay đổi trong `res://prototype/` và `tools/prototype_smoke.gd`.

- Thêm `prototype/kaykit_character.gd` với cache animation, `play`, `play_once`, gắn vũ khí và toon material có texture.
- Thay player bằng `Rogue_Hooded` + dagger.
- Thay slime bằng 3 skeleton KayKit, vũ khí, animation thức tỉnh/di chuyển/tấn công/trúng đòn/chết.
- Thay NPC Eira bằng `Mage.glb`.
- Thay cây/đá/cổng dungeon bằng asset KayKit.
- Giảm độ sáng, chỉnh màu đường đất/quảng trường và cập nhật toon shader.
- Sắp xếp lại cụm action button, không còn chồng lấn.
- Cập nhật nội dung nhiệm vụ/hội thoại từ slime thành bộ xương.

Kiểm tra:

- Smoke test chạy sạch lỗi script và exit code `0`.
- HUD: `all_inside=true`.
- Animation player và skeleton được in ra.
- Cụm nút: `[action_overlap] none`.

Lưu ý: Eira hiện đã dùng Mage và phát `Idle_B`, nhưng chưa bổ sung logic quay mặt động về người chơi.