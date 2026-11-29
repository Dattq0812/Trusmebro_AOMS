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

Các bước dưới đây mô tả chức năng theo góc nhìn của người sử dụng. Tên API được để riêng ở cuối mỗi mục để tiện tra cứu kỹ thuật.

#### F01 - Đăng nhập cư dân

- **Người thực hiện:** Cư dân.
- **Điều kiện bắt đầu:** Cư dân đã có tài khoản và có thể kết nối Internet.
- **Các bước thực hiện:**
  1. Cư dân nhập email và mật khẩu.
  2. Ứng dụng kiểm tra thông tin đăng nhập với hệ thống.
  3. Nếu thông tin đúng và đây là tài khoản cư dân, ứng dụng mở màn hình chính.
- **Trường hợp có thể xảy ra:** Nếu nhập thiếu thông tin hoặc email/mật khẩu không đúng, ứng dụng báo để cư dân kiểm tra lại. Nếu tài khoản không phải tài khoản cư dân, ứng dụng không cho vào khu vực dành cho cư dân.
- **Kết quả:** Cư dân đăng nhập thành công và có thể sử dụng các chức năng phù hợp với tài khoản của mình.
- **API tham khảo:** `POST /api/auth/dang-nhap`.

#### F02 - Xem hồ sơ và căn hộ đang cư trú

- **Người thực hiện:** Cư dân.
- **Điều kiện bắt đầu:** Cư dân đã đăng nhập.
- **Các bước thực hiện:**
  1. Cư dân mở trang hồ sơ để xem thông tin tài khoản.
  2. Ứng dụng hiển thị các căn hộ mà cư dân đang sinh sống.
  3. Cư dân chọn một căn hộ để xem thông tin căn hộ và những người đang cùng cư trú.
- **Trường hợp có thể xảy ra:** Nếu cư dân chưa được ghi nhận đang ở căn hộ nào, danh sách sẽ để trống. Nếu căn hộ không tồn tại hoặc cư dân không có quyền xem căn hộ đó, ứng dụng báo không thể mở thông tin.
- **Kết quả:** Cư dân xem được hồ sơ và thông tin những căn hộ mình đang cư trú.
- **API tham khảo:** `GET /api/me`, `GET /api/can-ho`, `GET /api/can-ho/{id}`.

#### F03/F04 - Tra cứu hóa đơn, chi tiết và biên lai

- **Người thực hiện:** Cư dân.
- **Điều kiện bắt đầu:** Cư dân đã đăng nhập và hóa đơn thuộc căn hộ mình đang cư trú.
- **Các bước thực hiện:**
  1. Cư dân mở danh sách hóa đơn, có thể chọn xem theo tháng.
  2. Cư dân chọn một hóa đơn để xem tổng tiền, hạn nộp và các khoản phí cấu thành.
  3. Nếu hóa đơn đã được thanh toán và có biên lai, cư dân mở biên lai để xem số tiền và ngày phát hành.
- **Trường hợp có thể xảy ra:** Nếu không tìm thấy hóa đơn hoặc cư dân không có quyền xem hóa đơn đó, ứng dụng báo không thể mở. Nếu hóa đơn chưa được duyệt thanh toán thì biên lai chưa có.
- **Kết quả:** Cư dân xem được thông tin hóa đơn và biên lai đã phát hành; việc xem không làm thay đổi dữ liệu.
- **API tham khảo:** `GET /api/hoa-don`, `GET /api/hoa-don/{id}`, `GET /api/hoa-don/{id}/bien-lai`.

#### F05 - Gửi thông tin thanh toán

- **Người thực hiện:** Cư dân.
- **Điều kiện bắt đầu:** Cư dân đã đăng nhập, có hóa đơn của căn hộ mình và hóa đơn chưa được thanh toán.
- **Các bước thực hiện:**
  1. Cư dân chọn hóa đơn, nhập mã giao dịch, số tiền và phương thức thanh toán; có thể ghi thêm chú thích.
  2. Ứng dụng gửi thông tin để hệ thống kiểm tra hóa đơn và khoản tiền.
  3. Nếu thông tin hợp lệ, hệ thống ghi nhận yêu cầu thanh toán ở trạng thái chờ quản lý xác nhận.
  4. Cư dân có thể xem lại yêu cầu và theo dõi kết quả sau đó.
- **Trường hợp có thể xảy ra:** Hệ thống từ chối nếu hóa đơn không thuộc cư dân, số tiền không khớp, hóa đơn đã thanh toán, đang có yêu cầu khác chờ xác nhận hoặc mã giao dịch đã được dùng. Ứng dụng báo lý do và không tự hiển thị hóa đơn là đã thanh toán.
- **Kết quả:** Yêu cầu thanh toán được ghi nhận để quản lý xem xét. Biên lai chỉ có sau khi quản lý xác nhận thanh toán.
- **API tham khảo:** `POST /api/thanh-toan`, `GET /api/thanh-toan`.

#### F06 - Nhận thông báo (dự kiến)

- **Người thực hiện:** Cư dân.
- **Điều kiện bắt đầu:** Cư dân đã đăng nhập; chức năng thông báo cần được xây dựng ở phía hệ thống trước.
- **Các bước dự kiến:** Cư dân mở mục thông báo để xem tin mới. Khi mở một tin, ứng dụng ghi nhận tin đó đã được xem.
- **Trường hợp có thể xảy ra:** Hiện hệ thống chưa lưu thông báo nên chức năng này chưa hoạt động.
- **Kết quả dự kiến:** Cư dân xem được các thông báo dành cho mình và biết tin nào đã đọc.
- **API tham khảo:** Chưa có; cần bổ sung chức năng lưu và gửi thông báo.

#### F07 - Gửi báo sự cố (dự kiến)

- **Người thực hiện:** Cư dân.
- **Điều kiện bắt đầu:** Cư dân đã đăng nhập và đang cư trú tại căn hộ cần báo sự cố.
- **Các bước dự kiến:** Cư dân chọn căn hộ, mô tả sự cố và gửi thông tin. Sau khi hệ thống được bổ sung chức năng tiếp nhận, quản lý có thể xem và xử lý báo cáo.
- **Trường hợp có thể xảy ra:** Nếu cư dân bỏ trống nội dung hoặc chọn căn hộ không thuộc mình, ứng dụng yêu cầu sửa lại. Hiện chức năng chưa thể gửi báo cáo vì hệ thống chưa hỗ trợ lưu thông tin sự cố.
- **Kết quả dự kiến:** Báo cáo được lưu để cư dân và quản lý theo dõi; hiện chưa có kết quả lưu trên hệ thống.
- **API tham khảo:** Chưa có; cần bổ sung chức năng tiếp nhận và theo dõi báo cáo.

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

Các bước dưới đây mô tả chức năng theo góc nhìn của người sử dụng. Tên API được để riêng ở cuối mỗi mục để tiện tra cứu kỹ thuật.

#### A01 - Đăng nhập quản lý

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã có tài khoản và ứng dụng kết nối được với hệ thống.
- **Các bước thực hiện:**
  1. Quản lý nhập email và mật khẩu.
  2. Ứng dụng kiểm tra thông tin với hệ thống.
  3. Nếu thông tin đúng và tài khoản có quyền quản lý, ứng dụng mở màn hình quản trị.
- **Trường hợp có thể xảy ra:** Nếu email hoặc mật khẩu không đúng, ứng dụng báo để quản lý thử lại. Tài khoản cư dân không được vào màn hình quản trị.
- **Kết quả:** Quản lý đăng nhập và sử dụng được các chức năng dành cho quản lý.
- **API tham khảo:** `POST /api/auth/dang-nhap`.

#### A02 - Xem danh sách căn hộ

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập.
- **Các bước thực hiện:** Quản lý mở mục căn hộ. Ứng dụng tải danh sách mới nhất và hiển thị để quản lý tra cứu.
- **Trường hợp có thể xảy ra:** Nếu phiên đăng nhập hết hạn hoặc không có quyền, ứng dụng yêu cầu đăng nhập lại hoặc báo không đủ quyền. Nếu mất kết nối, ứng dụng báo chưa tải được danh sách thay vì hiển thị dữ liệu không có thật.
- **Kết quả:** Quản lý xem được danh sách căn hộ hiện có trong hệ thống.
- **API tham khảo:** `GET /api/can-ho`.

#### A03/A04 - Cập nhật căn hộ và quản lý cư trú

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập; căn hộ cần chỉnh sửa đã có trong hệ thống.
- **Các bước thực hiện:**
  1. Quản lý mở căn hộ để xem thông tin hiện tại.
  2. Quản lý có thể sửa mã căn hộ, diện tích hoặc tòa nhà.
  3. Quản lý có thể thêm cư dân vào căn hộ, ghi nhận vai trò và ngày bắt đầu cư trú.
  4. Khi cư dân chuyển đi, quản lý kết thúc thời gian cư trú của người đó; lịch sử cũ vẫn được giữ lại.
- **Trường hợp có thể xảy ra:** Hệ thống báo nếu không tìm thấy căn hộ, mã căn hộ đã được dùng, tòa nhà không tồn tại, người được chọn không phải cư dân hoặc quan hệ cư trú đã có sẵn.
- **Kết quả:** Thông tin căn hộ được cập nhật; việc thêm hoặc kết thúc cư trú được ghi nhận mà không làm mất lịch sử.
- **API tham khảo:** `GET /api/can-ho/{id}`, `PATCH /api/can-ho/{id}`, `POST /api/can-ho/{id}/cu-dan`, `DELETE /api/can-ho/{id}/cu-dan/{nguoiDungId}`.

#### A05 - Quản lý danh mục khoản phí

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập và tòa nhà cần cấu hình đã có trong hệ thống.
- **Các bước thực hiện:** Quản lý xem các khoản phí, thêm khoản phí mới hoặc chỉnh sửa tên, cách tính và đơn giá để áp dụng cho tòa nhà.
- **Trường hợp có thể xảy ra:** Hệ thống báo nếu thông tin phí chưa hợp lệ, tòa nhà không tồn tại hoặc khoản phí cần sửa không tìm thấy. Hiện ứng dụng vẫn hiển thị dữ liệu mẫu và chưa lưu thay đổi lên hệ thống.
- **Kết quả:** Khi chức năng được kết nối đầy đủ, danh mục phí được cập nhật để dùng cho các hóa đơn tạo sau đó; hóa đơn đã chốt không bị thay đổi.
- **API tham khảo:** `GET /api/khoan-phi`, `POST /api/khoan-phi`, `PATCH /api/khoan-phi/{id}`.

#### A06 - Xem trước và chốt hóa đơn

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập; căn hộ và các khoản phí cần thu đã được khai báo.
- **Các bước thực hiện:**
  1. Quản lý chọn tháng cần thu và hạn cuối để thanh toán.
  2. Hệ thống tính tiền cho từng căn hộ theo diện tích hoặc mức phí cố định đã cài đặt.
  3. Quản lý xem lại kết quả rồi xác nhận chốt hóa đơn.
  4. Hệ thống lưu hóa đơn cùng từng khoản phí và tổng tiền để cư dân tra cứu.
- **Trường hợp có thể xảy ra:** Nếu căn hộ không tồn tại hoặc chưa có khoản phí, hệ thống báo để quản lý bổ sung thông tin. Hóa đơn đã tạo cho căn hộ trong tháng đó sẽ không bị tạo thêm lần nữa. Hiện ứng dụng đang minh họa thao tác bằng dữ liệu mẫu, chưa lưu hóa đơn thật.
- **Kết quả:** Các hóa đơn hợp lệ được tạo để cư dân xem và thanh toán; hóa đơn cũ không bị ghi trùng.
- **API tham khảo:** `POST /api/hoa-don/phat-hanh`; xem kết quả bằng `GET /api/hoa-don`, `GET /api/hoa-don/{id}`.

#### A07 - Duyệt hoặc từ chối thanh toán

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập và có yêu cầu thanh toán đang chờ xem xét.
- **Các bước thực hiện:**
  1. Quản lý mở danh sách các yêu cầu thanh toán đang chờ.
  2. Quản lý kiểm tra thông tin và chọn xác nhận hoặc từ chối.
  3. Nếu xác nhận, hóa đơn được ghi nhận đã thanh toán và hệ thống tạo biên lai.
  4. Nếu từ chối, cư dân được phép gửi lại yêu cầu thanh toán sau khi kiểm tra thông tin.
- **Trường hợp có thể xảy ra:** Nếu yêu cầu không còn tồn tại hoặc đã được xử lý trước đó, hệ thống báo để quản lý tải lại danh sách. Nếu có lỗi khi cập nhật, hệ thống giữ nguyên dữ liệu cũ để tránh hóa đơn và khoản thanh toán hiển thị khác nhau. Hiện giao diện chưa kết nối chức năng này.
- **Kết quả:** Yêu cầu được xác nhận hoặc từ chối; biên lai chỉ được tạo khi quản lý xác nhận thanh toán.
- **API tham khảo:** `GET /api/thanh-toan`, `PATCH /api/thanh-toan/{id}/duyet`, `PATCH /api/thanh-toan/{id}/tu-choi`; tra cứu biên lai bằng `GET /api/hoa-don/{id}/bien-lai`.

#### A08 - Xem công nợ

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập.
- **Các bước thực hiện:** Quản lý mở mục công nợ để xem những hóa đơn chưa thanh toán và nhận biết hóa đơn nào đã quá hạn.
- **Trường hợp có thể xảy ra:** Nếu không tải được dữ liệu, ứng dụng báo lỗi thay vì hiển thị số liệu mẫu như số liệu thực. Hiện màn hình vẫn đang dùng dữ liệu mẫu.
- **Kết quả:** Quản lý theo dõi được các khoản cần thu; việc xem danh sách không tự thay đổi hóa đơn.
- **API tham khảo:** `GET /api/cong-no`.

#### A09 - Xem biểu đồ doanh thu (dự kiến)

- **Người thực hiện:** Quản lý.
- **Điều kiện bắt đầu:** Quản lý đã đăng nhập; hệ thống cần được bổ sung chức năng tổng hợp doanh thu.
- **Các bước dự kiến:** Quản lý mở mục báo cáo để xem doanh thu theo tháng trên biểu đồ.
- **Trường hợp có thể xảy ra:** Hiện chưa có dữ liệu doanh thu thật để hiển thị. Ứng dụng đang dùng số liệu minh họa, không nên xem đó là doanh thu thực tế.
- **Kết quả dự kiến:** Khi hoàn thiện, biểu đồ giúp quản lý theo dõi doanh thu theo thời gian dựa trên các khoản thanh toán đã xác nhận.
- **API tham khảo:** Chưa có; cần bổ sung chức năng tổng hợp doanh thu.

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
