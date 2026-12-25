# 81ART Phong Thủy — 0.1.0 thử nghiệm

Plugin độc lập dành cho SketchUp 2022/2023/2026, sử dụng 81ART Tools >= 1.8.22. Mục tiêu là kiểm tra mặt bằng theo Bát Trạch; **chưa phải bản phát hành ổn định**.

## Cách sử dụng
1. Cài RBZ thủ công từ Extension Manager; mở lại SketchUp, vào Extensions > 81ART Phong Thủy hoặc tùy chỉnh Workspace để thêm lệnh.
2. Nhập năm sinh đã quy đổi về năm âm lịch (1900–2099) và giới tính. Người sinh đầu năm dương lịch cần xác định lại năm âm lịch.
3. Thoát chỉnh group/component, chọn tâm nhà trên mặt bằng; nhập hướng Bắc so với +Y của model hoặc bấm một điểm về phía Bắc tính từ tâm.
4. Nhập hướng nhà tính theo độ từ Bắc, hoặc bấm 2 điểm từ trong ra ngoài vuông góc mặt tiền. Vị trí cửa, bếp, giường được kiểm tra riêng bằng điểm tính từ tâm.
5. Đặt la bàn thành một nhóm mới trên mặt phẳng XY, cao hơn tâm 2 mm. Dùng Undo để bỏ, dùng Move/Rotate/Scale hoặc ẩn/xóa group như đối tượng SketchUp. Khi xoay/scale thủ công, thông tin lưu trong group không tự cập nhật; nếu cần số độ chính xác, đặt lại từ dialog.
6. Xuất SVG độc lập của đồ hình, với Bắc ở trên; đây không phải bản chụp model.

## Nguồn và giới hạn
- Nguyễn Đình Tuấn, *Giải mã phong thủy hướng nhà*, NXB Hồng Đức, 2023 (ảnh bìa và trang 89 do chủ dự án cung cấp).
- Công thức cung mệnh trước/sau 2000: https://phongthuyminhtuan.com/cung-menh-trong-phong-thuy/
- Quy trình xác định tâm, hướng và ví dụ 1991: https://phongthuyminhtuan.com/trinh-tu-cac-buoc-kiem-tra-phong-thuy-huong-nha-tot-xau/
- Ma trận tám cung đối chiếu thêm: https://tracuutuvi.com.vn/article/bat-trach-la-gi và https://hocphongthuy.vn/mat-bang-bat-trach-10962.html
- Dùng Bắc 0°, tăng theo chiều kim đồng hồ; các cung 45°, các sơn 15°; tại ranh giới chọn cung tiếp theo theo chiều kim đồng hồ. Cảnh báo gần ranh sơn trong phạm vi 1°.
- 1985 nam: Càn, 73° → Ngũ Quỷ, Giáp. 1991 nam: Ly, 132° → Thiên Y, Tốn. Các trường hợp là kiểm tra quy tắc tham chiếu, không chứng minh phong thủy có tác động thực tế.
- Vòng **24 sao Phúc Đức chưa được kiểm chứng đầy đủ theo tác giả**; chỉ hiển thị 24 sơn. Không đánh đồng sao với sơn, không suy luận vận hạn hoặc đưa ra khuyến cáo sức khỏe.
- Đọc cung vị trí bếp/giường không thay cho phép chọn hướng riêng. Chưa tự xác định tâm, chưa tự đo Bắc, không hỗ trợ chọn trong group/component, chưa có chỉnh tham số group sau đặt.

## Kiểm tra
- `node test-core.cjs`: 15 ví dụ, 400 cặp năm/giới tính, 9600 phép tra sơn, kiểm tra 2 đồ hình mẫu và ranh giới.
- `node test-ui.cjs`: mô phỏng DOM/callback, điều chỉnh Bắc, kiểm tra trạng thái và xuất SVG.
- Cú pháp JS được kiểm tra bằng Node, SVG kiểm tra XML. Chưa có trình Ruby/SketchUp để kiểm tra syntax Ruby hay thao tác thật; chưa xác nhận khả năng hiển thị thực tế trên SketchUp 2022/2023/2026.
- Cần kiểm thử trên SketchUp: cài/nạp, Workspace, chọn điểm/Esc, model thay đổi, Undo, đặt group và xuất SVG. Chỉ cập nhật versions.json sau khi nghiệm thu; không thêm vào manifest chính thức trong bản thử.
