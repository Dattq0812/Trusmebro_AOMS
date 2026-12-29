# AOMS Flutter Client (`flutter_apt`)

Ứng dụng Flutter dành cho **Cư dân (`CU_DAN`)** thuộc hệ thống quản lý vận hành chung cư **AOMS** (tích hợp đầy đủ backend `Dattq0812/Trusmebro_AOMS`, tương thích cả nhánh `Main` và `backend`).

## Tính năng đã tích hợp với Backend (Phase 1–7+)
- **Xác thực & Phiên đăng nhập:** `POST /api/auth/dang-nhap`, `GET /api/me`, lưu JWT an toàn với `FlutterSecureStorage`, tự động đăng xuất khi `401`, chuyển đổi URL backend và kiểm tra `GET /health`.
- **Căn hộ & Biểu phí:** `GET /api/can-ho`, `GET /api/can-ho/:id` (hiển thị đầy đủ `tang`, `soPhongNgu`, `soPhongTam`, `huong`, `trangThaiCanHo`, `maDongHoDien`, `maDongHoNuoc`, `ghiChuBanGiao` và 4 tab Tổng quan / Hợp đồng / Hóa đơn / Sự cố), `GET /api/khoan-phi`.
- **Hợp đồng thuê & Xác nhận PDF 2 bên:** `GET /api/hop-dong`, `GET /api/hop-dong/:id`, tải tài liệu PDF `GET /api/hop-dong/:id/tai-lieu` (kiểm tra header `%PDF-`), xác nhận bản dự thảo PDF `POST /api/hop-dong/:id/xac-nhan` (chủ sở hữu & người thuê), nhắc nhở hợp đồng chờ xác nhận ngay trên Trang chủ.
- **Hóa đơn, Phụ thu quá hạn & Thanh toán:**
  - `GET /api/hoa-don` (lọc theo tháng), `GET /api/hoa-don/:id`, `GET /api/cong-no`, `GET /api/hoa-don/:id/bien-lai`.
  - Hỗ trợ đầy đủ cơ chế quá hạn & phụ thu Phase 7+: hiển thị `tienGoc`, `tienPhat`, `soNgayQuaHan`, mức cảnh báo (`NHAC_QUA_HAN`, `CANH_BAO_1`, `CANH_BAO_2`, `CANH_BAO_CUOI`), dòng phụ thu `PHU_THU_QUA_HAN`, nguồn phát hành (`TU_DONG`/`THU_CONG`) và liên kết trực tiếp tới Hợp đồng thuê (`hopDongId`).
  - `POST /api/thanh-toan` & `GET /api/thanh-toan`: chuyển khoản dùng mã do backend tạo; tiền mặt chờ Ban quản lý duyệt. Khi backend bật chế độ thử nghiệm trên database cách ly, cư dân có thể xem QR mẫu, sao chép tên ngân hàng, số tài khoản và nội dung mẫu, hoặc mở lại QR từ lịch sử.
  - Để quét: mở QR trên một thiết bị, đăng nhập cùng tài khoản cư dân trên thiết bị khác, vào **Hóa đơn & Thanh toán** và chọn biểu tượng quét QR. App đối chiếu QR với giao dịch giả lập của tài khoản rồi gọi `PATCH /api/thanh-toan/:id/xac-nhan-gia-lap`; màn QR tự cập nhật kết quả. Cần cấp quyền camera. Có thể dùng nút xác nhận giả lập thủ công thay cho quét.
  - Ngân hàng và tài khoản không có thật, không dùng để chuyển tiền. Quét trong app cư dân chỉ mô phỏng xác nhận, không chứng minh đã nhận tiền; quét bằng app ngân hàng hoặc nhập thông tin thủ công không tự xác nhận. Biên lai được đánh dấu giả lập. Nếu QR thử nghiệm chưa được cấu hình, backend từ chối tạo chuyển khoản mới; chỉ tiền mặt chờ quản lý duyệt.
- **Sự cố:** `GET /api/su-co` (lọc theo trạng thái), `POST /api/su-co`, `GET /api/su-co/:id` (kèm timeline xử lý), `POST /api/su-co/:id/danh-gia`.
- **Tiện ích, Dịch vụ đặt khung giờ, Thang máy & Khách thăm:**
  - Tiện ích: `GET /api/tien-ich`, `POST /api/tien-ich/:id/dat-cho` (giới hạn `gioiHanMoiNguoi`), `GET /api/dat-tien-ich`, `DELETE /api/dat-tien-ich/:id` (kèm fallback lưu cục bộ nếu backend cũ).
  - Dịch vụ theo danh mục & đặt lịch: `GET /api/dich-vu`, `GET /api/dich-vu/:id/khung-gio`, `POST /api/dich-vu/:id/dat-cho`, `GET /api/dat-dich-vu`, `DELETE /api/dat-dich-vu/:id`.
  - Yêu cầu dịch vụ tự do, thang máy & khách thăm: `GET/POST /api/dang-ky-dich-vu`, `GET/POST /api/thang-may/dang-ky`, `GET/POST /api/khach-tham`.
- **Thông báo & Giao diện:** `GET /api/thong-bao`, `PATCH /api/thong-bao/:id/da-doc`, Dark Mode / Light Mode / Hệ thống, co giãn cỡ chữ & biểu tượng (`applyTextScaling`) an toàn không overflow.

## Chạy ứng dụng & Kiểm thử

```powershell
flutter pub get

# Kiểm tra phân tích tĩnh và chạy unit/widget test
flutter analyze
flutter test

# Android Emulator trỏ về backend local
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000

# Hoặc trỏ trực tiếp tới backend Render
flutter run --dart-define=API_BASE_URL=https://trusmebro-aoms-backend.onrender.com
```

Bạn cũng có thể đổi địa chỉ backend trực tiếp trong ứng dụng (nút **Máy chủ** ở màn hình Đăng nhập hoặc trong tab **Tài khoản**).
