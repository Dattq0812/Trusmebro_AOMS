# AOMS — Apartment Operations Management System

AOMS là hệ thống quản lý vận hành chung cư, gồm API backend dùng chung, ứng dụng quản trị Android và ứng dụng Flutter dành cho cư dân. Ba thành phần được đặt trong cùng repository và tích hợp qua REST API.

## Thành phần

| Thư mục | Ứng dụng | Công nghệ |
|---|---|---|
| [`backend/`](./backend/) | API, xác thực, nghiệp vụ và dữ liệu dùng chung | Node.js, Express, PostgreSQL, JWT |
| [`Flutter/`](./Flutter/) | Ứng dụng cư dân: căn hộ, hóa đơn, thanh toán, sự cố, tiện ích, khách thăm và thông báo | Flutter, Dart, Riverpod |
| [`android-admin/`](./android-admin/) | Ứng dụng quản trị: căn hộ, thu phí, sự cố, dịch vụ, thông báo và báo cáo | Android, Java, Retrofit |

Backend kiểm tra danh tính và quyền truy cập cho các API; ứng dụng không thay thế việc phân quyền phía máy chủ. Mô hình use case được mô tả trong [`backend/usecase.puml`](./backend/usecase.puml).

## Yêu cầu

- Node.js và npm.
- PostgreSQL; có thể dùng Supabase PostgreSQL nếu cấu hình phù hợp.
- Flutter SDK theo phiên bản trong [`Flutter/pubspec.yaml`](./Flutter/pubspec.yaml).
- Android Studio, Android SDK và JDK 17 trở lên để xây dựng ứng dụng Android Admin.

## Bắt đầu

### Backend

```powershell
cd backend
npm ci
```

Tạo file `backend/.env` từ [`backend/.env.example`](./backend/.env.example), rồi cấu hình `DATABASE_URL`, `JWT_SECRET` và các biến môi trường cần thiết. Không đưa file `.env` hoặc thông tin xác thực vào Git.

Khởi tạo schema bằng migrations và seed phát triển:

```powershell
npm run db:setup
```

Chạy API và kiểm tra:

```powershell
npm start
curl http://localhost:3000/health
```

Chạy kiểm thử backend:

```powershell
npm test
```

Xem [`backend/README.md`](./backend/README.md) để biết cấu hình database, migrations, seed và hướng dẫn phát triển chi tiết. Không chạy seed dữ liệu phát triển trên production.

### Ứng dụng Flutter cho cư dân

```powershell
cd Flutter
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

`10.0.2.2` là địa chỉ để Android Emulator truy cập backend đang chạy trên máy phát triển. Với thiết bị thật hoặc môi trường khác, thay `API_BASE_URL` bằng địa chỉ backend phù hợp.

### Android Admin

Mở thư mục `android-admin` trong Android Studio, hoặc chạy từ PowerShell:

```powershell
cd android-admin
.\gradlew.bat testDebugUnitTest
.\gradlew.bat installDebug -PapiBaseUrl=http://10.0.2.2:3000
```

Đổi `apiBaseUrl` theo môi trường nếu backend không chạy trên máy phát triển.

## Cấu trúc repository

```text
AOMS/
├── backend/       # REST API, migrations, scripts và tests
├── Flutter/       # Ứng dụng di động cho cư dân
└── android-admin/ # Ứng dụng Android cho ban quản lý và kỹ thuật
```

## Bảo mật

- Chỉ dùng dữ liệu mẫu trong môi trường phát triển hoặc kiểm thử riêng.
- Không commit `.env`, mật khẩu, JWT secret, khóa ký ứng dụng hay dữ liệu cư dân thật.
- Không đưa seed dữ liệu phát triển vào production.
