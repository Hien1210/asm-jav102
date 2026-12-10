# 3.3 Chi tiết thực thể

Các bảng sau mô tả 14 thực thể vật lý của PetCare. PK là khóa chính, FK là khóa ngoại.

## 3.3.1 Thực thể Người dùng (Users)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| user_id | INT | Mã người dùng (PK) |
| full_name | NVARCHAR(100) | Họ và tên |
| email | NVARCHAR(100) | Địa chỉ email duy nhất |
| phone | NVARCHAR(20) | Số điện thoại |
| password_hash | NVARCHAR(255) | Giá trị băm của mật khẩu |
| role | VARCHAR(20) | Vai trò khách hàng, nhân viên hoặc quản trị viên |
| is_active | BIT | Cờ hoạt động của bản ghi |
| created_at | DATETIME2 | Thời điểm tạo bản ghi |
| avatar_url | NVARCHAR(500) | URL ảnh đại diện |
| banner_url | NVARCHAR(500) | URL ảnh bìa |
| media_updated_at | DATETIME2 | Thời điểm cập nhật ảnh hồ sơ |

## 3.3.2 Thực thể Thú cưng (Pets)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| pet_id | INT | Mã thú cưng (PK) |
| owner_id | INT | Mã chủ sở hữu thú cưng (FK → Users.user_id) |
| name | NVARCHAR(100) | Tên hiển thị |
| species | NVARCHAR(50) | Loài thú cưng |
| breed | NVARCHAR(100) | Giống thú cưng |
| weight_kg | DECIMAL(5,2) | Cân nặng theo kg, lớn hơn 0 nếu có |
| birth_date | DATE | Ngày sinh của thú cưng |
| medical_notes | NVARCHAR(MAX) | Ghi chú sức khỏe của thú cưng |
| created_at | DATETIME2 | Thời điểm tạo bản ghi |

## 3.3.3 Thực thể Dịch vụ (Services)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| service_id | INT | Mã dịch vụ (PK) |
| name | NVARCHAR(100) | Tên hiển thị |
| description | NVARCHAR(500) | Mô tả dịch vụ hoặc gói |
| category | VARCHAR(20) | Nhóm dịch vụ |
| duration_minutes | INT | Thời lượng phục vụ theo phút, lớn hơn 0 |
| price | DECIMAL(10,2) | Giá niêm yết, không âm |
| is_active | BIT | Cờ hoạt động của bản ghi |

## 3.3.4 Thực thể Gói dịch vụ (Combos)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| combo_id | INT | Mã gói dịch vụ (PK) |
| name | NVARCHAR(100) | Tên hiển thị |
| description | NVARCHAR(500) | Mô tả dịch vụ hoặc gói |
| price | DECIMAL(10,2) | Giá niêm yết, không âm |
| is_active | BIT | Cờ hoạt động của bản ghi |

## 3.3.5 Thực thể Dịch vụ trong gói (ComboServices)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| combo_id | INT | Mã gói dịch vụ (Thành phần PK ghép, FK → Combos.combo_id) |
| service_id | INT | Mã dịch vụ (Thành phần PK ghép, FK → Services.service_id) |

## 3.3.6 Thực thể Kỹ năng nhân viên (StaffSkills)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| staff_id | INT | Mã nhân viên (Thành phần PK ghép, FK → Users.user_id) |
| service_id | INT | Mã dịch vụ (Thành phần PK ghép, FK → Services.service_id) |

## 3.3.7 Thực thể Ca làm việc (Shifts)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| shift_id | INT | Mã ca làm việc (PK) |
| staff_id | INT | Mã nhân viên (FK → Users.user_id) |
| work_date | DATE | Ngày làm việc |
| start_time | TIME | Giờ bắt đầu ca |
| end_time | TIME | Giờ kết thúc ca, sau giờ bắt đầu |

## 3.3.8 Thực thể Giờ mở cửa (BusinessHours)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| day_of_week | TINYINT | Thứ trong tuần, 0 là Chủ nhật và 6 là Thứ bảy (PK) |
| open_time | TIME | Giờ mở cửa |
| close_time | TIME | Giờ đóng cửa |
| is_closed | BIT | Cờ nghỉ trong ngày |

## 3.3.9 Thực thể Phòng lưu trú (Rooms)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| room_id | INT | Mã định danh phòng lưu trú (PK) |
| room_code | NVARCHAR(20) | Mã phòng hiển thị duy nhất |
| room_type | NVARCHAR(50) | Loại phòng |
| daily_rate | DECIMAL(10,2) | Đơn giá một ngày lưu trú |
| status | VARCHAR(20) | Trạng thái nghiệp vụ hiện tại |

## 3.3.10 Thực thể Lịch hẹn (Appointments)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| appointment_id | INT | Mã lịch hẹn (PK) |
| customer_id | INT | Mã khách hàng đặt lịch (FK → Users.user_id) |
| pet_id | INT | Mã thú cưng (FK → Pets.pet_id) |
| appointment_type | VARCHAR(10) | Loại lịch dịch vụ hoặc lưu trú |
| combo_id | INT | Mã gói dịch vụ (FK → Combos.combo_id) |
| status | VARCHAR(20) | Trạng thái nghiệp vụ hiện tại |
| cancel_reason | NVARCHAR(255) | Lý do, bắt buộc khi hủy lịch |
| created_at | DATETIME2 | Thời điểm tạo bản ghi |
| updated_at | DATETIME2 | Thời điểm cập nhật lịch hẹn |
| subtotal_amount | DECIMAL(12,2) | Tạm tính của lịch hẹn |
| combo_price_at_booking | DECIMAL(10,2) | Giá gói được lưu tại thời điểm đặt |
| adjustment_amount | DECIMAL(12,2) | Khoản điều chỉnh của lịch hẹn |
| total_amount | DECIMAL(12,2) | Cột tính toán lưu bền, bằng tạm tính cộng khoản điều chỉnh |
| room_id | INT | Mã định danh phòng lưu trú (FK → Rooms.room_id) |
| check_in_date | DATE | Ngày nhận phòng dự kiến |
| check_out_date | DATE | Ngày trả phòng dự kiến, sau ngày nhận |
| daily_rate_at_booking | DECIMAL(10,2) | Đơn giá ngày tại thời điểm đặt phòng |
| actual_check_in | DATETIME2 | Thời điểm nhận phòng thực tế |
| actual_check_out | DATETIME2 | Thời điểm trả phòng thực tế |
| review_id | INT | Mã đánh giá, duy nhất khi có giá trị |
| rating | TINYINT | Điểm từ 1 đến 5 của lịch đã hoàn thành |
| review_comment | NVARCHAR(1000) | Nội dung nhận xét |
| review_created_at | DATETIME2 | Thời điểm gửi đánh giá |

## 3.3.11 Thực thể Chi tiết dịch vụ của lịch hẹn (AppointmentServices)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| appointment_id | INT | Mã lịch hẹn (Thành phần PK ghép, FK → Appointments.appointment_id) |
| service_id | INT | Mã dịch vụ (Thành phần PK ghép, FK → Services.service_id) |
| staff_id | INT | Mã nhân viên (FK → Users.user_id) |
| scheduled_start | DATETIME2 | Thời điểm bắt đầu dịch vụ theo lịch |
| scheduled_end | DATETIME2 | Thời điểm kết thúc dịch vụ theo lịch |
| price_at_booking | DECIMAL(10,2) | Giá dịch vụ tại thời điểm đặt |
| line_status | VARCHAR(20) | Trạng thái từng dòng dịch vụ |

## 3.3.12 Thực thể Thanh toán (Payments)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| payment_id | INT | Mã giao dịch (PK) |
| appointment_id | INT | Mã lịch hẹn (FK → Appointments.appointment_id) |
| amount | DECIMAL(12,2) | Số tiền giao dịch, lớn hơn 0 |
| method | VARCHAR(10) | Phương thức CASH hoặc ONLINE |
| status | VARCHAR(10) | Trạng thái nghiệp vụ hiện tại |
| transaction_ref | NVARCHAR(100) | Mã đối soát, bắt buộc cho phương thức ONLINE |
| paid_at | DATETIME2 | Thời điểm thanh toán thành công |
| payment_key | UNIQUEIDENTIFIER | Khóa giao dịch duy nhất để chống ghi nhận lặp |
| payment_type | VARCHAR(6) | Loại giao dịch thu tiền hoặc hoàn tiền |
| original_payment_id | INT | Mã giao dịch thu gốc khi hoàn tiền (FK → Payments.payment_id) |

## 3.3.13 Thực thể Thông báo (Notifications)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| notification_id | INT | Mã thông báo (PK) |
| user_id | INT | Mã người dùng (FK → Users.user_id) |
| appointment_id | INT | Mã lịch hẹn (FK → Appointments.appointment_id) |
| type | VARCHAR(20) | Loại thông báo theo nghiệp vụ |
| channel | VARCHAR(10) | Kênh EMAIL, SMS hoặc PUSH |
| content | NVARCHAR(500) | Nội dung thông báo |
| status | VARCHAR(10) | Trạng thái nghiệp vụ hiện tại |
| created_at | DATETIME2 | Thời điểm tạo bản ghi |

## 3.3.14 Thực thể Mã xác thực và đặt lại mật khẩu (UserTokens)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| token_id | BIGINT | Mã bản ghi token (PK) |
| purpose | VARCHAR(18) | Mục đích xác thực email hoặc đặt lại mật khẩu |
| user_id | INT | Mã người dùng (FK → Users.user_id) |
| token_hash | CHAR(64) | Giá trị băm của token, duy nhất theo mục đích |
| expires_at | DATETIME2 | Thời điểm hết hạn token |
| used_at | DATETIME2 | Thời điểm đã sử dụng token |
| created_at | DATETIME2 | Thời điểm tạo bản ghi |

**Quan hệ ghép và tương thích**

Khóa ngoại ghép (pet_id, customer_id) của Appointments tham chiếu Pets(pet_id, owner_id). Khóa ngoại ghép (staff_id, service_id) của AppointmentServices tham chiếu StaffSkills. Các tên BoardingDetails, Reviews, UserMedia, EmailVerificationTokens và PasswordResetTokens là view tương thích.

Nguồn đối chiếu: `database/petcare.sql`.
