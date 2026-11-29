# AOMS Admin (Android, Java)

App cho ban quản lý (`vaiTro = QUAN_LY`), dùng chung backend ở nhánh `backend`.

| Màn hình | Dữ liệu |
|---|---|
| Đăng nhập | API thật `POST /api/auth/dang-nhap` (chỉ cho tài khoản `QUAN_LY`) |
| Căn hộ (RecyclerView, kéo để tải lại) | API thật `GET /api/can-ho` |
| Chốt hóa đơn (chọn tháng, hạn nộp, xem trước tiền từng căn, chốt) | API thật: `GET /api/khoan-phi`, `GET /api/hoa-don?thang=`, `POST /api/hoa-don/phat-hanh` |
| Báo cáo (biểu đồ cột doanh thu 6 tháng, biểu đồ tròn công nợ) | **Mock** trong `ReportRepository` |

Màn chốt hóa đơn tính tiền xem trước giống hệt backend (`TinhPhi`): chỉ áp khoản phí của tòa nhà chứa căn hộ,
`THEO_M2` nhân diện tích, các cách tính khác số lượng = 1, mỗi dòng làm tròn 2 chữ số. Căn đã có hóa đơn tháng đó
hoặc thuộc tòa chưa có khoản phí sẽ được backend bỏ qua, và app hiển thị đúng như vậy.

Khi backend có Phase 6 (`/api/bao-cao/*`), thay thân hàm trong `ReportRepository` bằng lời gọi `ApiClient`.

## Giao diện

- Material 3, bảng màu riêng cho chế độ sáng và tối (`values/colors.xml`, `values-night/colors.xml`).
- Điện thoại: thanh điều hướng dưới. Tablet / màn ngang (≥ 600dp): navigation rail bên trái (`layout-w600dp`).
- Danh sách căn hộ và hóa đơn tự chia cột theo bề ngang (khoảng 360dp một cột).
- Màn chốt hóa đơn: ô tổng quan (sẽ phát hành / đã phát hành / bỏ qua), biểu phí dạng chip, nhãn trạng thái màu cho từng căn.

## Chạy

- Android Studio (JDK 17+), mở thư mục này.
- Backend chạy ở cổng 3000. Mặc định app gọi `http://10.0.2.2:3000` (Android Emulator).
- Máy thật cùng mạng LAN:

```bash
./gradlew installDebug -PapiBaseUrl=http://<IP_MAY_CHAY_BACKEND>:3000
```

Bản debug cho phép `http`; bản release chỉ cho `https`.

## Kiểm thử

```bash
./gradlew testDebugUnitTest
```

`TinhPhiTest` kiểm tra cách tính tiền khớp backend: theo m², số lượng 1 cho cách tính khác, làm tròn 2 chữ số,
chỉ áp khoản phí cùng tòa nhà.

## Cấu trúc

```text
app/src/main/java/vn/aoms/admin/
├── billing/TinhPhi.java        # tính tiền hóa đơn (BigDecimal)
├── data/                       # ApiClient, Session (JWT mã hóa bằng Android Keystore), repositories
├── model/                      # CanHo, KhoanPhi
└── ui/                         # Login, Main (bottom nav), 3 fragment + adapter
```
