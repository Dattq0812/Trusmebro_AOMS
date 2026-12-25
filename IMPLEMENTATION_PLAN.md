# Kế hoạch hoàn thiện Backend AOMS

## 1. Trạng thái hiện tại

- **Đã triển khai:** Phase 1–7, migrations `001–011`, API, validation và các luồng nghiệp vụ hiện có, bao gồm hợp đồng/PDF, hóa đơn tự động và phụ thu quá hạn.
- **Đã xác minh:** Ngày 25/12/2026, database PostgreSQL local cô lập `aoms_phase7_test` đã áp dụng migration `011`; `npm test` đạt 48/48 test và backend local trả health/database OK.
- **Chưa áp dụng production:** Migration `011` và các thay đổi Phase 7 đã được kiểm thử local, không áp dụng lên Supabase/production. Job phụ thu quá hạn mặc định tắt.
- **Triển khai môi trường:** Trước khi migrate production, review toàn bộ migrations đang chờ và backup database; xác nhận đúng `DATABASE_URL`. Không chạy seed phát triển trên production.

- [x] Khởi tạo Node.js backend.
- [x] Cấu hình Express, CORS, dotenv và PostgreSQL.
- [x] Kết nối database đã được sửa và sẵn sàng kiểm thử lại.
- [x] Đăng nhập bằng email/mật khẩu.
- [x] Hash và kiểm tra mật khẩu bằng `bcryptjs`.
- [x] Phát hành JWT.
- [x] Middleware xác thực JWT.
- [x] Middleware phân quyền theo vai trò.
- [x] API kiểm tra sức khỏe `/health`.
- [x] Hoàn thiện API nghiệp vụ theo Phase 3–7 hiện hành.
- [x] Bổ sung migration `001–011`, seed data, validation và test nền tảng/Phase 3–7.
- [x] Triển khai cảnh báo quá hạn theo cấp và phụ thu idempotent; đồng bộ API client/admin, OpenAPI và integration tests.
- [ ] Lập kế hoạch migrate production sau review nghiệp vụ, backup và phê duyệt vận hành.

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

**Trạng thái:** Đã triển khai API, migration và luồng thanh toán theo phương thức.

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
5. Cư dân chọn `CHUYEN_KHOAN` hoặc `TIEN_MAT` khi gửi thanh toán.
6. Chuyển khoản mô phỏng thành công trong cùng transaction: tự duyệt, cập nhật
   hóa đơn đã thanh toán, phát hành biên lai và trả thông tin tài khoản mẫu.
7. Tiền mặt trực tiếp chuyển sang `CHO_DUYET`; Admin duyệt hoặc từ chối.

### Tiêu chí hoàn thành

- [x] Phát hành hóa đơn không tạo bản ghi trùng cho cùng căn hộ và tháng.
- [x] Tổng hóa đơn bằng tổng các dòng chi tiết.
- [x] Duyệt thanh toán cập nhật hóa đơn và biên lai trong cùng transaction.
- [x] Chuyển khoản tự động hoàn tất; chỉ tiền mặt trực tiếp chờ Admin duyệt.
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

## 10. Phase 7 - Hợp đồng thuê, hóa đơn tự động và quá hạn [Đã triển khai backend; chưa áp dụng production]

**Tài liệu nghiệp vụ:** [Chi_tiet_Phase_7.md](./Chi_tiet_Phase_7.md). Các luồng backend, migration, API, job, OpenAPI và kiểm thử đã được triển khai; cần review riêng trước khi áp dụng production.

### Thông tin hợp đồng thuê

Hợp đồng trả mã tự sinh, căn hộ/tòa nhà, chủ sở hữu, người thuê, thời hạn, tiền
thuê, tiền đặt cọc, điều khoản và thông tin snapshot bên cho thuê
(tên/liên hệ/địa chỉ). Tài liệu PDF được lưu ở bảng `hop_dong_tai_lieu`, tối đa
10 MiB; backend lưu SHA-256 và audit người/thời điểm tải lên. Chủ sở hữu và người
thuê xác nhận qua tài khoản riêng; sau lần xác nhận đầu tiên, PDF và nội dung
hợp đồng bị khóa. Quản lý chỉ hoàn tất ký sau khi cả hai xác nhận. Đây là nhật
ký xác nhận/toàn vẹn, không phải chữ ký điện tử pháp lý; không thu thập sinh trắc
hoặc tạo chữ ký thay người dùng.

### Quy tắc nghiệp vụ cần giữ nhất quán

- Hóa đơn quá hạn từ ngày Việt Nam lớn hơn `ngay_phat_hanh + 15`; chỉ xử lý hóa
  đơn chưa thanh toán và không có thanh toán đang hiệu lực. Bỏ qua giao dịch
  `CHO_DUYET`, `CHO_XAC_NHAN` hoặc `DA_DUYET`.
- Dùng `d = ngày Việt Nam - (ngay_phat_hanh + 15)`; ngày quá hạn 1–3 chỉ nhắc,
  không phạt.
  Cấp 1: ngày 4–7, 50.000đ + 0,05% gốc/ngày sau ân hạn, trần 5%. Cấp 2:
  ngày 8–15, 100.000đ + 0,10%/ngày, trần 8%. Cấp 3: từ ngày 16, 200.000đ
  + 0,15%/ngày, trần 10%. Tổng phí làm tròn đến 1.000đ rồi giới hạn theo trần
  chính xác tính từ tiền gốc.
- Gốc là tổng các dòng chi tiết không phải phụ thu. Hóa đơn có tối đa một
  dòng phụ thu `khoan_phi_id = NULL`; khi lên cấp phải cập nhật dòng và tổng
  hóa đơn, không cộng dồn lại ở mỗi lần chạy.
- Job idempotent theo `(hoa_don_id, ma_canh_bao)`; cảnh báo ghi
  `thong_bao` và người nhận đang hiệu lực của căn hộ. Job chỉ chạy nội bộ hoặc
  qua quy trình vận hành có preview/backup, không mở API apply cho cư dân.

### Database phụ thu quá hạn

Migration `008_overdue_penalties.sql` triển khai:

- Bảo đảm `chi_tiet_hoa_don.khoan_phi_id` nullable.
- Tạo `hoa_don_canh_bao_qua_han` để lưu lịch sử từng cấp và snapshot:
  `hoa_don_id`, `ma_canh_bao`, `cap_canh_bao`, `so_ngay_qua_han`,
  `tien_goc`, `tien_phat`, `thong_bao_id`, `tao_luc`; unique
  `(hoa_don_id, ma_canh_bao)` chống gửi lặp cùng cấp.
- Thêm `hoa_don_phi.cap_canh_bao` và `hoa_don_phi.so_tien_phat` làm trường tổng
  hợp; `chi_tiet_hoa_don` vẫn là nguồn đối soát tiền gốc/phụ thu.
- Thêm index quét hóa đơn `CHUA_THANH_TOAN` theo hạn nộp và index nhận diện
  dòng phụ thu/nhắc việc phù hợp với truy vấn thực tế.
- Giữ lịch sử `hoa_don_nhac_nho` hiện tại; không dùng duy nhất `loai='QUA_HAN'`
  để đại diện các cấp leo thang vì constraint unique `(hoa_don_id, loai)` chỉ
  cho một bản ghi loại đó trên mỗi hóa đơn.
- Chuyển nhắc quá hạn cũ của hóa đơn còn quá hạn/chưa thanh toán sang lịch sử
  cấp 0 để tránh tạo thông báo cấp 0 trùng.

Migration `011_fix_billing_rules_and_schema_fixes.sql` đổi tên bảng tài liệu
hợp đồng từ `hop_don_tai_lieu` sang `hop_dong_tai_lieu`, bổ sung
`hoa_don_phi.ngay_phat_hanh`, đồng bộ view xác định quá hạn theo ngày phát hành,
và thêm các ràng buộc/trigger bảo vệ tính nhất quán, khóa hóa đơn và chi tiết
sau khi đã có thanh toán. Migration runner lưu migration đã áp dụng trong
`schema_migrations`; không chạy thủ công lại migration đã ghi nhận.

### Hợp đồng API

**Flutter cư dân** tiếp tục đọc:

```text
GET /api/hoa-don
GET /api/hoa-don/:id
GET /api/cong-no
```

Mỗi hóa đơn trả `tienGoc`, `tienPhat`, `tongTien`,
`soNgayQuaHan`, `capCanhBao`, `maCanhBao`; chi tiết có thể đánh dấu dòng phạt
bằng `loaiDong: "PHU_THU_QUA_HAN"`. Khi chưa quá hạn, số ngày/cấp là `0`.
Client chỉ hiển thị số liệu backend; không tự tính lại mức phạt.

**Android Admin** sử dụng:

```text
GET /api/cong-no
GET /api/bao-cao/cong-no
GET /api/bao-cao/cong-no/chi-tiet?capCanhBao=1&page=1&limit=20
```

Endpoint danh sách quá hạn hiện có là API chỉ `QUAN_LY`, có phân trang
và lọc theo cấp. Báo cáo tổng hợp trả số hóa đơn, tổng công nợ, số quá hạn và
tổng phụ thu theo tháng/tòa nhà. Chi tiết hóa đơn trả số tiền dạng decimal
chính xác cùng `loaiDong` cho dòng phụ thu;
ví dụ JSON và tên trường khớp phần Phase 7 trong README.
Không cung cấp endpoint ghi/cộng phí cho client; việc apply thuộc job/CLI nội bộ.
Các response, quyền và query parameters đã được bổ sung vào `openapi.yaml`.

### Trạng thái triển khai

- Đã thêm processor giao dịch idempotent, dòng phụ thu cập nhật theo cấp và
  cảnh báo gửi đến cư dân đang hiệu lực; `CHO_DUYET`/đã thanh toán bị loại trừ.
- Scheduler chỉ áp dụng khi `OVERDUE_PENALTY_ENABLED=true` (mặc định tắt).
- CLI `penalty:dry`/`penalty:apply` chỉ kết nối local database có tên `*_test`;
  mặc định chạy dry-run.
- Migrations `001–011` và toàn bộ 48 test đã chạy thành công trên local
  `aoms_phase7_test`; backend local trả health/database OK. Không thực hiện thay
  đổi lên Supabase/production.

### Quyết định và ranh giới vận hành

- Hóa đơn suy ra `QUA_HAN` từ ngày phát hành cộng 15 ngày khi đọc; trạng thái
  lưu trong DB không bị đổi thành `QUA_HAN`.
- Nhắc trước hạn không đổi; cảnh báo và phụ thu quá hạn chạy riêng, chỉ với
  hóa đơn `CHUA_THANH_TOAN` không có thanh toán `CHO_DUYET`.
- `loai_dong` là dấu nhận diện có cấu trúc cho dòng phụ thu; không dựa vào tên
  hiển thị. Báo cáo quá hạn cũng loại hóa đơn chờ duyệt.
- CLI chính thức hỗ trợ `--dry-run`/`--apply`, mặc định dry-run và chặn mọi DB
  không phải local `*_test`. Scheduler chỉ áp phụ thu khi cờ bật.
- Migration/job đã được áp dụng và kiểm thử trên `aoms_phase7_test`; không thay
  đổi Supabase/production. Chỉ xem xét môi trường thật sau phê duyệt và quy
  trình backup riêng.

### Kiểm chứng triển khai

- Unit tests bao phủ các mốc ngày, làm tròn và trần chính xác.
- Integration tests xác nhận dry-run rollback, không nhân đôi khi chạy lặp,
  cập nhật phụ thu khi tăng cấp, loại trừ thanh toán đang chờ/đã thanh toán,
  quyền Admin và response API.
- Migrations đến `011` đã áp dụng thành công trên local `aoms_phase7_test`;
  `npm test` đạt 48/48, không có test bị bỏ qua. Smoke test `/health` local trả
  database OK.

## 11. Migration và dữ liệu mẫu

- [x] Bổ sung migration có version; `schema.sql` được giữ để tương thích.
- [x] Tạo migration riêng cho schema nền, auth/căn hộ, billing, sự cố, dịch vụ và thông báo.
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

### Kiểm tra vận hành

- [x] `GET /health` trả trạng thái server và database.
- [x] Health check trả `503` khi database không truy cập được.
- [ ] Không có secret trong log.
- [x] `npm test` chạy được từ thư mục `backend` (48/48 test pass trên PostgreSQL local cô lập sau migration `011`, 0 skipped trong lần xác minh ngày 25/12/2026).
- [x] Tạo đặc tả OpenAPI cho toàn bộ API trong [`openapi.yaml`](./openapi.yaml).
- [x] Test cảnh báo leo thang/phụ thu Phase 7 theo checklist mục 10.

## 13. Thứ tự thực hiện đề xuất

1. Hoàn thành Phase 1: nền tảng, lỗi và validation.
2. Hoàn thành Phase 2: xác thực, người dùng và căn hộ.
3. Hoàn thành migration/seed tối thiểu. [x]
4. Hoàn thành Phase 3: hóa đơn, thanh toán và công nợ. [x]
5. Hoàn thành Phase 4: sự cố. [x]
6. Hoàn thành Phase 5: tiện ích và dịch vụ.
7. Hoàn thành Phase 6: thông báo và báo cáo. [x]
8. Hoàn thành các luồng hợp đồng thuê/catalog dịch vụ Phase 7 hiện hành.
9. Review và lập kế hoạch áp dụng migrations/feature Phase 7 lên production sau khi có backup và phê duyệt.
10. Duy trì test nghiệp vụ end-to-end trên PostgreSQL CI.

Mỗi phase nên được commit riêng trên nhánh `backend`, với format commit đề xuất:

```text
feat(auth): complete apartment access APIs
feat(billing): add invoice and payment workflow
feat(incidents): add incident assignment and tracking
feat(services): add facility booking APIs
test(api): add integration coverage
```
