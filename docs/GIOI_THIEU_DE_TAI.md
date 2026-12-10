# GIỚI THIỆU ĐỀ TÀI — PETCARE

## Nội dung ngắn gọn dùng trực tiếp cho Slide Thuyết trình (chuẩn bố cục FPT PolySchool)

### Tiêu đề Slide
**GIỚI THIỆU ĐỀ TÀI**

### Khung văn bản bên trái (Đoạn chính ~75 chữ)
> Đề tài xuất phát từ trải nghiệm thực tế của nhóm khi đưa thú cưng đi spa, chăm sóc và gửi lưu trú tại các cửa hàng. Nhóm nhận thấy nhiều hạn chế trong cách tiếp nhận truyền thống qua tin nhắn, sổ sách như dễ trùng khung giờ phục vụ, quá tải phòng lưu trú dịp cao điểm và thiếu lưu trữ lịch sử sức khỏe của từng bé. Từ những vấn đề đó, nhóm xây dựng hệ thống **PetCare** với mục tiêu tối ưu quy trình đặt lịch – vận hành, nâng cao trải nghiệm khách hàng và chuẩn hóa dịch vụ chăm sóc thú cưng hiện đại.

### Các hộp điểm nhấn bo góc bên phải (mỗi hộp ~18–22 chữ, vừa khít 3 dòng trên slide)
- **Hộp 1 (Vận hành & Doanh thu):**
  > Quản lý thủ công dễ trùng ca nhân viên, thất thoát doanh thu và khó kiểm soát công suất phòng lưu trú.
- **Hộp 2 (Trải nghiệm Khách hàng):**
  > Tốn thời gian nhắn tin hỏi lịch trống, khó chọn gói combo phù hợp và khó theo dõi lịch hẹn của thú cưng.
- **Hộp 3 (Nhân viên & Cửa hàng):**
  > Thiếu công cụ tự động kiểm tra ca trực, lưu ghi chú sức khỏe thú cưng và đối soát thanh toán tại quầy.

#### Gợi ý thêm hộp thay thế (nếu muốn đổi ý)
- **Hộp thay thế A (Lưu trú & Giờ cao điểm):**
  > Khó nắm bắt phòng lưu trú trống theo ngày, dễ quá tải dịp lễ và thiếu thông báo xác nhận kịp thời.
- **Hộp thay thế B (Chăm sóc & Đánh giá):**
  > Chưa có kênh ghi nhận đánh giá thực tế sau dịch vụ và thiếu báo cáo thống kê để tối ưu lịch trống.

### Gợi ý hình/icon góc phải dưới Slide
- Icon bàn chân thú cưng kết hợp lịch hẹn / đồng hồ hoặc biểu tượng chăm sóc thú cưng & quản lý doanh thu.

---

## Nội dung Slide Giải pháp đề xuất (khớp 1-1 với 3 vấn đề trên)

### Tiêu đề Slide
**GIẢI PHÁP ĐỀ XUẤT** *(hoặc **GIẢI PHÁP PETCARE**)*

### Khung văn bản bên trái (Đoạn chính ~70 chữ)
> Nhằm khắc phục triệt để các bất cập trên, nhóm xây dựng hệ thống web **PetCare** giúp số hóa khép kín quy trình đặt lịch, chăm sóc và lưu trú thú cưng. Hệ thống phân tách rõ 3 cổng nghiệp vụ (**Khách hàng – Nhân viên – Quản trị viên**), tự động kiểm tra lịch trống, ca trực nhân viên và công nợ theo thời gian thực, giúp nâng cao trải nghiệm khách hàng và tối ưu hiệu suất vận hành.

### Bộ 3 hộp giải pháp bo góc bên phải (mỗi hộp ~18–22 chữ, vừa khít 3 dòng)
- **Giải pháp 1 (Đặt lịch thông minh 4 chế độ):**
  > Hỗ trợ đặt lịch 24/7 theo dịch vụ lẻ, đa dịch vụ, gói combo và phòng lưu trú, tự động kiểm tra ca trực tránh trùng giờ.
- **Giải pháp 2 (Hồ sơ thú cưng & Vận hành tại quầy):**
  > Lưu trữ tập trung hồ sơ sức khỏe thú cưng, cập nhật tiến độ phục vụ trực tiếp và hỗ trợ đặt lịch, thu tiền nhanh tại quầy.
- **Giải pháp 3 (Minh bạch thanh toán & Báo cáo):**
  > Đối soát chặt thanh toán Online/tiền mặt, gửi thông báo tức thời qua WebSocket và thống kê doanh thu, xuất báo cáo CSV.

#### Gợi ý thêm hộp giải pháp (nếu slide có 4 hộp hoặc muốn đổi ý)
- **Gợi ý A (Bảo mật & Xác thực):**
  > Xác thực email khi đăng ký, khôi phục mật khẩu qua Gmail, mã hóa BCrypt và phân quyền kiểm soát chặt theo từng vai trò.
- **Gợi ý B (Đánh giá & Trải nghiệm người dùng):**
  > Ghi nhận đánh giá 1–5 sao sau dịch vụ, cá nhân hóa ảnh hồ sơ qua Cloudinary và thiết kế giao diện riêng cho từng vai trò.

---

## Nội dung các Slide "CHỨC NĂNG CÁC ROLE" (mỗi Role 1 slide, 5–7 gạch đầu dòng ngắn gọn)

### Slide Role 1 — Nhãn: `Quản trị viên` (`ADMIN`)
- Quản lý tài khoản & phân quyền
- Quản lý dịch vụ & gói Combo
- Quản lý phòng lưu trú
- Quản lý ca làm việc nhân viên
- Quản lý hồ sơ thú cưng
- Điều phối toàn bộ lịch hẹn
- Thống kê doanh thu & xuất báo cáo CSV

### Slide Role 2 — Nhãn: `Nhân viên` (`STAFF`)
- Xem lịch làm việc & ca trực cá nhân
- Xem lịch hẹn được phân công
- Cập nhật tiến độ (Check-in → Hoàn thành)
- Đặt lịch nhanh cho khách tại quầy
- Xác nhận thu tiền mặt tại quầy
- Quản lý hồ sơ cá nhân & đổi mật khẩu

### Slide Role 3 — Nhãn: `Khách hàng` (`CUSTOMER`)
- Quản lý hồ sơ cá nhân & ảnh đại diện
- Quản lý danh sách & sức khỏe thú cưng
- Đặt lịch 4 chế độ (Lẻ, Nhiều DV, Combo, Lưu trú)
- Theo dõi & hủy lịch hẹn trực tuyến
- Thanh toán hóa đơn Online / tiền mặt
- Gửi đánh giá 1–5 sao sau dịch vụ
- Nhận thông báo tức thời (WebSocket)

### Slide Role 4 (Tùy chọn) — Nhãn: `Khách vãng lai` (`Guest`)
- Xem trang chủ & hệ thống chi nhánh
- Xem danh mục & bảng giá dịch vụ
- Xem đánh giá thực tế từ khách hàng
- Đăng ký tài khoản & xác thực Email
- Đăng nhập & quên mật khẩu qua Gmail

---

## Nội dung Slide "MÔ HÌNH TRIỂN KHAI" (Deployment Architecture)

### Sơ đồ triển khai hệ thống PetCare
```mermaid
flowchart LR
    subgraph Client["1. Tầng Client (Người dùng)"]
        Browser["Trình duyệt Web (Desktop / Mobile)\nKhách hàng • Nhân viên • Quản trị"]
    end

    subgraph AppServer["2. Tầng Ứng dụng (Application Server)"]
        Tomcat["Apache Tomcat 10.1 (Port 8080)\nGói triển khai: petcare.war (Java 17 / Jakarta EE 10)\n• Filters (AuthFilter, CSRF)\n• Servlets + JSP/JSTL + WebSocket\n• Services + DAOs (JDBC)\n• Cấu hình ngoài: application-local.properties"]
    end

    subgraph DBServer["3. Tầng Cơ sở dữ liệu (Database Server)"]
        SQL["Microsoft SQL Server (Port 1433)\nDatabase: PetCare (17+ bảng, Triggers, Stored Procedures)\nKết nối qua Tailscale VPN + mã hóa TLS"]
    end

    subgraph External["4. Dịch vụ Đám mây (External Services)"]
        Gmail["Gmail SMTP (Port 587 / STARTTLS)\nXác thực Email & Quên mật khẩu"]
        Cloud["Cloudinary API (HTTPS)\nLưu trữ & CDN ảnh Avatar / Banner"]
    end

    Browser -- "HTTP / WebSocket (Realtime)" --> Tomcat
    Tomcat -- "JDBC (mssql-jdbc / TLS)\nqua Tailscale VPN" --> SQL
    Tomcat -- "SMTP / STARTTLS" --> Gmail
    Tomcat -- "REST API (HTTPS / SHA-1)" --> Cloud
```

### Nội dung ngắn gọn cho Slide thuyết trình (4 khối)
- **Tầng Client:** Trình duyệt Web (Desktop/Mobile) giao tiếp với hệ thống qua **HTTP** và **WebSocket** nhận thông báo tức thời.
- **Tầng Application Server:** Đóng gói **Maven (`petcare.war`)** chạy trên **Apache Tomcat 10.1** (Java 17, Jakarta Servlet/JSP/JSTL), tách riêng cấu hình nhạy cảm ở `application-local.properties`.
- **Tầng Database Server:** **Microsoft SQL Server** lưu trữ tập trung database `PetCare` (Tables, Triggers, Stored Procedures), kết nối bảo mật qua **Tailscale VPN + JDBC TLS**.
- **Dịch vụ Cloud tích hợp:** **Gmail SMTP** (gửi email xác thực & đặt lại mật khẩu) và **Cloudinary** (lưu trữ, tối ưu ảnh hồ sơ qua CDN).

---

## Nội dung Slide "TRIỂN KHAI THEO MÔ HÌNH MVC"

### Sơ đồ luồng MVC trong dự án PetCare
```mermaid
flowchart TB
    User["Người dùng (Trình duyệt Web)"] -- "1. HTTP Request (GET / POST)" --> Filter["Security Filters\n(AuthFilter, StaffCsrfFilter)"]
    Filter -- "2. Hợp lệ quyền & CSRF" --> Controller["CONTROLLER (com.petcare.controllers)\nJakarta Servlets: LoginServlet, DatLichServlet,\nThanhToanServlet, AdminCatalogServlet..."]
    Controller -- "3. Gọi xử lý nghiệp vụ" --> Model["MODEL (services • daos • models)\n• Services: AuthService, BookingService, PaymentService...\n• DAOs: AccountDAO, AppointmentDAO, PaymentDAO...\n• Models: Users, Pets, Appointments, Payments..."]
    Model <--> DB[("Microsoft SQL Server\nDatabase PetCare\n(Tables, Triggers, SPs)")]
    Model -- "4. Trả dữ liệu / Kết quả" --> Controller
    Controller -- "5. Forward dữ liệu (Request Attributes)" --> View["VIEW (src/main/webapp)\nJSP + JSTL 3.0 + CSS/JS\n(index.jsp, profile.jsp, customer/*, staff/*, admin/*)"]
    View -- "6. Render HTML Response" --> User
```

### Bản ngắn gọn dán thẳng lên Slide "MÔ HÌNH MVC" (đúng 3 gạch đầu dòng như mẫu Canva)
- **Tầng View:** Giao diện JSP/JSTL & CSS/JS tương tác trực tiếp, phân tách theo vai trò (Khách hàng, Nhân viên, Quản trị).
- **Tầng Controller:** Cầu nối an toàn (AuthFilter & CSRF), Bộ điều hướng Servlet chuyên biệt, Xử lý Request Đặt lịch, Thanh toán, Hồ sơ & Thông báo WebSocket.
- **Tầng Model:** Lõi nghiệp vụ (Services), Giao tiếp SQL Server qua DAO & Stored Procedures, Đảm bảo an toàn và toàn vẹn dữ liệu.

### Giải thích 3 thành phần MVC ngắn gọn cho Slide
- **Model (`models` + `services` + `daos`):** Đại diện dữ liệu (`Users`, `Pets`, `Appointments`, `Payments`...), xử lý logic nghiệp vụ (`BookingService`, `PaymentService`, `AuthService`...) và giao tiếp SQL Server qua JDBC / Stored Procedures.
- **View (`src/main/webapp/*.jsp`):** Giao diện hiển thị bằng **JSP + JSTL 3.0 + CSS/JS**, tách riêng theo từng vai trò (`customer/*`, `WEB-INF/views/staff/*`, `WEB-INF/views/admin/*`), chỉ hiển thị dữ liệu và nhận thao tác người dùng.
- **Controller (`controllers` + `filter`):** Các **Jakarta Servlet** (`DatLichServlet`, `ThanhToanServlet`, `LichHenNhanVienServlet`, `AdminOperationsServlet`...) tiếp nhận Request (sau khi qua `AuthFilter` / CSRF), gọi Model xử lý và chuyển tiếp (`forward`/`redirect`) sang View tương ứng.

### Ưu điểm khi áp dụng MVC trong PetCare
- **Tách biệt rõ trách nhiệm:** Giao diện (JSP), điều phối (Servlet) và nghiệp vụ/CSDL (Service–DAO) độc lập, dễ phân công nhiều thành viên code song song.
- **Dễ bảo trì & kiểm thử:** Tầng Service/Controller tách khỏi tầng hiển thị giúp viết hơn **100 kịch bản Unit Test (JUnit 5)** độc lập với giao diện.
- **Bảo mật tập trung:** Mọi request vào khu vực bảo vệ đều đi qua `AuthFilter` và bộ lọc CSRF trước khi chạm tới nghiệp vụ.

---

## Nội dung Slide "CÔNG NGHỆ ÁP DỤNG" (ngắn gọn cho Canva / PowerPoint)

- **Backend & Server:** Java 17, Jakarta EE 10 (Servlet 6.0, JSP/JSTL 3.0, WebSocket 2.1), Apache Maven, Apache Tomcat 10.1.
- **Frontend:** HTML5, CSS3, JavaScript (ES6+), Canvas API (cắt/chỉnh sửa ảnh trực tiếp).
- **Cơ sở dữ liệu:** Microsoft SQL Server (Stored Procedures, Triggers), kết nối `mssql-jdbc` mã hóa TLS qua Tailscale VPN.
- **Bảo mật & Tích hợp Cloud:** BCrypt (mã hóa mật khẩu), AuthFilter & CSRF, Gmail SMTP (Jakarta Mail), Cloudinary CDN (lưu trữ ảnh), SLF4J + Logback.
- **Kiểm thử & Công cụ:** JUnit 5, Git/GitHub, IntelliJ IDEA.

---

## Tài liệu chi tiết (dùng cho Báo cáo Word)

## 1. Thông tin chung

- **Tên đề tài (Tiếng Việt):** Hệ thống Quản lý và Đặt lịch Chăm sóc, Lưu trú Thú cưng Thông minh — PetCare
- **Tên đề tài (Tiếng Anh):** *PetCare Smart Appointment & Boarding Management System*
- **Học phần:** Phát triển ứng dụng Web với Java (`JAV102`)
- **Loại hình ứng dụng:** Ứng dụng Web quản lý dịch vụ & thương mại điện tử chuyên ngành (Java Web MVC)
- **Đối tượng phục vụ:** Trung tâm Spa, Grooming, Thú y cơ bản và Khách sạn lưu trú thú cưng

---

## 2. Lý do chọn đề tài (Bối cảnh & Tính cấp thiết)

Trong những năm gần đây, nhu cầu nuôi thú cưng và sử dụng các dịch vụ chăm sóc chuyên nghiệp (tắm sấy, cắt tỉa lông thẩm mỹ, tiêm phòng, khám định kỳ và gửi lưu trú dài ngày) tại các đô thị phát triển rất nhanh. Tuy nhiên, phần lớn các cơ sở Pet Spa vừa và nhỏ vẫn đang tiếp nhận lịch hẹn thủ công qua điện thoại, mạng xã hội hoặc sổ ghi chép, dẫn đến nhiều bất cập trong vận hành:

1. **Xung đột lịch hẹn và quá tải nhân sự:** Khó kiểm soát chính xác khung giờ trống, kỹ năng chuyên môn và ca trực của từng nhân viên, dễ xảy ra tình trạng trùng giờ phục vụ hoặc nhận lịch ngoài giờ mở cửa.
2. **Khó quản lý công suất phòng lưu trú:** Không nắm bắt tức thời tình trạng phòng trống/bảo trì theo khoảng ngày nhận – trả phòng (*check-in / check-out*), gây nhầm lẫn khi khách đặt phòng vào dịp cao điểm.
3. **Phân mảnh hồ sơ thú cưng & lịch sử chăm sóc:** Thông tin cân nặng, giống loài, tuổi và đặc biệt là ghi chú sức khỏe/dị ứng của thú cưng không được lưu trữ tập trung để nhân viên tra cứu trước khi thực hiện dịch vụ.
4. **Thiếu minh bạch trong theo dõi thanh toán & công nợ:** Các khoản đặt cọc, thu tiền mặt tại quầy, thanh toán trực tuyến và hoàn tiền dễ sai sót nếu không đối soát gắn liền với từng mã lịch hẹn.

Xuất phát từ thực tế đó, nhóm lựa chọn xây dựng đề tài **"Hệ thống Quản lý & Đặt lịch Chăm sóc, Lưu trú Thú cưng Thông minh — PetCare"** nhằm số hóa khép kín quy trình từ khâu khách hàng tự đặt lịch trực tuyến, lễ tân tiếp nhận khách tại quầy, nhân viên thực hiện dịch vụ đến quản trị viên điều phối và thống kê doanh thu.

---

## 3. Mục tiêu của đề tài

### 3.1. Mục tiêu nghiệp vụ
- Cung cấp kênh đặt lịch trực tuyến 24/7 trực quan cho khách hàng với **4 hình thức linh hoạt**: đặt dịch vụ lẻ, đặt nhiều dịch vụ kết hợp, đặt gói Combo ưu đãi và đặt phòng lưu trú theo đêm.
- Tự động hóa việc kiểm tra ràng buộc nghiệp vụ: giờ mở cửa của cửa hàng, ca làm việc và kỹ năng của nhân viên, tránh trùng khung giờ của cả nhân viên lẫn thú cưng, và kiểm tra phòng lưu trú trống theo ngày.
- Hỗ trợ song song **luồng khách tự phục vụ trên Web** và **luồng khách vãng lai tại quầy (Walk-in POS)** cho nhân viên lễ tân tạo lịch, xác nhận và thu tiền nhanh.
- Quản lý xuyên suốt vòng đời lịch hẹn (`PENDING` → `CONFIRMED` → `CHECKED_IN` → `IN_PROGRESS` → `COMPLETED` / `CANCELLED` / `NO_SHOW`), công nợ thanh toán và đánh giá chất lượng dịch vụ sau khi hoàn thành.

### 3.2. Mục tiêu kỹ thuật
- Xây dựng ứng dụng chuẩn kiến trúc phân tầng **MVC + Service + DAO** trên nền tảng **Jakarta EE 10 (Servlet 6.0, JSP 3.1, JSTL 3.0)** chạy trên **Apache Tomcat 10.1**.
- Đảm bảo tính toàn vẹn dữ liệu mức cao trên **Microsoft SQL Server** thông qua hệ thống **Stored Procedures, Table-Valued Parameters (TVP), Transactions và Triggers** kết hợp phân quyền cơ sở dữ liệu theo vai trò.
- Tích hợp các tính năng hiện đại của ứng dụng web thực tế: thông báo thời gian thực qua **Jakarta WebSocket**, xác thực email & khôi phục mật khẩu qua **Gmail SMTP**, cắt & lưu trữ ảnh đại diện/ảnh bìa trên đám mây **Cloudinary**, bảo mật mật khẩu **BCrypt** và chống tấn công **CSRF / XSS**.

---

## 4. Đối tượng sử dụng & Phạm vi chức năng

Hệ thống phân quyền chặt chẽ theo **4 nhóm tác nhân (Actors)** với giao diện và không gian làm việc riêng biệt:

| Tác nhân | Khu vực truy cập | Chức năng chính trong hệ thống |
| :--- | :--- | :--- |
| **1. Khách vãng lai (`Guest`)** | `/home`, `/services.jsp`, `/login`, `/register`, `/quen-mat-khau` | - Xem trang chủ, bảng giá dịch vụ, hệ thống chi nhánh và đánh giá thực tế từ khách hàng.<br>- Đăng ký tài khoản mới kèm **xác thực Email HTML** (hiệu lực 24 giờ).<br>- Đăng nhập bằng SĐT/Email, khôi phục mật khẩu qua liên kết Email bảo mật (token SHA-256 dùng 1 lần, hiệu lực 15 phút). |
| **2. Khách hàng (`CUSTOMER`)** | `/profile`, `/customer/*` | - **Hồ sơ cá nhân:** Cập nhật thông tin, đổi mật khẩu (có đo độ mạnh trực tiếp), cắt & tải ảnh Avatar/Banner lên Cloudinary, xem thống kê tổng quan.<br>- **Quản lý thú cưng:** Thêm, xem, sửa, xóa hồ sơ thú cưng (tên, loài, giống, cân nặng, ngày sinh, ghi chú y tế); chặn xóa thú cưng đã phát sinh lịch hẹn.<br>- **Đặt lịch 4 chế độ:** Dịch vụ lẻ, Đa dịch vụ, Gói Combo (tự động xếp giờ nối tiếp & đóng băng giá gói), Phòng lưu trú; xem trực tiếp giờ mở cửa & ca trực nhân viên.<br>- **Quản lý lịch hẹn & Thanh toán:** Lọc lịch hẹn, xem chi tiết hóa đơn, hủy lịch có lý do; thanh toán `ONLINE` hoặc đăng ký trả `CASH` tại quầy, xem lịch sử giao dịch/hoàn tiền.<br>- **Đánh giá & Thông báo:** Gửi đánh giá 1–5 sao cho lịch `COMPLETED`; nhận toast thông báo realtime qua WebSocket và tra cứu lịch sử thông báo. |
| **3. Nhân viên (`STAFF`)** | `/staff/*` | - **Lịch làm việc cá nhân:** Theo dõi các ca trực (`Shifts`) được phân công trong 14 ngày tới.<br>- **Quản lý lịch hẹn được giao:** Xem danh sách khách & thú cưng phụ trách, cập nhật trạng thái từng bước (`Check-in` → `Bắt đầu thực hiện` → `Hoàn thành`).<br>- **Đặt lịch tại quầy (Walk-in):** Tìm hoặc tạo nhanh hồ sơ khách theo SĐT, thêm thú cưng, tạo lịch hẹn xác nhận ngay và thu tiền tại chỗ.<br>- **Thu tiền mặt:** Tra cứu khoản tiền mặt chờ thu (`PENDING`) theo mã lịch và xác nhận thu tiền tại quầy. |
| **4. Quản trị viên (`ADMIN`)** | `/admin/*` | - **Quản lý tài khoản:** Tạo mới, phân quyền (`CUSTOMER`/`STAFF`), khóa/mở khóa, đặt lại mật khẩu và cơ chế tự động bảo vệ tài khoản `ADMIN` + thu hồi phiên đăng nhập tức thời qua `AuthFilter`.<br>- **Quản trị danh mục (CRUD):** Quản lý Dịch vụ, Gói Combo (kèm dịch vụ thành phần), Phòng lưu trú, Ca làm việc nhân viên và Hồ sơ thú cưng.<br>- **Vận hành & Báo cáo:** Giám sát/điều phối toàn bộ lịch hẹn, lọc theo khoảng ngày/trạng thái, thống kê doanh thu thực thu và xuất báo cáo định dạng **HTML / CSV**. |

---

## 5. Kiến trúc hệ thống & Công nghệ sử dụng

### 5.1. Kiến trúc phân tầng
Ứng dụng tuân thủ mô hình phân tầng rõ ràng nhằm tách biệt giao diện, nghiệp vụ và truy xuất dữ liệu:

```mermaid
flowchart LR
    Client["Trình duyệt (HTML/CSS/JS + WebSocket)"] --> Filter["Security Filters (AuthFilter, CSRF)"]
    Filter --> Controller["Controllers (Jakarta Servlets)"]
    Controller --> View["Views (JSP + JSTL 3.0)"]
    Controller --> Service["Services (Business Logic & Validation)"]
    Service --> DAO["DAOs (JDBC & Stored Procedures)"]
    Service --> External["Dịch vụ ngoài (Gmail SMTP, Cloudinary)"]
    DAO --> DB[("SQL Server (Tables, Triggers, SPs)")]
```

### 5.2. Công nghệ & Thư viện tiêu biểu
- **Ngôn ngữ & Nền tảng:** Java 17+, Jakarta EE 10 (`jakarta.servlet` 6.0, `jakarta.servlet.jsp` 3.1, `jakarta.servlet.jsp.jstl` 3.0, `jakarta.websocket` 2.1).
- **Máy chủ ứng dụng & Quản lý gói:** Apache Tomcat 10.1, Apache Maven (đóng gói chuẩn `.war`).
- **Cơ sở dữ liệu:** Microsoft SQL Server (kết nối qua `mssql-jdbc`, mã hóa TLS/Truststore, gồm 17 bảng dữ liệu như `Users`, `Pets`, `Services`, `Combos`, `ComboServices`, `StaffSkills`, `Shifts`, `BusinessHours`, `Rooms`, `Appointments`, `AppointmentServices`, `BoardingDetails`, `Payments`, `Reviews`, `Notifications`, `PasswordResetTokens`, `EmailVerificationTokens`, `UserMedia`).
- **Bảo mật & Tích hợp:** Mã hóa mật khẩu `BCrypt` (cost 12), xác thực phiên liên tục từ CSDL (`AuthFilter`), chống tấn công CSRF/XSS (`fn:escapeXml`), gửi mail qua `Jakarta Mail` / `Angus Mail` (Gmail SMTP), xử lý và lưu trữ ảnh qua `Cloudinary REST API` thuần `HttpClient`.
- **Kiểm thử chất lượng:** Bộ hơn **100 kịch bản Unit & Integration Test** với `JUnit 5` kết hợp kịch bản kiểm thử tự động HTTP (`PowerShell Smoke Test`).

---

## 6. Điểm nổi bật của đề tài

1. **Ràng buộc toàn vẹn nghiệp vụ kép (Application + Database):** Ngăn chặn triệt để đặt lịch quá khứ, đặt ngoài giờ mở cửa, đặt ngoài ca trực nhân viên, trùng lịch nhân viên/thú cưng hoặc thanh toán vượt tổng hóa đơn ngay từ tầng Stored Procedure & Trigger trong SQL Server.
2. **Đặt lịch gói Combo thông minh:** Tự động tính toán và xếp nối tiếp khung giờ các dịch vụ thành phần dựa trên thời lượng (`duration_minutes`), đồng thời đóng băng mức giá tại thời điểm đặt (`price_at_booking`) để không bị ảnh hưởng khi bảng giá thay đổi về sau.
3. **Thanh toán an toàn chống trùng lặp (Idempotent Payment):** Mỗi giao dịch gắn khóa định danh duy nhất `payment_key` (UUID), tách biệt rõ ràng giữa thanh toán trực tuyến và thanh toán tiền mặt chờ nhân viên xác nhận tại quầy.
4. **Trải nghiệm người dùng (UI/UX) hiện đại, phân tách theo vai trò:** Thiết kế nhận diện màu sắc riêng cho từng cổng (Khách hàng tông xanh rừng *Botanical Atelier*, Nhân viên tông xanh *Indigo/Navy*, Quản trị viên bảng điều khiển chuyên nghiệp), tương thích đa thiết bị (Desktop & Mobile) và hỗ trợ cắt/chỉnh sửa ảnh trực tiếp trên trình duyệt.

---

## 7. Ý nghĩa thực tiễn & Hướng phát triển

- **Ý nghĩa thực tiễn:** Hệ thống có thể áp dụng ngay cho mô hình cửa hàng chăm sóc và khách sạn thú cưng quy mô vừa và nhỏ, giúp giảm thời gian tiếp nhận lịch hẹn thủ công, tối ưu hiệu suất phân ca nhân viên, nâng cao trải nghiệm khách hàng và minh bạch hóa báo cáo doanh thu.
- **Hướng phát triển trong tương lai:**
  - Tích hợp cổng thanh toán điện tử thực tế (VNPay, MoMo, VietQR động tự động đối soát webhook).
  - Bổ sung tác vụ nền tự động gửi Email / Zalo ZNS nhắc lịch hẹn trước 24 giờ cho khách hàng.
  - Mở rộng phân hệ quản lý tồn kho sản phẩm Pet Shop (thức ăn, phụ kiện, thuốc thú y) bán kèm hóa đơn dịch vụ.
  - Xây dựng thêm RESTful API phục vụ ứng dụng di động cho khách hàng và nhân viên.

---

## 8. Bản tóm tắt ngắn (Dùng cho Lời mở đầu Báo cáo / Slide thuyết trình)

> **PetCare** là hệ thống web quản lý và đặt lịch chăm sóc, lưu trú thú cưng thông minh được phát triển trên nền tảng **Java Web (Jakarta Servlet 6.0, JSP/JSTL 3.0, WebSocket)** và hệ quản trị cơ sở dữ liệu **Microsoft SQL Server**. Hệ thống giải quyết bài toán số hóa toàn diện hoạt động của một trung tâm Pet Spa & Pet Hotel hiện đại thông qua 3 cổng nghiệp vụ chuyên biệt (**Khách hàng, Nhân viên, Quản trị viên**): hỗ trợ khách hàng quản lý hồ sơ thú cưng và đặt lịch trực tuyến 4 chế độ (dịch vụ lẻ, đa dịch vụ, gói combo, lưu trú), hỗ trợ nhân viên tiếp nhận khách vãng lai tại quầy và cập nhật tiến độ phục vụ theo thời gian thực, đồng thời cung cấp công cụ quản trị danh mục, điều phối lịch hẹn và báo cáo doanh thu chính xác cho người quản lý.
