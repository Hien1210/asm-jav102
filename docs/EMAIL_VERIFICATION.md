# Xác thực email khi đăng ký — 20/11/2026

## Cập nhật đối chiếu tài liệu giai đoạn 1–2, mục 4.2.1–4.2.2 — 09/12/2026

Trước khi chỉnh sửa ngày 09/12/2026, hai mục trong tài liệu Google Docs còn mô tả luồng **liên kết xác thực/đặt lại mật khẩu** trước ngày 08/12/2026. Mã nguồn hiện tại đã chuyển cả hai luồng sang **mã OTP 6 chữ số nhập trên trang web**; các phần bên dưới của file này là ghi chép lịch sử của luồng liên kết.

- **4.2.1 Xác thực email khi đăng ký:** Sau khi tạo tài khoản, PetCare gửi OTP qua Gmail SMTP. Khách nhập OTP tại `/xac-thuc-email` để xác thực rồi đăng nhập. Mã có hiệu lực 24 giờ và dùng một lần; có thể yêu cầu gửi lại khi mã hết hạn. Không còn bước bấm liên kết trong email. Tài khoản vẫn bị chặn đăng nhập khi còn mã xác thực chưa dùng, kể cả mã đã hết hạn. Cần áp dụng migration `database/petcare_email_otp.sql` bên cạnh bảng `EmailVerificationTokens` trước khi triển khai bản mã nguồn này.
- **4.2.2 Đặt lại mật khẩu qua email:** Từ trang đăng nhập, người dùng yêu cầu đặt lại mật khẩu; hệ thống gửi OTP qua Gmail SMTP nếu tài khoản phù hợp. Người dùng nhập OTP và mật khẩu mới tại `/dat-lai-mat-khau`, sau đó đăng nhập lại. OTP có hiệu lực 15 phút và dùng một lần; mật khẩu chỉ đổi khi OTP hợp lệ. Không còn liên kết mở trang đặt lại mật khẩu trong email.

Đối chiếu này dựa trên mã nguồn và ảnh chụp hai mục tài liệu. Chưa xác nhận migration OTP đã chạy trên DB dùng chung hoặc luồng gửi Gmail đã hoạt động trên bản triển khai thực tế.

Đã sửa trực tiếp bốn đoạn thuộc mục 4.2.1 và 4.2.2 trong tài liệu Google Docs `Nhom2_PetCare_SD21308_GIAIDOAN1,2` ngày 09/12/2026. Kiểm tra lại bản xuất văn bản cho thấy nội dung OTP mới có mặt, các câu mô tả liên kết cũ trong hai mục đã hết, và giao diện báo **Đã lưu vào Drive**.

## Phạm vi
- Đăng ký (`/register`) vẫn tạo tài khoản `CUSTOMER` với `is_active = true` như cũ (không đổi gì ở `dbo.Users`/các procedure đang chạy sẵn trên DB chính).
- Ngay sau khi tạo tài khoản, hệ thống gửi 1 email chứa link `/xac-thuc-email?token=...` (hiệu lực 24 giờ, dùng 1 lần).
- `AuthService.authenticate` chặn đăng nhập nếu tài khoản còn 1 token xác thực **chưa dùng và chưa hết hạn** — thông báo riêng, khác với thông báo "tài khoản bị khóa" của admin.
- Bấm vào link trong email → `/xac-thuc-email` tiêu thụ token rồi redirect về `/login` kèm thông báo thành công/thất bại (tái dùng khung alert có sẵn của `login.jsp`, không tạo JSP mới).

## Vì sao không đổi bảng `Users`/procedure đang chạy
- Ban đầu định thêm cột `email_verified_at` vào `Users`, nhưng các procedure `GetAccountById`/`FindAccountByIdentifier` đã chạy sẵn trên DB chính sẽ cần sửa + chạy lại bằng tài khoản admin — thêm 1 bước thủ công nữa ngay sau khi bạn vừa phải tự tay chạy migration trước đó.
- Thay vào đó, trạng thái "đang chờ xác thực" chỉ được suy ra từ **có tồn tại 1 token `EmailVerificationTokens` chưa dùng/chưa hết hạn cho user đó hay không** — một bảng + 2 procedure hoàn toàn mới, độc lập, không đụng tới `Users` hay bất kỳ procedure cũ nào.

## Chống khoá tài khoản vĩnh viễn khi mail lỗi (quan trọng)
- Thứ tự trong `AuthService.registerCustomer`: **gửi email trước, chỉ lưu token nếu gửi thành công**. Nếu Gmail SMTP lỗi (sai cấu hình, mất mạng...), token sẽ không được lưu → tài khoản mới **không bị chặn đăng nhập**, vì chặn đăng nhập mà người dùng chưa từng nhận được link xác thực (và chờ 24 giờ mới tự hết hạn) sẽ là 1 bug tệ hơn không có tính năng này.
- Đây là đánh đổi có chủ đích: khi mail hoạt động bình thường, việc chặn đăng nhập hoạt động đúng như yêu cầu; khi mail lỗi, tính năng tự "tắt" cho riêng tài khoản đó thay vì khoá chết người dùng.

## Database
- `database/petcare_email_verification.sql`: bảng `dbo.EmailVerificationTokens` (idempotent) + `CreateEmailVerificationToken`, `ConsumeEmailVerificationToken` + `GRANT EXECUTE` cho 2 procedure + `GRANT SELECT` trực tiếp trên bảng (vì việc kiểm tra "còn token chờ xác thực không" là 1 câu SELECT thuần, không qua procedure, nên không được hưởng ownership chaining như 2 procedure kia).
- **Cập nhật 22/11/2026:** người dùng xác nhận xác thực email đã có trên DB. Chưa kiểm tra độc lập bảng, procedure và quyền truy cập; ghi chú "chưa áp dụng" trước đây đã cũ.
- `EmailVerificationDAOImpl.hasPendingVerification`: cố ý **không bao giờ throw** — nếu bảng chưa tồn tại (chưa chạy migration) hoặc DB trục trặc, trả về `false` (không chặn đăng nhập của ai khác). Nhờ vậy việc deploy code này trước khi chạy migration không làm hỏng đăng nhập của các tài khoản đã có từ trước.

## Mail & token
- Dùng lại nguyên `MailUtil`, `AuthService.MailSender` và cặp hàm sinh/băm token (`generateSecureToken`/`sha256Hex`, đổi tên từ `generateResetToken` để dùng chung) đã viết cho tính năng quên mật khẩu — không viết lại logic trùng lặp.
- Hết hạn 24 giờ (dài hơn 15 phút của reset mật khẩu, vì người dùng không nhất thiết mở email ngay sau khi đăng ký).

## Giới hạn đã biết
- Chưa có nút "gửi lại email xác thực" nếu bị lỡ/hết hạn — nếu quá 24h mà chưa bấm link, token tự hết hạn và (do thiết kế fail-open) tài khoản đó sẽ đăng nhập được bình thường luôn, không bị kẹt vĩnh viễn.
- Chưa test gửi mail thật qua Gmail SMTP tự động; test JUnit dùng mail sender giả.

## Test
- `AuthServiceTest`: 6 test mới — gửi mail thành công thì lưu token, mail lỗi thì không lưu token, đăng nhập bị chặn khi còn token chờ, đăng nhập được khi hết/không còn token chờ, xác thực token sai bị từ chối, xác thực token đúng thành công.
- Maven: 93 test, 90 đạt, 3 tích hợp DB bỏ qua; build WAR thành công.

## Rà soát luồng token trước khi đưa lên `main` — 22/11/2026

- **Đăng ký:** `RegisterServlet` gọi `AuthService.registerCustomer`. Service tạo tài khoản `is_active=true`, sinh token, gửi link email rồi mới gọi `EmailVerificationDAO.createToken`. Ngoại lệ gửi mail hoặc lưu token bị nuốt; tài khoản vẫn được tạo và trả về thành công. Giao diện yêu cầu email, nhưng service chấp nhận email rỗng và tự sinh `<số điện thoại>@petcare.vn` nếu POST trực tiếp.
- **Mở link:** `XacThucEmailServlet` gọi `AuthService.verifyEmail`, băm token rồi gọi `ConsumeEmailVerificationToken`. Procedure chỉ chấp nhận token chưa dùng và chưa hết hạn, sau đó ghi `used_at`. Không có trạng thái xác thực bền vững trên `Users`.
- **Đăng nhập:** `AuthService.authenticate` gọi `hasPendingVerification`. Truy vấn chỉ thấy token `used_at IS NULL AND expires_at > SYSDATETIME()`; khi token chưa dùng hết hạn, kết quả là false và tài khoản đăng nhập được. DAO cũng trả false nếu truy vấn DB lỗi. Đây là thiết kế fail-open hiện có, nhưng không đáp ứng yêu cầu bắt buộc xác thực trước đăng nhập.
- **Test hiện tại:** `AuthServiceTest` dùng DAO giả với cờ `pending`; test `loginSucceedsOnceEmailVerificationIsNoLongerPending` không phân biệt token đã dùng với token hết hạn/chưa dùng. Chưa có test DAO/SQL cho trường hợp hết hạn hoặc gửi lại link.

Nếu xác thực là bắt buộc, cần lưu trạng thái chưa/đã xác thực độc lập với thời hạn link, giữ tài khoản chưa xác thực bị chặn sau 24 giờ, thêm cách gửi lại link và xử lý trường hợp gửi mail thất bại. Sau đó thêm test cho các trạng thái này, chạy lại JUnit và kiểm tra trên DB QA. Phiên rà soát này chỉ đọc code, chưa sửa logic hoặc ghi DB.
