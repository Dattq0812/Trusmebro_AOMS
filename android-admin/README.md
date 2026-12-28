# Trusmebro AOMS Admin (Android, Java)

App vận hành của đề 13 – Hệ thống quản lý vận hành chung cư, cho **ban quản lý** (`QUAN_LY`) và **tổ kỹ thuật** (`KY_THUAT`).
Dùng chung backend ở nhánh `backend`. Mã nhóm **Trusmebro** có trong tên app, package `vn.trusmebro.aoms.admin`
và TAG log `TRUSMEBRO_AOMS`.

## Phân quyền

| Vai trò | Thấy gì |
|---|---|
| `QUAN_LY` | Toàn bộ app: thanh điều hướng dưới Trang chủ · Căn hộ · Hóa đơn · Sự cố · Tôi |
| `KY_THUAT` | Chỉ màn "Sự cố được giao": các sự cố được phân công cho mình, bắt đầu xử lý và báo hoàn tất |
| `CU_DAN` | Bị từ chối ở màn đăng nhập (dùng app cư dân Flutter) |

Backend vẫn kiểm tra quyền ở mọi API; app chỉ ẩn những gì vai trò đó không dùng được.

## Chức năng

| Màn hình | API backend |
|---|---|
| Đăng nhập (tự đăng xuất khi token hết hạn / 401) | `POST /api/auth/dang-nhap` |
| Trang chủ: lời chào, thẻ tổng quan (thanh toán chờ duyệt, sự cố mới, tổng công nợ), hai thanh tiến độ **lấp đầy** và **đã thu tháng này**, lưới 8 chức năng, danh sách việc cần xử lý | `GET /api/thanh-toan`, `/api/su-co?trangThai=MOI`, `/api/cong-no`, `/api/can-ho`, `/api/hoa-don?thang=`, `/api/thang-may/dang-ky`, `/api/dang-ky-dich-vu` |
| Tôi: thông tin người đăng nhập, tạo tài khoản kỹ thuật, đăng xuất có xác nhận | `POST /api/nguoi-dung` |
| Căn hộ: danh sách kèm nhãn **Có người ở** / **Trống**, chủ hộ và người thuê đang ở; ô tìm theo mã căn, tòa nhà, tên / email / SĐT cư dân (không cần gõ dấu); chip lọc theo tòa nhà và **Căn trống** (chưa có ai ở, dùng chung được với chip tòa nhà); bấm vào xem chi tiết | `GET /api/can-ho` (trả kèm `cuDan` đang ở) |
| Căn hộ – tab **Người ở**: xem theo từng người (đang ở căn nào, nợ mấy tháng, bao nhiêu tiền), tìm và lọc người đang nợ; bấm vào xem các hóa đơn chưa đóng, lịch sử đóng tiền và nút **Gọi** / **Nhắn tin**. Nợ tính theo căn đang ở, bỏ qua các tháng trước khi người đó dọn vào | `GET /api/can-ho`, `/api/cong-no`, `/api/thanh-toan`, `/api/hoa-don` |
| Căn hộ – tab **Tòa nhà**: danh sách tòa (số căn, số tầng), thêm / sửa tên và địa chỉ; nút **Thêm căn hộ** ở tab Căn hộ | `GET/POST /api/toa-nha`, `PATCH /api/toa-nha/:id`, `POST /api/can-ho` |
| Chi tiết căn hộ – tab Cư dân: thêm cư dân (tài khoản mới hoặc ID có sẵn), hủy gắn có xác nhận; nút **Gọi** / **Nhắn tin** mở sẵn số của cư dân trong app điện thoại (`ACTION_DIAL`, `ACTION_SENDTO`, không cần xin quyền); nút sửa mã căn, tầng, diện tích, tòa nhà | `GET/PATCH /api/can-ho/:id`, `POST /api/nguoi-dung`, `POST/DELETE /api/can-ho/:id/cu-dan` |
| Chi tiết căn hộ – tab Hóa đơn: các hóa đơn của căn; bấm vào xem từng khoản phí và biên lai (khi đã thanh toán); nút **Chia sẻ** gửi tóm tắt hóa đơn qua Zalo, Gmail… (`ACTION_SEND`) | `GET /api/hoa-don`, `GET /api/hoa-don/:id`, `GET /api/hoa-don/:id/bien-lai` |
| Căn hộ – tab **Hợp đồng**: mọi hợp đồng thuê, lọc theo trạng thái và **sắp hết hạn** (đã ký, còn từ 0 đến 30 ngày, hết hạn sớm nhất lên đầu). Trang chủ nhắc trong danh sách việc cần xử lý | `GET /api/hop-dong` |
| Chi tiết căn hộ – tab Hợp đồng: tạo bản nháp giữa chủ sở hữu và người thuê, đính kèm PDF (tối đa 10 MB), theo dõi hai bên xác nhận trong app cư dân, ký, chấm dứt. Cần backend từ Phase 10 | `GET/POST /api/hop-dong`, `GET /api/hop-dong/:id`, `PUT .../tai-lieu`, `POST .../ky`, `.../cham-dut` |
| Hóa đơn: chọn tháng (6 tháng gần nhất, dạng 12/2026), hạn nộp, xem trước tiền từng căn (bấm một khoản trong Biểu phí để chỉ xem các căn của tòa đó), gửi yêu cầu thu phí (tạo hóa đơn cho các căn cần thu) | `GET /api/hoa-don?thang=`, `POST /api/hoa-don/phat-hanh` |
| Chi tiết hóa đơn: khi chưa thanh toán và chưa quá hạn, **thêm khoản phát sinh** cho riêng căn đó (tên, số lượng, đơn giá) hoặc xóa khoản đã thêm; tổng tiền được tính lại | `POST/DELETE /api/hoa-don/:id/khoan-phat-sinh` |
| Thu phí – Chờ duyệt / Công nợ (đánh dấu căn nợ trên 2 tháng, quá hạn; nút **Nhắc nợ** gửi thông báo tới cư dân của căn). Chuyển khoản có nút **Xem ảnh biên lai** để đối chiếu trước khi duyệt | `GET /api/thanh-toan`, `GET .../anh-bien-lai`, `PATCH .../duyet`, `.../tu-choi`, `GET /api/cong-no`, `POST /api/thong-bao` (phạm vi `CAN_HO`) |
| Sự cố: lọc theo trạng thái; chi tiết có thanh 4 bước (đã báo → tiếp nhận → đang xử lý → hoàn tất), vị trí, ảnh cư dân gửi (bấm để xem lớn) và lịch sử xử lý. Quản lý tiếp nhận → phân công (lại) bằng cách chọn kỹ thuật viên trong danh sách, có số việc đang làm; kỹ thuật bắt đầu → hoàn tất kèm ghi chú | `GET /api/su-co`, `GET /api/su-co/:id`, `GET .../anh`, `PATCH .../tiep-nhan`, `.../phan-cong`, `.../trang-thai`, `GET /api/nhan-vien/ky-thuat` |
| Khoản phí: danh sách, thêm/sửa có kiểm tra hợp lệ; chọn **thu định kỳ** mỗi tháng hoặc mỗi tuần (phí tuần cộng vào hóa đơn tháng, nhân với số ngày thứ Hai của tháng; cần backend có migration 013) | `GET/POST /api/khoan-phi`, `PATCH /api/khoan-phi/:id` |
| Nhập số lượng (nút ở khoản phí tính **theo số lượng**, như nước hay gửi xe): nhập cho từng căn theo tháng. Số đã nhập dùng tiếp cho các tháng sau đến khi nhập số mới; căn chưa có số thì không tính khoản đó, màn Hóa đơn có cảnh báo trước khi gửi | `GET/PUT /api/khoan-phi/:id/so-luong` |
| Tiện ích & dịch vụ: tiện ích + khung giờ (số đã đặt / sức chứa), thêm / sửa / tạm ngưng tiện ích, thêm khung giờ; xem và hủy lượt đặt chưa tới giờ; duyệt đăng ký thang máy và dịch vụ; ghi nhận khách thăm vào, ra | `GET/POST /api/tien-ich`, `PATCH /api/tien-ich/:id`, `GET /api/dat-tien-ich`, `DELETE /api/dat-tien-ich/:id`, `PATCH /api/khach-tham/:id/trang-thai`, `POST /api/tien-ich/:id/khung-gio`, `GET /api/thang-may/dang-ky`, `/api/dang-ky-dich-vu`, `/api/khach-tham`, `PATCH .../duyet`, `.../tu-choi` |
| Thông báo: đã gửi (số người nhận), gửi đến toàn khu / một tòa / một căn có xác nhận, xem trước ai sẽ nhận; gửi nhanh từ màn chi tiết căn hộ bằng nút chuông | `GET/POST /api/thong-bao` |
| Báo cáo của một tháng tự chọn (12 tháng gần nhất): tỉ lệ thu, **ai còn nợ** tháng đó, doanh thu 6 tháng tính đến tháng đó, sự cố theo trạng thái, đăng ký thang máy / dịch vụ / khách thăm, tiện ích được dùng nhiều nhất trong tháng (top 5, theo số chỗ cư dân đặt), thời gian xử lý sự cố trung bình, **tỉ lệ lấp đầy** hiện tại (căn có người ở / tổng số căn) | `GET /api/bao-cao/doanh-thu`, `/cong-no?thang=`, `/su-co`, `/dich-vu`, `GET /api/dat-tien-ich`, `GET /api/su-co` |

Sức chứa khung giờ được backend kiểm tra trong transaction khi cư dân đặt chỗ (app cư dân); app này tạo khung giờ
(không vượt sức chứa tiện ích, phải ở tương lai, gửi kèm múi giờ thiết bị) và theo dõi số chỗ đã đặt.

Thông báo chưa gửi có thể **lưu nháp** để sửa hoặc gửi sau. Nháp nằm trên máy đang dùng, tách theo tài khoản và máy chủ;
máy khác không thấy và gỡ app thì mất.

Hạn nộp ở màn Hóa đơn chỉ đổi sau khi bấm **Đổi** và xác nhận; hạn mới áp dụng cho các hóa đơn sắp gửi, hóa đơn đã gửi
giữ hạn cũ. Muốn biết tiền thu trong một ngày hay một khoảng ngày thì vào Thu phí › **Đã thu** và chọn ngày.

Mỗi ngày từ 8 giờ sáng, điện thoại của quản lý hiện thông báo các căn **nợ quá hạn** (nợ nhiều tháng nhất ở trên, tối đa
5 căn); bấm vào mở tab Công nợ để nhắc nợ. Android có thể báo trễ khi máy tiết kiệm pin hoặc mất mạng; muốn tắt thì vào
Cài đặt thông báo của app. Đăng xuất thì ngừng báo (`ui/NhacNoJob`, dùng `JobScheduler`).

Gọi API bằng **Retrofit 2 + Gson** theo Phụ lục 2 của đề (`data/ApiService`, `data/ApiClient`): interceptor tự gắn JWT,
timeout 90 giây cho Render gói Free, log HTTP mức BASIC chỉ ở bản debug và che header `Authorization`.

## Đối chiếu yêu cầu C.1 (App Admin)

| # | Yêu cầu | Trạng thái |
|---|---|---|
| 1 | Đăng nhập, lưu token, tự đăng xuất khi hết hạn | Có (JWT mã hóa bằng Android Keystore; 401 → về màn đăng nhập) |
| 2 | Phân quyền ≥ 2 vai trò thấy chức năng khác nhau | Có (`QUAN_LY` toàn bộ, `KY_THUAT` chỉ sự cố được giao) |
| 3 | ≥ 2 danh sách RecyclerView | Có (căn hộ, cư dân, khoản phí, hóa đơn, thanh toán, công nợ, sự cố, tiện ích, đăng ký, thông báo) |
| 4 | Fragment / nhiều Activity | Có |
| 5 | Form kiểm tra hợp lệ, báo lỗi đúng chỗ | Có (khoản phí, cư dân, thông báo, tiện ích, khung giờ, tài khoản kỹ thuật; logic trong `billing/KiemTra`) |
| 6 | Xác nhận trước khi xóa / thao tác không hoàn tác, Snackbar phản hồi | Có (hủy gắn cư dân, duyệt/từ chối, gửi yêu cầu thu phí, tiếp nhận/hoàn tất sự cố, gửi thông báo) |
| 7 | Màn báo cáo có biểu đồ | Có (MPAndroidChart, dữ liệu thật từ `/api/bao-cao/*`) |
| 8 | Đang tải / thành công / lỗi mạng | Có |
| 9 | Xoay màn hình không mất dữ liệu form | Có, cả form dạng màn hình lẫn hộp thoại nhỏ (tiện ích, khung giờ, tòa nhà…) |
| 10 | Tên app và TAG log chứa mã nhóm | Có |

## Giao diện

- Material 3, bảng màu riêng cho chế độ sáng và tối (`values/colors.xml`, `values-night/colors.xml`).
- Bố cục kiểu ví điện tử: trang chủ có phần đầu màu, thẻ tổng quan nổi, lưới chức năng nhiều màu (4 cột trên điện thoại, 8 cột trên tablet).
- Thanh điều hướng luôn ở dưới (cả điện thoại lẫn tablet), 5 mục bằng nhau. Các màn còn lại mở từ lưới trang chủ.
- Danh sách tự chia cột theo bề ngang (khoảng 360dp một cột).
- Màn Sự cố có chip **Mọi ngày**: bấm để chọn một ngày hoặc một khoảng ngày báo sự cố, bấm X để bỏ lọc.
- Chuyển màn có hiệu ứng trượt: màn mới trượt từ phải vào, bấm Back trượt ra (khai báo một lần trong theme, `res/anim/`).
- Mọi chữ hiển thị nằm trong `res/values/strings.xml`, Java chỉ gọi `getString(R.string..., đối số)`. Riêng thông báo lỗi
  kiểm tra hợp lệ (`billing/KiemTra`) và nhãn trạng thái (`model/SuCo`) giữ trong Java vì đó là lớp Java thuần,
  chạy unit test không cần Android.

## Áp dụng từ bài lab

| Lab | Nội dung trong lab | Dùng trong app |
|---|---|---|
| A5 | Intent tường minh, `putExtra` / `getIntent` | Mở chi tiết căn hộ, hóa đơn, sự cố kèm ID |
| A5 | Nhận kết quả trả về, phân biệt `RESULT_OK` / `RESULT_CANCELED` | `ActivityResultLauncher`: sửa căn hộ, thêm cư dân, gửi thông báo xong thì tải lại danh sách |
| A5 | Xoay máy không mất dữ liệu | `onSaveInstanceState` ở các form và bộ lọc |
| A5 NC3 | Hiệu ứng trượt khi chuyển màn | Áp cho toàn app qua `android:windowAnimationStyle` |
| A5 NC4 | `ACTION_SEND` text/plain | Chia sẻ hóa đơn (chiều gửi đi, qua `Intent.createChooser`) |
| A6 | Chữ nằm trong `strings.xml`, mẫu `%1$s` / `%1$d`, `string-array` | Toàn bộ màn hình; danh sách vai trò cư dân, phạm vi thông báo là `string-array` |
| A6 | `setError` ngay trên ô, `requestFocus` ô sai đầu tiên | `Ui.hopLe` cho mọi form |
| A6 | `exported="false"`, `adjustResize`, `EdgeToEdge` | Mọi màn nội bộ; form có bàn phím |
| A6 | `TextUtils.join` thay `String.join` (minSdk 24) | Danh sách tháng nợ ở tab Công nợ |

## Chạy

- Android Studio (JDK 17+), mở thư mục này.
- Chọn máy chủ ngay trong app: nút **Đổi** ở màn đăng nhập, hoặc tab **Tôi › Địa chỉ máy chủ Backend**
  (đổi ở tab Tôi sẽ đăng xuất vì tài khoản thuộc từng máy chủ). Lựa chọn được lưu lại.

| Nút | Base URL | Dùng khi |
|---|---|---|
| Emulator | `http://10.0.2.2:3000` | Backend chạy trên máy tính, app chạy trong Android Emulator |
| Render | `https://trusmebro-aoms-backend.onrender.com` | Backend đã deploy (lần gọi đầu có thể mất khoảng 1 phút) |
| Localhost | `http://localhost:3000` | Điện thoại thật cắm USB, đã chạy `adb reverse tcp:3000 tcp:3000` |
| Tự nhập | ví dụ `http://192.168.1.5:3000` | Máy tính và điện thoại cùng Wi-Fi |

- Máy chủ mặc định lúc cài lấy từ `-PapiBaseUrl` (không truyền thì là Emulator):

```bash
./gradlew installDebug -PapiBaseUrl=https://trusmebro-aoms-backend.onrender.com
```

Bản debug cho phép `http`; bản release chỉ cho `https` (form chọn máy chủ cũng chặn `http` ở bản release).

### Tài khoản mẫu

Có sau khi backend chạy `seed.sql`; mật khẩu nằm trong README của backend.

| Vai trò | Email |
|---|---|
| Ban quản lý (`QUAN_LY`) | `quanly@example.com` |
| Tổ kỹ thuật (`KY_THUAT`) | `kythuat1@example.com` … `kythuat4@example.com` |

### Bản release có chữ ký

Bản release mặc định gọi máy chủ Render. Tạo khóa một lần (lệnh hỏi mật khẩu), ở thư mục `android-admin`:

```bash
keytool -genkeypair -v -keystore aoms-admin.jks -alias aoms -keyalg RSA -keysize 2048 -validity 10000
```

Rồi tạo file `keystore.properties` cạnh `settings.gradle`:

```properties
storeFile=aoms-admin.jks
storePassword=...
keyAlias=aoms
keyPassword=...
```

```bash
./gradlew assembleRelease   # app/build/outputs/apk/release/app-release.apk
```

Hai file này nằm trong `.gitignore`. Cất bản sao ở nơi an toàn: mất khóa thì không cập nhật đè lên app đã cài được.
Chưa có khóa thì lệnh vẫn chạy nhưng ra `app-release-unsigned.apk`, không cài được.

## Kiểm thử

```bash
./gradlew testDebugUnitTest
```

- `TinhPhiTest`: cách tính tiền khớp backend, số tuần trong tháng của phí thu theo tuần.
- `KiemTraTest`: địa chỉ máy chủ, đơn giá, diện tích, email, số điện thoại, mật khẩu, ngày kết thúc, sức chứa, khung giờ.
- `CongNoTest`: gộp công nợ theo căn hộ, ngưỡng nợ trên 2 tháng.
- `BaoCaoTest`: gộp doanh thu / công nợ theo tháng qua năm mới, đếm sự cố theo trạng thái, đăng ký theo loại, xếp tiện ích theo số chỗ đặt trong tháng, thời gian xử lý sự cố trung bình (bỏ sự cố chưa xong).
- `CanHoTest`: tìm căn hộ không phân biệt dấu / hoa thường, tách chủ hộ và người thuê.
- `SuCoTest`: nút nào hiện cho vai trò nào ở trạng thái nào (khớp `incidents.js`).
- `KhungGioIsoTest`: giờ khung tiện ích gửi kèm múi giờ thiết bị.
- `ToaNhaTest`: đếm số căn, số tầng của từng tòa khi backend cũ chưa có `/api/toa-nha`.
- `ImageRepositoryTest`: ảnh quá lớn được thu nhỏ khi tải.
- `NhacNoJobTest`: giờ hẹn thông báo nợ hằng ngày luôn là 8 giờ sáng kế tiếp.
- `HanNopTest`: hạn nộp mặc định là ngày 10 tháng sau, tháng cũ đã qua hạn thì lùi 10 ngày từ hôm nay.
- `ChuCaiDauTest`: chữ cái avatar lấy từ tên gọi (từ cuối).

Test giao diện (Espresso) chạy trên emulator đang mở, không cần backend:

```bash
./gradlew connectedDebugAndroidTest
```

- `InvoiceFragmentTest`: xoay màn hình vẫn giữ hạn nộp đã chọn và đủ 6 tháng trong ô chọn tháng.
- `LoginActivityTest`: màn đăng nhập báo lỗi khi bỏ trống email/mật khẩu; hộp chọn máy chủ lưu Render khi bấm Lưu,
  báo lỗi và không lưu khi địa chỉ sai, giữ nguyên máy chủ khi bấm Hủy.
- `NhapThongBaoTest`: không lưu nháp trống; sửa nháp giữ đúng nơi nhận, xoay màn hình không mất chữ, không sinh bản trùng.
- Test xóa phiên đăng nhập và máy chủ đã lưu của app trên máy chạy test.
- Tắt hiệu ứng chuyển cảnh trong Developer options trước khi chạy. Đã chạy qua trên emulator Android 11 (API 30);
  emulator bản preview API 37 không trao focus cho app nên Espresso không chạy được.

## Cấu trúc

```text
app/src/main/java/vn/trusmebro/aoms/admin/
├── billing/   # TinhPhi, KiemTra, CongNo, BaoCao – logic thuần, có unit test
├── data/      # ApiService + ApiClient (Retrofit), Session (JWT + vai trò), các repository
├── model/     # CanHo, KhoanPhi, HoaDon, ThanhToan, NguoiDung, SuCo, TienIch, DangKy, ThongBao, BaoCaoDong
└── ui/        # Login, Main (điều hướng theo vai trò), Home, Profile, HostActivity (màn mở từ lưới), các fragment, form, CardAdapter
```

## API backend chưa dùng

- Các API dành cho cư dân (báo sự cố, đặt chỗ, gửi thanh toán, đánh dấu đã đọc…) thuộc app cư dân Flutter.
