NHIỆM VỤ: lượt "TRANG TRÍ CHI TIẾT" cho UI prototype (res://prototype/, Godot 4.7.2 Mobile, 1920x1080). Lượt trước (.plans/ui-polish-plan.md, .plans/ui-polish-progress.md) đã sửa bố cục/trạng thái — GIỮ NGUYÊN các cải tiến đó. Người dùng đánh giá: vẫn "sơ sài vì THIẾU CHI TIẾT, các container chưa đặc sắc". Ảnh đính kèm là trạng thái hiện tại (gameplay, túi đồ, trang bị, kỹ năng, cửa hàng, lò rèn). Có thể gọi MCP ai-memory.

HƯỚNG PHONG CÁCH ĐÃ CHỐT (c) KẾT HỢP:
- Khung lớn (menu nhân vật, cửa hàng, lò rèn, popup, hội thoại): CỔ ĐIỂN NHIỀU HOA VĂN — góc xoắn filigree, ruy băng tiêu đề, đá quý, cảm giác sách phép.
- HUD trong lúc chơi: KIM LOẠI SANG TRỌNG GỌN — viền vát nhiều lớp, ít hoa văn, đá quý làm điểm nhấn, không rối mắt khi chiến đấu.
Palette giữ: navy #0B1020/#141B33/#26335C, vàng #7A5E2C/#C9A45C/#D9A944/#F3D58A, teal #6FE3FF, tím #B07CFF, đỏ #E35D6A.

BƯỚC 1 — TẠO BỘ COMPONENT TRANG TRÍ DÙNG CHUNG (res://ui/ornate/, vẽ bằng _draw() hoặc texture sinh bằng code rồi cache static; KHÔNG dùng ảnh ngoài):
1. OrnateFrame (Control, nền+khung, dùng thay PanelContainer/GlassPanel): 
   - Nền: gradient dọc (navy sáng hơn ở trên), vân chéo rất mờ (alpha ~0.04), viền trong tối kiểu khay lõm (inner shadow 10–16px).
   - Viền kim loại 3 lớp: ngoài vàng tối 2px, giữa vàng 3px có highlight cạnh trên sáng hơn cạnh dưới (giả lập ánh sáng từ trên), trong vàng sáng 1px cách 6px.
   - Biến thể "ornate" (menu/popup): 4 góc có hoa văn filigree (đường cong bezier xoắn ốc + lá nhỏ, vẽ bằng draw_polyline/draw_colored_polygon, antialias) + 1 viên đá quý nhỏ (hình thoi, có mặt sáng/mặt tối + chấm highlight) ở mỗi góc; giữa cạnh trên có crest (đá quý lớn hơn trong khung kim loại).
   - Biến thể "metal" (HUD): góc vát 45°, đinh tán nhỏ ở 4 góc, KHÔNG filigree.
   - Tham số: variant, gem_color, title (tuỳ chọn → vẽ RibbonHeader), corner_size.
2. RibbonHeader: dải ruy băng tiêu đề vắt ngang mép trên khung, hai đầu xẻ đuôi én gập ra sau (phần gập tối hơn), chữ Be Vietnam Pro bold vàng sáng có outline tối, đá quý nhỏ hai bên chữ.
3. OrnateDivider: đường phân cách vàng thon dần hai đầu, hình thoi ◆ vẽ bằng polygon ở giữa + 2 chấm nhỏ hai bên (không dùng ký tự).
4. Gem(color, size): đá quý cắt giác (hình thoi/lục giác) có 3 tông (sáng/gốc/tối), viền vàng, chấm highlight; tuỳ chọn nhịp sáng nhẹ (pulse) cho trạng thái sẵn sàng.
5. MetalBar: thanh HP/Mana/EXP trong ống kim loại: rãnh tối, fill gradient (sáng ở trên), vạch chia mỗi 10%, highlight bóng kính mảnh phía trên fill, "đuôi" hao hụt (khi giảm máu, phần trắng/đỏ nhạt rút dần sau ~0.4s), mũ kim loại hai đầu.
6. OrnateSlot (ô vật phẩm/trang bị): khung vát + 4 góc kim loại nhỏ màu theo độ hiếm (R xanh, SR tím, SSR vàng), nền gradient tối nhuộm màu độ hiếm từ dưới lên, SSR có tia sáng quét chéo định kỳ (shader canvas_item nhẹ hoặc tween), ô trống có hoạ tiết mờ icon loại ô (vũ khí/giáp/phụ kiện).
7. OrnateTab: tab dạng thẻ kim loại lồng vào mép trên khung; tab chọn nhô cao hơn, sáng hơn, có đá quý; tab thường tối, chìm.
8. OrnateButton style: nút chính = tấm vàng có gờ nổi (bevel) + viền tối + chữ khắc; nút phụ = tấm navy viền vàng; trạng thái nhấn lún (offset 2px + tối hơn), disabled xám.

BƯỚC 2 — ÁP VÀO HUD (kiểu metal, gọn):
- Khung nhân vật: OrnateFrame metal; chân dung trong khung TRÒN viền kim loại răng cưa + đá quý teal; huy hiệu cấp hình khiên chồng lên góc dưới-phải chân dung (số cấp lớn); HP/Mana/EXP = MetalBar (EXP mảnh vàng).
- Minimap: dạng LA BÀN — vòng ngoài kim loại có vạch chia độ (dày ở 4 hướng), chữ "B" (Bắc) trên đỉnh trong ô nhỏ, nền bản đồ navy có lưới mờ, hình nón hướng nhìn của người chơi (teal mờ), chấm NPC vàng, quái đỏ, mục tiêu nhiệm vụ hình thoi xanh lá.
- 3 nút menu: nút tròn kim loại nhỏ có viền răng cưa, icon game-icons, badge đỏ dạng đá quý.
- Quest tracker: tấm bảng kim loại (metal) có 2 đinh tán trên, icon nhiệm vụ trong ô kim loại, tiêu đề vàng, tiến độ dạng MetalBar mảnh + "0/3"; khi xong viền chuyển xanh lá và nhấp nháy nhẹ.
- Joystick: đế tròn kim loại có 8 vạch hướng + vòng trong tối, núm là đá quý teal lồi (gradient + highlight) có viền vàng; khi chạm vòng hướng sáng lên theo vector.
- Cụm nút kỹ năng (GIỮ vị trí cung 220px quanh tâm nút Đánh & không chồng nhau): mỗi nút = vòng kim loại dày có bevel + 1 đá quý nhỏ màu theo loại (Né trắng-xanh, KN teal, Ulti tím) ở cạnh dưới; vòng hồi chiêu quét tối + số giây trong nền tròn tối; sẵn sàng = vòng sáng chạy quanh viền; khoá = ổ khoá + xích mờ. Nút Đánh: đĩa vàng lớn có vòng hoạ tiết rune bên ngoài xoay rất chậm, icon kiếm khắc nổi.
- Nút "Nói chuyện/Mua bán/Rèn đồ": OrnateButton chính có icon.
- Thanh máu quái: ống kim loại mảnh + tên quái nhỏ khi bị nhắm.

BƯỚC 3 — ÁP VÀO MENU (kiểu ornate):
- CharacterMenu: khung ngoài OrnateFrame ornate có RibbonHeader theo tab ("Túi Đồ"/"Trang Bị"/"Kỹ Năng"); tab = OrnateTab; vàng hiển thị trong ô có icon đồng xu; nút Đóng = nút tròn X kim loại ở góc trên phải.
  - Túi đồ: ô = OrnateSlot; panel chi tiết = OrnateFrame con, tên vật phẩm trên ruy băng nhỏ màu độ hiếm, chỉ số từng dòng có icon, OrnateDivider giữa các phần; ô trống còn lại của 30 ô hiển thị dạng slot mờ.
  - Trang bị: 4 ô = OrnateSlot lớn có hoạ tiết mờ khi trống; đường nối mảnh vàng từ ô tới bệ nhân vật; bệ là đĩa kim loại có vòng rune phát sáng nhẹ; bảng chỉ số chia 3 nhóm (Sinh tồn/Tấn công/Phụ trợ) mỗi nhóm có tiêu đề nhỏ + OrnateDivider; nút "+" điểm nội tại = Gem nút bấm.
  - Kỹ năng: mỗi hàng = OrnateFrame mỏng; icon kỹ năng trong khung tròn kim loại có đá quý; cấp độ hiển thị bằng 5 viên Gem nhỏ (sáng = đã học); khoá thì phủ xích/ổ khoá.
- ShopMenu (cửa hàng/lò rèn): khung ornate + RibbonHeader tên NPC; thẻ hàng = OrnateFrame mỏng + OrnateSlot icon; giá trong ô có icon đồng xu; lò rèn: khung so sánh "Hiện tại → Sau cường hoá" hai cột ngăn bởi mũi tên vàng vẽ bằng polygon, vật liệu dạng OrnateSlot nhỏ có số lượng đủ/thiếu; khi rèn thành công: flash vàng + số "+N" bay lên + Gem pulse.
- ModalPopup + DialogueOverlay: ornate frame + RibbonHeader; hội thoại: khung chân dung tròn ornate, nameplate ruy băng, chỉ báo "tiếp tục" là Gem nhấp nháy.

CÁCH LÀM BẮT BUỘC (mạng hay ngắt): làm theo thứ tự Bước 1 → 2 → 3; sau mỗi nhóm việc lớn chạy `godot --headless --path . --import` (nếu có file mới) và `godot --headless --path . --script res://tools/prototype_smoke.gd`, sửa đến khi không còn SCRIPT ERROR/Parse Error, rồi ghi 3–6 dòng vào .plans/ui-ornament-progress.md (đã xong gì, file nào, còn gì). Nếu file progress đã có nội dung thì làm tiếp phần dở.

RÀNG BUỘC: không đổi logic gameplay/cân bằng/lưu game; giữ API & tên node mà các test dùng (action_buttons{attack,dodge,skill_one,skill_two,ultimate}, bag_badge, npc_prompt, quest_label, character_menu, shop_menu, _open_inventory, _interact, _save_game, CharacterMenu.open/_switch, ShopMenu.open/_tab/_refresh); test [action_arc] cần tâm nút phụ cách tâm nút Đánh 220±10px và [action_overlap] none; HUD all_inside. Font Be Vietnam Pro cho chữ tiếng Việt (Cinzel không có dấu); không dùng ký tự ngoài font (●○▲▼✓✦★◆) — hình trang trí vẽ bằng polygon. GDScript 4.7 có kiểu, tránh `:=` với Variant, giữ kiểu thụt lề từng file. Hiệu năng mobile: _draw tĩnh chỉ queue_redraw khi đổi kích thước/trạng thái; animation dùng tween/shader nhẹ; không blur/BackBufferCopy. Không sửa res://assets/kaykit và res://scenes.

KIỂM TRA CUỐI: smoke sạch, in [action_overlap] none, [action_arc] ok, all_inside=true. Báo cáo tiếng Việt ngắn: component đã tạo, chỗ đã áp, kết quả kiểm tra, việc còn lại.
