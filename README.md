# Trusmebro AOMS Admin (Android, Java)

App cho ban quản lý (`vaiTro = QUAN_LY`) của đề 13 – Hệ thống quản lý vận hành chung cư.
Dùng chung backend ở nhánh `backend`. Mã nhóm **Trusmebro** có trong tên app, package `vn.trusmebro.aoms.admin`
và TAG log `TRUSMEBRO_AOMS`.

## Chức năng

| Màn hình | API backend |
|---|---|
| Đăng nhập (chỉ `QUAN_LY`, tự đăng xuất khi token hết hạn / 401) | `POST /api/auth/dang-nhap` |
| Căn hộ: danh sách (RecyclerView), bấm vào xem chi tiết | `GET /api/can-ho` |
| Chi tiết căn hộ: cư dân đang ở, thêm cư dân (tạo tài khoản mới hoặc dùng ID có sẵn), hủy gắn có hộp thoại xác nhận | `GET /api/can-ho/:id`, `POST /api/nguoi-dung`, `POST /api/can-ho/:id/cu-dan`, `DELETE /api/can-ho/:id/cu-dan/:nguoiDungId` |
| Khoản phí: danh sách, thêm/sửa bằng form có kiểm tra hợp lệ | `GET/POST /api/khoan-phi`, `PATCH /api/khoan-phi/:id` |
| Chốt hóa đơn: chọn tháng, hạn nộp, xem trước tiền từng căn, phát hành | `GET /api/hoa-don?thang=`, `POST /api/hoa-don/phat-hanh` |
| Thu phí – Chờ duyệt: duyệt / từ chối thanh toán của cư dân (có xác nhận) | `GET /api/thanh-toan?trangThai=CHO_DUYET`, `PATCH /api/thanh-toan/:id/duyet`, `/tu-choi` |
| Thu phí – Công nợ: căn hộ còn nợ, đánh dấu căn nợ trên 2 tháng và quá hạn | `GET /api/cong-no` |
| Báo cáo: biểu đồ doanh thu, tỉ lệ thu | **Dữ liệu mẫu** trong `ReportRepository` (backend chưa có `/api/bao-cao/*`) |

Gọi API bằng **Retrofit 2 + Gson** theo Phụ lục 2 của đề (`data/ApiService`, `data/ApiClient`): interceptor tự gắn JWT,
timeout 90 giây cho Render gói Free, log HTTP mức BASIC chỉ ở bản debug và che header `Authorization`.

Màn chốt hóa đơn tính tiền xem trước giống hệt backend (`billing/TinhPhi`): chỉ áp khoản phí của tòa nhà chứa căn hộ,
`THEO_M2` nhân diện tích, các cách tính khác số lượng = 1, mỗi dòng làm tròn 2 chữ số.

## Đối chiếu yêu cầu C.1 (App Admin)

| # | Yêu cầu | Trạng thái |
|---|---|---|
| 1 | Đăng nhập, lưu token, tự đăng xuất khi hết hạn | Có (JWT mã hóa bằng Android Keystore; 401 → về màn đăng nhập) |
| 2 | Phân quyền ≥ 2 vai trò thấy chức năng khác nhau | **Chưa**: backend mới có `QUAN_LY` / `CU_DAN`; cần thêm vai trò tổ kỹ thuật ở backend |
| 3 | ≥ 2 danh sách RecyclerView | Có (căn hộ, cư dân, khoản phí, hóa đơn, thanh toán, công nợ) |
| 4 | Fragment / nhiều Activity | Có |
| 5 | Form kiểm tra hợp lệ, báo lỗi đúng chỗ | Có (khoản phí, thêm cư dân; logic trong `billing/KiemTra`) |
| 6 | Xác nhận trước khi xóa, Snackbar phản hồi | Có (hủy gắn cư dân, duyệt/từ chối thanh toán, chốt hóa đơn) |
| 7 | Màn báo cáo có biểu đồ | Có (MPAndroidChart), nhưng đang dùng dữ liệu mẫu |
| 8 | Đang tải / thành công / lỗi mạng | Có |
| 9 | Xoay màn hình không mất dữ liệu form | Có |
| 10 | Tên app và TAG log chứa mã nhóm | Có |

## Giao diện

- Material 3, bảng màu riêng cho chế độ sáng và tối (`values/colors.xml`, `values-night/colors.xml`).
- Điện thoại: thanh điều hướng dưới 5 mục. Tablet / màn ngang (≥ 600dp): navigation rail bên trái (`layout-w600dp`).
- Danh sách tự chia cột theo bề ngang (khoảng 360dp một cột).

## Chạy

- Android Studio (JDK 17+), mở thư mục này.
- Backend chạy ở cổng 3000. Mặc định app gọi `http://10.0.2.2:3000` (Android Emulator).
- Máy thật hoặc backend đã deploy:

```bash
./gradlew installDebug -PapiBaseUrl=https://trusmebro-aoms-backend.onrender.com
```

Bản debug cho phép `http`; bản release chỉ cho `https`.

## Kiểm thử

```bash
./gradlew testDebugUnitTest
```

- `TinhPhiTest`: cách tính tiền khớp backend.
- `KiemTraTest`: kiểm tra hợp lệ đơn giá, email, số điện thoại, mật khẩu, ngày kết thúc.
- `CongNoTest`: gộp công nợ theo căn hộ, ngưỡng nợ trên 2 tháng.

## Cấu trúc

```text
app/src/main/java/vn/trusmebro/aoms/admin/
├── billing/   # TinhPhi (tính tiền), KiemTra (validate form), CongNo (gộp công nợ) – logic thuần, có unit test
├── data/      # ApiService + ApiClient (Retrofit), Session (JWT), các repository
├── model/     # CanHo, KhoanPhi, HoaDon, ThanhToan, NguoiDung (Gson)
└── ui/        # Login, Main (điều hướng), 5 fragment, form khoản phí, chi tiết căn hộ, form cư dân
```
