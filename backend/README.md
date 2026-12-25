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
  `004` cho sự cố, `005` cho tiện ích/dịch vụ, `006` cho thông báo và `007`
  cho hợp đồng thuê, catalog dịch vụ/đặt chỗ và thông tin căn hộ chi tiết.
- Seed phát triển idempotent với admin, cư dân, tòa nhà, căn hộ và khoản phí mẫu.
- Phase 3: khoản phí, hóa đơn, thanh toán, duyệt/từ chối, biên lai và công nợ.
- Phase 4: tạo/theo dõi sự cố, tiếp nhận, phân công kỹ thuật, cập nhật trạng thái và đánh giá.
- Phase 5: đặt tiện ích có khóa sức chứa, đăng ký thang máy, khách thăm và đăng ký dịch vụ.
- Phase 6: thông báo theo phạm vi, trạng thái đã đọc và báo cáo quản lý.
- Phase 7: hợp đồng thuê, tự động lập hóa đơn/nhắc hạn, catalog và đặt dịch vụ có quota,
  tra cứu nhân viên kỹ thuật và hồ sơ chi tiết căn hộ.
- Phase 8: cảnh báo quá hạn theo cấp, phụ thu idempotent, metadata hóa đơn và báo cáo công nợ chi tiết; scheduler phụ thu mặc định tắt.
- Unit/API tests và database integration tests cho các luồng billing, sự cố, dịch vụ,
  thông báo, Phase 7 và logic phụ thu Phase 8.

Client không nên tự suy đoán response cho endpoint; dùng hợp đồng API bên dưới.
Trước khi deploy, chạy `npm run migrate` với `DATABASE_URL` trỏ đến database
đích; migrations `007` và `008` bổ sung schema mới nhưng không xóa dữ liệu cũ.
Migration `008` và job phụ thu cần được review/backup trước khi áp dụng; giữ
`OVERDUE_PENALTY_ENABLED=false` cho đến khi có phê duyệt. Không chạy seed phát
triển trên production.

## Tiến độ đồng bộ client và backend (25/12/2026)

Đây là đối chiếu mã nguồn tĩnh; chưa thay thế build, integration test với đúng
database hoặc xác minh backend production đang chạy.

| Luồng | Flutter Client (cư dân) | Android Admin (quản lý/kỹ thuật) |
|---|---|---|
| Đăng nhập và phân quyền | Đăng nhập `CU_DAN`, gọi `/api/me`, lưu JWT bằng secure storage. | Hỗ trợ phiên `QUAN_LY`/`KY_THUAT`; backend vẫn là nơi quyết định quyền. |
| Căn hộ | Đọc hồ sơ mở rộng như tầng/phòng, trạng thái và mã đồng hồ. | Quản lý căn hộ/cư dân cơ bản; model hiện chưa có các trường hồ sơ mở rộng. |
| Hóa đơn và thanh toán | Model/UI hỗ trợ tiền gốc, phụ thu, cấp cảnh báo và phương thức thanh toán theo API backend mới. | Có quy trình hóa đơn/thanh toán cơ bản; chưa hiển thị metadata phụ thu hoặc nguồn phát hành mới. |
| Hợp đồng | Có danh sách/chi tiết, tải PDF và xác nhận của các bên theo nhánh client hiện tại. | Chưa có màn/API quản lý hợp đồng, tài liệu PDF, ký và chấm dứt. |
| Dịch vụ | Có catalog, slot/quota, đặt/hủy dịch vụ; vẫn hỗ trợ tiện ích và đăng ký kiểu cũ. | Có tiện ích và luồng đăng ký cơ bản; chưa có catalog/booking dịch vụ theo slot và quota. |
| Công nợ và kỹ thuật | Hiển thị phụ thu trong hóa đơn cư dân; không dùng báo cáo quản trị. | Chưa gọi báo cáo công nợ quá hạn chi tiết hoặc danh bạ `/api/nhan-vien/ky-thuat`. |

### Trạng thái các nhánh

- `Main` (`1d97338`) đã nhận phần backend Phase 7, migrations đến `007`.
- Nhánh monorepo `integrate/backend-phase7-main` (`35c7e95`) có thêm backend
  Phase 8/migration `008`; nhánh này chưa được nhập vào `Main`.
- Nhánh backend độc lập `backend` (`690329a`) đã có migrations `001–011`, gồm
  xác nhận PDF hợp đồng và các sửa đổi quy tắc/schema hóa đơn sau Phase 8. Các
  migrations `009–011` và code tương ứng chưa được đưa vào nhánh monorepo này.
- Nhánh Flutter client mới nhất đã có các luồng hợp đồng/PDF, phụ thu và catalog
  dịch vụ. Nhánh Android Admin hiện chưa phản ánh các API quản trị mới nêu trên.
- Nội dung Flutter/Android Admin trong workspace khác các snapshot đã push; hãy
  đối chiếu/review thay đổi trước khi phát hành, không coi tên nhánh là bằng
  chứng rằng mã nguồn local và remote giống nhau.

### Việc còn lại trước khi phát hành đồng bộ

1. Đưa backend migrations `009–011` cùng API/job liên quan vào nhánh monorepo
   sau khi review, rồi hợp nhất nhánh tích hợp vào `Main`.
2. Bổ sung Android Admin cho quản lý hợp đồng, catalog dịch vụ/slot/quota, hồ sơ
   căn hộ mở rộng và hiển thị/báo cáo phụ thu quá hạn.
3. Chạy build/test client và integration test backend trên PostgreSQL test DB
   cùng migrations tương ứng; đối chiếu lại URL backend của từng bản ứng dụng.
4. Giữ `OVERDUE_PENALTY_ENABLED=false` trên production cho đến khi chính sách,
   migrations, backup và quy trình vận hành được duyệt.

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
# Tự động chạy hóa đơn mỗi giờ khi server khởi động (mặc định bật).
INVOICE_SCHEDULER_ENABLED=true
# Tùy chọn: khoảng lặp tối thiểu 60000 ms.
INVOICE_SCHEDULER_INTERVAL_MS=3600000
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

Script yêu cầu migrations `001–008`, không xóa dữ liệu hiện có và từ chối chạy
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

Các nhóm API Phase 1–8 dưới đây đã được triển khai trong backend của nhánh này. Mọi API nghiệp vụ yêu cầu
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

### Hợp đồng thuê và hóa đơn tự động — Phase 7

```text
GET    /api/hop-dong
GET    /api/hop-dong/:id
POST   /api/hop-dong
PATCH  /api/hop-dong/:id
POST   /api/hop-dong/:id/ky
POST   /api/hop-dong/:id/cham-dut
GET    /api/nhan-vien/ky-thuat
```

Chỉ `QUAN_LY` được tạo/sửa bản nháp, xác nhận ký và chấm dứt hợp đồng; cư dân
chỉ xem hợp đồng có tên mình là người thuê. Hợp đồng yêu cầu cư dân đã được gán
vào căn hộ với vai trò `NGUOI_THUE`. Khi ký, backend khóa căn hộ và từ chối thời
hạn bị trùng với hợp đồng khác. Điều khoản đã ký không sửa được; hãy tạo hợp
đồng mới để gia hạn/thay đổi.

Body tạo hợp đồng:

```json
{
  "canHoId": 3,
  "nguoiThueId": 12,
  "ngayBatDau": "2026-11-01",
  "ngayKetThuc": "2027-10-31",
  "tienThue": 12000000,
  "ngayPhatHanh": 1,
  "ngayDenHan": 10
}
```

Backend chạy job phát hành ngay khi server khởi động và sau đó theo khoảng lặp
mặc định 1 giờ. Job chỉ lập hóa đơn cho hợp đồng đã ký, tạo một hóa đơn/căn
hộ/tháng có khóa idempotent từ DB; hóa đơn thủ công đã tồn tại sẽ không bị ghi
đè. Hóa đơn gồm tiền thuê theo hợp đồng và các khoản phí hiện có của tòa nhà.
Không áp dụng tính tiền theo ngày: tháng hợp lệ của hợp đồng được tính đủ tiền
thuê và phí. Ngày phát hành/ngày đến hạn từ 1–28; hạn thanh toán bằng hoặc trước
ngày phát hành được chuyển sang tháng kế tiếp. Cư dân nhận thông báo trong ứng
dụng trước hạn tối đa 3 ngày. Cảnh báo quá hạn và phụ thu được xử lý riêng như
mô tả ở Phase 8 bên dưới. Hóa đơn đang có thanh toán `CHO_DUYET` không bị đổi
thành quá hạn.

Đặt `INVOICE_SCHEDULER_ENABLED=false` để tắt job trong môi trường cần phát hành
thủ công. `INVOICE_SCHEDULER_INTERVAL_MS` điều chỉnh tần suất (ít nhất 60000
ms). Lỗi job được ghi ra log; lần chạy kế tiếp thử lại các hóa đơn/thông báo
chưa được tạo. Phụ thu quá hạn chỉ được xử lý khi
`OVERDUE_PENALTY_ENABLED=true`; mặc định cờ này tắt.

`GET /api/nhan-vien/ky-thuat` chỉ dành cho quản lý, hỗ trợ `q`, `page`, `limit`
(tối đa 100) và trả số sự cố đang được phân công.

### Cảnh báo quá hạn và phụ thu — Phase 8

Backend chỉ xử lý hóa đơn `CHUA_THANH_TOAN` đã quá hạn và không có khoản thanh
toán `CHO_DUYET`. Ba ngày đầu chỉ gửi nhắc, chưa tính phụ thu. Từ ngày thứ tư,
mức phụ thu được tính theo cấp:

| Ngày quá hạn | Cấp | Phí cố định | Phí/ngày sau ân hạn | Trần |
|---|---:|---:|---:|---:|
| 1–3 | 0 | 0 đ | 0% | 0% gốc |
| 4–7 | 1 | 50.000 đ | 0,05% × gốc | 5% gốc |
| 8–15 | 2 | 100.000 đ | 0,10% × gốc | 8% gốc |
| Từ 16 | 3 | 200.000 đ | 0,15% × gốc | 10% gốc |

Phí được làm tròn đến 1.000 đồng rồi giới hạn theo trần trên tiền gốc. Khi
cấp cảnh báo tăng, hệ thống cập nhật dòng phụ thu duy nhất của hóa đơn, không
cộng dồn phụ thu qua mỗi lần scheduler chạy. Migration
`database/migrations/008_overdue_penalties.sql` lưu lịch sử cảnh báo/idempotency
và metadata tổng hợp trên hóa đơn.

Các API hóa đơn hiện hữu trả `tienGoc`, `tienPhat`, `soNgayQuaHan`,
`capCanhBao`, `maCanhBao`; chi tiết đánh dấu dòng phụ thu bằng
`loaiDong: "PHU_THU_QUA_HAN"`. Admin có thể xem danh sách chi tiết qua hạn tại
`GET /api/bao-cao/cong-no/chi-tiet?capCanhBao=1&page=1&limit=20` (chỉ
`QUAN_LY`). Flutter Client đã có model và giao diện hóa đơn cho metadata phụ thu;
Android Admin chưa tích hợp các trường này hoặc API báo cáo chi tiết. Client
không được tự tính phụ thu.

Job có cờ opt-in `OVERDUE_PENALTY_ENABLED=false` theo mặc định. CLI
`npm run penalty:dry` chạy preview; chỉ dùng `npm run penalty:apply` sau khi
đối chiếu kết quả trên database local/test được phê duyệt. Không bật job hoặc
chạy migration trên production nếu chưa có phê duyệt và backup.

### Phí, hóa đơn và thanh toán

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
`GET /api/cong-no`, danh sách hóa đơn và chi tiết hóa đơn dùng chung quy tắc:
hóa đơn `CHUA_THANH_TOAN` quá hạn hiển thị `QUA_HAN`; giao dịch đang `CHO_DUYET`
giữ nguyên trạng thái, không bị đổi thành `QUA_HAN` và không nhận nhắc nợ tự động.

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

### Tiện ích và dịch vụ — Phase 5/7

Mọi API yêu cầu JWT. Cư dân chỉ thao tác đăng ký của mình và tiện ích thuộc
tòa nhà mình đang cư trú. Admin tạo tiện ích/khung giờ, xem và duyệt đăng ký.

```text
GET    /api/tien-ich
POST   /api/tien-ich
POST   /api/tien-ich/:id/khung-gio
POST   /api/tien-ich/:id/dat-cho
GET    /api/dat-tien-ich
DELETE /api/dat-tien-ich/:id
GET    /api/dich-vu
POST   /api/dich-vu
PATCH  /api/dich-vu/:id
GET    /api/dich-vu/:id/khung-gio
POST   /api/dich-vu/:id/khung-gio
POST   /api/dich-vu/:id/dat-cho
GET    /api/dat-dich-vu
DELETE /api/dat-dich-vu/:id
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
Khung giờ có thể đặt `gioiHanMoiNguoi` (số chỗ tối đa của một cư dân); bỏ qua
hoặc để `null` nếu không giới hạn riêng. Danh sách đặt chỗ được phân quyền theo
cư dân/quản lý và lưu căn hộ để giữ lịch sử.

Catalog dịch vụ độc lập với luồng yêu cầu dịch vụ tự do `dang-ky-dich-vu`.
Quản lý tạo dịch vụ theo tòa nhà với mã, nhóm, giá, thời lượng và trạng thái;
tạo khung giờ có sức chứa và quota cư dân. Cư dân đặt một lần cho mỗi khung giờ,
có thể chọn `canHoId` nếu đang cư trú ở nhiều căn hộ cùng tòa nhà. Giá tại lúc
đặt được lưu thành snapshot để thay đổi bảng giá sau này không sửa lịch sử.

Ví dụ tạo dịch vụ và lịch:

```json
{
  "toaNhaId": 1,
  "maDichVu": "CLEANING",
  "ten": "Vệ sinh căn hộ",
  "nhom": "Vệ sinh",
  "donGia": 250000,
  "thoiLuongPhut": 60
}
```

```json
{
  "batDau": "2026-12-20T09:00:00+07:00",
  "ketThuc": "2026-12-20T10:00:00+07:00",
  "sucChua": 4,
  "gioiHanMoiNguoi": 1
}
```

Thông tin căn hộ bổ sung gồm tầng, số phòng ngủ/tắm, hướng, trạng thái sử dụng,
ghi chú bàn giao và mã đồng hồ điện/nước; chỉ quản lý cập nhật qua
`PATCH /api/can-ho/:id`, cư dân xem được chi tiết căn hộ mình đang ở.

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
