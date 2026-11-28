# Plan cải thiện UI prototype

Phạm vi đánh giá dựa trên `docs/PLAN_VERTICAL_SLICE.md`, `CREDITS.md`, ảnh chụp và mã hiện tại trong `prototype/`, `ui/`, `tools/`. Bước này không sửa file nào.

## 1. Đánh giá hiện trạng

### HUD gameplay

- **Thông tin nhân vật**  
  Khối góc trái đang là panel 596×152 px, nền tối đơn, portrait lớn nhưng chưa có khung cấp bậc hoặc nhãn HP/Mana/EXP. Ba thanh chỉ dùng màu, khó đọc trạng thái chính xác. Tỉ lệ chiếm màn hình lớn so với lượng thông tin.
- **Minimap và nút menu**  
  Minimap 210 px có vòng vàng và chấm màu nhưng thiếu nền bản đồ, hướng nhân vật, điểm NPC hoặc mục tiêu. Ba nút `Túi đồ`, `Nhiệm vụ`, `Menu` nhỏ, nằm sát cạnh phải, nhãn và icon chưa có phân cấp.
- **Quest tracker**  
  Panel bên phải chiếm diện tích lớn, nội dung chỉ gồm tiêu đề và một dòng tiến độ. Nền đậm che cảnh, chưa có icon mục tiêu, phần thưởng, trạng thái hoàn thành hoặc nút thu gọn.
- **Joystick**  
  Có vòng và nút kéo cơ bản, nhưng thiếu vùng đế rõ ràng, dead zone, trạng thái đang chạm, hướng trực quan và phản hồi lún. Kích thước 220 px phù hợp vùng chạm nhưng cảm giác còn như debug control.
- **Cụm Đánh và kỹ năng**  
  Code đã có icon riêng cho `attack`, `dodge`, `skill_one`, `skill_two`, `ultimate`, nhưng bố cục vẫn là các nút tròn đồng dạng. Nút Đánh chưa thể hiện combo, Né chưa có trạng thái hồi chiêu rõ, kỹ năng khóa và sẵn sàng chưa đủ nổi bật. Cụm nút dễ cạnh tranh với cảnh ở góc phải dưới.
- **Sát thương và thanh máu quái**  
  Số sát thương chỉ là Label bay lên, thiếu phân tầng đòn thường, chí mạng, hồi máu và kháng. Thanh máu 80×12 px được đặt tại `global_position + Vector3.UP * 2.05`, dễ lệch khỏi đầu model theo góc camera.
- **Banner và phản hồi combat**  
  Banner lên cấp, EXP và hành động chiến đấu hiện dưới dạng chữ đơn. Thiếu nền, biểu tượng, nhịp scale, flash hoặc xếp hàng khi nhiều sự kiện xảy ra.

### Menu và popup

- **Túi đồ**  
  Lưới 6 cột hiển thị rõ vật phẩm nhưng ô 132 px, bộ lọc và chi tiết chưa tạo cảm giác kho đồ cao cấp. Thiếu số ô đã dùng, sắp xếp, đánh dấu đồ mới, nền rarity, thao tác giữ/chạm và so sánh trực quan.
- **Trang bị**  
  Bố cục ba cột đúng chức năng. Preview 3D và panel chỉ số lớn nhưng slot trang bị còn trống, thiếu đường nối với nhân vật, trạng thái đang mặc và nút tháo. Các chỉ số có nhiều chữ nhưng ít nhóm thị giác.
- **Kỹ năng**  
  Danh sách dài, mỗi hàng có nhiều chữ và nút `Nâng cấp`. Icon, cấp độ, trạng thái khóa và thông tin nâng cấp chưa tách lớp rõ. Phần cuối bị cắt trong ảnh.
- **Cửa hàng**  
  Hai cột và thẻ vật phẩm hoạt động tốt, nhưng card thiếu nhóm theo loại, số lượng sở hữu, trạng thái mua và phản hồi sau giao dịch. Tiêu đề NPC và tiền tệ chưa tạo trọng tâm.
- **Lò rèn**  
  Danh sách bên trái và chi tiết bên phải hợp lý. Cần làm rõ vật liệu thiếu, xác suất hoặc cấp cường hóa, thay đổi chỉ số trước và sau, cùng phản hồi thành công.
- **Popup và hội thoại**  
  `ModalPopup` đã có dim và scale-in. Panel vẫn khá phẳng, nút chưa có icon, tiêu đề thiếu ngữ cảnh. Hội thoại có typing effect nhưng chiếm vùng thấp lớn, thiếu portrait, tên NPC và chỉ báo có thể tiếp tục.

## 2. Ngôn ngữ thiết kế chung

### Tokens

| Nhóm | Đề xuất |
|---|---|
| Nền | `BG_DEEP #0B1020`, panel chính `#121A33`, panel phụ `#1B2748`, overlay đen alpha 0.72–0.86 |
| Kim loại | `GOLD_DARK #7A5E2C`, `GOLD #C9A45C`, highlight `#F3D58A` |
| Trạng thái | HP `#E35D6A`, Mana `#6FE3FF`, thành công `#7CF2A8`, cảnh báo `#FF8A5B`, khóa `#66708A` |
| Chữ | Tiêu đề 40–48 px, mục tiêu 28–32 px, nội dung 22–26 px, phụ chú 18–20 px |
| Khoảng cách | Bội số 8 px, padding panel 24–32 px, khoảng giữa nhóm 16–24 px |
| Hình học | Góc vát 8–18 px, nút hành động tròn, card dùng viền kép mảnh và góc vát |
| Bóng | Panel 16–24 px alpha 0.35–0.5, glow chỉ dùng cho hover, ready và rarity cao |
| Tương tác | Nhấn scale 0.94–0.97, đổi nền tối hơn, viền sáng hơn; disabled giảm alpha và saturation |
| Chuyển động | Mở panel 180–240 ms, stagger hàng 30–45 ms, cooldown sweep nhẹ, nhận đồ dùng scale + fade |

Giữ Be Vietnam Pro cho toàn bộ tiếng Việt. Cinzel chỉ dùng cho chữ Latin không dấu nếu cần nhấn phong cách.

## 3. Thiết kế chi tiết

### HUD

- **Player card** 560×168 px, chia portrait 104 px, thông tin 400 px, thêm nhãn `HP`, `Mana`, `EXP`, level badge và viền kép.
- **Quest card** 360×132 px dưới minimap, có icon nhiệm vụ 32 px, tiến độ dạng `0/3`, thanh tiến độ 6 px, nút thu gọn 44 px. Khi hoàn thành đổi viền xanh và hiện `Nhận thưởng`.
- **Minimap** 224 px, thêm hướng hình nón của nhân vật, NPC màu vàng, quest marker màu xanh, enemy marker đỏ và ring ngoài hai lớp.
- **Menu buttons** 76×76 px, vùng chạm tối thiểu 88×88 px. Dùng icon 28–32 px, nhãn 16–18 px, badge đỏ 18 px cho điểm chưa dùng.
- **Joystick** vùng 248×248 px, đế ngoài 112 px, vòng trong 82 px, knob 38 px. Thêm highlight khi chạm và vòng hướng theo vector.
- **Action cluster** giữ vòng cung 220 px để không phá smoke test. Nút Đánh 176 px, nút phụ 112 px, khoảng trống cạnh màn hình tối thiểu 28 px. Mỗi nút có icon riêng, nhãn, vòng cooldown, trạng thái khóa, ready glow và pressed scale.
- **Enemy bar** 96×14 px, neo tại `enemy.global_position + Vector3.UP * 1.55`, căn giữa theo chiều ngang. Thêm tên quái nhỏ khi mục tiêu được chọn, viền vàng cho elite.
- **Damage feedback** số thường 28 px, chí mạng 44 px, hồi máu xanh, EXP có icon. Xếp offset ngẫu nhiên nhỏ để tránh chồng chữ.
- **Banner** dùng panel 520×120 px ở trung tâm trên, có icon, tiêu đề, mô tả ngắn và animation scale/fade.

### Menu

- **Túi đồ**  
  Lưới 5 cột ở 1920×1080 để ô 148–156 px. Thêm `12/30 ô`, sort, filter icon, dấu chấm đồ mới và nền rarity dạng gradient. Panel chi tiết cố định 520 px, có preview 160 px, so sánh mũi tên xanh/đỏ, nút hành động cao 76 px.
- **Trang bị**  
  Giữ ba vùng. Tăng slot lên 164 px, thêm connector mảnh từ slot tới preview, nền bệ nhân vật có gradient, badge `Đang mặc`, nhóm chỉ số thành Sinh tồn, Tấn công, Phụ trợ.
- **Kỹ năng**  
  Mỗi hàng cao 164–180 px. Icon 88 px, tên và mô tả ở giữa, cấp độ dạng chip, trạng thái khóa rõ, nút nâng cấp 190×72 px. Hiển thị thanh tiến độ cấp và preview thay đổi trước/sau.
- **Cửa hàng**  
  Card 420×142 px, icon 96 px, tên, mô tả, giá và số lượng sở hữu. Nút mua hiển thị disabled rõ ràng khi thiếu vàng. Sau mua hiện toast 360×72 px.
- **Lò rèn**  
  Thẻ chọn đồ cao 112 px. Panel phải chia `Hiện tại`, `Sau cường hóa`, `Cần`, nút `Rèn`. Vật liệu thiếu dùng đỏ, đủ dùng xanh. Khi thành công có flash vàng và số `+1`.
- **Popup/hội thoại**  
  Popup chuẩn rộng 760–960 px, title có icon ngữ cảnh, body tối đa 3 dòng trước khi scroll. Nút chính bên phải. Hội thoại thêm portrait 160 px, nameplate 300 px, vùng chữ 1180 px và chỉ báo chạm để tiếp tục.

## 4. File và thứ tự triển khai

1. `ui/theme/palette.gd`, `ui/theme/theme_builder.gd`, `tools/build_theme.gd`  
   Bổ sung tokens, style trạng thái, panel gradient giả lập bằng nhiều lớp, shadow và kích thước chữ.
2. `prototype/action_button.gd`, `prototype/virtual_joystick.gd`, `prototype/minimap.gd`  
   Hoàn thiện trạng thái chạm, cooldown, ready glow, icon hierarchy và joystick feedback.
3. `prototype/prototype_main.gd`, `prototype/prototype_enemy.gd`, `tools/prototype_smoke.gd`  
   Dàn lại HUD, quest, banner, damage number, neo thanh máu và giữ tiêu chí `action_overlap`, `action_arc`, `hud rect`.
4. `prototype/ui/character_menu.gd`, `prototype/ui/character_preview.gd`  
   Làm lại túi đồ, trang bị, kỹ năng theo cùng card, rarity và responsive spacing.
5. `prototype/ui/shop_menu.gd`  
   Cải thiện card mua/bán, forge comparison, toast giao dịch và phản hồi cường hóa.
6. `ui/components/modal_popup.gd`, `prototype/dialogue_overlay.gd`  
   Chuẩn hóa modal, hội thoại, animation và nút hành động.
7. Chỉ tạo icon mới trong `prototype/skill_icon.gd` nếu bộ game-icons hiện có không đủ. Icon tải thêm phải ghi vào `CREDITS.md`.

## 5. Rủi ro và kiểm tra

- **Rủi ro layout**  
  Tỉ lệ màn hình khác 16:9 có thể làm lệch HUD. Kiểm tra 1920×1080, 1600×900, 1280×720 và thiết bị có safe area.
- **Rủi ro hiệu năng**  
  Không dùng blur hoặc BackBufferCopy mỗi frame. Kiểm tra draw call, FPS và số tween khi mở menu.
- **Rủi ro tương thích logic**  
  Không đổi API `CharacterStats`, `SkillDB`, `ItemDB`, `SaveSystem`. Chạy lại toàn bộ smoke và save test.
- **Tiêu chí hoàn tất đo được**  
  `prototype_smoke.gd` trả `action_overlap none`, `action_arc ok`, `hud all_inside=true`.  
  Thanh máu quái nằm trong khoảng 8–24 px phía trên đầu model ở ba góc camera.  
  Vùng chạm joystick và action button tối thiểu 88 px.  
  Mở/đóng menu dưới 250 ms, không mất input hoặc pause state.  
  `character_menu_test.gd`, `shop_forge_save_test.gd`, `reward_click_test.gd` hoàn tất. Test cần GPU được ghi chú nếu môi trường headless không chụp được ảnh.