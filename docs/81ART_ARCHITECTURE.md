# 81ART — Bản đồ sở hữu chức năng và quy chuẩn kế thừa (v1.1)
Ngày 02/01/2027. Phạm vi thực thi đợt này: Cabinet, Drawer, AI Agent. Các nhóm còn lại là ranh giới thiết kế để rà soát tiếp, không phải chứng nhận đã sửa toàn bộ plugin.

| Chủ sở hữu | Trách nhiệm | Không làm |
|---|---|---|
| Tools / Runtime | Vòng đời, tài khoản, đăng ký command, khóa tác vụ, cập nhật RBZ, API chung | Không chứa thuật toán từng loại nội thất |
| Workspace | Tìm, phân nhóm, gọi command, hiển thị toolbar | Không sao chép thuật toán hoặc dữ liệu mẫu |
| Kết cấu tủ (Cabinet) | Thư viện mẫu sản xuất, preset, đọc/kiểm tra SKP, đổi kích thước, dựng nội thất theo mẫu | Không nhân bản thư viện AI; không bóc phụ kiện thay Gia công |
| Tạo hộp / thùng tủ (Drawer) | Hộp cơ bản, 4 thành, thùng đơn giản, Pegboard, chỉnh trục; chọn khối và mặt trước để gọi Cabinet | Không tự lưu hoặc tự resize mẫu kết cấu đã học |
| AI Agent | Hiểu lệnh, chọn công cụ, gọi API có điều kiện và báo kết quả | Không tự đọc thư mục mẫu, không sửa thuật toán của plugin khác, không tự học mẫu chưa được duyệt |
| Gia công | Kiểm tra/bóc vật tư, bản lề, ray, chuẩn hóa vật liệu sản xuất | Không là nguồn quy tắc dựng tủ |
| Điện | Ray đèn, đèn, LED, thống kê thuộc điện | Không lặp thuật toán kết cấu tủ |
| Gạch / ốp lát | Chọn mốc, hướng, kiểu lát, gạch và hoàn thiện | Không tự tạo bản sao chức năng điện |
| Xuất view / trình bày | Xuất hồ sơ/ảnh; sử dụng API dữ liệu từ chủ sở hữu | Không sửa model ngoài phạm vi lệnh |
| Phong thủy / Lỗ Ban | Đo và tham khảo theo phương pháp/nguồn đã xác định | Không thay đổi kết cấu tự động |

## Dữ liệu chung
- Cabinet sở hữu thư mục người dùng đã tồn tại: APPDATA/81ART/AI_Templates (ngoài thư mục cài plugin). Mỗi mẫu có ID 12 ký tự hex, model.skp, meta.json, SHA256, kích thước, nhóm, ghi chú và trạng thái kiểm tra.
- Mẫu chuẩn bếp dưới nằm trong gói Cabinet; khi dùng lần đầu được nhập vào chính thư viện chung. Mẫu mặc định riêng từ Drawer 1.1.x được nhập khi cần, không xóa file gốc. Không yêu cầu chọn file nếu dùng mẫu tích hợp.
- Lưu mẫu và nhập SKP chỉ sau thao tác người dùng. Export tạo thư mục library.json và các mẫu; import kiểm tra hash/ID và đọc hình học thực tế. Không ghi đè thư viện cũ, mẫu trùng hash dùng lại. Xóa mẫu chuyển sang .trash, không xóa vĩnh viễn.
- Thay đổi kích thước theo khoảng trống; không Scale toàn cụm. Giữ các khoảng khóa, dày ván, tiết diện thanh hẹp; nếu kiểm tra hình học thất bại, hoàn tác. Dữ liệu CNC, hướng vân, phần cứng vẫn cần nghiệm thu.

## Hợp đồng API Runtime
- cabinet.templates.save.v1(name,category,notes) lưu mẫu đang chọn; cabinet.templates.insert.v1(id,raw,fit) chèn cạnh model hoặc chia hộc (giữ cách cũ).
- cabinet.library.catalog.v1(limit), match.v1(message), find.v1(id), dimensions.v1(id,raw,fit), repeat.v1(raw) đọc/kiểm tra; choose.v1() chọn ID; open.v1() mở quản lý.
- cabinet.library.fit.v1(id,front,expected_source) dựng tại khối chọn root-level; Cabinet xác thực nguồn, giữ khóa và một Undo.
- default.v1, builtin.v1, import.v1, export.v1, import_folder.v1, edit.v1, remove.v1, set_default.v1, reset_default.v1 quản lý mẫu. Các API mutation chỉ Cabinet sở hữu lease; Drawer gọi từ entry đã kiểm tra, không giữ lease Drawer khi gọi Cabinet.
- Không yêu cầu client phụ thuộc tên module nội bộ, địa chỉ thư mục hoặc tự thực hiện cùng thuật toán. ID và schema thay đổi không tương thích phải tạo API v2; vẫn giữ v1 cho plugin cũ.

## Trước khi phát triển plugin tiếp theo
1. Xác định rõ chủ sở hữu nghiệp vụ, tận dụng service hiện có; không copy code hoặc tự đọc file của plugin khác.
2. Ghi input/output, phiên bản tối thiểu, quyền model/storage và phạm vi Undo.
3. Tách công cụ chọn đối tượng, trình bày, thuật toán, dữ liệu; chỉ owner ghi dữ liệu.
4. Kiểm thử hợp đồng, lỗi/cancel, khi plugin phụ thuộc thiếu, khóa tác vụ, cài đặt khác thứ tự, cập nhật và dữ liệu cũ.
5. Cập nhật RBZ + versions.json đồng bộ; không gọi đạt sản xuất khi chưa kiểm tra native SketchUp 2022/2023/2026.
