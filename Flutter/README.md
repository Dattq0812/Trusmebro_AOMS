# AOMS Flutter Client (`flutter_apt`)

Ứng dụng Flutter dành cho **Cư dân (`CU_DAN`)** thuộc hệ thống quản lý vận hành chung cư **AOMS** (tích hợp backend `Dattq0812/Trusmebro_AOMS`).

## Tính năng đã tích hợp với Backend (Phase 1–6)
- **Xác thực & Phiên đăng nhập:** `POST /api/auth/dang-nhap`, `GET /api/me`, lưu JWT an toàn với `FlutterSecureStorage`, tự động đăng xuất khi `401`, chuyển đổi URL backend và kiểm tra `GET /health`.
- **Căn hộ & Biểu phí:** `GET /api/can-ho`, `GET /api/can-ho/:id`, `GET /api/khoan-phi`.
- **Hóa đơn, Công nợ & Thanh toán:** `GET /api/hoa-don` (lọc theo tháng), `GET /api/hoa-don/:id`, `GET /api/cong-no`, `POST /api/thanh-toan`, `GET /api/thanh-toan`, `GET /api/hoa-don/:id/bien-lai`.
- **Sự cố:** `GET /api/su-co` (lọc theo trạng thái), `POST /api/su-co`, `GET /api/su-co/:id` (kèm timeline xử lý), `POST /api/su-co/:id/danh-gia`.
- **Tiện ích, Thang máy, Khách thăm & Dịch vụ:** `GET /api/tien-ich`, `POST /api/tien-ich/:id/dat-cho`, `DELETE /api/dat-tien-ich/:id`, `GET/POST /api/thang-may/dang-ky`, `GET/POST /api/khach-tham`, `GET/POST /api/dang-ky-dich-vu`.
- **Thông báo:** `GET /api/thong-bao`, `PATCH /api/thong-bao/:id/da-doc`, đếm thông báo chưa đọc trên Trang chủ.

## Chạy ứng dụng

```powershell
flutter pub get

# Android Emulator trỏ về backend local
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000

# Hoặc trỏ trực tiếp tới backend Render
flutter run --dart-define=API_BASE_URL=https://trusmebro-aoms-backend.onrender.com
```

Bạn cũng có thể đổi địa chỉ backend trực tiếp trong ứng dụng (nút **Máy chủ** ở màn hình Đăng nhập hoặc trong tab **Tài khoản**).
