# HỒ SƠ MỐC TUẦN 9: CHỐT PHÂN TÍCH HỆ THỐNG

**Học phần:** INT4211 - Phát triển ứng dụng di động và phân tán<br>
**Đề tài:** Hệ thống quản lý chung cư<br>
**Nhóm thực hiện:** Nhóm AOMS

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

## 3. Sơ đồ Thực thể - Quan hệ (ERD các bảng nghiệp vụ)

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

## 4. Tóm tắt giải pháp kỹ thuật chính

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
