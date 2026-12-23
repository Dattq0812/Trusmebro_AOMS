# Kế hoạch hoàn thiện Backend AOMS

## 1. Trạng thái hiện tại

- **Đã triển khai:** Phase 1–8 backend, migrations `001–008`, validation và các API/job nghiệp vụ theo kế hoạch.
- **Kiểm chứng:** Chạy unit/integration tests trong checkout monorepo trước khi phát hành; integration tests cần PostgreSQL test DB.
- **Cần làm khi deploy:** Xác nhận database đích đã áp migration `007` và `008`; giữ `OVERDUE_PENALTY_ENABLED=false` cho đến khi chính sách được duyệt và có backup.

- [x] Khởi tạo Node.js backend.
- [x] Cấu hình Express, CORS, dotenv và PostgreSQL.
- [x] Kết nối database đã được sửa và sẵn sàng kiểm thử lại.
- [x] Đăng nhập bằng email/mật khẩu.
- [x] Hash và kiểm tra mật khẩu bằng `bcryptjs`.
- [x] Phát hành JWT.
- [x] Middleware xác thực JWT.
- [x] Middleware phân quyền theo vai trò.
- [x] API kiểm tra sức khỏe `/health`.
- [x] Hoàn thiện API nghiệp vụ theo các Phase 3–8 backend trong phạm vi plan.
- [x] Bổ sung migration, seed data, validation và test nền tảng/Phase 3–8.

## 2. Nguyên tắc triển khai

1. Hoàn thành từng phase theo thứ tự, không mở rộng phase tiếp theo khi phase trước chưa có test cơ bản.
2. Mọi API nghiệp vụ phải dùng JWT và kiểm tra quyền ở server.
3. Mọi câu lệnh SQL phải dùng query parameter, không nối chuỗi dữ liệu từ request.
4. Các nghiệp vụ thay đổi nhiều bảng phải dùng transaction PostgreSQL.
5. Không trả `error.message`, SQL hoặc thông tin nhạy cảm ra client ở production.
6. Mỗi API mới cần có validation, status code và trường hợp lỗi rõ ràng.
7. Không commit `.env`, mật khẩu, JWT secret hoặc dữ liệu thật.

## 3. Cấu trúc backend mục tiêu

```text
src/
├── config/
│   └── env.js
├── controllers/
├── middleware/
│   ├── auth.js
│   ├── errorHandler.js
│   └── validate.js
├── repositories/
├── routes/
├── services/
├── validators/
├── db.js
└── index.js

database/
├── migrations/
└── seeds/

tests/
├── integration/
└── unit/
```

## 4. Phase 1 - Củng cố nền tảng [Hoàn thành]

**Mục tiêu:** backend có cấu trúc ổn định trước khi thêm nghiệp vụ.

### Công việc

- [x] Tạo module kiểm tra biến môi trường bắt buộc: `DATABASE_URL`, `JWT_SECRET`, `PORT`.
- [x] Tách xử lý lỗi thành middleware dùng chung.
- [x] Chuẩn hóa response lỗi và response thành công.
- [x] Thêm validation request body/query/params.
- [x] Giới hạn CORS theo origin của Flutter app và môi trường phát triển.
- [x] Thêm graceful shutdown cho HTTP server và PostgreSQL pool.
- [x] Thêm timeout và xử lý lỗi kết nối database.
- [x] Thêm `helmet`, rate limit cho đăng nhập và giới hạn kích thước JSON nếu phù hợp.
- [x] Bổ sung script `dev`, `start` và `test` trong `package.json`.
- [x] Tạo `.env.example` không chứa giá trị thật.

### Tiêu chí hoàn thành

- Server không khởi động nếu thiếu biến môi trường bắt buộc.
- Lỗi không làm lộ SQL, password hoặc stack trace.
- API trả status code nhất quán.
- Có thể chạy backend bằng `npm run dev` và `npm start`.

## 5. Phase 2 - Xác thực và quản lý căn hộ [Hoàn thành]

**Use case:** UC-01, UC-05, UC-06.

### API

```text
POST /api/auth/dang-nhap
GET  /api/me
GET  /api/can-ho
GET  /api/can-ho/:id
POST /api/can-ho/:id/cu-dan
DELETE /api/can-ho/:id/cu-dan/:nguoiDungId
```

### Công việc

- [x] Validate email và mật khẩu khi đăng nhập.
- [x] Thêm API tạo/quản lý người dùng cho Admin để vận hành việc gắn cư dân.
- [x] Bảo vệ `/api/can-ho` bằng `xacThuc`.
- [x] Admin xem và cập nhật toàn bộ căn hộ.
- [x] Cư dân chỉ xem căn hộ mà mình đang được gắn.
- [x] Kiểm tra thời hạn quan hệ cư dân - căn hộ.
- [x] Không trả `mat_khau_hash` trong bất kỳ response nào.
- [x] Thêm ràng buộc vai trò và quan hệ cư dân trong database.

### Tiêu chí hoàn thành

- Đăng nhập đúng trả JWT; sai trả `401` với thông báo chung.
- Request không có JWT trả `401`.
- Sai vai trò trả `403`.
- Cư dân không thể xem hoặc sửa dữ liệu căn hộ khác.
- Admin có thể gắn và hủy gắn cư dân hợp lệ.

## 6. Phase 3 - Phí, hóa đơn và công nợ

**Trạng thái:** Đã triển khai API, migration và luồng duyệt thanh toán cơ bản.

**Use case:** UC-08, UC-09, UC-10, UC-11, UC-12.

### Bổ sung database

```text
thanh_toan
bien_lai
```

Nên bổ sung thêm:

- Unique `(can_ho_id, thang)` cho hóa đơn.
- Trạng thái hóa đơn: `CHUA_THANH_TOAN`, `CHO_DUYET`, `DA_THANH_TOAN`, `QUA_HAN`.
- Trạng thái thanh toán: `CHO_DUYET`, `DA_DUYET`, `TU_CHOI`, `THAT_BAI`.
- Mã giao dịch duy nhất từ cổng thanh toán.
- Thời gian tạo, cập nhật và duyệt.

### API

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

### Luồng bắt buộc

1. Admin cấu hình khoản phí.
2. Hệ thống phát hành hóa đơn theo tháng.
3. Hệ thống tính tiền theo diện tích hoặc loại khoản phí.
4. Cư dân xem chi tiết hóa đơn.
5. Cư dân tạo yêu cầu thanh toán.
6. Giao dịch được ghi nhận ở trạng thái chờ duyệt.
7. Admin duyệt hoặc từ chối giao dịch.
8. Khi duyệt, cập nhật hóa đơn và phát hành biên lai.

### Tiêu chí hoàn thành

- [x] Phát hành hóa đơn không tạo bản ghi trùng cho cùng căn hộ và tháng.
- [x] Tổng hóa đơn bằng tổng các dòng chi tiết.
- [x] Duyệt thanh toán cập nhật hóa đơn và biên lai trong cùng transaction.
- [x] Cư dân chỉ xem hóa đơn của căn hộ mình.
- [x] Admin xem được danh sách công nợ và giao dịch cần duyệt.

## 7. Phase 4 - Quản lý sự cố

**Trạng thái:** Đã triển khai migration, API theo vai trò, lịch sử và đánh giá.

**Use case:** UC-14, UC-15, UC-16, UC-17, UC-18.

### Bổ sung database

```text
su_co
phan_cong_su_co
lich_su_su_co
danh_gia_su_co
```

Trạng thái đề xuất:

```text
MOI
DA_TIEP_NHAN
DANG_XU_LY
DA_HOAN_TAT
DA_DONG
```

### API

```text
POST  /api/su-co
GET   /api/su-co
GET   /api/su-co/:id
PATCH /api/su-co/:id/tiep-nhan
PATCH /api/su-co/:id/phan-cong
PATCH /api/su-co/:id/trang-thai
POST  /api/su-co/:id/danh-gia
```

### Quy tắc

- [x] Cư dân tạo và theo dõi sự cố của căn hộ mình đang được gắn.
- [x] Admin tiếp nhận và phân công nhân viên có vai trò `KY_THUAT`.
- [x] Nhân viên kỹ thuật được phân công cập nhật tiến độ.
- [x] Mọi hành động và thay đổi trạng thái được lưu lịch sử.
- [x] Chỉ cho đánh giá khi sự cố đã hoàn tất; sau đánh giá chuyển sang `DA_DONG`.
- [x] Không cho xem/cập nhật/đánh giá sự cố của người khác hoặc ngoài phạm vi phân công.

## 8. Phase 5 - Tiện ích và dịch vụ

**Trạng thái:** Đã triển khai migration, APIs và xác minh đặt chỗ đồng thời trên PostgreSQL local.

**Use case:** UC-21, UC-22, UC-23, UC-24.

### Bổ sung database

```text
tien_ich
khung_gio_tien_ich
dat_tien_ich
dang_ky_thang_may
khach_tham
dang_ky_dich_vu
```

### API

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

Đã bổ sung `POST /api/tien-ich/:id/khung-gio` để Admin tạo khung giờ đặt chỗ,
cùng endpoint tạo/xem và duyệt/từ chối đăng ký dịch vụ/thang máy để khép kín
luồng nghiệp vụ.

### Tiêu chí hoàn thành

- [x] Không thể vượt sức chứa khung giờ.
- [x] Kiểm tra sức chứa và tạo lượt đặt dùng transaction, khóa dòng khung giờ.
- [x] Cư dân chỉ quản lý đăng ký của mình.
- [x] Admin duyệt hoặc từ chối đăng ký thang máy/dịch vụ.
- [x] Khách thăm có thời gian hiệu lực rõ ràng.
- [x] API tạo tiện ích và khung giờ hỗ trợ cấu hình sức chứa.

## 9. Phase 6 - Thông báo và báo cáo

**Trạng thái:** Đã triển khai migration, thông báo theo phạm vi và báo cáo quản lý.

**Use case:** UC-25, UC-26, UC-27.

### Bổ sung database

```text
thong_bao
thong_bao_nguoi_nhan
```

### API

```text
POST  /api/thong-bao
GET   /api/thong-bao
PATCH /api/thong-bao/:id/da-doc

GET   /api/bao-cao/doanh-thu
GET   /api/bao-cao/cong-no
GET   /api/bao-cao/su-co
GET   /api/bao-cao/dich-vu
```

### Tiêu chí hoàn thành

- [x] Admin đăng thông báo toàn khu, tòa nhà hoặc căn hộ.
- [x] Cư dân chỉ nhận thông báo phù hợp với quyền/căn hộ đang hiệu lực.
- [x] Có trạng thái đã đọc/chưa đọc theo người nhận.
- [x] Báo cáo doanh thu, công nợ, sự cố, dịch vụ hỗ trợ lọc tháng/tòa nhà.
- [x] Truy vấn tổng hợp có index hỗ trợ và lọc trên server.

## 10. Phase 8 - Cảnh báo quá hạn và phụ thu [Backend đã triển khai]

- [x] Chỉ xử lý hóa đơn `CHUA_THANH_TOAN` đã quá hạn và không có thanh toán `CHO_DUYET`.
- [x] Ba ngày đầu chỉ nhắc; từ ngày 4 áp dụng phụ thu theo cấp, làm tròn đến 1.000 đồng và giới hạn theo trần.
- [x] Cập nhật một dòng phụ thu duy nhất khi cấp tăng; lưu lịch sử cảnh báo idempotent.
- [x] Thêm API báo cáo chi tiết công nợ quá hạn và cập nhật metadata hóa đơn/OpenAPI.
- [x] Thêm CLI preview/apply, giới hạn database local/test và tắt scheduler phụ thu mặc định.
- [ ] Tích hợp metadata/API Phase 8 vào Flutter và Android Admin.
- [ ] Chỉ bật scheduler phụ thu sau khi chính sách được duyệt, migration được áp dụng và có backup.

## 11. Migration và dữ liệu mẫu

- [x] Bổ sung migration có version; `schema.sql` được giữ để tương thích.
- [x] Tạo migration riêng cho schema nền, auth/căn hộ, billing, sự cố, dịch vụ, thông báo, hợp đồng và phụ thu quá hạn.
- [x] Thêm seed Admin, cư dân, tòa nhà, căn hộ và khoản phí mẫu.
- [x] Không lưu mật khẩu dạng plain text trong seed.
- [x] Thêm script chạy migration/seed có thể lặp lại an toàn.
- [x] Ghi rõ cách tạo database local/test mới; không hướng dẫn xóa database production.

## 12. Kiểm thử bắt buộc

### Unit test

- [x] Tính tiền theo diện tích và làm tròn chính xác đến hai chữ số thập phân.
- [x] Kiểm tra vai trò qua route authorization tests.
- [x] Kiểm tra trạng thái hóa đơn.
- [x] Kiểm tra chuyển trạng thái sự cố.
- [x] Kiểm tra sức chứa tiện ích (biên sức chứa và overflow).

### Integration test

- [x] Truy cập API không có token.
- [x] Truy cập sai vai trò.
- [x] Validation API billing trước khi truy cập database.
- [x] Validation API sự cố và kiểm tra các vai trò không được phép.
- [x] Unit test validator Phase 5–6.
- [x] Integration test xác thực/quyền/validation route Phase 5–6.
- [x] Đăng nhập thành công/thất bại.
- [x] Cư dân không truy cập hóa đơn/sự cố/thông báo của cư dân khác.
- [x] Phát hành hóa đơn không tạo bản ghi trùng.
- [x] Duyệt thanh toán cập nhật hóa đơn và biên lai.
- [x] Không thể đánh giá sự cố chưa hoàn tất.
- [x] Đặt tiện ích đồng thời không vượt sức chứa trên PostgreSQL.
- [x] Unit test quy tắc phụ thu, mốc ngày, làm tròn và trần.
- [x] Integration test quyền truy cập báo cáo công nợ quá hạn.
- [ ] Chạy integration tests migration/job phụ thu trên PostgreSQL test DB trước khi phát hành.

### Kiểm tra vận hành

- [x] `GET /health` trả trạng thái server và database.
- [x] Health check trả `503` khi database không truy cập được.
- [ ] Không có secret trong log.
- [x] `npm test` chạy được từ thư mục `backend` (33 test pass trên PostgreSQL local).
- [x] Tạo đặc tả OpenAPI cho toàn bộ API trong [`openapi.yaml`](./openapi.yaml).

## 13. Thứ tự thực hiện đề xuất

1. Hoàn thành Phase 1: nền tảng, lỗi và validation.
2. Hoàn thành Phase 2: xác thực, người dùng và căn hộ.
3. Hoàn thành migration/seed tối thiểu. [x]
4. Hoàn thành Phase 3: hóa đơn, thanh toán và công nợ. [x]
5. Hoàn thành Phase 4: sự cố. [x]
6. Hoàn thành Phase 5: tiện ích và dịch vụ.
7. Hoàn thành Phase 6: thông báo và báo cáo. [x]
8. Hoàn thành hợp đồng thuê/catalog dịch vụ Phase 7. [x]
9. Hoàn thiện cảnh báo/phụ thu quá hạn Phase 8 backend. [x]
10. Tích hợp Phase 8 vào Flutter và Android Admin.
11. Duy trì test nghiệp vụ end-to-end trên PostgreSQL CI.

Mỗi phase nên được commit riêng trên nhánh `backend`, với format commit đề xuất:

```text
feat(auth): complete apartment access APIs
feat(billing): add invoice and payment workflow
feat(incidents): add incident assignment and tracking
feat(services): add facility booking APIs
test(api): add integration coverage
```
