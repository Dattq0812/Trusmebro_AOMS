# AOMS - Apartment Operations Management System

Hệ thống quản lý vận hành chung cư, gồm:

- **Backend:** Node.js, Express, PostgreSQL và JWT.
- **Android Admin:** ứng dụng cho ban quản lý.
- **Flutter Client:** ứng dụng cho cư dân.
- **Database:** PostgreSQL, quản lý bằng migration có version và seed phát triển.

Các use case chính được mô tả trong [usecase.puml](./usecase.puml), gồm xác thực, quản lý căn hộ, phí và hóa đơn, sự cố, tiện ích, thông báo và báo cáo.

## Cấu trúc dự án

```text
AOMS/
├── backend/
│   ├── src/
│   │   ├── config/
│   │   ├── middleware/
│   │   ├── routes/
│   │   ├── db.js
│   │   └── index.js
│   ├── database/
│   ├── tests/
│   ├── schema.sql
│   ├── scripts/
│   ├── .env.example
│   └── package.json
├── Trusmebro_AOMS/       # Flutter Client
├── android-admin/        # Android Admin, khi checkout nhánh tương ứng
└── usecase.puml
```

## Trạng thái hiện tại

Backend đã hoàn thành:

- Kiểm tra `DATABASE_URL`, `JWT_SECRET` và `PORT`.
- Đăng nhập bằng email/mật khẩu và phát hành JWT.
- Middleware xác thực JWT và phân quyền theo vai trò.
- `GET /health`.
- Validation dữ liệu đăng nhập.
- Response lỗi/thành công được chuẩn hóa.
- CORS allowlist, Helmet, rate limit đăng nhập và giới hạn JSON.
- Timeout PostgreSQL và graceful shutdown.
- Migration `001` cho schema nền, `002` cho auth/căn hộ, `003` cho billing,
  `004` cho sự cố, `005` cho tiện ích/dịch vụ và `006` cho thông báo.
- Seed phát triển idempotent với admin, cư dân, tòa nhà, căn hộ và khoản phí mẫu.
- Phase 3: khoản phí, hóa đơn, thanh toán, duyệt/từ chối, biên lai và công nợ.
- Phase 4: tạo/theo dõi sự cố, tiếp nhận, phân công kỹ thuật, cập nhật trạng thái và đánh giá.
- Phase 5: đặt tiện ích có khóa sức chứa, đăng ký thang máy, khách thăm và đăng ký dịch vụ.
- Phase 6: thông báo theo phạm vi, trạng thái đã đọc và báo cáo quản lý.
- 33 unit/integration tests; bộ DB integration bao phủ luồng billing đến report.

Client không nên tự suy đoán response cho endpoint; dùng hợp đồng API bên dưới.
Migrations `005`/`006` đã được xác minh trên PostgreSQL local riêng. Trước khi
deploy, chạy `npm run migrate` với `DATABASE_URL` trỏ đến database đích; không
chạy seed phát triển trên production.

## Yêu cầu môi trường

- Node.js 18 trở lên.
- npm.
- PostgreSQL hoặc Supabase PostgreSQL.
- Flutter SDK 3.13 trở lên cho `Trusmebro_AOMS`.
- Android Studio/SDK nếu chạy nhánh `android-admin`.

## Chạy backend local

### 1. Cài dependency

```powershell
cd backend
npm install
```

### 2. Cấu hình môi trường

Tạo file `.env` từ [.env.example](./backend/.env.example):

```dotenv
DATABASE_URL=postgresql://user:password@localhost:5432/aoms
JWT_SECRET=thay-bang-chuoi-bi-mat-it-nhat-32-ky-tu
PORT=3000
ALLOWED_ORIGINS=http://localhost:3000
NODE_ENV=development
```

Không commit `.env`, mật khẩu database, JWT secret hoặc dữ liệu thật.
`DATABASE_SSL=false` chỉ dùng cho PostgreSQL local không bật SSL; bỏ biến này
hoặc dùng `true` cho Supabase/production.

### 3. Khởi tạo database

Tạo database `aoms`, sau đó chạy migration và seed phát triển:

```powershell
npm run db:setup
```

Migration được lưu trong [database/migrations](./database/migrations) và có bảng
`schema_migrations` để mỗi migration chỉ chạy một lần. Seed có thể chạy lặp lại
an toàn và chỉ dùng dữ liệu mẫu, không dùng cho production.

Tài khoản mẫu sau khi seed:

```text
admin@chungcu.com
cudan1@gmail.com
```

Mật khẩu mẫu chỉ dành cho môi trường phát triển và không được dùng khi deploy
production. Với Supabase, có thể chạy lần lượt nội dung các file migration trong
SQL Editor rồi chạy seed từ môi trường có `DATABASE_URL`.

Để tạo khoảng 10 bản ghi mỗi bảng nghiệp vụ cho kiểm thử, dùng database local
có tên kết thúc bằng `_test` và chỉ định `AOMS_TEST_DATABASE_URL`:

```powershell
$env:AOMS_TEST_DATABASE_URL = "postgresql://postgres@127.0.0.1:5432/aoms_test"
npm run db:seed:test
```

Script yêu cầu migrations `001–006`, không xóa dữ liệu hiện có và từ chối chạy
nếu URL không trỏ tới database local `_test` hoặc bộ dữ liệu đã tồn tại. Các tài
khoản dữ liệu kiểm thử dùng chung mật khẩu `AomsTest123!`; chỉ dùng trong database
kiểm thử và không dùng cho production.

Seed thực tế ở `..\seed_data.js` cũng mặc định chỉ cho phép local `_test`.
Chỉ dùng trên một Supabase project dành riêng cho kiểm thử; cần đặt
`AOMS_SUPABASE_DATABASE_URL` và `AOMS_ALLOW_SUPABASE_SEED=true` tường minh.
Với Supabase, script tự tạo mật khẩu ngẫu nhiên mạnh và in ra một lần sau khi seed;
hãy lưu an toàn. Không seed dữ liệu thử nghiệm vào project production.

### 4. Khởi động

```powershell
# Development, tự reload khi sửa file
npm run dev

# Production/local run
npm start
```

Kiểm tra server:

```powershell
curl http://localhost:3000/health
```

Response thành công có dạng:

```json
{
  "thanhCong": true,
  "duLieu": {
    "trangThai": "OK",
    "thoiGian": "2026-01-01T00:00:00.000Z"
  }
}
```

### Thử dữ liệu mẫu trực tiếp trên trình duyệt

Mở `GET /api/demo` để xem JSON minh họa mà không cần JWT. Endpoint chỉ trả dữ liệu giả lập cố định, được đánh dấu bằng `chiLaDuLieuMau: true`; endpoint không truy vấn database và không chứa dữ liệu cư dân thật. Các API nghiệp vụ khác vẫn yêu cầu JWT.

Production URL: [https://trusmebro-aoms-backend.onrender.com/api/demo](https://trusmebro-aoms-backend.onrender.com/api/demo)

## Quy ước gọi API

### Base URL

Chọn base URL theo môi trường chạy client:

| Môi trường | Base URL |
|---|---|
| Flutter Web trên cùng máy | `http://localhost:3000` |
| Android Emulator | `http://10.0.2.2:3000` |
| iOS Simulator | `http://127.0.0.1:3000` |
| Thiết bị thật cùng mạng LAN | `http://<IP_MAY_CHAY_BACKEND>:3000` |
| Production | `https://api.<domain-cua-du-an>` |

Không dùng `localhost` trong Android Emulator vì nó trỏ tới chính emulator, không phải máy phát triển.

### Header

Request JSON:

```http
Content-Type: application/json
```

Các API yêu cầu đăng nhập dùng:

```http
Authorization: Bearer <JWT_TOKEN>
```

Token nhận được từ API đăng nhập phải được lưu trong secure storage của client, không lưu hard-code trong source.

### Đăng nhập

```http
POST /api/auth/dang-nhap
Content-Type: application/json
```

Body:

```json
{
  "email": "resident@example.com",
  "matKhau": "password"
}
```

Đăng nhập thành công:

```json
{
  "thanhCong": true,
  "token": "<jwt>",
  "nguoiDung": {
    "id": 1,
    "hoTen": "Nguyen Van A",
    "vaiTro": "CU_DAN"
  }
}
```

Đăng nhập thất bại trả HTTP `401` với thông báo chung. Dữ liệu không hợp lệ trả HTTP `400`.

### Quy ước lỗi

Client nên xử lý tối thiểu các status code:

| Status | Ý nghĩa |
|---:|---|
| `400` | Body/query/params không hợp lệ |
| `401` | Thiếu hoặc sai JWT; email/mật khẩu không đúng |
| `403` | Không đủ quyền |
| `404` | Không tìm thấy route hoặc tài nguyên |
| `429` | Vượt giới hạn đăng nhập |
| `500` | Lỗi máy chủ; không hiển thị chi tiết nội bộ cho người dùng |

Response lỗi có dạng:

```json
{
  "thanhCong": false,
  "loi": "Thông báo lỗi dành cho client",
  "chiTiet": []
}
```

## Tích hợp nhánh `android-admin`

Nhánh Android Admin dùng cùng backend và chịu trách nhiệm cho các thao tác quản trị:

- Đăng nhập với tài khoản có `vaiTro = QUAN_LY`.
- Quản lý căn hộ và cư dân.
- Cấu hình khoản phí, phát hành hóa đơn.
- Duyệt/từ chối thanh toán.
- Tiếp nhận và phân công sự cố.
- Duyệt đăng ký dịch vụ.
- Đăng thông báo và xem báo cáo.

Quy trình tích hợp:

1. Checkout nhánh `android-admin`.
2. Cấu hình `BASE_URL` theo bảng môi trường ở trên.
3. Tạo một lớp `ApiClient` dùng chung để thêm `Content-Type` và JWT.
4. Tạo repository theo từng nhóm API: `auth`, `apartments`, `billing`, `incidents`, `services`, `notifications`.
5. Chặn màn hình quản trị nếu JWT không có vai trò `QUAN_LY`; việc kiểm tra này chỉ phục vụ UX, backend vẫn là nơi quyết định quyền.
6. Khi nhận `401`, xóa token và đưa người dùng về màn hình đăng nhập.

Ví dụ request:

```http
GET /api/can-ho
Authorization: Bearer <admin-jwt>
```

## Tích hợp `Flutter Client`

Thư mục Flutter hiện tại là [Trusmebro_AOMS](./Trusmebro_AOMS). Nhánh client dùng cho cư dân:

- Đăng nhập với tài khoản có `vaiTro = CU_DAN`.
- Xem căn hộ được gắn.
- Xem hóa đơn và công nợ.
- Tạo yêu cầu thanh toán.
- Gửi và theo dõi sự cố.
- Đặt tiện ích, đăng ký thang máy, khai báo khách thăm.
- Xem thông báo và đánh giá sự cố đã hoàn tất.

Nên tổ chức lớp gọi API theo cấu trúc:

```text
lib/
├── core/
│   ├── config/api_config.dart
│   ├── network/api_client.dart
│   └── storage/token_storage.dart
├── features/
│   ├── auth/data/auth_api.dart
│   ├── apartments/data/apartment_api.dart
│   ├── billing/data/billing_api.dart
│   ├── incidents/data/incident_api.dart
│   └── services/data/service_api.dart
└── main.dart
```

Ví dụ cấu hình base URL:

```dart
const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://10.0.2.2:3000',
);
```

Chạy Flutter:

```powershell
cd Trusmebro_AOMS
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

`ApiClient` nên:

1. Gắn `Authorization: Bearer <token>` cho request cần xác thực.
2. Encode body bằng JSON.
3. Kiểm tra HTTP status trước khi decode dữ liệu nghiệp vụ.
4. Chuyển `401` thành trạng thái đăng xuất.
5. Hiển thị lỗi `400`, `403`, `404` và `429` bằng thông báo thân thiện.
6. Có timeout và trạng thái mất mạng.

## API theo giai đoạn

Các nhóm API Phase 1–6 dưới đây đã được triển khai. Mọi API nghiệp vụ yêu cầu
JWT; quyền truy cập theo vai trò và phạm vi dữ liệu được backend kiểm tra.
OpenAPI spec đầy đủ nằm tại [openapi.yaml](./openapi.yaml).

### Xác thực và căn hộ

```text
POST   /api/auth/dang-nhap
GET    /api/me
GET    /api/can-ho
GET    /api/can-ho/:id
POST   /api/can-ho/:id/cu-dan
DELETE /api/can-ho/:id/cu-dan/:nguoiDungId
```

### Phí, hóa đơn và thanh toán — đã triển khai

```text
GET   /api/khoan-phi
POST  /api/khoan-phi
PATCH /api/khoan-phi/:id
POST  /api/hoa-don/phat-hanh
GET   /api/hoa-don
GET   /api/hoa-don/:id
POST  /api/thanh-toan
GET   /api/thanh-toan
PATCH /api/thanh-toan/:id/duyet
PATCH /api/thanh-toan/:id/tu-choi
GET   /api/hoa-don/:id/bien-lai
GET   /api/cong-no
```

Quy trình Phase 3:

1. `QUAN_LY` tạo khoản phí bằng `POST /api/khoan-phi`.
2. `QUAN_LY` phát hành hóa đơn theo tháng bằng `POST /api/hoa-don/phat-hanh`.
3. `CU_DAN` xem hóa đơn của căn hộ đang được gắn.
4. `CU_DAN` tạo yêu cầu thanh toán; giao dịch bắt đầu ở trạng thái `CHO_DUYET`.
5. `QUAN_LY` duyệt hoặc từ chối giao dịch.
6. Khi duyệt, backend cập nhật hóa đơn và tạo biên lai trong cùng transaction.

Body phát hành hóa đơn:

```json
{
  "thang": "2026-11",
  "hanNop": "2026-11-30",
  "canHoId": 3
}
```

`canHoId` là tùy chọn. Nếu bỏ qua, hệ thống phát hành cho các căn hộ có
ít nhất một khoản phí. Mỗi căn hộ và tháng chỉ có một hóa đơn.

### Sự cố — Phase 4

Mọi route yêu cầu JWT. Cư dân chỉ thao tác sự cố do mình
tạo; nhân viên kỹ thuật chỉ xem/cập nhật sự cố đang được phân công.

```text
POST  /api/su-co
GET   /api/su-co
GET   /api/su-co/:id
PATCH /api/su-co/:id/tiep-nhan
PATCH /api/su-co/:id/phan-cong
PATCH /api/su-co/:id/trang-thai
POST  /api/su-co/:id/danh-gia
```

Admin tạo tài khoản kỹ thuật qua `POST /api/nguoi-dung` với `vaiTro: "KY_THUAT"`.
Quy trình sự cố:

1. Cư dân tạo sự cố với `canHoId`, `tieuDe`, `moTa` và `danhMuc` tùy chọn.
2. Admin tiếp nhận sự cố mới (`MOI` → `DA_TIEP_NHAN`).
3. Admin phân công tài khoản `KY_THUAT`.
4. Nhân viên được phân công chuyển trạng thái `DA_TIEP_NHAN` → `DANG_XU_LY` → `DA_HOAN_TAT`.
5. Cư dân tạo đánh giá từ 1 đến 5 điểm sau khi hoàn tất; sự cố chuyển sang `DA_DONG`.

Mọi thao tác và chuyển trạng thái được ghi trong lịch sử sự cố. Body cập nhật
trạng thái ví dụ:

```json
{
  "trangThai": "DANG_XU_LY",
  "ghiChu": "Đã kiểm tra hiện trạng"
}
```

### Tiện ích và dịch vụ — Phase 5

Mọi API yêu cầu JWT. Cư dân chỉ thao tác đăng ký của mình và tiện ích thuộc
tòa nhà mình đang cư trú. Admin tạo tiện ích/khung giờ, xem và duyệt đăng ký.

```text
GET    /api/tien-ich
POST   /api/tien-ich
POST   /api/tien-ich/:id/khung-gio
POST   /api/tien-ich/:id/dat-cho
DELETE /api/dat-tien-ich/:id
POST   /api/thang-may/dang-ky
GET    /api/thang-may/dang-ky
PATCH  /api/thang-may/dang-ky/:id/duyet
PATCH  /api/thang-may/dang-ky/:id/tu-choi
POST   /api/khach-tham
GET    /api/khach-tham
POST   /api/dang-ky-dich-vu
GET    /api/dang-ky-dich-vu
PATCH  /api/dang-ky-dich-vu/:id/duyet
PATCH  /api/dang-ky-dich-vu/:id/tu-choi
```

Tạo tiện ích và khung giờ (Admin):

```json
{
  "toaNhaId": 1,
  "ten": "Phòng sinh hoạt",
  "moTa": "Đặt theo khung giờ",
  "sucChua": 20
}
```

```json
{
  "batDau": "2026-12-20T09:00:00+07:00",
  "ketThuc": "2026-12-20T10:00:00+07:00",
  "sucChua": 10
}
```

Đặt chỗ yêu cầu `khungGioId` và tùy chọn `soLuong` (mặc định 1). Backend khóa
khung giờ trong transaction khi kiểm tra/tạo lượt đặt, để không vượt sức chứa
khi nhiều yêu cầu đồng thời. Hủy lượt đặt bằng `DELETE`; chỉ chủ lượt đặt hoặc
Admin được hủy và không thể hủy sau khi khung giờ bắt đầu.

Đăng ký thang máy yêu cầu `canHoId`, `ngayChuyen` (`YYYY-MM-DD`),
`gioBatDau`, `gioKetThuc`, `ghiChu` tùy chọn. Khai báo khách yêu cầu `canHoId`,
`tenKhach`, `batDau`, `ketThuc` theo ISO 8601 kèm múi giờ; thời gian bắt đầu
không được ở quá khứ. Đăng ký dịch vụ yêu cầu `canHoId`, `tenDichVu`, và
`moTa` tùy chọn. Các yêu cầu bắt đầu ở `CHO_DUYET`; Admin duyệt hoặc từ chối.

### Thông báo và báo cáo — Phase 6

```text
POST  /api/thong-bao
GET   /api/thong-bao
PATCH /api/thong-bao/:id/da-doc
GET   /api/bao-cao/doanh-thu
GET   /api/bao-cao/cong-no
GET   /api/bao-cao/su-co
GET   /api/bao-cao/dich-vu
```

Admin đăng thông báo theo phạm vi `TOAN_KHU`, `TOA_NHA` (kèm `toaNhaId`) hoặc
`CAN_HO` (kèm `canHoId`):

```json
{
  "tieuDe": "Bảo trì hệ thống nước",
  "noiDung": "Tạm ngưng cấp nước từ 09:00 đến 11:00.",
  "phamVi": "TOA_NHA",
  "toaNhaId": 1
}
```

Backend tạo danh sách người nhận từ các quan hệ cư dân đang hiệu lực. Cư dân
chỉ đọc được thông báo trong hộp thư của mình và đánh dấu đã đọc bằng endpoint
PATCH. Admin xem danh sách thông báo cùng số người nhận.

Các API báo cáo chỉ dành cho Admin và hỗ trợ query `thang=YYYY-MM` và
`toaNhaId=<id>` (mỗi bộ lọc đều tùy chọn). Báo cáo trả về dữ liệu tổng hợp theo
tháng/tòa nhà và không cần phân trang.

## Kiểm thử backend

```powershell
cd backend
npm test
```

`npm test` chạy unit/API validation và tích hợp database nếu
`AOMS_TEST_DATABASE_URL` được cấu hình. Tạo một database local riêng có tên kết
thúc bằng `_test`, chạy migrations rồi truyền URL đó (bộ test từ chối host
không phải local hoặc tên DB không có hậu tố `_test`):

```powershell
$env:AOMS_TEST_DATABASE_URL = 'postgresql://postgres@127.0.0.1:5432/aoms_test'
$env:DATABASE_URL = $env:AOMS_TEST_DATABASE_URL
$env:DATABASE_SSL = 'false'
npm run migrate
npm test
```

Integration test tự tạo và dọn fixture; không chạy trên database production.
Migrations được áp dụng theo thứ tự và bỏ qua an toàn những bản đã ghi nhận.

- Đăng nhập thành công/thất bại.
- Truy cập không có token.
- Sai vai trò.
- Phân quyền theo căn hộ.
- Tính hóa đơn và chống phát hành trùng.
- Transaction khi duyệt thanh toán.
- Chuyển trạng thái sự cố và giới hạn đánh giá.
- Kiểm tra sức chứa tiện ích.

## Quy tắc phát triển

- Mọi SQL dùng query parameter, không nối chuỗi dữ liệu từ request.
- Mọi API nghiệp vụ phải xác thực JWT và kiểm tra quyền ở server.
- Nghiệp vụ thay đổi nhiều bảng phải dùng PostgreSQL transaction.
- Không trả `mat_khau_hash`, SQL, stack trace hoặc secret cho client.
- Mỗi API mới cần validation, status code, test và cập nhật tài liệu.
- Tách commit theo phase; tham khảo [IMPLEMENTATION_PLAN.md](./IMPLEMENTATION_PLAN.md).
