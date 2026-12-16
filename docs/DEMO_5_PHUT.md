# Demo PetCare trong 5 phút

## Chuẩn bị trước khi bấm giờ

- Chạy SmartTomcat từ IntelliJ, kiểm tra trang chủ và kết nối dữ liệu.
- Mở ba phiên đăng nhập riêng bằng ba hồ sơ trình duyệt. Xếp cửa sổ theo thứ tự Khách hàng → Quản trị viên → Nhân viên (staff.demo). Tập chuyển cửa sổ bằng Alt+Tab.
- Dùng khách demo đã có thú cưng. Bên dưới gọi bé là Bông, khi nói hãy dùng tên thật trên màn hình. Kiểm tra trước một giờ trống trong ca Grooming của staff.demo và một giờ dự phòng. Dữ liệu mẫu hiện thiếu kỹ năng cho combo.
- Chuẩn bị một lịch đã xác nhận giao cho staff.demo và một lịch đã hoàn thành chưa đánh giá của cùng khách. Ghi sẵn hai mã để dự phòng.

## 0:00–0:25 | Mở đầu ở trang chủ

**Làm** — Chỉ vào danh sách dịch vụ rồi mở Đặt lịch.

**Nói** — “Em chào thầy cô. Hôm nay em xin demo PetCare, ứng dụng quản lý dịch vụ chăm sóc thú cưng. Giả sử em muốn đưa bé Bông đi tắm và cắt tỉa. Em sẽ đặt lịch với tư cách khách hàng, sau đó chuyển sang phía cửa hàng để xem ai tiếp nhận và xử lý lịch này.”

## 0:25–1:35 | Khách đặt lịch

**Làm** — Chọn Bông, dịch vụ lẻ Grooming, ngày và giờ đã kiểm tra, chọn staff.demo nếu có lựa chọn. Đọc lại thông tin, gửi một lần. Mở Lịch hẹn, chỉ trạng thái và ghi mã lịch.

**Nói** — “Bông đã có hồ sơ nên em chọn bé trực tiếp. Em chọn Grooming và xem ca làm việc để tìm giờ phù hợp. Trước khi gửi, em kiểm tra lại dịch vụ, thời gian và chi phí.”

**Khi thấy lịch** — “Đây là lịch số …, hiện đang chờ xác nhận. Em sẽ dùng mã này để đối chiếu khi chuyển sang phía cửa hàng.”

## 1:35–2:15 | Quản trị viên xác nhận

**Làm** — Chuyển sang quản trị viên, tải lại danh sách lịch hẹn, tìm đúng mã, đối chiếu giờ và nhân viên rồi xác nhận.

**Nói** — “Ở phía quản trị, em kiểm tra mã lịch vừa tạo, giờ hẹn và nhân viên phụ trách. Sau khi kiểm tra, em xác nhận lịch. Bây giờ em chuyển sang tài khoản của người trực tiếp chăm sóc Bông.”

## 2:15–3:25 | Nhân viên xử lý

**Làm** — Tải lại lịch của nhân viên, chọn đúng ngày và mã. Lần lượt check-in → bắt đầu → hoàn thành. Dừng một nhịp sau mỗi lần để chỉ trạng thái mới.

**Nói** — “Giả sử đã đến giờ hẹn và khách đưa Bông tới. Em check-in để ghi nhận cửa hàng đã tiếp nhận bé. Khi bắt đầu chăm sóc, em cập nhật lịch sang đang thực hiện. Em xin tua nhanh đến lúc làm xong và chọn hoàn thành. Bây giờ mình cùng kiểm tra xem phía khách hàng thấy gì.”

## 3:25–4:00 | Khách xem chi tiết hóa đơn

**Làm** — Quay lại Lịch hẹn của khách, tải lại và tìm đúng mã vừa hoàn thành. Hóa đơn nằm ngay trong thẻ lịch. Chỉ vào dòng Grooming, cột **Đơn giá lúc đặt**, rồi kéo xuống ba dòng tiền bên dưới.

**Nói** — “Đây là lịch của Bông vừa được nhân viên hoàn thành. Khách có thể đối chiếu dịch vụ, người thực hiện, thời gian và đơn giá lúc đặt. Tổng hóa đơn là … đồng. Vì em chưa thanh toán và chưa tạo giao dịch nào nên số tiền còn phải thanh toán vẫn là … đồng.”

**Nếu dùng lịch dự phòng có giao dịch** — Thay câu cuối bằng “Dòng Đã thanh toán / Đang chờ cho biết khoản nào đã được ghi nhận hoặc đang chờ xử lý. Em kiểm tra dòng Còn phải thanh toán để biết số tiền có thể trả thêm.” Đọc số thực tế. Khoản đang chờ chưa được xác nhận thu tiền.

## 4:00–4:20 | Khách đánh giá

**Làm** — Trở lại đầu thẻ lịch, bấm **Viết đánh giá**, chọn 5 sao, nhập “Bông được cắt tỉa gọn gàng, đúng hẹn.” Gửi và chỉ nhận xét trong lịch sử.

**Nói** — “Sau khi kiểm tra hóa đơn, em đánh giá dịch vụ cho lịch đã hoàn thành. Đây là nhận xét vừa được lưu.”

## 4:20–4:45 | Kết luận

**Nói** — “Qua một mã lịch, thầy cô có thể thấy cách ba vai trò phối hợp từ lúc đặt hẹn đến khi nhận phản hồi. Về kỹ thuật, PetCare dùng JSP để hiển thị, Servlet xử lý yêu cầu và DAO để truy cập SQL Server. Em xin kết thúc phần demo và cảm ơn thầy cô.”

## 4:45–5:00 | Dự phòng

Nếu đã đúng tiến độ, dừng ở màn hình đánh giá. Nếu bị chậm, bỏ phần giải thích kỹ thuật và giữ câu kết.

- Nếu giờ đã kín, đổi sang giờ dự phòng. Nếu vẫn vướng, nói “Em chuyển sang một lịch đã xác nhận chuẩn bị trước để minh họa bước tiếp nhận” và chỉ rõ mã mới.
- Nếu đến phút 3:25 vẫn chưa hoàn thành, nói “Em dùng một lịch đã hoàn thành trước đó để minh họa hóa đơn và đánh giá.” Chọn mã dự phòng tương ứng.

