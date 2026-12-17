# PetCare Java structure

## Tích hợp chọn lọc các bản vá lỗi từ `origin/GiaHung` — 17/12/2026
- Admin (`f2bca5c`, `16b8b84`): thêm `AdminModule.getProcedureSuffix()` và cập nhật `AdminCatalogDAO` để sửa lỗi SQL `2812` khi lưu/xóa ca (`CaLamViec` dùng `AdminSaveShifts`/`AdminDeleteShifts`); sửa query dịch vụ phổ biến trong `AdminOperationsDAO.report()` bằng `UNION ALL` để tính thêm lịch lưu trú `BOARDING` và gói combo `GoiDichVu`.
- PayOS & Thanh toán (`de2f1d6`, `924d843`, giữ nguyên timeout 60 giây trên `Thanhhien`): `PayOSClient` khởi tạo SDK lười (`client()`) kèm `isConfigured()` và kiểm tra trước ở `ThanhToanServlet`; `PayOSGateway`/`PayOSClient.verifyPaid` đối soát `orderCode`, `amount`, `amountPaid`, `amountRemaining == 0`; `PaymentService` chặn xác nhận online với bản ghi `REFUND`; `PaymentDAOImpl.setStatus` tự chuyển lịch `PENDING` sang `CONFIRMED` trong cùng transaction khi giao dịch `ONLINE` đóng `PAID` đủ tiền.
- Đặt lịch & Nhân viên (`2fe4f2a`, `fec1926`, `924d843`): `RoomDAO`/`RoomDAOImpl` + `BookingService.bookBoarding` phân biệt lỗi `51012`/`51013` theo lịch lưu trú trùng bé, phòng bận hoặc dịch vụ trùng giờ; `StaffScheduleService`/`LichHenNhanVienServlet`/`quanLyLichHen.jsp` hỗ trợ nhân viên phụ trách chính xác nhận lịch `PENDING` và chỉ cho check-in/bắt đầu/hoàn thành trong ngày hẹn (kèm `Cache-Control: no-store`); `AdminCatalogServlet` đẩy thông báo WebSocket khi xếp ca mới và gắn `assets/js/notifications.js` (`data-user-id`) lên 4 trang nhân viên (`quanLyLichHen.jsp`, `lichLamViec.jsp`, `datLichTaiQuay.jsp`, `thuTienMat.jsp`).
- Kiểm tra: `mvn test war:exploded` chạy `152` test (`149` đạt, `3` test tích hợp opt-in bỏ qua, `0` lỗi) và đóng gói `target/petcare` thành công; chưa chạy test trực tiếp với SQL Server thật hoặc giao dịch PayOS thật.

## Sửa xung đột CSS selector ở `/home`, `/services.jsp` và `/customer/dat-lich` — 16/12/2026
- Nguyên nhân: các selector tổng quát `.p4b-step span`, `.svc-row-service span` (`assets/css/home.css`) và `.bk-mode-btn span` / `.bk-mode-btn.active span` / `.bk-preview-item span` (`assets/css/customer.css`) có độ ưu tiên `(0,1,1)` cao hơn các class icon/badge `(0,1,0)`, ghi đè `display: inline-flex` thành `display: block`, cỡ chữ hoặc màu chữ/icon.
- Đã thu hẹp selector mô tả phụ thành `.p4b-step > div span`, `.svc-row-service > div > span` (khôi phục chữ trắng `#FFFFFF` cho `.svc-row-badge` *Phổ biến* / *Tiết kiệm 20%* và màu xanh cho `.svc-row-icon` trên bảng giá `services.jsp`) trong `src/main/webapp/assets/css/home.css`, và `.bk-mode-btn > span:not(.bk-mode-ico)` / `.bk-mode-btn.active > span:not(.bk-mode-ico)` / `.bk-preview-item > div span` (khối xem trước 4 hình thức khi chưa có thú cưng) trong `src/main/webapp/assets/css/customer.css`.
- Tăng tham số cache-bust trên `src/main/webapp/index.jsp` (`home.css?v=17`), `src/main/webapp/services.jsp` (`home.css?v=18`) và `src/main/webapp/customer/datLich.jsp` (`customer.css?v=6`), đóng gói `mvn -q war:exploded` thành công.

## Đồng bộ schema tiếng Việt trên nhánh Thanhhien — 16/12/2026

- `database/petcare.sql` là script cài mới theo 14 bảng lõi tên tiếng Việt. `database/petcare_upgrade_vi.sql` và hai script `petcare_rename_tables_vi.sql`, `petcare_rename_columns_vi.sql` phục vụ nâng cấp schema cũ; `petcare_sample_data.sql` và hai script `petcare_operations_*.sql` là dữ liệu/kịch bản mẫu tương ứng.
- Các truy vấn Java tới 14 bảng lõi dùng tên bảng/cột SQL tiếng Việt; tên class, model và thuộc tính Java vẫn theo hợp đồng hiện tại. `database/petcare_customer_enhancements.sql` được cập nhật để tham chiếu các bảng lõi mới; các bảng bổ trợ như `NotificationStates` và `UserNotificationPrefs` vẫn giữ tên tiếng Anh.
- Các script SQL cũ dưới `database/` được giữ lại để tham khảo lịch sử. Không chạy chúng trên schema đã đổi tên nếu chưa đối chiếu nội dung. Việc nhập mã lần này không chạy migration trên database dùng chung.
- Kiểm tra mã: Maven JDK 17 chạy 147 test, 144 đạt, 3 test tích hợp bỏ qua, 0 lỗi. Chưa tự chạy migration hoặc đối chiếu toàn bộ truy vấn trên database thật trong lượt đồng bộ này. Người dùng xác nhận đã thanh toán Online bằng PayOS thành công trên website sau khi đồng bộ.

## config


## controllers

- StaffBoardingServlet.java và WEB-INF/views/staff/luuTru.jsp quản lý lịch nhận và trả phòng tại /staff/luu-tru. StaffWorkspaceDAO đọc lịch phòng, khoản chờ và lịch sử thu. Thay đổi trạng thái dùng SetAppointmentStatus.
- ThuTienMatServlet.java tại /staff/thu-tien lọc theo ngày và kiểm tra chuyển khoản qua PaymentService. WalkInBookingService tách tra cứu và tạo tài khoản ở quầy.

- AvailabilityServlet.java và assets/js/booking-availability.js — lọc nhân viên bận theo thời lượng cho khách và tại quầy, kiểm tra phòng và thú cưng theo ngày lưu trú.
- Thùng rác hồ sơ khách hàng dùng PetDAOImpl, ProfileServlet và ThuCungKhachHangServlet. Khi cài mới, chạy database/petcare_pet_trash.sql sau database/petcare.sql để thêm ThuCung.xoa_luc, SetPetTrash và kiểm tra lịch của hồ sơ đã xóa.

- ServiceStaffServlet.java — `/admin/phan-cong` và `/staff/dich-vu` dùng `WEB-INF/views/serviceStaff.jsp` và ServiceStaffDAO để quản lý KyNangNhanVien.
- ServiceSlotsServlet.java — `/customer/gio-trong` và `/staff/gio-trong` cung cấp giờ gợi ý cho `assets/js/service-slots.js`. Khi cài mới, chạy `database/petcare_service_staff.sql` sau `database/petcare.sql` để tạo SetServiceStaff và ListServiceSlots.

- DangKyServlet.java
- DangNhapServlet.java
- DangXuatServlet.java
- DanhGiaServlet.java (`/customer/danh-gia`) — xem lịch hoàn thành chờ đánh giá, gửi đánh giá 1-5 sao qua `dbo.SubmitReview`, chỉnh sửa/xóa đánh giá qua `dbo.UpdateCustomerReview`/`dbo.DeleteCustomerReview`, xem lịch sử đánh giá.
- DatLichServlet.java (`/customer/dat-lich`) — thêm thú cưng nhanh, đặt dịch vụ lẻ, đặt nhiều dịch vụ, đặt gói Combo (`dbo.BookServiceAppointment`) và đặt phòng lưu trú (`dbo.BookBoardingAppointment`), hiển thị giờ mở cửa & ca trực nhân viên.
- HomeServlet.java (`/home`, `/trang-chu`, `/dat-lich`) — trang chủ, nạp danh mục từ `dbo.DichVu`, `dbo.GoiDichVu`, `dbo.ChiTietGoiDichVu` và `dbo.PhongLuuTru` qua các DAO của luồng đặt lịch. Nạp đánh giá thật từ DB (fallback dữ liệu mẫu) và chuyển `/dat-lich` về `/customer/dat-lich`.
- LichHenKhachHangServlet.java (`/customer/lich-hen`) — danh sách lịch hẹn của khách hàng, lọc theo trạng thái/loại, tìm kiếm & lọc nâng cao (`AppointmentSearch`), chi tiết dịch vụ/lưu trú/thanh toán, xem chi tiết hóa đơn (`WEB-INF/views/customer/hoaDon.jsp`), tải hóa đơn PDF (`InvoicePdf`) và hủy lịch (`dbo.SetAppointmentStatus`).
- LichHenNhanVienServlet.java
- LichLamViecServlet.java
- LoginServlet.java
- QuenMatKhauServlet.java (`/quen-mat-khau`) — chuyển hướng/tiếp nhận yêu cầu đặt lại mật khẩu qua luồng Email OTP 3 bước.
- DatLaiMatKhauServlet.java (`/dat-lai-mat-khau`, `/reset-mat-khau`, `/doi-mat-khau`) — trang riêng đặt lại mật khẩu 3 bước (1. Nhập Email -> 2. Nhận & xác thực OTP 6 chữ số -> 3. Đặt mật khẩu mới).
- XacThucEmailServlet.java (`/xac-thuc-email`) — nhập/gửi lại OTP xác thực email khi đăng ký.
- ProfileServlet.java (`/profile`, `/ho-so`) — hồ sơ cá nhân, nút chuyển sang trang Reset mật khẩu qua Email OTP (giữ tương thích POST `changePassword`), nạp avatar/banner từ `UserMediaDAO` và thống kê tổng quan cho khách hàng (số thú cưng, lịch hẹn, công nợ, đánh giá, thông báo).
- ProfileMediaServlet.java (`/profile/media`) — nhận upload ảnh đã cắt (multipart `avatar`/`banner`), xác thực magic bytes, tải lên Cloudinary (`petcare/avatars`, `petcare/banners`), lưu URL vào `dbo.UserMedia`, xóa ảnh cũ best-effort và hỗ trợ khôi phục mặc định (`action=remove`).
- QuanLyCaLamViecServlet.java
- QuanLyComboServlet.java
- QuanLyDichVuServlet.java
- QuanLyPhongServlet.java
- QuanLyTaiKhoanServlet.java (`/admin/tai-khoan`)
- QuanLyThuCungServlet.java (`/admin/thu-cung`) — quản lý danh mục thú cưng trong khu quản trị.
- RegisterServlet.java
- ThanhToanServlet.java (`/customer/thanh-toan`) — xem hóa đơn còn nợ, khởi tạo thanh toán `CASH`/`ONLINE` idempotent (`dbo.RecordPayment`), xác nhận giao dịch `ONLINE` (`PAID`) hoặc hủy yêu cầu `PENDING` (`FAILED`) qua `dbo.SetPaymentStatus`, lịch sử giao dịch & hoàn tiền.
- ThuCungKhachHangServlet.java (`/customer/thu-cung`) — giao diện và thao tác thêm/sửa/xóa thú cưng của khách hàng, kiểm tra dữ liệu và quyền sở hữu qua `PetService`.
- ThuTienMatServlet.java (`/staff/thu-tien`) — tra khoản tiền mặt chờ thu theo mã lịch và xác nhận qua `dbo.ConfirmCounterCash` trong `database/petcare.sql`.
- CounterQrServlet.java (`/staff/qr-tai-quay`), `WEB-INF/views/staff/counterQr.jsp`, `assets/js/counter-qr.js` — nhận lịch từ DatLichTaiQuayServlet qua phiên nhân viên, tạo QR PayOS và kiểm tra trạng thái bằng PaymentService. POST dùng staffCsrfToken.
- ThongBaoServlet.java (`/customer/thong-bao`) — hộp thư thông báo tương tác của khách hàng: lọc theo loại & trạng thái (`ALL`/`UNREAD`/`PINNED`), đánh dấu đã đọc/chưa đọc, ghim, xóa, dọn đã đọc và tùy chỉnh cài đặt thông báo (`dbo.ThongBao`, `dbo.NotificationStates`, `dbo.UserNotificationPrefs`).
- TrangChuServlet.java

## daos

- AccountDAO.java / AccountDAOImpl.java
- AppointmentDAO.java / AppointmentDAOImpl.java — đặt dịch vụ đơn/đa dịch vụ/combo, đặt phòng lưu trú, tra cứu lịch hẹn kèm chi tiết, hủy lịch.
- BusinessHoursDAO.java / BusinessHoursDAOImpl.java — tải khung giờ mở cửa `dbo.GioMoCua`.
- ComboDAO.java / ComboDAOImpl.java — tải các gói combo đang hoạt động kèm danh sách dịch vụ thành phần.
- NotificationDAO.java / NotificationDAOImpl.java — lưu và tra cứu `dbo.ThongBao` kèm trạng thái đọc/ghim/xóa (`dbo.NotificationStates`) và tùy chọn thông báo (`dbo.UserNotificationPrefs`).
- PasswordResetDAO.java / PasswordResetDAOImpl.java — tạo/tiêu thụ OTP đặt lại mật khẩu (`dbo.PasswordResetTokens`, hash SHA-256, 15 phút, dùng 1 lần, hỗ trợ fallback SQL Server cục bộ).
- EmailVerificationDAO.java / EmailVerificationDAOImpl.java — tạo/tiêu thụ OTP xác thực email (`dbo.EmailVerificationTokens`, hỗ trợ fallback SQL Server cục bộ); trạng thái chờ xác thực vẫn giữ khi mã hết hạn, cho phép gửi lại mã. `hasPendingVerification` không bao giờ throw (fail-open nếu DB/migration chưa sẵn sàng).
- PaymentDAO.java / PaymentDAOImpl.java — hóa đơn cần thanh toán, lịch sử thanh toán khách hàng, `dbo.RecordPayment`, `dbo.SetPaymentStatus`.
- PetDAO.java / PetDAOImpl.java — CRUD đầy đủ `dbo.ThuCung` (`CreatePet`, `UpdatePet`, `DeletePet` kèm fallback).
- ReviewDAO.java / ReviewDAOImpl.java — `dbo.SubmitReview`, `dbo.UpdateCustomerReview`, `dbo.DeleteCustomerReview`, danh sách lịch hoàn thành chưa đánh giá, đánh giá của khách và đánh giá công khai mới nhất.
- RoomDAO.java / RoomDAOImpl.java — danh sách phòng mở đặt và phòng trống theo khoảng ngày.
- ServiceDAO.java / ServiceDAOImpl.java
- StaffDAO.java / StaffDAOImpl.java — nhân viên có kỹ năng theo dịch vụ và ca trực sắp tới `dbo.CaLamViec`.
- UserMediaDAO.java / UserMediaDAOImpl.java — đọc/cập nhật `avatar_url` & `banner_url` trong bảng `dbo.UserMedia` (hỗ trợ cả stored procedure, fallback SQL và SQL Server cục bộ; đọc fail-open nếu DB chưa chạy migration).

## filter

- AuthFilter.java — xác minh trạng thái/vai trò hiện tại từ DB trước khi truy cập khu vực bảo vệ.
- CustomerCsrfFilter.java — bảo vệ CSRF cho mọi POST `/customer/*` (kiểm tra `customerCsrfToken` qua form field hoặc header `X-CSRF-Token`).
- ProfileCsrfFilter.java — bảo vệ CSRF cho mọi POST `/profile`, `/profile/*`, `/ho-so` gồm cả upload/xóa ảnh `/profile/media` (`profileCsrfToken`).
- StaffHomeRedirectFilter.java — từ `/home` (trang mặc định của `/`), `/trang-chu`, `/index.jsp`, chuyển CUSTOMER về `/customer/dat-lich` và STAFF về `/staff/lich-hen`.
- package-info.java

## listener

- package-info.java

## models

- AppointmentBalance.java
- Appointments.java
- AppointmentServices.java
- BoardingDetails.java
- BusinessHours.java
- Combos.java
- ComboServices.java
- NotificationPrefs.java
- Notifications.java
- Payments.java
- Pets.java
- ReportInvoice.java
- Reviews.java
- Rooms.java
- ServiceBookingItem.java
- Services.java
- Shifts.java
- StaffOption.java
- StaffSkills.java
- Users.java

## services

- AppointmentSearch.java — phân tích tham số và lọc lịch hẹn khách hàng theo từ khóa không dấu, trạng thái, loại, thanh toán, ngày tạo và khoảng tiền.
- AuthService.java — đăng ký/đăng nhập/đổi hồ sơ/đổi mật khẩu; gửi OTP 6 chữ số qua Gmail SMTP cho xác thực email (24 giờ) và đặt lại mật khẩu (15 phút). OTP được băm theo mục đích và tài khoản; `authenticate` chặn tài khoản có mã xác thực chưa dùng.
- BookingService.java — đặt dịch vụ đơn, đa dịch vụ, gói combo (tự động xếp nối tiếp tránh trùng giờ), phòng lưu trú và hủy lịch phía khách hàng.
- InvoicePdf.java — xuất hóa đơn lịch hẹn khách hàng thành PDF (iText 5.5.13.3, nhúng font hỗ trợ tiếng Việt).
- NotificationService.java — lưu thông báo vào DB (best-effort) kết hợp đẩy toast realtime qua WebSocket.
- PaymentService.java — kiểm tra quyền sở hữu/công nợ, tạo giao dịch `CASH`/`ONLINE`, tạo link/QR PayOS (`createPayOSCheckout`, hết hạn theo cấu hình), kiểm tra/đồng bộ trạng thái PayOS (`confirmOnlinePayment`, `pollOnlinePaymentStatus` tự đóng giao dịch `PENDING` thành `FAILED` nếu `EXPIRED`/`CANCELLED`/`FAILED`) và hủy `PENDING` (`FAILED`, kèm gọi `PayOSGateway.cancel` hủy luôn link PayOS phía khách ONLINE, best-effort).
- PayOSGateway.java — giao diện kết nối cổng thanh toán PayOS (`createPaymentLink` trả `PaymentLinkResult` gồm `checkoutUrl`, `qrCode`, thông tin tài khoản, `expiredAt`; `getPaymentStatus`; `cancel` hủy link, không throw).
- PetService.java — kiểm tra hợp lệ theo schema SQL, kiểm tra chủ sở hữu và chặn xóa thú cưng đã có lịch hẹn.
- ReportExcel.java — xuất báo cáo quản trị Excel `.xlsx` 6 sheet (Apache POI 5.2.5) kèm biểu đồ, so sánh kỳ trước và đối soát hóa đơn 2 chiều.
- ReviewService.java — kiểm tra điểm 1-5 sao, độ dài nhận xét và ánh xạ lỗi SQL từ `dbo.SubmitReview`.

## utils

- CloudinaryUtil.java — client REST ký chữ ký SHA-1 thuần JDK (`java.net.http.HttpClient`, không thêm dependency ngoài) cho Cloudinary Upload API v1_1: đọc `cloudinary.url` / `CLOUDINARY_URL`, kiểm tra magic bytes (JPG/PNG/WebP/GIF, tối đa 8 MB), upload ảnh và xóa ảnh cũ theo URL.
- ConfigUtil.java
- DatabaseConnectionTest.java
- DateUtil.java — múi giờ Việt Nam (`Asia/Ho_Chi_Minh`), định dạng ngày/giờ/VNĐ và nhãn thứ trong tuần.
- DBUtil.java — kết nối SQL Server JDBC kèm fallback SQL Server local (`localhost\SQLEXPRESS`) hỗ trợ tham số `INT`/`BIT`/`DECIMAL`/`GUID`/`STRING`.
- EmailTemplateUtil.java — tạo email HTML chứa OTP xác thực email/đặt lại mật khẩu và các mẫu link cũ chưa dùng.
- MailUtil.java — gửi email qua Gmail SMTP (Jakarta Mail), cấu hình qua `mail.smtp.*` trong `ConfigUtil`.
- PayOSClient.java — triển khai `PayOSGateway` dùng SDK `vn.payos:payos-java:2.0.1`, thiết lập `expiredAt` cho link/QR PayOS theo `payos.link.timeout.seconds` (mặc định 600 giây = 10 phút, cấu hình trong `application.properties`/env `PAYOS_LINK_TIMEOUT_SECONDS`), trả về payload `qrCode`/thông tin chuyển khoản, và `cancel` gọi `payOS.paymentRequests().cancel` (best-effort, nuốt lỗi + log, không throw).
- QrCodeUtil.java — tạo ảnh PNG dạng `data:image/png;base64,...` từ chuỗi `qrCode` VietQR bằng ZXing `core` (offline, không phụ thuộc CDN ngoài).
- SessionUtil.java
- ValidationUtil.java

## websocket

- HttpSessionConfigurator.java
- NotificationEndpoint.java
- package-info.java

## webapp (Customer UI)

- `WEB-INF/includes/customerNav.jspf` — thanh điều hướng chung cổng Khách hàng (`/customer/*`): topbar xanh rừng + avatar chữ cái đầu + subnav 7 mục có icon SVG.
- `assets/css/customer.css` — stylesheet cổng Khách hàng (`?v=4`) đồng bộ tông Botanical Atelier (`#075c45`/`#f5f7f6`) với trang `/profile`, gồm các thành phần đặt lịch `.bk-*`, hộp thư thông báo & sửa đánh giá.
- `assets/js/customer.js` — tương tác dùng chung của các trang khách hàng (`?v=4`): tìm kiếm không dấu, modal hủy lịch/xóa thú cưng/sửa đánh giá, tính toán thanh toán.
- `assets/css/loading.css` — stylesheet hệ thống Skeleton Loading (khung xương shimmer theo bố cục `customer`/`profile`/`workspace`/`home`, thanh tiến trình trên cùng) và Auth Loading overlay + spinner nút bấm.
- `assets/js/loading.js` — controller tự động cho loading đăng nhập/đăng ký/OTP (`data-auth-loading`, chống bấm gửi đúp, khôi phục khi nhấn Back) và skeleton chuyển trang/tải trang (`data-skeleton-variant`, `data-skeleton-entry`, shimmer ảnh).
- `assets/css/profile.css` — stylesheet giao diện hồ sơ người dùng (`/profile`, v2): kiến trúc `.pf-*` độc lập với tông màu theo vai trò (`CUSTOMER` xanh ngọc rừng, `STAFF` xanh navy, `ADMIN` xanh lá đậm), bố cục cover-avatar + 2 cột bất đối xứng và responsive 0px tràn ngang.
- `profile.jsp` — trang hồ sơ tài khoản đồng bộ `home.css?v=16` & `profile.css?v=2`: thẻ định danh cover-avatar, bố cục 2 cột (cột trái: tổng quan 2x2 Bento, danh sách bé cưng nhanh hoặc lối tắt STAFF/ADMIN, trạng thái & bảo mật; cột phải: thanh chuyển nhanh, form cập nhật hồ sơ có phát hiện thay đổi & hoàn tác, form đổi mật khẩu kèm thanh đo độ mạnh + 4 tiêu chí trực tiếp) và khu tiện ích phân theo vai trò.
- `customer/quanLyThuCung.jsp` — quản lý thú cưng (thêm/sửa/xóa, cân nặng, ngày sinh, ghi chú sức khỏe).
- `customer/datLich.jsp` — trung tâm đặt lịch 4 chế độ (Dịch vụ lẻ, Nhiều dịch vụ, Gói Combo, Phòng lưu trú) với hero banner + thanh tiến trình 2 bước, thẻ chọn nhanh bé cưng, gợi ý loài nhanh, thẻ xem trước 4 chế độ khi chưa có thú cưng, 4 thẻ chọn chế độ đặt lịch, giờ mở cửa & ca trực nhân viên (hỗ trợ bấm chọn nhanh ca trực, gợi ý kiểm tra giờ tương lai/giờ mở cửa/ca trực theo thời gian thực và giữ nguyên dữ liệu đã nhập khi báo lỗi). Khung ước tính chi phí lưu trú (`#boardingEstimateBox`) chuyển sang trạng thái cảnh báo màu đỏ (class `.is-error`, dùng token `--pc-danger`/`--pc-danger-soft`) và khóa nút "Xác nhận đặt phòng lưu trú" khi Check-out không sau Check-in; `min` của ô Check-out tự cập nhật theo ngày Check-in đã chọn (`checkIn + 1 ngày`).
- `customer/lichHenDanhSach.jsp` — danh sách lịch hẹn của tôi, tìm kiếm & lọc nâng cao (`AppointmentSearch`), chi tiết hóa đơn/tải PDF (`WEB-INF/views/customer/hoaDon.jsp`, `WEB-INF/includes/appointmentItems.jspf`) và hủy lịch kèm lý do.
- `customer/thanhToan.jsp` — thanh toán hóa đơn `ONLINE` (hiển thị mã QR PayOS + thông tin chuyển khoản + đồng hồ đếm ngược 10 phút (`payos.link.timeout.seconds`) & tự động kiểm tra/hết hạn ngay trên trang) / `CASH`, kiểm tra trạng thái/hủy giao dịch đang chờ và lịch sử thanh toán.
- `customer/danhGia.jsp` — gửi đánh giá 1-5 sao cho lịch hẹn `COMPLETED`, chỉnh sửa/xóa đánh giá đã gửi và xem lại lịch sử đánh giá.
- `customer/thongBao.jsp` — trung tâm thông báo tương tác lọc theo loại/trạng thái, đánh dấu đọc/chưa đọc, ghim, xóa và cài đặt thông báo.

## database

- `database/petcare.sql` — chạy trước trên database trống để cài PetCare với 14 bảng và 106 cột tiếng Việt, 14 khóa chính và 20 khóa ngoại có tên, các view tương thích, trigger, thủ tục và phân quyền.
- `database/petcare_sample_data.sql` — chạy sau khi cài schema trên database demo. File gộp tài khoản, danh mục, dữ liệu báo cáo theo tháng/quý/năm, lịch đang xử lý và các cặp thu–hoàn khác tháng. Có thể chạy lại cùng kỳ mà không tạo dữ liệu trùng.
- `database/petcare_operations_sample_data.sql` và `database/petcare_operations_scenarios.sql` — các phần riêng nếu chỉ cần chạy dữ liệu báo cáo hoặc ca vận hành bổ sung.

- `database/petcare_upgrade_vi.sql` — với database PetCare hiện có, sao lưu, dừng ứng dụng và chạy file này một lần trên instance chứa database PetCare. Script tự chọn database PetCare. Script đổi 14 tên bảng và 105 tên cột trong cùng giao dịch. Sau đó triển khai WAR mới.
- `database/petcare_rename_tables_vi.sql` và `database/petcare_rename_columns_vi.sql` — từng bước riêng của migration. Database mới dùng trực tiếp `petcare.sql`.
- `database/petcare_customer_enhancements.sql` — migration tăng dần (idempotent), đã chuyển sang tên bảng/cột tiếng Việt: hộp thư thông báo tương tác (`dbo.NotificationStates`, `dbo.UserNotificationPrefs` tham chiếu `dbo.ThongBao`/`dbo.TaiKhoan`), sửa/xóa đánh giá trên `dbo.Reviews` (`UpdateCustomerReview`, `DeleteCustomerReview`) và tự động bổ sung ca trực (`EnsureRollingStaffShifts` trên `dbo.CaLamViec`/`dbo.KyNangNhanVien`).

Dùng `sqlcmd -b -f 65001` để dừng khi gặp lỗi và đọc đúng tiếng Việt. Các sơ đồ ERD nằm cùng thư mục.

## Kiểm thử (cập nhật 2026-11-19)

- `src/test/java/com/petcare/controllers/HomeServletTest.java` — không báo đặt lịch thành công khi chưa lưu DB.
- `src/test/java/com/petcare/services/AuthServiceTest.java` — giới hạn input, kết quả cập nhật, đổi mật khẩu khi hồ sơ không có hash.
- `src/test/java/com/petcare/filter/AuthFilterTest.java` — session cũ sau khi khóa hoặc thu hồi vai trò.
- `src/test/java/com/petcare/services/PetServiceTest.java` — kiểm tra validate thú cưng, chặn sửa/xóa thú cưng người khác hoặc đã có lịch hẹn.
- `src/test/java/com/petcare/services/BookingServiceTest.java` — xếp nối tiếp combo, chặn trùng dịch vụ/giờ, chặn phòng bảo trì, hủy lịch có lý do.
- `src/test/java/com/petcare/services/PaymentServiceTest.java` — chặn thanh toán vượt số dư, sinh `transaction_ref` cho `ONLINE`, chặn tự xác nhận `CASH`.
- `src/test/java/com/petcare/services/ReviewServiceTest.java` — giới hạn sao 1-5, nhận xét tối đa 1000 ký tự, dịch lỗi SQL 51044/2627.
- `scripts/smoke-test.ps1` — kiểm thử HTTP trên Tomcat đang chạy; có ghi dữ liệu QA, đọc `dalam.md` trước khi chạy.
- `docs/TEST_PLAN.md` (10/12/2026) — kế hoạch kiểm thử chức năng nghiệp vụ theo 3 vai trò (CUSTOMER/STAFF/ADMIN), ma trận phân quyền, kịch bản liên vai trò và checklist các bất tiện/giới hạn đã biết cần xác nhận lại. Chưa thực thi.

## Database to model mapping

| Database table | Java model |
| --- | --- |
| TaiKhoan | Users.java |
| ThuCung | Pets.java |
| DichVu | Services.java |
| GoiDichVu | Combos.java |
| ChiTietGoiDichVu | ComboServices.java |
| KyNangNhanVien | StaffSkills.java |
| CaLamViec | Shifts.java |
| GioMoCua | BusinessHours.java |
| PhongLuuTru | Rooms.java |
| LichHen | Appointments.java |
| ChiTietLichHen | AppointmentServices.java |
| BoardingDetails (view) | BoardingDetails.java |
| ThanhToan | Payments.java |
| Reviews (view) | Reviews.java |
| ThongBao | Notifications.java |
| MaXacThuc | EmailVerificationDAO / PasswordResetDAO |

## Controllers consolidation
HomeServlet.java, LoginServlet.java and RegisterServlet.java now use com.petcare.controllers.
The singular controller package was removed. Existing servlet URL mappings are unchanged.

## Quản lý tài khoản (2026-11-19)

- `QuanLyTaiKhoanServlet` kiểm tra CSRF trên POST, trạng thái true/false, ID dương và tài khoản đích reset mật khẩu.
- `src/test/java/com/petcare/controllers/QuanLyTaiKhoanServletTest.java` — 9 test quản trị tài khoản, dùng DAO giả.
- `admin/quanLiTaiKhoan.jsp` gửi token theo session; `scripts/smoke-test.ps1` lấy token trước POST quản trị.

## Các trang admin hoàn chỉnh trong source (2026-11-19)

- `services/AdminModule.java`: định nghĩa và validation dịch vụ/combo/phòng/ca/thú cưng.
- `daos/AdminCatalogDAO.java`: đọc danh sách/chi tiết, gọi procedure ghi và transaction combo.
- `controllers/AdminCatalogServlet.java` và 5 `QuanLy*Servlet`: `/admin/dich-vu`, `/admin/combo`, `/admin/phong`, `/admin/ca-lam-viec`, `/admin/thu-cung`.
- `WEB-INF/views/admin/catalog.jsp`, `assets/css/admin.css`, `assets/js/admin.js`: giao diện quản trị chung; JSP admin cũ redirect.
- `database/petcare.sql`: migration 11 procedure + quyền EXECUTE/SELECT cho role admin, chưa áp dụng DB chính (chờ duyệt).
- `scripts/test-admin.ps1`, `scripts/test-admin-accounts.ps1`: test HTTP trên QA. Test JUnit mới: AdminModuleTest, AdminCatalogServletTest, AdminCatalogIntegrationTest (opt-in).
- Chi tiết phạm vi, triển khai và kết quả: `docs/ADMIN.md`. 27/27 JUnit và 82/82 HTTP PASS trên database QA riêng.

## Giao diện admin đồng bộ (2026-11-19)

- Bố cục 6 trang dùng `WEB-INF/views/admin/shell-start.jspf`, `shell-end.jspf` và thanh tìm kiếm/bộ lọc `table-tools.jspf`.
- `admin/quanLiTaiKhoan.jsp` dùng chung `admin.css`/`admin.js` với `catalog.jsp`; sidebar, breadcrumb, bộ lọc/tìm không dấu, form có label và bảng responsive.
- Chi tiết kiểm thử desktop/mobile, ảnh preview và giới hạn: `docs/ADMIN_UI.md`. Không thêm dependency, không đổi luồng ghi DB.

## Bảo vệ quản trị viên (2026-11-19)

- `QuanLyTaiKhoanServlet` chặn chỉnh sửa/khóa/reset tài khoản ADMIN trong trang quản lý; UI hiển thị badge bảo vệ và liên kết hồ sơ của chính mình.
- `AccountDAO`/`AccountDAOImpl`: các hàm quản lý `updateManagedProfile`, `setManagedActive`, `resetManagedPassword` xác minh actor/target và ghi trong cùng transaction; luồng hồ sơ cá nhân giữ riêng.
- `src/test/java/com/petcare/daos/AccountAdminProtectionTest.java`: 11 test DAO/JDBC giả cho quyền, race, rollback và fallback; Servlet có 13 test. Không có migration mới.

## Lịch hẹn và báo cáo admin (2026-11-19)

- `controllers/AdminOperationsServlet.java`: `/admin/lich-hen` (GET + POST trạng thái) và `/admin/bao-cao` (GET HTML/CSV), ADMIN/CSRF.
- `daos/AdminOperationsDAO.java`: danh sách phân trang, chi tiết dịch vụ/lưu trú/giao dịch, cập nhật qua SetAppointmentStatus có khóa kiểm tra trạng thái, SQL báo cáo không nhân tiền theo dòng dịch vụ.
- `services/AdminOperationsPolicy.java`, `models/AdminReport.java`: khoảng ngày, state machine, tổng thực thu và CSV.
- `WEB-INF/views/admin/appointments.jsp`, `reports.jsp`, `operations-filters.jspf`; menu chung thêm 2 trang. QuanLyThuCungServlet nối lại module PETS sau khi phát hiện scaffold.
- Test mới: AdminOperationsPolicyTest, AdminReportTest, AdminOperationsServletTest, AdminOperationsIntegrationTest (opt-in QA). Fixture src/test/resources/admin-operations-fixture.sql và scripts/test-admin-operations.ps1.
- Phạm vi/định nghĩa chỉ số/kết quả và điều kiện chạy lại: docs/ADMIN_OPERATIONS.md.

## Staff UI — 19/11/2026
- Controller routes: /staff/lich-hen, /staff/lich-lam-viec, /staff/dat-lich-tai-quay.
- Protected JSPs: src/main/webapp/WEB-INF/views/staff; common header: WEB-INF/includes/staffHeader.jspf; assets: assets/css/staff.css, assets/js/staff.js.
- StaffCsrfFilter guards staff POST forms. Legacy staff JSPs redirect to controllers.
- Verification and limitations: docs/STAFF_UI_REVIEW.md.

## Sửa chuyển trang sau đăng nhập STAFF — 19/11/2026
- Nguyên nhân: LoginServlet chỉ phân nhánh ADMIN; STAFF bị chuyển về /home.
- Đã thêm nhánh STAFF sang /staff/lich-hen, giữ ADMIN và CUSTOMER như cũ.
- Test hồi quy tái hiện lỗi trước sửa; sau sửa 3 test LoginServlet đạt. Toàn suite: 82 test, 79 đạt, 3 tích hợp bỏ qua; WAR build thành công.
- Bản đóng gói: target/petcare.war. Cần nạp lại artifact/redeploy trên Tomcat đang dùng để nhận mã mới.

## Làm lại giao diện staff — 19/11/2026
- Sidebar navy/vàng, menu mobile 4 mục; header/breadcrumb và hồ sơ chung trong staffHeader.jspf.
- Ba protected JSP staff dùng staff.css mới: lịch hẹn có tổng quan lượt dịch vụ, khung giờ/tên bé/thao tác; lịch làm việc có bảng ca; tại quầy có ba bước và thẻ thú cưng.
- Preview riêng không DB: 9 trạng thái render HTTP đạt, ba trang tại 320/768/1024px không tràn; đã quan sát 1440px và 390px, thử menu bàn phím và form ONLINE. Maven 82 test: 79 đạt, 3 tích hợp bỏ qua; build WAR đạt.
- Chi tiết thiết kế và ảnh: docs/STAFF_UI_DESIGN.md. Không đổi controller/DAO hoặc deploy server chính.

## Quên mật khẩu qua Gmail SMTP — 20/11/2026
- Thêm Jakarta Mail (`jakarta.mail-api` 2.1.3 + `angus-mail` 2.0.3) vào `pom.xml`; cấu hình `mail.smtp.*` qua `ConfigUtil` (placeholder trong `application.properties`, giá trị thật trong `application-local.properties` git-ignored).
- `QuenMatKhauServlet` (`/quen-mat-khau`), `DatLaiMatKhauServlet` (`/dat-lai-mat-khau`), `quenMatKhau.jsp`, `datLaiMatKhau.jsp`; link "Quên mật khẩu?" trên `login.jsp` đã nối đúng (trước đó trỏ về chính nó).
- `AuthService.requestPasswordReset`/`resetPasswordWithToken`, `PasswordResetDAO`/`PasswordResetDAOImpl`, `MailUtil`; token SHA-256, hết hạn 15 phút, dùng 1 lần. `database/petcare.sql` (đã áp dụng DB chính 20/11/2026).
- Test mới: 5 test trong `AuthServiceTest` (mail sender giả, không gọi mạng thật). Maven 87 test: 84 đạt, 3 tích hợp bỏ qua; build WAR đạt.
- Chi tiết và giới hạn đã biết: docs/PASSWORD_RESET.md.

## Xác thực email khi đăng ký — 20/11/2026
- `registerCustomer` gửi email xác thực sau khi tạo tài khoản (không đổi `is_active`/procedure cũ); gửi mail trước, chỉ lưu token nếu gửi thành công — tránh khoá tài khoản vĩnh viễn khi Gmail SMTP lỗi.
- `AuthService.authenticate` chặn đăng nhập khi còn token xác thực chưa dùng/chưa hết hạn (24 giờ); `XacThucEmailServlet` (`/xac-thuc-email`) tiêu thụ token, redirect về `/login` (tái dùng alert có sẵn, không JSP mới).
- `EmailVerificationDAO`/`EmailVerificationDAOImpl`, `database/petcare.sql` (bảng + 2 procedure độc lập, không đụng `TaiKhoan`/procedure cũ; người dùng xác nhận xác thực email đã có trên DB ngày 22/11/2026). `hasPendingVerification` fail-open (không throw) nếu DB/migration chưa sẵn sàng.
- Test mới: 6 test trong `AuthServiceTest`. Maven 93 test: 90 đạt, 3 tích hợp bỏ qua; build WAR đạt.
- Chi tiết và giới hạn đã biết: docs/EMAIL_VERIFICATION.md.

## Thiết kế Email HTML đồng bộ nhận diện PetCare — 20/11/2026
- Tạo `EmailTemplateUtil` trong `com.petcare.utils`: sinh HTML email tương thích chuẩn client (Gmail, Outlook, Apple Mail) dạng card bo góc 18px, đổ bóng mềm và viền `#C5ECE0`.
- Đồng bộ nhận diện thương hiệu từ UI web (`login.css`): Header gradient Forest Green `#075C45` sang Emerald `#008F68`, huy hiệu chân chó `🐾 PetCare`, subtitle `Pet Spa & Grooming Lounge`, nút CTA gradient xanh nổi bật, hộp cảnh báo thời hạn (24h xác thực, 15 phút đặt lại mật khẩu), link dự phòng fallback và footer chăm sóc khách hàng.
- `AuthService` chuyển sang dùng `EmailTemplateUtil.buildEmailVerificationHtml` và `EmailTemplateUtil.buildPasswordResetHtml`, tích hợp sẵn HTML entity escaping chống chèn mã độc.
- Test mới: 6 test trong `EmailTemplateUtilTest`. Toàn bộ test suite: 99 test (96 đạt, 3 tích hợp bỏ qua); đóng gói WAR đạt.

## Làm đẹp giao diện hồ sơ người dùng — 21/11/2026
- Thiết kế lại `src/main/webapp/profile.jsp` và `src/main/webapp/assets/css/profile.css` (`?v=2`, đồng bộ `home.css?v=16`), giữ nguyên backend `ProfileServlet` và toàn bộ contract form (`action=updateProfile`, `action=changePassword`, `data-user-id`, escape `fn:escapeXml`).
- Bố cục mới: thẻ định danh dạng cover + avatar nổi (đổi tông màu tự động theo vai trò CUSTOMER/STAFF/ADMIN), workspace 2 cột (cột trái tổng quan 2x2 Bento + bé cưng/lối tắt vai trò + trạng thái phiên; cột phải form 2 cột gọn gàng có trạng thái chưa lưu/hoàn tác và bộ kiểm tra 4 tiêu chí mật khẩu trực tiếp), khu tiện ích phân theo vai trò (sửa lỗi trùng thẻ "Thanh toán lịch hẹn" ở bản cũ, đồng bộ dropdown header cho đủ 3 vai trò).
- Đã kiểm tra cân bằng thẻ JSTL/SVG và kiểm thử trực quan qua preview cục bộ (0px tràn ngang tại 1440px, 847px, 390px; test đủ tương tác form/mật khẩu/đóng thông báo; 0 lỗi console). Không sửa backend Java hay DB.

## Nâng cấp giao diện Đặt lịch & Cổng Khách hàng — 21/11/2026
- Nâng cấp `WEB-INF/includes/customerNav.jspf`, `assets/css/customer.css` (`?v=2`, cập nhật cache-bust trên 5 JSP khách hàng) và thiết kế lại `customer/datLich.jsp` đồng bộ với bảng màu Botanical Atelier của `/profile`.
- `datLich.jsp`: thêm hero banner kèm stepper 2 bước, khung nhắc thân thiện + nút chọn nhanh loài (`Chó`/`Mèo`) & nút submit chính rõ ràng khi chưa có thú cưng, thẻ xem trước 4 hình thức đặt lịch lấp khoảng trống, thẻ chọn nhanh bé cưng đồng bộ dropdown giữa 4 tab, 4 thẻ chọn chế độ đặt lịch trực quan, hộp ước tính lưu trú nổi bật, cột phải giờ mở cửa dạng badge + ca trực có avatar + thẻ lưu ý.
- Giữ nguyên backend `DatLichServlet` và toàn bộ contract form/option regex cho `scripts/smoke-test.ps1`. Đã kiểm tra cân bằng thẻ JSTL/HTML/SVG và kiểm thử trực quan ở 1440px & 390px cho cả 2 trạng thái (0 thú cưng & có thú cưng): 0px tràn ngang, 0 lỗi console.

## Tích hợp Cloudinary & Trình chỉnh sửa Avatar / Banner hồ sơ — 21/11/2026
- `CloudinaryUtil` (thuần JDK `HttpClient` + ký SHA-1, không cần thêm thư viện ngoài), `UserMediaDAO`/`UserMediaDAOImpl`, `ProfileMediaServlet` (`/profile/media`, `@MultipartConfig` 8 MB), mở rộng `Users`/`SessionUtil`/`ProfileServlet`/`LoginServlet` giữ nguyên bảo toàn media qua `AuthFilter`.
- `database/petcare.sql` (bảng `dbo.UserMedia` + 3 SP độc lập không đụng `dbo.TaiKhoan`, đã áp dụng trên `localhost\SQLEXPRESS`). Cấu hình Cloudinary đặt ở `application-local.properties` và SmartTomcat `.idea/workspace.xml` (đều git-ignored), mẫu ở `application.properties`.
- `assets/js/profile-media-editor.js` (`?v=2`), `assets/css/profile.css` (`?v=4`), `profile.jsp`, `customerNav.jspf`, `index.jsp`: nút đổi avatar & ảnh bìa kèm trình cắt ảnh chi tiết (kéo thả, cuộn chuột thu phóng, zoom 100–300%, xoay ±90° & xoay mịn ±45°, lật ngang/dọc, dịch chuyển từng px bằng nút/phím mũi tên, chỉnh độ sáng/tương phản, xem trước trực tiếp, khôi phục mặc định) và đồng bộ avatar lên thanh điều hướng.
- Kiểm thử: 5 test mới trong `CloudinaryUtilTest` (tổng 104 test: 101 đạt, 3 tích hợp bỏ qua; build WAR đạt), E2E upload ảnh thật lên Cloudinary `dut8qxmt` (CDN HTTP 200) + lưu/đọc `dbo.UserMedia` + dọn sạch ảnh test, và kiểm thử trực quan hộp thoại cắt Avatar/Banner trên trình duyệt.

## Bốn trang nhân viên theo Figma — 2026-11-28
- Đối chiếu 4 frame staff: 95:1320, 95:2320, 95:2752, 96:3291 trong file C1YfkM54eOBDw7S4SVdBa4; dùng skill figma-design-to-code.
- Sidebar xanh sáng/mint, đủ 4 menu; lọc lịch theo ngày/tìm kiếm/trạng thái, ghi chú sức khỏe; ca trực theo tuần/khoảng ngày kèm kỹ năng và giờ mở cửa; tóm tắt đơn quầy; tổng quan/list/history tiền mặt.
- StaffViewPolicy + 8 test mới; StaffWorkspaceDAO chỉ SELECT. Không đổi quyền hoặc nghiệp vụ ghi thanh toán. Số thu hôm nay là toàn hệ thống vì schema chưa ghi cashier/shift.
- Maven 112 test: 109 đạt, 3 tích hợp bỏ qua. 12 preview render và 16 tổ hợp responsive đạt; 4 truy vấn chỉ đọc chạy thành công. WAR build đạt; chưa deploy Tomcat chính.
- Chi tiết các phần triển khai, chỗ điều chỉnh theo backend và bằng chứng: docs/STAFF_FIGMA_IMPLEMENTATION.md.

## Đồng bộ giao diện Admin/Staff và hồ sơ — 2026-11-28
- workspace.css + workspaceBrand.jspf dùng chung màu xanh/mint, sidebar, font, logo, nút, input và menu responsive; nối vào 8 trang admin và 4 trang staff.
- profile.jsp dùng shell theo role ADMIN/STAFF, giữ CUSTOMER ở bố cục website. Hồ sơ nhân viên bỏ palette navy, menu Hồ sơ active; form/media contracts giữ nguyên.
- 15 render HTTP đạt; 42 kiểm tra responsive Admin/Staff tại 320/768/1440px không tràn. Đã thử mở/đóng modal ảnh, không gửi form hoặc ghi DB. Chi tiết/ảnh và giới hạn: docs/WORKSPACE_UI_UNIFICATION.md.

## Popup cho thêm/sửa — 2026-11-28
- workspace-dialog.js + workspace.css chuyển 5 form danh mục Admin, thêm/sửa/reset tài khoản và thêm thú cưng quầy thành native dialog; có X/Escape/backdrop, focus và giữ nội dung nhập.
- Form/token/action/name không clone hoặc đổi; tự mở đúng editor khi sửa hoặc báo lỗi. Không lưu mật khẩu vào context khôi phục lỗi.
- Kiểm tra browser 10 trường hợp 5 danh mục tại 320/1440px đạt; đã thử popup tài khoản, pet390px, tự mở khi lỗi và escape dữ liệu. Node syntax/build WAR/git diff check đạt. Chi tiết: docs/WORKSPACE_FORM_POPUPS.md.
