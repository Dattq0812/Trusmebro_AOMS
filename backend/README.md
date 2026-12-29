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
│   ├── schema.sql       # toàn bộ cấu trúc, ghép từ database/migrations
│   ├── seed.sql         # dữ liệu mẫu đầy đủ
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
- Migrations `001–012` cho schema nền, auth/căn hộ, billing, sự cố, tiện ích/dịch vụ,
  thông báo, Phase 7, chi tiết hợp đồng/PDF và các ràng buộc billing hiện hành.
- Seed phát triển idempotent với admin, cư dân, tòa nhà, căn hộ và khoản phí mẫu.
- Phase 3: khoản phí, hóa đơn, thanh toán, duyệt/từ chối, biên lai và công nợ.
- Phase 4: tạo/theo dõi sự cố, tiếp nhận, phân công kỹ thuật, cập nhật trạng thái và đánh giá.
- Phase 5: đặt tiện ích có khóa sức chứa, đăng ký thang máy, khách thăm và đăng ký dịch vụ.
- Phase 6: thông báo theo phạm vi, trạng thái đã đọc và báo cáo quản lý.
- Phase 7: hợp đồng thuê, tự động lập hóa đơn/nhắc hạn, catalog và đặt dịch vụ có quota,
  tra cứu nhân viên kỹ thuật và hồ sơ chi tiết căn hộ.
- Unit/API tests và database integration tests cho các luồng billing, sự cố, dịch vụ,
  thông báo và Phase 7.

Client không nên tự suy đoán response cho endpoint; dùng hợp đồng API bên dưới.
Trước khi deploy, chạy `npm run migrate` với `DATABASE_URL` trỏ đến database
đích; xem xét migration đang chờ và backup trước khi triển khai. Migration `011`
chuẩn hóa tên bảng tài liệu hợp đồng thành `hop_dong_tai_lieu` và bổ sung ràng
buộc billing; không chạy seed phát triển trên production. Job phụ thu quá hạn
mặc định tắt và cần được review riêng trước khi bật ở môi trường thật.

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
# Nơi lưu ảnh sự cố và ảnh biên lai. Bỏ trống thì API gửi ảnh trả 503, phần còn lại vẫn chạy.
SUPABASE_URL=https://<project>.supabase.co
SUPABASE_SERVICE_KEY=khoa-secret-chi-dat-tren-server
SUPABASE_BUCKET=aoms-anh
```

Bucket phải tạo sẵn trên Supabase ở chế độ **private**; app chỉ xem ảnh qua backend.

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
admin@example.com
resident@example.com
```

Mật khẩu mẫu chỉ dành cho môi trường phát triển và không được dùng khi deploy
production. Với Supabase, có thể chạy lần lượt nội dung các file migration trong
SQL Editor rồi chạy seed từ môi trường có `DATABASE_URL`.

#### Dựng lại từ đầu bằng `schema.sql` và `seed.sql`

Dùng khi cần database trống có sẵn dữ liệu để demo: 2 tòa nhà, 120 căn hộ, 150 cư dân,
hóa đơn 6 tháng gần nhất, 80 sự cố và 200 lượt đặt tiện ích. Trên Supabase: mở SQL Editor,
dán `schema.sql` rồi chạy, sau đó làm tương tự với `seed.sql`. Trên máy có `psql`:

```powershell
psql $env:DATABASE_URL -f schema.sql -f seed.sql
```

| Vai trò | Tài khoản |
| --- | --- |
| Ban quản lý | `quanly@example.com` |
| Tổ kỹ thuật | `kythuat1@example.com` … `kythuat4@example.com` |
| Chủ sở hữu | `cudan001@example.com` … `cudan120@example.com` |
| Người thuê | `cudan121@example.com` … `cudan150@example.com` |

Mật khẩu chung là `AomsTest123!`. Mật khẩu này công khai nên chỉ dùng cho database demo.
Cả hai tệp tự dừng, không ghi đè, nếu database đã có bảng hoặc đã có dữ liệu mẫu. Sau khi thêm
migration mới, chạy `npm run schema:build` để ghép lại `schema.sql`; test sẽ báo nếu quên.

Để tạo khoảng 10 bản ghi mỗi bảng nghiệp vụ cho kiểm thử, dùng database local
có tên kết thúc bằng `_test` và chỉ định `AOMS_TEST_DATABASE_URL`:

```powershell
$env:AOMS_TEST_DATABASE_URL = "postgresql://postgres@127.0.0.1:5432/aoms_test"
npm run db:seed:test
```

Script yêu cầu migrations `001–011`, không xóa dữ liệu hiện có và từ chối chạy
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

### Thanh toán chuyển khoản giả lập (chỉ môi trường thử nghiệm)

Chạy migration `017` trước khi sử dụng API mới. Mặc định
`SIMULATED_PAYMENT_ENABLED=false`. Có thể bật trên PostgreSQL local có tên
database kết thúc bằng `_test`, hoặc trên database thử nghiệm từ xa khi cấu
hình đủ cả ba biến `SIMULATED_PAYMENT_TEST_DB_HOST`,
`SIMULATED_PAYMENT_TEST_DB_NAME` và `SIMULATED_PAYMENT_TEST_DB_USER` khớp
chính xác với `DATABASE_URL`. `HOST` gồm cổng nếu URL có cổng; `NAME` là phần
đường dẫn tên database trong URL; `USER` là username sau giải mã URL, không
phải mật khẩu. Không ghi mật khẩu vào ba biến này.

Trước khi cấu hình Render, người triển khai phải xác minh database là bản thử
nghiệm cách ly, không chứa hóa đơn thật. Việc khớp ba biến chỉ tránh nhầm cấu
hình, không tự chứng minh database là thử nghiệm. Không bật giả lập trên
production: thao tác giả lập sẽ thay đổi trạng thái hóa đơn dù không nhận tiền.

`POST /api/thanh-toan` tạo mã chuyển khoản tại backend và trả giao dịch
`CHO_XAC_NHAN`. Khi bật giả lập, `thanhToanGiaLap` là `true`: ứng dụng tạo QR
mẫu với mã ngân hàng không có thật. Cư dân có thể dùng app cư dân trên thiết bị
khác, đăng nhập cùng tài khoản, quét QR để app gọi
`PATCH /api/thanh-toan/:id/xac-nhan-gia-lap`; backend kiểm tra chủ giao dịch,
quyền cư dân và cấp biên lai một lần ngay trong transaction. Gọi lặp trả cùng
biên lai. Giao dịch và biên lai mang cờ `thanhToanGiaLap`; lịch sử dành cho
quản lý cũng trả cờ này. Quản lý chỉ duyệt hoặc từ chối thanh toán tiền mặt;
chuyển khoản được cư dân xác nhận giả lập, không chờ quản lý duyệt. Nếu giả lập
chưa bật, backend từ chối tạo chuyển khoản mới với HTTP 409 thay vì tạo giao
dịch bị kẹt chờ duyệt. Báo cáo doanh thu không cộng biên lai giả lập.

QR và tài khoản chỉ là dữ liệu mẫu, **không chuyển tiền thật**. Việc quét bằng
app cư dân chỉ kích hoạt xác nhận giả lập, không chứng minh tiền đã đến; quét
bằng ứng dụng ngân hàng hoặc nhập thông tin thủ công không gửi tín hiệu xác
nhận về backend. Xác nhận giả lập làm hóa đơn trên database thử nghiệm chuyển
sang đã thanh toán mà không nhận tiền.

Các nhóm API Phase 1–7 dưới đây đã được triển khai. Mọi API nghiệp vụ yêu cầu
JWT; quyền truy cập theo vai trò và phạm vi dữ liệu được backend kiểm tra.
OpenAPI spec đầy đủ nằm tại [openapi.yaml](./openapi.yaml).

### Xác thực và căn hộ

```text
POST   /api/auth/dang-nhap
GET    /api/me
GET    /api/toa-nha
POST   /api/toa-nha
PATCH  /api/toa-nha/:id
GET    /api/can-ho
POST   /api/can-ho
GET    /api/can-ho/:id
PATCH  /api/can-ho/:id
POST   /api/can-ho/:id/cu-dan
DELETE /api/can-ho/:id/cu-dan/:nguoiDungId
```

`/api/toa-nha` và `POST`/`PATCH /api/can-ho` chỉ dành cho `QUAN_LY`. Tòa nhà cần `ten`
(không trùng) và `diaChi`; căn hộ cần `toaNhaId`, `maCanHo` (không trùng trong tòa) và
`dienTich`, thêm `tang` và các trường khác tùy chọn. Chưa có API xóa vì xóa tòa nhà hoặc
căn hộ sẽ xóa luôn cư dân và hóa đơn đi kèm.

### Hợp đồng thuê và hóa đơn tự động — Phase 7

```text
GET    /api/hop-dong
GET    /api/hop-dong/:id
POST   /api/hop-dong
PATCH  /api/hop-dong/:id
PUT    /api/hop-dong/:id/tai-lieu
GET    /api/hop-dong/:id/tai-lieu
POST   /api/hop-dong/:id/xac-nhan
POST   /api/hop-dong/:id/ky
POST   /api/hop-dong/:id/cham-dut
GET    /api/nhan-vien/ky-thuat
```

Chỉ `QUAN_LY` được tạo/sửa bản nháp, tải PDF, hoàn tất ký và chấm dứt hợp đồng.
Cư dân là chủ sở hữu hoặc người thuê trong hợp đồng được tải PDF; chỉ đúng chủ
sở hữu và người thuê được xác nhận. Hợp đồng yêu cầu người thuê đã được gán vào
căn hộ với vai trò `NGUOI_THUE`, và chủ sở hữu với vai trò `CHU_SO_HUU` trong
thời hạn hợp đồng. Trước khi quản lý hoàn tất ký, cần PDF và xác nhận của cả hai
bên. Sau lần xác nhận đầu tiên, PDF không thể thay đổi; nội dung hợp đồng cũng
không thể chỉnh sửa. Khi ký, backend khóa căn hộ và từ chối thời hạn bị trùng với
hợp đồng khác; hãy tạo hợp đồng mới để gia hạn/thay đổi.

Hợp đồng có mã tự sinh `maHopDong`, tiền thuê và tiền đặt cọc (mặc định `0`),
điều khoản, cùng thông tin snapshot bên cho thuê (tên, số điện thoại, email,
địa chỉ). Backend lưu `kyBoi`/`kyLuc` và `chamDutBoi`/`chamDutLuc` để truy vết
tài khoản quản lý thực hiện thao tác. PDF được gửi thủ công dưới dạng raw body
`Content-Type: application/pdf` qua `PUT /api/hop-dong/:id/tai-lieu`, giới hạn
10 MiB. Backend lưu PDF trong PostgreSQL, SHA-256, thời điểm/người tải lên và
thời điểm/tài khoản xác nhận của từng bên. `POST /api/hop-dong/:id/xac-nhan`
được gọi bằng tài khoản của từng bên. Đây là nhật ký xác nhận và kiểm tra toàn
vẹn, không phải chữ ký điện tử có giá trị pháp lý; backend không thu thập sinh
trắc và không tạo chữ ký thay người dùng. Muốn có chữ ký điện tử pháp lý cần
tích hợp nhà cung cấp chữ ký phù hợp.

Migration `011_fix_billing_rules_and_schema_fixes.sql` đổi tên bảng cũ
`hop_don_tai_lieu` thành `hop_dong_tai_lieu`; code backend hiện dùng tên bảng
chuẩn này.

Body tạo hợp đồng:

```json
{
  "canHoId": 3,
  "nguoiThueId": 12,
  "nguoiChoThueId": 13,
  "ngayBatDau": "2026-11-01",
  "ngayKetThuc": "2027-10-31",
  "tienThue": 12000000,
  "tienDatCoc": 12000000,
  "dieuKhoan": "Thanh toán tiền thuê trước ngày đến hạn hằng tháng.",
  "tenBenChoThue": "Nguyễn Văn A",
  "sdtBenChoThue": "0900123456",
  "emailBenChoThue": "owner@example.test",
  "diaChiBenChoThue": "Địa chỉ bên cho thuê",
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
dụng trước hạn tối đa 3 ngày. Cảnh báo quá hạn/phụ thu được xử lý khi
`OVERDUE_PENALTY_ENABLED=true`. Hóa đơn có giao dịch `CHO_DUYET`,
`CHO_XAC_NHAN` hoặc `DA_DUYET` được giữ trạng thái tương ứng.

Đặt `INVOICE_SCHEDULER_ENABLED=false` để tắt job trong môi trường cần phát hành
thủ công. `INVOICE_SCHEDULER_INTERVAL_MS` điều chỉnh tần suất (ít nhất 60000
ms). Lỗi job được ghi ra log; lần chạy kế tiếp thử lại các hóa đơn/thông báo
chưa được tạo.

`GET /api/nhan-vien/ky-thuat` chỉ dành cho quản lý, hỗ trợ `q`, `page`, `limit`
(tối đa 100) và trả số sự cố đang được phân công.

#### Cảnh báo leo thang và phụ thu quá hạn

Chính sách được triển khai qua migrations `008` và `011`, job backend, API và
kiểm thử tích hợp. Job phụ thu vẫn mặc định tắt; trạng thái quá hạn được làm mới
hằng ngày lúc 00:05 theo múi giờ `Asia/Ho_Chi_Minh`, còn API đọc trạng thái thời
gian thực từ view.

##### Quy tắc nghiệp vụ mục tiêu

- Hóa đơn quá hạn khi ngày Việt Nam lớn hơn `ngay_phat_hanh + 15` (từ ngày thứ
  16). Hóa đơn có giao dịch `CHO_DUYET`, `CHO_XAC_NHAN` hoặc `DA_DUYET` được bỏ
  qua cho đến khi giao dịch bị từ chối/thất bại.
- `d = ngày Việt Nam - (ngay_phat_hanh + 15)`; 3 ngày quá hạn đầu là ân hạn,
  chỉ có nhắc nợ, không tính phí. Từ ngày thứ 4, phí được tính lại theo bậc:

| Ngày quá hạn | Cấp/mã | Phí cố định | Phí theo ngày sau ân hạn | Trần |
|---|---|---:|---:|---:|
| 1–3 | 0 / `NHAC_QUA_HAN` | 0 đ | 0% | 0% gốc |
| 4–7 | 1 / `CANH_BAO_1` | 50.000 đ | 0,05% × gốc × (d − 3) | 5% gốc |
| 8–15 | 2 / `CANH_BAO_2` | 100.000 đ | 0,10% × gốc × (d − 3) | 8% gốc |
| Từ 16 | 3 / `CANH_BAO_CUOI` | 200.000 đ | 0,15% × gốc × (d − 3) | 10% gốc |

Gốc là tổng các dòng hóa đơn không phải phụ thu chậm thanh toán. Tổng phí được
làm tròn đến 1.000 đồng rồi giới hạn theo trần chính xác tính từ tiền gốc.
Khi bậc tăng, cập nhật dòng phụ thu duy nhất của hóa đơn và tính lại
`hoa_don_phi.tong_tien = gốc + phụ thu`; không cộng thêm một dòng mới mỗi lần
job chạy.

##### Database phụ thu quá hạn

Migrations `008_overdue_penalties.sql` và
`011_fix_billing_rules_and_schema_fixes.sql` triển khai schema:

| Bảng | Vai trò trong luồng |
|---|---|
| `hoa_don_phi` | Giữ hóa đơn và tổng phải thu gồm gốc + phụ thu; `cap_canh_bao` và `so_tien_phat` là dữ liệu tổng hợp, dòng chi tiết vẫn là nguồn đối soát. |
| `chi_tiet_hoa_don` | Chứa tối đa một dòng phụ thu cho mỗi hóa đơn, `khoan_phi_id = NULL`, `so_luong = 1`, giá trị `thanh_tien` là phí hiện hành. Khi nâng bậc cập nhật dòng đó, không nhân đôi. |
| `thong_bao` / `thong_bao_nguoi_nhan` | Lưu nội dung cảnh báo và người nhận là cư dân đang hiệu lực của căn hộ. |
| `hoa_don_nhac_nho` | Tiếp tục phục vụ nhắc trước hạn và dữ liệu nhắc cũ; không dùng một loại `QUA_HAN` duy nhất để đại diện mọi bậc cảnh báo mới. |
| `hoa_don_canh_bao_qua_han` | Lưu lịch sử/idempotency từng cấp: `hoa_don_id`, `ma_canh_bao`, `cap_canh_bao`, `so_ngay_qua_han`, `tien_goc`, `tien_phat`, `thong_bao_id`, `tao_luc`; unique `(hoa_don_id, ma_canh_bao)`. |

Migration `008` bảo đảm `chi_tiet_hoa_don.khoan_phi_id` nullable và đưa nhắc quá
hạn cũ vào lịch sử cảnh báo cấp 0. Migration `011` bổ sung ngày phát hành, index
quét theo `ngay_phat_hanh`, khóa thanh toán và view trạng thái thời gian thực.
Không xóa lịch sử nhắc cũ.

##### API cho client và Admin

Các API hóa đơn hiện hữu tiếp tục là nguồn dữ liệu cho Flutter:

```text
GET /api/hoa-don
GET /api/hoa-don/:id
GET /api/cong-no
```

Danh sách và công nợ trả thống nhất `tienGoc`,
`tienPhat`, `tongTien` (tổng phải thu), `soNgayQuaHan`, `capCanhBao`,
`maCanhBao`. Chi tiết hóa đơn bổ sung `loaiDong:
"PHU_THU_QUA_HAN"` cho dòng phụ thu thay vì yêu cầu client phân tích tên hiển
thị. Các giá trị `soNgayQuaHan` và `capCanhBao` bằng `0` khi chưa quá hạn.
Flutter hiển thị gốc, phụ thu, tổng phải trả và nội dung cảnh báo; không tự
tính phí hoặc tự suy ra cấp cảnh báo.

Ví dụ response chi tiết (số tiền là chuỗi decimal để giữ chính xác):

```json
{
  "thanhCong": true,
  "duLieu": {
    "id": 88,
    "trangThai": "QUA_HAN",
    "ngayPhatHanh": "2026-12-01",
    "hanNop": "2026-12-19",
    "tienGoc": "10000000.00",
    "tienPhat": "55000.00",
    "tongTien": "10055000.00",
    "soNgayQuaHan": 4,
    "capCanhBao": 1,
    "maCanhBao": "CANH_BAO_1",
    "chiTiet": [
      {
        "loaiDong": "PHU_THU_QUA_HAN",
        "tenKhoan": "Phí phụ thu chậm thanh toán",
        "soLuong": "1",
        "donGia": "55000.00",
        "thanhTien": "55000.00"
      }
    ]
  }
}
```

Admin tiếp tục dùng `GET /api/cong-no` và `GET /api/bao-cao/cong-no`. Báo cáo
tổng hợp theo tháng/tòa nhà có tổng công nợ, tổng phụ thu và số hóa đơn quá hạn.
Danh sách chi tiết quá hạn hiện có endpoint:
`GET /api/bao-cao/cong-no/chi-tiet?capCanhBao=1&page=1&limit=20` (chỉ
`QUAN_LY`, có phân trang). Job/CLI nội bộ thực hiện preview/apply; không
tạo endpoint ghi dữ liệu cho client và không cho client gửi số tiền phạt.

Mọi API báo cáo loại các giao dịch đang hiệu lực (`CHO_DUYET`, `CHO_XAC_NHAN`,
`DA_DUYET`) khỏi danh sách quá hạn, nhất quán với quy tắc miễn phạt.
`openapi.yaml` mô tả endpoint mới. Scheduler chỉ áp dụng phụ thu khi
`OVERDUE_PENALTY_ENABLED=true`; cờ mặc định tắt. CLI chỉ chấp nhận database local
có tên kết thúc `_test`, mặc định dry-run:

```text
npm run penalty:dry -- --exclude=A-01,A-02
npm run penalty:apply -- --exclude=A-01,A-02
```

Chỉ chạy `--apply` sau khi xem trước kết quả và xác nhận chính xác local test DB.

##### Trạng thái triển khai

Code, migration 008, API báo cáo, CLI và kiểm thử cho phụ thu quá hạn đã được
thêm. Migration và toàn bộ test suite đã chạy thành công trên local
`aoms_phase7_test`; không migrate hoặc áp dụng phụ thu lên Supabase/production.
Bật `OVERDUE_PENALTY_ENABLED` chỉ sau khi đối soát kết quả nghiệp vụ.

Migration `011_fix_billing_rules_and_schema_fixes.sql` bổ sung ngày phát hành
cho hóa đơn, ràng buộc `han_nop >= ngay_phat_hanh`, view trạng thái quá hạn theo
`ngay_phat_hanh + 15` ngày và trigger khóa hóa đơn/chi tiết khi đã có thanh
toán. Migrations đến `011` đã được áp dụng trên local `aoms_phase7_test`; tại
thời điểm xác minh, 48/48 test pass và `/health` báo database OK. Không có
migration nào được áp dụng lên Supabase/production.

### Phí, hóa đơn và thanh toán

```text
GET   /api/khoan-phi
POST  /api/khoan-phi
PATCH /api/khoan-phi/:id
GET   /api/khoan-phi/:id/so-luong?thang=YYYY-MM
PUT   /api/khoan-phi/:id/so-luong
POST  /api/hoa-don/phat-hanh
GET   /api/hoa-don
GET   /api/hoa-don/:id
POST   /api/hoa-don/:id/khoan-phat-sinh
DELETE /api/hoa-don/:id/khoan-phat-sinh/:khoanId
POST  /api/thanh-toan
GET   /api/thanh-toan
PATCH /api/thanh-toan/:id/xac-nhan-gia-lap
PUT   /api/thanh-toan/:id/anh-bien-lai
GET   /api/thanh-toan/:id/anh-bien-lai
PATCH /api/thanh-toan/:id/duyet
PATCH /api/thanh-toan/:id/tu-choi
GET   /api/hoa-don/:id/bien-lai
GET   /api/cong-no
```

Quy trình Phase 3:

1. `QUAN_LY` tạo khoản phí bằng `POST /api/khoan-phi`. `chuKy` là `THANG` (mặc định)
   hoặc `TUAN`. Phí theo tuần vẫn gộp vào hóa đơn tháng: số lượng nhân với số ngày
   thứ Hai của tháng đó (4 hoặc 5). Cần migration `013_fee_cycle.sql`.
   Khoản `THEO_SO_LUONG` (nước, gửi xe) tính theo số đã nhập cho từng căn qua
   `PUT /api/khoan-phi/:id/so-luong`. Tháng chưa nhập dùng số gần nhất trước đó; căn chưa
   nhập lần nào hoặc nhập 0 thì không có dòng phí. Cần migration `014_fee_quantities.sql`.
2. `QUAN_LY` phát hành hóa đơn theo tháng bằng `POST /api/hoa-don/phat-hanh`.
   Nếu căn đó dùng thêm dịch vụ, `QUAN_LY` thêm khoản phát sinh
   (`tenKhoan`, `soLuong`, `donGia`) vào hóa đơn còn chưa thanh toán và chưa quá
   hạn; tổng tiền được tính lại. Cần migration `012_extra_invoice_lines.sql`.
3. `CU_DAN` xem hóa đơn của căn hộ đang được gắn.
4. `CU_DAN` chọn phương thức khi gọi `POST /api/thanh-toan`:
   - Cả `CHUYEN_KHOAN` và `TIEN_MAT`: giao dịch và hóa đơn chuyển sang
     `CHO_XAC_NHAN`. Quản lý duyệt để lập biên lai, trừ chuyển khoản giả lập
     được cư dân xác nhận riêng khi chế độ thử nghiệm local được bật.
   - `CHUYEN_KHOAN` trả thêm tài khoản mẫu trong `thongTinChuyenKhoan` (không kết nối
     ngân hàng thật). Cư dân gửi ảnh biên lai bằng `PUT /api/thanh-toan/:id/anh-bien-lai`
     khi giao dịch còn chờ duyệt.

Ví dụ chọn chuyển khoản:

```json
{
  "hoaDonId": 42,
  "soTien": 1200000,
  "phuongThuc": "CHUYEN_KHOAN"
}
```

Thông tin tài khoản trả về chỉ là dữ liệu mẫu (`laDuLieuMau: true`); không
chuyển tiền thật. Cả hai nhánh đều kiểm tra số tiền, quyền truy cập hóa đơn và
chống gửi thanh toán trùng đang chờ trong cùng transaction.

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
`GET /api/cong-no`, danh sách hóa đơn và chi tiết hóa đơn dùng chung view trạng
thái: hóa đơn quá `ngay_phat_hanh + 15` hiển thị `QUA_HAN`; giao dịch đang
`CHO_DUYET`, `CHO_XAC_NHAN` hoặc `DA_DUYET` giữ trạng thái tương ứng.

### Sự cố — Phase 4

Mọi route yêu cầu JWT. Cư dân chỉ thao tác sự cố do mình
tạo; nhân viên kỹ thuật chỉ xem/cập nhật sự cố đang được phân công.

```text
POST  /api/su-co
GET   /api/su-co
GET   /api/su-co/:id
PUT   /api/su-co/:id/anh
GET   /api/su-co/:id/anh
PATCH /api/su-co/:id/tiep-nhan
PATCH /api/su-co/:id/phan-cong
PATCH /api/su-co/:id/trang-thai
POST  /api/su-co/:id/danh-gia
```

Admin tạo tài khoản kỹ thuật qua `POST /api/nguoi-dung` với `vaiTro: "KY_THUAT"`.
Quy trình sự cố:

1. Cư dân tạo sự cố với `canHoId`, `tieuDe`, `moTa`, `danhMuc` tùy chọn và `viTri`
   (`CAN_HO` mặc định, `HANH_LANG`, `HAM_XE`, `KHAC`). Sau đó gửi ảnh bằng
   `PUT /api/su-co/:id/anh` khi sự cố còn `MOI`. Cần migration `015_photos_incident_location.sql`.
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
PATCH  /api/tien-ich/:id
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
PATCH  /api/khach-tham/:id/trang-thai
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
không được ở quá khứ. Hai đăng ký thang máy cùng tòa không được trùng giờ (409).
Quản lý ghi nhận khách `DA_VAO` rồi `DA_RA` (cần migration `016_visitor_status.sql`). Đăng ký dịch vụ yêu cầu `canHoId`, `tenDichVu`, và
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
