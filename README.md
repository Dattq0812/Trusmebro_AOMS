# AOMS Flutter Client (`flutter_apt`)

Ứng dụng Flutter dành cho **Cư dân (`CU_DAN`)** thuộc hệ thống quản lý vận hành chung cư **AOMS**, đồng bộ hoàn chỉnh với `Dattq0812/Trusmebro_AOMS` (nhánh `backend` `a5d9bec` và `Main`/`monorepo` `a3944f1`/`f909657`).

## Tính năng đã tích hợp với Backend (Phase 1–7+ & Migrations 001–017)
- **Xác thực & Ràng buộc phiên theo máy chủ:** `POST /api/auth/dang-nhap`, `GET /api/me`, lưu JWT gắn kèm URL backend trong `FlutterSecureStorage`, tự động đăng xuất & xóa token khi đổi máy chủ (không gửi nhầm token sang môi trường mới), tự đăng xuất khi `401`, kiểm tra `GET /health`.
- **Căn hộ & Biểu phí:** `GET /api/can-ho`, `GET /api/can-ho/:id` (4 tab Tổng quan / Hợp đồng / Hóa đơn / Sự cố, đầy đủ `tang`, `soPhongNgu`, `soPhongTam`, `huong`, `trangThaiCanHo`, `maDongHoDien`, `maDongHoNuoc`, `ghiChuBanGiao`), `GET /api/khoan-phi` (hỗ trợ cả chu kỳ tháng `THANG` và chu kỳ tuần `TUAN`).
- **Hợp đồng thuê & Mở/chia sẻ PDF + Xác nhận 2 bên:** `GET /api/hop-dong`, `GET /api/hop-dong/:id`, tải tài liệu PDF `GET /api/hop-dong/:id/tai-lieu`, **mở xem trực tiếp (`open_filex`) & chia sẻ/lưu PDF (`share_plus`)**, xác nhận bản dự thảo PDF 2 bên `POST /api/hop-dong/:id/xac-nhan`, banner nhắc hợp đồng cần xác nhận trên Trang chủ.
- **Hóa đơn, Phụ thu quá hạn & Thanh toán QR giả lập:**
  - `GET /api/hoa-don`, `GET /api/hoa-don/:id`, `GET /api/cong-no`, `GET /api/hoa-don/:id/bien-lai`.
  - Ưu tiên trạng thái & số ngày quá hạn thời gian thực từ view `v_hoa_don_phi_thuc_te` (`ngayPhatHanh + 15` ngày), hiển thị `tienGoc`, `tienPhat`, cấp cảnh báo (`NHAC_QUA_HAN`, `CANH_BAO_1`, `CANH_BAO_2`, `CANH_BAO_CUOI`), dòng phụ thu `PHU_THU_QUA_HAN`, tách lọc `CHO_DUYET` và `CHO_XAC_NHAN`.
  - `POST /api/thanh-toan` & `PATCH /api/thanh-toan/:id/xac-nhan-gia-lap`: hỗ trợ **Tiền mặt (`TIEN_MAT`)** chờ Ban quản lý duyệt, và **Chuyển khoản QR giả lập (`CHUYEN_KHOAN`)** với hiển thị mã QR (`qr_flutter`), quét QR chéo 2 thiết bị (`mobile_scanner`), đồng bộ tự động và biên lai giả lập (`thanhToanGiaLap`).
- **Sự cố kèm Vị trí & Ảnh hiện trường:** `GET/POST /api/su-co`, `GET /api/su-co/:id`, `POST /api/su-co/:id/danh-gia`, chọn vị trí (`CAN_HO`, `HANH_LANG`, `HAM_XE`, `KHAC`), chụp/chọn & tải ảnh hiện trường `PUT /api/su-co/:id/anh` (kiểm tra magic bytes JPEG/PNG/WebP <= 5 MB) và xem phóng to ảnh có xác thực JWT `GET /api/su-co/:id/anh`.
- **Tiện ích, Dịch vụ đặt lịch, Thang máy & Khách thăm:**
  - Tiện ích (`GET /api/tien-ich`, `POST /api/tien-ich/:id/dat-cho`, `GET/DELETE /api/dat-tien-ich`): trừ trực tiếp số suất cư dân đã đặt khỏi `gioiHanMoiNguoi`, cho chọn căn hộ `canHoId` khi có nhiều căn cùng tòa, tách cache theo `baseUrl + userId` và cảnh báo rõ nếu dữ liệu cache bị lỗi đồng bộ.
  - Danh mục Dịch vụ (`GET /api/dich-vu`, `GET /api/dich-vu/:id/khung-gio`, `POST /api/dich-vu/:id/dat-cho`, `GET/DELETE /api/dat-dich-vu`), Yêu cầu dịch vụ tự do (`dang-ky-dich-vu`), Thang máy (`thang-may/dang-ky`).
  - Khách thăm (`GET/POST /api/khach-tham`): hiển thị đầy đủ trạng thái ra/vào (`DA_DANG_KY`, `DA_VAO`, `DA_RA`).
- **Thông báo, Xử lý lỗi nghiêm ngặt & Giao diện:** `GET /api/thong-bao`, `PATCH /api/thong-bao/:id/da-doc`, báo lỗi rõ `ApiException` khi response danh sách sai cấu trúc (không che giấu thành danh sách rỗng), Dark/Light Mode và co giãn cỡ chữ/biểu tượng an toàn.

## Chạy ứng dụng & Kiểm thử

```powershell
flutter pub get
flutter analyze
flutter test

# Windows Desktop trỏ backend local
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:3000

# Android Emulator trỏ backend local
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000

# Hoặc trỏ trực tiếp tới backend Render
flutter run --dart-define=API_BASE_URL=https://trusmebro-aoms-backend.onrender.com
```
