# HỒ SƠ MỐC TUẦN 9: CHỐT PHÂN TÍCH HỆ THỐNG

**Học phần:** INT4211 - Phát triển ứng dụng di động và phân tán<br>
**Đề tài:** Hệ thống quản lý chung cư<br>
**Nhóm thực hiện:** Nhóm TrustMeBro

---

## 1. Danh sách thành viên & Phân công nhiệm vụ chính thức

| STT | Họ và tên | MSSV | Vai trò phụ trách |
| :---: | :--- | :---: | :--- |
| **1** | Trần Quốc Đạt | 231A010603 | **Backend & Cơ sở dữ liệu:**<br>- Xây dựng backend bằng Node.js và cơ sở dữ liệu Supabase.<br>- Phát triển API xác thực người dùng.<br>- Xây dựng chức năng quản lý hóa đơn.<br>- Triển khai backend lên Render. |
| **2** | Lê Hoàng Thiện Nhân | 231A010521 | **Ứng dụng cư dân (Flutter):**<br>- Xây dựng điều hướng và giao diện ứng dụng Flutter.<br>- Phát triển giao diện thông báo.<br>- Xây dựng biểu mẫu báo sự cố và kiểm tra dữ liệu bằng validator. |
| **3** | Lê Nguyễn Hoàng Nam | 231A290021 | **Ứng dụng quản trị (Android Java):**<br>- Xây dựng danh sách căn hộ bằng RecyclerView.<br>- Phát triển giao diện chốt hóa đơn.<br>- Xây dựng biểu đồ báo cáo. |

---

## 2. Sơ đồ Use Case tổng thể hệ thống

Hệ thống phục vụ hai nhóm tác nhân chính:

1. **`CU_DAN` (Cư dân):** Đăng nhập, tra cứu căn hộ và hóa đơn, gửi thông tin thanh toán, nhận thông báo và báo sự cố.
2. **`QUAN_LY` (Quản lý):** Quản lý tòa nhà, căn hộ, cư dân và khoản phí; lập hóa đơn, xét duyệt thanh toán, phát hành biên lai và xem báo cáo.

```mermaid
flowchart LR
    subgraph TacNhan["Tác nhân"]
        CU_DAN["Cư dân\n(CU_DAN)"]
        QUAN_LY["Quản lý\n(QUAN_LY)"]
    end

    subgraph HeThong["Hệ thống quản lý chung cư"]
        UC01["UC01: Đăng nhập và xác thực tài khoản"]
        UC02["UC02: Tra cứu căn hộ và thông tin cư dân"]
        UC03["UC03: Tra cứu hóa đơn và chi tiết khoản phí"]
        UC04["UC04: Gửi thông tin thanh toán"]
        UC05["UC05: Nhận thông báo và báo sự cố"]
        UC06["UC06: Quản lý tòa nhà, căn hộ và cư dân"]
        UC07["UC07: Quản lý danh mục khoản phí"]
        UC08["UC08: Lập và chốt hóa đơn phí"]
        UC09["UC09: Duyệt hoặc từ chối thanh toán, phát hành biên lai"]
        UC10["UC10: Theo dõi và xem báo cáo"]
    end

    CU_DAN --> UC01
    CU_DAN --> UC02
    CU_DAN --> UC03
    CU_DAN --> UC04
    CU_DAN --> UC05

    QUAN_LY --> UC01
    QUAN_LY --> UC02
    QUAN_LY --> UC06
    QUAN_LY --> UC07
    QUAN_LY --> UC08
    QUAN_LY --> UC09
    QUAN_LY --> UC10
```

---

## 3. Use Case ứng dụng cư dân (Flutter Client)

Sơ đồ dưới đây mô tả các luồng nghiệp vụ dự kiến cho cư dân và API backend tương ứng. **Trạng thái hiện tại:** mã nguồn Flutter trong `Trusmebro_AOMS/lib/main.dart` vẫn là ứng dụng đếm mẫu, chưa có màn hình nghiệp vụ hoặc lời gọi HTTP. Các API ghi “đã có” là API backend có thể tích hợp, không có nghĩa Flutter đã gọi chúng.

```mermaid
flowchart LR
    CU_DAN["Cư dân"]

    subgraph Flutter["Ứng dụng cư dân - Flutter"]
        F01["F01: Đăng nhập"]
        F02["F02: Xem hồ sơ và căn hộ"]
        F03["F03: Tra cứu hóa đơn theo tháng"]
        F04["F04: Xem chi tiết hóa đơn và biên lai"]
        F05["F05: Gửi thanh toán và theo dõi trạng thái"]
        F06["F06: Nhận thông báo"]
        F07["F07: Gửi báo sự cố"]
    end

    CU_DAN --> F01
    CU_DAN --> F02
    CU_DAN --> F03
    CU_DAN --> F04
    CU_DAN --> F05
    CU_DAN --> F06
    CU_DAN --> F07
```

### Mô tả luồng và API Flutter

Các API dưới đây được khai báo tại backend; Flutter cần triển khai gọi API và lưu JWT sau khi đăng nhập. Ngoại trừ đăng nhập, các request phải gửi `Authorization: Bearer <token>`.

| Use Case | API gọi | Dữ liệu / xử lý chính | Tình trạng |
| :--- | :--- | :--- | :--- |
| **F01 - Đăng nhập** | `POST /api/auth/dang-nhap` | Body: `{"email":"...","matKhau":"..."}`. Thành công trả về `token` và `nguoiDung` gồm `id`, `hoTen`, `vaiTro`; chỉ cho phép vào ứng dụng cư dân khi `vaiTro = CU_DAN`. | API có; Flutter chưa tích hợp. Backend chưa có API đăng ký. |
| **F02 - Hồ sơ và căn hộ** | `GET /api/me`<br>`GET /api/can-ho`<br>`GET /api/can-ho/{id}` | Lấy thông tin tài khoản; danh sách căn hộ được backend lọc theo quan hệ cư trú đang hiệu lực của cư dân; chi tiết căn hộ có danh sách cư dân hiện tại. | API có; Flutter chưa tích hợp. |
| **F03 - Danh sách hóa đơn** | `GET /api/hoa-don`<br>Tùy chọn: `?thang=YYYY-MM` | Backend chỉ trả hóa đơn thuộc căn hộ mà tài khoản cư dân đang cư trú. Response nằm trong `duLieu`, mỗi hóa đơn có tổng tiền, hạn nộp và trạng thái. | API có; Flutter chưa tích hợp. |
| **F04 - Chi tiết và biên lai** | `GET /api/hoa-don/{id}`<br>`GET /api/hoa-don/{id}/bien-lai` | Chi tiết hóa đơn gồm các dòng khoản phí, số lượng, đơn giá và thành tiền. API biên lai trả `404` nếu chưa phát hành; backend kiểm tra quyền truy cập hóa đơn của cư dân. | API có; Flutter chưa tích hợp. |
| **F05 - Gửi và theo dõi thanh toán** | `POST /api/thanh-toan`<br>`GET /api/thanh-toan` | Body gửi thanh toán: `hoaDonId`, `maGiaoDich`, `soTien`, `phuongThuc`, tùy chọn `ghiChu`. Backend kiểm tra cư dân sở hữu hóa đơn, số tiền khớp, chưa có giao dịch chờ duyệt; tạo giao dịch `CHO_DUYET` và chuyển hóa đơn sang `CHO_DUYET`. Danh sách giao dịch của cư dân chỉ gồm giao dịch do tài khoản đó gửi. | API có; Flutter chưa tích hợp. |
| **F06 - Thông báo** | Chưa có endpoint | Cần thiết kế API và nơi lưu thông báo trước khi tích hợp chức năng xem/đánh dấu đã đọc. | Chưa có trong backend/schema. |
| **F07 - Báo sự cố** | Chưa có endpoint | Cần bổ sung API và bảng lưu nội dung, căn hộ, trạng thái xử lý, thời điểm gửi và người tiếp nhận. | Chưa có trong backend/schema. |

### Đặc tả use case Flutter theo mẫu tài liệu tham khảo

#### F01 - Đăng nhập cư dân

- **Tác nhân:** Cư dân.
- **Tiền điều kiện:** Người dùng đã có tài khoản; thiết bị kết nối được backend.
- **Luồng chính:**
  1. Cư dân nhập email và mật khẩu.
  2. Ứng dụng gửi `POST /api/auth/dang-nhap` với `email`, `matKhau`.
  3. Backend xác thực thông tin và trả JWT cùng thông tin người dùng.
  4. Ứng dụng kiểm tra `vaiTro = CU_DAN`, lưu JWT an toàn và mở màn hình chính.
- **Luồng thay thế/ngoại lệ:** Thiếu hoặc sai dữ liệu đầu vào thì API báo lỗi hợp lệ; thông tin đăng nhập không đúng trả `401`. Nếu vai trò không phải `CU_DAN`, ứng dụng từ chối vào khu vực cư dân và không lưu phiên cư dân.
- **Hậu điều kiện:** Cư dân hợp lệ có phiên đăng nhập; JWT được gửi trong header `Authorization: Bearer <token>` ở các request cần xác thực.
- **API liên quan:** `POST /api/auth/dang-nhap`.

#### F02 - Xem hồ sơ và căn hộ đang cư trú

- **Tác nhân:** Cư dân.
- **Tiền điều kiện:** Cư dân đã đăng nhập và có JWT hợp lệ.
- **Luồng chính:**
  1. Ứng dụng gọi `GET /api/me` để hiển thị hồ sơ.
  2. Ứng dụng gọi `GET /api/can-ho` để lấy các căn hộ cư dân đang có quan hệ cư trú hiệu lực.
  3. Khi cư dân chọn một căn hộ, ứng dụng gọi `GET /api/can-ho/{id}` để xem chi tiết và danh sách cư dân hiện tại.
- **Luồng thay thế/ngoại lệ:** Danh sách rỗng nếu tài khoản không có quan hệ cư trú đang hiệu lực. Căn hộ không tồn tại trả `404`; cư dân truy cập căn hộ không thuộc quyền của mình trả `403`; JWT hết hạn hoặc không hợp lệ trả `401`.
- **Hậu điều kiện:** Hồ sơ và thông tin căn hộ được hiển thị theo dữ liệu backend; ứng dụng không tự suy diễn quyền cư trú.
- **API liên quan:** `GET /api/me`, `GET /api/can-ho`, `GET /api/can-ho/{id}`.

#### F03/F04 - Tra cứu hóa đơn, chi tiết và biên lai

- **Tác nhân:** Cư dân.
- **Tiền điều kiện:** Cư dân đã đăng nhập; hóa đơn cần xem thuộc căn hộ cư dân đang cư trú.
- **Luồng chính:**
  1. Cư dân mở danh sách hóa đơn; ứng dụng gọi `GET /api/hoa-don`, có thể lọc bằng `?thang=YYYY-MM`.
  2. Cư dân chọn hóa đơn; ứng dụng gọi `GET /api/hoa-don/{id}` để xem tổng tiền, hạn nộp, trạng thái và các dòng khoản phí.
  3. Nếu có biên lai, ứng dụng gọi `GET /api/hoa-don/{id}/bien-lai` và hiển thị số biên lai, số tiền, thời điểm phát hành.
- **Luồng thay thế/ngoại lệ:** Tháng lọc không hợp lệ trả `400`; hóa đơn không tồn tại trả `404`; hóa đơn không thuộc quyền cư dân trả `403`; biên lai chưa được phát hành trả `404`. JWT không hợp lệ trả `401`.
- **Hậu điều kiện:** Cư dân xem được dữ liệu hóa đơn/biên lai mà mình có quyền truy cập; thao tác tra cứu không làm thay đổi trạng thái nghiệp vụ.
- **API liên quan:** `GET /api/hoa-don`, `GET /api/hoa-don/{id}`, `GET /api/hoa-don/{id}/bien-lai`.

#### F05 - Gửi thông tin thanh toán

- **Tác nhân:** Cư dân.
- **Tiền điều kiện:** Cư dân đã đăng nhập; hóa đơn thuộc căn hộ cư dân đang cư trú và chưa được thanh toán.
- **Luồng chính:**
  1. Cư dân chọn hóa đơn và nhập mã giao dịch, số tiền, phương thức thanh toán; ghi chú là tùy chọn.
  2. Ứng dụng gửi `POST /api/thanh-toan` với `hoaDonId`, `maGiaoDich`, `soTien`, `phuongThuc` và tùy chọn `ghiChu`.
  3. Backend kiểm tra quyền sở hữu hóa đơn, số tiền, trạng thái hóa đơn và giao dịch đang chờ duyệt.
  4. Nếu hợp lệ, backend tạo giao dịch `CHO_DUYET`, chuyển hóa đơn sang `CHO_DUYET`; ứng dụng tải trạng thái mới bằng `GET /api/thanh-toan`.
- **Luồng thay thế/ngoại lệ:** Hóa đơn không tìm thấy hoặc không thuộc cư dân trả `404`; số tiền không khớp trả `400`; hóa đơn đã thanh toán, đã có giao dịch chờ duyệt hoặc mã giao dịch trùng trả `409`. Ứng dụng hiển thị lỗi backend và không tự đánh dấu đã thanh toán.
- **Hậu điều kiện:** Giao dịch được ghi nhận ở trạng thái chờ duyệt; biên lai chỉ được phát hành sau khi quản lý duyệt.
- **API liên quan:** `POST /api/thanh-toan`, `GET /api/thanh-toan`.

#### F06 - Nhận thông báo (dự kiến)

- **Tác nhân:** Cư dân.
- **Tiền điều kiện:** Cư dân đã đăng nhập; backend đã được bổ sung API và nơi lưu thông báo.
- **Luồng chính dự kiến:** Ứng dụng yêu cầu danh sách thông báo của cư dân, hiển thị nội dung và thời điểm gửi; khi cư dân mở một thông báo, ứng dụng gửi yêu cầu đánh dấu đã đọc.
- **Luồng thay thế/ngoại lệ:** Nếu chưa có API/lưu trữ thông báo, ứng dụng không thể tải hoặc đồng bộ trạng thái đã đọc và cần thông báo rõ chức năng chưa khả dụng.
- **Hậu điều kiện dự kiến:** Danh sách và trạng thái đã đọc được lưu, truy xuất theo đúng tài khoản cư dân.
- **API liên quan:** Chưa có; cần thiết kế endpoint và bảng dữ liệu trước khi triển khai.

#### F07 - Gửi báo sự cố (dự kiến)

- **Tác nhân:** Cư dân.
- **Tiền điều kiện:** Cư dân đã đăng nhập và có căn hộ đang cư trú; backend đã có API tiếp nhận sự cố.
- **Luồng chính dự kiến:** Cư dân chọn căn hộ, nhập nội dung và thông tin cần thiết; ứng dụng xác thực biểu mẫu rồi gửi báo cáo. Backend lưu người gửi, căn hộ, nội dung, thời điểm và trạng thái ban đầu để quản lý tiếp nhận.
- **Luồng thay thế/ngoại lệ:** Biểu mẫu thiếu hoặc không hợp lệ thì ứng dụng yêu cầu nhập lại; căn hộ không thuộc cư dân hoặc request không được xác thực thì backend từ chối. Khi chưa có endpoint, không hiển thị thông báo gửi thành công.
- **Hậu điều kiện dự kiến:** Báo cáo được lưu với mã và trạng thái để cư dân theo dõi; hiện chưa thể đạt hậu điều kiện này do backend chưa có API/schema tương ứng.
- **API liên quan:** Chưa có; cần bổ sung endpoint và bảng lưu báo sự cố.

### Quy tắc xử lý phía client

- Lưu JWT an toàn và đính kèm token cho request cần xác thực; khi nhận `401`, xóa phiên và yêu cầu đăng nhập lại. `403` thể hiện tài khoản không có quyền truy cập tài nguyên.
- Hiển thị trạng thái thanh toán theo dữ liệu backend: `CHO_DUYET`, `DA_DUYET`, `TU_CHOI` hoặc `THAT_BAI`. Chỉ backend mới xác nhận thanh toán và cập nhật hóa đơn.
- Khi thanh toán được quản lý duyệt, backend cập nhật hóa đơn thành `DA_THANH_TOAN` và tạo biên lai; ứng dụng cư dân tải biên lai bằng API tương ứng.

---

## 4. Use Case ứng dụng quản trị (Admin Android)

Sơ đồ thể hiện các chức năng quản trị và phân biệt API đã được ứng dụng gọi với API backend đã có nhưng UI/repository chưa tích hợp. Hiện tại Android Admin gọi thật API đăng nhập và danh sách căn hộ; dữ liệu khoản phí, chốt hóa đơn và biểu đồ báo cáo vẫn đang dùng dữ liệu giả lập trong repository.

```mermaid
flowchart LR
    QUAN_LY["Quản lý"]

    subgraph Admin["Ứng dụng quản trị - Android"]
        A01["A01: Đăng nhập quản lý\n[API đang gọi]"]
        A02["A02: Xem danh sách căn hộ\n[API đang gọi]"]
        A03["A03: Xem và chỉnh sửa căn hộ\n[API có, UI chưa tích hợp]"]
        A04["A04: Quản lý cư dân của căn hộ\n[API có, UI chưa tích hợp]"]
        A05["A05: Xem danh mục khoản phí\n[UI dùng mock]"]
        A06["A06: Xem trước và chốt hóa đơn\n[UI dùng mock]"]
        A07["A07: Duyệt hoặc từ chối thanh toán\n[API có, UI chưa tích hợp]"]
        A08["A08: Xem công nợ\n[API có, UI dùng mock]"]
        A09["A09: Xem biểu đồ doanh thu\n[API chưa có, UI dùng mock]"]
    end

    QUAN_LY --> A01
    QUAN_LY --> A02
    QUAN_LY --> A03
    QUAN_LY --> A04
    QUAN_LY --> A05
    QUAN_LY --> A06
    QUAN_LY --> A07
    QUAN_LY --> A08
    QUAN_LY --> A09
```

### Mô tả luồng và API Android Admin

| Use Case | API cần gọi | Dữ liệu / xử lý chính | Tình trạng hiện tại |
| :--- | :--- | :--- | :--- |
| **A01 - Đăng nhập** | `POST /api/auth/dang-nhap` | Gửi email, mật khẩu; chỉ chấp nhận tài khoản `QUAN_LY`. Lưu JWT để `ApiClient` gửi trong header Bearer. | Đã gọi thật trong `AuthRepository`. |
| **A02 - Danh sách căn hộ** | `GET /api/can-ho` | Lấy danh sách căn hộ để hiển thị RecyclerView và làm đầu vào màn hình chốt hóa đơn. | Đã gọi thật trong `ApartmentRepository`. |
| **A03 - Cập nhật căn hộ** | `GET /api/can-ho/{id}`<br>`PATCH /api/can-ho/{id}` | API chi tiết trả thông tin căn hộ và cư dân hiện tại. Body cập nhật có thể gồm `toaNhaId`, `maCanHo`, `dienTich`. | Backend có; ứng dụng chưa có thao tác này. |
| **A04 - Gán/kết thúc cư trú** | `POST /api/can-ho/{id}/cu-dan`<br>`DELETE /api/can-ho/{id}/cu-dan/{nguoiDungId}` | Gán body gồm `nguoiDungId`, `vaiTroCuDan`, `batDau`, tùy chọn `ketThuc`; xóa quan hệ hoạt động sẽ ghi ngày kết thúc cư trú. | Backend có; ứng dụng chưa có thao tác này. |
| **A05 - Danh mục khoản phí** | `GET /api/khoan-phi`<br>`POST /api/khoan-phi`<br>`PATCH /api/khoan-phi/{id}` | Danh sách và cấu hình phí gồm `toaNhaId`, `ten`, `cachTinh`, `donGia`. | API backend có; `BillingRepository.khoanPhi()` hiện trả dữ liệu mock. |
| **A06 - Chốt hóa đơn** | `POST /api/hoa-don/phat-hanh` | Gửi `{"thang":"YYYY-MM","hanNop":"YYYY-MM-DD"}` để phát hành cho toàn bộ căn hộ; có thể thêm `canHoId` để chỉ phát hành cho một căn hộ. Backend tạo hóa đơn và dòng chi tiết trong transaction; căn hộ đã có hóa đơn tháng đó sẽ không được tạo lại. | API backend có; `BillingRepository.chotHoaDon()` hiện chỉ giả lập trong bộ nhớ, chưa gọi API. |
| **A07 - Duyệt thanh toán** | `GET /api/thanh-toan?trangThai=CHO_DUYET`<br>`PATCH /api/thanh-toan/{id}/duyet`<br>`PATCH /api/thanh-toan/{id}/tu-choi` | Quản lý xem giao dịch chờ duyệt rồi chấp thuận hoặc từ chối. Khi duyệt, backend cập nhật hóa đơn và phát hành biên lai trong cùng transaction; khi từ chối, hóa đơn đang chờ được đưa về `CHUA_THANH_TOAN`. | Backend có; UI/repository chưa tích hợp. |
| **A08 - Công nợ** | `GET /api/cong-no` | Trả các hóa đơn chưa thanh toán, có trạng thái công nợ tính theo hạn nộp. | Backend có; `ReportRepository` hiện trả dữ liệu mock. |
| **A09 - Doanh thu** | Chưa có endpoint báo cáo | UI hiện vẽ biểu đồ 6 tháng từ mảng số liệu mẫu; cần xây dựng API báo cáo doanh thu trước khi thay dữ liệu giả lập. | Chưa có API; UI dùng mock. |

### Đặc tả use case Admin Android theo mẫu tài liệu tham khảo

#### A01 - Đăng nhập quản lý

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý có tài khoản hợp lệ; ứng dụng kết nối được backend.
- **Luồng chính:**
  1. Quản lý nhập email và mật khẩu.
  2. Ứng dụng gửi `POST /api/auth/dang-nhap`.
  3. Backend xác thực và trả JWT cùng thông tin người dùng.
  4. Ứng dụng kiểm tra `vaiTro = QUAN_LY`, lưu phiên và mở màn hình quản trị.
- **Luồng thay thế/ngoại lệ:** Thông tin không hợp lệ trả `401`; nếu tài khoản không có vai trò `QUAN_LY`, ứng dụng từ chối truy cập màn hình quản trị. Các request tiếp theo vẫn được backend kiểm tra quyền.
- **Hậu điều kiện:** Phiên quản trị được tạo và JWT sẵn sàng cho `ApiClient` gửi trong header Bearer.
- **API liên quan:** `POST /api/auth/dang-nhap`.

#### A02 - Xem danh sách căn hộ

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập và có JWT hợp lệ.
- **Luồng chính:** Ứng dụng gọi `GET /api/can-ho`, phân tích dữ liệu trong `duLieu` và hiển thị danh sách căn hộ trên RecyclerView.
- **Luồng thay thế/ngoại lệ:** JWT hết hạn hoặc không hợp lệ trả `401`; tài khoản không đủ quyền trả `403`; lỗi kết nối/API được hiển thị thay vì thay bằng dữ liệu giả.
- **Hậu điều kiện:** Danh sách trên màn hình phản ánh dữ liệu backend tại thời điểm truy vấn.
- **API liên quan:** `GET /api/can-ho`.

#### A03/A04 - Cập nhật căn hộ và quản lý cư trú

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập; căn hộ mục tiêu tồn tại.
- **Luồng chính:**
  1. Ứng dụng tải chi tiết bằng `GET /api/can-ho/{id}`.
  2. Khi cập nhật thông tin căn hộ, ứng dụng gửi `PATCH /api/can-ho/{id}` với các trường cần đổi như `toaNhaId`, `maCanHo`, `dienTich`.
  3. Khi gán cư dân, ứng dụng gửi `POST /api/can-ho/{id}/cu-dan` với `nguoiDungId`, `vaiTroCuDan`, `batDau` và tùy chọn `ketThuc`.
  4. Khi kết thúc quan hệ cư trú, ứng dụng gọi `DELETE /api/can-ho/{id}/cu-dan/{nguoiDungId}`; backend ghi ngày kết thúc thay vì xóa lịch sử.
- **Luồng thay thế/ngoại lệ:** Căn hộ không tồn tại trả `404`; mã căn hộ trùng trả `409`; tòa nhà không tồn tại hoặc người dùng không phải cư dân hợp lệ trả `400`; quan hệ cư trú đã tồn tại trả `409`; không có quan hệ đang hoạt động để kết thúc trả `404`.
- **Hậu điều kiện:** Thông tin căn hộ hoặc quan hệ cư trú được cập nhật; lịch sử cư trú được giữ lại khi kết thúc.
- **API liên quan:** `GET /api/can-ho/{id}`, `PATCH /api/can-ho/{id}`, `POST /api/can-ho/{id}/cu-dan`, `DELETE /api/can-ho/{id}/cu-dan/{nguoiDungId}`.

#### A05 - Quản lý danh mục khoản phí

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập và có quyền quản trị.
- **Luồng chính:** Quản lý xem danh sách bằng `GET /api/khoan-phi`; khi thêm khoản phí, gửi `POST /api/khoan-phi` với `toaNhaId`, `ten`, `cachTinh`, `donGia`; khi chỉnh sửa, gửi `PATCH /api/khoan-phi/{id}` với các trường cần cập nhật.
- **Luồng thay thế/ngoại lệ:** Dữ liệu không hợp lệ bị từ chối; tòa nhà không tồn tại trả `400`; khoản phí cần sửa không tồn tại trả `404`. Hiện UI vẫn dùng dữ liệu mock và chưa gọi các API này.
- **Hậu điều kiện:** Danh mục phí được lưu ở backend khi thao tác qua API; thay đổi chỉ áp dụng cho các lần lập hóa đơn sau, không sửa các dòng hóa đơn đã chốt.
- **API liên quan:** `GET /api/khoan-phi`, `POST /api/khoan-phi`, `PATCH /api/khoan-phi/{id}`.

#### A06 - Xem trước và chốt hóa đơn

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập; căn hộ và khoản phí của tòa nhà đã được cấu hình.
- **Luồng chính:**
  1. Quản lý chọn tháng và hạn nộp, xem dữ liệu căn hộ và khoản phí.
  2. Ứng dụng gửi `POST /api/hoa-don/phat-hanh` với `thang`, `hanNop`; có thể gửi thêm `canHoId` để chỉ phát hành cho một căn hộ.
  3. Backend tính số lượng theo cách tính khoản phí, tạo các dòng chi tiết, tính tổng tiền và lưu hóa đơn trong transaction.
  4. Backend trả số lượng và danh sách hóa đơn được tạo; ứng dụng hiển thị kết quả.
- **Luồng thay thế/ngoại lệ:** Căn hộ chỉ định không tồn tại trả `404`; chưa có khoản phí cho tòa nhà của căn hộ chỉ định trả `400`; hóa đơn tháng đó đã tồn tại thì không tạo trùng; lỗi khi xử lý làm transaction rollback. Hiện `BillingRepository.chotHoaDon()` chỉ giả lập trong bộ nhớ và chưa gọi endpoint.
- **Hậu điều kiện:** Hóa đơn mới cùng chi tiết và tổng tiền được lưu nhất quán; các hóa đơn đã tồn tại không bị tạo lặp.
- **API liên quan:** `POST /api/hoa-don/phat-hanh`; API đọc đối chiếu kết quả: `GET /api/hoa-don`, `GET /api/hoa-don/{id}`.

#### A07 - Duyệt hoặc từ chối thanh toán

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập; có giao dịch ở trạng thái `CHO_DUYET`.
- **Luồng chính:**
  1. Ứng dụng lấy danh sách giao dịch chờ duyệt bằng `GET /api/thanh-toan?trangThai=CHO_DUYET`.
  2. Quản lý chọn giao dịch và xác nhận duyệt hoặc từ chối.
  3. Ứng dụng gọi `PATCH /api/thanh-toan/{id}/duyet` hoặc `PATCH /api/thanh-toan/{id}/tu-choi`.
  4. Khi duyệt, backend đổi giao dịch thành `DA_DUYET`, hóa đơn thành `DA_THANH_TOAN` và tạo biên lai trong cùng transaction. Khi từ chối, backend đổi giao dịch thành `TU_CHOI` và đưa hóa đơn đang chờ về `CHUA_THANH_TOAN`.
- **Luồng thay thế/ngoại lệ:** Giao dịch không tồn tại trả `404`; giao dịch không còn ở trạng thái chờ duyệt trả `409`; request không xác thực hoặc không đủ quyền trả lỗi tương ứng. Nếu xử lý thất bại, transaction rollback để tránh lệch trạng thái.
- **Hậu điều kiện:** Giao dịch và hóa đơn có trạng thái nhất quán; biên lai chỉ được tạo khi duyệt thành công. Hiện UI/repository chưa tích hợp các API này.
- **API liên quan:** `GET /api/thanh-toan`, `PATCH /api/thanh-toan/{id}/duyet`, `PATCH /api/thanh-toan/{id}/tu-choi`; tra cứu biên lai bằng `GET /api/hoa-don/{id}/bien-lai`.

#### A08 - Xem công nợ

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập và có JWT hợp lệ.
- **Luồng chính:** Ứng dụng gọi `GET /api/cong-no`; backend trả các hóa đơn chưa thanh toán và tính trạng thái công nợ theo hạn nộp; ứng dụng hiển thị danh sách để quản lý theo dõi.
- **Luồng thay thế/ngoại lệ:** Request không xác thực hoặc không đủ quyền bị từ chối. API chỉ trả dữ liệu; không tự thay đổi trạng thái hóa đơn khi hạn nộp đã qua.
- **Hậu điều kiện:** Danh sách công nợ được hiển thị từ dữ liệu backend. Hiện `ReportRepository` vẫn dùng số liệu mock.
- **API liên quan:** `GET /api/cong-no`.

#### A09 - Xem biểu đồ doanh thu (dự kiến)

- **Tác nhân:** Quản lý.
- **Tiền điều kiện:** Quản lý đã đăng nhập; backend đã cung cấp API tổng hợp doanh thu theo khoảng thời gian.
- **Luồng chính dự kiến:** Ứng dụng yêu cầu dữ liệu doanh thu theo tháng, nhận tập dữ liệu đã tổng hợp và vẽ biểu đồ; các giá trị trên biểu đồ phải lấy từ response backend.
- **Luồng thay thế/ngoại lệ:** Khi API chưa có hoặc request thất bại, ứng dụng phải báo chưa tải được dữ liệu, không trình bày mảng số liệu mẫu như doanh thu thực.
- **Hậu điều kiện dự kiến:** Biểu đồ phản ánh dữ liệu giao dịch thực theo quy tắc báo cáo đã thống nhất.
- **API liên quan:** Chưa có endpoint; cần xác định cách tính doanh thu và bổ sung API trước khi thay dữ liệu mock.

Ứng dụng Android cấu hình base URL qua `BuildConfig.API_BASE_URL` (mặc định emulator dùng `http://10.0.2.2:3000`, có thể ghi đè bằng `-PapiBaseUrl=...`). `ApiClient` gửi JSON, tự gắn Bearer token và chuyển lỗi HTTP thành `ApiException`. Để tích hợp các thao tác cập nhật, gán/kết thúc cư trú và duyệt thanh toán, cần bổ sung hỗ trợ `PATCH` và `DELETE` trong `ApiClient`; phần UI hiện chạy request nền qua `Async`.

Để kiểm tra JSON trực tiếp trên trình duyệt, backend cung cấp `GET /api/demo` không yêu cầu JWT. Endpoint chỉ trả dữ liệu giả lập cố định (`chiLaDuLieuMau: true`), không đọc database và không thay đổi yêu cầu xác thực của các API nghiệp vụ.

---

## 5. Sơ đồ Thực thể - Quan hệ (ERD các bảng nghiệp vụ)

```mermaid
erDiagram
    toa_nha ||--o{ can_ho : quan_ly
    nguoi_dung ||--o{ cu_dan : gan_voi
    can_ho ||--o{ cu_dan : co_cu_dan
    toa_nha ||--o{ khoan_phi : ap_dung
    can_ho ||--o{ hoa_don_phi : phat_sinh
    hoa_don_phi ||--o{ chi_tiet_hoa_don : gom
    khoan_phi ||--o{ chi_tiet_hoa_don : duoc_tinh
    hoa_don_phi ||--o{ thanh_toan : nhan_thanh_toan
    nguoi_dung ||--o{ thanh_toan : gui_thanh_toan
    nguoi_dung ||--o{ thanh_toan : duyet_thanh_toan
    thanh_toan ||--o| bien_lai : phat_hanh
    hoa_don_phi ||--o{ bien_lai : ghi_nhan
```

Các bảng nghiệp vụ chính:

- **Tổ chức và cư trú:** `toa_nha`, `can_ho`, `nguoi_dung`, `cu_dan`.
- **Khoản phí và hóa đơn:** `khoan_phi`, `hoa_don_phi`, `chi_tiet_hoa_don`.
- **Thanh toán:** `thanh_toan`, `bien_lai`.
- **Theo dõi phiên bản CSDL:** `schema_migrations`.

---

## 6. Tóm tắt giải pháp kỹ thuật chính

### Quản lý hóa đơn và chi tiết khoản phí

- Hóa đơn được liên kết với căn hộ qua `hoa_don_phi.can_ho_id`; các khoản được tính được lưu thành từng dòng trong `chi_tiet_hoa_don`.
- Chi tiết hóa đơn lưu lại `ten_khoan`, `so_luong`, `don_gia` và `thanh_tien`, giúp thể hiện các khoản đã chốt trên hóa đơn kể cả khi danh mục khoản phí được cập nhật sau đó.
- Trạng thái hóa đơn hiện được giới hạn ở `CHUA_THANH_TOAN`, `CHO_DUYET`, `DA_THANH_TOAN` và `QUA_HAN`.

### Gửi và xét duyệt thanh toán

- Cư dân gửi giao dịch thanh toán gắn với hóa đơn và tài khoản người dùng. Bản ghi lưu mã giao dịch duy nhất, số tiền, phương thức, trạng thái và ghi chú.
- Quản lý được ghi nhận tại `thanh_toan.duyet_boi`; trạng thái giao dịch phân biệt `CHO_DUYET`, `DA_DUYET`, `TU_CHOI` và `THAT_BAI`.
- Khi thanh toán được chấp thuận, hệ thống có thể phát hành biên lai liên kết với giao dịch và hóa đơn. Ràng buộc duy nhất trên `bien_lai.thanh_toan_id` và `bien_lai.so_bien_lai` ngăn một giao dịch có nhiều biên lai hoặc trùng số biên lai.

### Phân quyền và dữ liệu cư dân

- Vai trò tài khoản được giới hạn thành `QUAN_LY` hoặc `CU_DAN` tại `nguoi_dung.vai_tro`.
- Quan hệ cư dân - căn hộ có thời gian bắt đầu, kết thúc và vai trò `CHU_SO_HUU` hoặc `NGUOI_THUE`, hỗ trợ lưu lịch sử cư trú thay vì chỉ gắn một tài khoản cố định với căn hộ.
- Mật khẩu được lưu dưới dạng `mat_khau_hash`; API xác thực không nên trả giá trị này về ứng dụng.

### Ghi chú triển khai

- Khi chốt hóa đơn, cần lưu chi tiết từng khoản phí và cập nhật tổng tiền nhất quán để số tiền trên hóa đơn khớp với các dòng chi tiết.
- Khi duyệt thanh toán, cần cập nhật trạng thái thanh toán, trạng thái hóa đơn và tạo biên lai theo cùng một quy trình nhất quán để tránh dữ liệu lệch nhau.
- Schema hiện chưa có bảng thông báo hoặc báo sự cố; cần bổ sung mô hình dữ liệu/API tương ứng nếu các chức năng này cần lưu và theo dõi thông tin trên hệ thống.
- Schema hiện chưa khai báo ràng buộc duy nhất cho mã căn hộ trong từng tòa nhà hoặc cho cặp hóa đơn - tháng; cần xác nhận quy tắc nghiệp vụ trước khi bổ sung các ràng buộc này.
