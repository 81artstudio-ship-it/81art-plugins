# Cập nhật plugin 81ART

- Với plugin mới, thiết kế tải lại nóng ngay từ bản đầu nếu 81ART Tools Runtime hỗ trợ.
- Khi chỉnh plugin hiện có, giữ nguyên ID, profile reload, danh sách và thứ tự file, phạm vi module và cơ chế shutdown nếu bản mới tương thích. Nạp lại qua Runtime và tái sử dụng các native command đã đăng ký. Dừng tool, timer hoặc hộp thoại đang mở trước khi thay mã.
- Đổi profile và ghi rõ yêu cầu mở lại SketchUp nếu thay cơ chế đăng ký giao diện, phạm vi nạp, phụ thuộc native hoặc thành phần không thể nạp an toàn trong phiên. Bản nền đầu tiên bổ sung reload cũng cần mở lại một lần.
- Phát hành gói RBZ và mục tương ứng trong versions.json cùng một commit. Đối chiếu tên file, phiên bản, dung lượng và SHA-256 sau khi cập nhật GitHub. Nêu rõ mức kiểm thử SketchUp thực tế.
