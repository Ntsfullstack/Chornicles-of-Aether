#!/usr/bin/env python3
"""Một lần: đổi tên kiếm hiệp → fantasy trong martial_content.py (Claude viết tay).
    python3 tools/content/fantasy_rename.py && python3 tools/content/build_martial_arts.py
"""
import os
import re

PATH = os.path.join(os.path.dirname(__file__), "martial_content.py")

SCHOOLS = {
    "Lưu Vân": "Gió Bạc", "Dao Ảnh": "Bóng Đêm", "Sương Lam": "Nọc Xanh",
    "Thiết Vệ": "Tường Thép", "Phá Trận": "Giáo Bão", "Thánh Thuẫn": "Rạng Đông",
    "Hỏa Linh": "Lửa Hồng", "Băng Tinh": "Băng Giá", "Tinh Tú": "Sao Trời",
    "Liệp Ảnh": "Thợ Săn", "Độc Vũ": "Nỏ Đêm", "Linh Cung": "Hồn Rừng",
    "Cuồng Nộ": "Thịnh Nộ", "Sơn Chấn": "Đá Núi", "Chiến Thú": "Bầy Sói",
}

WEAPONS = {
    '"song đao"': '"song kiếm"', '"đoản đao"': '"dao găm"', '"trường thương"': '"giáo dài"',
    '"pháp ngọc"': '"ngọc phép"', '"tinh bàn"': '"quả cầu sao"', '"trường cung"': '"cung dài"',
    '"linh cung"': '"cung linh hồn"', '"đại phủ"': '"rìu lớn"', '"chiến chuỳ"': '"búa chiến"',
    '"song phủ"': '"rìu đôi"', '"chuỳ thánh"': '"chuỳ ánh sáng"',
}

NODES = {
    # Gió Bạc
    "Truy Vân Thích": "Mũi Gió Xuyên", "Phong Quyển Đao": "Lốc Lưỡi Kiếm", "Lưu Vân Liên Kích": "Chuỗi Chém Gió Bạc",
    "Tán Vân Phi Đao": "Quạt Phi Kiếm", "Vân Ẩn Tâm Quyết": "Dấu Gió Ẩn", "Phi Thân Trảm · Liệt Phong": "Bổ Nhào · Gió Xé",
    "Truy Vân Thích · Song Ảnh": "Mũi Gió Xuyên · Tàn Ảnh", "Thiên Vân Quy Nhất": "Bão Kiếm Bạc",
    # Bóng Đêm
    "Ám Ảnh Thích": "Nhát Đâm Bóng Tối", "Hắc Vụ Tán": "Màn Khói Đen", "Ảnh Độn": "Hoà Vào Bóng",
    "Quỷ Bộ": "Bước Ma", "Ám Liên Tỏa": "Xích Bóng Đêm", "Tâm Ma Nhãn": "Mắt Thợ Săn Đêm",
    "Ảnh Sát Liên Hoàn": "Vũ Điệu Ám Sát", "Hồn Ảnh Phân Thân": "Ảo Ảnh Song Sinh", "U Minh Tâm Pháp": "Lời Thề Bóng Tối",
    "Vạn Ảnh Quy Tịch": "Nghìn Lưỡi Bóng Đêm", "Ám Ảnh Thích · Độc Nha": "Nhát Đâm Bóng Tối · Nanh Độc",
    "Quỷ Bộ · Tam Thiểm": "Bước Ma · Ba Lần Chớp", "Tịch Diệt Nguyệt Thực": "Nhật Thực Đen",
    # Nọc Xanh
    "Thanh Xà Tiêu": "Phi Tiêu Rắn Lục", "Lam Chướng": "Sương Độc", "Bách Độc Bất Xâm": "Máu Kháng Độc",
    "Xà Hành Bộ": "Bước Trườn Rắn", "Độc Đằng Phọc": "Dây Leo Độc", "Vạn Độc Quy Tông": "Nọc Ăn Mòn",
    "Độc Bạo": "Kích Nổ Nọc", "Linh Hồ Độc Nha": "Cáo Nọc Độc", "Tâm Độc Như Lan": "Hoa Độc Hồi Sinh",
    "Lam Vụ Thiên La": "Mưa Axit", "Thanh Xà Tiêu · Truy Hồn": "Phi Tiêu Rắn Lục · Tự Dẫn",
    "Xà Hành Bộ · Lục Xà": "Bước Trườn Rắn · Ổ Rắn", "Vạn Độc Thiên Hoa": "Đoá Hoa Dịch Bệnh",
    # Tường Thép
    "Thiết Kỵ Xung Phong": "Xung Phong Khiên Thép", "Trấn Sơn Thuẫn": "Khiên Thách Đấu", "Phản Thuẫn Kích": "Đỡ Đòn Phản Công",
    "Kim Cương Thuẫn Trận": "Bốn Bức Tường Khiên", "Bất Động Như Sơn": "Ý Chí Sắt Đá",
    "Thiết Thuẫn Tinh Hà": "Đập Khiên · Ba Sóng Chấn", "Thiết Kỵ Xung Phong · Thiên Mã": "Xung Phong · Chiến Mã Ánh Sáng",
    "Vạn Thuẫn Thành Trì": "Pháo Đài Bất Khả Xâm",
    # Giáo Bão
    "Xuyên Vân Thương": "Mũi Giáo Xuyên Thấu", "Hoành Tảo Thiên Quân": "Quét Giáo Lốc Xoáy", "Thương Ý": "Tầm Giáo Hoàn Hảo",
    "Long Đằng Thương": "Giáo Lao Vút", "Trận Phong Toàn": "Cột Lốc Giáo", "Phá Giáp Thương Pháp": "Mũi Giáo Phá Giáp",
    "Bách Điểu Triều Phượng": "Trăm Mũi Giáo", "Phi Thương Truy Nguyệt": "Giáo Ném Hồi Quy", "Thương Tâm Như Nhất": "Nhịp Đâm Liên Hoàn",
    "Long Ngâm Phá Trận": "Rồng Gió Xé Trận", "Xuyên Vân Thương · Lôi Tiêm": "Mũi Giáo Xuyên Thấu · Sét Dây Chuyền",
    "Long Đằng Thương · Song Long": "Giáo Lao Vút · Đường Chữ V", "Thiên Thương Trấn Quốc": "Mưa Giáo Ánh Sáng",
    # Rạng Đông
    "Thánh Chuỳ Phán Xét": "Chuỳ Phán Xử", "Quang Minh Hộ Thể": "Khiên Bình Minh", "Thánh Quang Phúc Lành": "Phúc Lành Ánh Sáng",
    "Thiên Sứ Giáng Lâm": "Cánh Thiên Thần Giáng", "Thánh Vực Trấn Áp": "Vùng Đất Thánh", "Từ Bi Tâm": "Lòng Nhân Từ",
    "Thánh Chuỳ Liên Kích": "Ba Nhát Chuỳ Thánh", "Thánh Linh Hộ Vệ": "Linh Thể Hộ Vệ", "Thánh Tâm Bất Diệt": "Trái Tim Bất Tử",
    "Thiên Quang Phán Quyết": "Cột Sáng Phán Quyết", "Thánh Chuỳ Phán Xét · Diệu Quang": "Chuỳ Phán Xử · Vòng Chữa Lành",
    "Thiên Sứ Giáng Lâm · Lục Dực": "Cánh Thiên Thần · Sáu Lông Vũ", "Thánh Quang Phổ Chiếu": "Mặt Trời Thánh",
    # Lửa Hồng
    "Hỏa Độn": "Dịch Chuyển Lửa", "Liệt Diễm Hoàn": "Vòng Lửa Cháy", "Phượng Hoàng Liệt Hỏa": "Ba Cầu Lửa Phượng",
    "Hỏa Linh Tinh Hồn": "Tinh Linh Lửa", "Liệt Hỏa Tâm": "Trái Tim Lửa", "Hỏa Cầu · Tam Muội Chân Hỏa": "Cầu Lửa · Tách Ba",
    "Hỏa Độn · Phượng Vũ": "Dịch Chuyển Lửa · Lông Vũ Phượng", "Thiên Hỏa Phần Thế": "Mưa Thiên Thạch Lửa",
    # Băng Giá
    "Băng Trùy": "Mũi Băng", "Hàn Băng Địa": "Mặt Đất Đóng Băng", "Băng Tâm": "Trái Tim Băng",
    "Băng Kính Thiểm": "Tượng Băng Thế Thân", "Băng Lao Phong Tỏa": "Lồng Băng", "Hàn Khí Nhập Thể": "Hơi Lạnh Thấu Xương",
    "Băng Liên Thiên Trảm": "Ba Lưỡi Trăng Băng", "Băng Phách Linh Hồ": "Cáo Tuyết", "Băng Hồn Bất Hoại": "Giáp Băng Cứu Mạng",
    "Vạn Lý Băng Phong": "Bão Tuyết", "Băng Trùy · Liên Hoa": "Mũi Băng · Hoa Tuyết", "Băng Kính Thiểm · Kính Hoa": "Tượng Băng · Ba Bản Sao",
    "Cửu U Hàn Ngục": "Ngục Băng Vĩnh Cửu",
    # Sao Trời
    "Tinh Quang Đạn": "Đạn Sao", "Lôi Tinh Trận": "Vòng Sét", "Tinh Thần Chiếu Mệnh": "Chòm Sao Định Mệnh",
    "Tinh Môn": "Cổng Sao", "Trọng Lực Hãm": "Hố Trọng Lực", "Tinh Hà Lưu Chuyển": "Dòng Ngân Hà",
    "Liên Tinh Lôi Kích": "Sét Dây Chuyền", "Tinh Linh Triệu Hoán": "Triệu Tinh Linh Sao", "Thiên Cơ Bất Lộ": "Sao Né Tránh",
    "Tinh Vẫn Thiên Giáng": "Sao Băng Rơi", "Tinh Quang Đạn · Thất Tinh": "Đạn Sao · Bảy Ngôi",
    "Tinh Môn · Song Giới": "Cổng Sao · Đôi Cổng", "Chu Thiên Tinh Đấu": "Ngưng Đọng Thời Gian",
    # Thợ Săn
    "Lùi Bắn": "Nhảy Lùi Bắn", "Liệp Võng": "Lưới Săn", "Xuyên Lâm Tam Tiễn": "Ba Mũi Xuyên Rừng",
    "Ưng Hồn": "Đại Bàng Linh Hồn", "Liệp Giả Bản Năng": "Bản Năng Thợ Săn", "Xung Thiên Tiễn · Phá Không": "Mũi Tên Nạp Lực · Gió Cắt",
    "Lùi Bắn · Ảnh Tiễn": "Nhảy Lùi Bắn · Bóng Cung Thủ", "Vạn Tiễn Lâm Thiên": "Mưa Tên Gai Rừng",
    # Nỏ Đêm
    "Độc Tiễn": "Mũi Nỏ Độc", "Phù Lôi Trận": "Bẫy Rune Nổ", "Ám Tiễn Tâm Pháp": "Mũi Tên Hiểm",
    "Ảnh Lăn": "Lăn Né", "Độc Vụ Tiễn": "Mũi Tên Mây Độc", "Nỏ Cơ Quan": "Nỏ Cơ Khí",
    "Liên Nỏ Bạo Phát": "Loạt Nỏ Liên Hoàn", "Độc Thiềm Triệu": "Cóc Độc Khổng Lồ", "Vạn Độc Xuyên Tâm": "Độc Lây Lan",
    "Hắc Vũ Diệt Hồn": "Mưa Tên Đen", "Độc Tiễn · Phệ Hồn": "Mũi Nỏ Độc · Hút Máu",
    "Ảnh Lăn · Phù Ảnh": "Lăn Né · Rải Bẫy", "Thiên La Độc Võng": "Lưới Rune Dây Chuyền",
    # Hồn Rừng
    "Linh Quang Tiễn": "Mũi Tên Ánh Sáng", "Lang Hồn Triệu": "Gọi Sói Linh Hồn", "Thú Ngữ": "Tiếng Nói Muông Thú",
    "Lộc Bộ": "Bước Nai Rừng", "Linh Thú Vây Săn": "Bầy Sói Vây Săn", "Linh Thông": "Gắn Kết Linh Hồn",
    "Thiên Quang Liên Tiễn": "Bốn Mũi Tên Sáng", "Lộc Vương Giáng": "Vua Nai Giáng Thế", "Vạn Thú Đồng Tâm": "Bầy Thú Đồng Lòng",
    "Bách Thú Triều Thánh": "Cuộc Săn Của Muông Thú", "Linh Quang Tiễn · Thanh Tẩy": "Mũi Tên Ánh Sáng · Thanh Tẩy",
    "Lộc Bộ · Thiên Lộc": "Bước Nai Rừng · Cưỡi Nai Thần", "Linh Hồn Thánh Thú": "Hợp Thể Thú Thần",
    # Thịnh Nộ
    "Huyết Xung": "Lao Khát Máu", "Cuồng Phủ Toàn": "Lốc Rìu", "Bạo Phủ Tam Trảm": "Ba Nhát Rìu Nặng",
    "Chiến Hống Huyết Thệ": "Tiếng Gầm Chiến Trận", "Huyết Chiến Bất Khuất": "Máu Không Khuất Phục",
    "Trọng Trảm · Phá Thiên": "Bổ Mạnh · Lưỡi Rìu Lửa", "Huyết Xung · Bất Diệt": "Lao Khát Máu · Không Gục Ngã",
    "Huyết Nguyệt Cuồng Đồ": "Cuồng Thần Trăng Máu",
    # Đá Núi
    "Sơn Băng Chuỳ": "Búa Lở Núi", "Địa Liệt Chấn": "Khe Nứt Địa Chấn", "Thạch Bì": "Da Đá",
    "Sơn Lở": "Tảng Đá Lăn", "Thạch Lâm Trận": "Rừng Cột Đá", "Địa Mạch Tương Thông": "Mạch Đất Thông Linh",
    "Bách Chuỳ Chấn Địa": "Năm Nhát Búa Chấn", "Thạch Nhân Hộ Pháp": "Golem Đá Hộ Vệ", "Bàn Thạch Chi Tâm": "Trái Tim Đá",
    "Thiên Băng Địa Liệt": "Động Đất", "Sơn Băng Chuỳ · Hoả Sơn": "Búa Lở Núi · Dung Nham",
    "Sơn Lở · Thiên Thạch": "Tảng Đá Lăn · Thiên Thạch", "Bàn Cổ Khai Thiên": "Núi Sụp",
    # Bầy Sói
    "Lang Trảo": "Vuốt Sói", "Ngưu Ma Xung": "Bò Rừng Húc", "Thú Huyết": "Máu Dã Thú",
    "Lang Bộ": "Bước Sói", "Thú Hống": "Tiếng Gầm Dã Thú", "Bầy Đàn": "Sức Mạnh Bầy Đàn",
    "Hổ Xé Liên Hoàn": "Chuỗi Cào Xé", "Hồn Lang Quần Kích": "Bầy Sói Hồn", "Thú Thần Phụ Thể": "Hoá Thú",
    "Vạn Thú Cuồng Triều": "Đàn Bò Rừng Giẫm Đạp", "Lang Trảo · Huyết Nguyệt": "Vuốt Sói · Trăng Máu",
    "Lang Bộ · Ảnh Lang": "Bước Sói · Sói Ảo", "Thú Vương Giáng Thế": "Vua Dã Thú",
}

# Thuật ngữ trong mô tả.
TERMS = [
    ("Vân Ấn", "Dấu Gió"), ("Kiên Cố", "Kiên Cường"), ("Thánh Ấn", "Dấu Thánh"), ("Lộc Vương", "Vua Nai"),
    ("hình Bắc Đẩu", "thành chòm sao"), ("Chung cực:", "Huyền thoại:"), ("Tuyệt kỹ:", "Tối thượng:"), ("Biến thức:", "Biến thể:"), ("linh hồ ", "cáo linh hồn "), ("chướng khí", "khí độc"),
    ("phù lôi", "bẫy rune"), ("Phù lôi", "Bẫy rune"), ("lưới phù chú", "lưới rune"), ("gài phù chú", "gài rune"),
    ("trận pháp lửa", "vòng phép lửa"), ("linh hoả", "tinh linh lửa"), ("thạch nhân", "golem đá"),
    ("linh lộc", "nai thần"), ("cuồng thần", "chiến thần cuồng nộ"), ("thú vương", "vua dã thú"),
    ("linh quang", "ánh sáng"), ("kiếm mây", "kiếm bạc"), ("hồn thú rừng", "linh hồn muông thú"),
    ("hồn bò rừng", "linh hồn bò rừng"), ("Hồn bò rừng", "Linh hồn bò rừng"), ("hồn thú vào thân", "sức mạnh dã thú vào thân"),
    ("Thân pháp như mây trôi", "Nhẹ như gió"), ("Thương thuật phá trận", "Giáo binh xé trận"),
    ("Chấn sơn quyền", "Sức mạnh của núi"), ("Thú chiến sĩ", "Chiến binh dã thú"),
    ("Thánh kỵ sĩ", "Hiệp sĩ ánh sáng"), ("Băng pháp", "Pháp sư băng"),
]

# Tâm Pháp → Ấn Ký: (tên cũ, tên mới, hệ mới, mô tả mới)
INNER = {
    "Kim Cương Bất Hoại Công": ("Ấn Kim Cương", "Bền", "Ấn khắc trên giáp: tăng giáp, giảm sát thương nhận vào."),
    "Thái Cực Nhu Vân Quyết": ("Ấn Dòng Chảy", "Mềm", "Mềm thắng cứng: đỡ đòn thành công hồi lại mana."),
    "Huyễn Ảnh Mê Tung Bộ": ("Ấn Ảo Ảnh", "Ảo", "Bước chân hư ảo: tăng né tránh, né thành công để lại tàn ảnh."),
    "Cửu Dương Liệt Hỏa Kinh": ("Ấn Mặt Trời Đỏ", "Lửa", "Sức nóng mặt trời: kỹ năng lửa gây thêm sát thương bỏng."),
    "Huyền Băng Hàn Thủy Pháp": ("Ấn Hồ Băng", "Nước", "Hơi lạnh hồ sâu: đòn đánh có tỉ lệ làm chậm."),
    "Thanh Mộc Trường Sinh Quyết": ("Ấn Cây Sự Sống", "Rừng", "Sinh khí cây cỏ: hồi máu liên tục, tăng hồi phục nhận được."),
    "Thiết Bố Sam": ("Ấn Áo Giáp Sắt", "Bền", "Đứng vững như tường: miễn đẩy lùi khi máu trên 50%."),
    "Lăng Ba Vi Bộ": ("Ấn Bước Sóng", "Mềm", "Bước nhẹ trên sóng: lướt tốn ít thể lực hơn, tăng tốc độ di chuyển."),
    "Ảo Tâm Thiên Biến": ("Ấn Vạn Hình", "Ảo", "Biến hoá khôn lường: chí mạng có tỉ lệ làm mới hồi chiêu ngắn nhất."),
    "Hỏa Long Phần Thiên": ("Ấn Rồng Lửa", "Lửa", "Rồng lửa ngủ trong tim: chuỗi đòn đánh thường tích lửa rồi nổ."),
    "Bích Hải Triều Sinh": ("Ấn Thuỷ Triều", "Nước", "Thuỷ triều dâng: mana đầy tăng sát thương kỹ năng."),
    "Vạn Mộc Quy Nguyên": ("Ấn Rễ Cổ Thụ", "Rừng", "Rễ cây hút đất: đứng yên hồi máu và mana nhanh."),
}


def main():
    s = open(PATH, encoding="utf-8").read()
    for old in NODES:
        n = s.count('("%s"' % old)
        assert n == 1, "%s xuất hiện %d lần" % (old, n)
    # Một lượt regex (tên dài trước) để tên mới không bị thay lần nữa; gồm cả tham chiếu chéo trong mô tả.
    pattern = re.compile("|".join(re.escape(k) for k in sorted(NODES, key=len, reverse=True)))
    s = pattern.sub(lambda m: NODES[m.group(0)], s)
    for old, new in SCHOOLS.items():
        assert s.count('"name": "%s"' % old) == 1, old
        s = s.replace('"name": "%s"' % old, '"name": "%s"' % new)
    for old, new in WEAPONS.items():
        s = s.replace(old, new)
    for old, new in TERMS:
        s = s.replace(old, new)
    for old, (name, system, desc) in INNER.items():
        m = re.search(r'\("%s", "([^"]+)", (\d), "[^"]*", ("[^"]+")\)' % re.escape(old), s)
        assert m, old
        s = s.replace(m.group(0), '("%s", "%s", %s, "%s", %s)' % (name, system, m.group(2), desc, m.group(3)))
    s = s.replace("# Nội dung Võ Học", "# Nội dung Chiến Kỹ").replace("# Tâm Pháp: (tên", "# Ấn Ký: (tên")
    open(PATH, "w", encoding="utf-8").write(s)
    print("[fantasy_rename] nodes=%d schools=%d inner=%d" % (len(NODES), len(SCHOOLS), len(INNER)))


if __name__ == "__main__":
    main()
