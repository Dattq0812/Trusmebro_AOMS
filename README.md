# AOMS — Apartment Operations Management System

AOMS là hệ thống quản lý vận hành chung cư gồm ba thành phần: backend REST API dùng chung, ứng dụng Android cho ban quản lý/kỹ thuật và ứng dụng Flutter cho cư dân. Backend là nơi lưu dữ liệu nghiệp vụ, xác thực danh tính và quyết định quyền truy cập; các ứng dụng di động gọi backend qua HTTPS/HTTP JSON.

## Mục lục

- [Kiến trúc](#kiến-trúc)
- [Vai trò và quyền hạn](#vai-trò-và-quyền-hạn)
- [Tính năng](#tính-năng)
- [Luồng gọi API và định dạng dữ liệu](#luồng-gọi-api-và-định-dạng-dữ-liệu)
- [Lưu trữ token và quản lý phiên](#lưu-trữ-token-và-quản-lý-phiên)
- [Middleware và bảo vệ API](#middleware-và-bảo-vệ-api)
- [Danh mục API](#danh-mục-api)
- [Cấu trúc dữ liệu](#cấu-trúc-dữ-liệu)
- [Cài đặt và chạy](#cài-đặt-và-chạy)
- [Kiểm thử](#kiểm-thử)
- [Lưu ý bảo mật](#lưu-ý-bảo-mật)

## Kiến trúc

| Thành phần | Thư mục | Công nghệ | Trách nhiệm |
|---|---|---|---|
| Backend | [`backend/`](./backend/) | Node.js, Express, PostgreSQL, JWT | API nghiệp vụ, xác thực/phân quyền, kiểm tra dữ liệu, truy cập cơ sở dữ liệu |
| Flutter Client | [`Flutter/`](./Flutter/) | Flutter, Dart, Riverpod, Dio | Trải nghiệm cư dân, lưu phiên đăng nhập, gọi API và trình bày dữ liệu |
| Android Admin | [`android-admin/`](./android-admin/) | Android, Java, Retrofit, Gson, OkHttp | Công cụ cho ban quản lý và kỹ thuật, quản trị nghiệp vụ qua API |

```text
Flutter Client ─────┐
                    ├── REST/JSON + Bearer JWT ──> Express API ──> PostgreSQL
Android Admin ──────┘
```

Backend đã deploy: <https://trusmebro-aoms-backend.onrender.com/health> (gói miễn phí, lần gọi đầu có thể mất khoảng 1 phút).

Ba ứng dụng được đặt trong cùng repository nhưng có dependency và lệnh chạy riêng. Backend dùng PostgreSQL migrations `001`–`006`; sơ đồ use case ở [`backend/usecase.puml`](./backend/usecase.puml). Tài liệu riêng: [`backend/README.md`](./backend/README.md), [`Flutter/README.md`](./Flutter/README.md), [`android-admin/README.md`](./android-admin/README.md).

## Vai trò và quyền hạn

| Vai trò | Ứng dụng | Quyền và phạm vi dữ liệu |
|---|---|---|
| `CU_DAN` | Flutter | Xem căn hộ đang được gắn với tài khoản; xem hóa đơn, khoản phí, thanh toán, tiện ích và thông báo của mình/phạm vi liên quan; tạo yêu cầu thanh toán, sự cố, đặt tiện ích, đăng ký thang máy/dịch vụ và khách thăm; đánh giá sự cố của mình. |
| `QUAN_LY` | Android Admin | Quản lý căn hộ, cư dân, khoản phí, hóa đơn, thanh toán, sự cố, tiện ích, đăng ký dịch vụ, thông báo và báo cáo; tạo tài khoản cư dân/kỹ thuật và phân công sự cố. |
| `KY_THUAT` | Android Admin | Xem các sự cố đang được phân công cho mình; cập nhật quy trình xử lý và báo hoàn tất. Không có các màn quản trị dành cho `QUAN_LY`. |

Việc ẩn màn hình/nút theo vai trò trong ứng dụng chỉ phục vụ giao diện. Mọi yêu cầu vẫn được backend xác thực và kiểm tra quyền; cư dân chỉ được truy cập dữ liệu liên quan đến tài khoản/căn hộ của mình, kỹ thuật chỉ được thao tác trên sự cố được phân công.

## Tính năng

### Backend và dữ liệu dùng chung

- Đăng nhập bằng email/mật khẩu, kiểm tra mật khẩu băm và phát hành JWT.
- Hồ sơ hiện tại qua `GET /api/me`; health check `GET /health`.
- CRUD nghiệp vụ qua các nhóm API dưới đây, với validation đầu vào và thông báo lỗi thống nhất.
- Phân quyền theo `QUAN_LY`, `KY_THUAT`, `CU_DAN`, đồng thời giới hạn dữ liệu theo căn hộ, người tạo hoặc nhân viên được phân công.
- Quản lý PostgreSQL bằng migrations có phiên bản; nghiệp vụ nhiều bước như thanh toán, đặt tiện ích và gửi thông báo dùng transaction phù hợp.
- API demo công khai trả dữ liệu mẫu tách biệt với dữ liệu nghiệp vụ.

### Flutter Client — cư dân

- Đăng nhập, khôi phục phiên khi mở ứng dụng, xem/cập nhật thông tin tài khoản và đăng xuất.
- Cấu hình địa chỉ backend trong ứng dụng; kiểm tra kết nối bằng `/health`.
- Trang chủ và điều hướng tới căn hộ, hóa đơn, sự cố, tiện ích/dịch vụ, thông báo và tài khoản.
- Xem danh sách/chi tiết căn hộ, khoản phí, hóa đơn và công nợ.
- Gửi yêu cầu thanh toán, theo dõi trạng thái giao dịch và xem biên lai khi có.
- Tạo sự cố, theo dõi trạng thái/lịch sử xử lý, gửi đánh giá sau khi hoàn tất.
- Xem tiện ích và khung giờ, đặt chỗ; đăng ký thang máy, đăng ký dịch vụ và khai báo khách thăm.
- Xem thông báo, đánh dấu đã đọc và theo dõi số thông báo chưa đọc.

### Android Admin — ban quản lý và kỹ thuật

- Đăng nhập; chọn/cấu hình backend; tự xóa phiên khi API trả `401`.
- Trang tổng quan các khoản thanh toán chờ duyệt, sự cố mới, công nợ và việc cần xử lý.
- Quản lý tòa nhà và căn hộ: thêm/sửa tòa nhà, xem danh sách/chi tiết, thêm/sửa căn, tạo cư dân và gắn/hủy gắn cư dân.
- Quản lý khoản phí, nhập số lượng từng căn cho phí tính theo số lượng; chọn tháng/hạn nộp, xem trước và phát hành hóa đơn.
- Xem thanh toán và ảnh biên lai, duyệt/từ chối giao dịch; tra cứu công nợ, hóa đơn và biên lai.
- Quản lý sự cố: tiếp nhận, phân công/đổi người phụ trách; kỹ thuật cập nhật trạng thái và ghi chú xử lý.
- Quản lý tiện ích (thêm, sửa, tạm ngưng) và khung giờ; xem số chỗ đã đặt so với sức chứa, hủy lượt đặt.
- Xem và duyệt/từ chối đăng ký thang máy, đăng ký dịch vụ; ghi nhận khách thăm vào, ra.
- Tạo thông báo cho toàn khu, tòa nhà hoặc căn hộ; xem báo cáo doanh thu, công nợ, sự cố và dịch vụ.
- Biểu mẫu có validation, trạng thái tải/lỗi, xác nhận thao tác quan trọng và phản hồi cho người dùng.

## Luồng gọi API và định dạng dữ liệu

### Đăng nhập

Client gửi JSON tới:

```http
POST /api/auth/dang-nhap
Content-Type: application/json
```

```json
{
  "email": "resident@example.com",
  "matKhau": "your-password"
}
```

Khi thành công, backend trả token cùng thông tin cơ bản của tài khoản:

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

JWT được ký bằng `JWT_SECRET`, chứa `id` và `vaiTro`, hết hạn sau 7 ngày. Backend không trả refresh token; khi token hết hạn, người dùng cần đăng nhập lại.

### Request đã đăng nhập

Với endpoint cần xác thực, gửi JWT trong header, không truyền token trong query string hoặc body:

```http
GET /api/can-ho
Authorization: Bearer <jwt>
Accept: application/json
```

Các request có body dùng JSON (`Content-Type: application/json`). API hỗ trợ query filter như `thang=YYYY-MM`, `trangThai=...` và các bộ lọc báo cáo được ghi ở [Danh mục API](#danh-mục-api). Hãy dùng đúng tên trường camelCase trong request/response, ví dụ `canHoId`, `vaiTro`, `trangThai`.

### Response và lỗi

Nhiều endpoint trả dữ liệu trong `duLieu`; đăng nhập trả `token` và `nguoiDung` ở cấp cao nhất. Ví dụ:

```json
{
  "thanhCong": true,
  "duLieu": []
}
```

Lỗi validation/nghiệp vụ có dạng:

```json
{
  "thanhCong": false,
  "loi": "Dữ liệu không hợp lệ",
  "chiTiet": []
}
```

| HTTP | Ý nghĩa | Hành vi thường gặp ở client |
|---:|---|---|
| `400` | Body, tham số hoặc bộ lọc không hợp lệ | Hiển thị lỗi nhập liệu/nghiệp vụ |
| `401` | Thiếu token, token sai/hết hạn hoặc đăng nhập thất bại | Xóa phiên và yêu cầu đăng nhập lại (ngoại trừ lỗi thông tin đăng nhập) |
| `403` | Đã đăng nhập nhưng không đủ vai trò/phạm vi truy cập | Hiển thị thông báo không có quyền |
| `404` | Không tìm thấy endpoint hoặc dữ liệu | Báo dữ liệu không còn tồn tại |
| `409` | Xung đột trạng thái, ví dụ đã có yêu cầu thanh toán hoặc hết sức chứa | Báo xung đột và tải lại dữ liệu |
| `429` | Vượt giới hạn đăng nhập | Chờ rồi thử lại |
| `500`/`503` | Lỗi máy chủ hoặc database | Báo lỗi chung; không hiển thị chi tiết nội bộ |

## Lưu trữ token và quản lý phiên

### Flutter Client

1. `AuthApi` gửi thông tin đăng nhập qua `ApiClient` (Dio).
2. Ứng dụng từ chối vai trò khác `CU_DAN`, sau đó ghi JWT bằng `FlutterSecureStorage` thông qua `TokenStorage`; token không lưu trong source code hay SharedPreferences thông thường.
3. Mỗi request đi qua interceptor của Dio. Interceptor đọc token từ secure storage và tự thêm `Authorization: Bearer ...`.
4. Khi khởi động, ứng dụng khôi phục URL backend đã lưu, đọc token và gọi `/api/me`. Chỉ tài khoản `CU_DAN` được vào các màn hình chính.
5. Nếu một API đã đăng nhập trả `401`, interceptor xóa token và chuyển trạng thái xác thực về đăng xuất; router đưa người dùng về màn hình đăng nhập.
6. Đăng xuất chủ động cũng xóa token. Địa chỉ backend được lưu riêng để có thể dùng lại.

Flutter dùng Riverpod quản lý trạng thái xác thực/cấu hình API, GoRouter điều hướng theo trạng thái phiên và Dio thực hiện HTTP. Base URL mặc định được chọn bằng `--dart-define=API_BASE_URL=...`; có thể đổi trong giao diện.

### Android Admin

1. `AuthRepository` gửi email/mật khẩu bằng Retrofit tới cùng endpoint đăng nhập.
2. App chỉ nhận `QUAN_LY` hoặc `KY_THUAT`; tài khoản `CU_DAN` được hướng sang Flutter Client.
3. `Session` mã hóa JWT bằng AES-GCM; khóa AES được tạo/lưu trong Android Keystore. Ciphertext cùng IV được lưu trong SharedPreferences riêng của app. Tên và vai trò hiển thị cũng được lưu trong preferences; backend không dùng các giá trị UI này thay cho xác thực token.
4. OkHttp interceptor giải mã token từ `Session` và tự thêm `Authorization: Bearer ...` vào request Retrofit. Logging mức BASIC chỉ bật ở bản debug và che header `Authorization`.
5. `ApiClient` chuyển response lỗi thành lỗi ứng dụng; khi nhận `401`, xóa session để giao diện yêu cầu đăng nhập lại. Đăng xuất thủ công cũng xóa session.
6. Base URL được cấu hình/lưu riêng qua phần chọn máy chủ; đổi máy chủ trong hồ sơ sẽ đăng xuất vì phiên thuộc về server đã chọn.

### Giới hạn vòng đời token

JWT hiện có thời hạn cố định 7 ngày và không có refresh-token endpoint. Cách xử lý khi server trả `401` là xóa phiên và đăng nhập lại; không tiếp tục gửi token cũ hoặc tự tạo token mới ở client.

## Middleware và bảo vệ API

Middleware là các bước xử lý request chạy trước/sau handler nghiệp vụ. Backend kết hợp các lớp sau:

1. **Bảo vệ HTTP và CORS:** Helmet thiết lập HTTP security headers; CORS chỉ cho phép origin nằm trong cấu hình `ALLOWED_ORIGINS` (request từ ứng dụng di động không có browser origin vẫn được xử lý).
2. **Giới hạn và parse body:** Express đọc JSON với giới hạn 1 MB. Rate limiter áp dụng cho đăng nhập: tối đa 10 lần trong 15 phút cho mỗi nguồn theo cấu hình mặc định.
3. **Validation:** middleware/schema kiểm tra body, ID và query trước khi truy vấn hoặc thay đổi dữ liệu. Lỗi đầu vào trả `400` cùng thông tin trường phù hợp.
4. **`xacThuc`:** đọc header `Authorization: Bearer ...`, xác minh chữ ký và hạn JWT bằng `JWT_SECRET`, rồi gắn payload đã xác minh vào `req.nguoiDung`. Thiếu/sai/hết hạn token trả `401`.
5. **`choPhep(...vaiTro)`:** kiểm tra `req.nguoiDung.vaiTro` thuộc danh sách cho phép; thiếu quyền trả `403`. Các router nghiệp vụ thường chạy `router.use(xacThuc)` trước rồi mới kiểm tra vai trò trên route ghi dữ liệu.
6. **Kiểm tra quyền theo bản ghi:** handler tiếp tục giới hạn dữ liệu theo cư dân/căn hộ đang liên kết, người tạo hoặc nhân viên được giao. Ví dụ, kỹ thuật chỉ đọc/cập nhật sự cố đang được phân công; biết ID tài nguyên không đồng nghĩa có quyền truy cập.
7. **Database và lỗi:** truy vấn PostgreSQL dùng tham số hóa; các thao tác nhiều bước cần tính nhất quán dùng transaction. Not-found và error handler trả JSON thống nhất, không chủ ý đưa stack trace/SQL ra client. Pool có giới hạn thời gian kết nối/truy vấn; server đóng HTTP server và pool khi shutdown.

`/api/auth/dang-nhap`, `/api/demo/*` và `/health` không yêu cầu JWT; các router nghiệp vụ và `/api/me` yêu cầu xác thực. Một số endpoint đọc kiểm tra vai trò/phạm vi ngay trong handler thay vì chỉ dựa vào `choPhep`.

## Danh mục API

Tất cả đường dẫn dưới đây tương đối với base URL backend. Trừ đăng nhập, demo và health, API nghiệp vụ yêu cầu Bearer JWT.

| Nhóm | Endpoint | Vai trò/chức năng |
|---|---|---|
| Xác thực | `POST /api/auth/dang-nhap` | Đăng nhập; kiểm tra email/mật khẩu và trả JWT. |
| Hồ sơ | `GET /api/me` | Lấy hồ sơ của tài khoản trong JWT. |
| Demo/health | `GET /api/demo`, `GET /health` | Dữ liệu demo công khai; kiểm tra API/database. |
| Căn hộ | `GET /api/can-ho`, `GET /api/can-ho/:id` | `QUAN_LY` xem toàn bộ; `CU_DAN` chỉ xem căn hộ có liên kết đang hiệu lực. |
| Căn hộ | `PATCH /api/can-ho/:id` | `QUAN_LY` sửa mã căn, diện tích hoặc tòa nhà. |
| Cư dân | `POST /api/nguoi-dung` | `QUAN_LY` tạo tài khoản; dùng để tạo cư dân hoặc nhân viên kỹ thuật theo `vaiTro`. |
| Cư dân/căn hộ | `POST /api/can-ho/:id/cu-dan`, `DELETE /api/can-ho/:id/cu-dan/:nguoiDungId` | `QUAN_LY` gắn/hủy gắn cư dân. |
| Khoản phí | `GET /api/khoan-phi`, `POST /api/khoan-phi`, `PATCH /api/khoan-phi/:id` | Xem khoản phí theo phạm vi; `QUAN_LY` tạo/sửa. |
| Hóa đơn | `GET /api/hoa-don`, `GET /api/hoa-don/:id` | `QUAN_LY` xem tất cả; `CU_DAN` chỉ xem hóa đơn căn hộ liên kết; có thể lọc `thang=YYYY-MM`. |
| Hóa đơn | `POST /api/hoa-don/phat-hanh` | `QUAN_LY` xem trước/tạo hóa đơn cho kỳ. |
| Thanh toán | `POST /api/thanh-toan`, `GET /api/thanh-toan` | `CU_DAN` tạo yêu cầu và xem giao dịch của mình; `QUAN_LY` xem danh sách và lọc `trangThai`. |
| Thanh toán | `PATCH /api/thanh-toan/:id/duyet`, `PATCH /api/thanh-toan/:id/tu-choi` | `QUAN_LY` quyết định giao dịch đang chờ. |
| Công nợ/biên lai | `GET /api/cong-no`, `GET /api/hoa-don/:id/bien-lai` | Xem công nợ theo vai trò/phạm vi; lấy biên lai khi thanh toán đã được duyệt. |
| Sự cố | `POST /api/su-co`, `GET /api/su-co`, `GET /api/su-co/:id` | `CU_DAN` tạo/xem sự cố của mình; `QUAN_LY` xem toàn bộ; `KY_THUAT` chỉ xem sự cố được giao. Có thể lọc `trangThai`. |
| Sự cố | `PATCH /api/su-co/:id/tiep-nhan`, `PATCH /api/su-co/:id/phan-cong` | `QUAN_LY` tiếp nhận và phân công/đổi nhân viên kỹ thuật. |
| Sự cố | `PATCH /api/su-co/:id/trang-thai`, `POST /api/su-co/:id/danh-gia` | `KY_THUAT` cập nhật bước xử lý; `CU_DAN` đánh giá sự cố đã hoàn tất của mình. |
| Tiện ích | `GET /api/tien-ich`, `POST /api/tien-ich`, `POST /api/tien-ich/:id/khung-gio` | Xem tiện ích; `QUAN_LY` tạo tiện ích và khung giờ. |
| Đặt tiện ích | `POST /api/tien-ich/:id/dat-cho`, `DELETE /api/dat-tien-ich/:id` | `CU_DAN` đặt/hủy lượt của mình; backend kiểm tra căn hộ, thời gian và sức chứa. |
| Thang máy | `POST /api/thang-may/dang-ky`, `GET /api/thang-may/dang-ky` | Cư dân gửi đăng ký; quản lý xem danh sách. |
| Thang máy | `PATCH /api/thang-may/dang-ky/:id/duyet`, `PATCH /api/thang-may/dang-ky/:id/tu-choi` | `QUAN_LY` duyệt/từ chối. |
| Khách thăm | `POST /api/khach-tham`, `GET /api/khach-tham` | Cư dân khai báo; quản lý tra cứu. |
| Dịch vụ | `POST /api/dang-ky-dich-vu`, `GET /api/dang-ky-dich-vu` | Cư dân gửi yêu cầu; quản lý xem danh sách. |
| Dịch vụ | `PATCH /api/dang-ky-dich-vu/:id/duyet`, `PATCH /api/dang-ky-dich-vu/:id/tu-choi` | `QUAN_LY` quyết định yêu cầu. |
| Thông báo | `POST /api/thong-bao`, `GET /api/thong-bao` | Quản lý gửi theo phạm vi; người dùng xem các thông báo được nhận. |
| Thông báo | `PATCH /api/thong-bao/:id/da-doc` | `CU_DAN` đánh dấu thông báo đã đọc. |
| Báo cáo | `GET /api/bao-cao/doanh-thu`, `/api/bao-cao/cong-no`, `/api/bao-cao/su-co`, `/api/bao-cao/dich-vu` | `QUAN_LY`; hỗ trợ lọc tháng (`thang=YYYY-MM`) và tòa (`toaNhaId`) nếu phù hợp báo cáo. |

Các route được khai báo tại [`backend/src/routes/`](./backend/src/routes/). Validation của từng nhóm nằm trong `backend/src/validators/`; endpoint trả `400` nếu body/query sai hoặc `403` nếu vai trò/phạm vi không hợp lệ.

## Cấu trúc dữ liệu

Các migrations xây dựng những nhóm dữ liệu nghiệp vụ:

- Tài khoản, vai trò, tòa nhà, căn hộ và quan hệ cư dân/căn hộ có thời hạn.
- Khoản phí, hóa đơn, chi tiết hóa đơn, giao dịch thanh toán và biên lai.
- Sự cố, người được phân công, lịch sử trạng thái và đánh giá.
- Tiện ích, khung giờ, lượt đặt và sức chứa.
- Đăng ký thang máy, khách thăm và đăng ký dịch vụ.
- Thông báo, phạm vi gửi, danh sách người nhận và trạng thái đã đọc.

Các nghiệp vụ cần nhiều thay đổi đồng bộ dùng PostgreSQL transaction; ví dụ tạo yêu cầu thanh toán đồng thời cập nhật trạng thái hóa đơn, và đặt chỗ kiểm tra sức chứa trong transaction để tránh vượt số lượng khi nhiều request cùng lúc.

## Cài đặt và chạy

### Yêu cầu

- Node.js và npm.
- PostgreSQL; có thể dùng Supabase PostgreSQL với cấu hình kết nối phù hợp.
- Flutter SDK theo ràng buộc trong `Flutter/pubspec.yaml`.
- Android Studio, Android SDK và JDK 17 trở lên cho Android Admin.

### Backend

```powershell
cd backend
npm ci
```

Tạo `backend/.env` từ [`backend/.env.example`](./backend/.env.example), cấu hình tối thiểu `DATABASE_URL`, `JWT_SECRET` (chuỗi ngẫu nhiên đủ mạnh) và `PORT`. Khởi tạo migrations cùng seed phát triển:

```powershell
npm run db:setup
npm start
```

Mặc định server chạy tại cổng `3000`. Kiểm tra:

```powershell
curl http://localhost:3000/health
npm test
```

`npm run db:setup` chạy migrations rồi seed phát triển; chỉ chạy trên database phát triển riêng, không dùng cho production. Chi tiết backup, migrations và seed xem [`backend/README.md`](./backend/README.md).

### Flutter Client

```powershell
cd Flutter
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

`10.0.2.2` dùng cho Android Emulator kết nối server trên máy phát triển. Thiết bị thật cần địa chỉ IP LAN của máy chạy backend hoặc URL HTTPS đã triển khai. Có thể cấu hình lại backend trong ứng dụng.

### Android Admin

Mở `android-admin` trong Android Studio hoặc chạy từ PowerShell:

```powershell
cd android-admin
.\gradlew.bat testDebugUnitTest
.\gradlew.bat installDebug -PapiBaseUrl=http://10.0.2.2:3000
```

Bản debug có thể dùng HTTP cho local development. Bản release yêu cầu HTTPS; không phân phối build debug hoặc cấu hình máy chủ nội bộ cho production.

## Kiểm thử

```powershell
cd backend
npm test
```

```powershell
cd Flutter
flutter test
```

```powershell
cd android-admin
.\gradlew.bat testDebugUnitTest
```

Backend dùng Node test runner cho unit/integration tests; Android Admin có unit tests cho validation, nghiệp vụ tính phí/công nợ/báo cáo/sự cố và xử lý ngày giờ; Flutter có widget/model tests.

## Lưu ý bảo mật

- Không commit `.env`, mật khẩu database, `JWT_SECRET`, khóa ký Android, token, thông tin đăng nhập thật hoặc dữ liệu cư dân.
- Không lưu token dạng văn bản thuần trong source code, log, URL hoặc query string. Không ghi header `Authorization` vào log.
- Chỉ dùng HTTPS trong môi trường triển khai; CORS không thay thế xác thực hoặc phân quyền.
- Kiểm tra role trên backend là bắt buộc; kiểm tra/ẩn nút trên client không phải ranh giới bảo mật.
- Dùng dữ liệu mẫu trong môi trường riêng; không chạy seed phát triển hoặc test trên database production.
