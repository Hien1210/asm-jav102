# PetCare (asm-jav102) — Tổng hợp hiện trạng dự án

## Xử lý xung đột merge `origin/GiaHung` vào `bao` — 17/12/2026

- Đã giải quyết 4 tệp xung đột khi merge `origin/GiaHung` (`16b8b84`) vào `bao` (`2da1b09`):
  - `src/main/java/com/petcare/daos/AdminOperationsDAO.java`: giữ điều kiện tìm kiếm chính xác `a.ma_lich_hen=?` (khớp `PublicIds.lookup`) và truy vấn thống kê `UNION ALL` gộp dịch vụ lẻ, `Lưu trú (phòng)` và `Combo: <tên>`.
  - `src/main/java/com/petcare/daos/PetDAOImpl.java`: giữ lọc `p.xoa_luc IS NULL` và thùng rác thú cưng qua `dbo.SetPetTrash` (`delete`, `restore`, `setTrash`), khớp interface `PetDAO`.
  - `src/main/java/com/petcare/daos/StaffWorkspaceDAO.java`: thay `pendingCash(Integer)` (không còn nơi gọi) bằng overload `charges(Integer, LocalDate, String)`.
  - `dalam.md`: giữ lại nội dung ghi chú của cả hai nhánh và loại bỏ toàn bộ dấu xung đột.
- Kiểm tra `git diff --check` sạch; chạy `mvn test` (OpenJDK 26, target release 17): 163 test chạy, 160 đạt, 3 test tích hợp opt-in bỏ qua, 0 lỗi/thất bại. Đã hoàn tất commit merge cục bộ trên nhánh `bao` (chưa push lên remote).

## Xử lý 4 mục trong 2.docx ngày 17/12/2026

Người dùng gửi `2.docx` với 4 yêu cầu (văn bản rút gọn, không dấu đầy đủ):
```
1 role staff đặt lịch tại quầy chỉ có dịch vụ ko có lưu chú
2 dư 1 nút xóa
3 set up lại thời hết hạn qr lên 10p
4 sai dữ liệu ngày 16 với 17 báo cáo thống kê phần thống dịch vụ ko hiện phòng lưu chú và các combo
```

1. **"Đặt lịch tại quầy (staff) chỉ có dịch vụ, không có lưu trú"** — xác nhận đúng và đã sửa. `DatLichTaiQuayServlet`/`WalkInBookingService` trước đây chỉ hỗ trợ `bookAtCounter` (một dịch vụ). Đã thêm:
   - `WalkInBookingService.bookBoardingAtCounter(customerId, petId, roomId, checkIn, checkOut)` — gọi `BookingService.bookBoarding` rồi tự xác nhận `CONFIRMED` ngay (giống `bookAtCounter`).
   - `DatLichTaiQuayServlet`: thêm `RoomDAO`, nạp `rooms` (danh sách phòng khả dụng) ở `loadServiceOptions`; tách `handleBookAndPay` thành `bookServiceAtCounter` (luồng cũ) và `bookBoardingAtCounter` (luồng mới), chọn theo tham số `bookingMode` (`service` mặc định hoặc `boarding`).
   - `staff/datLichTaiQuay.jsp`: bước 3 ("Dịch vụ & thu tiền") thêm 2 nút chuyển chế độ "Dịch vụ" / "Lưu trú (phòng)", mỗi chế độ là một `<form>` riêng (giống mẫu "Tìm khách"/"Thêm thú cưng" đã có), form lưu trú có chọn phòng (`roomId`), ngày nhận/trả phòng, phương thức thu tiền (CASH/ONLINE) y hệt luồng dịch vụ.
   - `assets/js/staff.js`: thêm JS thuần toggle hiển thị 2 panel (`#counter-panel-service` / `#counter-panel-boarding`) khi bấm nút chuyển chế độ.
   - Xác minh sống: đăng nhập `staff.demo@petcare.vn`, tạo khách test, đặt phòng lưu trú `STD-02` 20–22/12/2026, thu tiền mặt → tạo lịch #923532416 thành công, hiện đúng ở `/staff/luu-tru?date=2026-12-20`. Dọn dẹp: hủy lịch qua `/admin/lich-hen` (lý do "Đối soát dữ liệu test boarding tại quầy"), khóa tài khoản khách test qua `/admin/tai-khoan` (không có nút xóa tài khoản, chỉ có khóa).
2. **"Dư 1 nút xóa"** — **chưa xác định được vị trí**. Đã rà soát kỹ nhưng không tìm thấy nút "Xóa" trùng lặp ở: `admin/catalog.jsp` (mỗi dòng danh sách chỉ có đúng 1 nút Xóa), `serviceStaff.jsp` (phân công dịch vụ), `customer/quanLyThuCung.jsp` (nút xóa thú cưng dùng pattern progressive-enhancement `hidden` + JS unhide, không trùng), `customer/danhGia.jsp` (nút sửa có 2 cơ chế edit — modal + `<details>` fallback — nhưng JS đã ẩn fallback khi có JS, không phải nút xóa), các trang staff (`thuTienMat.jsp`, `quanLyLichHen.jsp`, `lichLamViec.jsp`, `luuTru.jsp`, `datLichTaiQuay.jsp`). Cần người dùng chỉ rõ trang/màn hình cụ thể để sửa tiếp.
3. **"Set up lại thời hết hạn QR lên 10 phút"** — **đã đúng sẵn, không cần sửa**. `application.properties` có `payos.link.timeout.seconds=600` và `PayOSClient.DEFAULT_LINK_TIMEOUT_SECONDS=600` (fallback), `application-local.properties` không override giá trị này. Đã xác minh sống: tạo lịch ONLINE qua `/staff/dat-lich-tai-quay`, trang QR (`/staff/qr-tai-quay`) hiện "Mã còn hiệu lực 597 giây" (~10 phút) ngay sau khi tạo — khớp cả `customer/thanhToan.jsp` (đã hiện "10 phút" khi `timeoutSeconds==600`) lẫn `staff/counterQr.jsp`/`counter-qr.js` (đếm ngược từ header `X-Expires` do server trả, không hard-code). Các ghi chú "60 giây" trong lịch sử dalam.md (15/12/2026) là bản cũ đã được thay bằng 600 giây ở lần cập nhật sau đó (16/12/2026); không còn tồn tại trong code nữa. Dọn dẹp: hủy lịch test #455986799 qua `/admin/lich-hen`, khóa tài khoản khách test.
4. **"Sai dữ liệu ngày 16/17, báo cáo không hiện phòng lưu trú và combo"** — xác nhận đúng và đã sửa phần gốc. `AdminOperationsDAO.report()` — truy vấn `services` (mục "Dịch vụ được đặt nhiều") trước đây chỉ `JOIN dbo.ChiTietLichHen` nên **bỏ sót hoàn toàn** lịch lưu trú (loại `BOARDING` không có dòng `ChiTietLichHen`) và không tách riêng combo (dịch vụ trong combo vẫn được đếm nhưng gộp chung vào từng dịch vụ thành phần, không có dòng tổng riêng cho combo). Đã sửa: query dùng `UNION ALL` 3 nguồn — dịch vụ lẻ (như cũ), lịch `BOARDING` (đếm số lịch, nhãn "Lưu trú (phòng)"), và từng combo theo `ma_goi_dich_vu` (nhãn "Combo: <tên>") — rồi lấy `TOP(10)` theo `uses` giảm dần. `AdminReport`/`reports.jsp` không đổi (vẫn dùng `name`/`uses`). Xác minh sống: `/admin/bao-cao?from=2026-12-14&to=2026-12-17` trước khi sửa mục "Dịch vụ được đặt nhiều" không có dòng lưu trú nào dù `/staff/luu-tru` có nhiều lịch lưu trú ngày 16–17/12; sau khi sửa, mục này hiện "Lưu trú (phòng): 6" đứng đầu danh sách. Về "sai dữ liệu ngày 16/17": không có cơ sở độc lập để xác nhận số liệu tổng theo ngày (`ngay_tao`, `thanh_toan_luc`) bị sai — khả năng cao người dùng thấy bất thường chính là do thiếu lưu trú/combo ở mục thống kê dịch vụ nói trên (nhiều lịch lưu trú rơi vào đúng 16–17/12), nay đã khắc phục cùng gốc. Nếu sau khi dùng bản sửa vẫn thấy số liệu theo ngày sai, cần người dùng cung cấp ví dụ cụ thể (số liệu kỳ vọng vs. số liệu hiện tại) để điều tra tiếp.

Build + test: `mvn compile`/`test-compile` sạch, `mvn test` → 163 test: 160 đạt, 3 tích hợp opt-in bỏ qua (cần DB QA sống), 0 lỗi/thất bại. `mvn package -DskipTests` build WAR thành công. Đã test sống qua Tomcat đang chạy (reload qua chạm `web.xml`), dọn sạch toàn bộ dữ liệu test (hủy lịch hẹn, khóa tài khoản khách thử).

## Xử lý 4 mục trong 1.docx mới ngày 16/12/2026

Người dùng gửi `1.docx` với 4 yêu cầu. Mục 1, 3, 4 đã có sẵn thay đổi chưa commit từ trước trong working tree (đối chiếu qua `git status`/`git diff` đầu phiên); phiên này xác minh lại và làm nốt mục 2.

1. **"Thanh toán online phải duyệt thẳng luôn"** — đã có sẵn: `PaymentDAOImpl.setStatus` khi đóng giao dịch `ONLINE` thành `PAID` sẽ tự kiểm tra tổng đã thu đủ rồi gọi `dbo.SetAppointmentStatus` chuyển lịch hẹn từ `PENDING` sang `CONFIRMED` ngay trong cùng transaction (không cần nhân viên duyệt tay). `PayOSClient.getPaymentStatus` cũng đối soát số tiền PayOS trả về (`amount`/`amountPaid`/`amountRemaining`) trước khi coi là `PAID`, tránh lệch số tiền.
2. **"Tạo thông báo làm việc khi có dịch vụ hay lịch làm"** — làm mới trong phiên này:
   - `AdminCatalogServlet.doPost` (module `SHIFTS`): sau khi lưu ca làm việc thành công, đẩy realtime tới đúng nhân viên được xếp ca qua `NotificationEndpoint.notifyUser(...)` (nội dung: ngày + giờ ca). Best-effort, bọc try/catch riêng để không ảnh hưởng việc lưu ca đã thành công.
   - `ServiceStaffServlet.doPost`: khi ADMIN (không phải nhân viên tự nhận) bấm "Phân công" ở `/admin/phan-cong`, đẩy realtime tới đúng nhân viên được phân công, kèm tên dịch vụ (tra qua `ServiceDAOImpl.findById`).
   - Thêm `assets/js/notifications.js` (script toast WebSocket có sẵn, trước đây chỉ gắn ở các trang khách hàng) vào 6 trang nhân viên: `quanLyLichHen.jsp`, `lichLamViec.jsp`, `luuTru.jsp`, `thuTienMat.jsp`, `datLichTaiQuay.jsp`, `serviceStaff.jsp` (dùng chung `/staff/dich-vu` và `/admin/phan-cong`) — trước đó các trang này không có `data-authenticated`/`data-ctx` nên không kết nối WebSocket, nhân viên không nhận được bất kỳ toast nào kể cả các loại `new_booking`/`new_payment` broadcast sẵn có.
   - **Không** persist vào `dbo.ThongBao` và **không** mở `/customer/thong-bao` cho vai trò STAFF: trang đó dùng giao diện/điều hướng dành riêng cho khách hàng (`customerNav.jspf`, badge "Khách hàng"), tái dùng nguyên trạng cho nhân viên sẽ sai giao diện khu vực nhân viên (đã cố tình làm khác biệt trước đây — xem mục "Đổi giao diện khu vực nhân viên..." bên dưới). Đây là thông báo realtime tức thời (giống hệt cách `new_booking`/`new_payment` đã hoạt động từ trước), không có hộp thư lưu lại nếu nhân viên đang đóng trình duyệt lúc được phân công.
   - **Đã kiểm thử qua trình duyệt thật + HTTP song song**: mở tab trình duyệt đăng nhập `staff.demo@petcare.vn` tại `/staff/lich-lam-viec` (giữ WebSocket mở), dùng `curl` một phiên khác đăng nhập `admin.web@petcare.vn` rồi gọi thật `POST /admin/ca-lam-viec` (xếp ca 25/12/2026 14:00-15:00) và `POST /admin/phan-cong` (phân công dịch vụ "test2") cho `staff.demo` — toast "Ca làm việc mới" và "Dịch vụ mới được phân công" xuất hiện đúng ngay trên tab trình duyệt của nhân viên. Đã dọn sạch: xóa ca thử (`action=delete`) và gỡ phân công thử (`action=remove`) ngay sau khi xác minh, không để lại dữ liệu test trên DB dùng chung.
3. **"Thêm tra cứu thanh toán online"** — đã có sẵn: `/staff/thu-tien` có form lọc theo ngày đối soát, tên/SĐT khách, mã lịch (mọi ngày) và trạng thái (Đang chờ/Đã nhận/Thất bại-đã hủy); `StaffWorkspaceDAO.charges(...)` nhận thêm `term`/`state` để lọc.
4. **"Tạo xuất hóa đơn"** — đã có sẵn: `StaffInvoiceServlet` mới (`/staff/hoa-don`) tái dùng `customer/hoaDon.jsp` (thêm cờ `staffInvoice` để ẩn nav khách hàng, đổi link quay lại/tải PDF) và `InvoicePdf` có sẵn; đã gắn link "Xem / In hóa đơn" ở `quanLyLichHen.jsp` và `thuTienMat.jsp` (cả 3 bảng: chờ thu, lịch sử tiền mặt, chuyển khoản PayOS).

**Kiểm chứng toàn bộ**: `mvn compile`/`test-compile` sạch; `mvn test` **163 test: 160 đạt, 3 tích hợp opt-in bỏ qua, 0 lỗi**; `mvn package` đóng gói WAR thành công. Chưa commit các thay đổi.

## Lịch làm việc, quầy và phòng lưu trú (16/12/2026)

- Đã khôi phục tên hiển thị của một khách hàng bị đổi khi tra cứu tại quầy và xác minh lại trong PetCare. Chỉ cập nhật trường ho_ten.

- Khách gửi yêu cầu sẽ thấy trạng thái chờ xác nhận. Nhân viên phụ trách riêng lịch có thể xác nhận, check-in, bắt đầu và hoàn thành. Ba bước cuối kiểm tra ngày hẹn theo giờ Việt Nam. Lịch nhiều nhân viên do quản trị viên cập nhật. Mở chi tiết ca để xem từng dịch vụ và đi tới lịch trong ngày.
- Tra số điện thoại chỉ đọc hồ sơ. Chọn tạo mới yêu cầu mật khẩu của khách từ 8 ký tự và tối đa 72 byte, lưu bằng BCrypt. Không đổi tên hoặc đặt lại mật khẩu của người dùng cũ.
- Thanh toán tại quầy lọc yêu cầu đang chờ theo ngày bắt đầu dịch vụ hoặc nhận phòng, khoản đã thu theo ngày trả tiền. Tra mã lịch để xem yêu cầu của lịch đó xuyên ngày. Lịch sử tiền mặt dùng STT. Kiểm tra PayOS dùng trạng thái do cổng trả về.
- Phòng lưu trú cho nhân viên hiển thị theo ngày, hỗ trợ xác nhận, nhận phòng ngày đến và trả phòng. Lỗi 51013 tra lịch dịch vụ trùng theo chủ và bé, hiện tên dịch vụ, mã công khai, giờ bắt đầu và kết thúc. Kiểm tra trước khi gửi và xử lý lại nếu SQL từ chối.
- Dùng cấu trúc SQL hiện tại. Maven đóng gói thành công, 160 bài đạt và 3 bỏ qua. Kiểm tra HTTP bằng tài khoản nhân viên thử, không chốt tiền hoặc thay đổi lịch thật.

## Mã công khai cho URL và biểu mẫu (16/12/2026)

- PublicIds cấp mã ngẫu nhiên 9 chữ số theo loại đối tượng. PublicIdFilter đổi mã về khóa nội bộ trên /customer/*, /staff/* và /admin/* trước khi xử lý. Controller vẫn phải kiểm tra quyền và chủ sở hữu. Mã sai loại hoặc chưa cấp trả HTTP 400. Mở lại danh sách để lấy liên kết mới.
- URL, trường ẩn, lựa chọn dịch vụ và nhân viên, tên trường combo, dữ liệu phòng trống, lịch bận, hóa đơn và tra cứu tại quầy dùng mã công khai. STT chỉ dùng để đọc danh sách.
- Bản chạy một máy lưu ánh xạ trong thư mục home của tài khoản Tomcat tại .petcare/refs-v1.tsv. Cấu hình đường dẫn tuyệt đối bằng -Dpetcare.refs nếu cần. Chỉ cho tài khoản ứng dụng truy cập và sao lưu tệp cùng CSDL. Không xóa, đưa lên Git hoặc để trong webroot. Phải chuyển cùng tệp khi đổi máy hoặc tài khoản chạy. Nhiều máy cần kho ánh xạ chung.
- PayOS dùng mã riêng cho đơn mới. Đường dẫn trả về dùng ID cũ không còn hợp lệ, có thể kiểm tra trạng thái giao dịch cũ từ trang Thanh toán. Không dùng mã công khai làm bằng chứng đã thanh toán.
- Maven dùng target/test-refs.tsv riêng. Kiểm tra mã đúng loại, ID cũ, cặp dịch vụ và nhân viên, combo, tìm kiếm và chuyển hướng.

## Hiển thị STT thay mã nội bộ

Bảng tài khoản và danh mục quản trị dùng STT theo danh sách đang lọc. Ẩn mã nội bộ trên hồ sơ, menu tài khoản, thẻ thú cưng, thùng rác, phân công, đánh giá và thông báo. WebSocket chỉ cần cờ đăng nhập. Giữ mã lịch và giao dịch để tra cứu, đối soát. URL, giá trị biểu mẫu và thao tác sửa/xóa vẫn dùng khóa thật, STT không dùng để truy vấn. Maven đạt 153, bỏ qua 3. Tomcat thử 9 JSP trả 200, Chrome xác nhận STT 1,2 → 1 → 1,2 và không hiện ID mẫu. Đã khởi động lại Tomcat cổng 8080.

## Thông báo phân biệt trùng bé và trùng phòng

Tra cứu lịch theo tài khoản và thú cưng, hiển thị lịch trùng đầu tiên với tên bé, mã lịch, trạng thái, phòng, ngày nhận/trả và liên kết xem lịch. Nếu chỉ phòng bận thì gợi ý phòng khác. Đã khởi động lại Tomcat và kiểm tra phản hồi thật cho lịch #54, Chrome thử liên kết và đổi ngày với dữ liệu mẫu. Maven đạt 153, bỏ qua 3. Không tạo hay hủy lịch.

## Thử BC-DEMO ngày 18–19/12/2026 trên web

Đăng nhập tài khoản khách thử của dự án, chỉ có bé h (#7). Trang đặt phòng trả PET_BUSY ở bước kiểm tra trước khi gửi. SQL xác nhận lịch #54 đang chờ tại STD-01 cùng ngày, tiếp sau #51 và #53. Không tạo, hủy hoặc thanh toán lịch. Chưa kiểm tra được bé Lucky trong ảnh.

## Kiểm tra lại cảnh báo trùng ngày lưu trú 16/12/2026

Khi đổi ngày, phòng hoặc bé, bỏ cảnh báo của lần đặt phòng trước và cập nhật phòng trống. Nếu ngày trả không còn sau ngày nhận, tự chuyển sang ngày kế tiếp. Trong lúc tra cứu khóa chọn phòng và nút xác nhận. Truy vấn thật ghi nhận BC-DEMO bận 17–18/12 và trống 18–19/12. Chrome trên trang JSP thử với phản hồi mô phỏng xác nhận đổi ngày, bỏ thông báo cũ, chọn lại được phòng và mở nút xác nhận. Không tạo hoặc hủy lịch.

## Khởi động và kiểm tra QR tại quầy 16/12/2026

Tomcat đã dừng trước khi kiểm tra. Khởi động nền trên cổng 8080 với CATALINA_BASE của dự án, trang đăng nhập trả 200. Tài khoản mẫu bị từ chối nên chưa xác minh trong phiên nhân viên thật. Tomcat thử riêng và Chrome hiển thị đúng nút Đặt lịch và tạo QR PayOS, không còn nhập mã. 19 kiểm thử đạt, kiểm tra phản hồi PAID giả lập và cấu hình 600 giây. Không tạo lịch hay thu tiền thật.

## Kiểm tra màn hình thu tiền cũ tại quầy

JSP đã biên dịch trong work và bản đóng gói cũ còn ô mã giao dịch thủ công. Đã đóng gói lại target/petcare.war và xác minh có CounterQrServlet, lựa chọn Quét QR PayOS và không còn ô counter-transactionRef. Chưa khởi động lại Tomcat đang dùng.

## Rà soát 7 mục trong 1.docx ngày 16/12/2026

- Tài khoản STAFF hoạt động có liên kết Phân công dịch vụ theo mã nhân viên. Giữ luồng nhân viên tự nhận, quản trị xếp ca và chọn giờ theo lịch trống. Không tự gán dịch vụ.
- Khách chọn ngày lưu trú trước khi chọn phòng. Lọc phòng có lịch giao nhau và chặn riêng trường hợp bé đã có lịch. Khi chọn giờ dịch vụ, lọc nhân viên bận theo khoảng thực hiện, kiểm tra lại mỗi 30 giây khi trang mở. Hôm nay chưa chọn giờ thì xét thời điểm hiện tại. Cơ sở dữ liệu vẫn kiểm tra lần cuối khi lưu.
- Thời hạn mặc định QR mới cho khách và quầy là 600 giây. Không tạo giao dịch PayOS thật.
- Đã chạy database/petcare_pet_trash.sql trên PetCare. Khách xóa hồ sơ chưa có lịch hẹn sau xác nhận, khôi phục trong Hồ sơ & Mật khẩu. Giữ mã cũ. Không phục hồi được dữ liệu đã xóa vĩnh viễn trước thay đổi này.
- Maven 152 đạt, 3 bỏ qua. Tomcat thử 9 JSP trả 200. Đọc lịch thật xác nhận phòng và nhân viên bận. Chrome kiểm tra hộp thoại và mô phỏng lọc phòng, nhân viên, trùng lịch. Thử xóa và khôi phục trong giao dịch SQL hoàn tác.

## Phân công dịch vụ và chọn giờ ngày 16/12/2026

- Quản trị viên vào Phân công dịch vụ để gán hoặc gỡ nhân viên. Khóa ngoại giữ phân công đã gắn với lịch sử. Nhân viên chỉ nhận dịch vụ cho chính mình trong Dịch vụ của tôi. Ca làm được xếp riêng.
- Đã cài `database/petcare_service_staff.sql` trên PetCare. Thử phân công và nhận trùng trong transaction rồi rollback, không giữ phân công thử. Test và test2 chưa được gán người thực hiện.
- Trang khách đặt lẻ, từng dòng nhiều dịch vụ và đặt tại quầy có gợi ý 7 ngày từ ngày chọn, cách 15 phút, theo thời lượng, giờ mở cửa, ca và lịch bận của bé hoặc nhân viên. Khi lưu vẫn kiểm tra lại, kể cả xung đột giữa các dòng mới. Combo và lưu trú giữ luồng riêng.
- Maven đạt 152, bỏ qua 3. Tomcat thử nghiệm trả HTTP 200 trên 5 JSP. Đã kiểm tra SQL với ca có giờ trống và ca không đủ thời lượng, Chrome chọn ngày giờ bằng dữ liệu mẫu. Chưa đặt lịch thật.

## Cập nhật cấu hình PayOS ngày 16/12/2026

Đã bổ sung ba khóa trong application-local.properties được Git bỏ qua. JVM mới kiểm tra qua ConfigUtil đọc đủ ba giá trị đúng định dạng. Cần khởi động lại Tomcat để nạp cấu hình. Chưa gọi PayOS hoặc thay đổi giao dịch.

## Thanh toán khách hàng ngày 16/12/2026

Thiếu cả ba khóa PayOS trong cấu hình local và môi trường kiểm tra. ThanhToanServlet kiểm tra cấu hình trước khi tạo giao dịch ONLINE để tránh ghi thêm giao dịch chờ. Không thay đổi giao dịch cũ. Chưa xác minh được trạng thái thực tế của giao dịch #21 tại PayOS.

## QR PayOS tại quầy ngày 16/12/2026

Ở bước 3 chọn Quét QR PayOS thay cho nhập mã chuyển khoản thủ công. Tiền mặt vẫn xác nhận trực tiếp. Cần khai báo `payos.client.id`, `payos.api.key`, `payos.checksum.key` trong application-local.properties và khởi động lại Tomcat. Thiếu khóa sẽ dừng trước khi đặt lịch QR.

Lịch đã xác nhận vẫn được giữ nếu QR hết hạn. Giữ màn hình mở để kiểm tra mỗi 4 giây, khi lỗi mạng kiểm tra lại sau 8 giây. Chỉ tạo mã mới khi giao dịch trước đã đóng. Đây là kiểm tra theo phiên, chưa có webhook chạy nền khi đóng trang. Không cần migration. Maven có 148 kiểm thử đạt và 3 bỏ qua. Chrome headless kiểm tra hiển thị, ẩn QR và báo thành công với phản hồi giả lập. Chưa thử PayOS thật.

## Sửa lỗi 404 tại quầy ngày 16/12/2026

Log Tomcat ghi nhận DatLichTaiQuayServlet và ProfileServlet không khởi tạo được khi thiếu cấu hình PayOS. PayOSClient chỉ tạo SDK ở lần gọi thanh toán trực tuyến đầu tiên. Đã thêm kiểm thử khởi tạo cả hai servlet. Maven chạy 149 kiểm thử, 146 đạt và 3 bỏ qua. Cần khởi động lại Tomcat để nạp servlet. Chưa thử đặt lịch thật.

## Trang chủ khách hàng ngày 16/12/2026

Sau đăng nhập, logo và nút Trang chủ của khách hàng dẫn tới `/customer/dat-lich`. StaffHomeRedirectFilter chuyển phiên CUSTOMER khỏi trang chủ công khai. index.jsp tải lại khi được khôi phục từ bộ nhớ lịch sử để kiểm tra phiên. LoginServletTest và AuthFilterTest đạt 5/5. Chưa thử trực tiếp trên trình duyệt.

## Quyền petcare_backend trên PetCare dùng chung ngày 16/12/2026

Đăng nhập qua `bunnny.tail1f20d2.ts.net,1433` trả về `DESKTOP-VO3JCGJ\SQLEXPRESS`, trùng tên instance local. Tài khoản thuộc petcare_admin_app, có EXECUTE trên cả 10 thủ tục AdminSave/AdminDelete và AdminSetComboServices. AdminSaveCaLamViec không trả về object_id. Có SELECT trên CaLamViec và TaiKhoan, không có INSERT/UPDATE/DELETE trực tiếp trên hai bảng, không có CREATE PROCEDURE hay db_owner. Chỉ đọc metadata, không thực thi ghi hoặc đổi quyền.

## Sửa lỗi 2812 khi thêm ca ngày 16/12/2026

AdminCatalogDAO dùng AdminModule.getProcedureSuffix() cho AdminSave và AdminDelete ở cả 5 màn hình. Bảng CaLamViec dùng thủ tục AdminSaveShifts và AdminDeleteShifts. Đã xác nhận đủ 10 thủ tục trên PetCare local. 11 kiểm thử module và servlet đạt, 1 kiểm thử tích hợp bị bỏ qua. Bộ test đầy đủ gặp 3 lỗi PaymentServiceTest do thiếu cấu hình PayOS. Cần nạp lại ứng dụng Tomcat để dùng mã mới.

## Dọn database local ngày 16/12/2026

Đã kiểm tra số bảng, số dòng và xác nhận không có phiên kết nối trên 10 bản tạm liệt kê bên dưới. Đã xóa đúng 10 bản theo tên trên SQLEXPRESS. Kiểm tra sau khi xóa chỉ còn `PetCare` trong nhóm này, ONLINE với 17 bảng.

## Đối chiếu database local ngày 16/12/2026

Ngoài `PetCare`, SQLEXPRESS có 5 bản `PetCare_ViQa_*` tạo tối 15/12, 2 bản Verify tạo 10/12 và 3 bản Test, TestLite, SchemaCheck tạo 06–07/11. Tên và thời điểm phù hợp với hoạt động kiểm thử. Chưa xác định người tạo hay kiểm tra dữ liệu bên trong. Không xóa database nào.

## Kiểm tra lỗi kết nối SQL Server 26 — 16/12/2026

- Kết nối thành công tới PetCare trên `localhost\SQLEXPRESS` bằng Windows Authentication. Máy chủ dùng chung `bunnny.tail1f20d2.ts.net,1433` phản hồi TCP. Ảnh lỗi không hiển thị tên máy chủ đã nhập.

## Thử chạy migration `petcare_customer_enhancements.sql` lên DB dùng chung — 16/12/2026

Theo yêu cầu người dùng: "Có, chạy migration lên DB dùng chung đi".

- Chạy bằng `sqlcmd -S bunnny.tail1f20d2.ts.net,1433 -d PetCare -U petcare_backend ... -i database/petcare_customer_enhancements.sql` (thông tin lấy từ `application-local.properties`) → **thất bại**: `Msg 262, Level 14 ... CREATE TABLE permission denied in database 'PetCare'`.
- Đúng với tiền lệ đã ghi nhận nhiều lần trong file này (`petcare_password_reset.sql`, `petcare_email_verification.sql`...): tài khoản ứng dụng `petcare_backend` không có quyền DDL (`CREATE TABLE`/`CREATE PROCEDURE`) trên DB dùng chung — chỉ có quyền `EXECUTE`/`SELECT` qua các procedure đã cấp sẵn.
- **Chưa tự thử tài khoản khác hay xin thêm quyền** — theo đúng nguyên tắc đã áp dụng xuyên suốt dự án. **Việc cần làm (cần người có quyền `db_owner`/`sysadmin` trên `bunnny.tail1f20d2.ts.net`):** tự đăng nhập SSMS hoặc chạy:
  ```
  sqlcmd -S "bunnny.tail1f20d2.ts.net,1433" -d PetCare -U <tai_khoan_db_owner> -P "<mat_khau>" -N -C -b -f 65001 -i database\petcare_customer_enhancements.sql
  ```
  Sau khi chạy xong, xác minh qua UI: đăng nhập khách `hungpgty00316@gmail.com`, vào `/customer/thong-bao`, bấm "Đánh dấu đã đọc"/"Ghim" không còn báo lỗi `Could not find stored procedure`.

### Cập nhật — người dùng đã tự chạy migration xong (16/12/2026)

- Người dùng tự chạy `database/petcare_customer_enhancements.sql` bằng tài khoản có quyền DDL trên DB dùng chung (Claude Code không nhập mật khẩu — đúng nguyên tắc không tự ý xử lý thông tin đăng nhập DB của người dùng).
- **Đã xác minh qua UI thật**: đăng nhập khách `hungpgty00316@gmail.com`, vào `/customer/thong-bao`:
  - Bấm "Đánh dấu đã đọc" trên thông báo #14 → thông báo "Đã đánh dấu thông báo #14 là đã đọc", bộ đếm "Chưa đọc" giảm 13→12. `SetNotificationReadState` hoạt động đúng.
  - Bấm "Ghim" trên cùng thông báo #14 → thông báo "Đã cập nhật trạng thái ghim cho thông báo #14", bộ đếm "đã ghim" 0→1. `ToggleNotificationPin` hoạt động đúng.
- Kết luận: migration đã áp dụng thành công trên DB chia sẻ, module Thông báo (đọc/ghim/xóa/cài đặt) hoạt động đầy đủ.

## Kiểm thử hồi quy sau merge `origin/Thanhhien` — 16/12/2026

Theo yêu cầu người dùng: "thực hiện kiểm thử hồi quy" sau khi merge `origin/Thanhhien` vào `GiaHung` (commit `eea3a14`).

- **`mvn test`**: 147 test, 144 đạt, 3 lỗi (gap môi trường có sẵn từ trước, không do merge gây ra — `PaymentServiceTest` cần `payos.client.id`/`payos.api.key`/`payos.checksum.key` thật trong `application-local.properties`, không có ở máy này), 3 bỏ qua (tích hợp).
- **Phát hiện 1 lỗi merge nghiêm trọng (đã sửa)**: `ThuCungKhachHangServlet.java` (mới, từ Thanhhien) và `ThuCungServlet.java` (cũ, có sẵn trên `GiaHung`) cùng map `@WebServlet` vào `/customer/thu-cung` → Tomcat báo lỗi `IllegalArgumentException` khi khởi động/reload context, **sập toàn bộ ứng dụng** (mọi trang đều lỗi, không riêng trang thú cưng). Đã xác minh `ThuCungKhachHangServlet` là bản nâng cấp (PRG pattern chống submit lại, flash message qua session, lưu nháp khi lỗi, thêm thống kê chó/mèo/ghi chú sức khỏe/tổng lịch mà `customer/quanLyThuCung.jsp` đã nâng cấp để đọc) nên đã **xóa `ThuCungServlet.java`** (bản cũ trùng lặp, không còn nơi nào tham chiếu). Xác nhận qua UI thật: `/customer/thu-cung` tải đúng, có đủ 4 thẻ thống kê mới.
- **Phát hiện 1 gap cần người dùng xác nhận (chưa tự xử lý)**: migration `database/petcare_customer_enhancements.sql` (đã dịch sang tiếng Việt khi gộp merge) **chưa được chạy trên DB thật** — bấm "Đánh dấu đã đọc"/"Ghim" trên `/customer/thong-bao` báo lỗi `Could not find stored procedure 'dbo.SetNotificationReadState'`. Cần người dùng xác nhận trước khi chạy file này trên DB dùng chung (`bunnny.tail1f20d2.ts.net`), vì đây là thay đổi schema trên CSDL sống.
- **Gap môi trường có sẵn (không phải lỗi merge)**: `/customer/thanh-toan` lỗi 500 toàn trang (`PaymentService`→`PayOSClient` ném `IllegalStateException` ngay khi khởi tạo servlet) vì thiếu cấu hình PayOS thật trong `application-local.properties` ở máy này — đúng với ghi chú "thanh toán online ở mức mô phỏng" đã có từ trước.
- **Đã kiểm thử tay qua UI thật** (Tomcat 10.1.54 chạy sẵn tại `localhost:8080`, reload qua watched-resource `WEB-INF/web.xml`): đăng nhập admin (`admin.web@petcare.vn`) và khách (`hungpgty00316@gmail.com`) OK; trang Báo cáo hệ thống (donut/cột/phân kỳ, click-dim slice) vẫn đúng, không tái phát lỗi outline vuông; trang Lịch hẹn của tôi (KPI bấm lọc nhanh, thanh tiến độ vòng đời 4 bước, chi tiết phòng lưu trú) đúng theo đã gộp; trang Đánh giá dịch vụ tải đúng (`dbo.Reviews`); trang Thông báo tải đúng sau khi sửa lỗi servlet (13 thông báo, đúng bộ đếm theo loại).

## Merge `origin/Thanhhien` vào `GiaHung` — 16/12/2026

Theo yêu cầu người dùng: "cập nhật code bên nhánh của thanhhien" → chọn hướng lấy code mới nhất từ `Thanhhien` về `GiaHung` (xác nhận merge 106 file, ~13.400 dòng thêm: PayOS, hóa đơn PDF, tìm kiếm lịch hẹn, OTP email, hộp thư thông báo tương tác, CSRF filter, sinh ca trực tự động).

- **Ràng buộc nền tảng đã xác nhận với người dùng**: database thật đã đổi tên tiếng Việt (`TaiKhoan`, `ThuCung`, `DichVu`, `GoiDichVu`, `LichHen`, `ThanhToan`, `ThongBao`, `MaXacThuc`... — xem `database/petcare_rename_tables_vi.sql`/`petcare_rename_columns_vi.sql`). Mọi code/SQL mới từ `Thanhhien` (vốn viết theo tên bảng/cột tiếng Anh cũ) đã được dịch sang tên tiếng Việt khi giải quyết conflict, trừ 2 bảng phụ trợ hoàn toàn mới (`dbo.NotificationStates`, `dbo.UserNotificationPrefs`, theo tiền lệ `BoardingDetails` giữ tên tiếng Anh) nhưng toàn bộ cột bên trong vẫn đặt tên tiếng Việt.
- **File SQL viết lại hoàn toàn**: `database/petcare_customer_enhancements.sql` — dịch toàn bộ migration hộp thư thông báo (đọc/ghim/xóa, tùy chọn thông báo), sửa/xóa đánh giá (`dbo.Reviews`), sinh ca trực tự động (`EnsureRollingStaffShifts`) sang tên bảng/cột tiếng Việt; giữ nguyên tên stored procedure và tên tham số để không phải sửa thêm Java.
- **2 lỗi tiềm ẩn phát hiện và sửa khi gỡ conflict** (không phải do lần merge này gây ra, mà là mảnh ghép còn sót từ lần merge trước đó chưa hoàn tất):
  - `AdminOperationsDAO.invoices()`: SELECT/JOIN-ON/`ResultSet.getXxx` dùng tên cột tiếng Anh cũ trong khi FROM/JOIN đã dùng tên bảng tiếng Việt → lỗi "invalid column name" khi chạy. Viết lại toàn bộ câu SQL và các `rs.getXxx(...)` tương ứng sang tiếng Việt.
  - `NotificationDAOImpl.findByUser()`: nhánh HEAD gọi `mapRow(rs)` 1 tham số trong khi phương thức thực tế trong file là `mapRow(rs, withState)` 2 tham số → lỗi biên dịch. Đã chuyển sang theo cấu trúc 2 tham số của nhánh Thanhhien, dịch SQL sang tiếng Việt.
  - `PasswordResetDAOImpl.consumeOtp()`: nhánh HEAD khai báo biến `userId` trùng tên tham số (lỗi biên dịch) và trả về sai kiểu (`Integer` thay vì `boolean` theo interface `PasswordResetDAO`). Giữ lại cách giải quyết của nhánh Thanhhien (`return cs.getBoolean(3)`).
  - `EmailVerificationDAOImpl`: tương tự, loại bỏ phương thức `consumeToken(String)` là mã thừa/hỏng (gọi `Types.INTEGER` không import, không có trong interface, không nơi nào gọi).
- **UI**: với các JSP có 2 phiên bản khác biệt lớn (`lichHenDanhSach.jsp`, `thanhToan.jsp`), chọn giữ bản giàu tính năng hơn của Thanhhien (KPI card bấm lọc nhanh, thanh tiến độ vòng đời lịch hẹn, callout nhắc thanh toán/đánh giá) vì phần code servlet đã nạp đủ các thuộc tính cần thiết; với `reports.jsp`/`appointments.jsp`/`hoaDon.jsp`/`profile.jsp` chỉ khác phần đầu trang (loading-skeleton, cache-bust CSS) thì gộp cả hai.
- `pom.xml`: xoá 2 dependency bị khai báo trùng (`com.itextpdf:itextpdf`, `org.apache.poi:poi-ooxml`) do cả hai nhánh cùng thêm.
- **Kiểm chứng**: `mvn compile` sạch; `mvn test` 147 test — 144 đạt, 3 lỗi do thiếu cấu hình PayOS cục bộ (`application-local.properties`, môi trường, không phải do merge), 3 bỏ qua (tích hợp).

## Đổi trang Báo cáo hệ thống sang biểu đồ — 15/12/2026

Theo yêu cầu người dùng: "sửa lại trang Báo cáo hệ thống thành các biểu đồ cho báo cáo". Chỉ đổi cách trình bày, không đổi số liệu/servlet/DAO.

- `src/main/webapp/WEB-INF/views/admin/reports.jsp`:
  - "Trạng thái lịch tạo trong kỳ" và "Dịch vụ được đặt nhiều": đổi từ bảng số sang biểu đồ cột ngang (nhãn + thanh màu + số), tỷ lệ theo giá trị lớn nhất trong nhóm.
  - "So sánh với kỳ trước": đổi từ bảng 4 cột sang lưới thẻ biểu đồ, mỗi chỉ số 1 thẻ với 2 thanh ngang chồng (kỳ này màu xanh thương hiệu, kỳ trước màu xám) + chênh lệch tô màu xanh/đỏ theo hướng tốt/xấu (tiền hoàn tăng bị tô đỏ, các chỉ số còn lại tăng tô xanh). Tách riêng nhóm tiền (đ) và nhóm số lượng vì khác đơn vị, không gộp chung 1 trục.
  - Biểu đồ "Thực thu theo ngày/tháng" (cột ngang có sẵn) giữ nguyên cấu trúc, chỉ đồng bộ màu theo thương hiệu (xanh `--green` dương, đỏ `#dc3c3d` âm) và bo góc đúng quy tắc (vuông ở gốc, bo tròn ở đầu thanh).
  - Bảng "Chi tiết theo ngày" giữ nguyên dạng bảng vì ghi rõ là dữ liệu dùng cho xuất CSV.
- `src/main/java/com/petcare/models/AdminReport.java`: thêm 2 getter thuần tính toán (không đổi constructor/field) `getMaxStatusCount()`, `getMaxServiceUses()` để JSP tính % độ dài thanh mà không cần sửa DAO/servlet.
- `src/main/webapp/assets/css/admin.css`: thêm các class `.bar-chart*`, `.status-fill-1..8`, `.compare-*`; 8 màu trạng thái lấy theo bảng màu phân loại đã kiểm định sẵn của skill dataviz nội bộ (thứ tự DRAFT→NO_SHOW theo đúng thứ tự `AdminOperationsPolicy.STATUS_LABELS`), đảm bảo phân biệt được kể cả với người mù màu.
- Đã `mvn compile` sạch, đã restart Tomcat và xác nhận qua trình duyệt (đăng nhập `admin.web@petcare.vn`): cả 2 lượt chạy thật PASS, không lỗi 500, dữ liệu đúng.

### Đổi tiếp sang biểu đồ cột dọc/hình tròn thật — 15/12/2026 (cùng ngày, theo phản hồi "các biểu đồ kình cột hoặc hình chòn")

Người dùng phản hồi muốn biểu đồ cột dọc (column chart) hoặc hình tròn (pie/donut), không phải dạng thanh ngang kiểu progress-bar đã làm ở lượt trước. Đã đổi tiếp, không sửa số liệu:

- **"Trạng thái lịch tạo trong kỳ"**: đổi hẳn sang biểu đồ tròn dạng donut (SVG `<circle>` dùng kỹ thuật `stroke-dasharray`/`stroke-dashoffset`, không cần tính toán path cung tròn bằng tay), tâm hiển thị tổng số lịch, kèm chú giải màu (legend) liệt kê đủ 8 trạng thái + số lượng bên cạnh donut. Dùng lại đúng 8 màu `status-color-1..8` theo đúng thứ tự `AdminOperationsPolicy.STATUS_LABELS`.
- **"Dịch vụ được đặt nhiều"**: đổi sang biểu đồ cột dọc thật (flexbox, cột cao theo tỷ lệ số lượt/giá trị lớn nhất, nhãn dịch vụ bên dưới, số lượt bên trên cột), cuộn ngang nếu nhiều dịch vụ.
- **"Thực thu theo ngày/tháng"**: đổi từ thanh ngang sang biểu đồ cột dọc hai chiều (diverging column chart) — có 1 đường gốc (baseline) ở giữa, cột xanh mọc lên trên nếu thực thu dương, cột đỏ mọc xuống dưới nếu âm; bỏ số tiền in trực tiếp trên từng cột (quá nhiều ngày sẽ rối), thay bằng `title` để xem khi di chuột — số liệu chính xác từng ngày vẫn còn đủ ở bảng "Chi tiết theo ngày" bên dưới.
- **"So sánh với kỳ trước"**: mỗi thẻ chỉ số đổi từ 2 thanh ngang chồng sang 2 cột dọc cạnh nhau (kỳ này/kỳ trước) có nhãn ngay dưới mỗi cột, số chênh lệch tô xanh/đỏ hiển thị riêng bên dưới.
- `src/main/java/com/petcare/models/AdminReport.java`: bỏ `getMaxStatusCount()` (không cần nữa vì donut tính % trực tiếp trên `report.appointments`), giữ `getMaxServiceUses()` cho cột dọc dịch vụ.
- `src/main/webapp/assets/css/admin.css`: thay toàn bộ `.bar-chart*`/`.net-chart*`/`.compare-bar-*` (thanh ngang) bằng `.column-chart*` (cột dọc dịch vụ), `.diverging-*` (cột dọc 2 chiều cho thực thu), `.donut-*` (biểu đồ tròn trạng thái), `.compare-columns`/`.compare-col-*` (cột dọc so sánh kỳ). Giữ nguyên 8 mã màu `.status-color-1..8` (dùng chung cho cả nền legend lẫn `stroke` của donut).
- Đã `mvn compile` sạch sau khi bỏ `getMaxStatusCount`.
- Được người dùng cho phép, đã restart Tomcat và xác nhận qua trình duyệt (`admin.web@petcare.vn`): phát hiện 1 lỗi hiển thị thật — donut bị co nhỏ xíu (20x20px) và vòng nền sai màu, do CSS toàn cục có sẵn `svg{width:20px;height:20px;stroke:currentColor;stroke-width:1.7}` (dùng cho icon menu) đè lên kích thước/độ dày viền SVG của biểu đồ tròn (thuộc tính trình bày trên thẻ `<svg>`/`<circle>` luôn thua mọi rule CSS, kể cả rule theo tên thẻ). Đã sửa bằng cách thêm rule có độ đặc hiệu cao hơn (`.donut-svg{width:180px;height:180px}`, `.donut-svg circle{fill:none;stroke-width:28px}`, `.donut-svg text{stroke:none}`, đổi vòng nền từ thuộc tính `stroke` nội tuyến sang class `.donut-track`) — không đụng tới rule `svg` toàn cục gốc (vẫn cần cho icon). Tải lại qua trình duyệt (không cần restart Tomcat vì chỉ là CSS): donut hiển thị đúng kích thước, đúng màu từng trạng thái, đúng tổng số ở tâm.
- Đã xác nhận cả 4 biểu đồ (so sánh kỳ trước dạng cột đôi, thực thu dạng cột 2 chiều, trạng thái dạng donut, dịch vụ dạng cột dọc) hiển thị đúng dữ liệu thật trên trình duyệt, không còn lỗi.

### Lỗi cache CSS trên Chrome thật của người dùng — 15/12/2026

- Người dùng báo trang `/admin/bao-cao` trên Chrome thật của họ hiển thị toàn chữ không có khung/màu/bố cục (như chưa có CSS) ở khối "So sánh với kỳ trước" — khác hẳn ảnh chụp qua trình duyệt nội bộ của tôi lúc nãy vốn hiển thị đúng.
- Nguyên nhân: `<link rel="stylesheet" href=".../assets/css/admin.css">` ở các trang admin không có tham số version (`?v=...`), nên khi `admin.css` đổi nội dung, Chrome của người dùng (đã từng mở trang admin trước đó) vẫn dùng bản cache cũ không có các class `.compare-*`/`.column-chart*`/`.donut-*` mới — cùng loại lỗi cache CSS đã ghi nhận với `home.css` ở mục "Đổi giao diện khu vực nhân viên" (19/11/2026). Trình duyệt nội bộ của tôi không bị vì phiên làm việc đó chưa từng cache `admin.css`.
- Đã sửa tận gốc: thêm `?v=20261215-charts` vào mọi chỗ nạp `assets/css/admin.css` chưa có version (`reports.jsp`, `appointments.jsp`, `catalog.jsp`, `admin/quanLiTaiKhoan.jsp`) và nâng version cũ ở `profile.jsp` (`?v=workspace-20261128` → `?v=20261215-charts`) để đồng bộ. Đây là sửa JSP nên Tomcat nạp lại ngay, không cần restart.
- Người dùng cần tải lại trang (F5 hoặc Ctrl+Shift+R một lần) để nhận URL CSS mới; các lần đổi `admin.css` sau này chỉ cần đổi lại chuỗi version này để tránh lặp lại lỗi.

### Thêm tương tác hover/click cho biểu đồ báo cáo — 15/12/2026

- Yêu cầu: làm đẹp hơn các biểu đồ và khi hover/click vào một phần biểu đồ thì hiện rõ thông tin phần đó.
- Thêm file mới `src/main/webapp/assets/js/report-charts.js` (nạp bằng `<script defer>` ở cuối `reports.jsp`, có `?v=20261215b` để cache-bust): gắn 1 tooltip nổi theo chuột (dùng `textContent`, không dùng `innerHTML`, để tránh XSS nếu tên dịch vụ/trạng thái chứa ký tự lạ — tuân theo khuyến nghị skill dataviz) và 1 `<dialog>` chi tiết dùng chung cho mọi phần tử `.chart-hit` (donut, legend, cột dịch vụ, cột thực thu theo ngày/tháng, cột so sánh kỳ trước).
- Mỗi phần tử tương tác mang `data-label`/`data-value`/`data-pct` (giá trị string được `fn:escapeXml` khi đưa vào thuộc tính HTML, vì tên dịch vụ lấy từ DB). Click vào cột "Thực thu theo ngày" (chỉ khi xem theo ngày, không áp dụng khi gộp theo tháng) mở dialog có nút "Xem dòng chi tiết" để cuộn tới đúng dòng trong bảng "Chi tiết theo ngày" (mỗi `<tr>` có `id="day-row-${day.day}"`) và highlight xanh 2 giây.
- Click vào 1 lát donut hoặc dòng legend: làm mờ các lát khác (`.slice-dim`), tô đậm lát/khu vực đang chọn, mở dialog hiện tên trạng thái + số lượng + % tổng; đóng dialog thì tự reset về donut đầy đủ màu.
- Làm đẹp: các cột (`column-bar`, `diverging-bar`, `compare-col-bar`) chuyển từ gán `height:X%` trực tiếp sang biến CSS `--h:X%` + `height:0` ban đầu, JS dùng `requestAnimationFrame` để kích hoạt transition "mọc lên" khi tải trang; hover cột sáng nhẹ (`filter:brightness`) và hơi phình (`scaleX`), donut lát khi hover dày hơn (`stroke-width` tăng).
- Đã kiểm tra trực tiếp trên trình duyệt (đăng nhập `admin.web@petcare.vn`): tooltip hiện khi hover, dialog mở khi click, nút "Xem dòng chi tiết" cuộn đúng và highlight đúng dòng, click donut/legend làm mờ đúng các lát còn lại và reset đúng khi đóng dialog. Đã sửa 1 lỗi nhỏ phát hiện khi test: tooltip bị kẹt lại vị trí cũ khi cuộn trang (đã thêm listener `scroll` để ẩn tooltip).
- File liên quan: `reports.jsp` (thêm `class="chart-hit"`, `data-*`, `id="day-row-*"`, thẻ `<script>`), `admin.css` (CSS tooltip/dialog/animation/hover mới), `report-charts.js` (mới). Bump version `admin.css`/`report-charts.js` thành `?v=20261215b` ở `reports.jsp` và 4 trang admin khác dùng chung `admin.css`.
- **Lỗi phát hiện qua ảnh chụp Chrome thật của người dùng** (sau khi họ bấm thử vào donut): một khung viền vuông xám bao quanh cả donut xuất hiện sau khi click 1 lát. Nguyên nhân: rule `circle[data-kind="status"]:focus-visible { outline: 2px solid var(--ink) }` — outline trên phần tử `<circle>` trong SVG đã xoay (`transform: rotate`) bị trình duyệt vẽ theo bounding-box của cả `<svg>` thay vì ôm theo hình tròn, do hạn chế của CSS outline với SVG đã biến đổi. Đã sửa: bỏ outline, đổi thành `circle[...]:focus { outline: none }` (giữ chỉ hiệu ứng `stroke-width` dày lên làm dấu hiệu focus/hover, không dùng outline cho circle nữa). Bump `admin.css` lên `?v=20261215c`. Đã xác nhận lại trên trình duyệt: click lát donut không còn khung viền vuông.

## Lập kế hoạch Test Plan theo vai trò & bất tiện hệ thống — 10/12/2026

- Theo yêu cầu người dùng, đã đọc `PROJECT_STRUCTURE.md` và toàn bộ `dalam.md` (không suy đoán) để lên kế hoạch kiểm thử — chưa thực thi test, chỉ lập kế hoạch.
- Viết `docs/TEST_PLAN.md`: ma trận phân quyền 3 vai trò, test case nghiệp vụ CUSTOMER (đăng ký/xác thực email, hồ sơ/avatar Cloudinary, thú cưng, 4 hình thức đặt lịch, lịch hẹn/hủy, thanh toán CASH/ONLINE, đánh giá, thông báo), STAFF (check-in/hoàn thành lịch, lịch làm việc, đặt tại quầy, thu tiền mặt `/staff/thu-tien`), ADMIN (quản lý tài khoản + bảo vệ ADMIN, danh mục dịch vụ/combo/phòng/ca/thú cưng, lịch hẹn & báo cáo), kịch bản end-to-end liên vai trò, test bảo mật/toàn vẹn dữ liệu (XSS/CSRF/IDOR/race condition).
- Mục riêng "Checklist bất tiện đã biết" gom lại 11 giới hạn/rủi ro đã từng ghi nhận trong các mục trước của file này (thanh toán online mô phỏng, chưa nhắc lịch tự động, race condition SĐT khách vãng lai, không phân biệt tài khoản vãng lai, STAFF chưa hủy/no-show được, lịch combo nhiều nhân viên không ai đổi trạng thái được, chưa rate-limit quên mật khẩu, chưa có nút gửi lại email xác thực, cache-bust CSS phải tăng tay, thanh toán/lịch hẹn là 2 state độc lập, môi trường demo là dev không phải production) — để người chạy test xác nhận lại còn tồn tại hay đã khắc phục.
- Ghi rõ tài khoản test cần dùng đúng: `staff.demo@petcare.vn` có dữ liệu demo, `staff@petcare.vn` **không có** — tránh nhầm khi báo lỗi "không thấy gì" như đã từng xảy ra.
- Không sửa code/DB, không chạy test thật trong lượt này.

## Chạy lượt 1 Test Plan (ưu tiên cao) — 10/12/2026

- Theo yêu cầu người dùng "chạy test ngay", đã chạy thật qua trình duyệt trên Tomcat đang có sẵn trên máy (SmartTomcat, `docBase=src/main/webapp`, DB chia sẻ Tailscale `bunnny.tail1f20d2.ts.net`) — không khởi động Tomcat mới, không build lại WAR.
- `scripts/smoke-test.ps1` **không chạy được**: dùng `Invoke-WebRequest -SkipHttpErrorCheck` (chỉ có PowerShell 7+) và model response `.BaseResponse.RequestMessage.RequestUri` của PS7; máy này chỉ có Windows PowerShell 5.1, không có `pwsh`. Đã thử 2 cách (powershell -File, dot-source qua ScriptBlock vá lỗi encoding UTF-8-no-BOM) nhưng vẫn vướng đúng ở cmdlet không tồn tại — không sửa script, để nguyên, ghi lại làm phát hiện riêng trong `docs/TEST_PLAN.md` mục 12.
- Test tay qua browser (ma trận phân quyền 3 vai trò + nghiệp vụ cốt lõi): PASS toàn bộ phần phân quyền (CUSTOMER/STAFF bị chặn đúng khỏi `/admin`, `/staff`; đăng nhập redirect đúng theo vai trò) và các trang CUSTOMER/STAFF/ADMIN tải đúng dữ liệu thật.
- Phát hiện 3 vấn đề thật, đã ghi chi tiết + hướng xử lý trong `docs/TEST_PLAN.md` mục 12:
  1. **`/customer/thu-cung` 404** — `QuanLyThuCungServlet` hiện chỉ map `/admin/thu-cung` (đã verify bằng grep source, không phải do Tomcat chạy bản cũ), lệch với `PROJECT_STRUCTURE.md` và lịch sử "đã làm" 19/11/2026 ở trên. Toàn bộ nav khách hàng + trang đặt lịch vẫn trỏ `/customer/thu-cung` → link chết. Khách còn thêm pet được qua form nhanh trong trang đặt lịch, nhưng mất hẳn chức năng sửa/xóa pet.
  2. **`/staff/thu-tien` bấm "Đã nhận tiền" luôn 503** ("Không thể xác nhận khoản thu"), test 2 lần trên giao dịch thật đang PENDING (lịch #20/GD #9, 150.000đ) đều lỗi giống nhau — không phải thoáng qua. Nghi vấn thủ tục `ConfirmCounterCash`/quyền EXECUTE trên DB chia sẻ không khớp code, liên quan tới việc `database/grant_auth_permissions.sql` và `database/admin_catalog.sql` đang bị xóa khỏi working tree (git status đầu phiên) — cần ai đó kiểm tra trực tiếp trên SSMS.
  3. **Dữ liệu `Shifts` hết hạn** — `/admin/ca-lam-viec` chỉ có 14 ca, toàn bộ 2026-11-14→2026-11-27, không có ca nào từ 28/11 tới nay (10/12/2026) → đặt lịch dịch vụ mới cho ngày mai bị từ chối (dù trong giờ mở cửa) vì "không nằm trong ca làm việc", và trang nhân viên `staff.demo` hiện trống hoàn toàn cùng nguyên nhân. Không phải lỗi code, là seed dữ liệu demo cần chạy lại cho khoảng ngày hiện tại.
- Vì lỗi #3 chặn phần lớn các luồng đặt lịch dịch vụ mới, chưa chạy tiếp được các test case CRUD/end-to-end/bảo mật sâu còn lại trong kế hoạch — để ở lượt sau khi 3 vấn đề trên được xử lý.
- Không sửa code/DB trong lượt test này (chỉ 1 action ghi dữ liệu thật: bấm "Đã nhận tiền" 2 lần, cả 2 đều lỗi 503 nên không có thay đổi trạng thái nào xảy ra).

## Sửa 2 lỗi phát hiện từ Test Plan — 10/12/2026

- Theo yêu cầu người dùng, đã sửa 2/3 vấn đề phát hiện ở lượt test trên (không sửa vấn đề #3 — thiếu dữ liệu ca trực — vì đó là seed dữ liệu, không phải lỗi code).

**1. `/staff/thu-tien` lỗi 503 khi xác nhận tiền mặt**
- Đọc đúng log `logs/localhost.2026-12-10.log` thấy nguyên nhân chính xác: `com.microsoft.sqlserver.jdbc.SQLServerException: The variable name '@p0' has already been declared.` tại `PaymentDAOImpl.confirmCounterCash` (dòng 24-26 cũ).
- Nguyên nhân: code tự viết `DECLARE @p0 INT = ?, @p1 INT = ?, @p2 INT = ?; EXEC dbo.ConfirmCounterCash ...` qua `PreparedStatement` thuần — driver mssql-jdbc tự sinh tên tham số nội bộ trùng với tên biến `@p0` viết tay trong SQL text, gây xung đột khai báo trùng tên ngay từ phía server.
- Đã sửa `src/main/java/com/petcare/daos/PaymentDAOImpl.java` — đổi sang `CallableStatement` kiểu `{call dbo.ConfirmCounterCash(?,?,?)}`, đúng pattern đã dùng ổn định ở `recordPayment`/`setStatus` trong cùng file, không còn tự viết `DECLARE`/tên biến tay. Nhánh fallback DB local giữ nguyên (không gặp lỗi này vì chạy qua cơ chế khác).

**2. `/customer/thu-cung` trả 404**
- Xác nhận `QuanLyThuCungServlet` hiện tại chỉ phục vụ admin (`extends AdminCatalogServlet`, map `/admin/thu-cung`) — bản phục vụ khách hàng đã mất trong một lần merge trước đó (như đã nghi ngờ ở lượt test). Tầng service `PetService`/`PetDAOImpl` và JSP `customer/quanLyThuCung.jsp` vẫn còn đầy đủ, chỉ thiếu servlet nối 2 phần này lại.
- Tạo mới `src/main/java/com/petcare/controllers/ThuCungServlet.java` (`@WebServlet("/customer/thu-cung")`, tên khác để không đụng class admin đang dùng): `doGet` liệt kê thú cưng của khách (dùng `PetService.listMyPets`) + nạp form sửa nếu có `editId` hợp lệ thuộc đúng khách; `doPost` xử lý 3 action `create`/`update`/`delete` đúng hợp đồng JSP đã viết sẵn (tên field `name`/`species`/`breed`/`weightKg`/`birthDate`/`medicalNotes`, action `petId`), parse cân nặng/ngày sinh theo đúng cách `DatLichServlet.handleAddPet` đã làm, bắt `IllegalArgumentException`/`SQLException` thành `errorMessage` giống các servlet khách hàng khác. Không sửa `PetService`/`PetDAO`/JSP — chỉ thêm servlet còn thiếu.
- `mvn compile` (Maven bundled IntelliJ) sạch cho cả 2 thay đổi.

**Chưa làm trong lượt này**:
- **Chưa restart được Tomcat** để nạp class/servlet mới — hệ thống phân loại hành động tự động của Claude Code chặn lệnh `shutdown.bat` vì coi là hành động có thể phá hoại tiến trình đang chạy (đúng vì đây là Tomcat chạy nền lâu dài qua cấu hình "Smart Tomcat" của IntelliJ — `catalinaBase=F:\asm-jav102`, Tomcat home `F:\apache-tomcat-10.1.54-windows-x64\apache-tomcat-10.1.54`, đọc từ `.idea/workspace.xml`). Cần người dùng tự bấm Restart trong IntelliJ (nút Smart Tomcat) hoặc xác nhận rõ cho phép chạy `shutdown.bat`/`startup.bat` để tự restart và xác minh lại qua trình duyệt.
- Chưa test lại qua trình duyệt sau khi sửa (phải chờ restart Tomcat trước).
- Chưa xử lý vấn đề #3 (dữ liệu ca trực `Shifts` hết hạn, chỉ tới 27/11/2026) — cần chạy lại seed cho khoảng ngày hiện tại, ngoài phạm vi "sửa lỗi code" lần này.
- Chưa commit/push các thay đổi.

## Xác minh 2 lỗi đã sửa — lộ ra lỗi THẬT nằm ở DB chia sẻ, không phải code — 12/12/2026

- Được phép tự restart Tomcat (`shutdown.bat`/`startup.bat` qua `JAVA_HOME`/`CATALINA_HOME=F:\apache-tomcat-10.1.54-windows-x64\apache-tomcat-10.1.54`/`CATALINA_BASE=F:\asm-jav102`), đã restart thành công 2 lần trong lượt làm trước (10/12) và 1 lần nữa hôm nay (12/12, vì Tomcat đã bị tắt giữa 2 lượt làm — không rõ do ai/vì sao, không phải do phiên này).
- Lưu ý: giữa 2 lượt làm, có 1 commit `x` (12/12 10:23, tác giả `hungpgty00316`) đã tự gộp toàn bộ thay đổi của phiên trước (`ThuCungServlet.java`, `PaymentDAOImpl.java`, `dalam.md`, `docs/TEST_PLAN.md`) + vài file sinh ra (JSP compiled `.java` trong `work/`, access log) — không phải do Claude Code commit.

**`/customer/thu-cung` (lỗi #1) — xác minh qua trình duyệt với khách `hungpgty00316@gmail.com`:**
- Xem danh sách + nạp form sửa (`?editId=7`): PASS.
- **Thêm thú cưng mới (CreatePet): PASS** — tạo "QA Test Pet 1212" (mã #11) thành công thật trên DB chia sẻ.
- **Sửa thú cưng (UpdatePet): FAIL** — báo "Không thể cập nhật thông tin thú cưng." Thêm log chẩn đoán vào `ThuCungServlet.doPost` (giữ lại, hợp lý để quan sát lỗi, cùng pattern với `ThuTienMatServlet`) thì thấy nguyên nhân thật: `PetDAOImpl.update()` gọi `{call dbo.UpdatePet(...)}` thất bại (SQL lỗi 2812/229), rơi vào nhánh fallback `UPDATE dbo.Pets` trực tiếp — nhánh này cũng bị chặn vì role DB không có quyền ghi bảng trực tiếp (đúng thiết kế "chỉ viết qua stored procedure"), lộ ra lỗi cuối: `The UPDATE permission was denied on the object 'Pets'`.
- **Xóa thú cưng (DeletePet): FAIL** — cùng cơ chế, lỗi cuối `The DELETE permission was denied on the object 'Pets'` tại `PetDAOImpl.delete()`.
- ⚠️ Pet QA "QA Test Pet 1212" (mã #11, khách `hungpgty00316@gmail.com`) **không xóa được** do lỗi trên — cần xóa tay bằng SSMS hoặc thử lại qua UI sau khi DB được vá.

**`/staff/thu-tien` xác nhận tiền mặt (lỗi #2) — xác nhận qua trình duyệt với `staff.demo@petcare.vn`, giao dịch thật #20/GD #9 (150.000đ, vẫn PENDING):**
- Vẫn **503**. Đọc log thấy nguyên nhân THẬT lần này rất rõ: `com.microsoft.sqlserver.jdbc.SQLServerException: Could not find stored procedure 'dbo.ConfirmCounterCash'.` — lỗi 2812, **thủ tục không tồn tại trên DB chia sẻ**, không liên quan gì tới cách code gọi (code đã đúng sau khi sửa sang `CallableStatement`).

**Kết luận — đây KHÔNG phải lỗi code, là lỗi DB chia sẻ thiếu đối tượng/quyền:**
- Cả 2 trường hợp trên đều fail ở tầng DB, không phải tầng Java: `ConfirmCounterCash` không tồn tại trên DB chia sẻ (xác nhận trực tiếp); `UpdatePet`/`DeletePet` nhiều khả năng cùng tình trạng (không tồn tại hoặc thiếu `GRANT EXECUTE`) — chỉ `CreatePet` chạy được.
- Đã đọc `database/petcare.sql`: cả 3 thủ tục (`ConfirmCounterCash` dòng ~1727, `UpdatePet`/`CreatePet`/`DeletePet` dòng ~1220) và phần cấp quyền tương ứng (dòng 1336-1380, vòng lặp `GRANT EXECUTE ... TO petcare_booking_app/petcare_payment_app/petcare_admin_app/petcare_backend`) **đã có đầy đủ trong file script**, tự ghi chú "Incremental migration: safe to re-run on the existing live PetCare database... Run with a db_owner / sysadmin account." → script đúng, nhưng rất có khả năng **chưa từng được chạy đầy đủ trên DB chia sẻ thật** (hoặc chạy từ bản cũ trước khi các thủ tục này được thêm vào) — khớp với việc các file `grant_auth_permissions.sql`/`admin_catalog.sql`/`petcare_customer_features.sql` từng bị xóa khỏi repo (ghi nhận ở git status đầu phiên) có thể đã được gộp vào `petcare.sql` nhưng không ai chạy lại bản gộp này trên DB chia sẻ.
- **Việc cần làm (không tự làm, cần người có quyền `db_owner`/`sysadmin` trên DB chia sẻ `bunnny.tail1f20d2.ts.net`):** chạy lại `database/petcare.sql` (hoặc tối thiểu đoạn `CREATE OR ALTER PROCEDURE dbo.ConfirmCounterCash/UpdatePet/DeletePet` + đoạn `GRANT` dòng 1336-1380) bằng SSMS/sqlcmd với tài khoản có quyền DDL. Claude Code không có và không tự ý xin thêm quyền DB admin để tự chạy DDL trên DB chia sẻ.
- Code 2 lỗi (`ThuCungServlet.java`, `PaymentDAOImpl.java`) **đã đúng và sẵn sàng** — sẽ tự hết lỗi ngay khi DB chia sẻ được vá, không cần sửa thêm gì ở tầng Java.

### Cập nhật — người dùng đã tự chạy lại `database/petcare.sql` trên DB chia sẻ qua SSMS (12/12/2026, ~10:37)

- Người dùng tự đăng nhập SSMS với quyền admin và tự chạy toàn bộ `database/petcare.sql` (Claude Code không nhập mật khẩu/đăng nhập SQL — đúng nguyên tắc không tự ý xử lý mật khẩu của người dùng).
- Kết quả chạy: nhiều lỗi "already exists" (Msg 2714/15023) ở phần đầu file — đây là phần cài đặt cho DB trống (`Msg 51000 'Install only into an empty database.'`), DB chia sẻ đã có dữ liệu nên các `CREATE TABLE`/`CREATE PROCEDURE` (không có `OR ALTER`) ở đoạn này báo trùng tên, **không ảnh hưởng** tới phần cần sửa. Không có lỗi nào ở các đoạn `CreatePet`/`UpdatePet`/`DeletePet`/`ConfirmCounterCash`/đoạn `GRANT` dòng 1336-1380 (dùng `CREATE OR ALTER`) — các đoạn này chạy sạch. Script kết thúc đúng ở guard "PetCare already has 14 application tables." như thiết kế.
- **Verify lại ngay qua trình duyệt, cả 3 thao tác đều PASS thật trên DB chia sẻ:**
  - Sửa thú cưng (UpdatePet): đổi cân nặng pet QA #11 → "Đã cập nhật thú cưng" thành công.
  - Xóa thú cưng (DeletePet): xóa pet QA #11 → "Đã xóa thú cưng." thành công, dọn sạch dữ liệu test (danh sách khách `hungpgty00316@gmail.com` về lại đúng 1 pet gốc #7).
  - Xác nhận tiền mặt (ConfirmCounterCash): giao dịch lịch #20/GD #9 (150.000đ) → "Đã ghi nhận thu tiền cho giao dịch #9", chuyển PAID thành công, không còn khoản PENDING nào.
- **Kết luận: cả 2 lỗi phát hiện từ Test Plan (404 quản lý thú cưng khách hàng, 503 xác nhận tiền mặt) đã được xử lý và xác minh xong hoàn toàn** — gồm cả phần code (`ThuCungServlet.java`, `PaymentDAOImpl.java`, đã sửa 10/12) và phần DB chia sẻ thiếu stored procedure/grant (đã vá 12/12). Không còn việc tồn đọng nào cho 2 lỗi này.
- Vấn đề #3 (dữ liệu ca trực `Shifts` hết hạn, chỉ tới 27/11/2026) **vẫn chưa xử lý** — nằm ngoài phạm vi, chờ yêu cầu riêng.

## Hoàn tất chỉnh sửa giao diện nhỏ — 16/12/2026

- Người dùng xác nhận đã hoàn tất 5 thay đổi UI: giới hạn selector CSS của nút chọn kiểu đặt lịch để không áp dụng lên icon, giới hạn selector mô tả bước trên trang chủ, tăng version URL của hai CSS để trình duyệt lấy bản mới, và đổi chữ "Tiệt Trùng Tia UV-C" thành "Diệt Trùng Tia UV-C" trên trang dịch vụ.
- Đã đối chiếu selector với cấu trúc HTML/JSP và kiểm tra `git diff --check` sạch. Đây là chỉnh sửa giao diện và nội dung; người dùng đã xác nhận hoàn thành, chưa chạy kiểm thử trình duyệt độc lập trong lượt commit này.

## Đưa phần đồng bộ SQL và Java từ GiaHung vào Thanhhien — 16/12/2026

- Lấy các tệp SQL, Java, kiểm thử và fixture liên quan đến commit `fd8980f` từ đầu nhánh `origin/GiaHung`, nơi đã giải quyết xung đột với `Thanhhien`. Cập nhật thêm `database/petcare_customer_enhancements.sql` để dùng tên bảng/cột mới. Không lấy log Tomcat, JSP sinh tự động, thay đổi giao diện và không xóa các script SQL cũ của nhánh hiện tại.
- Có script cài mới `petcare.sql`, nâng cấp `petcare_upgrade_vi.sql`, đổi tên bảng/cột, dữ liệu mẫu và kịch bản vận hành. Java tiếp tục dùng tên class/model tiếng Anh; câu SQL trong các DAO dùng 14 tên bảng lõi tiếng Việt. Các bảng bổ trợ của chức năng thông báo vẫn có tên tiếng Anh.
- Kiểm tra `rg` không còn tham chiếu `dbo.<tên bảng lõi cũ>` trong `src/main/java`; `git diff --check` sạch. Chạy `D:\netbeans\java\maven\bin\mvn.cmd -Dmaven.repo.local=C:\Users\ADMIN\.m2\repository -q test` bằng JDK 17: 147 test, 144 đạt, 3 tích hợp bỏ qua, 0 lỗi. Chưa tự chạy migration hoặc kiểm thử toàn bộ SQL trên database dùng chung.
- Sau lượt đồng bộ, người dùng xác nhận đã thanh toán Online bằng PayOS thành công trên website. Đây là kết quả kiểm thử thủ công do người dùng cung cấp; không phải giao dịch do lượt kiểm thử Maven thực hiện.

## Tích hợp có chọn lọc các tính năng từ `origin/GiaHung` vào `Thanhhien` — 15/12/2026

- **Phạm vi tích hợp (không kéo theo xóa `customer.css`/`customer.js`/`database/*.sql` hay file rác `work/Catalina`/`logs/`)**:
  1. **Tìm kiếm lịch hẹn & Hóa đơn PDF cho Khách hàng**: thêm `AppointmentSearch.java`, `InvoicePdf.java` (iText `5.5.13.3` trong `pom.xml`), `WEB-INF/includes/appointmentItems.jspf`, `WEB-INF/views/customer/hoaDon.jsp` (kèm `customer.css?v=3`, `loading.css`/`loading.js`), nâng cấp `LichHenKhachHangServlet.java` & `customer/lichHenDanhSach.jsp` (giữ nguyên toàn bộ KPI, PayOS, Botanical Atelier UI).
  2. **Thống kê nâng cao & Xuất Excel 6 sheet cho Admin**: thêm `ReportInvoice.java`, `ReportExcel.java` (Apache POI `5.2.5` trong `pom.xml`), mở rộng `AdminReport.java`, `AdminOperationsDAO.java` (`invoices`), `AdminOperationsServlet.java` (`previous` period + `?format=xlsx`) và `WEB-INF/views/admin/reports.jsp` (giữ `loading.css`/`loading.js` và `data-no-skeleton`).
  3. **Bảo vệ CSRF cho Customer & Profile**: thêm `CustomerCsrfFilter.java` (`/customer/*`) và `ProfileCsrfFilter.java` (`/profile`, `/profile/*`, `/ho-so`) hỗ trợ cả field `csrfToken` và header `X-CSRF-Token`, gắn token vào toàn bộ form POST trong 6 JSP `customer/*.jsp`, `profile.jsp`, `assets/js/profile-media-editor.js` và `scripts/smoke-test.ps1`.
- **Kiểm chứng**:
  - Thêm `AppointmentSearchTest.java` (3 test), `ExportTest.java` (3 test) và mở rộng `AdminReportTest.java` (4 test).
  - Cân bằng thẻ JSTL trên 9 JSP đã sửa và `node --check` cho `profile-media-editor.js` đạt 100%.
  - Biên dịch sạch 121 file nguồn và 26 file test; Maven Surefire `3.5.6`: **144 test (141 pass, 3 integration test opt-in bỏ qua, 0 lỗi)**. Chưa test HTTP thực tế với Tomcat sau lượt tích hợp này; cần Reload Maven Project (nạp `itextpdf`, `poi-ooxml`) và restart Tomcat khi chạy.

## Đồng bộ code từ nhánh `origin/bao` vào `Thanhhien` — 15/12/2026

- **Kết quả kiểm tra các nhánh remote**:
  - `origin/bao` (mới nhất `2026-12-15 13:35`, 110 commit, gồm cả `origin/PhungBao`): nhánh hoạt động tích cực nhất mà **tương thích kiến trúc** với `Thanhhien` (không xóa `customer.css`/`customer.js`/`ThuCungKhachHangServlet`/`database/*.sql`, không commit thư mục `work/Catalina`).
  - `origin/GiaHung` (`2026-12-15 12:07`, 82 commit) và `origin/Chitien` (`2026-12-14 15:17`, 111 commit vì đã merge `GiaHung`): **chưa gộp trực tiếp** vì `GiaHung` xóa `customer.css`, `customer.js`, `ThuCungKhachHangServlet.java`, 10 script SQL trong `database/` và commit hàng loạt file sinh tự động `work/Catalina/` + `logs/`.
- **Đã gộp `origin/bao` vào `Thanhhien`**:
  - Giữ nguyên toàn bộ phần PayOS QR + đếm ngược 60 giây (`ThanhToanServlet`, `PaymentService`, `PayOSClient`, `PayOSGateway`, `QrCodeUtil`, `thanhToan.jsp`) và phần cải tiến đặt lịch (`datLich.jsp`).
  - Nhận đầy đủ tính năng từ `origin/bao`: hệ thống Skeleton & Auth Loading (`loading.css`/`loading.js`), nâng cấp Thông báo (`NotificationPrefs`, `ThongBaoServlet`), Đánh giá (`DanhGiaServlet`), Đặt lại mật khẩu 3 bước Email OTP (`DatLaiMatKhauServlet`), `DBUtil` (`TCP_CIRCUIT_BREAKER_MS = 15_000L` + logger), `ConfigUtil` tự dò `application-local.properties`, tài liệu ERD 14 bảng và `database/petcare_customer_enhancements.sql`.
- **Kiểm chứng sau merge**: Maven `test-compile` (115 file nguồn, 24 file test) + Surefire `3.5.6`: **136 test (133 pass, 3 integration test opt-in bỏ qua, 0 lỗi)**; `node --check` và cân bằng thẻ JSTL trên `datLich.jsp`/`thanhToan.jsp` đạt 100%.

## Hiển thị mã QR PayOS + đếm ngược 60 giây ngay trên giao diện thanh toán — 15/12/2026

- **Lý do mở rộng**: Trang hosted `pay.payos.vn` không hiển thị đồng hồ đếm ngược 60 giây trên UI khi truyền `expiredAt`, khiến người dùng không thấy thời gian còn lại trước khi QR hết hạn.
- **Thay đổi triển khai**:
  - `pom.xml`: thêm `com.google.zxing:core:3.5.3` và tạo `QrCodeUtil.java` để render chuỗi `qrCode` VietQR của PayOS thành ảnh PNG nội tuyến (`data:image/png;base64,...`), không cần CDN ngoài.
  - `PayOSGateway.java` & `PayOSClient.java`: mở rộng `PaymentLinkResult` (giữ constructor 2 tham số tương thích ngược) để trả `qrCode`, `bin`, `accountNumber`, `accountName`, `amount`, `description`, `expiredAt`.
  - `PaymentService.java`: thêm `createPayOSCheckout(...)` và `pollOnlinePaymentStatus(...)` phục vụ kiểm tra trạng thái không ném ngoại lệ (tự đóng giao dịch `PENDING` thành `FAILED` khi PayOS báo `EXPIRED`/`CANCELLED`/`FAILED`).
  - `ThanhToanServlet.java` & `customer/thanhToan.jsp`: lưu thông tin QR vào session khi tạo giao dịch Online và hiển thị khung quét QR PayOS ngay trên `/customer/thanh-toan` kèm đồng hồ đếm ngược `60s → 0s`, thanh tiến trình, tự động kiểm tra trạng thái mỗi 3 giây, nút mở trang PayOS dự phòng và trạng thái khóa/tạo mã mới ngay khi hết hạn.
- **Kiểm thử**:
  - Thêm `QrCodeUtilTest.java` (2 test) và bổ sung test `pollOnlinePaymentStatus` trong `PaymentServiceTest.java` (11 test).
  - Node `--check` cho `<script>` trên `thanhToan.jsp` thoát 0; cân bằng thẻ JSTL đạt 100%; Maven (`D:\netbeans\java\maven\bin\mvn.cmd`, Surefire `3.5.6`) đạt **130 test: 127 pass, 3 integration test opt-in bỏ qua, 0 lỗi**. Chưa test giao dịch tiền thật trên PayOS sau sửa đổi; cần reload/redeploy Tomcat (kèm dependency `zxing:core`) để kiểm tra trên trình duyệt.

## Thiết lập timeout 60 giây cho mã QR PayOS — 15/12/2026

- **Cấu hình & SDK**:
  - Thêm `payos.link.timeout.seconds=60` trong `src/main/resources/application.properties` (có thể ghi đè qua `application-local.properties` hoặc biến môi trường `PAYOS_LINK_TIMEOUT_SECONDS`).
  - `PayOSClient.java`: bổ sung `resolveLinkTimeoutSeconds()` (mặc định 60 giây) và truyền `.expiredAt(Instant.now().getEpochSecond() + timeoutSeconds)` vào `CreatePaymentLinkRequest` khi tạo liên kết/QR PayOS.
- **Xử lý khi mã QR hết hạn (`EXPIRED`)**:
  - `PaymentService.confirmOnlinePayment(...)`: khi gọi PayOS trả về `EXPIRED`, `CANCELLED` hoặc `FAILED`, tự động cập nhật giao dịch `PENDING` trong DB sang `FAILED` để giải phóng lại số dư hóa đơn cho khách tạo giao dịch mới, và trả thông báo tiếng Việt rõ ràng.
  - `ThanhToanServlet.java` & `customer/thanhToan.jsp`: nhận diện `status=EXPIRED` khi PayOS chuyển về qua `cancelUrl` và hiển thị rõ thời hạn 60 giây của mã QR PayOS trên giao diện.
- **Kiểm thử**:
  - Thêm `src/test/java/com/petcare/utils/PayOSClientTest.java` (2 test) và mở rộng `src/test/java/com/petcare/services/PaymentServiceTest.java` (lên 10 test, kiểm tra `EXPIRED`/`CANCELLED`).
  - Chạy toàn bộ test qua `D:\netbeans\java\maven\bin\mvn.cmd`: 127 test (124 đạt, 3 integration test opt-in bỏ qua, 0 lỗi). Kiểm tra cân bằng thẻ JSTL của `thanhToan.jsp` đạt 100%. Chưa test giao dịch PayOS thật sau chỉnh sửa (chỉ test unit/mock theo quy ước trong `docs/superpowers/specs/2026-12-12-payos-integration-design.md`).

## Cải thiện form đặt lịch khách hàng (`customer/datLich.jsp`) — 15/12/2026

- **Nguyên nhân lỗi đã xác định**:
  1. Khi có lỗi submit (ví dụ chọn giờ buổi sáng của ngày hôm nay đã qua so với `DateUtil.nowVn()` → `"Thời gian đặt lịch phải ở trong tương lai."`), `datLich.jsp` gán cứng `value="${tomorrowIso}"` và `value="09:00"` nên form tự reset về ngày mai `09:00` khi render lại, gây hiểu nhầm.
  2. Trigger `TR_Appointments_Integrity` (`database/petcare.sql`) yêu cầu khung giờ đặt dịch vụ phải thỏa **đồng thời** giờ mở cửa (`dbo.BusinessHours`) **và** nằm trọn trong ca trực (`dbo.Shifts`) của đúng nhân viên được chọn (`51009`).
- **Đã sửa trong `src/main/webapp/customer/datLich.jsp`** (không đổi backend `DatLichServlet` và giữ nguyên contract `<option value="...">` cho `scripts/smoke-test.ps1`):
  - Giữ lại đầy đủ giá trị người dùng vừa nhập (`petId`, `staffChoice`, `bookingDate`, `bookingTime`, các dòng `multi*`, `comboId`/`comboDate`/`comboTime`/`comboStaff_*`, `roomId`/`checkInDate`/`checkOutDate`, và form thêm thú cưng nhanh `addPet`) khi có `errorMessage`.
  - Bổ sung hộp gợi ý trực tiếp (`#singleScheduleHint`, `#comboScheduleHint`) kiểm tra giờ tương lai theo múi giờ Việt Nam, giờ mở cửa theo thứ trong tuần và ca trực 7 ngày tới (`upcomingShifts`), kèm nút áp dụng nhanh ca trực gần nhất của nhân viên.
  - Cho phép bấm trực tiếp vào từng thẻ trong mục **Ca trực sắp tới** ở cột phải để điền nhanh ngày, giờ hợp lệ và tự chọn nhân viên tương ứng.
- **Kiểm tra**: Cân bằng thẻ JSTL (`c:choose`/`c:when`/`c:otherwise`/`c:if`/`c:forEach`) đạt 100%, `node --check` cho `<script>` thoát 0.

## Bổ sung Loading khung xương (Skeleton) và Loading đăng nhập / đăng ký / OTP — 15/12/2026

- **Tài nguyên dùng chung**:
  - `src/main/webapp/assets/css/loading.css` (`?v=1`): hiệu ứng shimmer khung xương theo tông xanh ngọc/bạc hà PetCare, thanh tiến trình mảnh đầu trang (`.pc-top-progress`), lớp phủ kính mờ (`.pc-auth-overlay`) kèm vòng xoay có biểu tượng dấu chân chó và spinner trong nút bấm (`.pc-btn-spinner`), hỗ trợ `prefers-reduced-motion`.
  - `src/main/webapp/assets/js/loading.js` (`?v=1`): tự động kích hoạt khi gửi form `data-auth-loading` (spinner nút bấm, khóa bấm đúp bất đồng bộ bằng `setTimeout(..., 0)` để không làm mất tham số nút `action`, phủ overlay trạng thái), bật skeleton khớp 4 bố cục (`customer`, `profile`, `workspace`, `home`) khi chuyển trang/tải trang, shimmer ảnh đang tải, bỏ qua liên kết ngoài/anchor/CSV (`format=csv` hoặc `data-no-skeleton`), tự reset trên `pageshow` và có timer an toàn.
- **Phạm vi gắn vào giao diện**:
  - **Trang xác thực (Auth Loading)**: `login.jsp`, `register.jsp`, `datLaiMatKhau.jsp`, `xacThucEmail.jsp`.
  - **Trang khách hàng, hồ sơ & công khai (Skeleton Loading)**: 6 trang `/customer/*` (`datLich.jsp`, `lichHenDanhSach.jsp`, `quanLyThuCung.jsp`, `thanhToan.jsp`, `danhGia.jsp`, `thongBao.jsp`), `profile.jsp`, `index.jsp`, `services.jsp`, `branches.jsp`.
  - **Khu vực Admin & Nhân viên (Skeleton Loading)**: `admin/quanLiTaiKhoan.jsp`, `WEB-INF/views/admin/appointments.jsp`, `catalog.jsp`, `reports.jsp` (gắn `data-no-skeleton` cho nút Xuất CSV) và 4 trang `WEB-INF/views/staff/*.jsp`.
- **Kiểm chứng**:
  - `node --check src/main/webapp/assets/js/loading.js`: **PASS**.
  - Kiểm tra cân bằng thẻ JSTL/HTML và nhúng `loading.css`/`loading.js` trên tất cả **22 JSP**: **22/22 PASS**.
  - Kiểm thử HTTP trên SmartTomcat (`/java` context): tất cả trang công khai, xác thực, admin, staff, customer, profile và asset `loading.css`/`loading.js` đều trả **HTTP 200** với đầy đủ marker loading.

## Sửa lỗi kẹt fallback DB cục bộ 10 phút khiến không đăng nhập được `admin.web@petcare.vn` — 15/12/2026

- **Nguyên nhân gốc**: `DBUtil.TCP_CIRCUIT_BREAKER_MS` đặt `10 * 60_000L` (10 phút) và không có log/retry. Khi SmartTomcat mới khởi động lúc `12:58:45`, một sự cố chập chờn TCP/Tailscale thoáng qua tới `bunnny.tail1f20d2.ts.net:1433` đã kích hoạt circuit breaker trong suốt 10 phút (`12:58:45` → `13:08:45`), ép mọi truy vấn rơi sang `localhost\SQLEXPRESS`. Vì DB cục bộ chỉ có `admin@petcare.vn` mà chưa có `admin.web@petcare.vn`, thao tác đăng nhập `admin.web@petcare.vn` / `Admin@123` bị báo sai thông tin trong khoảng thời gian đó (hết 10 phút thì tự đăng nhập lại được).
- **Đã xử lý**:
  - `src/main/java/com/petcare/utils/DBUtil.java`: giảm `TCP_CIRCUIT_BREAKER_MS` từ `10 phút` xuống `15 giây` (`15_000L`), thêm 1 lần thử lại sau `300 ms` khi lỗi kết nối thoáng qua trước khi mở circuit breaker, và ghi log `WARNING` (đã ẩn thông tin đăng nhập) khi chuyển mạch.
  - Đồng bộ tài khoản test `admin.web@petcare.vn` (mật khẩu `Admin@123`, role `ADMIN`, `is_active = 1`) vào `localhost\SQLEXPRESS` (`PetCare`) để vẫn đăng nhập được ngay cả khi mất kết nối DB từ xa.
- **Kiểm chứng**:
  - Biên dịch `DBUtil.java` sạch (`--release 17`); toàn bộ JUnit 5 đạt **122/122 PASS** (3 test tích hợp QA bỏ qua).
  - Xác thực `admin.web@petcare.vn` / `Admin@123` thành công trên cả DB từ xa (`user_id=13`), DB cục bộ (`user_id=8`) và HTTP `POST http://localhost:8080/login` trả về `302 -> /admin/tai-khoan`.

## Tách cấu hình thật sang `application-local.properties` và kiểm tra kết nối DB từ xa — 15/12/2026

- Đã chuyển toàn bộ cấu hình DB SQL Server, Gmail SMTP và khóa cục bộ từ `src/main/resources/application.properties` sang `application-local.properties` ở thư mục gốc dự án (đã xác nhận thuộc `.gitignore`, không bị commit/đóng gói WAR).
- Đã khôi phục `src/main/resources/application.properties` và `target/classes/application.properties` về template an toàn (`CHANGE_ME`).
- Đã kiểm chứng tự động nhận cấu hình qua `ConfigUtil`:
  - `MailUtil.isConfigured() = true` (sẵn sàng gửi OTP qua Gmail SMTP).
  - `CloudinaryUtil.isConfigured() = false` (chưa cấu hình `cloudinary.url`).
  - `DBUtil.getConnection()` kết nối thành công tới database `PetCare` trên `bunnny.tail1f20d2.ts.net:1433` (`Users = 24`, đã có `UserTokens`, view `EmailVerificationTokens`/`PasswordResetTokens` và đủ 4 thủ tục OTP).

## Sửa lỗi Circuit Breaker khi đăng nhập, hoàn thiện trang Reset mật khẩu Email OTP 3 bước và đầy đủ chức năng Khách hàng — 15/12/2026

- **Sửa lỗi `Remote SQL Server TCP/IP host is unreachable (circuit breaker active)`**:
  - **Nguyên nhân**: Khi chưa có `application-local.properties`, `DBUtil.getConnection()` vẫn thử kết nối TCP tới `localhost:1433` bằng thông số mẫu `CHANGE_ME` và kích hoạt circuit breaker 10 phút; đồng thời `EmailVerificationDAOImpl` và `PasswordResetDAOImpl` chưa có tầng fallback `localhost\SQLEXPRESS` khi chạy cục bộ, và database `PetCare` cục bộ chưa chạy 3 script OTP (`petcare_password_reset.sql`, `petcare_email_verification.sql`, `petcare_email_otp.sql`).
  - **Đã xử lý**:
    - `DBUtil.getConnection()` từ chối ngay khi `db.username`/`db.password` còn giá trị mẫu `CHANGE_ME` hoặc rỗng (trả `SQLState=08S01` để chuyển thẳng sang local SQL fallback mà không chờ timeout hay khóa circuit breaker).
    - Bổ sung local SQL fallback (`DBUtil.isConnectionFailure`) cho toàn bộ `EmailVerificationDAOImpl` và `PasswordResetDAOImpl`, giữ fail-open trong `hasPendingVerification` nếu bảng chưa tồn tại.
    - Cập nhật `MailUtil.isConfigured()` và kiểm tra `CHANGE_ME` trong `MailUtil.send(...)` để báo rõ khi chưa cấu hình Gmail SMTP trong `application-local.properties`.
    - Áp dụng 3 migration OTP lên SQL Server cục bộ (`localhost\SQLEXPRESS`, DB `PetCare`): đã tạo đủ `dbo.EmailVerificationTokens`, `dbo.PasswordResetTokens` (kèm cột `failed_attempts`) và 4 stored procedure OTP.
- **Trang Reset mật khẩu riêng 3 bước qua Email OTP (`/reset-mat-khau`, `/dat-lai-mat-khau`, `/doi-mat-khau`)**:
  - `AuthService`: bổ sung `requestPasswordResetByEmail`, `verifyPasswordResetOtp`, `completeVerifiedPasswordReset` (giữ nguyên các hàm cũ để tương thích test).
  - `DatLaiMatKhauServlet` + `QuenMatKhauServlet` + `datLaiMatKhau.jsp` + `login.css?v=3`: chuyển sang luồng 3 bước có thanh tiến trình rõ ràng: **Bước 1** nhập Email (nếu đang đăng nhập thì tự điền và kiểm tra khớp email tài khoản) → **Bước 2** hệ thống gửi mã OTP 6 chữ số về Gmail và người dùng nhập OTP (hỗ trợ gửi lại mã, đổi email) → **Bước 3** sau khi xác thực OTP hợp lệ mới mở form đặt mật khẩu mới (kèm thước đo độ mạnh và kiểm tra khớp).
  - Cập nhật `profile.jsp` (nút **"Reset mật khẩu"** dẫn sang `/reset-mat-khau?step=email`), `login.jsp` (link **"Quên mật khẩu?"** trỏ tới `/reset-mat-khau?step=email`) và nâng cấp giao diện `xacThucEmail.jsp`.
  - Nâng cấp `EmailTemplateUtil.buildOtpHtml(...)` đồng bộ nhận diện PetCare nhưng giữ nguyên thẻ OTP để không phá vỡ regex trong `AuthServiceTest`.
- **Hoàn thiện toàn bộ chức năng Khách hàng (`CUSTOMER`)**:
  - **Đánh giá (`/customer/danh-gia`)**: bổ sung chỉnh sửa đánh giá (`dbo.UpdateCustomerReview`) qua modal `<dialog>` + fallback `<details>` và xóa đánh giá (`dbo.DeleteCustomerReview`) trong `ReviewDAO`/`ReviewDAOImpl`, `ReviewService`, `DanhGiaServlet`, `danhGia.jsp`, `customer.js?v=4`.
  - **Thông báo (`/customer/thong-bao`)**: nối `dbo.NotificationStates` và `dbo.UserNotificationPrefs` (`NotificationPrefs`, `NotificationDAO`/`NotificationDAOImpl`, `NotificationService`, `ThongBaoServlet`, `thongBao.jsp`, `customer.css?v=4`) hỗ trợ lọc Chưa đọc/Đã ghim, đánh dấu đã đọc/chưa đọc, đánh dấu tất cả đã đọc, ghim/bỏ ghim, xóa/dọn đã đọc và lưu cài đặt nhận thông báo.
  - **Đặt lịch (`/customer/dat-lich`)**: bổ sung tự động gọi `dbo.EnsureRollingStaffShifts` trong `StaffDAOImpl.findUpcomingShifts` khi danh sách ca sắp tới trống.
  - Tạo script tổng hợp idempotent `database/petcare_customer_enhancements.sql`.
- **Kiểm chứng**:
  - Biên dịch sạch 112 file `src/main/java` và 22 file `src/test/java` (`javac --release 17`).
  - JUnit 5 suite: **122/122 PASS** (3 test tích hợp QA opt-in bỏ qua theo điều kiện môi trường).
  - Xác minh trực tiếp trên `localhost\SQLEXPRESS` (`PetCare`): tra cứu `baotgty00311@gmail.com` + `hasPendingVerification` + `AuthService.authenticate` không còn lỗi circuit breaker; thử tạo/tiêu thụ/chống dùng lại OTP trên `PasswordResetTokens` (đã dọn sạch token thử nghiệm); kiểm tra đọc thông báo/cài đặt, đánh giá và ca trực sắp tới.
  - Kiểm tra cân bằng thẻ JSTL/HTML trên 7 JSP đã sửa và cú pháp JS (`node --check assets/js/customer.js`) đều đạt.
- **Lưu ý vận hành**: Để Gmail SMTP gửi mã OTP thật ra hộp thư người dùng, cần tạo file `application-local.properties` ở thư mục gốc dự án với `mail.smtp.username`, `mail.smtp.password` (Google App Password) và `mail.smtp.from` thật, đồng thời restart/redeploy SmartTomcat để nạp class mới trong `target/classes`.

## Khôi phục tự dò `application-local.properties` trong `ConfigUtil` sau khi pull `d1c40ed` — 10/12/2026

- **Nguyên nhân**: Sau khi pull nhánh mới `d1c40ed`, `ConfigUtil.java` quay về bản chỉ tìm `application-local.properties` theo thư mục làm việc hiện tại (`user.dir`). Khi chạy SmartTomcat từ IntelliJ không đặt `-Dpetcare.config`, ứng dụng rơi về `application.properties` (`localhost:1433`, `CHANGE_ME`) và kích hoạt circuit breaker (`Remote SQL Server TCP/IP host is unreachable (circuit breaker active)`).
- **Đã xử lý**: Khôi phục hàm `resolveExternalPath(...)` trong `ConfigUtil.java` (tự động dò `application-local.properties` ngược tối đa 12 cấp từ `CodeSource` vì `WebappClassLoader` của Tomcat 10.1 trả về URL tới tận file `WEB-INF/classes/com/petcare/utils/ConfigUtil.class`, sâu 9 cấp so với thư mục gốc dự án), khai báo tường minh `<directory>target</directory>` / `<outputDirectory>target/classes</outputDirectory>` trong `pom.xml`, biên dịch lại `target/classes` và xác nhận `bunnny.tail1f20d2.ts.net:1433` đang online (`TcpTestSucceeded = True`).

## Xử lý lỗi cache Maven `angus-mail:2.0.3` — 28/11/2026

- Kiểm tra lỗi `Cannot resolve org.eclipse.angus:angus-mail:2.0.3` khi Sync Maven trong IntelliJ: `pom.xml` hợp lệ, nguyên nhân do tải `angus-mail-2.0.3.jar` bị `Read timed out` tới `repo.maven.apache.org:443`, để lại file cache lỗi `C:\Users\ADMIN\.m2\repository\org\eclipse\angus\angus-mail\2.0.3\angus-mail-2.0.3.jar.lastUpdated`.
- Đã xóa file `angus-mail-2.0.3.jar.lastUpdated` để IntelliJ/Maven có thể tải lại `angus-mail-2.0.3.jar` khi bấm Reload All Maven Projects.

## Thống kê CRUD toàn hệ thống — 26/11/2026

- Có 5 bảng nghiệp vụ với đủ thao tác thêm, đọc, sửa và xóa bản ghi qua chức năng web: `Services`, `Combos`, `Rooms`, `Shifts`, `Pets`.
- Tính cả bảng liên kết được quản lý khi sửa combo thì có 6 bảng nghiệp vụ. `ComboServices` lưu thay đổi danh sách dịch vụ bằng cách xóa liên kết cũ và thêm liên kết mới.
- Hai bảng token đặt lại mật khẩu và xác thực email có vòng đời tạo, đọc, cập nhật và dọn token tự động. Các bảng này thuộc luồng kỹ thuật xác thực.

## Review bản cập nhật GiaHung — 25/11/2026

- Phạm vi review là các thay đổi của merge `91ade6f` so với parent thứ nhất. Maven có 101 test đạt và 3 test tích hợp bỏ qua, build WAR thành công. Kiểm tra cú pháp JavaScript trình sửa ảnh đạt.
- Các điểm cần sửa ở `/profile/media`: bổ sung CSRF cho upload và xóa ảnh, trả thông báo chung thay cho chi tiết lỗi SQL/Cloudinary, và xử lý cập nhật đồng thời để dọn ảnh thực sự bị thay thế.
- Review chưa chạy luồng upload trên trình duyệt, SQL Server hoặc Cloudinary thật.

## Đổi giao diện khu vực nhân viên cho khác khách hàng 2026-11-19

Theo yêu cầu: giao diện nhân viên phải khác khách hàng để dễ phân biệt. Chưa commit.

- 3 trang `/staff/*` (`datLichTaiQuay.jsp`, `lichLamViec.jsp`, `quanLyLichHen.jsp`): đổi topbar + nút chính từ xanh ngọc `#0f766e` (trùng màu các trang khách hàng `customer/*` và trang chủ) sang **xanh indigo `#1e3a8a`**, thêm badge "KHU VỰC NHÂN VIÊN" cạnh logo PetCare trên topbar.
- `index.jsp` (trang chủ dùng chung mọi vai trò): nhãn vai trò "Nhân viên" trong dropdown tài khoản đổi màu chữ sang cùng tông indigo (`.header-user-role-tag-staff` trong `home.css`) thay vì xanh lá mặc định — để ngay từ trang chủ cũng phân biệt được đang đăng nhập vai trò gì.
- **Lưu ý kỹ thuật đã gặp khi test**: `index.jsp` có cache-bust `?v=15` cho `home.css`; đổi CSS mà không tăng số này thì trình duyệt vẫn dùng bản cache cũ (gặp đúng lỗi này khi test, nhìn mãi vẫn thấy màu cũ dù file đã sửa đúng) — đã tăng lên `?v=16`. **Lần sau sửa `home.css`, nhớ tăng số version này** nếu không sẽ thấy "không có gì đổi" dù code đã đúng.
- Test qua UI thật (`staff.demo@petcare.vn`): xác nhận bằng `getComputedStyle` lẫn mắt thường — topbar 3 trang nhân viên và nhãn vai trò trên trang chủ đều đúng màu indigo `rgb(30,58,138)`.

## Fix: đăng nhập nhân viên vẫn thấy giao diện y hệt khách hàng 2026-11-19

User báo đăng nhập STAFF xong thấy trang y hệt khách hàng. Nguyên nhân: KHÔNG phải sai đường dẫn — `LoginServlet` vẫn redirect đúng tới `/home`, và `/home` (`index.jsp`) có hiện đúng nhãn vai trò ("Nhân viên") trong dropdown tài khoản — nhưng khối link tắt (Đặt lịch, Lịch hẹn, Thanh toán...) trong dropdown đó chỉ hiện khi `loggedInRole == 'CUSTOMER'`, không có nhánh nào cho STAFF, nên nhân viên không có cách nào bấm vào 3 trang `/staff/*` đã làm (phải gõ tay URL).

- **`src/main/webapp/index.jsp`**: thêm `<c:if test="${sessionScope.loggedInRole == 'STAFF'}">` ngay sau khối của CUSTOMER, chứa 3 link: Đặt lịch tại quầy, Lịch hẹn của tôi, Lịch làm việc — cùng kiểu icon/style với khối CUSTOMER sẵn có.
- Test qua UI thật (đăng nhập `staff.demo@petcare.vn`): hover vào pill tài khoản ở góc phải trên cùng → dropdown hiện đúng 3 link mới kèm icon; bấm "Lịch hẹn của tôi" → điều hướng đúng tới `/staff/lich-hen` và hiển thị đúng dữ liệu.
- Không đụng nhánh ADMIN (đăng nhập ADMIN redirect thẳng `/admin/tai-khoan`, không qua `/home`) hay nhánh CUSTOMER.

## Đã làm "Lịch làm việc" + "Lịch hẹn nhân viên" 2026-11-19

Hoàn thiện 2 trang nhân viên còn thiếu (trước đó `LichLamViecServlet`/`LichHenNhanVienServlet` là scaffold rỗng). Chưa commit.

- **`StaffDAO`/`StaffDAOImpl`**: thêm `findShiftsForStaff(staffId, fromDate, toDate)` — như `findUpcomingShifts` có sẵn nhưng lọc theo đúng 1 nhân viên.
- **`AppointmentDAO`/`AppointmentDAOImpl`**: thêm `findServiceLinesByStaff(staffId, fromDate, toDate)` (join Appointments+Services+Users khách+Pets để có đủ tên khách/SĐT/thú cưng/trạng thái lịch hẹn) và `isSoleStaffOnAppointment(appointmentId, staffId)` (kiểm tra nhân viên này có phải người duy nhất thực hiện lịch hẹn đó không — dùng để chặn an toàn trước khi cho đổi trạng thái, vì 1 lịch hẹn combo có thể có nhiều nhân viên khác nhau cho từng dịch vụ).
- **`AppointmentServices.java`** (model): thêm các trường hiển thị `appointmentStatus`, `customerName`, `customerPhone`, `petName` (+ `getAppointmentStatusLabel()`), theo đúng pattern đã dùng cho `AppointmentBalance` trước đó.
- **`StaffScheduleService.java`** (mới): `getMyShifts(...)`, `getMyAppointments(...)`, và `advanceStatus(staffId, appointmentId, newStatus)` — chỉ cho phép CHECKED_IN/IN_PROGRESS/COMPLETED, và **chỉ khi nhân viên đó là người duy nhất** thực hiện lịch hẹn (gọi `isSoleStaffOnAppointment` trước), tránh 1 nhân viên tự ý đổi trạng thái ảnh hưởng tới phần việc của nhân viên khác trong cùng 1 lịch hẹn combo multi-staff.
- **`LichLamViecServlet`** (`/staff/lich-lam-viec`): xem ca làm việc 14 ngày tới — chỉ xem, không có hành động.
- **`LichHenNhanVienServlet`** (`/staff/lich-hen`): xem lịch hẹn được giao trong 30 ngày tới, có nút hành động theo đúng trạng thái hiện tại (CONFIRMED → nút "Check-in", CHECKED_IN → "Bắt đầu thực hiện", IN_PROGRESS → "Hoàn thành"; PENDING/COMPLETED/CANCELLED không có nút).
- 2 JSP (`staff/lichLamViec.jsp`, `staff/quanLyLichHen.jsp`) thay nội dung khung cũ; thêm link điều hướng qua lại giữa 3 trang nhân viên (đặt lịch tại quầy / lịch làm việc / lịch hẹn của tôi).

### Đã kiểm chứng
- `mvn test-compile` sạch.
- Test trên DB thật bằng tài khoản `staff.demo@petcare.vn` (user_id=4, có sẵn ca + lịch hẹn demo): `getMyShifts` ra đúng 9 ca còn lại trong 14 ngày; `getMyAppointments` ra đúng 7 lịch hẹn kèm đủ tên khách/SĐT/thú cưng. `advanceStatus` chạy đúng chuỗi CONFIRMED→CHECKED_IN→IN_PROGRESS→COMPLETED (appt#16, xác nhận lại trong DB cả `Appointments.status` lẫn `AppointmentServices.line_status` đều COMPLETED); bị từ chối đúng khi thử chuyển PENDING→CHECKED_IN (lỗi 51022).
- Test qua UI thật (đăng nhập `staff.demo@petcare.vn`/`12345678` lấy từ `docs/tk test petcare.txt` — lưu ý tài khoản `staff@petcare.vn` KHÔNG có dữ liệu demo, phải dùng đúng `staff.demo@petcare.vn`): trang Lịch làm việc hiện đúng 9 ca; trang Lịch hẹn của tôi hiện đúng 7 dòng với nút hành động đúng theo trạng thái; bấm "Check-in" cho appt#17 → báo "Đã check-in lịch hẹn #17", nút đổi thành "Bắt đầu thực hiện" ngay, đúng.

### Còn thiếu / lưu ý
- Trang "Lịch hẹn của tôi" chưa có hành động Hủy/Vắng mặt (CANCELLED/NO_SHOW) — chỉ cho đi tới (check-in → bắt đầu → hoàn thành) vì đó là nhu cầu chính; có thể bổ sung sau nếu cần.
- Khi lịch hẹn có nhiều nhân viên khác nhau (combo nhiều dịch vụ), trang chỉ hiển thị, không cho đổi trạng thái (an toàn hơn, tránh đụng việc của người khác) — chưa có nơi nào xử lý trường hợp này.

### ⚠️ Lại có người/phiên khác đang sửa code song song (lần 3)
Ngay khi viết xong mục này, `git status` cho thấy có thêm nhiều file mới hoàn toàn không phải do tôi: `AdminOperationsServlet.java`, `AdminOperationsDAO.java`, `AdminReport.java`, `AdminOperationsPolicy.java`, `docs/ADMIN_OPERATIONS.md`... Không đụng vào các file này. Nhắc lại: nên đồng bộ với nhóm trước khi merge/commit để tránh lặp lại sự cố mất code đã ghi ở mục trên.

## Sự cố merge làm mất code + khắc phục 2026-11-19 (quan trọng, đọc trước khi làm tiếp)

Sau khi merge nhiều nhánh (`PhungBao`, `Chitien`, `bao`...) vào `GiaHung` (commit `50e968a`), code working tree bị hỏng. Đã tìm và sửa xong, build sạch + test pass, nhưng có 1 thay đổi hành vi cần biết (xem mục cuối).

### Những gì bị hỏng do merge
- `ConfigUtil.java`: 2 bản load config bị dính chùm vào nhau (ngoặc `{}` không khớp) → **toàn bộ project không build được**. Không phải do tôi, do merge.
- `PaymentService.java`, `ThanhToanServlet.java` (của tôi, phần Thanh toán), `src/main/webapp/customer/thanhToan.jsp` bị merge đè về lại scaffold rỗng/trống hẳn — mất hết phần đã test UI thành công hôm trước.
- `AppointmentDAO.java` (interface) bị merge về bản cũ chỉ có 1 hàm `bookService`, trong khi `AppointmentDAOImpl.java` (bản đồng đội nâng cấp: combo, lưu trú, hủy lịch, `setStatus`...) `@Override` tới 7 hàm không khai báo trong interface đó.
- Phát hiện thêm: có **3 thiết kế `PaymentService` khác nhau** từng tồn tại song song của 3 người/phiên (tôi, `ProfileServlet.java` của đồng đội gọi `getPayableAppointments(customerId)`, và `src/test/java/com/petcare/services/PaymentServiceTest.java` của đồng đội đòi `PaymentService(PaymentDAO)` + `initiatePayment(...)` + `confirmOnlinePayment(...)`). Merge chỉ giữ lại các "người gọi" (callers), xoá mất class `PaymentService` thật.

### Đã sửa, đối chiếu theo thiết kế có sẵn (không tự bịa thêm)
- **`ConfigUtil.java`**: gộp lại thành 1 khối try/catch đúng, giữ nguyên ý định (ưu tiên `-Dpetcare.config`, sau đó `application-local.properties` ở thư mục làm việc, cuối cùng fallback đường dẫn tuyệt đối `C:/Users/Admin/Documents/GitHub/asm-jav102/...` — đúng kiểu DBUtil.java đã làm với truststore).
- **`AppointmentDAO.java`**: bổ sung đủ 6 hàm mà `AppointmentDAOImpl.java` đã implement (`bookServices`, `bookBoarding`, `findByCustomer`, `findDetailByIdForCustomer`, `cancelAppointment`, `setStatus`) — các import (`Appointments`, `ServiceBookingItem`, `LocalDate`, `List`) đã có sẵn trong file từ trước, chỉ thiếu khai báo.
- **`PaymentService.java`**: viết lại theo đúng hợp đồng mà `PaymentServiceTest.java` đòi hỏi (vì đó là thiết kế đã được test hóa, chặt hơn bản của tôi):
  - `PaymentService()` (mặc định) + `PaymentService(PaymentDAO)` (để test có thể mock).
  - `getPayableAppointments(customerId)` — giữ cho `ProfileServlet.java`.
  - `initiatePayment(customerId, appointmentId, amount, method, paymentKey)` — ghi nhận charge **PENDING** (không tự PAID), Online tự sinh `transaction_ref` dạng `PC-ONL-{appointmentId}-{timestamp}` (dự án không có cổng thanh toán thật nên không có bước nhập mã giao dịch thủ công nữa).
  - `confirmOnlinePayment(customerId, paymentId)` — khách tự xác nhận online đã thanh toán (giả lập callback cổng thanh toán) → PAID. **Chặn khách tự xác nhận thanh toán tiền mặt** (ném lỗi) — đúng ý đồ bảo mật: không cho khách tự bấm "đã trả tiền mặt" mà chưa đưa tiền thật.
  - `settleAtCounter(customerId, appointmentId, amount, method, transactionRef)` — hàm mới, dành cho **nhân viên tại quầy** (không bị chặn như trên vì nhân viên là người xác nhận trực tiếp): ghi nhận + PAID ngay. Dùng bởi `WalkInBookingService`.
- **`ThanhToanServlet.java`** (khách tự thanh toán online): đổi sang gọi `initiatePayment` rồi `confirmOnlinePayment` ngay cho ONLINE (gộp 1 lượt submit cho gọn vì không có cổng thật); với CASH chỉ `initiatePayment` rồi báo khách ra quầy, **không tự PAID nữa** (đổi hành vi so với bản tôi test hôm trước — xem mục cuối).
- **`thanhToan.jsp`**: bỏ ô nhập "mã giao dịch" thủ công (Online giờ tự sinh mã), đổi lại thứ tự dropdown + ghi chú rõ Online xác nhận ngay / Cash cần nhân viên xác nhận tại quầy.
- **`WalkInBookingService.java`**: đổi gọi `paymentService.pay(...)` (không còn tồn tại) sang `paymentService.settleAtCounter(...)`.

### Đã kiểm chứng sau khi sửa
- `mvn test-compile` sạch hoàn toàn (main + test, kể cả các class/test của đồng đội: `AdminModule`, `AdminCatalogServlet`, `QuanLyTaiKhoanServletTest`...).
- `mvn test -Dtest=PaymentServiceTest` → **3/3 PASS**.
- Test trực tiếp trên DB thật (khách mới SĐT `0911222333`): đặt lịch #19 → `initiatePayment` ONLINE → `confirmOnlinePayment` → payment PAID (appointment vẫn PENDING, đúng vì xác nhận lịch và xác nhận thanh toán là 2 việc khác nhau). Đặt lịch #20 → `initiatePayment` CASH → payment **PENDING** (đúng, chờ nhân viên) → gọi `confirmOnlinePayment` cho payment CASH này → bị từ chối đúng như thiết kế. Nhân viên tại quầy (`bookAndSettleAtCounter`) vẫn hoạt động đúng: appt#21 CONFIRMED + PAID ngay.
- Chưa test lại qua trình duyệt lần này (đã test qua code/DB trực tiếp, mức độ tin cậy tương đương lần test Payment đầu tiên trước khi test UI).

### Thay đổi hành vi cần nhóm biết
- Trước đây (bản tôi tự thiết kế, đã test UI): khách chọn CASH trên `/customer/thanh-toan` thì **PAID ngay lập tức**. Giờ theo thiết kế mới (khớp với `PaymentServiceTest.java` của đồng đội): CASH chỉ tạo yêu cầu **PENDING**, cần nhân viên xác nhận tại quầy mới thành PAID — nhưng **hiện chưa có trang nào cho nhân viên xác nhận** khoản CASH đang chờ này (đã tìm, không thấy). Đây là phần còn thiếu, cần làm tiếp nếu muốn luồng thanh toán tiền mặt tự phục vụ hoàn chỉnh.
- Appointment và Payment là 2 trạng thái độc lập: thanh toán PAID không tự động làm lịch hẹn thành CONFIRMED (trừ luồng nhân viên tại quầy, nơi cả 2 được làm cùng lúc).

### ⚠️ Đang có người/phiên khác sửa code song song ngay lúc này
Lúc viết xong mục này, `git status` cho thấy lại có thay đổi mới ở `AccountDAO.java`, `AccountDAOImpl.java`, `QuanLyTaiKhoanServlet.java`, admin JSP... (không phải do tôi). Nhiều khả năng có người đang code cùng lúc. **Nên trao đổi trong nhóm trước khi merge/commit lần tới** để tránh lặp lại y hệt sự cố ở mục này (các bản uncommitted bị merge đè mất).

## Đã làm phần "Khách vãng lai / đặt lịch tại quầy" 2026-11-19

Theo đề nghị của nhóm: khách không tự đặt lịch trên website (đến trực tiếp) thì nhân viên/lễ tân tạo lịch và thu tiền hộ ngay tại quầy, khách không cần tài khoản đăng nhập — giống mô hình "bấm bill tại quầy" của POS ngoài thị trường. Chưa commit.

- **`AppointmentDAO`/`AppointmentDAOImpl`**: thêm `setStatus(appointmentId, status, cancelReason)` gọi SP `SetAppointmentStatus` có sẵn trong DB (trước đó chưa có lớp Java nào gọi SP này).
- **`WalkInBookingService.java`** (mới): `findOrCreateCustomer(fullName, phone)` — tra theo SĐT qua `AccountDAO.findByPhone` (đã có sẵn), nếu có rồi thì tái dùng (và sửa lại tên nếu nhân viên xác nhận gõ nhầm, qua `updateProfile`), nếu chưa có thì tạo mới tài khoản CUSTOMER **không cần mật khẩu/email thật**: email sinh tự động từ SĐT theo đúng cơ chế có sẵn của `AuthService.registerCustomer` (`sdt@petcare.vn`), mật khẩu random không ai dùng để đăng nhập được (hash qua `AuthService.hashPassword`). `addPet(...)` tái dùng logic thêm thú cưng. `bookAndSettleAtCounter(...)`: gọi `BookingService.bookService` rồi **tự động chuyển PENDING → CONFIRMED ngay** (vì nhân viên đã xác nhận trực tiếp trước mặt khách) rồi gọi `PaymentService.pay` thu đủ tiền luôn.
- **`DatLichTaiQuayServlet.java`** (mới): `@WebServlet(urlPatterns = "/staff/dat-lich-tai-quay")`, cho cả STAFF và ADMIN (đã nằm trong vùng `/staff/*` mà `AuthFilter` bảo vệ sẵn, không cần sửa filter). 3 action trên cùng 1 trang: `timKhach` (tìm/tạo khách theo SĐT), `themThuCung` (thêm thú cưng cho khách đó), `datLichVaThu` (đặt lịch + thu tiền ngay, validate ONLINE phải có mã giao dịch trước khi tạo lịch để tránh kẹt ở trạng thái "đã đặt nhưng chưa thu được tiền").
- **`src/main/webapp/staff/datLichTaiQuay.jsp`** (file mới): cùng style/layout với `datLich.jsp`/`thanhToan.jsp` đã làm trước đó.
- Không đụng `LichHenNhanVienServlet`/`LichLamViecServlet` hay các module admin khác đang có người/phiên khác làm dở song song.

### Đã test thật trên DB (tầng service, gọi thẳng DB thật)
Khách vãng lai test SĐT `0977000111`: tạo mới (user_id=15, email tự sinh `0977000111@petcare.vn`) → gọi lại với tên khác → đúng cập nhật lại tên, giữ nguyên user_id. Thêm thú cưng, đặt 2 lịch hẹn (appt#16 CASH, appt#17 ONLINE kèm mã giao dịch) → cả hai đều **CONFIRMED** và **PAID** đủ ngay, biến mất khỏi `listPayable`. Đúng như thiết kế.

### Đã test qua UI thật (đăng nhập STAFF)
Dùng tài khoản `staff@petcare.vn` (mật khẩu lấy từ `docs/tk test petcare.txt` — ghi chú mật khẩu "Staff@123" trong `database/grant_auth_permissions.sql` không khớp hash thật trong DB, phải dùng file này). Luồng: đăng nhập STAFF → `/staff/dat-lich-tai-quay` → nhập SĐT `0933555777` + tên khách mới → tạo khách thành công → thêm thú cưng "Vang Lai Pet UI" → đặt lịch Grooming 20/11/2026 16:00, chọn Tiền mặt → báo **"Đã tạo và thu tiền lịch hẹn #18 cho khách Khach Vang Lai UI (0933555777)."** Kiểm tra lại DB: appt#18 status=CONFIRMED, total=150.000, đã thu đủ 150.000. Đúng toàn bộ.

Tomcat test (cổng 8081, xem mục Thanh toán bên dưới để biết cách dựng) đã dừng sau khi test xong.

### Còn thiếu / điểm cần lưu ý
- Nếu 2 nhân viên cùng lúc nhập đúng 1 SĐT khách mới (chưa từng có) thì có thể đụng độ tạo 2 user trùng SĐT (DB không có UNIQUE constraint trên cột `phone`, chỉ chặn ở tầng ứng dụng theo logic tìm-trước-khi-tạo) — rủi ro thấp trong thực tế (2 lễ tân hiếm khi nhập cùng lúc), nhưng nên biết trước.
- Chưa có cách tìm/sửa/xoá các tài khoản "khách vãng lai" này riêng biệt với khách tự đăng ký trong trang quản lý tài khoản admin (chúng chỉ là CUSTOMER bình thường, không có cờ đánh dấu riêng).
- Giống phần Thanh toán: do dự án không có cổng thanh toán thật, thu tiền tại quầy cũng được coi là thành công ngay khi nhân viên bấm xác nhận.

## Đã làm phần Thanh toán 2026-11-19

Thay cho mục "Thanh toán — làm được một phần" bên dưới: đã viết xong `PaymentService`, `ThanhToanServlet` và JSP, test thật trên DB qua `PaymentDAO`/stored procedure có sẵn. Chưa commit.

- **`PaymentService.java`** (mới, thay scaffold rỗng): `listPayable(customerId)` lọc `AppointmentBalance` còn `remainingAmount > 0` từ `PaymentDAO.findPayableAppointments`. `pay(customerId, appointmentId, amount, method, transactionRef)`: kiểm tra lịch hẹn thuộc đúng khách hàng (so với `listPayable`), số tiền > 0 và không vượt số còn nợ, `method` chỉ CASH/ONLINE, ONLINE bắt buộc `transactionRef`. Gọi `PaymentDAO.recordPayment` (SP `RecordPayment`, sinh `payment_key` UUID mới mỗi lần) rồi `setStatus(..., "PAID")` ngay (SP `SetPaymentStatus`) — **dự án chưa có cổng thanh toán thật nên coi mỗi lần submit là thu tiền mặt/chuyển khoản đã xác nhận ngay**, không có bước PENDING chờ xác nhận riêng. Map mã lỗi SQL (51016/51018/51038-51041...) sang thông báo tiếng Việt như `BookingService` đã làm với lỗi đặt lịch.
- **`ThanhToanServlet.java`** (thay scaffold rỗng): thêm `@WebServlet(urlPatterns = "/customer/thanh-toan")` (được `AuthFilter` bảo vệ theo pattern `/customer/*` có sẵn, không cần sửa filter). `doGet` nạp danh sách lịch hẹn còn nợ; `doPost` nhận `appointmentId`/`amount`/`method`/`transactionRef`, gọi `PaymentService.pay`, báo thành công/lỗi, gửi thông báo realtime qua `NotificationEndpoint` (cho khách và cho ADMIN/STAFF) giống `DatLichServlet`.
- **`src/main/webapp/customer/thanhToan.jsp`** (file mới): danh sách lịch hẹn còn nợ (tổng tiền/còn nợ dùng `fmt:formatNumber`), mỗi lịch hẹn có form chọn số tiền + CASH/ONLINE + mã giao dịch. Theo đúng style/layout của `datLich.jsp` (trang thật đang dùng), không dùng `assets/css/style.css` (CSS đó chỉ còn ở các JSP khung chưa làm).
- **`profile.jsp`**: thêm 1 thẻ "Thanh toán lịch hẹn" vào lưới shortcut (`profile-shortcut-grid`) trỏ tới `/customer/thanh-toan`, cùng mẫu với 3 thẻ có sẵn.
- Không sửa `PaymentDAO`/`PaymentDAOImpl`/schema/stored procedure — lớp DAO đã đúng từ trước.

### Đã test thật trên DB (ghi dữ liệu QA, không phải suy đoán)
Dùng tài khoản test `e2e-customer@petcare.vn` (customer_id=5), lịch hẹn test có sẵn `#1` (PENDING, total_amount=150000, chưa có payment nào) — không đụng tới lịch hẹn `#5` của `qa-smoke-20261117@petcare.test` vì `scripts/smoke-test.ps1` đang giữ slot đó để chạy lại.
- Gọi `PaymentService.pay` CASH 50.000đ → `remainingAmount` 150.000 → 100.000, payment_id=1, PAID. Đúng.
- Gọi tiếp ONLINE 100.000đ kèm `transactionRef="TEST-TXN-0001"` → hết nợ, payment_id=2, PAID, lịch hẹn biến mất khỏi `listPayable`. Đúng.
- Trả về đúng lỗi "Lịch hẹn không hợp lệ hoặc không thuộc tài khoản của bạn." khi: trả thêm cho lịch đã hết nợ, trả cho `appointmentId` không tồn tại, và trả cho lịch hẹn của khách khác (dùng `customerId` sai). Đúng cả 3.
- Chưa test qua UI thật (chưa mở trình duyệt bấm form); chỉ test tầng `PaymentService` gọi thẳng DB thật bằng một class test tạm ngoài project (không commit vào repo).
- `mvn compile` sạch, không lỗi.

### Đã test qua trình duyệt thật (UI) 2026-11-19
Không có SmartTomcat/launch.json sẵn trong repo nên tự deploy tạm: `mvn package` ra `target/petcare.war`, chạy bằng Tomcat 10.1.54 có sẵn trên máy ở `F:\apache-tomcat-10.1.54-windows-x64` — **đổi cổng sang 8081/8006** (sửa `conf/server.xml`) vì 8080/8005 đã có tiến trình Java khác đang chiếm (không phải do tôi khởi động, không đụng tới tiến trình đó). Thêm `bin/setenv.bat` set `-Dpetcare.config=F:/asm-jav102/application-local.properties`. Đã dừng Tomcat test này sau khi xong; cài đặt Tomcat đó nằm ngoài repo, vẫn còn trên máy nếu muốn dùng lại (nhớ đổi cổng lại 8080/8005 nếu muốn trùng với SmartTomcat).

Luồng test qua trình duyệt (tài khoản mới tạo qua UI, không dùng tài khoản QA cũ): đăng ký `qa-ui-test-20261119@petcare.test` → đăng nhập → thêm thú cưng "QA Pet" → đặt lịch dịch vụ Grooming ngày 20/11/2026 10:00 → ra lịch hẹn **#15** (150.000đ) → vào `/customer/thanh-toan`:
- Chọn Online, để trống mã giao dịch → đúng báo lỗi "Vui lòng nhập mã giao dịch thanh toán online.", không trừ tiền.
- Trả Tiền mặt 50.000đ → báo thành công, còn nợ cập nhật đúng 150.000 → 100.000.
- Trả Online 100.000đ kèm mã giao dịch → báo thành công, hết nợ, lịch hẹn biến mất khỏi danh sách còn phải thanh toán.
- Thẻ shortcut "Thanh toán lịch hẹn" mới thêm trên `/profile` hiển thị đúng, cùng style 3 thẻ có sẵn.

Tất cả đúng như thiết kế. Module Thanh toán coi như đã test đầy đủ cả tầng service (DB trực tiếp) lẫn UI thật.

### Còn thiếu để coi là "xong" hoàn toàn
- Chưa có nơi khách xem lại lịch sử thanh toán (`findByAppointment`) — hiện chỉ có luồng trả tiền, chưa có trang xem đã thanh toán bao nhiêu/khi nào.
- Việc coi mỗi submit là thanh toán thành công ngay (không có bước xác nhận/webhook cổng thanh toán thật) là giả định tạm vì dự án không có cổng thanh toán — nên nêu rõ với giảng viên/nhóm nếu cần mô phỏng trạng thái PENDING chờ xác nhận.

### Lưu ý: có người/phiên khác đang sửa song song (phát hiện 2026-11-19 sau khi test UI xong)
`git status` lúc này cho thấy nhiều file KHÔNG phải do tôi sửa đang ở trạng thái modified/untracked: `PROJECT_STRUCTURE.md`, `scripts/smoke-test.ps1`, `QuanLyCaLamViecServlet.java`, `QuanLyComboServlet.java`, `QuanLyDichVuServlet.java`, `QuanLyPhongServlet.java`, `QuanLyTaiKhoanServlet.java`, `QuanLyThuCungServlet.java`, các JSP admin (`quanLyCaLamViec.jsp`, `quanLyCombo.jsp`, `quanLyDichVu.jsp`, `quanLyPhong.jsp`, `quanLiTaiKhoan.jsp`), và file mới `AdminCatalogServlet.java`, `AdminCatalogDAO.java`, `AdminModule.java`, `database/admin_catalog.sql`, `assets/css/admin.css`, `assets/js/admin.js`... — có vẻ ai đó (người hoặc phiên AI khác) đang làm dở các module quản trị admin cùng lúc trên working tree này. Tôi **không đụng, không revert, không commit** các file đó — không thuộc phạm vi việc thanh toán. Nếu nhóm commit/push, cần kiểm tra kỹ tránh đụng tay vào nhau trên cùng file.

## Kiểm tra backend còn thiếu gì 2026-11-19 (đọc trực tiếp code, không suy đoán)

Phần "Tiến độ theo module" ở mục 4 bên dưới đã cũ (viết trước khi `PaymentDAOImpl` được hoàn thiện). Mục này là bản cập nhật chính xác hơn, kiểm bằng cách đọc từng file + grep `@WebServlet` để biết servlet nào thực sự có URL mapping.

### Scaffold rỗng, KHÔNG có `@WebServlet` → không hoạt động, chưa làm gì cả
- `ThanhToanServlet` (thanh toán) — không mapping, class rỗng.
- `DanhGiaServlet` (đánh giá) — không mapping, class rỗng. `ReviewDAOImpl` cũng rỗng (5 dòng).
- `LichHenKhachHangServlet`, `LichHenNhanVienServlet`, `LichLamViecServlet` (xem/quản lý lịch hẹn, lịch làm việc) — không mapping, rỗng.
- `QuanLyCaLamViecServlet` (admin quản lý ca làm việc) — không mapping, rỗng.
- `QuanLyComboServlet` (admin quản lý combo) — không mapping, rỗng. `ComboDAOImpl` cũng rỗng (5 dòng).
- `QuanLyDichVuServlet` (admin CRUD dịch vụ) — không mapping, rỗng. `ServiceDAOImpl` chỉ có 2 hàm đọc (`findActiveBookable`, `findById`) phục vụ trang đặt lịch, **chưa có thêm/sửa/xoá dịch vụ**.
- `QuanLyPhongServlet` (admin quản lý phòng) — không mapping, rỗng. `RoomDAOImpl` cũng rỗng (5 dòng).
- `QuanLyThuCungServlet` (admin quản lý thú cưng) — không mapping, rỗng. `PetDAOImpl` chỉ có hàm phục vụ đặt lịch (tìm theo chủ, tạo mới), chưa có giao diện quản lý riêng.
- `DangKyServlet`, `DangNhapServlet` — scaffold cũ, không có `@WebServlet`, là code chết/trùng lặp; bản thật đang chạy là `RegisterServlet` (`/register`, `/dang-ky`) và `LoginServlet` (`/login`, `/dang-nhap`). Nên xoá 2 file scaffold này để tránh nhầm với bản đang dùng.

### Thanh toán — làm được một phần
- `PaymentDAO` + `PaymentDAOImpl` (115 dòng): **đã triển khai thật**, gọi DB/stored procedure (`findPayableAppointments`, ghi nhận thanh toán...).
- `PaymentService`: scaffold rỗng (5 dòng) — chưa có logic nghiệp vụ nối DAO với servlet.
- `ThanhToanServlet`: scaffold rỗng, không mapping.
- Chưa có JSP thanh toán (không tìm thấy file `*thanh-toan*`/`payment*` trong `src/main/webapp`).
- → Việc còn thiếu: viết `PaymentService`, `ThanhToanServlet` (thêm `@WebServlet`), JSP thanh toán. Phần DB/DAO coi như xong.

### Đã làm, đang chạy thật (xác nhận còn đúng)
- Đăng ký/Đăng nhập/Đăng xuất: `RegisterServlet`, `LoginServlet`, `DangXuatServlet` — có mapping, dùng `AuthService`/`AccountDAOImpl` (396 dòng, đầy đủ).
- Trang chủ: `HomeServlet`.
- Hồ sơ cá nhân: `ProfileServlet` (`/profile`, `/ho-so`).
- Đặt lịch khách hàng: `DatLichServlet` (`/customer/dat-lich`) + `BookingService` + `AppointmentDAOImpl` (gọi SP `BookServiceAppointment`) + `StaffDAOImpl`, `ServiceDAOImpl` (phần đọc), `PetDAOImpl` (phần đọc/tạo) — chạy được, có test.
- Quản lý tài khoản (admin): `QuanLyTaiKhoanServlet` (`/admin/tai-khoan`) + `AccountDAOImpl`.
- Kết nối DB (`DBUtil`, `ConfigUtil`): đã xác minh kết nối thật, xem mục kiểm tra kết nối dưới.

### Tóm tắt phần backend CHƯA làm
1. Thanh toán — chỉ có DAO, thiếu Service + Servlet + JSP.
2. Đánh giá (review) — chưa làm gì (servlet + DAO đều rỗng).
3. Lịch hẹn khách hàng xem lại / lịch hẹn nhân viên / lịch làm việc nhân viên — chưa làm gì.
4. Toàn bộ trang quản trị (admin) cho: ca làm việc, combo, dịch vụ (CRUD), phòng, thú cưng — chưa làm gì (chỉ các servlet quản lý tài khoản là có thật).
5. Dọn dẹp: xoá `DangKyServlet`/`DangNhapServlet` (scaffold chết, trùng với Register/LoginServlet đang dùng thật).

## Kiểm tra kết nối database 2026-11-19

- Chạy `com.petcare.utils.DatabaseConnectionTest` với `-Dpetcare.config=F:/asm-jav102/application-local.properties` (compile bằng Maven của IntelliJ, classpath lấy qua `dependency:build-classpath`).
- Kết quả: **kết nối JDBC thành công** tới SQL Server `hung211.tail1f20d2.ts.net:1433`, database `PetCare`, đọc được `dbo.Users` = 11 dòng. Không phải dùng fallback local SQL Server.
- Không có thay đổi code; chỉ kiểm tra kết nối.

## Cập nhật 2026-11-19 — Hoàn thiện đầy đủ chức năng role Khách hàng (`CUSTOMER`) & Nâng cấp giao diện Hồ sơ

### 1. Chức năng role `CUSTOMER` đã triển khai theo đầy đủ schema `database/petcare.sql`

- **Quản lý thú cưng (`/customer/thu-cung` — `QuanLyThuCungServlet`, `PetService`, `PetDAOImpl`, `customer/quanLyThuCung.jsp`)**:
  - Đầy đủ CRUD trên `dbo.Pets` gồm tất cả cột SQL: `name`, `species`, `breed`, `weight_kg` (`> 0`, `<= 999.99`), `birth_date` (không ở tương lai), `medical_notes`, `created_at`.
  - Chặn chỉnh sửa/xóa thú cưng không thuộc tài khoản đang đăng nhập và chặn xóa thú cưng đã có lịch hẹn (đếm số lịch hẹn + xử lý lỗi SQL `51062` / `547`).
- **Đặt lịch chăm sóc & lưu trú (`/customer/dat-lich` — `DatLichServlet`, `BookingService`, `AppointmentDAOImpl`, `ComboDAOImpl`, `RoomDAOImpl`, `BusinessHoursDAOImpl`, `StaffDAOImpl`, `customer/datLich.jsp`)**:
  - Giữ tương thích 100% luồng cũ (`action=addPet`, `action=book`) cho `scripts/smoke-test.ps1`.
  - Hỗ trợ đủ 4 hình thức đặt lịch theo đúng stored procedures trong `petcare.sql`:
    1. Đặt 1 dịch vụ lẻ (`dbo.BookServiceAppointment`).
    2. Đặt nhiều dịch vụ trong cùng 1 lịch hẹn (`action=bookMulti`, truyền TVP `dbo.ServiceBookingItems`, chặn trùng dịch vụ và trùng khung giờ trên cùng thú cưng).
    3. Đặt gói Combo ưu đãi (`action=bookCombo`, truyền `@combo_id`, tự động xếp khung giờ nối tiếp theo `duration_minutes` của từng dịch vụ trong `dbo.ComboServices`, đóng băng giá `combo_price_at_booking`).
    4. Đặt phòng lưu trú (`action=bookBoarding` -> `dbo.BookBoardingAppointment`, tính số đêm và ước tính giá phòng tự động, chặn phòng `MAINTENANCE` hoặc trùng ngày).
  - Hiển thị trực tiếp giờ mở cửa (`dbo.BusinessHours`) và ca trực nhân viên 7 ngày tới (`dbo.Shifts`).
- **Lịch hẹn của tôi (`/customer/lich-hen` — `LichHenKhachHangServlet`, `customer/lichHenDanhSach.jsp`)**:
  - Xem toàn bộ lịch hẹn của khách hàng với KPI tổng quan, bộ lọc theo `status` và `appointment_type` (`SERVICE` / `BOARDING`).
  - Hiển thị đầy đủ chi tiết từng dòng dịch vụ (`AppointmentServices`), chi tiết lưu trú (`BoardingDetails`), bảng giá (`subtotal`, `adjustment`, `total`, đã trả, đang chờ, còn lại), lý do hủy và đánh giá đã gửi.
  - Hủy lịch hẹn đang `PENDING` hoặc `CONFIRMED` với lý do bắt buộc qua `dbo.SetAppointmentStatus`.
- **Thanh toán hóa đơn (`/customer/thanh-toan` — `ThanhToanServlet`, `PaymentService`, `PaymentDAOImpl`, `customer/thanhToan.jsp`)**:
  - Xem danh sách lịch hẹn còn số dư (`AppointmentBalance`) và lịch sử toàn bộ giao dịch (`CHARGE` & `REFUND`) từ `dbo.Payments`.
  - Khởi tạo thanh toán `CASH` (tại quầy, trạng thái `PENDING`) hoặc `ONLINE` (tự sinh mã tham chiếu `transaction_ref` duy nhất) có khóa chống trùng `payment_key` (UUID) qua `dbo.RecordPayment`.
  - Xác nhận giao dịch `ONLINE` đang chờ (`PAID` qua `dbo.SetPaymentStatus` mô phỏng cổng thanh toán) hoặc hủy yêu cầu `PENDING` (`FAILED`) để giải phóng hạn mức. Chặn tự xác nhận `CASH` ở phía khách hàng và chặn thanh toán vượt số tiền còn lại.
- **Đánh giá dịch vụ (`/customer/danh-gia` — `DanhGiaServlet`, `ReviewService`, `ReviewDAOImpl`, `customer/danhGia.jsp`)**:
  - Liệt kê lịch hẹn `COMPLETED` chưa đánh giá, gửi đánh giá 1–5 sao + nhận xét (tối đa 1000 ký tự) qua `dbo.SubmitReview`, xem lịch sử đánh giá đã gửi.
  - Trang chủ (`HomeServlet`) nạp đánh giá thật mới nhất từ DB (fallback về dữ liệu mặc định nếu chưa có) và escape HTML an toàn (`fn:escapeXml`) trên `index.jsp`.
- **Thông báo của tôi (`/customer/thong-bao` — `ThongBaoServlet`, `NotificationService`, `NotificationDAOImpl`, `customer/thongBao.jsp`)**:
  - Lưu lịch sử thông báo (`CONFIRMATION`, `CANCELLATION`, `OTHER`) vào `dbo.Notifications` (best-effort) kết hợp đẩy toast realtime qua WebSocket `NotificationEndpoint`; hỗ trợ lọc theo loại thông báo.
- **Nâng cấp giao diện Hồ sơ người dùng (`/profile` — `ProfileServlet`, `profile.jsp`, `assets/css/profile.css`)**:
  - Nâng cấp Hero Banner (hiệu ứng ánh sáng emerald, avatar có huy hiệu xác thực, badge trạng thái hoạt động có chấm nhịp sáng, KPI kèm icon).
  - Bổ sung thanh thống kê trực tiếp cho `CUSTOMER` (số thú cưng, lịch hẹn & số lịch đang hoạt động, số tiền cần thanh toán, số đánh giá & thông báo), dải xem nhanh "Bé cưng của bạn", thanh đo độ mạnh mật khẩu & khớp mật khẩu trực tiếp khi đổi mật khẩu, và 6 thẻ tiện ích đầy đủ.
  - Cập nhật dropdown điều hướng đầy đủ cho `CUSTOMER` ở `index.jsp`, `profile.jsp`, `services.jsp` và thanh điều hướng chung `WEB-INF/includes/customerNav.jspf`.

### 2. SQL Migration & Hỗ trợ DB Local/Remote

- Tạo script migration tăng dần (idempotent, chạy lại an toàn): `database/petcare_customer_features.sql`:
  - Cập nhật/bổ sung stored procedures: `dbo.CreatePet` (thêm tham số tùy chọn `@medical_notes`), `dbo.UpdatePet`, `dbo.DeletePet`, `dbo.ListActiveStaffForService`, `dbo.CreateNotification`, `dbo.ListUserNotifications`.
  - Cấp quyền `SELECT`/`EXECUTE` đầy đủ cho `petcare_booking_app`, `petcare_payment_app`, `petcare_admin_app`, `petcare_backend`.
  - Seed dữ liệu mẫu idempotent cho `BusinessHours` (7 ngày), `Services` (6 dịch vụ), `Combos` + `ComboServices` (3 gói combo), `Rooms` (4 phòng), `StaffSkills` và `Shifts` 14 ngày tới cho nhân viên hiện có.
- Mở rộng `DBUtil.java` hỗ trợ thêm tham số `DECIMAL`/`GUID`/`DATE`/`DATETIME2` cho fallback SQL Server local (`localhost\SQLEXPRESS`) khi server remote không truy cập được; tất cả DAO role `CUSTOMER` đều hỗ trợ cả JDBC lẫn fallback local.
- **Lưu ý triển khai trên DB chung (`hung211.tail1f20d2.ts.net`)**: cần chạy thêm 1 lần `database/petcare_customer_features.sql` bằng tài khoản quản trị DB để cấp quyền `SELECT`/`EXECUTE` và tạo các thủ tục mới (`UpdatePet`, `DeletePet`, `CreateNotification`, `ListUserNotifications`) cùng seed combo/phòng (trên máy local `localhost\SQLEXPRESS` đã chạy xong 14/14 batch thành công).

### 3. Bằng chứng kiểm thử (2026-11-19)

| Nhóm | Kết quả |
| --- | --- |
| Compile toàn bộ `src/main/java` (`javac --release 17`) | **PASS** (82 file, 0 lỗi) |
| Unit tests JUnit 5 (`src/test/java`) | **21/21 PASS** (gồm 7 test cũ + 14 test mới: `PetServiceTest`, `BookingServiceTest`, `PaymentServiceTest`, `ReviewServiceTest`) |
| E2E tích hợp trên SQL Server thật (`localhost\SQLEXPRESS`) | **24/24 PASS** — đăng ký khách tạm, tải dịch vụ/combo/phòng/giờ mở cửa/ca trực, CRUD thú cưng, đặt dịch vụ lẻ/đa dịch vụ/combo/lưu trú, chặn xóa thú cưng có lịch, hủy lịch có lý do, thanh toán `CASH` -> `FAILED`, `ONLINE` -> `PAID`, chặn trả quá số dư, chặn đánh giá lịch chưa hoàn thành, hoàn thành & gửi đánh giá, chặn đánh giá trùng, lưu & lọc thông báo; đã dọn sạch dữ liệu test tạm sau khi chạy |
| Kiểm tra cân bằng thẻ JSTL trên 10 file JSP/JSPF | **10/10 PASS** |
| Trình duyệt / Tomcat thực tế & server remote | Chưa restart Tomcat và chưa chạy lại `scripts/smoke-test.ps1` trên HTTP hoặc mở Chrome kiểm tra trực quan trang `/profile` và `/customer/*`; cần build/redeploy WAR lên Tomcat để kiểm thử giao diện trực tiếp |

### 4. Chức năng còn lại chưa triển khai (role `STAFF` & `ADMIN`)

- Các module scaffold của **STAFF** (`LichLamViecServlet`, `LichHenNhanVienServlet`) và **ADMIN** (`QuanLyDichVuServlet`, `QuanLyComboServlet`, `QuanLyPhongServlet`, `QuanLyCaLamViecServlet`) vẫn đang chờ triển khai.

---

## Kết quả kiểm thử và sửa lỗi 2026-11-17 (trạng thái trước đó)

Mục này thay thế các nhận định cũ về conflict/build bên dưới. Không còn conflict marker; code compile thành công. Đã restart SmartTomcat từ IntelliJ để nạp các lớp mới và kiểm thử trên `http://localhost:8080/asm-jav102`.

### Lỗi đã sửa và kiểm chứng

- Trang admin lỗi HTTP 500: JSTL `fmt:formatDate` không nhận `LocalDateTime`. Hiển thị `createdAt.toLocalDate()`.
- Các nút đặt lịch ở trang dịch vụ/hồ sơ và JS trang chủ nay đi tới `/customer/dat-lich`. Gỡ modal demo báo thành công giả; cả GET/POST `/dat-lich` cũ chuyển về luồng đặt lịch lưu DB.
- Escape HTML tên/email/điện thoại, thông báo và giá trị form ở trang chủ, hồ sơ, login/register, admin và đặt lịch. Đã thử chuỗi có dấu `<`, `>` và script trên tài khoản QA.
- `AuthFilter` tải lại tài khoản từ DB cho khu vực bảo vệ: khóa tài khoản/thu hồi vai trò có hiệu lực cả với session đã đăng nhập. DB lỗi trả 503 thay vì dùng quyền cũ. Hồ sơ cũng loại bỏ tài khoản bị khóa.
- `AuthService` không báo lưu hồ sơ/đổi mật khẩu thành công nếu DAO trả false; chặn tên dài hơn schema 100 ký tự.
- Admin kiểm tra email/SĐT trùng, chuẩn hóa dữ liệu, kiểm tra tài khoản tồn tại trước khi sửa và báo rõ ràng các ràng buộc DB (chủ thú cưng phải là CUSTOMER, nhân viên có ca/kỹ năng phải là STAFF, không khóa khách đang có lịch chưa kết thúc).
- Đặt lịch kiểm tra action, chiều dài dữ liệu thú cưng và dùng giờ Việt Nam khi chặn lịch quá khứ.
- Lỗi mapper thiếu `password_hash` ở phần cập nhật trước tiếp tục được xác minh qua hồ sơ và đổi mật khẩu thật bằng tài khoản QA.

### Bằng chứng kiểm thử

| Nhóm | Kết quả |
| --- | --- |
| HTTP trên Tomcat thật | **52/52 PASS**, gồm trang công khai, đăng ký, login email/SĐT, sai mật khẩu, hồ sơ, escape HTML, phân quyền, thú cưng, đặt lịch, trùng giờ/sai chủ/ngoài ca/quá khứ, admin tạo/sửa/khóa/mở/reset mật khẩu, đổi mật khẩu và logout |
| Unit/regression JUnit | **7/7 PASS**, đã quan sát test fail trước khi sửa (đặt lịch giả, tên quá dài, lưu thất bại nhưng báo thành công, session quyền cũ) |
| WebSocket | Có session đăng nhập: Open; không có session: server gửi Close |
| UI | Đã quan sát trang chủ/hồ sơ/dịch vụ bằng Chrome và restart Tomcat từ IntelliJ. Lần kiểm tra cuối bị công cụ CUA chặn vì không đọc chắc URL; không coi là đã test mọi thao tác UI |

Test tái sử dụng: `scripts/smoke-test.ps1`. Truyền `-AdminEmail` / `-AdminPassword` hoặc biến môi trường `PETCARE_QA_ADMIN_EMAIL` / `PETCARE_QA_ADMIN_PASSWORD` để kiểm tra admin. Script ghi dữ liệu QA trên DB thật, không dùng tài khoản cá nhân. Kết quả máy hiện tại ở `target/qa-smoke-results.json` (gitignore).

Tài khoản test: `qa-smoke-20261117@petcare.test`, `qa-admin-target-20261117@petcare.test`; 1 thú cưng QA và lịch hẹn test **#5, 18/11/2026 11:15** được giữ lại. Tài khoản đích admin đã được trả về CUSTOMER, hoạt động, mật khẩu QA ban đầu sau kiểm thử. Script lưu slot trong `target/qa-booking-state.json` để chạy lại không tạo thêm lịch cùng đợt.

Build/test trên máy này dùng Maven đi kèm IntelliJ:

```powershell
& 'F:/IntelliJ IDEA 2026.2/plugins/maven-plugin/lib/maven3/bin/mvn.cmd' '-Dmaven.repo.local=C:/Users/ADMIN/.m2/repository' test-compile
& 'F:/IntelliJ IDEA 2026.2/plugins/maven-plugin/lib/maven3/bin/mvn.cmd' '-Dmaven.repo.local=C:/Users/ADMIN/.m2/repository' org.apache.maven.plugins:maven-surefire-plugin:3.5.6:test
```

Surefire 3.5.4 mặc định bị treo tải provider trên máy trong lần chạy này; đã dùng 3.5.6 có sẵn để chạy đủ test, không sửa phiên bản dependency của project.

### Chức năng chưa triển khai (không đánh dấu PASS)

Thanh toán còn thiếu Service/Servlet/JSP; chỉ có model/DAO. Lịch hẹn khách hàng/nhân viên, quản lý thú cưng đầy đủ, quản lý ca/dịch vụ/combo/phòng và đánh giá còn scaffold. Những trang này chưa có nghiệp vụ để kiểm thử hoàn chỉnh; chưa tích hợp cổng thanh toán. Giá marketing trang chủ/dịch vụ vẫn là dữ liệu tĩnh, chưa đồng bộ DB.

Chưa commit/push các thay đổi của đợt kiểm thử này.

## Cập nhật 2026-11-17: hồ sơ báo thiếu password_hash

- `GetAccountById` và `ListAccounts` trong `petcare_accounts.sql` chủ động không trả `password_hash`; mapper sau merge lại luôn đọc cột này nên trang `/profile` báo lỗi.
- Sửa mapper JDBC chấp nhận kết quả không có hash, sửa mapper local tương thích cả 7 cột hồ sơ và 8 cột xác thực. Đổi mật khẩu lấy hash qua `findByIdentifier` và đối chiếu user ID trước khi xác minh mật khẩu hiện tại. Không cần thay đổi schema hay chạy lại SQL.

## Cập nhật 2026-11-17: lỗi kết nối khi đăng ký

- Tái hiện bằng `DatabaseConnectionTest`: cấu hình resource mặc định gây `UnrecoverableKeyException` (mật khẩu truststore không khớp), sau đó DAO/test chuyển sang SQL Server local qua Windows Authentication. Đây là lý do có thể thấy lỗi login Windows như `MSI\Admin` thay vì tài khoản SQL của server chung.
- Chạy cùng test với `-Dpetcare.config=F:/asm-jav102/application-local.properties` kết nối JDBC thành công tới `PetCare`, đọc được 6 tài khoản; chỉ kiểm tra đọc dữ liệu.
- `ConfigUtil` nay tự đọc `application-local.properties` trong thư mục làm việc nếu không chỉ định `-Dpetcare.config`. File này đã được gitignore. Tham số `-Dpetcare.config` vẫn được ưu tiên.
- Với Tomcat có thư mục làm việc khác, thêm VM option `-Dpetcare.config=F:/asm-jav102/application-local.properties`, build/deploy lại và restart Tomcat. Không cần tạo DB local hay cấp quyền cho tài khoản Windows để dùng DB chung.

Ghi lại ngày 2026-11-16, sau khi đọc lại toàn bộ source hiện tại trên nhánh `GiaHung`.
Đây là bản ghi hiện trạng thực tế (đã đọc code, không suy đoán), để cả nhóm dùng làm mốc đối chiếu.

**Cập nhật:** đã resolve xong 8 file conflict ở mục 2 (chọn bản "bao" làm nền vì nhiều tính năng hơn và đã có code khác phụ thuộc vào nó — `ProfileServlet`, `AuthFilter`), đồng bộ lại `QuanLyTaiKhoanServlet`/`DatLichServlet` theo API mới, sửa package `ProfileServlet`, và hoàn thiện `PaymentDAOImpl` (đang dở từ trước, chặn build). **`javac` toàn bộ `src/main/java` đã chạy sạch, không còn lỗi.** Phần "Vấn đề nghiêm trọng" dưới đây giữ lại để làm lịch sử — nay đã xử lý.

## 1. Tổng quan

- Ứng dụng web Java (Jakarta Servlet 6 + JSP + JSTL), build bằng Maven, deploy dạng WAR lên servlet container (Tomcat).
- Chủ đề: hệ thống đặt lịch chăm sóc thú cưng (PetCare) — khách hàng, nhân viên, quản trị viên.
- Database: SQL Server, tên DB `PetCare`, host `hung211.tail1f20d2.ts.net:1433` (qua Tailscale), kết nối bằng JDBC driver `mssql-jdbc`.
- Nhiều thành viên cùng code trên các nhánh riêng (`hung`/`GiaHung`, `bao`/`PhungBao`, `Chitien`, `Thanhhien`) rồi merge qua lại. Lịch sử commit gần đây có nhiều message không rõ nghĩa (`.`, `l`, `ádas`, `fgf`, `đâ`...) — dấu hiệu merge/commit vội.

## 2. ⚠️ VẤN ĐỀ NGHIÊM TRỌNG — Code hiện tại KHÔNG BUILD ĐƯỢC

Commit mới nhất (`7c002eb`, tác giả `hungpgty00316`) có **conflict marker merge chưa resolve** còn nằm trong code đã commit (không phải lỗi working-tree, đã nằm trong HEAD). 8 file bị ảnh hưởng:

- `src/main/java/com/petcare/models/Users.java`
- `src/main/java/com/petcare/services/AuthService.java`
- `src/main/java/com/petcare/daos/AccountDAO.java`
- `src/main/java/com/petcare/daos/AccountDAOImpl.java`
- `src/main/java/com/petcare/utils/SessionUtil.java`
- `src/main/java/com/petcare/utils/ValidationUtil.java`
- `src/main/java/com/petcare/controllers/LoginServlet.java`
- `src/main/java/com/petcare/controllers/RegisterServlet.java`

Mỗi file còn nguyên `<<<<<<< HEAD` / `=======` / `>>>>>>> bao` — đây là merge giữa bản của "hung" (nhánh GiaHung, cũ hơn/đơn giản hơn) và bản của "bao" (mới hơn, nhiều tính năng hơn: chuẩn hoá số điện thoại, đổi mật khẩu, cập nhật hồ sơ...). **Cần resolve conflict trước khi làm gì khác** — hiện tại `mvn compile` sẽ fail ngay ở các file này.

→ Khuyến nghị: giữ bản của "bao" làm nền (nhiều chức năng hơn: `registerCustomer`, `updateProfile`, `changePassword`, chuẩn hoá SĐT/email, hằng số `ROLE_CUSTOMER/STAFF/ADMIN`...), rồi merge thêm những phần bên "hung" chưa có (ví dụ `findByIdentifierWithPasswordHash` dùng cho login qua bcrypt — cần kiểm tra bản "bao" đã có tương đương hay chưa trước khi xoá).

## 3. Vấn đề khác cần lưu ý

- **`ProfileServlet.java`** (file mới, 117 dòng) khai báo `package com.petcare.controller;` (số ít) nhưng vật lý nằm ở thư mục `controllers/` (số nhiều). Không khớp package/thư mục — dễ gây nhầm lẫn, nên đổi lại cho nhất quán.
- **Hai hệ thống cấp quyền DB chồng chéo nhau** trong thư mục `database/`:
  - `petcare_accounts.sql` + `petcare_booking_demo.sql` (do phiên làm việc trước của tôi tạo) — theo mô hình "chỉ ghi qua stored procedure", role riêng `petcare_admin_app`.
  - `grant_auth_permissions.sql` (file mới, không rõ ai thêm) — làm ngược lại: `REVOKE` DENY trên `petcare_booking_app`/`petcare_payment_app`, rồi **GRANT trực tiếp INSERT/UPDATE trên bảng `Users`, `Pets`** cho các role đó và cho login `petcare_backend`. Đồng thời tạo lại gần như toàn bộ stored procedure quản lý tài khoản (trùng với `petcare_accounts.sql`) và tự seed 2 tài khoản mẫu `admin@petcare.vn` / `staff@petcare.vn`.
  - Hai cách này **triết lý bảo mật khác nhau** (chặn ghi trực tiếp vs cho ghi trực tiếp). Cần nhóm thống nhất chọn 1 hướng, nếu không DB sẽ ở trạng thái quyền lộn xộn tuỳ ai chạy script nào sau cùng.
- **`DBUtil.java`** đã được mở rộng rất nhiều (329 dòng, trước đây ~50 dòng): thêm "circuit breaker" khi mất kết nối TCP, và một **cơ chế fallback lạ** — khi cần, nó tạo ra một script PowerShell (mã hoá base64) để gọi `System.Data.SqlClient.SqlConnection` kết nối tới **SQL Server cài local** (`localhost\SQLEXPRESS`) khi không nối được server từ xa. Đây là cách làm khá bất thường (Java shell-out ra PowerShell để chạy SQL) — nên cả nhóm xác nhận có thật sự cần không, vì nó làm tăng bề mặt lỗi/bảo trì.

## 4. Tiến độ theo module (đọc trực tiếp từ code, dòng lệnh = ước lượng độ hoàn thiện)

| Module | Trạng thái | Ghi chú |
| --- | --- | --- |
| Kết nối DB (`DBUtil`, `ConfigUtil`) | ✅ Xong | Đã test kết nối SQL Server thật thành công (phiên trước). |
| Đăng nhập / Đăng ký (`LoginServlet`, `RegisterServlet`, `AuthService`) | ⚠️ Đang conflict | Logic đã viết đầy đủ ở cả 2 bản (hung & bao), nhưng **chưa resolve merge** nên không chạy được ngay. |
| Quản lý tài khoản — Admin (`QuanLyTaiKhoanServlet`, `AccountDAO`) | ⚠️ Đang conflict (AccountDAO/Impl) | Servlet (199 dòng) không nằm trong danh sách conflict, nhưng DAO nó gọi thì có — cần resolve DAO trước khi test lại. |
| Đặt lịch (`DatLichServlet`, `BookingService`, `AppointmentDAO`, `PetDAO`, `ServiceDAO`, `StaffDAO`) | ✅ Đã viết & test pass trên DB thật | Không bị conflict. Dùng stored procedure có sẵn `BookServiceAppointment`. |
| Hồ sơ cá nhân (`ProfileServlet`, `profile.jsp`) | 🆕 Mới (của "bao") | Chưa review kỹ, có vấn đề package (mục 3). |
| Đăng xuất (`DangXuatServlet`) | ✅ Xong | Dùng `SessionUtil.clearSession`. |
| Thanh toán (`ThanhToanServlet`, `PaymentDAO`, `PaymentService`) | 🚧 Đang làm (bị dừng giữa đường) | Đã có: model `Payments`, `AppointmentBalance`, interface `PaymentDAO` (24 dòng). **Chưa có**: `PaymentDAOImpl`, `PaymentService`, `ThanhToanServlet`, JSP. Stored procedure `RecordPayment`/`SetPaymentStatus` đã có sẵn trong `petcare.sql`, role `petcare_payment_app` đã gán cho `petcare_backend` — không cần thêm SQL mới cho phần core, chỉ cần viết code Java. |
| Lịch hẹn (khách hàng/nhân viên), Quản lý thú cưng, Combo, Dịch vụ, Phòng, Ca làm việc, Đánh giá | ❌ Chưa làm | Toàn bộ servlet/DAO liên quan vẫn là scaffold trống (`"Scaffold only..."`), ví dụ `LichHenKhachHangServlet`, `QuanLyThuCungServlet`, `QuanLyComboServlet`, `QuanLyDichVuServlet`, `QuanLyPhongServlet`, `QuanLyCaLamViecServlet`, `DanhGiaServlet`, `LichLamViecServlet`, `LichHenNhanVienServlet`. |

## 5. Trạng thái Database thật (đã xác minh bằng kết nối trực tiếp, phiên trước)

- Đã có dữ liệu mẫu: 1 dịch vụ ("Grooming & Tắm sấy"), giờ mở cửa đủ 7 ngày, 1 nhân viên demo + kỹ năng + ca làm việc 14 ngày tới (từ `petcare_booking_demo.sql`), cộng thêm tài khoản `admin@petcare.vn` / `staff@petcare.vn` (từ `grant_auth_permissions.sql`), và vài tài khoản/lịch hẹn test do tôi tạo khi kiểm thử (`e2e-test-admin@petcare.vn`, `e2e-customer@petcare.vn`...).
- Các stored procedure cốt lõi cho Booking & Payment (`BookServiceAppointment`, `BookBoardingAppointment`, `SetAppointmentStatus`, `RecordPayment`, `SetPaymentStatus`, `SubmitReview`) đã có sẵn từ đầu trong `petcare.sql`, có trigger kiểm tra tính toàn vẹn rất chặt (trùng giờ nhân viên/thú cưng, đúng ca làm việc, đúng giờ mở cửa, số tiền thanh toán không vượt tổng hoá đơn...).

## 6. Việc cần làm tiếp (đề xuất thứ tự)

1. **Resolve 8 file conflict ở mục 2** — bắt buộc trước tiên, nếu không code không build được.
2. Thống nhất lại 1 trong 2 hướng cấp quyền DB (mục 3), xoá/gộp file SQL còn lại để tránh nhầm.
3. Sửa package của `ProfileServlet.java` cho khớp thư mục.
4. Hoàn thiện module Thanh toán (`PaymentDAOImpl`, `PaymentService`, `ThanhToanServlet`, JSP) — đang làm dở.
5. Các module còn ❌ chưa làm ở mục 4, ưu tiên theo nhu cầu nhóm (gợi ý: Lịch hẹn khách hàng/nhân viên nên làm sớm vì Đặt lịch & Thanh toán đều cần nó để khách xem lại).

- Kiểm chứng: compile các lớp liên quan thành công; test chỉ đọc trên DB thật tải danh sách và hồ sơ từng tài khoản: PASS (9 tài khoản). Chưa xác minh qua trình duyệt hoặc ghi đổi mật khẩu.

## Kiểm tra Chrome qua điều khiển máy (2026-11-17)
- Đã quan sát trang chủ và mở trang đăng nhập tại http://localhost:8080/asm-jav102/login thành công.
- Chưa hoàn tất đăng nhập hoặc kiểm tra profile: công cụ phát hiện thao tác người dùng cùng cửa sổ nên dừng thao tác tự động. Chưa ghi dữ liệu ứng dụng trong lần kiểm tra này.

## Kết quả kiểm tra giao diện Chrome (2026-11-17)
- Đã điều khiển Chrome mở /profile với phiên CUSTOMER đang đăng nhập: trang tải đủ thông tin và không còn thông báo lỗi password_hash.
- Trang /services.jsp tải được nhưng các liên kết Đặt lịch vẫn trỏ /login, nút Đặt lịch chăm sóc ngay trỏ /register dù phiên đã đăng nhập; cần nối về luồng đặt lịch thật.
- Chỉ kiểm tra điều hướng và hiển thị; chưa submit sửa hồ sơ, đổi mật khẩu, đặt lịch hoặc thanh toán qua UI.

## Hướng dẫn xoá tài khoản test (2026-11-19)

- Đã cung cấp câu SQL cho người dùng tự chạy trong SSMS, nhắm đúng email E2E/QA đã ghi nhận: e2e-test-admin@petcare.vn, e2e-customer@petcare.vn, qa-smoke-20261117@petcare.test, qa-admin-target-20261117@petcare.test.
- Giữ tài khoản admin/staff chính và staff.demo (nhân viên demo có kỹ năng/ca làm việc). Không tự thực thi xoá trên DB.
- Xoá trong transaction với XACT_ABORT và TRY/CATCH; nếu có khoá ngoại từ thú cưng/lịch hẹn thì rollback toàn bộ. Schema chặn xoá lịch đã công bố và thanh toán bằng trigger; không tắt trigger trong câu lệnh hướng dẫn.

## Hướng dẫn tạo quản trị web (2026-11-19)

- Cung cấp SQL INSERT tài khoản ADMIN đang hoạt động, dùng email admin.web@petcare.vn và hash BCrypt mẫu của mật khẩu Admin@123 từ database/grant_auth_permissions.sql.
- Có kiểm tra email tồn tại để không ghi đè tài khoản cũ; không tự chạy SQL trên database. Người dùng nên đổi mật khẩu sau khi đăng nhập.

## Quản lý tài khoản và quyền quản trị — cập nhật 2026-11-19

Phạm vi người dùng xác nhận: chỉ quản lý tài khoản và quyền quản trị.

- Kiểm tra `QuanLyTaiKhoanServlet`, `AccountDAO/Impl`, `AuthFilter`, `SessionUtil`, trang quản lý tài khoản và script smoke test.
- Bổ sung token CSRF theo session cho cả bốn form tạo/sửa/khóa-mở/reset mật khẩu. POST thiếu/sai token trả HTTP 403 trước khi gọi DAO; mở GET `/admin/tai-khoan` để lấy token.
- Không hiểu trạng thái thiếu/sai thành khóa tài khoản; chỉ nhận `true`/`false`. Mã tài khoản phải là số nguyên dương.
- Tạo tài khoản đặt active rõ ràng và kiểm tra DAO trả ID hợp lệ trước khi báo thành công. Reset mật khẩu kiểm tra tài khoản tồn tại trước khi ghi.
- Giữ các quy tắc hiện có: chỉ ADMIN quản lý tài khoản, không tự khóa/tự bỏ quyền; filter xác minh trạng thái/vai trò từ DB mỗi request tới khu vực bảo vệ.
- Thêm 9 test servlet bằng DAO giả: token thiếu/sai, token hợp lệ, trạng thái sai, tự khóa, tự bỏ quyền, reset đích không tồn tại, tạo admin và CUSTOMER bị chặn. Ba test tái hiện đã quan sát FAIL trước sửa, PASS sau sửa.
- Kết quả: test-compile và toàn bộ 16 test JUnit PASS (Surefire 3.5.6 offline, Maven IntelliJ, repo local C:/Users/ADMIN/.m2/repository). Kiểm tra cú pháp PowerShell và git diff --check đạt. Script smoke tự lấy token trước POST admin.
- Chưa chạy smoke HTTP trên Tomcat/ghi dữ liệu DB thật trong lần này, chưa deploy/restart Tomcat, chưa commit/push. Các thay đổi thanh toán đang xuất hiện từ phiên khác được giữ nguyên, không thuộc phần triển khai này.

## Đối chiếu các trang admin 2026-11-19

- Kiểm tra trực tiếp 5 JSP trong src/main/webapp/admin và 6 QuanLy*Servlet.
- Quản lý tài khoản: có Servlet mapping /admin/tai-khoan, GET/POST, DAO và form thật; có test tự động, đợt sửa mới chưa xác minh lại trên Tomcat.
- Dịch vụ, combo, phòng, ca làm việc: 4 JSP chỉ hiển thị trang khung chờ triển khai; Servlet tương ứng chưa mapping/xử lý request. ComboDAOImpl và RoomDAOImpl còn rỗng.
- Quản lý thú cưng: Servlet còn scaffold, chưa có trang trong thư mục admin.
- Kết luận: chưa đủ toàn bộ trang admin. Lần làm trước chỉ bổ sung quản lý tài khoản/quyền quản trị theo phạm vi người dùng đã chọn.

## Chẩn đoán máy thành viên timeout SQL (2026-11-19)
- Ảnh SSMS: TCP Provider timeout, Error 258 khi tới 100.90.157.31:1433; chưa đủ căn cứ kết luận lỗi login/password.
- Kiểm tra máy chủ hiện tại: MSSQL$SQLEXPRESS và Tailscale Running; netstat xác nhận 0.0.0.0:1433 LISTENING và ESTABLISHED từ hai IP Tailscale khác. Đây là kết nối TCP, chưa khẳng định từng kết nối đã xác thực SQL thành công.
- Cần kết quả tailscale status, tailscale ping 100.90.157.31 và Test-NetConnection 100.90.157.31 -Port 1433 trên đúng máy thành viên bị lỗi. Xem IP/tài khoản Tailscale máy đó để phân biệt kết nối tailnet, policy theo nguồn hoặc firewall theo nguồn. Chưa thay đổi cấu hình mạng/firewall/schema.

## Hoàn thiện và kiểm thử các trang admin — 2026-11-19 (thay thế nhận định admin còn scaffold)

- Đã triển khai dịch vụ, combo, phòng, ca làm việc và thú cưng: danh sách, form tạo/sửa, xóa có ràng buộc, menu kết nối quản lý tài khoản. Servlet admin cũ đã có mapping thật. JSP cũ redirect về Servlet.
- Dùng AdminModule + AdminCatalogServlet + AdminCatalogDAO cho vòng đời CRUD chung; không thay đổi DAO đặt lịch hiện có. Ghi qua 11 stored procedure trong database/admin_catalog.sql; transaction giữ combo và các dịch vụ nhất quán, giữ nguyên trigger/khóa ngoại.
- Validation, ADMIN/CSRF, escape HTML, thông báo lỗi DB, redirect sau thành công; form không biến thành bản sửa trống khi xóa thất bại.
- Kiểm thử cuối: 27/27 JUnit (gồm test DB tích hợp nhiều trường hợp CRUD, trùng ca/phòng, tham chiếu và rollback lỗi bảng con); 69/69 HTTP catalog + phân quyền/CSRF và 13/13 HTTP quản lý tài khoản. Build WAR và kiểm tra cú pháp PowerShell/git diff --check đạt.
- Đã quan sát trình duyệt thật ở login admin, trang dịch vụ và phòng; chưa bấm toàn bộ form bằng browser hoặc kiểm tra viewport mobile.
- Môi trường kiểm thử: DB riêng PetCareAdminQA_ee134de11d + Tomcat QA loopback port 18089. Thao tác CRUD mới không chạy trên PetCare chính. Fixture catalog đã dọn; DB và process QA dọn sau test.
- IMPORTANT: tự động duyệt đã từ chối cài migration vào PetCare chính vì thay đổi schema/quyền lâu dài cần phê duyệt cụ thể. Migration/code/WAR đã sẵn sàng để duyệt; DB chính chưa được áp dụng, chưa deploy/restart server chính.
- Chi tiết và điều kiện triển khai: docs/ADMIN.md. Báo cáo ở target/surefire-reports, target/admin-http-results.json và target/admin-account-http-results.json. Chưa commit/push; giữ nguyên thay đổi thanh toán và file của phiên khác.

## Hoàn thiện giao diện 6 trang admin — 2026-11-19

- Đồng bộ giao diện tài khoản/dịch vụ/combo/phòng/ca/thú cưng: sidebar PetCare, breadcrumb, avatar, số bản ghi, form, bảng, badge và trạng thái tiếng Việt. Form tạo tài khoản đóng/mở bằng details; label liên kết input bằng ID.
- Thêm tìm kiếm không dấu và bộ lọc ngay trong bảng, số kết quả/không có kết quả. Giá định dạng Việt Nam, hiển thị tên chủ/nhân viên; giữ toàn bộ tên input/action/CSRF và URL backend.
- CSS responsive: sidebar desktop, menu cuộn ngang mobile, bảng cuộn riêng không kéo rộng trang. Fragment JSP có pageEncoding UTF-8 riêng (đã phát hiện và sửa lỗi dấu khi chạy Jasper).
- Kiểm tra đủ 6 trang HTTP 200 qua Tomcat preview fixture, trình duyệt desktop 1440x1000 và mobile 390x844 không tràn toàn trang. Tìm không dấu/lọc/mở form/focus/chuyển sửa sang thêm mới/chặn giá âm đạt. Không có input/select thiếu label ở lượt kiểm tra.
- Build WAR và 26 test JUnit PASS; 1 test DB tích hợp bỏ qua trong lượt sửa UI. Node syntax, selector HTTP test và git diff --check đạt. Không kết nối/ghi DB trong preview.
- Test hộp xác nhận xóa bị công cụ browser chặn ở focus, không tính PASS; khôi phục tab/viewport bằng API chưa thành công. Auto-review từ chối chụp cửa sổ host do có thể lộ nội dung ngoài preview; chỉ dùng ảnh từ tab preview đã lưu trước đó.
- Chi tiết: docs/ADMIN_UI.md; ảnh target/admin-ui-screenshots/desktop.jpg và mobile.jpg. Fixture/servlet preview chỉ ở target, không đưa vào WAR chính. Chưa deploy server chính, không áp dụng migration SQL đang chờ duyệt; chưa commit/push. Process preview dọn sau kiểm tra.

## Bảo vệ tài khoản ADMIN khỏi quản trị viên khác — 2026-11-19

- Theo yêu cầu người dùng: tài khoản ADMIN được bảo vệ trong trang quản lý tài khoản; không cho khóa/mở, hạ quyền, sửa hồ sơ hoặc reset mật khẩu ADMIN tại đây. Admin dùng trang hồ sơ cá nhân để tự cập nhật thông tin/đổi mật khẩu.
- QuanLyTaiKhoanServlet từ chối cả request POST gửi trực tiếp, kể cả có CSRF hợp lệ. Chặn hạ quyền trước rồi khóa và thay email/reset mật khẩu để chiếm tài khoản. Tài khoản STAFF/CUSTOMER vẫn quản lý bình thường; vẫn cho tạo/nâng tài khoản lên ADMIN.
- AccountDAO/Impl bổ sung updateManagedProfile, setManagedActive, resetManagedPassword: kiểm tra lại người thao tác còn ADMIN đang hoạt động và đích không phải ADMIN, khóa đọc UPDLOCK/HOLDLOCK và ghi cùng connection/transaction. Nếu đích vừa được nâng ADMIN sau kiểm tra Servlet thì DAO vẫn chặn. Không dùng fallback sang DB khác cho các thao tác này. Procedure hiện có và fallback SQL đều nằm sau kiểm tra, trong cùng transaction; đổi trạng thái không ghi lại role.
- JSP ẩn toàn bộ form khóa/sửa/reset của hàng ADMIN, hiển thị badge Được bảo vệ; hàng chính mình có liên kết /profile. JSP fixture HTTP 200: ADMIN không có form quản lý, STAFF vẫn có đủ 3 form. Không ghi DB trong lượt này, không cần migration mới.
- Đã quan sát 4 regression test FAIL trước sửa; sau sửa 13 test Servlet + 11 test DAO protection + 6 test AuthService/AuthFilter = 30/30 PASS. Test DAO dùng JDBC giả, gồm thay đổi vai trò sau kiểm tra, quyền người thao tác bị thu hồi, inactive, missing target, lỗi SQL rollback, phân biệt hoa thường, thứ tự tham số fallback và thao tác bình thường.
- Kiểm tra cuối: compile toàn bộ Java vào thư mục kiểm tra riêng thành công; toàn bộ suite 55 PASS, 1 integration test opt-in SKIPPED; WAR build thành công. Lỗi API thanh toán từ phiên song song từng chặn build đầu lượt đã hết ở lần kiểm tra cuối; không sửa phần thanh toán trong thay đổi này.
- Script scripts/test-admin-accounts.ps1 bổ sung các POST tấn công tài khoản ADMIN trên môi trường QA disposable; phần HTTP mới chưa chạy với DB thật. Process render JSP fixture đã dừng. Chưa deploy/restart Tomcat chính, chưa commit/push.

## Bổ sung quản lý lịch hẹn và báo cáo admin — 2026-11-19

- Theo yêu cầu người dùng, đã có /admin/lich-hen và /admin/bao-cao trong menu admin. Lịch: lọc theo ngày bắt đầu/trạng thái/loại/từ khóa, phân trang 25, xem khách/thú cưng/dịch vụ/nhân viên/phòng/giao dịch, chuyển trạng thái hợp lệ bằng procedure hiện có; hủy có lý do, chặn stale POST và xác minh ADMIN trong transaction. Tạo lịch dùng luồng tại quầy đã có.
- Báo cáo kỳ tối đa 366 ngày: lịch tạo theo trạng thái, khách/thú cưng mới, tiền thu/hoàn PAID theo ngày xác nhận, thực thu, top dịch vụ, biểu đồ ngày và CSV. Tổng tiền tính độc lập dòng dịch vụ để không cộng trùng; không tính PENDING/FAILED. Không cần schema/procedure mới.
- Giải thích Thú cưng: hồ sơ thuộc khách, tái dùng cho các lần đặt dịch vụ/lưu trú; khách quản lý trong hồ sơ cá nhân, admin xem toàn hệ thống. Phát hiện QuanLyThuCungServlet hiện trở lại scaffold nên nối lại /admin/thu-cung với module PETS; kiểm tra GET thật 200 và thấy dữ liệu QA.
- Full suite: 71 PASS/1 integration cũ SKIPPED; thêm test thiếu status rồi nhóm 15 test liên quan PASS (72 ca khác nhau đã thực thi đạt). Hai test SQL mới chạy trên DB PetCareOperationsQA_3de63ace04 với schema/fixture thật; 29/29 HTTP PASS, JSP desktop/mobile 1440/390 không tràn toàn trang. Build WAR, JS/PowerShell syntax, git diff --check đạt. Thử DENY ghi trực tiếp trên QA vẫn cập nhật qua procedure thành công.
- Không ghi nghiệp vụ hay đổi quyền/schema DB chính. Server/DB QA dọn sau test, cấu hình QA tạm xóa. Chưa deploy/restart server chính; chưa commit/push. Công việc lịch nhân viên của phiên khác giữ nguyên.
- Chi tiết định nghĩa chỉ số, test, ảnh và chạy lại: docs/ADMIN_OPERATIONS.md; báo cáo target/admin-operations-http-results.json, ảnh target/admin-operations-screenshots.

## Kiểm tra giao diện staff — 19/11/2026
Đã sửa menu/header responsive cho 3 trang staff, nhãn form, escape dữ liệu khách, giữ context khi lỗi thêm pet, CSRF cho POST và bảo vệ JSP qua WEB-INF. 35 kiểm tra HTTP đạt trên QA riêng; Maven 79 test (76 đạt, 3 tích hợp bỏ qua), WAR build thành công. Kiểm tra trình duyệt desktop/mobile 390px đạt. Chưa thử thu tiền thực tế; xem docs/STAFF_UI_REVIEW.md về giới hạn thanh toán và lịch nhiều nhân viên. Không đổi database PetCare chính.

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

Theo yêu cầu người dùng: link "Quên mật khẩu?" trên `login.jsp` trước đó chết (trỏ về chính `/login`). Đã làm theo thứ tự thư viện → cấu hình → logic như yêu cầu.

- Thêm `jakarta.mail-api:2.1.3` + `org.eclipse.angus:angus-mail:2.0.3` vào `pom.xml`. `MailUtil.send(to, subject, htmlBody)` (mới, trong `utils`) gửi qua Gmail SMTP (`smtp.gmail.com:587`, STARTTLS, App Password — không dùng mật khẩu Gmail thật).
- Cấu hình `mail.smtp.*` theo đúng pattern đã có với DB: placeholder an toàn trong `src/main/resources/application.properties` (đóng gói vào WAR), giá trị thật trong `application-local.properties` ở root (git-ignored, không đóng gói).
- Luồng: `/quen-mat-khau` (GET form, POST gửi email — **luôn trả lời chung chung** dù định danh có tồn tại hay không, chống dò email/SĐT) → email chứa link `/dat-lai-mat-khau?token=...` (hết hạn 15 phút, dùng 1 lần) → `/dat-lai-mat-khau` đặt mật khẩu mới.
- **Bảo mật token**: chỉ lưu SHA-256 hash của token (32 byte `SecureRandom`, Base64 URL-safe) trong DB — không bao giờ lưu token gốc, giống cách không lưu mật khẩu gốc. Mỗi lần yêu cầu mới sẽ xoá token chưa dùng cũ của user đó.
- `database/petcare_password_reset.sql`: bảng `dbo.PasswordResetTokens` (idempotent) + 2 procedure (`CreatePasswordResetToken`, `ConsumePasswordResetToken`) + GRANT cho role `petcare_admin_app`. **Đã chạy xong trên DB chính** (gặp lỗi "CREATE TABLE/PROCEDURE permission denied" khi chạy bằng tài khoản `petcare_backend` — phải đăng nhập SSMS bằng tài khoản db_owner/sysadmin mới chạy được; đã chạy lại đúng cách và xác nhận OK).
- `AuthService` thêm `requestPasswordReset`/`resetPasswordWithToken`; việc gửi mail đi qua interface nội bộ `AuthService.MailSender` (mặc định = `MailUtil::send`) để test không gọi mạng thật — ban đầu quên làm việc này, 1 test JUnit thực sự gửi mail thật mất ~5 giây mới phát hiện ra, đã sửa.
- Test: 5 test mới trong `AuthServiceTest`. Maven 87 test: 84 đạt, 3 tích hợp DB bỏ qua; build WAR đạt (đã kiểm tra file `application.properties` đóng gói trong WAR chỉ có placeholder, không lộ App Password thật).
- **Đã commit và push lên `origin/Thanhhien`** (`a01734c`). Chi tiết & giới hạn đã biết (chưa có rate-limit chống spam yêu cầu reset): docs/PASSWORD_RESET.md.

## Xác thực email khi đăng ký qua Gmail SMTP — 20/11/2026

Tiếp theo tính năng quên mật khẩu ở trên — theo yêu cầu người dùng, tài khoản mới đăng ký phải xác thực email qua link gửi về Gmail trước khi được đăng nhập (không chỉ gửi mail chào mừng thông thường).

- `AuthService.registerCustomer` thêm tham số `verifyPageBaseUrl`, vẫn tạo tài khoản `is_active = true` như cũ (**không đổi gì ở bảng `Users` hay procedure `GetAccountById`/`FindAccountByIdentifier` đang chạy sẵn trên DB chính** — tránh phải sửa + chạy lại migration cũ bằng tay thêm 1 lần nữa).
- Trạng thái "đang chờ xác thực" chỉ suy ra từ việc **còn tồn tại 1 token `EmailVerificationTokens` chưa dùng/chưa hết hạn cho user đó** — bảng + 2 procedure hoàn toàn mới, độc lập, không đụng tới DAO/procedure cũ nào. `AuthService.authenticate` chặn đăng nhập nếu còn token này, với thông báo riêng (khác "tài khoản bị khóa" của admin).
- **Đã cố ý thiết kế chống khoá tài khoản vĩnh viễn khi mail lỗi**: trong `registerCustomer`, gửi email TRƯỚC, chỉ lưu token NẾU gửi thành công — nếu Gmail SMTP lỗi, tài khoản mới không bị chặn đăng nhập (vì chặn mà người dùng chưa từng nhận được link, phải chờ 24h mới hết hạn, sẽ tệ hơn không có tính năng). Đồng thời `EmailVerificationDAOImpl.hasPendingVerification` **không bao giờ throw lỗi** (fail-open) — nếu quên chạy migration hoặc DB trục trặc, đăng nhập của mọi tài khoản khác vẫn hoạt động bình thường, tính năng chỉ "chưa bật" cho tài khoản đó.
- `database/petcare_email_verification.sql`: bảng `dbo.EmailVerificationTokens` + `CreateEmailVerificationToken`/`ConsumeEmailVerificationToken` + GRANT EXECUTE 2 procedure + **GRANT SELECT trực tiếp trên bảng** (vì việc kiểm tra "còn token chờ không" là SELECT thuần không qua procedure, nên không được hưởng ownership chaining). **Chưa áp dụng DB chính** — cần ai đó trong nhóm tự chạy file này bằng tài khoản db_owner/sysadmin (không phải `petcare_backend`) trước khi tính năng hoạt động thật; trước khi chạy, đăng ký tài khoản vẫn hoạt động bình thường (không bị chặn đăng nhập) nhờ thiết kế fail-open ở trên.
- `XacThucEmailServlet` (`/xac-thuc-email`) tiêu thụ token rồi redirect về `/login` kèm thông báo — tái dùng khung alert có sẵn của `login.jsp`, không tạo JSP mới.
- Dùng lại nguyên `MailUtil`/`AuthService.MailSender` và hàm sinh/băm token (đổi tên `generateResetToken` → `generateSecureToken` để dùng chung cho cả 2 tính năng) đã viết ở mục trên — không viết lại logic trùng lặp.
- Test: 6 test mới trong `AuthServiceTest`. Maven 93 test: 90 đạt, 3 tích hợp DB bỏ qua; build WAR đạt.
- **Đã commit và push lên `origin/Thanhhien`** (`f060a00`). Chi tiết & giới hạn đã biết (chưa có nút gửi lại email xác thực): docs/EMAIL_VERIFICATION.md.

## Tổng hợp báo cáo PetCare giai đoạn 1 — 2026-11-26

- Đã bổ sung giới thiệu, phạm vi, chức năng, Use Case, ERD ba mức và bốn ví dụ CRUD vào [báo cáo tổng hợp](https://docs.google.com/document/d/1Top9L6ZTsECizQXpI7fEzXNIo6A-lIyb0EBB8Rf49oU/edit). Có sáu hình và liên kết đến bốn báo cáo Lab, gồm từ điển dữ liệu và DDL ở Lab 3.
- Đã đọc lại Google Docs để xác nhận đủ bảy mục, sáu hình, bốn ví dụ và bốn liên kết.

## Bổ sung các chức năng làm thêm vào báo cáo — 2026-11-26

- Đã thêm mục riêng gồm bảy nhóm chức năng mở rộng của PetCare vào Google Docs. Đã đối chiếu nội dung với tài liệu dự án và đọc lại đủ bảy nhóm sau khi lưu.
- Đã ghi rõ tiêu đề Phần làm thêm 1 đến Phần làm thêm 7 trong báo cáo và kiểm tra đủ bảy tiêu đề.
- Đã viết chi tiết cách thao tác, điều kiện và kết quả cho bảy phần làm thêm trong Google Docs. Đã đọc lại đủ bảy phần và xác nhận mục thiết kế Figma vẫn có trong báo cáo.
- Đã thêm mục lục ở đầu báo cáo, gồm 16 liên kết nội bộ đến các mục chính, nhóm chức năng làm thêm, bảy phần làm thêm và thiết kế Figma. Đã kiểm tra từng liên kết trỏ tới đúng tiêu đề.
- Đã chỉnh trình bày mục lục với tiêu đề xanh đậm, đường kẻ, nền nhạt theo nhóm và khoảng cách dòng dễ đọc. Đã kiểm tra đủ 16 liên kết nội bộ sau khi định dạng.
- Đã thiết kế lại mục lục thành hai cột, dùng nền xanh nhạt và viền mảnh. Đã kiểm tra đủ 16 liên kết và bỏ danh sách mục lục cũ sau khi xác nhận nội dung khớp.

## Kiểm tra kết nối DB ngày 2026-11-26
- Compile các lớp ConfigUtil, DBUtil, DatabaseConnectionTest hiện tại vào target/db-check rồi chạy truy vấn chỉ đọc ngoài sandbox.
- JDBC trực tiếp tới hung211.tail1f20d2.ts.net:1433 thất bại, SQLState 08S01: No such host is known (không phân giải được tên máy chủ). Chưa tới bước xác thực SQL.
- DatabaseConnectionTest kết nối thành công bằng fallback SQL Server local, DB PetCare, COUNT dbo.Users = 17. Kết quả này chỉ xác nhận DB local, không xác nhận server Tailscale dùng chung hoạt động.
- Không sửa cấu hình, quyền, schema hoặc dữ liệu trong lần kiểm tra này.

## Đã tìm và xử lý nguyên nhân DNS SQL — 2026-11-26
- Tailscale hiện Running; hostname Bunnny, DNS bunnny.tail1f20d2.ts.net, IP 100.90.157.31. Tên hung211.tail1f20d2.ts.net cũ không còn phân giải được.
- SQL Server TCP Enabled, ListenOnAllIPs, 0.0.0.0:1433 LISTENING. DNS mới phân giải đúng về 100.90.157.31.
- Đã thử JDBC trực tiếp bằng hostname mới: PetCare, server DESKTOP-VO3JCGJ\SQLEXPRESS, 17 tài khoản; không dùng fallback.
- Đã thay hostname cũ bằng mới trong application-local.properties trên máy này (file gitignore); không đổi tài khoản, mật khẩu, TLS hoặc dữ liệu. Thành viên phải tự cập nhật file local/DB_URL vì file local không đi theo Git.
- Khởi động lại Tomcat sau khi thay cấu hình để ConfigUtil nạp lại và xóa trạng thái circuit breaker cũ.

## Bốn trang nhân viên theo Figma — 2026-11-28
- Đối chiếu 4 frame staff: 95:1320, 95:2320, 95:2752, 96:3291 trong file C1YfkM54eOBDw7S4SVdBa4; dùng skill figma-design-to-code.
- Sidebar xanh sáng/mint, đủ 4 menu; lọc lịch theo ngày/tìm kiếm/trạng thái, ghi chú sức khỏe; ca trực theo tuần/khoảng ngày kèm kỹ năng và giờ mở cửa; tóm tắt đơn quầy; tổng quan/list/history tiền mặt.
- StaffViewPolicy + 8 test mới; StaffWorkspaceDAO chỉ SELECT. Không đổi quyền hoặc nghiệp vụ ghi thanh toán. Số thu hôm nay là toàn hệ thống vì schema chưa ghi cashier/shift.
- Maven 112 test: 109 đạt, 3 tích hợp bỏ qua. 12 preview render và 16 tổ hợp responsive đạt; 4 truy vấn chỉ đọc chạy thành công. WAR build đạt; chưa deploy Tomcat chính.
- Chi tiết các phần triển khai, chỗ điều chỉnh theo backend và bằng chứng: docs/STAFF_FIGMA_IMPLEMENTATION.md.

## Chẩn đoán đăng nhập máy thành viên — 2026-11-28
- Ảnh báo sai định danh/mật khẩu tương ứng AuthService không tìm thấy user hoặc BCrypt không khớp; chưa đủ chứng cứ xác định DB máy thành viên.
- Kiểm tra JDBC từ máy này tới Bunnny\SQLEXPRESS / PetCare: staff@petcare.vn tồn tại, STAFF, active. Hash hiện tại không giống seed trong grant_auth_permissions.sql và không khớp Staff@123 hay Admin@123. Seed trong file SQL vẫn xác minh đúng Staff@123; không sửa seed hoặc reset tài khoản.
- application-local.properties bị gitignore, template đóng WAR trỏ localhost; DAO có fallback SQL local khi lỗi kết nối. Thành viên cần xác nhận đúng host bunnny.tail1f20d2.ts.net và cấu hình Tomcat, không suy ra remote chạy được từ kết quả fallback.
- DatabaseConnectionTest được bổ sung tên server và nhãn LOCAL FALLBACK để phân biệt kết nối; đã compile/chạy SELECT xác nhận output. Không thay cấu hình/quyền/dữ liệu. Cần chạy main này trong cùng cấu hình và working directory Tomcat trên máy thành viên để lấy bằng chứng tiếp theo.

## Đối chiếu danh sách tài khoản test người dùng cung cấp — 2026-11-28
- Người dùng bổ sung ảnh danh sách mật khẩu hiện tại, khác seed Staff@123. Chỉ kiểm tra BCrypt trên DB chung bằng JDBC, không reset tài khoản hoặc in hash/mật khẩu.
- Cần đối chiếu kết quả server/database trên máy thành viên bằng DatabaseConnectionTest; ảnh console hiện tại chỉ xác nhận Tomcat khởi động, chưa phải kết quả kiểm tra DB.

## Đồng bộ giao diện Admin/Staff và hồ sơ — 2026-11-28
- workspace.css + workspaceBrand.jspf dùng chung màu xanh/mint, sidebar, font, logo, nút, input và menu responsive; nối vào 8 trang admin và 4 trang staff.
- profile.jsp dùng shell theo role ADMIN/STAFF, giữ CUSTOMER ở bố cục website. Hồ sơ nhân viên bỏ palette navy, menu Hồ sơ active; form/media contracts giữ nguyên.
- 15 render HTTP đạt; 42 kiểm tra responsive Admin/Staff tại 320/768/1440px không tràn. Đã thử mở/đóng modal ảnh, không gửi form hoặc ghi DB. Chi tiết/ảnh và giới hạn: docs/WORKSPACE_UI_UNIFICATION.md.

## Popup cho thêm/sửa — 2026-11-28
- workspace-dialog.js + workspace.css chuyển 5 form danh mục Admin, thêm/sửa/reset tài khoản và thêm thú cưng quầy thành native dialog; có X/Escape/backdrop, focus và giữ nội dung nhập.
- Form/token/action/name không clone hoặc đổi; tự mở đúng editor khi sửa hoặc báo lỗi. Không lưu mật khẩu vào context khôi phục lỗi.
- Kiểm tra browser 10 trường hợp 5 danh mục tại 320/1440px đạt; đã thử popup tài khoản, pet390px, tự mở khi lỗi và escape dữ liệu. Node syntax/build WAR/git diff check đạt. Chi tiết: docs/WORKSPACE_FORM_POPUPS.md.
## Chuyển xác thực email và quên mật khẩu sang OTP — 08/12/2026

- Theo yêu cầu mới, cả hai email giờ gửi mã OTP 6 chữ số để nhập trên web, không gửi liên kết chứa token. Xác thực email hiệu lực 24 giờ; đặt lại mật khẩu hiệu lực 15 phút. OTP băm SHA-256 theo mục đích và user ID trước khi lưu; mỗi mã chỉ dùng một lần.
- Migration `database/petcare_email_otp.sql` thêm bộ đếm số lần sai và hai procedure tiêu thụ mã: sau 5 lần sai phải yêu cầu mã mới; gửi lại tối thiểu cách nhau 60 giây. Đăng nhập tiếp tục bị chặn khi mã xác thực email chưa dùng, kể cả khi mã đã hết hạn, để người dùng yêu cầu gửi lại. Email là bắt buộc khi đăng ký.
- Đã thêm form nhập OTP tại `/xac-thuc-email` và `/dat-lai-mat-khau`, nút gửi lại mã xác thực, và thông báo chung khi yêu cầu đặt lại mật khẩu. `mvn package` thành công: 119 test, 0 lỗi, 3 test tích hợp bỏ qua; SQL script qua bước parse-only trên SQL Server cục bộ. Chưa chạy migration trên database dùng chung, chưa gửi Gmail thật hoặc kiểm thử HTTP với DB thật; phải chạy migration bằng db_owner trước khi deploy mã mới.

## Kiểm tra commit các nhánh ngày 12/12/2026

- Đã cập nhật các nhánh remote bằng `git fetch --prune origin` và đối chiếu ngày commit theo múi giờ `+07:00` trong khoảng 00:00–24:00 ngày 12/12/2026. Chỉ `origin/GiaHung` có hai commit: `4499142` lúc 10:23 và `3206c04` lúc 11:17; `Chitien`, `PhungBao`, `Thanhhien`, `bao`, `hung`, `main` không có commit mang ngày này tại thời điểm kiểm tra.
- Thay đổi nguồn đáng chú ý trên `GiaHung`: thêm `ThuCungServlet` cho `/customer/thu-cung`, sửa cách gọi `ConfirmCounterCash` trong `PaymentDAOImpl`, thêm `CustomerCsrfFilter` và token cho các form POST khu khách hàng; bổ sung `docs/TEST_PLAN.md` và ghi chép kết quả kiểm thử trong `dalam.md`.
- Hai commit cũng đưa vào `conf/Catalina/localhost/ROOT.xml` với đường dẫn JAR theo máy cá nhân, log Tomcat và nhiều Java JSP sinh tự động dưới `work/`; đây là tệp cấu hình/runtime cần rà riêng nếu tích hợp. `Thanhhien` hiện có `ThuCungKhachHangServlet` cùng URL `/customer/thu-cung`, nên phải xử lý trùng mapping khi merge `GiaHung`.
- Lần này chỉ kiểm tra lịch sử và diff Git; chưa merge nhánh, chưa tự chạy test hoặc xác minh lại các kết quả HTTP/DB được ghi trong tài liệu của `GiaHung`.

## Trạng thái thanh toán Online — kiểm tra mã nguồn 12/12/2026

- Nhánh `Thanhhien` có trang `/customer/thanh-toan`, lưu giao dịch `ONLINE`/`CASH`, theo dõi trạng thái `PENDING`/`PAID`/`FAILED` và lịch sử qua `PaymentService`, `PaymentDAOImpl`, `dbo.RecordPayment`, `dbo.SetPaymentStatus`.
- Chưa tích hợp cổng thanh toán thực (VNPay/MoMo/ZaloPay/...): mã `PC-ONL-*` do ứng dụng tự sinh; không có yêu cầu tạo giao dịch tới nhà cung cấp hoặc callback/webhook xác minh thanh toán. Khách có thể tự bấm xác nhận, và tùy chọn xác nhận Online ngay trong một bước đang được chọn mặc định trên giao diện. Vì vậy `PAID` ở luồng này không chứng minh tiền đã được chuyển.
- Giao diện hiển thị thông tin chuyển khoản **mô phỏng**. Đây là kết luận từ mã nguồn nhánh hiện tại; chưa kiểm thử giao dịch thật hoặc trạng thái triển khai trên server.

## Chuẩn bị tích hợp payOS — 12/12/2026

- Đã kiểm tra `application-local.properties` ngày 12/12/2026: ba khóa `payos.client.id`, `payos.api.key`, `payos.checksum.key` đều có giá trị và file đang bị `.gitignore` loại khỏi Git. Chưa xác thực khóa với API payOS và **chưa viết logic payOS**. Giá trị thật phải tiếp tục nằm ngoài Git, không đặt trong `application.properties` đóng gói vào WAR.
- Luồng dự kiến: tạo giao dịch `ONLINE` ở trạng thái `PENDING`, gọi payOS tạo payment link, chuyển khách tới trang thanh toán; nhận kết quả để hiển thị qua `returnUrl`/`cancelUrl`, xác minh webhook và đối chiếu mã đơn, số tiền trước khi cập nhật `PAID`/`FAILED`. Cần loại bỏ cách khách tự xác nhận `PAID` trong luồng payOS hiện tại.
- Tài liệu tham khảo: https://payos.vn/docs/ và https://payos.vn/docs/sdks/back-end/java/ . Chưa chọn phiên bản SDK hay áp dụng thay đổi DB/mã nguồn.

## Kiểm tra DB trước khi tích hợp payOS — 12/12/2026

- Chỉ đọc schema của `database/petcare.sql` và metadata của DB dùng chung `PetCare` trên `Bunnny\\SQLEXPRESS` qua `sqlcmd` với cấu hình hiện tại. Kết nối JDBC qua `DBUtil` bị timeout hai lần; `sqlcmd` kết nối và truy vấn thành công. Không chạy migration, không tạo/sửa dữ liệu.
- DB có `dbo.Payments` với `payment_id`, `appointment_id`, `amount`, `method`, `status`, `transaction_ref`, `paid_at`, `payment_key`, `payment_type`, `original_payment_id`; có `dbo.RecordPayment`, `dbo.SetPaymentStatus`, unique index `UX_Payments_TransactionRef` và trigger `TR_Payments_Integrity` đang bật.
- Không thấy bảng/thủ tục/cột có tên PayOS, Webhook, `order_code`, `payment_link` hay `checkout_url` trong metadata mà tài khoản DB hiện tại nhìn thấy. Schema nguồn cũng chưa có các phần này. Vì vậy DB mới có nền tảng thanh toán chung, chưa có lưu trữ/đối soát riêng cho PayOS.
- Dữ liệu hiện có: `ONLINE/PAID` 8 giao dịch (5 dùng mã ứng dụng `PC-ONL-*`, 3 mã khác); `CASH/PAID` 9 và `CASH/PENDING` 1. Không được mặc định xem các giao dịch `ONLINE/PAID` cũ là đã qua PayOS khi tích hợp.

## Kiểm tra lại tích hợp PayOS — 15/12/2026

- Nhánh `Thanhhien` tại commit `deb1912` đã có dependency `vn.payos:payos-java:2.0.1`, `PayOSClient` đọc ba khóa cấu hình và gọi API tạo link/lấy trạng thái; `PaymentService` chỉ chốt `PAID` sau khi PayOS trả trạng thái `PAID`. Hai file `ThanhToanServlet.java` và `customer/thanhToan.jsp` đang sửa nhưng chưa commit: tạo link rồi chuyển khách sang PayOS, xử lý URL quay về và có nút kiểm tra lại trạng thái; đã bỏ UI xác nhận giả lập tức thì.
- Chưa có endpoint webhook; thiết kế trong `docs/superpowers/specs/2026-12-12-payos-integration-design.md` chọn URL quay về và nút kiểm tra thủ công vì web chạy local. Chưa kiểm thử luồng HTTP/DB/PayOS thật, chưa xác minh khóa với API, và chưa xác nhận mã mới đã được deploy trên Tomcat.
- Đã chạy `PaymentServiceTest` bằng Maven đi kèm IntelliJ: 9 test, 0 lỗi, 0 bỏ qua. Các test PayOS dùng gateway giả lập; không phát sinh giao dịch thật.
- Rủi ro còn thấy khi đọc mã: thao tác hủy chỉ đổi giao dịch nội bộ sang `FAILED`, không hủy link bên PayOS; nếu link còn hiệu lực và khách thanh toán sau đó, hệ thống không thể chốt lại giao dịch này bằng luồng hiện tại. Cần xử lý trước khi coi tích hợp là hoàn chỉnh.
- Luồng thử PayOS hiện tại là luồng khách hàng `CUSTOMER` tại `/customer/thanh-toan`: chọn lịch hẹn còn nợ, chọn `ONLINE`, chuyển sang checkout PayOS, quay lại cùng route để ứng dụng kiểm tra trạng thái qua API; có nút kiểm tra lại cho giao dịch `PENDING`. Chưa chạy thử thanh toán thật. PayOS không có sandbox riêng theo tài liệu kiểm tra ngày 15/12/2026.

## Sửa lỗi kết nối DB khi đăng ký — 15/12/2026

- Log `Login failed for user 'DESKTOP-41Q7NMN\\ADMIN'` xuất hiện tại `DBUtil.queryLocalSql` sau khi JDBC tới DB Tailscale thất bại. Đây là lỗi fallback `localhost\\SQLEXPRESS` dùng Windows Authentication, không phải thông tin đăng nhập của DB chung. Tomcat đang chạy có `-Dpetcare.config` trỏ đúng `application-local.properties`; file cấu hình chứa DB đích `bunnny.tail1f20d2.ts.net:1433` và user/password SQL.
- Kiểm tra chỉ đọc: `sqlcmd` đăng nhập DB chung thành công và đọc được 23 tài khoản; Java mở được cổng TCP; `DatabaseConnectionTest` trước sửa thất bại với SQLState `08S01`, rồi fallback local lỗi 4060. Một phép thử JDBC riêng với tùy chọn kết nối khác cũng thành công.
- Đã đổi `DBUtil` từ `loginTimeout=10` thành `30` giây, `socketTimeout=15000` thành `30000` ms và thời gian circuit breaker từ 10 phút xuống 30 giây. Maven `compile` thành công; chạy lại `DatabaseConnectionTest` qua chính `DBUtil` đã kết nối JDBC tới `Bunnny\\SQLEXPRESS`/`PetCare` và đọc được 23 tài khoản. Chưa gửi form đăng ký thật hoặc email OTP. Cần khởi động lại SmartTomcat để tiến trình đang chạy nhận class mới.

## Slide bảo vệ PetCare theo tiêu chí của giảng viên — 08/12/2026

Đã dựng bộ PowerPoint **PetCare-BaoVe-JAV102.pptx** gồm 20 slide, tỷ lệ 16:9. Tài liệu Quản lý Sân Bóng được dùng làm mẫu bố cục. Nội dung, sơ đồ và ảnh giao diện lấy từ tài liệu và bản dựng PetCare trong repo.

| Tiêu chí | Slide | Bằng chứng trên slide |
| --- | --- | --- |
| 1. Thành viên | 2 | Mục giới thiệu nhóm, chờ xác nhận họ tên, MSSV và phân công |
| 2. Đặc tả bài toán | 3–5 | Tên dự án, vấn đề, giá trị, phạm vi, đối tượng và Use Case |
| 3. Thiết kế dự án | 6–15 | ERD khái niệm, logic và vật lý, mô hình triển khai, công nghệ, sơ đồ giao diện, ảnh preview và liên kết Figma |
| 4. Sơ đồ hoạt động | 16 | Luồng đặt dịch vụ, kiểm tra hợp lệ và nhánh chọn lại |
| 5. Cài đặt và triển khai | 17 | Điều kiện chạy, kết nối SQL Server, build WAR và triển khai Tomcat |
| 6. Kiểm thử | 18 | Kết quả ghi nhận ngày 28/11/2026 và ca nghiệp vụ tiêu biểu |
| 7. Kết quả và hạn chế | 19 | Chức năng đã triển khai và giới hạn hiện tại |
| 8. Hướng phát triển | 20 | Cổng thanh toán, mở rộng đặt tại quầy và kiểm thử đầu cuối |

Liên kết Google Docs chưa mở được trong phiên này. Nội dung dùng PROJECT_STRUCTURE.md, nhật ký dự án, sơ đồ trong docs và ảnh preview Staff. Kết quả kiểm thử trên slide dẫn về đợt kiểm thử đã ghi, chưa chạy lại các ca kiểm thử ứng dụng khi dựng slide. Đã render 20 slide và kiểm tra cấu trúc gói PPTX cùng kích thước bản trình chiếu.

### Bản cập nhật sau khi đối chiếu Google Docs

Mở được báo cáo PetCare trong trình duyệt và đọc bản xuất Markdown. Bản PowerPoint cập nhật có 22 slide, ghi Nhóm 2 và lớp SD21308, chỉnh phạm vi theo báo cáo và dùng liên kết Figma từ mục 8. Slide 19 bổ sung bốn ví dụ CRUD gồm Services, Combos, Rooms và BusinessHours. Slide 20 tóm tắt bảy chức năng mở rộng. Kết quả và hạn chế nằm ở slide 21, hướng phát triển ở slide 22. Báo cáo chỉ xác nhận tên nhóm và lớp, nên slide 2 vẫn chờ danh sách họ tên, MSSV và phân công.

## Chỉnh báo cáo PetCare theo mẫu Word của giảng viên — 08/12/2026

Đã dựng PetCare-BaoCao-TheoMau.docx từ báo cáo PetCare hiện có, tham chiếu bố cục bìa, mục lục và các phần nghiệp vụ trong mẫu Quản lý Sân Bóng. Bản Word có tám phần theo tiêu chí, hai phụ lục giữ ví dụ CRUD và chức năng mở rộng, liên kết Lab/Figma, sơ đồ từ repo và ảnh preview giao diện nhân viên. Chưa xác nhận thông tin giảng viên và danh sách thành viên. Phiên Google Docs không có quyền chỉnh sửa. Kiểm tra cấu trúc DOCX, tám mục chính, 11 hình nhúng và năm liên kết đạt. Trình render thiếu LibreOffice.

### Cập nhật trực tiếp Google Docs PetCare — 08/12/2026

Đã chỉnh báo cáo Nhóm 2 lớp SD21308 theo bố cục mẫu Quản lý Sân Bóng. Báo cáo có trang bìa riêng, mục lục tự động có số trang, lời mở đầu và bốn chương về giới thiệu, phân tích yêu cầu, thiết kế cơ sở dữ liệu và thực hiện dự án. Giữ nội dung PetCare, 16 ảnh nhúng, bốn ví dụ CRUD, bảy chức năng mở rộng và liên kết Lab/Figma. Thông tin giảng viên và danh sách thành viên chưa được xác nhận. Đã làm mới mục lục, kiểm tra trang bìa, đề mục và trạng thái lưu trên Drive.

### Đối chiếu các phần còn thiếu so với mẫu Quản lý Sân Bóng — 08/12/2026

Google Docs PetCare chưa có các chương riêng về kiểm thử, đóng gói và triển khai, kết luận và tài liệu tham khảo. Cần bổ sung kiến trúc và sơ đồ nghiệp vụ, ảnh giao diện, mô tả mã nguồn và bảng phân công. Đặc tả nghiệp vụ hiện chủ yếu theo vai trò, chi tiết dữ liệu dẫn sang Lab và mục Figma chủ yếu là liên kết. Thông tin giảng viên, thành viên và trang nhận xét áp dụng theo yêu cầu nộp bài.

### Bổ sung các phần có căn cứ vào báo cáo Google Docs — 08/12/2026

Đã bổ sung công nghệ và kiến trúc, mô tả luồng đặt dịch vụ, cấu trúc mã nguồn, kiểm thử phần mềm, đóng gói và triển khai, kết luận và tài liệu tham khảo. Kết quả kiểm thử trích từ nhật ký dự án, gồm 52/52 ca HTTP ở một đợt và 109 ca đạt, 3 ca tích hợp bỏ qua trong đợt Maven ngày 28/11/2026. Không chạy lại kiểm thử khi sửa báo cáo. Mục lục được làm mới. Chưa điền thông tin giảng viên, thành viên và phân công vì chưa có dữ liệu xác nhận.

### Bổ sung sơ đồ và bảng kiểm thử vào Google Docs — 08/12/2026

Mục 2.3 có sơ đồ triển khai từ trình duyệt qua Tomcat đến SQL Server. Mục 2.4 có sơ đồ hoạt động đặt dịch vụ, gồm nhánh lưu lịch và nhánh báo lỗi để chọn lại. Mục 5.2 chuyển thành bảng tám ca kiểm thử, bổ sung đăng ký, đổi mật khẩu và quản lý tài khoản theo kết quả HTTP đã ghi nhận. Đã kiểm tra ba phần trên Google Docs, cập nhật mục lục và xác nhận tài liệu đã lưu vào Drive.

### Sửa số trang trong mục lục Google Docs — 08/12/2026

Đã làm mới mục lục sau khi bố cục được phân trang lại. Đối chiếu cả 42 mục với trang chứa tiêu đề trong PDF xuất từ Google Docs, không có mục nào lệch số trang.

### Căn chỉnh định dạng báo cáo Google Docs — 08/12/2026

Cân lại cỡ chữ, màu và khoảng cách trên bìa, đồng bộ tiêu đề mục lục, tiêu đề chương và đề mục cấp hai. Đối chiếu hai bản PDF xác nhận phần câu chữ trùng khớp, đủ 16 ảnh và 42 mục đều chỉ đúng trang. Bản báo cáo gồm 26 trang.

### Đối chiếu tài liệu tham khảo 5POB — 08/12/2026

Đã xem cách mẫu 5POB trình bày đặc tả Use Case theo vai trò, với các trường mục tiêu, tác nhân, tiền điều kiện, luồng chính, ngoại lệ và hậu điều kiện. Mẫu cũng tách môi trường kiểm thử, danh sách test case và tiêu chí đạt hoặc chưa đạt. Ghi nhận làm tham chiếu cho PetCare và giữ nguyên báo cáo Google Docs trong lượt đối chiếu này.

### Áp dụng cấu trúc mẫu 5POB vào báo cáo PetCare — 08/12/2026

Bổ sung mục 2.5 với bốn đặc tả Use Case: đặt dịch vụ, hủy lịch, xác nhận thu tiền mặt tại quầy và quản lý tài khoản. Thêm mục 5.3 về môi trường kiểm thử và 5.4 về tiêu chí đạt, chưa đạt và bỏ qua. Giữ bảng tám test case và kết quả đã ghi nhận. PDF sau cập nhật có 27 trang và 16 hình, cả 49 mục khớp số trang.

### Hoàn thiện phần đầu báo cáo Google Docs — 08/12/2026

Giữ lời mở đầu, thêm lời cảm ơn và sắp xếp chương giới thiệu thành giới thiệu đề tài, thông tin nhóm, lí do chọn đề tài, mục tiêu và phạm vi. Phạm vi gồm đối tượng nghiên cứu, chức năng nghiên cứu và phát triển, công nghệ sử dụng. Mục thông tin nhóm ghi Nhóm 2 lớp SD21308. Danh sách thành viên, MSSV và phân công chờ xác nhận. PDF cuối có 29 trang và 56 mục lục khớp số trang.

### Định dạng phần đầu theo mẫu 5POB — 08/12/2026

Đối chiếu bản xuất Word của 5POB và áp dụng cách trình bày cho phần đầu PetCare. Dùng Times New Roman 14 pt, tiêu đề đen in đậm, bảng thông tin nhóm bốn cột, bảng chức năng hai cột và ba mục đánh số dưới Phạm vi dự án. Bảng thành viên để trống các ô chưa có dữ liệu xác nhận. Các phần từ Phân tích yêu cầu trở đi giữ nguyên. Bản PDF có 30 trang, 16 hình và 55 mục lục khớp số trang.

### Căn phần giới thiệu theo ảnh mẫu 5POB — 08/12/2026

Đã áp dụng thứ tự và số mục theo ảnh, mở rộng bảng hai cột thành chín dòng nghiệp vụ PetCare và trình bày công nghệ bằng các nhóm có gạch đầu dòng. Bảng thành viên giữ bốn cột, các ô chưa xác nhận để trống. Đã làm mới mục lục và kiểm tra bản PDF.

### Mở rộng lời mở đầu báo cáo — 08/12/2026

Mở rộng riêng Lời mở đầu thành năm đoạn về bối cảnh đặt lịch chăm sóc thú cưng, việc đối chiếu lịch và hồ sơ, phạm vi của PetCare, cách nhóm triển khai nghiệp vụ và bố cục báo cáo. Đã làm mới mục lục và đối chiếu với bản PDF.

### Mở rộng lời cảm ơn báo cáo — 08/12/2026

Mở rộng Lời cảm ơn thành năm đoạn, giữ kiểu chữ của phần đầu và lời cảm ơn giảng viên JAV102, các thành viên, cùng phần đúc kết kinh nghiệm từ dự án. Đã làm mới mục lục và kiểm tra số trang bằng PDF.

### Làm rõ lí do chọn đề tài theo mẫu 5POB — 08/12/2026

Viết lại riêng mục 1.2 theo thứ tự bối cảnh, sáu khó khăn thực tế, hệ quả, lí do chọn PetCare và kiến thức vận dụng. Giữ tiêu đề cùng đoạn đầu, cập nhật mục lục và kiểm tra bản PDF.

### Thêm logo PetCare vào bìa — 08/12/2026

Đã xác định logo PetCare tại src/main/webapp/assets/images/logo.png. Phiên Google Docs yêu cầu đăng nhập để chèn ảnh và từ chối dán logo. Đã bỏ dòng trống tạo khi thử chèn. Việc chèn ảnh chờ phiên Google đã đăng nhập.

### Hoàn tất chèn logo lên trang bìa — 08/12/2026

Sau khi đăng nhập Google, đã chèn logo PetCare từ ảnh dự án, căn giữa dưới dòng Nhóm 2 · SD21308 trên trang đầu. Đã kiểm tra logo hiển thị và trạng thái lưu vào Drive.

### Thay logo bìa bằng PNG gốc — 08/12/2026

Thay ảnh thu nhỏ bị vỡ nét bằng tệp logo PetCare PNG gốc 500 × 500 px. Giữ khung ảnh căn giữa dưới dòng thông tin nhóm, kiểm tra hiển thị trên bìa và xác nhận đã lưu vào Drive.

### Thêm khối thông tin nhóm trên bìa theo mẫu — 08/12/2026

Chuyển thông tin Nhóm 2, lớp SD21308 vào khối dưới logo PetCare và thêm dòng GVHD, Thành viên, MSSV để điền khi có thông tin xác nhận. Đã kiểm tra khối nằm trọn trên trang đầu và mục lục vẫn bắt đầu ở trang 2.

### Bổ sung giao diện thực tế vào báo cáo — 08/12/2026

Thêm mục 4.4 sau phần Figma, gồm ảnh màn hình lịch hẹn của nhân viên và màn hình quản lý danh mục dịch vụ của quản trị viên. Hai ảnh lấy từ bản chạy thử PetCare trên Tomcat với dữ liệu minh họa, có mô tả và chú thích trong báo cáo. Đã làm mới mục lục và kiểm tra PDF.

### Mở rộng mục giao diện thực tế — 08/12/2026

Bổ sung các mục 4.4.3 đến 4.4.6 với ảnh lịch làm việc cá nhân, đặt lịch tại quầy, thu tiền mặt và hộp thoại thêm dịch vụ. Mục 4.4 hiện có sáu ảnh bản chạy thử, mỗi ảnh kèm mô tả và chú thích. Đã làm mới mục lục và đối chiếu PDF.

### Bổ sung bộ ảnh toàn bộ các nhóm giao diện — 09/12/2026

Chụp 27 màn hình công khai, xác thực, khách hàng và quản trị trên Tomcat preview; gom thành bảy trang ảnh có nhãn tại mục 4.4.10. Giữ các ảnh desktop của nhân viên và quản trị đã có. PDF đã xác nhận bảy trang ảnh mới, hai cặp ảnh mobile tại 4.4.8–4.4.9 và 66 mục lục khớp số trang. Cặp ảnh mobile ở 4.4.7 chưa được xác nhận sau khi trình tải ảnh hết thời gian, ảnh desktop lịch hẹn và ca làm vẫn có ở 4.4.1 và 4.4.3.

### Lỗi SQL Server 15404 khi mở Database Diagrams — 10/12/2026

SSMS kết nối được tới SQL Server Express, nhưng SQL Server không tra được tài khoản Windows được báo trong lỗi 15404 (0x534). Kiểm tra chủ sở hữu `PetCare` bằng `SELECT SUSER_SNAME(owner_sid) FROM sys.databases WHERE name = N'PetCare';`. Nếu SID không phân giải được hoặc chủ sở hữu là tài khoản Windows cũ, quản trị viên SQL Server có thể gán lại chủ sở hữu hợp lệ bằng `ALTER AUTHORIZATION ON DATABASE::[PetCare] TO [sa];` trên instance phát triển cục bộ. Chưa chạy lệnh đổi chủ sở hữu.

Ảnh kết quả SSMS xác nhận chủ sở hữu hiện tại là tài khoản Windows trùng với tài khoản trong lỗi 15404. Bước tiếp theo là đổi chủ sở hữu và mở lại Database Diagrams để kiểm tra.

SSMS báo lệnh đổi chủ sở hữu PetCare sang sa chạy thành công. Cần mở lại Database Diagrams để xác nhận lỗi 15404 đã hết.

### Rà soát phạm vi tinh gọn database — 10/12/2026

Các script SQL của PetCare khai báo 15 bảng trong schema chính và 3 bảng trong script bổ sung. Cần xác định phạm vi tinh gọn sơ đồ SSMS, schema thực tế hoặc các database thử nghiệm trước khi thay đổi.

Đề xuất giảm từ 18 xuống 16 bảng trong các script SQL bằng cách chuyển dữ liệu avatar/banner từ UserMedia vào Users và dùng một bảng token có cột phân loại cho xác thực email và đặt lại mật khẩu. Cần giữ dữ liệu hiện có và hành vi của cả hai luồng token. Chưa sửa schema.

Rà soát thêm các quan hệ một-một. Có thể gộp Reviews vào Appointments nếu giữ quy tắc mỗi lịch chỉ có một đánh giá, giảm còn 15 bảng theo phương án trước. Gộp thêm BoardingDetails vào Appointments sẽ còn 14 bảng, nhưng cần chuyển các ràng buộc lưu trú và kiểm tra lại luồng đặt, nhận, trả phòng. Chưa chỉnh schema.

Phương án 10 bảng cho bản demo được tính từ phương án gộp còn 14 bảng. Bỏ chức năng combo (Combos và ComboServices), bỏ lịch sử thông báo (Notifications) và dùng giờ mở cửa cố định thay cho BusinessHours. Giữ StaffSkills, Shifts và Payments. Đây là phương án thu hẹp chức năng, chưa sửa schema hay dữ liệu.

### Chuyển PetCare sang 14 bảng — 10/12/2026

Áp dụng `database/petcare_14_tables.sql` trên `localhost\SQLEXPRESS`. Bảng vật lý của ứng dụng còn 14, tính riêng bảng hỗ trợ sơ đồ `sysdiagrams` do SSMS tạo. Combo, thông báo và giờ mở cửa vẫn được giữ. Các thủ tục và DAO tiếp tục dùng năm view tương thích. Mã nội bộ của các dòng token được cấp lại trong bảng dùng chung, còn hash, loại token, người dùng, ngày tạo, thời hạn và trạng thái đã dùng được chuyển nguyên giá trị.

Đã kiểm tra chạy lại migration và thử tạo/cập nhật media, phát hành và tiêu thụ token theo từng loại, đặt phòng đến trả phòng, gửi đánh giá, cùng việc chuyển dữ liệu cũ trong database thử nghiệm. Đối chiếu PetCare trước và sau cho cùng số dòng ở các nhóm đã kiểm tra gồm 18 tài khoản, 9 lịch hẹn, 10 giao dịch, 1 token xác thực email và 0 bản ghi lưu trú, đánh giá, token đặt lại mật khẩu.

SQL Server đã xác minh bản sao lưu trước khi đổi schema tại `F:\Microsoft SQL 2022\MSSQL17.SQLEXPRESS\MSSQL\Backup\PetCare_before_14_20261210_7BC949C9645744A09F5B75656DEBAEE0.bak`.

### Vẽ lại ERD PetCare 14 bảng — 10/12/2026

Đã xuất sơ đồ tại database/petcare-erd-14.png và database/petcare-erd-14.svg từ schema và migration hiện tại. Sơ đồ thể hiện các khóa ngoại, hai khóa ngoại ghép và ghi chú BusinessHours được tra theo thứ trong tuần để kiểm tra giờ đặt dịch vụ.

Đã xuất thêm ERD 14 bảng theo ảnh mẫu, dùng khung đen trắng, cột ký hiệu khóa và đường nối chân quạ, tại database/petcare-erd-14-den-trang.png và database/petcare-erd-14-den-trang.svg.

### Cập nhật ERD trong báo cáo Google Docs — 10/12/2026

Đã thay hình và chú thích tại 3.1.1 và 3.2.1–3.2.3. Mục 3.1.2 đã có sơ đồ logic 14 bảng. ERD mới thể hiện thông tin lưu trú và đánh giá trong Appointments, media trong Users, và hai loại token trong UserTokens. BusinessHours được chú thích là cấu hình tra theo thứ trong tuần. Đã kiểm tra các ảnh hiển thị và trạng thái lưu vào Drive.

### Slide bảo vệ PetCare trên Canva — 10/12/2026

Đã tạo [PetCare – Báo cáo bảo vệ JAV102](https://www.canva.com/design/DAHdS-y_v6M/0zjK0rpVJYkK7GofipzlYA/edit) gồm 16 slide theo 7 mục. Bản trình chiếu có Use Case, ERD ba mức với lược đồ vật lý 14 bảng, mô hình triển khai, sơ đồ tổ chức giao diện, mockup lịch hẹn kèm liên kết Figma, luồng đặt dịch vụ và kết quả kiểm thử từ nhật ký. Đã kiểm tra số trang, trạng thái lưu, bìa, ERD vật lý và liên kết Figma trong trình chỉnh sửa Canva. Slide thành viên chờ họ tên, MSSV và phân công.

### Nạp dữ liệu mẫu vào SQL Server cục bộ — 10/12/2026

Đã chạy `database/petcare_sample_data.sql` trên `localhost\SQLEXPRESS`, database PetCare 14 bảng. Bổ sung 2 dịch vụ, 1 combo và 3 phòng lưu trú. Tài khoản demo `khach.demo@petcare.example` (mật khẩu `PetCareDemo2026!`) có 2 thú cưng, 1 lịch lưu trú đã hoàn thành kèm thanh toán tiền mặt và đánh giá 5 sao, 1 lịch lưu trú chờ xác nhận và 1 thông báo trong ứng dụng. Dùng tài khoản này trên môi trường demo cục bộ.

Đã chạy script lần thứ hai và truy vấn lại để xác nhận số bản ghi và trạng thái giao dịch giữ nguyên. Khi nạp lại trên máy khác, mở script bằng SSMS và chạy sau khi cài schema và các migration.

### Rà nội dung bản Canva gốc — 10/12/2026

Đối chiếu [bản Canva gốc](https://www.canva.com/design/DAHc8NW515s/9Bk-JNqmnBBzGyXWp2rFTQ/edit) gồm 55 trang với 7 mục bảo vệ. Bản có phần thành viên, giới thiệu đề tài, Use Case, ERD ba mức, công nghệ và ảnh giao diện. Slide 6 có ảnh nhưng thiếu tên, slide 13 trống. Còn thiếu sơ đồ triển khai, sơ đồ tổ chức giao diện, sơ đồ hoạt động, kết quả kiểm thử, kết quả và hạn chế, hướng phát triển. Slide 31–32 trình bày MVC. Phiên rà soát chỉ đọc nội dung Canva.

### Bổ sung nội dung trong bản Canva gốc — 10/12/2026

Điền yêu cầu đề tài ở slide 13, chèn mô hình triển khai và sơ đồ tổ chức giao diện ở slide 33–34, rồi thêm sơ đồ hoạt động đặt dịch vụ, kết quả và hạn chế, hướng phát triển ở slide 57–59. Dùng logo từ mẫu gốc, tiêu đề xanh–cam, nền sáng và chữ xanh đậm. Cập nhật mục lục slide 8–9. Đã xác nhận Canva lưu 60 trang và slide cảm ơn ở cuối. Theo yêu cầu, bỏ qua phần kiểm thử. Slide 6 vẫn chờ xác nhận tên thành viên.

### Thiết kế lại slide công nghệ trong Canva — 10/12/2026

Chỉnh trực tiếp slide 24 của bản Canva gốc. Giữ danh mục công nghệ, logo FPT Polytechnic, nền và số trang. Sắp xếp nội dung thành năm khối có thể chỉnh sửa với tiêu đề xanh–cam. Đã kiểm tra bố cục và trạng thái lưu trên slide 24/60.

### Chỉnh nội dung hạn chế trên slide 58 — 10/12/2026

Cập nhật cột Hạn chế trong Canva để nêu rõ ba điểm: thanh toán online ở mức mô phỏng, bản demo chạy trong môi trường phát triển và chưa có nhắc lịch tự động trước giờ hẹn. Đã kiểm tra nội dung, bố cục và trạng thái lưu.

Cập nhật cột Kết quả đạt được trên slide 58 theo ba vai trò: khách hàng đặt và theo dõi lịch, nhân viên cập nhật tiến độ và thu tiền mặt, quản trị viên quản lý tài khoản, dịch vụ, phòng và ca làm. Đã kiểm tra cả ba ý vừa khung và Canva đã lưu.

### Lưu bộ script SQL vào src/main/database — 10/12/2026

Đã sao chép 12 script SQL từ thư mục `database/` ở gốc dự án vào `src/main/database/`, gồm schema `petcare.sql`, migration `petcare_14_tables.sql` và dữ liệu mẫu `petcare_sample_data.sql`. Đã đối chiếu SHA-256 của từng tệp với bản gốc.

### Gộp bộ SQL thành hai file — 10/12/2026

Thư mục `src/main/database/` có `petcare.sql` để cài schema 14 bảng cùng thủ tục và phân quyền, và `petcare_sample_data.sql` để nạp tài khoản, danh mục, lịch làm và dữ liệu giao dịch demo. Chạy file schema trên database trống trước. Kiểm tra trên SQL Server Express với database tạm xác nhận schema có 14 bảng và nạp seed hai lần cho cùng số bản ghi, đạt kiểm tra toàn vẹn.

### Đặt hai file SQL vào thư mục database ở gốc dự án — 10/12/2026

Đã chuyển hai file SQL đã kiểm thử sang `database/petcare.sql` và `database/petcare_sample_data.sql`. Đã đối chiếu SHA-256 khi chuyển, bỏ các script SQL rời đã được gộp và giữ các sơ đồ ERD. Chạy file schema trên database trống trước, rồi chạy file mẫu.

### Ghi thông tin demo ở đầu file SQL — 10/12/2026

Đã thêm phần tóm tắt tài khoản đăng nhập và dữ liệu demo ở đầu `database/petcare_sample_data.sql`.

### Soạn chi tiết thực thể PetCare — 10/12/2026

Bổ sung bản nội dung mục 3.3 trong docs/PETCARE_ENTITY_DICTIONARY.md, đối chiếu đủ 14 bảng vật lý trong database/petcare.sql, gồm PK, FK, thuộc tính và ràng buộc chính. Ghi rõ năm view tương thích sau hợp nhất. Chưa chèn được vào báo cáo trực tuyến do Google Docs hết thời gian kết nối.

### Định dạng chi tiết thực thể theo ảnh mẫu — 10/12/2026

Đổi mục 3.3 sang 14 bảng riêng theo từng thực thể, gồm 105 thuộc tính với ba cột Thuộc tính, Kiểu dữ liệu và Mô tả. Bản HTML trong docs/PetCare-ChiTietThucThe.html dùng tiêu đề phân cấp và đường viền bảng theo ảnh mẫu. Bản Markdown đồng bộ tại docs/PETCARE_ENTITY_DICTIONARY.md. Google Docs tiếp tục hết thời gian kết nối nên chưa chèn vào bản trực tuyến.

### Chèn 14 bảng chi tiết thực thể vào Google Docs — 10/12/2026

Đã chèn mục 3.3 ngay sau ERD và trước chương 4. Mỗi thực thể có tiêu đề xanh và bảng viền đen gồm Thuộc tính, Kiểu dữ liệu, Mô tả theo ảnh mẫu. Đối chiếu và sửa các cột thời điểm dùng DATETIME2 trong bản chuẩn bị. Đã làm mới mục lục và kiểm tra bản PDF.

### Bổ sung sơ đồ hoạt động và chú tích giao diện — 10/12/2026

Mục 2.4 gồm sơ đồ đặt lịch có sẵn và bảy sơ đồ mới về đăng nhập, đăng ký và xác thực, đổi mật khẩu, đặt lại mật khẩu, hủy lịch, thu tiền và đánh giá. Mục 4.4 có mười bảng Description, Input, Process, Output, Role theo mẫu, gồm bảng riêng cho chín nhóm màn hình và bảng cho bộ ảnh tổng hợp. Đã cập nhật mục lục, kiểm tra mẫu sơ đồ và bảng trực tiếp trong Google Docs. Xuất PDF hết thời gian nên kiểm tra bố cục trên tài liệu trực tuyến.

## 10/12/2026 - Báo cáo PetCare

- Thay tám sơ đồ trong mục 2.4 của Google Docs bằng sơ đồ hoạt động hai làn theo vai trò và hệ thống. Giữ các tiêu đề 2.4.1–2.4.8 và phần mô tả luồng đặt lịch.
- Căn tiêu đề cùng trang với sơ đồ, cập nhật mục lục và kiểm tra các sơ đồ nằm ở trang 15–22.

### Khôi phục PetCare trên Tomcat cổng 8080

- Log Tomcat ghi nhận `NoClassDefFoundError: jakarta/mail/MessagingException` khi khởi tạo `AuthFilter`. Context gốc khởi động thất bại nên `http://localhost:8080/` trả 404.
- `conf/Catalina/localhost/ROOT.xml` nạp thư viện từ `target/petcare/WEB-INF/lib` của Maven. Chạy Maven `package` nếu thư mục này chưa có hoặc cần cập nhật dependency. SmartTomcat có thể ghi lại `ROOT.xml` khi khởi động từ IDE.
- Đã khởi động lại Tomcat với cấu hình này và xác nhận `/`, `/home` và `/login` đều trả HTTP 200.

### Giải phóng cổng cho SmartTomcat

- Bản Tomcat chạy nền từ lần kiểm tra trước giữ cả cổng HTTP `8080` và cổng shutdown `8005`. Đã dừng bản đó bằng `catalina.bat stop`.
- SmartTomcat đã tạo lại `ROOT.xml`. Đã bổ sung các JAR runtime còn thiếu từ `target/petcare/WEB-INF/lib` vào `F:/asm-jav102/lib` để Tomcat nạp qua `CATALINA_BASE`. Thư mục này nằm trong Git ignore. Khi đổi phiên bản dependency, cập nhật các JAR tương ứng trong thư mục này.
- Đã chạy thử với `ROOT.xml` do SmartTomcat tạo. Ba đường dẫn `/`, `/home` và `/login` đều trả HTTP 200. Sau đó đã dừng bản chạy thử và xác nhận cả hai cổng đã trống để chạy từ IntelliJ.

### Danh mục dịch vụ trên trang chủ lấy từ SQL Server — 10/12/2026

- Thẻ trên `/home` và `/trang-chu` lấy dịch vụ đang mở, combo có thành phần đủ điều kiện đặt và phòng không bảo trì qua các DAO của luồng đặt lịch. Giá, mô tả, thời lượng dịch vụ, thành phần combo và loại phòng lấy từ database. Bộ lọc Grooming & Spa dùng nhóm GROOMING trong cơ sở dữ liệu.
- Bỏ đánh giá và giá theo cân nặng viết cứng trên thẻ. Báo trạng thái rõ ràng khi danh mục rỗng hoặc truy vấn thất bại. `/index.jsp` truy cập trực tiếp chuyển về `/home`.
- Kiểm tra trên Tomcat riêng, cả `/home`, `/` và `/index.jsp` trả HTTP 200 và hiển thị 8 thẻ từ database. Đóng gói WAR thành công. Surefire 3.5.6 chạy 112 test, 109 đạt và 3 test tích hợp bỏ qua.

- Liên kết đặt lịch trên thẻ trang chủ chỉ truyền tab đặt lịch, bỏ `comboId` và `roomId` khỏi URL. Khách chọn combo hoặc phòng trong biểu mẫu. Kiểm tra mã trang chủ không chứa tham số ID và đóng gói WAR thành công.

### Định dạng đặc tả Use Case PetCare — 12/12/2026

- Trình bày UC01–UC04 trong mục 2.5 của Google Docs bằng bốn bảng hai cột, giữ nguyên nội dung và số mục. Đã làm mới mục lục.

- Đổi bốn bảng đặc tả mục 2.5 sang viền đen, nền trắng. Khôi phục tiêu đề riêng của UC01 và UC02, rồi cập nhật mục lục.

- Viết lại mục 7 Kết luận trong Google Docs, làm rõ kết quả theo từng vai trò, ví dụ luồng đặt lịch, các điểm cần kiểm tra khi triển khai và hướng phát triển.

- Thêm mục 7.1 Hướng phát triển trong báo cáo PetCare, gồm mở rộng kiểm thử, thanh toán trực tuyến, nhắc lịch tự động và báo cáo vận hành. Đã xác nhận mục lục hiển thị trang 71.

- Sắp xếp báo cáo Google Docs theo dàn ý tám chương. Bổ sung đặc tả bài toán và sơ đồ tổ chức giao diện, chuyển mô hình triển khai vào chương 3, chuyển tám sơ đồ hoạt động vào chương 4, đưa cài đặt lên trước kiểm thử và tách kết quả, hạn chế, hướng phát triển. Đã cập nhật mục lục và xác nhận các mục 4.1–4.8. Số hình nằm trong ảnh gốc được giữ nguyên.

- Đồng bộ tiêu đề báo cáo PetCare theo Times New Roman và cỡ chữ theo cấp, chuẩn hóa số chương 1, căn chương 1 và 6 lên đầu trang, làm mới mục lục và kiểm tra số trang.

- Đổi số in trong tám ảnh sơ đồ hoạt động thành Hình 4.1–4.8. Thay ảnh tại chỗ, giữ bố cục và nội dung sơ đồ. Đã kiểm tra mỗi mục 4.1–4.8 nằm trên một trang riêng từ 59 đến 66, mục 5 bắt đầu ở trang 67 và mục lục đã làm mới.

- Chỉnh câu chữ và mũi tên của Hình 4.2 Đăng nhập theo LoginServlet và AuthService. Làm rõ thao tác gửi yêu cầu, kiểm tra tài khoản, hiển thị lỗi, lưu phiên và chuyển trang theo vai trò. Đã xác minh ảnh mới trong Google Docs.

- Tách kết quả đối chiếu thông tin đăng nhập (Đúng/Sai) khỏi bước xét trạng thái tài khoản và xác thực email (Đạt/Chưa đạt) trong Hình 4.2. Đã kiểm tra hình thay thế trong Google Docs.

- Rà và sửa bảy sơ đồ hoạt động còn lại trong chương 4. Làm rõ câu hỏi, nhánh và các bước xử lý, đặc biệt tách đăng ký khỏi xác thực email, gửi yêu cầu khỏi đặt lại mật khẩu và tra cứu khoản thu khỏi xác nhận đã nhận tiền. Đã thay ảnh trong Google Docs.

- Sửa quyết định trùng email hoặc số điện thoại trong Hình 4.3 để Có báo trùng và Không đi tiếp. Tăng kích thước, độ đậm và khoảng cách nhãn nhánh của cả tám sơ đồ. Đã kiểm tra trực quan từng hình trong Google Docs.

## Chạy toàn bộ phần còn lại của Test Plan — 12/12/2026

- Theo yêu cầu người dùng "chạy tiếp toàn bộ" (sau khi 2 lỗi gốc đã PASS hoàn toàn ở mục 15 `docs/TEST_PLAN.md`), đã chạy thật qua browser + `curl` (cookie session thật, cả 3 vai trò) toàn bộ phần còn lại: đặt lịch 2 loại (dịch vụ/phòng), hủy lịch, thanh toán CASH/ONLINE, đánh giá, thông báo, check-in nhân viên, quản lý tài khoản/danh mục admin, báo cáo, và bảo mật (XSS/CSRF/IDOR/race condition). Chi tiết đầy đủ từng test case nằm ở mục 16 `docs/TEST_PLAN.md`.
- **Phát hiện bảo mật thật, chưa từng ghi nhận trước đây: toàn bộ servlet `/customer/*` không có kiểm tra CSRF token** (khác với `/staff/*` có filter CSRF và `/admin/*` tự kiểm tra CSRF riêng từng servlet — cả 2 nhóm này đều chặn đúng). Xác nhận bằng `curl POST` không kèm token vào xóa thú cưng, đặt lịch, thanh toán, đánh giá, hủy lịch — tất cả đều thành công. **Cần vá**: thêm 1 `Filter` CSRF dùng chung cho `/customer/*`, có thể tái dùng gần như nguyên bản `StaffCsrfFilter`.
- Xác nhận lại bằng test thật: hủy một lịch hẹn **đã thanh toán đủ (PAID)** vẫn thành công mà không có bất kỳ hướng dẫn hoàn tiền nào hiện ra — bất tiện mục 9.10 trong Test Plan vẫn còn tồn tại, không phải suy đoán.
- Test lại race condition tạo khách vãng lai trùng SĐT (2 request đồng thời): **không tạo trùng tài khoản** (chỉ 1 bản ghi), nhẹ hơn lo ngại ban đầu — chỉ còn là trải nghiệm xấu (request thứ 2 báo lỗi phải thử lại) chứ không còn là rủi ro toàn vẹn dữ liệu.
- Cố tình **không** live-test việc nâng một tài khoản lên ADMIN (ADM-ACC-10) dù đã đọc code xác nhận được phép — vì đọc code (`QuanLyTaiKhoanServlet.requireUnprotectedAccount`) cho thấy thao tác này **không thể hoàn tác** qua giao diện (không ai, kể cả admin khác, khóa/sửa/hạ quyền lại được tài khoản ADMIN), nên không tự ý tạo ra một tài khoản ADMIN vĩnh viễn trên DB chia sẻ thật.
- Không test CUS-AUTH liên quan xác thực email/đặt lại mật khẩu qua link thật (cần hộp thư thật, không có công cụ đọc email trong phiên này) và không test upload avatar thật qua Cloudinary (cần file ảnh/giả mạo nhị phân thật) — cả hai cần người kiểm tra tay.
- Dữ liệu QA tạo ra trong lượt test (tài khoản `QA Create Test 1212`, `QA Race Test A` #22, ca trực `staff.demo` 2026-12-20 09:00–12:00, lịch hẹn #25/#27/#29/#30) được giữ lại, đặt tên rõ ràng, không cần dọn — không ảnh hưởng dữ liệu thật.
- Không sửa code/DB trong lượt này — chỉ test và ghi nhận kết quả. Việc vá lỗ hổng CSRF `/customer/*` và quyết định có vá bất tiện hoàn tiền/race condition walk-in hay không, để người dùng quyết định ở bước tiếp theo.

## Vá lỗ hổng CSRF `/customer/*` (SEC-02) — 12/12/2026

- Theo yêu cầu người dùng "vá CSRF ngay", đã tạo `src/main/java/com/petcare/filter/CustomerCsrfFilter.java` theo đúng mẫu `StaffCsrfFilter` có sẵn (sinh `customerCsrfToken` trong session, bắt buộc mọi POST của vai trò CUSTOMER phải gửi đúng token, sai/thiếu thì 403) và thêm hidden input `csrfToken` vào cả 8 form POST trong 5 trang customer (`quanLyThuCung.jsp`, `datLich.jsp`, `thanhToan.jsp`, `danhGia.jsp`, `lichHenDanhSach.jsp`).
- Máy này không có `mvn` hay IDE build tool nào khả dụng cho Claude Code — biên dịch file filter mới trực tiếp bằng `javac` (JDK tại `C:\Program Files\Java\jdk-26.0.2`, classpath gồm `target/classes` + `servlet-api.jar` của Tomcat) ra thẳng `target/classes`, sau đó tự restart Tomcat (đã có quyền từ trước) để nạp `@WebFilter` mới.
- Verify lại thật bằng `curl`: POST không kèm `csrfToken` tới `/customer/lich-hen` và `/customer/thanh-toan` đều bị chặn **403** (trước đây đi qua trót lọt); gửi kèm đúng token lấy từ session thì vẫn hoạt động bình thường — test thật một giao dịch thanh toán ONLINE (GD #17) và một lượt đặt lịch (lịch #32) để xác nhận không bị gãy chức năng. Xác nhận STAFF/ADMIN không bị ảnh hưởng.
- Chi tiết đầy đủ ở mục 17 `docs/TEST_PLAN.md`. **Lỗ hổng SEC-02 đã được vá và xác nhận PASS.**

## Chạy tiếp các test case "an toàn" còn lại — 12/12/2026

- Theo yêu cầu người dùng, chạy tiếp các nhóm test case tự làm được mà không cần quyền đặc biệt (CUS-AUTH/PROFILE/BOOK/APPT/PAY, STF, ADM-CAT/OPS, E2E-01/02/03) — không đụng tới ADM-ACC-10, E2E-04/05, SEC-05 (rủi ro/không thể hoàn tác, đã nói rõ với người dùng trước khi bắt đầu).
- Kết quả đầy đủ (PASS/FAIL/không kiểm được + lý do) nằm ở mục 18 `docs/TEST_PLAN.md`.
- **Phát hiện bảo mật mới: `/profile` (dùng chung cho cả 3 vai trò, gồm cả upload avatar `/profile/media`) cũng KHÔNG có bảo vệ CSRF** — cùng họ lỗ hổng với `/customer/*` đã vá ở mục 17, nhưng filter mới không che được route này vì nó không nằm trong `/customer/*`. Xác nhận thật bằng `curl POST` không token đã đổi được tên thật của khách (đã khôi phục ngay).
- **Phát hiện lỗi "CUS-PROFILE-02 FAIL" ban đầu — SAU ĐÓ TỰ RÚT LẠI, là lỗi test của chính tôi**: lúc đầu tưởng đổi SĐT trùng tài khoản khác không bị chặn, nhưng nguyên nhân là tôi dùng regex `0[0-9]{9}` (bắt đúng 10 số) đọc nhầm SĐT 11-số thật của tài khoản #18 (`03959240241`) thành 10 số (`0395924024`) — một SĐT chưa ai dùng, nên hệ thống chấp nhận là đúng. Test lại với đúng 11 số thì bị chặn chính xác. **Không có lỗi thật ở đây, đã sửa lại kết luận trong `docs/TEST_PLAN.md`.**
- **Đính chính 1 phát hiện sai trước đó**: nhận định "hủy lịch đã thanh toán không có hướng dẫn hoàn tiền nào" (mục 16) là sai — thực ra form hủy CÓ cảnh báo rõ ràng kèm đúng số tiền khi lịch đã thanh toán, chỉ là tôi kiểm tra sau khi đã hủy xong nên không còn thấy form nữa. Đã sửa lại trong `docs/TEST_PLAN.md`.
- Phát hiện seed-data: không có admin UI nào quản lý `StaffSkills`, và chỉ có đúng 1 nhân viên (staff.demo) có 1 kỹ năng (Grooming) đang hoạt động — khiến không thể live-test Combo nhiều dịch vụ (CUS-BOOK-07, CUS-APPT-03); đã xác nhận logic liên quan qua đọc code thay vì test trực tiếp.

## Vá lỗ hổng CSRF còn sót ở `/profile` (mọi vai trò) — 12/12/2026

- Theo yêu cầu người dùng "Vá cả 2" (gồm cả phát hiện CUS-PROFILE-02 ở trên, nhưng phát hiện đó hóa ra là lỗi test, không cần vá gì).
- Tạo filter mới `src/main/java/com/petcare/filter/ProfileCsrfFilter.java`, cùng khuôn mẫu `StaffCsrfFilter`/`CustomerCsrfFilter`: `@WebFilter(urlPatterns={"/profile","/profile/*","/ho-so"})`, kiểm tra `SessionUtil.isLoggedIn()` (áp dụng mọi vai trò, không giới hạn CUSTOMER), session attribute `profileCsrfToken`.
- Thêm `csrfToken` hidden field vào 2 form POST trong `profile.jsp` (`updateProfile`, `changePassword`); thêm `data-csrf-token` vào `<body>`; sửa `assets/js/profile-media-editor.js` để gắn `csrfToken` vào `FormData` của cả 2 request upload/remove ảnh tới `/profile/media`.
- Biên dịch bằng `javac` thẳng vào `target/classes` (không có Maven), khởi động lại Tomcat, verify thật bằng 1 tài khoản QA mới đăng ký (không dùng tài khoản thật vì không biết mật khẩu): POST không token → 403 (cả `/profile` và `/profile/media`); POST có token đúng → thành công, đổi tên/xóa ảnh đại diện hoạt động bình thường.
- STAFF/ADMIN không re-test live (mất phiên do restart Tomcat, không biết mật khẩu thật, không đoán/brute-force) nhưng xác nhận qua code: `isLoggedIn()` không phân biệt vai trò, `profile.jsp` dùng chung form cho cả 3 vai trò → hành vi chắc chắn giống nhau.
- Chi tiết đầy đủ ở mục 18 `docs/TEST_PLAN.md`. **Lỗ hổng CSRF ở `/profile` và `/profile/media` đã được vá và xác nhận PASS.**

### Giải phóng cổng SmartTomcat — 12/12/2026
- Tomcat nền của PetCare (PID 23856) giữ 8005 và 8080. Đã dừng bằng `catalina.bat stop` với `CATALINA_BASE=F:\asm-jav102` và xác nhận cả hai cổng đều trống. Chạy lại từ IntelliJ để tránh mở hai bản cùng lúc.

### Kịch bản demo PetCare 5 phút — 12/12/2026
- [Kịch bản và lời thoại](docs/DEMO_5_PHUT.md) theo luồng E2E-01, có bước quản trị viên xác nhận, chuẩn bị dữ liệu và phương án dự phòng.
- Bổ sung phần xem chi tiết hóa đơn ngay trong Lịch hẹn (3:25–4:00), giữ 20 giây đánh giá và tổng thời lượng 5 phút.

### Chi tiết hóa đơn khách hàng — 12/12/2026
- Từ Lịch hẹn hoặc Thanh toán, chọn **Chi tiết hóa đơn** để mở `/customer/lich-hen?invoiceId=<mã lịch>`. Servlet kiểm tra chủ lịch theo tài khoản đăng nhập và loại lịch nháp trước khi đọc giao dịch.
- `WEB-INF/views/customer/hoaDon.jsp` dùng chung `WEB-INF/includes/appointmentItems.jspf` với danh sách lịch. Hiển thị dịch vụ hoặc phòng, số tiền đã thu, chờ, hoàn và lịch sử giao dịch. Có thể in và chuyển sang thanh toán nếu còn được phép thu.
- Đã biên dịch servlet bằng javac và chạy thử ba JSP với dữ liệu mẫu trên Tomcat tạm. Cả ba trả HTTP 200, kiểm tra được hai liên kết và dòng giao dịch. Chưa thử với phiên khách hàng và SQL Server thật.

### Tìm kiếm nâng cao lịch hẹn và hóa đơn — 12/12/2026
- Trong Lịch hẹn của tôi, nhập mã lịch (ví dụ #123), tên thú cưng, dịch vụ, combo, nhân viên hoặc phòng. Hỗ trợ tiếng Việt không dấu và kết hợp trạng thái lịch, loại lịch, thanh toán, ngày tạo lịch và tổng tiền (đồng). Khoảng lọc gồm cả hai đầu.
- `AppointmentSearch` lọc danh sách của khách đang đăng nhập, dùng lại dữ liệu đã tải cho thống kê. Hiển thị số kết quả và nút xóa bộ lọc. Mở hóa đơn từ lịch tìm được.
- Đã chạy trực tiếp 3 phương thức kiểm thử trong `AppointmentSearchTest` và thử hiển thị 3 JSP trên Tomcat tạm bằng dữ liệu mẫu. Chưa kiểm thử với tài khoản thực và SQL Server.

### Thống kê nâng cao cho quản trị viên — 12/12/2026
- Tại `/admin/bao-cao`, chọn khoảng ngày để so sánh thu, hoàn, thực thu, lịch tạo, lịch hoàn thành, khách và thú cưng mới với kỳ liền trước cùng số ngày. Chênh lệch bằng kỳ này trừ kỳ trước.
- Bình quân thực thu tính cả ngày không giao dịch. Tỷ lệ hoàn thành và hủy/vắng tính trên lịch tạo trong kỳ trừ nháp, hiện dấu gạch khi không có mẫu. Ngày cao điểm dựa trên số lịch tạo, lấy ngày đầu nếu bằng nhau.
- Biểu đồ bao quát toàn kỳ theo ngày đến 31 ngày, kỳ dài hơn gộp theo tháng trong phạm vi đã chọn. CSV giữ dữ liệu từng ngày.
- Đã biên dịch Java 17, chạy trực tiếp cả 4 phương thức AdminReportTest đạt và thử JSP với dữ liệu mẫu rỗng, 20 ngày và 40 ngày trên Tomcat tạm (HTTP 200). Chưa kiểm thử truy vấn với SQL Server thật.

### Tải hóa đơn PDF và báo cáo Excel — 12/12/2026
- Khách hàng mở Chi tiết hóa đơn → Tải PDF. `/customer/lich-hen?invoiceId=42&format=pdf` dùng cùng kiểm tra chủ lịch và loại lịch nháp như trang chi tiết. `InvoicePdf` dùng iText 5.5.13.3 (AGPL hoặc giấy phép thương mại), logo PetCare, nhúng phông Arial trên Windows hoặc DejaVu Sans trên Linux. Có thể chỉ định đường dẫn TTF hỗ trợ tiếng Việt qua `-Dpetcare.pdf.font=...`.
- Admin mở Báo cáo hệ thống → Áp dụng khoảng ngày → Xuất Excel. `/admin/bao-cao?from=2026-12-01&to=2026-12-12&format=xlsx` dùng Apache POI 5.2.5. Bốn trang tính gồm Tổng quan (so sánh kỳ trước, biểu đồ thực thu ngày), Theo ngày, Trạng thái và Top dịch vụ. Vẫn hỗ trợ CSV.
- Đã khai báo Maven trong pom.xml và bổ sung JAR vào lib cục bộ cho SmartTomcat. Khi dùng IDE, đồng bộ Maven và khởi động lại Tomcat. POI có thể báo thiếu Log4j implementation và dùng SimpleLogger khi chạy trực tiếp.
- Đã biên dịch với --release 17, chạy 2 phương thức ExportTest đọc lại PDF nhiều trang và XLSX. Tomcat tạm trả HTTP 200 cho cả hai JSP, kiểm tra URL tải đúng mã lịch và ngày. Chưa thử tải qua phiên đăng nhập kết nối SQL Server.

### Đối soát hóa đơn trong Excel quản trị — 12/12/2026
- Xuất Excel tại /admin/bao-cao có 6 trang tính. Hai trang mới là Danh sách hóa đơn và Chi tiết hóa đơn, có liên kết hai chiều theo mã HD + mã lịch, lọc cột, màu trạng thái và SUBTOTAL theo bộ lọc.
- AdminOperationsDAO.invoices truy vấn theo ngày tạo lịch trong kỳ, loại nháp. Tiền thu, chờ, hoàn là số liệu tại lúc xuất. Lịch hủy/vắng vẫn giữ giá đặt và không tính phải trả thêm. Tổng quan vẫn tính dòng tiền theo ngày xác nhận.
- Combo tính một lần, dòng thành phần để trống giá. Lưu trú tính theo đêm. Điều chỉnh là dòng riêng.
- Kiểm tra SQL Server cục bộ năm 2026 bằng truy vấn đọc, tạo và đọc lại workbook trong bộ nhớ. Đủ 18/18 hóa đơn, 0 sai lệch tổng chi tiết. Cả 3 phương thức ExportTest đạt. Chưa kiểm tra thao tác trong Excel desktop.

### Mở rộng dữ liệu mẫu cho lịch hẹn và hóa đơn — 12/12/2026

Bổ sung 56 lịch vào `database/petcare_sample_data.sql`, nâng tổng khi cài mới lên 58 lịch/hóa đơn, 52 giao dịch (8 khoản hoàn), 13 đánh giá và 29 thông báo. Dữ liệu gồm dịch vụ lẻ, nhiều dịch vụ, combo và lưu trú, với các ca thanh toán đủ, một phần, thất bại, chờ và hoàn tiền. Đã cập nhật tóm tắt và tài khoản demo ở đầu file.

Đã cài schema và chạy script mẫu hai lần trên cùng database thử nghiệm SQL Server Express. Hai lần cho cùng số bản ghi và vượt qua kiểm tra toàn vẹn SQL. Chưa nạp phần mở rộng vào PetCare đang dùng.

### Bổ sung minh chứng báo cáo PetCare — 15/12/2026

- Thêm bảng vấn đề, chức năng và giá trị ở mục 2.1.1; sơ đồ trạng thái lịch hẹn ở mục 3.9; hướng dẫn chạy thử theo vai trò ở mục 5.3; và bảng KT-09 đến KT-12 ở mục 6.2.1. Kết quả lấy từ nhật ký và báo cáo kiểm thử hiện có. Ca đồng thời và xác nhận lặp chưa được chạy. Đã cập nhật mục lục. Phân công nhóm chờ xác nhận.

- Bổ sung chức vụ và phương án phân công đề xuất cho sáu thành viên ở mục 1.1 báo cáo PetCare. Đã rà bảng và cập nhật mục lục.

- Chỉnh Hình 4.1 và 4.3 trong báo cáo PetCare để dùng động từ cho các bước xử lý. Hình đăng ký gộp hai nhánh xác thực vào một nút kết thúc; nhánh trùng vẫn quay lại biểu mẫu. Đã rà hai hình trong Google Docs.

- Bỏ hình thoi gộp nhánh ở Hình 4.3. Hai nhánh xác thực đi thẳng vào một nút kết thúc chung. Đã xác nhận ảnh mới trong Google Docs.

### Đổi tên 14 bảng SQL Server sang tiếng Việt — 15/12/2026

- Dùng tên tiếng Việt không dấu cho 14 bảng vật lý. Cập nhật schema, dữ liệu mẫu, truy vấn Java, fixture kiểm thử và từ điển thực thể. Tên cột, lớp Java và năm view tương thích vẫn dùng quy ước hiện có.
- `database/petcare_rename_tables_vi.sql` đổi tên tại chỗ trong một giao dịch và cập nhật các thủ tục, view, trigger liên quan. Với database hiện có, sao lưu và dừng ứng dụng, chọn đúng database trong SSMS, chạy migration rồi triển khai WAR mới. Chưa áp dụng vào database đang dùng.
- Đã kiểm tra cài mới và nâng cấp trên SQL Server Express riêng. Hai đường đều có 58 lịch hẹn mẫu. Chạy lại migration thành công, kiểm tra toàn vẹn đạt; đối chiếu dữ liệu lịch hẹn, thanh toán và tài khoản trước/sau. Maven chạy 120 test, 117 đạt và 3 test tích hợp bỏ qua.

### Đổi tên thuộc tính SQL Server sang tiếng Việt — 15/12/2026

- Việt hóa 105 cột trên 14 bảng, gồm khóa chính và khóa ngoại. Ví dụ `user_id` → `ma_tai_khoan`, `full_name` → `ho_ten`, `created_at` → `ngay_tao`. Cập nhật schema, dữ liệu mẫu, truy vấn JDBC, biểu mẫu quản trị và từ điển thực thể. Tham số thủ tục và kiểu dữ liệu bảng dùng khi truyền danh sách đặt lịch giữ tên hiện có để tương thích với lời gọi.
- `database/petcare_rename_columns_vi.sql` chạy sau migration đổi tên bảng và xử lý ràng buộc kiểm tra, chỉ mục lọc, cột tính tổng tiền, thủ tục, view và trigger trong cùng transaction. Chưa chạy trên database đang dùng.
- Đã kiểm tra cài mới và nâng cấp trên SQL Server Express QA, chạy lại migration, kiểm tra toàn vẹn và đối chiếu dữ liệu lịch hẹn, thanh toán, tài khoản. Hai đường đều có 58 lịch mẫu.

### Gộp script nâng cấp tên bảng và tên cột

- Chạy một lần `database/petcare_upgrade_vi.sql` trong database PetCare hiện có để đổi 14 tên bảng và 105 tên cột trong cùng giao dịch.
- Đã kiểm tra trên SQL Server Express QA với schema tiếng Anh và schema đã Việt hóa. Chạy lại thành công, đối chiếu dữ liệu lịch hẹn, thanh toán và tài khoản, kiểm tra toàn vẹn và xác nhận 58 lịch hẹn mẫu.

- Sửa lỗi 51172 khi mở file gộp từ phiên SSMS đang chọn `master`. Script tự chọn `PetCare` bằng `USE [PetCare]`. Đã thử từ `master` sang database QA và xác nhận nâng cấp, chạy lại, đối chiếu dữ liệu đều đạt.

- Sửa lỗi 51176 trên PetCare cục bộ. Metadata cho thấy `UserTokens.failed_attempts` là cột mở rộng. Hai script nâng cấp xử lý cột này khi có và đổi tên thành `so_lan_that_bai`. SQL Server QA xác nhận giữ nguyên giá trị và chạy lại được. Database PetCare đang dùng chỉ được đọc metadata.

- Sửa lỗi 51177 ở `dbo.sp_helpdiagrams`. Các bước nâng cấp bỏ qua thủ tục và hàm Database Diagrams của SSMS, đồng bộ với việc giữ nguyên `dbo.sysdiagrams`. Đã kiểm tra SQL Server QA với cả cột mở rộng `failed_attempts` và thủ tục sơ đồ, xác nhận thủ tục sơ đồ giữ nguyên và chạy được sau nâng cấp.

### Đồng bộ khóa trong file cài mới PetCare

- `database/petcare.sql` đặt tên rõ ràng cho khóa chính, khóa ngoại và ràng buộc duy nhất. Giữ các quan hệ ghép và bổ sung `MaXacThuc.so_lan_that_bai` với mặc định 0 theo schema trên SQL Server cục bộ.
- Cài mới trên SQL Server QA và xác nhận 14 bảng, 106 cột, 14 khóa chính, 20 khóa ngoại đang được kiểm tra, hai khóa ngoại ghép và 58 lịch hẹn mẫu. PetCare đang dùng chỉ được đọc metadata.

### Bổ sung dữ liệu nhiều kỳ cho Báo cáo vận hành

- Thêm `database/petcare_operations_sample_data.sql`, chạy sau dữ liệu mẫu cơ bản trên database demo. Thêm lịch dịch vụ, lưu trú, giao dịch tiền mặt/online, hoàn tiền, đánh giá và hồ sơ mới. Phạm vi gồm ba năm dương lịch trước và năm hiện tại tới hôm qua theo giờ Việt Nam.
- SQL Server QA ngày 15/12/2026 ghi nhận thêm 4.538 lịch, 4.410 giao dịch gồm 284 khoản hoàn, 959 đánh giá và 168 khách đăng ký theo tháng. Có lịch, giao dịch đã chốt và hồ sơ khách mới trong đủ 48 tháng. Chạy lại không tăng số lịch, giao dịch hay đánh giá. Kiểm tra toàn vẹn đạt.

- Khi SSMS hiện nhiều lỗi IntelliSense sau đổi tên bảng, kiểm tra kết quả trong Messages. Đã đọc metadata và xác nhận `dbo.TaiKhoan.thu_dien_tu` tồn tại trên PetCare. Phiên SSMS trong ảnh vẫn chạy bản seed cũ dùng `@batch`; bản trên ổ đĩa xử lý theo lô và đã chạy thành công trong khoảng 57 giây trên QA.

### Dữ liệu demo lịch đang xử lý và hoàn tiền khác kỳ

- `database/petcare_operations_scenarios.sql` chạy sau seed báo cáo. Tạo một lịch chờ xác nhận, một lịch đã xác nhận và một lịch đang thực hiện trong cửa sổ 7 ngày. Thêm sáu cặp giao dịch thu vào ngày cuối tháng và hoàn vào ngày đầu tháng sau.
- Đánh dấu dữ liệu mẫu theo tuần và tháng để chạy lại cùng kỳ không tạo trùng. Chỉ chạy trên database demo.

- SQL Server QA xác nhận mỗi trạng thái có một lịch, sáu cặp giao dịch nằm ở hai tháng liền kề và chạy lần hai không tăng số lượng. Kiểm tra toàn vẹn đạt.

- Cập nhật bản `petcare_operations_scenarios.sql` với alias đủ hai cột `v(case_id,final_status)` và đánh dấu bản đã sửa lỗi 8158 ở đầu file. File dữ liệu mẫu cơ bản ghi thứ tự chạy hai script báo cáo.

### Gộp toàn bộ dữ liệu demo vào petcare_sample_data.sql

- `database/petcare_sample_data.sql` chứa dữ liệu cơ bản, lịch sử báo cáo nhiều năm và các ca vận hành bổ sung đã sửa lỗi 8158. Chạy một lần sau khi có schema PetCare tiếng Việt trên database demo. Hai script con vẫn dùng được khi chỉ cần chạy một phần.

- Kiểm tra file gộp trên SQL Server QA. Database mới có 4.605 lịch hẹn, đủ ba trạng thái đang xử lý và sáu cặp thu–hoàn khác tháng. Chạy toàn bộ file lần hai giữ nguyên số lịch hẹn, giao dịch và thông báo.

## Xác minh đổi tên bảng/cột tiếng Việt đã áp dụng xong trên database chia sẻ — 15/12/2026

- Theo yêu cầu người dùng ("database đã đổi tên các bảng, phải cập nhật models vân vân"), đã kiểm tra lại: phần code (models, DAO, `database/petcare.sql` và các script migration) **đã được cập nhật xong trong commit `fd8980f`** (đã nằm trên `HEAD`, không còn gì uncommitted) — DAO đọc/ghi đều dùng tên bảng/cột tiếng Việt (`dbo.TaiKhoan`, `ma_tai_khoan`, `ho_ten`...), không còn nơi nào trong `src/` tham chiếu tên bảng tiếng Anh cũ (`dbo.Users`, `dbo.Pets`...). Riêng model Java (`Users.java`, `Pets.java`...) không cần đổi vì tên trường Java độc lập với tên cột DB, chỉ `StaffSkills.java` (scaffold, chỉ có comment nêu tên bảng) đã được sửa comment ở đúng commit trên.
- `mvn compile` và `mvn test-compile` (Maven IntelliJ, `-Dmaven.repo.local=C:/Users/ADMIN/.m2/repository`) chạy sạch, không lỗi.
- Các mục "Chưa áp dụng vào database đang dùng" / "Chưa chạy trên database đang dùng" ghi ở hai mục phía trên (lúc viết migration) **nay đã lỗi thời**: chạy `DatabaseConnectionTest` (chỉ đọc) nhắm database chia sẻ `bunnny.tail1f20d2.ts.net` xác nhận `dbo.TaiKhoan` tồn tại và có 200 dòng; truy vấn `sys.tables` (chỉ đọc) xác nhận đủ 13 bảng tên tiếng Việt (`TaiKhoan`, `ThuCung`, `DichVu`, `GoiDichVu`, `ChiTietGoiDichVu`, `KyNangNhanVien`, `CaLamViec`, `GioMoCua`, `PhongLuuTru`, `LichHen`, `ChiTietLichHen`, `ThanhToan`, `ThongBao`) và không còn bảng tiếng Anh cũ nào (`Users`, `Pets`, `Services`...) — tức ai đó đã tự chạy `petcare_upgrade_vi.sql` (hoặc tương đương) trên database chính sau khi viết các mục ghi chú trên.
- Kết luận: không còn việc gì cần làm thêm cho yêu cầu này — code và database chia sẻ đã khớp nhau hoàn toàn về tên bảng/cột tiếng Việt. Không sửa thêm file nào trong lượt này ngoài cập nhật ghi chú này.

## Kiểm tra lại (phiên khác) — xác nhận không cần sửa code, phát hiện 1 việc cần hỏi người dùng — 15/12/2026

- Theo yêu cầu người dùng "kiểm tra xem có cần sửa code nào không vì database đã thay đổi", đã tự grep độc lập toàn bộ `src/main/java` (không dựa vào ghi chú mục trên) tìm `rs.get*(...)` và `dbo.<Tên bảng cũ>` theo 14 bảng tiếng Anh cũ: không còn chỗ nào đọc cột hoặc gọi bảng bằng tên tiếng Anh cũ. Các chỗ còn thấy `dbo.Reviews` trong `AppointmentDAOImpl`/`ReviewDAOImpl` là view tương thích có thật trong `petcare.sql` (dòng ~2195, `CREATE VIEW dbo.Reviews AS ...`), không phải sót tên bảng. Xác nhận lại kết luận mục trên vẫn đúng: **không cần sửa code nào thêm**.
- ⚠️ Phát hiện khi kiểm tra `git status`: toàn bộ `database/.gitkeep`, `database/petcare.sql`, `database/petcare_operations_sample_data.sql`, `database/petcare_operations_scenarios.sql`, `database/petcare_rename_columns_vi.sql`, `database/petcare_rename_tables_vi.sql`, `database/petcare_sample_data.sql`, `database/petcare_upgrade_vi.sql` đang ở trạng thái **staged để xóa** (đã `git add` sau khi xóa khỏi thư mục, chưa commit) — không rõ do ai/phiên nào làm, không phải do lượt kiểm tra này. Việc này **mâu thuẫn** với `PROJECT_STRUCTURE.md` (mục "database", dòng 123-132) vẫn mô tả các file này là script cài đặt/migration chính thức đang dùng, và với chính mục ghi chú phía trên (`fd8980f`) coi các file này là một phần đã hoàn thành của migration.
- Đã hỏi người dùng; người dùng xác nhận **giữ lại, không xóa**. Đã `git restore --staged database/` rồi `git restore database/` để khôi phục nguyên 7 file (`petcare.sql`, `petcare_operations_sample_data.sql`, `petcare_operations_scenarios.sql`, `petcare_rename_columns_vi.sql`, `petcare_rename_tables_vi.sql`, `petcare_sample_data.sql`, `petcare_upgrade_vi.sql`) về đúng nội dung ở commit `fd8980f`; `database/.gitkeep` không khôi phục lại (file rỗng, không cần thiết vì thư mục đã có nội dung). `git status` sau khi khôi phục chỉ còn `dalam.md` modified (ghi chú này), không còn gì khác uncommitted.
## Sửa rủi ro "Hủy online không hủy link PayOS" — 15/12/2026

- Rủi ro đã ghi ở mục "Kiểm tra lại tích hợp PayOS — 15/12/2026": `cancelPendingPayment` trước đây chỉ đổi trạng thái nội bộ sang `FAILED`, không gọi PayOS hủy link/QR đã tạo — nếu khách bấm Hủy đúng lúc link còn hiệu lực (60 giây) thì vẫn có thể bị quét/trả tiền sau đó mà hệ thống không đối soát lại được.
- Đã thêm `cancel(long orderCode)` vào `PayOSGateway` (không throws, best-effort — theo đúng mẫu `CloudinaryUtil.deleteByUrl`) và triển khai trong `PayOSClient` gọi `payOS.paymentRequests().cancel(orderCode)` của SDK `vn.payos:payos-java:2.0.1`, nuốt lỗi + log SLF4J nếu PayOS từ chối (link đã PAID/đã hết hạn/mất mạng...) — không chặn việc khách hủy phía ứng dụng.
- `PaymentService.cancelPendingPayment` gọi `payOSGateway.cancel(paymentId)` trước khi đổi `FAILED` nội bộ, chỉ khi `method == ONLINE` (CASH không có link PayOS nên bỏ qua); có thêm lớp bọc `try/catch` ở tầng service để chắc chắn lỗi gateway không bao giờ chặn việc hủy cục bộ.
- 3 test mới trong `PaymentServiceTest` (TDD, theo đúng kiểu mock `Proxy` sẵn có của `PayOSGateway`/`PaymentDAO`): gọi `cancel` đúng mã khi hủy ONLINE, bỏ qua khi hủy CASH, và vẫn hủy cục bộ thành công khi `cancel` ném lỗi. `mvn test`: 147 test, 0 lỗi, 3 tích hợp bỏ qua.
- Chưa test bằng tiền thật cho đúng nhánh "hủy giữa chừng rồi quét QR cũ" (rủi ro thấp sau khi đã sửa, do PayOS tự chặn link đã bị hủy phía họ) — chỉ xác minh qua test giả lập.

## Sửa lỗi OTP xác thực email/đặt lại mật khẩu bị gãy sau migration 14 bảng — 15/12/2026

- Người dùng báo lỗi "Không thể xử lý lúc này. Vui lòng thử lại sau." khi nhập đúng mã OTP ở `/xac-thuc-email`. Dùng quy trình debug có hệ thống (đọc code → tái hiện lỗi thật trên DB dùng chung qua `sqlcmd` → xác nhận nguyên nhân) thay vì đoán.
- Nguyên nhân gốc: migration `petcare_14_tables.sql` (10/12/2026) gộp `EmailVerificationTokens`/`PasswordResetTokens` thành view trên `UserTokens`, nhưng bảng mới và 2 view không có cột `failed_attempts` — trong khi `ConsumeEmailVerificationOtp`/`ConsumePasswordResetOtp` (từ `petcare_email_otp.sql`) vẫn đọc/ghi cột này. Gọi thử trực tiếp 2 procedure trên DB dùng chung tái hiện đúng lỗi SQL 207 `Invalid column name 'failed_attempts'` — xảy ra với **mọi** mã OTP, không phân biệt đúng/sai, nên ảnh hưởng toàn bộ người dùng đăng ký từ sau 10/12, cả luồng xác thực email lẫn quên mật khẩu.
- Xác nhận riêng: bước tạo tài khoản (`AuthService.registerCustomer`) ghi `Users` và gửi OTP **trước, độc lập** với bước nhập OTP — nên tài khoản test trước đó của người dùng vẫn được tạo thành công bình thường, chỉ riêng bước xác thực bị lỗi. Không phải dữ liệu rác.
- Đã thêm `database/petcare_usertokens_failed_attempts.sql` (idempotent): thêm cột `failed_attempts INT NOT NULL DEFAULT 0` vào `UserTokens`, `CREATE OR ALTER` lại 2 view để lộ cột này ra. Không đổi 2 procedure (vốn đã đúng từ đầu, lỗi nằm ở schema).
- Tài khoản ứng dụng `petcare_backend` không có quyền `ALTER TABLE` (đúng thiết kế phân quyền) nên người dùng tự chạy migration bằng SSMS trên DB dùng chung `bunnny.tail1f20d2.ts.net`. Sau khi chạy: gọi lại đúng 2 lệnh đã tái hiện lỗi trước đó qua `sqlcmd`, xác nhận hết lỗi 207; người dùng tự xác thực email thật qua web cho tài khoản bị kẹt trước đó, thành công.
- Lưu ý khi test đăng ký lại: tài khoản dùng email/SĐT cũ **đã tồn tại** (đăng ký thành công từ trước, chỉ chưa xác thực) — đăng ký lại cùng email/SĐT sẽ báo "đã được sử dụng"; cần vào thẳng `/xac-thuc-email` xác thực hoặc dùng "Gửi lại mã" cho đúng tài khoản đó, không đăng ký mới.
- Chưa chạy lại toàn bộ Maven test suite sau thay đổi này vì không đụng code Java, chỉ sửa schema DB dùng chung.

- Thay ba cụm ảnh bị mờ hoặc thiếu nội dung ở mục 3.8.10 báo cáo PetCare. Chụp lại trang chủ, cơ sở Quận 3 và các màn hình xác thực từ bản chạy cục bộ; dùng bản xem trước JSP cho bước tạo mật khẩu mới. Xác nhận ba ảnh mới đúng vị trí trong Google Docs.

## Rà lại bộ ảnh báo cáo PetCare mục 3.8.10 — 16/12/2026

- Rà 27 màn hình và dàn lại từ 7 cụm ảnh sang 4 cụm hai cột, bỏ phần đệm trắng và canh giữa các cụm trong Google Docs.
- Chụp lại các màn hình xác thực, cơ sở Quận 3, hồ sơ theo vai trò và thanh toán. Dùng dữ liệu minh họa có chú thích cho hồ sơ và thanh toán.
- Mở Google Docs để xác nhận tiêu đề, đoạn giới thiệu và cụm ảnh đầu hiển thị liền nhau.

## Sửa xung đột CSS selector tại `/home` (4 bước) và `/customer/dat-lich` (4 hình thức đặt lịch) — 16/12/2026

- Trên trang chủ (`/home`), selector `.p4b-step span` trong `src/main/webapp/assets/css/home.css` đè lên `.p4b-num`, khiến 4 ô số `01`–`04` mất `display: inline-flex` và bị đổi từ chữ trắng sang màu xám `#607080` trên nền xanh `#075C45`.
- Trên trang đặt lịch (`/customer/dat-lich`), selector `.bk-mode-btn span` trong `src/main/webapp/assets/css/customer.css` đè lên `.bk-mode-ico`, khiến 4 ô icon (`Dịch vụ lẻ`, `Nhiều dịch vụ`, `Gói Combo`, `Phòng lưu trú`) mất căn giữa flex (SVG bị lệch góc trên bên trái) và các thẻ chưa chọn bị đổi màu icon sang xám mờ.
- Đã sửa thành `.p4b-step > div span` (`home.css`), `.bk-mode-btn > span:not(.bk-mode-ico)` và `.bk-mode-btn.active > span:not(.bk-mode-ico)` (`customer.css`), đồng thời nâng `home.css?v=17` ở `src/main/webapp/index.jsp` và `customer.css?v=5` ở `src/main/webapp/customer/datLich.jsp`. Đã chạy `mvn -q war:exploded` thành công (chưa chụp trình duyệt lại trên Tomcat đang chạy).
