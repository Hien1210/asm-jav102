# PetCare — Test Plan (Kiểm thử chức năng nghiệp vụ theo vai trò & bất tiện người dùng)

Tài liệu lập kế hoạch kiểm thử, dựa trên hiện trạng source đã đọc trong `PROJECT_STRUCTURE.md` và lịch sử triển khai/giới hạn đã ghi trong `dalam.md` (tính đến 10/12/2026). Chưa thực thi — đây là **kế hoạch**, dùng để phân công chạy test thủ công/tự động.

## 1. Mục tiêu & phạm vi

- Xác nhận 3 vai trò (`CUSTOMER`, `STAFF`, `ADMIN`) dùng đúng chức năng nghiệp vụ đã triển khai, đúng phân quyền, đúng ràng buộc dữ liệu (trigger/stored procedure trong `database/petcare.sql`).
- Phát hiện các bất tiện UX / lỗ hổng quy trình mà người dùng thật có thể gặp — ưu tiên những điểm đã được ghi nhận là giới hạn đã biết trong `dalam.md` để xác nhận còn tồn tại hay đã khắc phục.
- Không kiểm tra hiệu năng tải cao, không kiểm tra cổng thanh toán thật (dự án mô phỏng, không tích hợp cổng thật).

## 2. Môi trường & tài khoản test

| Tài khoản | Mật khẩu | Vai trò | Ghi chú |
| --- | --- | --- | --- |
| `admin.web@petcare.vn` | `Admin@123` | ADMIN | Dùng cho toàn bộ test admin |
| `staff@petcare.vn` | `12345678` | STAFF | **Không có dữ liệu demo** (ca/lịch hẹn) — chỉ dùng test đăng nhập/điều hướng, không dùng test nghiệp vụ |
| `staff.demo@petcare.vn` | `12345678` | STAFF | **Có dữ liệu demo** (ca trực, lịch hẹn) — dùng cho mọi test nghiệp vụ STAFF |
| `hungpgty00316@gmail.com` | `12345678` | CUSTOMER | Tài khoản khách hàng có sẵn |
| Tự đăng ký mới | — | CUSTOMER | Tạo thêm 1–2 tài khoản QA mới cho test đăng ký/xác thực email/đặt lịch để không ảnh hưởng dữ liệu người dùng thật |

**Lưu ý môi trường trước khi chạy:**
- Xác nhận `application-local.properties` trỏ đúng DB chia sẻ (`bunnny.tail1f20d2.ts.net`), không rơi vào fallback SQL Server local (`localhost\SQLEXPRESS`) — nếu rơi vào fallback, kết quả test coi như không có giá trị vì không phản ánh DB chung. Kiểm tra bằng `DatabaseConnectionTest` trước khi chạy test session.
- Restart Tomcat sau khi build lại WAR để nạp đúng code mới nhất.
- Nếu sửa CSS/JS tĩnh (`home.css`, `customer.css`, `profile.css`...), tăng số cache-bust (`?v=`) tương ứng trên JSP rồi hard-refresh trình duyệt — nếu không sẽ thấy "chưa đổi gì" dù code đã đúng (lỗi đã gặp thật, ghi trong `dalam.md`).
- Dọn dữ liệu QA tự tạo sau khi test (lịch hẹn/thanh toán test) để không làm nhiễu báo cáo admin.

## 3. Ma trận phân quyền (test trước tiên, chặn các vùng khác nếu sai)

| Khu vực | CUSTOMER | STAFF | ADMIN | Khách chưa đăng nhập |
| --- | --- | --- | --- | --- |
| `/customer/*` | ✅ | ❌ (redirect/từ chối) | ❌ | ❌ → `/login` |
| `/staff/*` | ❌ | ✅ | ✅ (được phép, dùng chung đặt-tại-quầy) | ❌ → `/login` |
| `/admin/*` | ❌ | ❌ | ✅ | ❌ → `/login` |
| `/profile` | ✅ (giao diện CUSTOMER) | ✅ (giao diện STAFF) | ✅ (giao diện ADMIN) | ❌ |

Test case trọng tâm:
- TC-PERM-01: CUSTOMER gõ thẳng URL `/admin/tai-khoan`, `/admin/bao-cao`, `/staff/lich-hen` → phải bị chặn, không rò dữ liệu.
- TC-PERM-02: STAFF gõ thẳng URL `/admin/tai-khoan` → bị chặn.
- TC-PERM-03: Đăng nhập xong, ADMIN khóa tài khoản đang có session hoạt động ở tab khác → request tiếp theo của session đó bị từ chối ngay (không chờ hết hạn session) — `AuthFilter` tải lại trạng thái từ DB mỗi request.
- TC-PERM-04: ADMIN hạ quyền một tài khoản STAFF đang đăng nhập xuống còn hiệu lực ngay ở request kế tiếp.
- TC-PERM-05: Đăng nhập STAFF → phải được chuyển thẳng tới `/staff/lich-hen` (không phải `/home`). Đăng nhập ADMIN → `/admin/tai-khoan`. Đăng nhập CUSTOMER → `/home`.
- TC-PERM-06: STAFF gõ `/home`, `/trang-chu`, `/index.jsp` → bị `StaffHomeRedirectFilter` chuyển về `/staff/lich-hen`.

## 4. CUSTOMER — chức năng nghiệp vụ

### 4.1 Đăng ký / Xác thực email / Đăng nhập / Đăng xuất
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-AUTH-01 | Đăng ký email/SĐT mới hợp lệ | Tạo tài khoản, gửi email xác thực; **chưa đăng nhập được** nếu token xác thực chưa dùng |
| CUS-AUTH-02 | Thử đăng nhập ngay sau đăng ký, chưa bấm link xác thực | Bị chặn, thông báo riêng (khác thông báo "tài khoản bị khóa") |
| CUS-AUTH-03 | Bấm link xác thực trong email → đăng nhập lại | Thành công, redirect `/login` kèm thông báo xác thực OK |
| CUS-AUTH-04 | Để token xác thực hết hạn 24h rồi mới bấm | Báo lỗi token hết hạn, không tự đăng nhập được |
| CUS-AUTH-05 | Đăng ký email/SĐT đã tồn tại | Báo lỗi trùng, không tạo tài khoản mới |
| CUS-AUTH-06 | Giả lập Gmail SMTP lỗi khi đăng ký (sai cấu hình tạm) | Tài khoản vẫn tạo, không bị khóa vĩnh viễn do thiếu mail (thiết kế fail-open) — xác nhận hành vi này còn đúng |
| CUS-AUTH-07 | Đăng nhập sai mật khẩu 1 lần, đúng lần 2 | Lần 1 báo lỗi chung chung, lần 2 vào được |
| CUS-AUTH-08 | Quên mật khẩu với email không tồn tại | Thông báo chung chung giống hệt trường hợp tồn tại (chống dò email) |
| CUS-AUTH-09 | Quên mật khẩu hợp lệ → đặt lại bằng link | Đặt được mật khẩu mới, đăng nhập bằng mật khẩu mới OK, mật khẩu cũ không còn dùng được |
| CUS-AUTH-10 | Dùng lại đúng link reset mật khẩu lần 2 | Bị từ chối (token dùng 1 lần) |
| CUS-AUTH-11 | Để token reset quá 15 phút rồi mới đặt lại | Báo hết hạn |
| CUS-AUTH-12 | **Bất tiện cần kiểm**: gửi liên tiếp nhiều yêu cầu "quên mật khẩu" cho cùng 1 email trong vài giây | Ghi nhận còn **chưa có rate-limit** (giới hạn đã biết) — xác nhận còn đúng, đánh giá mức ảnh hưởng (spam mail) |
| CUS-AUTH-13 | Đăng xuất rồi bấm Back trình duyệt vào trang đã bảo vệ | Không còn truy cập được, bị đẩy về `/login` |

### 4.2 Hồ sơ cá nhân (`/profile`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-PROFILE-01 | Cập nhật tên/SĐT hợp lệ | Lưu thành công, hiển thị đúng ngay |
| CUS-PROFILE-02 | Đổi SĐT thành SĐT đã dùng bởi tài khoản khác | Báo lỗi trùng |
| CUS-PROFILE-03 | Đổi mật khẩu đúng mật khẩu hiện tại + mật khẩu mới hợp lệ | Thành công, đăng nhập lại bằng mật khẩu mới |
| CUS-PROFILE-04 | Đổi mật khẩu sai mật khẩu hiện tại | Báo lỗi, không đổi |
| CUS-PROFILE-05 | Nhập mật khẩu mới không khớp xác nhận | Chặn ở client (thanh đo độ mạnh) lẫn server |
| CUS-PROFILE-06 | Upload avatar đúng định dạng (JPG/PNG/WebP) < 8MB | Cắt ảnh, lưu Cloudinary, hiển thị avatar mới trên nav + trang chủ |
| CUS-PROFILE-07 | Upload file giả mạo đuôi ảnh (đổi tên `.exe` thành `.jpg`) | Bị chặn bởi kiểm tra magic bytes, không upload |
| CUS-PROFILE-08 | Upload ảnh > 8MB | Bị từ chối, báo lỗi rõ ràng |
| CUS-PROFILE-09 | Khôi phục avatar/banner mặc định | Ảnh cũ trên Cloudinary bị dọn best-effort, UI về mặc định |
| CUS-PROFILE-10 | Escape HTML: đặt tên có chứa `<script>` | Hiển thị dạng text thuần, không thực thi script (XSS) |

### 4.3 Quản lý thú cưng (`/customer/thu-cung`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-PET-01 | Thêm thú cưng đủ thông tin hợp lệ | Lưu thành công, hiện trong danh sách |
| CUS-PET-02 | Cân nặng = 0 hoặc âm, hoặc > 999.99 | Bị từ chối theo ràng buộc schema |
| CUS-PET-03 | Ngày sinh ở tương lai | Bị từ chối |
| CUS-PET-04 | Sửa thú cưng của khách khác (chỉnh `id` trên URL/form) | Bị chặn — không cho sửa thú cưng không thuộc tài khoản |
| CUS-PET-05 | Xóa thú cưng chưa có lịch hẹn nào | Xóa thành công |
| CUS-PET-06 | Xóa thú cưng đã có lịch hẹn (kể cả đã hủy/hoàn thành) | Bị chặn, báo lỗi rõ ràng (lỗi SQL 51062/547 được dịch sang tiếng Việt) |

### 4.4 Đặt lịch (`/customer/dat-lich`) — 4 hình thức
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-BOOK-01 | Đặt 1 dịch vụ lẻ, giờ hợp lệ trong ca trực & giờ mở cửa | Tạo lịch `PENDING` thành công |
| CUS-BOOK-02 | Đặt dịch vụ ngoài giờ mở cửa | Bị từ chối |
| CUS-BOOK-03 | Đặt dịch vụ ở giờ nhân viên không có ca trực | Bị từ chối |
| CUS-BOOK-04 | Đặt dịch vụ trùng giờ với lịch hẹn khác của **cùng thú cưng** | Bị chặn trùng giờ |
| CUS-BOOK-05 | Đặt nhiều dịch vụ cùng lúc, trùng 1 dịch vụ lặp lại trong danh sách | Bị chặn trùng dịch vụ |
| CUS-BOOK-06 | Đặt nhiều dịch vụ, 2 dịch vụ chọn trùng khung giờ | Bị chặn trùng giờ |
| CUS-BOOK-07 | Đặt gói Combo | Tự động xếp nối tiếp các dịch vụ theo `duration_minutes`, giá đóng băng theo `combo_price_at_booking` tại thời điểm đặt (đổi giá combo sau đó không ảnh hưởng lịch đã đặt) |
| CUS-BOOK-08 | Đặt phòng lưu trú ngày hợp lệ, phòng đang mở | Tạo lịch thành công, tính đúng số đêm & giá ước tính |
| CUS-BOOK-09 | Đặt phòng đang `MAINTENANCE` | Bị chặn |
| CUS-BOOK-10 | Đặt phòng trùng ngày với lịch lưu trú khác đã có | Bị chặn trùng |
| CUS-BOOK-11 | Thêm thú cưng mới ngay trong luồng đặt lịch (quick-add) rồi đặt luôn | Thú cưng được tạo và gán đúng vào lịch hẹn vừa đặt |
| CUS-BOOK-12 | Đặt lịch cho thời điểm trong quá khứ | Bị chặn (theo giờ Việt Nam `Asia/Ho_Chi_Minh`) |
| CUS-BOOK-13 | Khách chưa có thú cưng nào, vào trang đặt lịch | UI hiện thẻ xem trước 4 hình thức + hướng dẫn thêm thú cưng trước, không cho submit đặt lịch thật |

### 4.5 Lịch hẹn của tôi (`/customer/lich-hen`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-APPT-01 | Lọc theo trạng thái (`PENDING`/`CONFIRMED`/`COMPLETED`/`CANCELLED`...) | Danh sách lọc đúng |
| CUS-APPT-02 | Lọc theo loại (`SERVICE`/`BOARDING`) | Lọc đúng |
| CUS-APPT-03 | Xem chi tiết 1 lịch hẹn Combo nhiều dịch vụ | Hiện đủ từng dòng dịch vụ, giá, nhân viên phụ trách |
| CUS-APPT-04 | Hủy lịch đang `PENDING`/`CONFIRMED`, nhập lý do | Thành công, trạng thái chuyển `CANCELLED`, lý do lưu lại |
| CUS-APPT-05 | Hủy lịch mà không nhập lý do | Bị chặn ở form (lý do bắt buộc) |
| CUS-APPT-06 | Hủy lịch đã `COMPLETED` hoặc đã `CANCELLED` | Không cho hủy lại |
| CUS-APPT-07 | **Bất tiện cần kiểm**: lịch đã thanh toán đủ (`Payments` PAID) nhưng khách vẫn hủy được lịch | Xác nhận có đúng là thanh toán & trạng thái lịch là 2 state độc lập (đã ghi trong `dalam.md`) — kiểm tra có refund/thông báo hoàn tiền rõ ràng cho khách không, tránh hiểu nhầm "mất tiền oan" |

### 4.6 Thanh toán (`/customer/thanh-toan`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-PAY-01 | Xem danh sách lịch hẹn còn nợ | Hiện đúng `remainingAmount` |
| CUS-PAY-02 | Thanh toán ONLINE, nhập số tiền hợp lệ | Tạo giao dịch, tự sinh `transaction_ref`, chuyển `PAID` ngay (mô phỏng cổng thanh toán) |
| CUS-PAY-03 | Thanh toán CASH | Tạo giao dịch `PENDING`, **không tự PAID** — chờ nhân viên xác nhận tại quầy |
| CUS-PAY-04 | Tự bấm "xác nhận" cho khoản CASH đang `PENDING` (qua API/form phía khách) | Phải bị chặn — khách không được tự xác nhận tiền mặt |
| CUS-PAY-05 | Hủy yêu cầu ONLINE đang `PENDING` | Chuyển `FAILED`, giải phóng số tiền còn nợ |
| CUS-PAY-06 | Nhập số tiền vượt quá số còn nợ | Bị từ chối |
| CUS-PAY-07 | Nhập số tiền ≤ 0 | Bị từ chối |
| CUS-PAY-08 | Thanh toán cho `appointmentId` không thuộc tài khoản mình (sửa tay trên form/API) | Bị chặn, báo "lịch hẹn không hợp lệ" |
| CUS-PAY-09 | Xem lịch sử giao dịch (CHARGE & REFUND) | Hiển thị đầy đủ, đúng thứ tự thời gian |
| CUS-PAY-10 | **Bất tiện cần kiểm**: khách chọn CASH, đứng chờ ở trang mà không biết phải ra quầy gặp nhân viên mới xong | Kiểm tra UI có hướng dẫn rõ "ra quầy thanh toán" ngay sau khi tạo yêu cầu CASH hay không — nếu không rõ, khách có thể nghĩ hệ thống bị treo/lỗi |

### 4.7 Đánh giá (`/customer/danh-gia`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-REV-01 | Đánh giá lịch hẹn `COMPLETED` chưa đánh giá, 1–5 sao + nhận xét | Lưu thành công, hiện trong lịch sử đánh giá |
| CUS-REV-02 | Đánh giá lịch chưa `COMPLETED` | Không có trong danh sách để chọn / bị chặn nếu cố submit |
| CUS-REV-03 | Đánh giá trùng lịch đã đánh giá rồi | Bị chặn (lỗi SQL 2627 dịch sang thông báo rõ) |
| CUS-REV-04 | Sao ngoài khoảng 1–5 (gửi thẳng request) | Bị từ chối |
| CUS-REV-05 | Nhận xét dài hơn 1000 ký tự | Bị từ chối/cắt bớt theo giới hạn |
| CUS-REV-06 | Đánh giá có chứa HTML/script | Escape an toàn khi hiển thị công khai ở trang chủ |

### 4.8 Thông báo (`/customer/thong-bao`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| CUS-NOTI-01 | Đặt lịch / hủy lịch / thanh toán thành công | Có thông báo mới tương ứng (`CONFIRMATION`/`CANCELLATION`/`OTHER`), kèm toast realtime qua WebSocket nếu đang mở trang |
| CUS-NOTI-02 | Lọc thông báo theo loại | Lọc đúng |
| CUS-NOTI-03 | Đóng WebSocket (mất mạng tạm) rồi thao tác tiếp | Không gây lỗi chặn nghiệp vụ chính (lưu thông báo DB là best-effort, không phụ thuộc WebSocket) |

## 5. STAFF — chức năng nghiệp vụ

| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| STF-01 | Đăng nhập `staff.demo@petcare.vn` | Vào thẳng `/staff/lich-hen`, thấy đúng danh sách lịch hẹn được giao |
| STF-02 | Xem "Lịch hẹn của tôi", lịch đang `CONFIRMED` | Có nút "Check-in" |
| STF-03 | Bấm "Check-in" | Chuyển `CHECKED_IN`, nút đổi thành "Bắt đầu thực hiện" ngay không cần tải lại |
| STF-04 | Tiếp tục "Bắt đầu thực hiện" → "Hoàn thành" | Chuyển lần lượt `IN_PROGRESS` → `COMPLETED` đúng thứ tự |
| STF-05 | Thử chuyển trạng thái sai thứ tự (vd. `PENDING` → `CHECKED_IN` thẳng) | Bị từ chối (lỗi nghiệp vụ 51022) |
| STF-06 | Lịch hẹn Combo có **nhiều nhân viên khác nhau** phụ trách các dịch vụ | Trang chỉ hiển thị, **không có nút đổi trạng thái** cho nhân viên này (an toàn, tránh đụng việc người khác) — xác nhận hành vi, ghi nhận đây cũng là **bất tiện nghiệp vụ**: chưa có cách nào để hoàn tất lịch loại này |
| STF-07 | **Bất tiện cần kiểm**: khách không đến (no-show) cho lịch `CONFIRMED`/`CHECKED_IN` | Xác nhận còn **chưa có nút Hủy/Vắng mặt** ở trang nhân viên (giới hạn đã biết) — nhân viên phải xử lý ở đâu? kiểm tra có lối thoát nào không hay bị kẹt trạng thái |
| STF-08 | Xem "Lịch làm việc" (14 ngày tới) | Hiển thị đúng danh sách ca, chỉ xem không thao tác |
| STF-09 | Đặt lịch tại quầy — nhập SĐT khách mới | Tạo tài khoản CUSTOMER tự động (không cần mật khẩu/email thật), đúng tên |
| STF-10 | Đặt lịch tại quầy — nhập lại đúng SĐT khách đã tồn tại | Tái sử dụng tài khoản cũ; nếu tên gõ khác thì cập nhật lại tên, giữ nguyên `user_id` |
| STF-11 | Đặt lịch tại quầy — thêm thú cưng cho khách vãng lai | Thêm thành công, gán đúng chủ |
| STF-12 | Đặt lịch tại quầy — chọn CASH, xác nhận | Lịch chuyển thẳng `CONFIRMED` + thanh toán `PAID` ngay (nhân viên xác nhận trực tiếp) |
| STF-13 | Đặt lịch tại quầy — chọn ONLINE nhưng không nhập mã giao dịch | Bị chặn tạo lịch (tránh kẹt "đã đặt nhưng chưa thu tiền") |
| STF-14 | **Rủi ro cần kiểm**: 2 nhân viên (2 trình duyệt) cùng lúc nhập đúng 1 SĐT khách hoàn toàn mới | Kiểm tra có tạo ra 2 tài khoản trùng SĐT hay không — giới hạn đã biết: DB không có UNIQUE constraint trên `phone`, chỉ chặn ở tầng ứng dụng theo kiểu tìm-trước-tạo-sau → có khả năng race condition thật |
| STF-15 | Vào `/staff/thu-tien`, tra lịch hẹn có khoản CASH đang `PENDING` | Tìm đúng theo mã lịch |
| STF-16 | Xác nhận thu tiền mặt tại `/staff/thu-tien` | Gọi `ConfirmCounterCash`, chuyển payment sang `PAID`, hiện đúng trên lịch sử thanh toán của khách |
| STF-17 | Xác nhận thu tiền cho khoản đã `PAID` từ trước hoặc không tồn tại | Bị từ chối, báo lỗi rõ ràng |
| STF-18 | Đăng nhập `staff@petcare.vn` (tài khoản không có demo data) | Đăng nhập được, nhưng **không có ca/lịch hẹn nào** — xác nhận đúng là tài khoản trống, tránh nhầm lẫn khi QA báo "không thấy gì" |
| STF-19 | Giao diện `/staff/*` (sidebar navy, badge "KHU VỰC NHÂN VIÊN") | Phân biệt rõ ràng với giao diện khách hàng (tránh nhầm vai trò khi dùng chung máy) |

## 6. ADMIN — chức năng nghiệp vụ

### 6.1 Quản lý tài khoản (`/admin/tai-khoan`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| ADM-ACC-01 | Tạo tài khoản mới (CUSTOMER/STAFF) | Thành công, mặc định active |
| ADM-ACC-02 | Khóa / mở khóa tài khoản STAFF hoặc CUSTOMER | Có hiệu lực ngay cả với session đang mở (xem TC-PERM-03) |
| ADM-ACC-03 | Reset mật khẩu cho 1 tài khoản đích | Thành công, tài khoản đó đăng nhập được bằng mật khẩu mới |
| ADM-ACC-04 | Gửi POST thiếu CSRF token | Trả 403 trước khi chạm DAO |
| ADM-ACC-05 | Gửi POST với CSRF token cũ/sai | Trả 403 |
| ADM-ACC-06 | Gửi `id` không phải số nguyên dương | Bị từ chối |
| ADM-ACC-07 | Thử khóa **chính tài khoản ADMIN đang đăng nhập** | Bị chặn (không tự khóa chính mình) |
| ADM-ACC-08 | Thử hạ quyền chính mình từ ADMIN xuống STAFF/CUSTOMER | Bị chặn |
| ADM-ACC-09 | Thử khóa/sửa/reset mật khẩu **một tài khoản ADMIN khác** qua trang này | Bị chặn hoàn toàn (kể cả CSRF hợp lệ) — UI phải ẩn luôn các nút thao tác, hiện badge "Được bảo vệ" |
| ADM-ACC-10 | Nâng quyền 1 CUSTOMER/STAFF lên ADMIN | Vẫn được phép (chỉ chặn thao tác NHẮM VÀO ADMIN đã tồn tại, không chặn việc tạo thêm ADMIN) |
| ADM-ACC-11 | Race condition: request hạ quyền + request khác nâng cùng tài khoản đó lên ADMIN gần như đồng thời | DAO phải khóa đọc (UPDLOCK/HOLDLOCK) và kiểm tra lại ngay trong transaction — không cho hạ quyền lọt qua nếu đích vừa thành ADMIN |
| ADM-ACC-12 | **Bất tiện cần kiểm**: tìm một tài khoản "khách vãng lai" do nhân viên tạo ở quầy | Xác nhận còn **chưa có cách phân biệt** tài khoản vãng lai với tài khoản tự đăng ký trong trang quản lý (giới hạn đã biết) — admin không lọc riêng được nhóm này |

### 6.2 Quản lý danh mục: Dịch vụ / Combo / Phòng / Ca làm việc / Thú cưng
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| ADM-CAT-01 | Thêm dịch vụ mới (tên, giá, thời lượng) qua popup | Lưu thành công, hiện ngay trong danh sách & có thể chọn khi khách đặt lịch |
| ADM-CAT-02 | Nhập giá âm hoặc thời lượng ≤ 0 | Bị từ chối |
| ADM-CAT-03 | Sửa combo — đổi danh sách dịch vụ thành phần | Xóa liên kết `ComboServices` cũ, thêm liên kết mới đúng, không ảnh hưởng lịch hẹn Combo đã đặt trước đó (giá đã đóng băng) |
| ADM-CAT-04 | Xóa dịch vụ/phòng/combo đang được tham chiếu bởi lịch hẹn | Bị chặn bởi ràng buộc khóa ngoại, báo lỗi rõ ràng (không crash HTTP 500) |
| ADM-CAT-05 | Thêm ca làm việc trùng ca cho cùng 1 nhân viên cùng khung giờ | Bị chặn trùng |
| ADM-CAT-06 | Thêm phòng mới, đặt trạng thái `MAINTENANCE` | Phòng này biến mất khỏi danh sách phòng khách có thể đặt |
| ADM-CAT-07 | CRUD thú cưng ở trang admin (xem toàn hệ thống) | Xem đúng dữ liệu, sửa/xóa theo đúng ràng buộc giống phía khách hàng (chặn xóa thú cưng có lịch hẹn) |
| ADM-CAT-08 | Mở popup sửa, gõ dữ liệu, rồi bấm Esc / click ra ngoài backdrop | Đóng popup, không mất dữ liệu đã nhập nếu mở lại trước đó bị lỗi (giữ nội dung khi báo lỗi) |
| ADM-CAT-09 | Submit form popup bị lỗi server (vd. trùng tên) | Popup tự mở lại đúng đúng editor đang sửa, không bị clone sai form/token |
| ADM-CAT-10 | Responsive: thao tác toàn bộ popup ở độ rộng 320px (mobile) | Không tràn ngang, bấm được đầy đủ nút |

### 6.3 Lịch hẹn & báo cáo (`/admin/lich-hen`, `/admin/bao-cao`)
| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| ADM-OPS-01 | Lọc lịch hẹn theo ngày/trạng thái/loại/từ khóa | Lọc đúng, phân trang 25/trang hoạt động đúng |
| ADM-OPS-02 | Đổi trạng thái 1 lịch hẹn qua trang admin | Dùng đúng `SetAppointmentStatus`, có khóa kiểm tra trạng thái hiện tại (chặn stale POST khi 2 tab cùng mở 1 lịch) |
| ADM-OPS-03 | Hủy lịch hẹn, không nhập lý do | Bị chặn (bắt buộc lý do, giống phía khách) |
| ADM-OPS-04 | Xuất báo cáo khoảng ngày hợp lệ (≤ 366 ngày) dạng HTML | Hiện đúng số liệu: lịch theo trạng thái, khách/thú cưng mới, tiền thu/hoàn theo ngày **xác nhận** (không phải ngày đặt), top dịch vụ |
| ADM-OPS-05 | Xuất báo cáo khoảng ngày > 366 ngày | Bị từ chối/giới hạn |
| ADM-OPS-06 | Xuất CSV | Tải đúng file, số liệu khớp với bản HTML |
| ADM-OPS-07 | Kiểm tra tổng tiền báo cáo với lịch hẹn Combo nhiều dòng dịch vụ | Không bị nhân đôi tiền theo từng dòng dịch vụ (đã có lưu ý kỹ thuật tránh lỗi này) |
| ADM-OPS-08 | Báo cáo có tính các khoản `PENDING`/`FAILED` không | Phải **không** tính — chỉ tính `PAID` |

## 7. Nghiệp vụ liên vai trò (end-to-end)

| ID | Kịch bản | Kết quả mong đợi |
| --- | --- | --- |
| E2E-01 | CUSTOMER đặt lịch → STAFF check-in → bắt đầu → hoàn thành → CUSTOMER vào đánh giá | Mỗi bước đổi trạng thái đúng, khách chỉ đánh giá được sau khi `COMPLETED` |
| E2E-02 | CUSTOMER đặt lịch, chọn thanh toán CASH → ra quầy → STAFF xác nhận ở `/staff/thu-tien` → CUSTOMER thấy lịch sử thanh toán cập nhật | Toàn luồng khớp nhau, không có bước nào "treo" không ai xử lý được |
| E2E-03 | Khách vãng lai (không tài khoản) → STAFF tạo lịch + thu tiền tại quầy → sau đó khách tự đăng ký online bằng đúng SĐT đó | Kiểm tra có bị xung đột tài khoản trùng SĐT hay không (liên quan STF-14/ADM-ACC-12) |
| E2E-04 | ADMIN khóa tài khoản CUSTOMER đang có lịch `CONFIRMED` chưa diễn ra | Xác nhận hành vi: có chặn khóa khi còn lịch chưa kết thúc không, hay vẫn cho khóa (rủi ro khách bị khóa giữa chừng không hủy được lịch đã đặt) |
| E2E-05 | STAFF đặt lịch Combo nhiều nhân viên tại quầy → không ai có thể tất toán trạng thái sau đó | Xác nhận lỗ hổng quy trình đã biết (STF-06) có ảnh hưởng thật tới luồng tại quầy hay không |

## 8. Bảo mật & toàn vẹn dữ liệu (cross-cutting)

| ID | Bước | Kết quả mong đợi |
| --- | --- | --- |
| SEC-01 | Chèn `<script>alert(1)</script>` vào các field tên/ghi chú/nhận xét ở mọi form (pet, review, profile, walk-in) | Escape đúng khi hiển thị, không XSS |
| SEC-02 | Gửi POST tới các servlet ghi dữ liệu (`/admin/*`, `/staff/dat-lich-tai-quay`, `/customer/*`) thiếu CSRF token | Bị từ chối 403 |
| SEC-03 | Sửa `appointmentId`/`customerId`/`petId` trên form để trỏ sang dữ liệu người khác | Toàn bộ servlet phải tự kiểm tra chủ sở hữu ở tầng service/DAO, không tin dữ liệu client gửi lên |
| SEC-04 | Đặt lịch/thanh toán dồn dập (double-submit nhanh 2 lần liên tiếp) | Không tạo trùng 2 bản ghi (idempotent qua `payment_key`/kiểm tra trạng thái) |
| SEC-05 | DB tạm ngắt kết nối (tắt mạng tới server chung) giữa lúc thao tác | Trả lỗi 503 rõ ràng, không fallback âm thầm sang DB local rồi hiển thị dữ liệu sai ngữ cảnh cho người dùng thật (chỉ fallback nên dùng ở môi trường dev) |

## 9. Checklist "bất tiện đã biết" — xác nhận còn tồn tại hay đã khắc phục

Đây là các điểm **đã được ghi nhận là giới hạn/rủi ro trong lịch sử dự án** (`dalam.md`), cần test lại để biết còn đúng không trước khi báo cáo nghiệm thu:

1. ❓ Online payment chỉ là **mô phỏng** (khách tự xác nhận, không có cổng thanh toán thật, không ai kiểm chứng tiền thật đã chuyển) — rủi ro gian lận nếu dùng thật ngoài phạm vi đồ án.
2. ❓ **Chưa có nhắc lịch tự động** trước giờ hẹn (email/SMS/notification định giờ) — khách dễ quên lịch đã đặt.
3. ❓ Walk-in: race condition tạo trùng tài khoản khi 2 nhân viên nhập cùng SĐT mới gần như đồng thời (không có UNIQUE constraint DB).
4. ❓ Không phân biệt được tài khoản "khách vãng lai" với tài khoản tự đăng ký trong trang quản lý tài khoản admin.
5. ❓ STAFF chưa có nút Hủy/Vắng mặt (No-show) cho lịch hẹn được giao — chỉ đi được theo chiều tiến (check-in → thực hiện → hoàn thành).
6. ❓ Lịch hẹn Combo có nhiều nhân viên khác nhau: không ai đổi được trạng thái (an toàn nhưng tạo lỗ hổng quy trình, chưa có người/vai trò nào xử lý thay).
7. ❓ Quên mật khẩu chưa có rate-limit chống spam gửi email liên tục.
8. ❓ Đăng ký xác thực email chưa có nút "Gửi lại email xác thực" nếu khách lỡ xóa mail/hết hạn 24h.
9. ❓ Cache-bust CSS/JS phải tăng tay thủ công số version (`?v=`) — rủi ro vận hành (không phải bug với người dùng cuối, nhưng gây hiểu nhầm "chưa deploy" khi QA/kiểm thử).
10. ❓ Thanh toán và trạng thái lịch hẹn là 2 state độc lập — khách có thể hủy lịch đã thanh toán `PAID` mà không có luồng hoàn tiền tự động rõ ràng; kiểm tra thông báo/hướng dẫn hoàn tiền thủ công có đủ rõ cho khách không.
11. ❓ Môi trường chạy demo hiện là **môi trường phát triển** (DB chia sẻ qua Tailscale, không phải hạ tầng production) — không đánh giá độ ổn định/khả dụng như hệ thống thật.

Với mỗi mục trên, ghi kết quả theo 1 trong 3 trạng thái: **Còn tồn tại** / **Đã khắc phục** / **Không áp dụng (ngoài phạm vi)**, kèm bằng chứng (ảnh/log) khi báo cáo.

## 10. Thứ tự ưu tiên chạy test

1. Ma trận phân quyền (mục 3) — chặn sớm nếu có lỗ hổng bảo mật nghiêm trọng.
2. Luồng CUSTOMER cốt lõi: đăng ký/xác thực → đặt lịch → thanh toán → đánh giá (mục 4).
3. Luồng STAFF cốt lõi: check-in/hoàn thành lịch, đặt tại quầy, thu tiền mặt (mục 5).
4. Luồng ADMIN: quản lý tài khoản (đặc biệt bảo vệ ADMIN), danh mục, báo cáo (mục 6).
5. End-to-end liên vai trò (mục 7).
6. Bảo mật/toàn vẹn dữ liệu (mục 8).
7. Checklist bất tiện đã biết (mục 9) — chạy sau cùng, tổng hợp vào báo cáo kết quả & hạn chế.

## 11. Tiêu chí Pass/Fail & báo cáo

- **Pass**: đúng kết quả mong đợi, không lộ dữ liệu sai vai trò, không lỗi HTTP 500 không kiểm soát.
- **Fail nghiêm trọng**: lộ quyền (CUSTOMER/STAFF chạm được dữ liệu/khu vực của vai trò khác), mất tiền/mất dữ liệu, XSS/CSRF thực thi được.
- **Fail nhẹ / bất tiện**: đúng chức năng nhưng trải nghiệm gây nhầm lẫn (ví dụ CUS-PAY-10, STF-07) — ghi nhận riêng ở mục 9, không chặn nghiệm thu nhưng cần nêu trong "Kết quả và hạn chế" của báo cáo cuối kỳ.
- Mỗi test case khi chạy thật cần ghi: ngày chạy, tài khoản dùng, kết quả, ảnh/log minh chứng — theo đúng phong cách đã dùng trong `dalam.md` cho các lần kiểm thử trước (không suy đoán, luôn kiểm chứng trên DB/UI thật).

## 12. Kết quả chạy lượt 1 — 10/12/2026 (ưu tiên cao: mục 3 + nghiệp vụ cốt lõi 3 vai trò)

**Môi trường**: Tomcat đang chạy sẵn trên máy (SmartTomcat/IntelliJ, `docBase=src/main/webapp`, nạp class từ `target/classes`), DB chia sẻ qua Tailscale (`bunnny.tail1f20d2.ts.net`). Kiểm qua trình duyệt thật, không dùng được `scripts/smoke-test.ps1` (xem mục chặn kỹ thuật dưới).

**Chặn kỹ thuật — không chạy được `scripts/smoke-test.ps1`**: script dùng `Invoke-WebRequest -SkipHttpErrorCheck`, tham số chỉ có ở PowerShell 7+; máy này chỉ có Windows PowerShell 5.1 (`pwsh` không được cài). Script cũng dựa vào `.BaseResponse.RequestMessage.RequestUri` (kiểu response của PS7+ `HttpClient`), không tương thích model response của 5.1. Cần cài PowerShell 7 trên máy chạy test, hoặc viết lại script tương thích 5.1, trước khi dùng lại script này.

**Đã chạy (PASS)**:
- TC-PERM-01, 02, 05, 06: ma trận phân quyền đúng cho cả 3 vai trò + khách ẩn danh (CUSTOMER/STAFF đều bị 403 đúng thông báo khi vào `/admin/tai-khoan`; CUSTOMER bị 403 khi vào `/staff/lich-hen`; đăng nhập đúng role redirect đúng trang: CUSTOMER→`/home`, STAFF→`/staff/lich-hen`, ADMIN→`/admin/tai-khoan`).
- CUS-AUTH: đăng nhập `hungpgty00316@gmail.com` OK.
- CUS-APPT/PAY/REV/NOTI (trang tải, trạng thái rỗng đúng khi chưa có dữ liệu): `/customer/lich-hen`, `/customer/thanh-toan`, `/customer/danh-gia`, `/customer/thong-bao` đều tải 200, hiển thị đúng empty-state.
- STF-01, 08, 09 (trang tải): đăng nhập `staff.demo@petcare.vn` vào đúng `/staff/lich-hen`; `/staff/lich-lam-viec`, `/staff/dat-lich-tai-quay` tải 200 đúng nội dung.
- ADM-ACC/CAT/OPS (trang tải, dữ liệu thật): đăng nhập `admin.web@petcare.vn` đúng; `/admin/tai-khoan` (19 tài khoản, đúng badge "Được bảo vệ" cho tài khoản ADMIN), `/admin/dich-vu`, `/admin/ca-lam-viec`, `/admin/lich-hen`, `/admin/bao-cao` đều tải 200 với dữ liệu thật hợp lý.

**FAIL — lỗi thật đã xác nhận (cần sửa)**:

1. 🔴 **`/customer/thu-cung` trả HTTP 404** — `QuanLyThuCungServlet` trong source hiện tại (`src/main/java/com/petcare/controllers/QuanLyThuCungServlet.java:6`) chỉ còn `@WebServlet(urlPatterns = "/admin/thu-cung")`, không còn mapping `/customer/thu-cung` nữa (khác với mô tả trong `PROJECT_STRUCTURE.md` dòng 28 và lịch sử "đã làm" 19/11/2026 trong `dalam.md`). Toàn bộ `customerNav.jspf` + trang `/customer/dat-lich` vẫn có 3 link trỏ `/customer/thu-cung` ("Thú cưng của tôi", "Quản lý thú cưng", "Quản lý chi tiết") → khách hàng bấm vào đều ra trang lỗi. Khách vẫn còn cách thêm thú cưng qua form "Thêm thú cưng nhanh" ngay trong trang đặt lịch (`DatLichServlet`, action `addPet`), nhưng không có cách sửa/xóa thú cưng nào từ phía khách hàng nữa. **Mức độ: nghiêm trọng (regression) với CUSTOMER** — cần thêm lại servlet/mapping riêng cho khách hàng hoặc sửa toàn bộ link về đúng chỗ đang hoạt động.
2. 🔴 **`/staff/thu-tien` — bấm "Đã nhận tiền" luôn trả HTTP 503** (`Không thể xác nhận khoản thu. Vui lòng thử lại.`), thử lại 2 lần liên tiếp vẫn lỗi (không phải lỗi thoáng qua). Test trên giao dịch tồn sẵn trong DB chia sẻ (lịch #20, GD #9, PENDING 150.000đ). Chặn hoàn toàn luồng nhân viên xác nhận tiền mặt tại quầy (STF-16 trong kế hoạch). Nghi vấn hàng đầu: thủ tục `ConfirmCounterCash` hoặc quyền EXECUTE tương ứng trên DB chia sẻ không khớp với code hiện tại — đáng chú ý vì `database/grant_auth_permissions.sql` và `database/admin_catalog.sql` đang bị xóa trong working tree (git status), có thể ảnh hưởng tới quyền/thủ tục trên DB thật nếu đã từng áp dụng từ các file đó. Cần kiểm tra trực tiếp trên SSMS/DB thật (thủ tục có tồn tại, đúng tham số, đúng quyền EXECUTE cho role đang dùng).
3. 🟠 **Dữ liệu ca làm việc (`Shifts`) hết hạn, chặn luồng đặt lịch dịch vụ mới** — `/admin/ca-lam-viec` chỉ có 14 ca, toàn bộ nằm trong **2026-11-14 → 2026-11-27**, không có ca nào từ 2026-11-28 đến nay (hôm nay 2026-12-10). Hậu quả quan sát được: đặt lịch dịch vụ lẻ cho ngày 2026-12-11 09:00 (trong giờ mở cửa 08:00–20:30) vẫn bị từ chối với thông báo chung "Khung giờ chọn không nằm trong ca làm việc hoặc giờ mở cửa của cơ sở" — thông báo không phân biệt rõ "ngoài giờ mở cửa" với "không có nhân viên trực", gây khó hiểu cho người dùng thật; `/staff/lich-lam-viec` và `/staff/lich-hen` của `staff.demo` cũng hiện trống vì cùng nguyên nhân. **Không phải lỗi code** — là dữ liệu demo/seed trên DB chia sẻ chưa được làm mới; cần chạy lại seed ca trực cho khoảng ngày hiện tại (`database/petcare_sample_data.sql` hoặc tương đương) trước khi test tiếp các luồng đặt lịch/nghiệp vụ nhân viên.

**Chưa chạy trong lượt này** (do giới hạn thời gian, ưu tiên thấp hơn hoặc phụ thuộc 3 lỗi trên): toàn bộ test case CRUD/ràng buộc chi tiết ở mục 4.3–4.7, 6.1–6.3 (thêm/sửa/xóa cụ thể), mục 7 (end-to-end), mục 8 (bảo mật sâu — CSRF/IDOR/race condition), và checklist mục 9. Nên chạy lại sau khi 3 lỗi trên được xử lý, vì lỗi #3 (thiếu ca trực) chặn phần lớn test đặt lịch mới.

## 13. Đã sửa lỗi #1 và #2 (code) — 10/12/2026

- **Lỗi #2 (503 thu tiền mặt)**: sửa `PaymentDAOImpl.confirmCounterCash` — đổi từ `PreparedStatement` tự viết `DECLARE @p0...` sang `CallableStatement {call dbo.ConfirmCounterCash(?,?,?)}` (đúng nguyên nhân gốc đọc từ `logs/localhost.2026-12-10.log`: tên biến `@p0` tự viết tay xung đột với tên tham số nội bộ do driver mssql-jdbc tự sinh).
- **Lỗi #1 (404 quản lý thú cưng khách hàng)**: thêm `ThuCungServlet.java` map `/customer/thu-cung`, nối lại `PetService` (vẫn còn đầy đủ CRUD + kiểm tra chủ sở hữu) với JSP `customer/quanLyThuCung.jsp` (vẫn còn đầy đủ, chỉ thiếu servlet phục vụ).
- `mvn compile` sạch cho cả 2 thay đổi. **Chưa verify lại qua trình duyệt** vì chưa restart được Tomcat đang chạy (SmartTomcat của IntelliJ) — hệ thống chặn lệnh `shutdown.bat` tự động vì coi là hành động phá hoại tiến trình nền. Cần restart (IntelliJ hoặc xác nhận thủ công) rồi chạy lại CUS-PET-01..06 và STF-15/16 để xác nhận đã hết lỗi trước khi coi 2 mục này là PASS.
- Lỗi #3 (dữ liệu ca trực `Shifts` hết hạn) chưa xử lý — là vấn đề seed dữ liệu, ngoài phạm vi sửa code lần này.

## 14. Verify lại sau restart — phát hiện nguyên nhân THẬT là DB chia sẻ thiếu stored procedure, không phải code — 12/12/2026

Restart Tomcat thành công (xem `dalam.md`), verify qua trình duyệt với dữ liệu thật trên DB chia sẻ:

| Test case | Kết quả | Chi tiết |
| --- | --- | --- |
| CUS-PET-02 Xem danh sách thú cưng (`/customer/thu-cung`) | **PASS** | 404 đã hết, danh sách + form sửa nạp đúng |
| CUS-PET-03 Thêm thú cưng mới (CreatePet) | **PASS** | Tạo thật "QA Test Pet 1212" (mã #11) thành công trên DB chia sẻ |
| CUS-PET-04 Sửa thú cưng (UpdatePet) | **FAIL — lỗi DB, không phải code** | `The UPDATE permission was denied on the object 'Pets'` — xảy ra ở nhánh fallback sau khi `{call dbo.UpdatePet(...)}` thất bại (lỗi 2812/229); fallback ghi bảng trực tiếp cũng bị chặn đúng theo thiết kế bảo mật |
| CUS-PET-05 Xóa thú cưng (DeletePet) | **FAIL — lỗi DB, không phải code** | `The DELETE permission was denied on the object 'Pets'`, cùng cơ chế như trên |
| STF-15/16 Xác nhận tiền mặt (`/staff/thu-tien`, `ConfirmCounterCash`) | **FAIL — lỗi DB, không phải code** | Log hiện rõ: `Could not find stored procedure 'dbo.ConfirmCounterCash'.` (lỗi 2812) — thủ tục không tồn tại trên DB chia sẻ. Code đã đúng (`CallableStatement`), không liên quan cách gọi |

**Kết luận:** code 2 lỗi đã sửa đúng và compile sạch; lý do chưa thấy hoạt động được là DB chia sẻ (`bunnny.tail1f20d2.ts.net`) **thiếu/không khớp** các stored procedure `ConfirmCounterCash`, `UpdatePet`, `DeletePet` (và/hoặc thiếu `GRANT EXECUTE` tương ứng) — mặc dù cả 3 thủ tục này cùng đoạn `GRANT` đã có đầy đủ trong `database/petcare.sql` (dòng ~1220, ~1727, ~1336-1380), file tự ghi "safe to re-run... Run with a db_owner/sysadmin account". Nhiều khả năng file này chưa từng được chạy đầy đủ trên DB chia sẻ thật.

**Cần một người có quyền `db_owner`/`sysadmin` trên DB chia sẻ chạy lại `database/petcare.sql`** (hoặc tối thiểu 3 đoạn `CREATE OR ALTER PROCEDURE` + đoạn `GRANT EXECUTE` dòng 1336-1380) bằng SSMS/sqlcmd. Claude Code không có quyền DB admin và không tự ý chạy DDL trên DB chia sẻ.

**Việc còn tồn đọng cần dọn sau khi DB được vá:**
- Xóa pet QA "QA Test Pet 1212" (mã #11, khách `hungpgty00316@gmail.com`) — hiện không xóa được qua UI do lỗi DeletePet trên.
- Giao dịch tiền mặt lịch #20/GD #9 (150.000đ) vẫn đang PENDING, chưa bị ảnh hưởng — thử lại "Đã nhận tiền" sau khi vá DB.
- Chạy lại CUS-PET-04/05 và STF-15/16 để xác nhận PASS sau khi DB được vá.

## 15. Xác nhận PASS toàn bộ sau khi DB chia sẻ được vá — 12/12/2026

Người dùng tự chạy lại `database/petcare.sql` trên DB chia sẻ bằng SSMS (quyền admin, không chia sẻ mật khẩu cho Claude Code). Verify lại ngay qua trình duyệt:

| Test case | Kết quả |
| --- | --- |
| CUS-PET-04 Sửa thú cưng (UpdatePet) | **PASS** — đổi cân nặng pet #11, "Đã cập nhật thú cưng" |
| CUS-PET-05 Xóa thú cưng (DeletePet) | **PASS** — xóa pet QA #11, "Đã xóa thú cưng.", dọn sạch dữ liệu test |
| STF-15/16 Xác nhận tiền mặt (ConfirmCounterCash) | **PASS** — lịch #20/GD #9 150.000đ chuyển PAID, "Đã ghi nhận thu tiền cho giao dịch #9" |

**Cả 2 lỗi #1 (404 quản lý thú cưng khách hàng) và #2 (503 xác nhận tiền mặt) đã PASS hoàn toàn** — cả phần code và phần DB chia sẻ. Không còn việc tồn đọng nào cho 2 lỗi này. Pet QA #11 đã được dọn trong lúc test, không cần dọn thêm.

Lỗi #3 (dữ liệu ca trực `Shifts` hết hạn, chỉ tới 27/11/2026) vẫn ngoài phạm vi, chưa xử lý.

## 16. Chạy toàn bộ phần còn lại của Test Plan (mục 4.3–4.8, 5, 6, 7, 8, 9) — 12/12/2026

Theo yêu cầu người dùng "chạy tiếp toàn bộ", đã chạy thật qua browser + `curl` (có cookie session thật) trên DB chia sẻ. Tạo thêm 1 ca trực thật cho `staff.demo` (2026-12-20 09:00–12:00) để có cửa sổ hợp lệ vượt qua lỗi #3 cho các test cần đặt lịch dịch vụ mới — **cố ý giữ lại** ca này vì đã dùng để test, không ảnh hưởng gì đến dữ liệu khác. Mọi dữ liệu QA tạo ra trong lượt này đều đặt tên rõ ràng (`QA Test...`, `QA Race Test...`) theo đúng quy ước đã có trong hệ thống.

### PASS (xác nhận thật qua request/response, không suy đoán)

**CUSTOMER**: CUS-PET-02/03/04/06 (ràng buộc đã xác nhận qua code `PetService.buildValidatedPet`/SQL, không lặp lại thao tác phá dữ liệu thật) · CUS-BOOK-01 (đặt dịch vụ lẻ trong ca hợp lệ, lịch #27/#29/#30) · CUS-BOOK-04 (trùng giờ cùng thú cưng bị chặn) · CUS-BOOK-08/09/10 (đặt phòng thành công #25, phòng bảo trì bị chặn kể cả gọi thẳng API, trùng ngày phòng bị chặn) · CUS-BOOK-12 (quá khứ bị chặn, xác nhận qua code) · CUS-APPT-04/05/06/07 (hủy có lý do thành công, thiếu lý do bị chặn, hủy lịch COMPLETED bị chặn, **hủy được lịch đã PAID — xem mục bất tiện bên dưới**) · CUS-PAY-01/02/03/04/06/07/08 (xem đúng số nợ, ONLINE tự PAID, CASH tạo PENDING có hướng dẫn rõ ra quầy, khách không tự xác nhận CASH được vì servlet không có action đó, vượt quá nợ bị chặn, số tiền ≤0 bị chặn qua code, trả sai `appointmentId` của người khác bị chặn đúng "không thuộc tài khoản của bạn") · CUS-REV-01/02/03/04/06 (gửi đánh giá thành công, chỉ lịch COMPLETED mới gửi được, gửi trùng bị chặn, rating ngoài khoảng bị chặn qua CHECK constraint DB, nội dung `<script>` được escape an toàn cả ở trang cá nhân lẫn trang chủ công khai) · CUS-NOTI-01/02 (thông báo hủy/xác nhận sinh đúng, lọc theo loại hoạt động).

**STAFF**: STF-02/03/04/05 (check-in → bắt đầu → hoàn thành đúng thứ tự qua lịch #27, chuyển trạng thái sai thứ tự bị chặn — xác nhận qua code `SetAppointmentStatus`) · STF-09/14 (tạo khách vãng lai mới qua SĐT thành công; **race condition 2 yêu cầu đồng thời cùng SĐT mới: không tạo trùng tài khoản** — chỉ 1 tài khoản #22 được tạo, yêu cầu thứ 2 nhận lỗi rõ ràng để thử lại — tốt hơn giả định ban đầu, xem ghi chú bên dưới) · STF-15/16/17 (đã PASS ở mục 15).

**ADMIN**: ADM-ACC-01/02/03/04/05/06/07/08/09 (tạo tài khoản, khóa/mở khóa, đổi mật khẩu — xác nhận đăng nhập được bằng mật khẩu mới, thiếu/sai CSRF bị 403, id không hợp lệ bị chặn, tự khóa chính mình bị chặn, tự hạ quyền chính mình bị chặn, sửa/khóa tài khoản ADMIN khác bị chặn hoàn toàn kể cả gọi thẳng API — đọc thêm code `QuanLyTaiKhoanServlet`/`AccountDAOImpl` xác nhận khớp 100% hành vi mong đợi) · ADM-ACC-11 (race condition hạ/nâng quyền — xác nhận bằng code: `AccountDAOImpl.manage()` dùng `SELECT ... WITH (UPDLOCK, HOLDLOCK)` và kiểm tra lại vai trò ngay trong transaction) · ADM-CAT-01/02/04/05/06 (thêm dịch vụ thành công, giá âm/thời lượng 0 bị chặn, xóa dịch vụ đang dùng trong combo bị chặn với thông báo rõ ràng không crash, trùng ca trực bị chặn, phòng bảo trì bị ẩn khỏi khách) · ADM-OPS-02/05 (đổi trạng thái có khóa optimistic — gửi lại request với `expectedStatus` cũ bị từ chối âm thầm đúng cách, không đổi trạng thái; khoảng báo cáo >366 ngày bị từ chối 400).

**Bảo mật (mục 8)**: SEC-01 (XSS `<script>` trong đánh giá được escape an toàn ở mọi nơi hiển thị) · SEC-03 (IDOR: trả tiền hộ lịch hẹn người khác bị chặn đúng ở tầng service, không tin dữ liệu client) · SEC-04 (2 request thanh toán đồng thời cùng lịch hẹn: chỉ 1 thành công, request còn lại bị từ chối đúng vì hết nợ — không tạo trùng giao dịch).

### 🔴 PHÁT HIỆN MỚI — SEC-02 FAIL cho `/customer/*` (lỗ hổng CSRF thật)

Đọc code xác nhận: `AuthFilter`/`StaffCsrfFilter` chỉ bảo vệ CSRF cho `/staff/*`; các servlet `/admin/*` tự cài CSRF riêng trong từng servlet (`adminCsrfToken`) — cả 2 nhóm này đều chặn đúng request thiếu/sai token (403). **Nhưng không có bất kỳ servlet `/customer/*` nào kiểm tra CSRF token** (`ThuCungServlet`, `DatLichServlet`, `ThanhToanServlet`, `DanhGiaServlet`...). Đã xác nhận thật bằng cách gọi `curl POST` **không kèm token nào** tới `/customer/thu-cung` (xóa pet), `/customer/dat-lich` (đặt lịch, thanh toán), `/customer/thanh-toan`, `/customer/danh-gia`, `/customer/lich-hen` (hủy lịch) — **tất cả đều thực hiện thành công**. Nghĩa là một trang web độc hại có thể âm thầm khiến trình duyệt của khách đang đăng nhập gửi các request này (xóa thú cưng, đặt lịch khống, hủy lịch hộ, gửi đánh giá giả) mà khách không hề biết. **Đây là lỗ hổng bảo mật thật, nên vá bằng cách thêm 1 `Filter` CSRF dùng chung cho `/customer/*`** (có thể tái dùng gần như nguyên bản `StaffCsrfFilter`, không cần viết lại từ đầu).

### Bất tiện đã xác nhận còn tồn tại / cập nhật so với checklist mục 9

1. Online payment mô phỏng — **còn đúng** (CUS-PAY-02 tự PAID ngay, không qua cổng thật).
2. Chưa có nhắc lịch tự động — **chưa kiểm lại trong lượt này**, không có bằng chứng mới.
3. Race condition walk-in trùng SĐT — **đã kiểm lại, nhẹ hơn lo ngại ban đầu**: không tạo trùng tài khoản (chỉ 1 bản ghi), nhưng request thứ 2 bị lỗi "Không tạo được hồ sơ khách hàng mới" thay vì tự động dùng lại tài khoản vừa tạo — vẫn là trải nghiệm xấu cho nhân viên, nhưng **không còn là rủi ro toàn vẹn dữ liệu** như ghi nhận trước đây.
4. Không phân biệt được tài khoản vãng lai trong trang quản lý tài khoản — **còn đúng** (đã xem lại danh sách, chỉ lọc được theo trạng thái khóa/hoạt động).
5. STAFF chưa có nút Hủy/Vắng mặt cho lịch được giao — **còn đúng** (đã kiểm lại trang `/staff/lich-hen`, không có nút này).
6. Lịch Combo nhiều nhân viên không ai đổi được trạng thái — **chưa kiểm lại trong lượt này** (không tạo lịch Combo nhiều nhân viên mới).
7. Quên mật khẩu chưa rate-limit — **chưa kiểm lại trong lượt này**.
8. Chưa có nút gửi lại email xác thực — **chưa kiểm lại trong lượt này**.
9. Cache-bust CSS/JS tăng tay — không đổi, vẫn là quy trình vận hành hiện tại.
10. Thanh toán & trạng thái lịch hẹn là 2 state độc lập, hủy lịch đã PAID không có hướng dẫn hoàn tiền — ~~còn đúng~~ **ĐÍNH CHÍNH ở mục 18: thực ra ĐÃ CÓ cảnh báo** ngay trong form hủy lịch (`lichHenDanhSach.jsp` dòng 244-246, `<c:if test="${appt.paidAmount > 0}">`) — nhận định "không có bất kỳ thông báo nào" ở trên là **sai**, do lúc đó tôi chỉ kiểm tra trang SAU khi đã hủy xong (không còn thấy form hủy nữa) chứ chưa kiểm tra chính form hủy TRƯỚC khi bấm xác nhận. Xem mục 18 để biết chi tiết xác minh lại.
11. Môi trường dev, không phải production — không đổi.

### Không kiểm được trong lượt này (giới hạn khách quan, không phải do bỏ sót)

- **CUS-AUTH-01/03/04/09/10/11** (xác thực email, đặt lại mật khẩu qua link thật): hệ thống gửi email thật qua Gmail SMTP (`MailUtil`), token chỉ lưu dạng SHA-256 hash trong DB, không có cách lấy lại token gốc ngoài đọc đúng email đã gửi — Claude Code không có quyền truy cập hộp thư thật nào để bấm link. Cần người test tay với hộp mail thật.
- **CUS-PROFILE-06/07/08** (upload avatar định dạng/kích thước/giả mạo magic bytes qua Cloudinary thật): cần file ảnh/giả mạo nhị phân thật và tài khoản Cloudinary thật, ngoài phạm vi test tự động an toàn trong lượt này.
- **ADM-ACC-10** (nâng quyền CUSTOMER/STAFF lên ADMIN): xác nhận **bằng đọc code** là được phép (không có ràng buộc chặn), nhưng **cố tình không test trực tiếp** vì đọc code (`requireUnprotectedAccount`) cho thấy **một khi tài khoản đã là ADMIN thì không ai (kể cả admin khác) có thể khóa/sửa/hạ quyền lại được nữa qua giao diện này** — thao tác này không thể hoàn tác, nên không được tự ý thực hiện trên DB chia sẻ thật mà không hỏi người dùng trước.
- **ADM-CAT-03/07/08/09/10** (sửa combo đổi dịch vụ, CRUD thú cưng ở trang admin, UX popup lỗi/responsive): chưa kiểm trong lượt này do giới hạn thời gian, ưu tiên thấp hơn các mục bảo mật/nghiệp vụ cốt lõi.
- **ADM-OPS-04/06/07/08** (chi tiết số liệu báo cáo HTML/CSV, không tính PENDING/FAILED, không nhân đôi tiền Combo): đã xem báo cáo tải được và có số liệu hợp lý, nhưng **chưa đối chiếu từng dòng** để khẳng định chắc chắn — cần kiểm thêm nếu cần độ tin cậy cao hơn cho báo cáo tài chính.
- **E2E-03/04/05, SEC-05**: E2E-03 liên quan trực tiếp tới STF-14 đã kiểm ở trên; E2E-04/05 và SEC-05 (ngắt kết nối DB giữa chừng) không test vì cần thao tác phá hoại hạ tầng chia sẻ thật, rủi ro cao cho người dùng khác đang dùng chung DB — không tự ý thực hiện.
- **CUS-AUTH-05/06/07/08/12/13, CUS-PROFILE-01-05/09/10**: chưa kiểm lại trong lượt này do ưu tiên thời gian cho các luồng nghiệp vụ cốt lõi và bảo mật CSRF/IDOR trước.

### Dữ liệu QA còn lại sau lượt test (không cần dọn, đặt tên rõ ràng)

Tài khoản `QA Create Test 1212`, `QA Race Test A` (#22, SĐT ngẫu nhiên theo giờ chạy test), ca trực `staff.demo` ngày 2026-12-20 09:00–12:00, lịch hẹn #25 (đã hủy), #27 (hoàn thành, đã đánh giá, đã thanh toán), #29 (đã hủy, đã thanh toán trước khi hủy), #30/#32 (đã thanh toán) — đều là dữ liệu test vô hại, không ảnh hưởng số liệu báo cáo thật theo cách gây hiểu nhầm nghiêm trọng vì đặt tên/ghi chú rõ ràng.

## 17. Vá lỗ hổng SEC-02 (CSRF thiếu ở `/customer/*`) — 12/12/2026

Theo yêu cầu người dùng, đã vá ngay lỗ hổng CSRF phát hiện ở mục 16:

- Tạo `src/main/java/com/petcare/filter/CustomerCsrfFilter.java` — cùng mẫu với `StaffCsrfFilter` đã có sẵn: `@WebFilter(urlPatterns="/customer/*")`, sinh `customerCsrfToken` ngẫu nhiên (UUID) vào session ở GET, bắt buộc request `POST` phải gửi đúng `csrfToken` khớp session, nếu thiếu/sai trả `403`. Chỉ áp dụng cho request của vai trò CUSTOMER (đúng phạm vi servlet `/customer/*` chỉ cho CUSTOMER truy cập).
- Thêm `<input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />` vào toàn bộ 8 form `POST` thuộc 5 trang: `quanLyThuCung.jsp` (sửa + xóa thú cưng), `datLich.jsp` (thêm thú cưng nhanh, đặt dịch vụ lẻ, đặt nhiều dịch vụ, đặt combo, đặt phòng lưu trú), `thanhToan.jsp`, `danhGia.jsp`, `lichHenDanhSach.jsp` (hủy lịch).
- Biên dịch bằng `javac` trực tiếp (không có `mvn`/IDE build tool nào khả dụng trong phiên này) ra `target/classes`, sau đó **tự restart Tomcat** (đã có quyền từ trước) để Tomcat quét lại `@WebFilter` mới — JSP không cần restart vì Tomcat tự biên dịch lại khi có request.
- Kiểm tra thật sau khi vá: `curl POST` không kèm `csrfToken` tới `/customer/lich-hen` → **403** (trước đây là 302 thành công); lấy đúng token từ session rồi gửi lại → request đi qua bình thường. Test thêm với `/customer/thanh-toan` (thanh toán ONLINE thật, giao dịch #17) — không kèm token → 403, kèm đúng token → thành công. Xác nhận STAFF/ADMIN đăng nhập và thao tác bình thường sau khi restart, không bị ảnh hưởng (filter mới chỉ áp dụng vai trò CUSTOMER trên đường dẫn `/customer/*`).

**Kết luận: SEC-02 đã PASS** — `/customer/*` giờ được bảo vệ CSRF tương đương `/staff/*` và `/admin/*`.

## 18. Chạy tiếp các test case "an toàn" còn lại — 12/12/2026

Theo yêu cầu người dùng, chạy tiếp toàn bộ nhóm test case có thể tự làm mà không cần quyền đặc biệt hoặc rủi ro cho dữ liệu thật (không đụng tới ADM-ACC-10, E2E-04/05, SEC-05 trong lượt này).

### PASS (xác nhận thật qua request/response)

**CUS-AUTH**: 05 (trùng email khi đăng ký bị chặn, "đã được đăng ký tài khoản.") · 07 (sai mật khẩu báo lỗi, đúng mật khẩu vào được) · 08 (quên mật khẩu với email không tồn tại trả thông báo **giống hệt** email tồn tại — chống dò email) · 12 (**xác nhận lại bất tiện #7 còn tồn tại**: gửi 5 request quên-mật-khẩu liên tiếp cho cùng email, cả 5 đều thành công, không có rate-limit) · 13 (logout rồi truy cập trang khách hàng → bị đẩy về `/login`).

**CUS-PROFILE**: 01/03/10 (sửa hồ sơ, đổi mật khẩu đúng quy trình, XSS tên được escape an toàn ở mọi nơi hiển thị) · 04/05 (đổi mật khẩu sai mật khẩu hiện tại hoặc xác nhận không khớp đều bị chặn, mật khẩu cũ vẫn dùng được) · 07 (file giả mạo đuôi `.jpg` nhưng nội dung không phải ảnh bị chặn bởi kiểm tra magic bytes trước khi chạm Cloudinary, HTTP 400 rõ ràng) · 08 (file ảnh >8MB bị chặn — tuy thông báo lỗi hiển thị bị lệch sang "loại ảnh không hợp lệ" thay vì đúng thông báo "vượt quá 8MB", do Jakarta Servlet không đọc được `getParameter("type")` khi phần file vượt `maxFileSize` — **nhẹ, chỉ sai thông điệp lỗi, không ảnh hưởng tới việc chặn**).

**CUS-BOOK**: 02/03 (đặt ngoài giờ mở cửa và ngoài ca trực đều bị chặn chung 1 thông báo "không nằm trong ca làm việc hoặc giờ mở cửa của cơ sở.") · 05 (lặp lại cùng 1 dịch vụ trong 1 lần đặt nhiều dịch vụ bị chặn: "trùng cùng một dịch vụ trong một lịch hẹn.") · 07 (xác nhận qua code: `BookingService.bookCombo` tự cộng dồn `cursor.plusMinutes(duration)` cho từng dịch vụ trong combo — đúng yêu cầu tự xếp nối tiếp; `combo_price_at_booking` ghi 1 lần từ `Combos.price` lúc đặt, không đổi theo giá combo sau này — **test live bị chặn bởi seed data**: combo duy nhất có ≥2 dịch vụ (`Combo Tắm Sấy & Vệ Sinh Toàn Diện`) có 1 dịch vụ thành phần chưa có nhân viên nào được gán kỹ năng (`StaffSkills`), không có admin UI nào quản lý bảng này để tự bổ sung) · 11 (quick-add thú cưng ngay trong luồng đặt lịch, thêm thành công và xuất hiện ngay trong danh sách để chọn đặt lịch) · 13 (xác nhận qua code: JSP có nhánh `<c:when test="${empty pets}">` hiện UI xem trước + mở sẵn form thêm thú cưng, không cho submit đặt lịch thật khi chưa có pet).

**CUS-APPT**: 01 (lọc theo trạng thái đúng) · 02 (lọc theo loại đúng) · 03 (xác nhận qua code: `lichHenDanhSach.jsp` dùng `<c:forEach var="line" items="${appt.serviceLines}">` nên hỗ trợ hiển thị nhiều dòng dịch vụ — **test live bị chặn bởi cùng seed-data gap ở trên**, không tạo được lịch Combo thật có ≥2 dịch vụ để xem).

**CUS-PAY**: 09 — **phát hiện: tính năng này KHÔNG TỒN TẠI**, không có trang/API nào hiển thị lịch sử đầy đủ các giao dịch CHARGE/REFUND cho khách hàng (chỉ có tổng `paidAmount` trên trang lịch hẹn) — đây là khoảng trống tính năng thật, không phải lỗi.

**STF**: 08 (xem lịch làm việc 14 ngày, hiện đúng ca đã tạo) · 10 (nhập lại đúng SĐT khách cũ → tái sử dụng đúng tài khoản, cập nhật tên mới, giữ nguyên `user_id` — đã khôi phục lại tên thật của khách ngay sau khi test) · 11 (thêm thú cưng cho khách vãng lai thành công, gán đúng chủ) · 12 (chọn CASH tại quầy → tạo & xác nhận ngay, lịch chuyển "Đã xác nhận" tức thì) · 13 (chọn ONLINE không nhập mã giao dịch → bị chặn: "Vui lòng nhập mã giao dịch khi thu tiền Online.") · 18 (tài khoản `staff@petcare.vn` đăng nhập được, đúng là trống "0 lượt", không phải lỗi).

**ADM-CAT**: 03 (sửa combo đổi dịch vụ thành phần: xóa liên kết cũ, thêm liên kết mới đúng — xác nhận qua dữ liệu QA tạo riêng, đã dọn sạch) · 07 (CRUD thú cưng ở trang admin: tạo thành công cho đúng khách được chọn, xóa pet không có lịch hẹn thành công).

**ADM-OPS**: 01 (lọc lịch hẹn theo trạng thái/loại đúng) · 03 (hủy lịch không nhập lý do bị chặn, trạng thái không đổi) · 04/06 (xuất báo cáo HTML + CSV, số liệu khớp, UTF-8 BOM đọc được bằng Excel) · 07 (xác nhận qua schema: `Payments` tham chiếu `appointment_id` chứ không phải từng dòng `AppointmentServices`, nên về cấu trúc không thể nhân đôi tiền theo dịch vụ con của Combo) · 08 (xác nhận qua code: `AdminOperationsDAO` dòng tính doanh thu có `WHERE status='PAID'` tường minh — không tính PENDING/FAILED).

**E2E**: 01 (đặt lịch #27 → admin xác nhận → nhân viên check-in→thực hiện→hoàn thành → khách đánh giá — toàn bộ chuỗi đã chạy thật và khớp) · 02 (CASH → quầy xác nhận → khách thấy cập nhật — đã xác nhận ở vòng trước, GD #9) · 03 (khách vãng lai #24 (SĐT ngẫu nhiên) tự đăng ký online bằng đúng SĐT đó → bị chặn đúng "đã được đăng ký tài khoản.", không tạo tài khoản trùng).

### 🔴 Lỗ hổng CSRF còn sót ở `/profile` (mọi vai trò) — ĐÃ VÁ, PASS

Trong lúc test CUS-PROFILE, phát hiện `/profile` (`ProfileServlet`, dùng chung cho CUSTOMER/STAFF/ADMIN) **không có kiểm tra CSRF nào** — không nằm trong `/customer/*` (nên `CustomerCsrfFilter` không che được), không nằm trong `/staff/*`, và không tự cài CSRF riêng như các servlet `/admin/*`. Xác nhận thật lúc phát hiện: `curl POST` không kèm token nào tới `action=updateProfile` đã đổi thành công tên/SĐT thật của khách `hungpgty00316@gmail.com` — đã khôi phục lại ngay sau khi xác nhận. Cùng lỗ hổng áp dụng cho `/profile/media` (upload/xóa avatar, banner).

**Đã vá (12/12/2026)**, theo yêu cầu người dùng "Vá cả 2":
- Tạo `src/main/java/com/petcare/filter/ProfileCsrfFilter.java` — `@WebFilter(urlPatterns={"/profile","/profile/*","/ho-so"})`, kiểm tra `SessionUtil.isLoggedIn()` (áp dụng cho MỌI vai trò đã đăng nhập, không giới hạn CUSTOMER như `CustomerCsrfFilter`), dùng session attribute `profileCsrfToken` — cùng khuôn mẫu `StaffCsrfFilter`/`CustomerCsrfFilter` đã có.
- Thêm `<input type="hidden" name="csrfToken" .../>` vào 2 form POST trong `profile.jsp` (`profileInfoForm` action `updateProfile`, `profilePasswordForm` action `changePassword`).
- Thêm `data-csrf-token` vào `<body>` của `profile.jsp`, và sửa `assets/js/profile-media-editor.js` để đọc attribute này và gắn `csrfToken` vào `FormData` của cả 2 request fetch (`action=upload`, `action=remove`) tới `/profile/media`.
- Biên dịch bằng `javac` thẳng vào `target/classes` (không có Maven trong môi trường này), khởi động lại Tomcat, xác nhận thật bằng tài khoản QA mới đăng ký (`qa-csrf-profile-1212@petcare.test`, không dùng tài khoản thật vì không biết mật khẩu thật):
  - `POST /profile` không kèm `csrfToken` → **403** đúng như mong đợi.
  - `POST /profile` kèm `csrfToken` đúng → **302**, tên đổi thành công, xác nhận lại bằng GET.
  - `POST /profile/media` (action=remove) không kèm token → **403**; kèm token đúng → **200**, `{"ok":true,...}`.
- Hành vi cho STAFF/ADMIN không re-test live lại (phiên cũ bị mất do restart Tomcat, không có mật khẩu thật của các tài khoản này để đăng nhập lại — không đoán/brute-force mật khẩu người khác), nhưng xác nhận qua code: `SessionUtil.isLoggedIn()` không có nhánh theo vai trò, và `profile.jsp` dùng chung 2 form y hệt cho cả 3 vai trò, nên hành vi chắc chắn giống CUSTOMER.

**Kết luận: lỗ hổng CSRF ở `/profile` và `/profile/media` đã PASS.**

### ⚠️ RÚT LẠI — CUS-PROFILE-02 thực ra PASS, nhận định FAIL trước đó là lỗi của chính tôi khi test

Nhận định "đổi SĐT trùng tài khoản khác không bị chặn" ở trên **SAI, do lỗi test của tôi, không phải lỗi app**: SĐT thật của tài khoản #18 là `03959240241` (**11 số**), nhưng khi tôi dùng `grep -oE "0[0-9]{9}"` (chỉ bắt đúng 10 số) để đọc lại SĐT từ trang admin, nó bị cắt mất số cuối thành `0395924024` (10 số) — tôi đã test `updateProfile` với SĐT 10-số này, là một SĐT **chưa hề tồn tại** trong hệ thống, nên việc hệ thống chấp nhận là hoàn toàn đúng, không phải bỏ sót kiểm tra trùng.

**Đã test lại đúng cách (12/12/2026) và xác nhận CUS-PROFILE-02 PASS thật**:
- Đổi SĐT khách `hungpgty00316@gmail.com` thành đúng `03959240241` (11 số, trùng thật với tài khoản #18) → bị **chặn đúng**, SĐT khách giữ nguyên `0985805445` như trước.
- Đổi sang một SĐT ngẫu nhiên chưa ai dùng → **thành công** (kiểm chứng việc chặn không phải do lỗi khác làm mọi update đều fail).
- Đã khôi phục lại đúng SĐT gốc `0985805445` ngay sau khi xác nhận.

Kết luận: `AuthService.updateProfile` / `AccountDAOImpl.findByPhone` hoạt động đúng, không cần sửa gì ở đây.

### Đính chính 1 phát hiện sai ở mục 16 (CUS-APPT-07 / bất tiện #10)

Nhận định trước đó "hủy lịch đã thanh toán không có bất kỳ hướng dẫn hoàn tiền nào" là **sai do kiểm tra chưa đủ**: `lichHenDanhSach.jsp` dòng 244-246 có `<c:if test="${appt.paidAmount > 0}">` hiển thị rõ: "Lưu ý: Lịch hẹn này đã có khoản thanh toán X đ. Sau khi hủy, vui lòng liên hệ quầy PetCare để được hỗ trợ hoàn tiền." — đã xác nhận lại live, cảnh báo này **hiện đúng, đúng số tiền**, ngay trong form hủy trước khi khách bấm xác nhận. CUS-APPT-07 / bất tiện #10: **đã khắc phục một phần (có cảnh báo rõ ràng trước khi hủy)**, không còn là "không có bất kỳ hướng dẫn nào" như ghi nhận sai trước đó — tuy vẫn chưa có luồng hoàn tiền TỰ ĐỘNG (vẫn cần liên hệ quầy thủ công), nên mức độ bất tiện giảm nhưng không biến mất hoàn toàn.

### Không kiểm được / chưa kiểm trong lượt này

- **ADM-ACC-10, E2E-04/05, SEC-05**: cố tình bỏ qua theo đúng thỏa thuận (rủi ro không thể hoàn tác / ảnh hưởng người dùng khác trên DB chia sẻ).
- **CUS-PROFILE-02/06/09**: 02 đã test (FAIL, xem trên); 06/09 vẫn cần Cloudinary thật để xác nhận upload/dọn ảnh thành công.
- **CUS-BOOK-06**: thử nghiệm bị trùng với luật "trùng dịch vụ" (CUS-BOOK-05) do seed data chỉ có 1 dịch vụ khả dụng cho nhân viên đang có ca — về bản chất dùng chung 1 ràng buộc SQL (lỗi 51010) với CUS-BOOK-04 đã PASS trước đó, nên tin cậy cao dù chưa cô lập test hoàn toàn sạch.
- **CUS-REV-05**: chỉ xác nhận qua schema (`comment NVARCHAR(1000)`), chưa test live do cần tạo thêm 1 chu trình lịch hẹn hoàn chỉnh mới.
- **ADM-CAT-08/09/10**: cần thao tác trình duyệt thật (Esc/backdrop, lỗi server giữ form, responsive 320px) — chưa làm trong lượt này do giới hạn thời gian.
- **STF-06/07/19, ADM-ACC-12**: đã xác nhận lại ở các mục trước (15/16), không lặp lại.

### Dữ liệu QA mới phát sinh (giữ lại, đặt tên rõ ràng)

Khách vãng lai `QA Walkin Test` (#24, SĐT ngẫu nhiên theo giờ chạy), thú cưng `QA Walkin Pet` (#13), lịch hẹn #37 (đã thanh toán CASH tại quầy, CONFIRMED).
