# Tích hợp PayOS cho thanh toán Online — Design

## Ý định & Lý do

Thanh toán ONLINE hiện tại trong PetCare là **giả lập hoàn toàn**: khách tự
sinh `transaction_ref` nội bộ, tự bấm "đã chuyển khoản" và hệ thống tin
ngay, không có bước xác minh tiền thật đã về chưa. Mục tiêu của thay đổi
này là dùng PayOS (cổng thanh toán Việt Nam) để khách thực sự trả tiền
qua QR/chuyển khoản, và hệ thống chỉ đánh dấu PAID sau khi tự xác minh lại
với PayOS — phục vụ đồ án học tập của người dùng.

Môi trường triển khai: máy cá nhân, chạy Tomcat local, **không có domain
công khai**, chỉ có mạng riêng Tailscale dùng cho kết nối DB (không dùng
được để nhận webhook từ Internet).

## Goals

- Khách chọn phương thức ONLINE trên `/customer/thanh-toan` được chuyển
  sang trang thanh toán PayOS thật (QR / chuyển khoản ngân hàng).
- Sau khi khách thanh toán và PayOS đưa khách quay lại web, hệ thống
  **tự gọi lại PayOS để xác minh trạng thái thật** trước khi đánh dấu
  PAID — không tin theo dữ liệu trên URL trả về.
- Khách lỡ tắt tab / mất mạng sau khi trả tiền trên PayOS, chưa quay lại
  web: có cách thủ công để kiểm tra lại trạng thái sau đó, không cần đợi
  webhook.
- Toàn bộ luồng CASH, schema DB hiện có không đổi.

## Non-goals

- Không triển khai webhook thật (cần domain công khai, môi trường hiện
  tại không có — có thể làm thêm sau bằng ngrok nếu muốn demo, ngoài
  phạm vi thiết kế này).
- Không làm hoàn tiền (refund) qua PayOS trong lần này.
- Không thêm cron job / scheduler polling nền tự động — dùng nút kiểm
  tra lại thủ công thay thế.
- Không đổi luồng thanh toán CASH (`/staff/thu-tien`, `ConfirmCounterCash`,
  `settleAtCounter`).

## Anti-goals

Thứ sẽ khiến việc này **fail dù "chạy được"**:

- Đánh dấu PAID dựa trên dữ liệu chưa được xác minh (ví dụ tin theo
  query string của return URL mà không gọi lại PayOS) — đây chính là lỗi
  của bản giả lập cũ, không được lặp lại dưới hình thức khác.
- Lộ secret (`payos.api.key`, `payos.checksum.key`) ra log, thông báo lỗi
  trả về client, hoặc commit vào Git.
- Thêm phức tạp không cần thiết (webhook, ngrok, scheduler) cho một môi
  trường học tập không có domain.

## Constraints

- Máy chạy local, không domain công khai → không dùng được webhook.
- Dự án Java 17, Maven, Jakarta Servlet 6 thuần (không Spring) — SDK
  PayOS phải gọi được trực tiếp từ một Servlet/Service thường.
- Pattern cấu hình hiện có phải được tuân theo: `ConfigUtil.get(key,
  envVar, fallback)`, placeholder `CHANGE_ME` trong
  `src/main/resources/application.properties` (file mẫu, commit vào
  Git), giá trị thật trong `application-local.properties` ở gốc project
  (đã có, đã xác nhận git-ignored).
- Bảng `Payments` đã có cột `transaction_ref NVARCHAR(100)` — dùng cột
  này để lưu mã tham chiếu PayOS, **không thêm cột/bảng mới**.
- Dự án từng gặp lỗi Maven treo khi tải dependency mới qua mạng chậm
  (`angus-mail-2.0.3.jar.lastUpdated`) — cần lưu ý khi thêm dependency
  PayOS lần đầu, có thể cần thử lại hoặc xóa cache `.lastUpdated` nếu
  timeout.
- **3 khóa PayOS trong `application-local.properties` là tài khoản
  merchant THẬT của người dùng (tiền thật)** — không có môi trường
  sandbox riêng. Mọi lần kiểm thử luồng "khách trả tiền → hệ thống xác
  minh" đều phát sinh giao dịch tiền thật qua QR/chuyển khoản. Khi lập
  plan và test, dùng số tiền test nhỏ nhất hợp lý, test thủ công có chủ
  đích (không lặp tự động nhiều lần), và không tạo test tự động hóa gọi
  thật API tạo link PayOS trong CI/JUnit — chỉ mock/stub ở tầng unit
  test, kiểm thử thật bằng tay một số lượng lần giới hạn.

## Approaches đã cân nhắc (thống nhất trong buổi brainstorm)

1. **Webhook thật** — PayOS tự gọi vào server khi có tiền về. Cần domain
   công khai hoặc ngrok. Loại khỏi phạm vi lần này vì không có domain;
   có thể làm thêm sau nếu muốn trình bày trong báo cáo.
2. **Return URL + tự xác minh lại qua API khi khách quay về** — ĐÃ CHỌN
   (phần chính). Không cần domain, chạy tốt trên localhost.
3. **Nút "Kiểm tra lại trạng thái" thủ công cho giao dịch PENDING** — ĐÃ
   CHỌN (phần bổ trợ). Xử lý trường hợp khách trả tiền xong nhưng không
   quay lại web (tắt tab/mất mạng).

## Những phần đã quyết

- **Mã đơn hàng PayOS (`orderCode`) = `payment_id` nội bộ** (ép sang
  `Long`). Lý do: `payment_id` đã là khóa duy nhất (IDENTITY), khỏi cần
  thêm cột mapping hay bảng mới.
- **`transaction_ref`** giữ nguyên cách sinh tự động như hiện tại
  (`PC-ONL-{appointmentId}-{timestamp}`) — **không** đổi để khớp
  `orderCode`. Lý do sửa lại so với bản đầu: `dbo.RecordPayment` bắt
  buộc `transaction_ref` non-null *ngay lúc INSERT*, nhưng `payment_id`
  (dùng làm `orderCode`) chỉ có *sau khi* INSERT xong — nên không thể
  biết `orderCode` trước khi tạo dòng, và cũng không ghi đè lại
  `transaction_ref` sau đó (không có DAO method nào làm việc này). Giải
  quyết bằng cách tách 2 việc: `initiatePayment` chạy như cũ để có
  `payment_id`, **sau đó** mới gọi PayOS tạo link với
  `orderCode = payment_id` — không cần ghi orderCode vào cột nào cả, vì
  `payment_id` đã là khóa duy nhất sẵn có để tra cứu lại. Không đổi
  `RecordPayment`/`SetPaymentStatus`.
- **Cấu hình**: 3 khóa `payos.client.id` / `payos.api.key` /
  `payos.checksum.key` đã có trong `application-local.properties` (đã
  xác minh đúng định dạng: 2 UUID + 1 chuỗi hex 64 ký tự). Cần bổ sung
  placeholder `CHANGE_ME` tương ứng vào `application.properties` (file
  mẫu, commit) theo đúng pattern 3 nhóm cấu hình đã có (`db.*`,
  `mail.smtp.*`, `cloudinary.*`).
- **Dependency**: `vn.payos:payos-java:2.0.1` (Maven Central) — thêm vào
  `pom.xml`.
- **`confirmOnlinePayment()` (trong `PaymentService`) không còn tin
  khách tự bấm** — logic mới phải gọi PayOS lấy trạng thái thật
  (`status == "PAID"`) trước khi gọi `paymentDAO.setStatus(..., PAID)`.
  Nếu PayOS báo chưa thanh toán, không đổi trạng thái và báo lỗi/giữ
  PENDING cho khách thử lại.
- **`cancelPendingPayment()`** giữ nguyên, áp dụng khi khách hủy trên
  trang PayOS (PayOS redirect về kèm `cancel=true`) hoặc khách tự hủy
  như hiện tại trên `thanhToan.jsp`.
- **UI**: thêm nút "Kiểm tra lại trạng thái" trên mỗi dòng
  `pendingPayments` có `method == 'ONLINE'` trong `thanhToan.jsp`, gọi
  lại đúng logic xác minh ở trên.
- **Xóa bỏ hoàn toàn cơ chế giả lập hiện có**: checkbox "Xác nhận hoàn
  tất thanh toán Online ngay trong 1 bước" (`instantConfirm`) trên
  `thanhToan.jsp` và nhánh `instantOnline` tương ứng trong
  `ThanhToanServlet.handleInitiatePayment` — đây chính là cơ chế giả
  lập mà thiết kế này thay thế, không được giữ lại song song. Nhánh
  ONLINE của `handleInitiatePayment` sau khi `initiatePayment` thành
  công phải gọi PayOS tạo link rồi `response.sendRedirect(checkoutUrl)`
  (ra ngoài site) — thay cho `sendRedirect` nội bộ về lại
  `/customer/thanh-toan` như hiện tại.
- **`settleAtCounter()` (ONLINE tại quầy, nhân viên tự nhập mã tham
  chiếu) giữ nguyên, không xác minh qua PayOS** — nằm ngoài phạm vi
  thiết kế này. Lý do: nhân viên đứng trực tiếp trước khách là ranh
  giới tin cậy khác, giống cách CASH tại quầy đã được chấp nhận.
- **`cancel=true` trên Return URL được tin trực tiếp**, không cần gọi
  lại PayOS xác minh trước khi hủy — khác với trường hợp PAID (bắt buộc
  xác minh vì liên quan tiền thật), vì rủi ro của việc tin nhầm `cancel`
  chỉ là 1 giao dịch PENDING bị hủy sai, khách tạo lại được, không mất
  tiền.
- Giữ nguyên 100% luồng CASH (`PaymentDAOImpl.confirmCounterCash`,
  `dbo.ConfirmCounterCash`, trang `/staff/thu-tien`).

## Những gì để lại cho người triển khai tự quyết

- Tên class/package cho lớp bọc PayOS SDK (ví dụ
  `com.petcare.utils.PayOSClient` hay đặt trong `com.petcare.services`)
  — theo convention hiện có của project (so sánh với `CloudinaryUtil`,
  `MailUtil`).
- Route cụ thể xử lý Return URL: thêm action mới vào `ThanhToanServlet`
  sẵn có (ví dụ `action=payosReturn`), hay tách servlet riêng — miễn nằm
  trong `/customer/*` để được `AuthFilter` bảo vệ sẵn, không cần sửa
  filter.
- Tên method chính xác của SDK `payos-java:2.0.1` dùng để lấy trạng thái
  theo `orderCode` (tài liệu tra được mới xác nhận có `create()` và
  `webhooks().verify()`, chưa xác nhận tên method tương ứng
  `GET /v2/payment-requests/{id}`) — cần tra javadoc/mã nguồn thực tế
  của bản SDK khi code; nếu SDK không có, gọi trực tiếp REST API bằng
  `HttpClient` theo đúng pattern `CloudinaryUtil` đã làm với Cloudinary.
- Thông báo lỗi tiếng Việt cụ thể khi gọi PayOS thất bại (timeout, sai
  cấu hình, mạng lỗi...) — theo pattern `FRIENDLY_ERRORS` đã có trong
  `PaymentService`.
- Ghi log (SLF4J/Logback đã có sẵn trong project) khi gọi PayOS thất
  bại để debug — không log giá trị secret.
- Cập nhật `PROJECT_STRUCTURE.md` và `dalam.md` sau khi hoàn thành (yêu
  cầu bắt buộc của project theo `CLAUDE.md`).
