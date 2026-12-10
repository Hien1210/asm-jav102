# ERD Level 3 — Mô hình Vật lý (Physical) — SQL Server (PetCare)

*Nguồn dữ liệu trích xuất chính xác 100% từ `database/petcare.sql`, `database/petcare_password_reset.sql`, `database/petcare_email_verification.sql` và `database/petcare_user_media.sql`.*

---

## 1. Danh sách 15 bảng nghiệp vụ chính (`database/petcare.sql`)

### 1. `Users` (Tài khoản & Vai trò)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `user_id` | `int identity` | `NOT NULL` |
| | `full_name` | `nvarchar(100)` | `NOT NULL` |
| **UQ** | `email` | `nvarchar(100)` | `NOT NULL, UNIQUE` |
| | `phone` | `nvarchar(20)` | `NULL` |
| | `password_hash` | `nvarchar(255)` | `NOT NULL` |
| | `role` | `varchar(20)` | `NOT NULL` (`CUSTOMER`, `STAFF`, `ADMIN`) |
| | `is_active` | `bit` | `NOT NULL DEFAULT 1` |
| | `created_at` | `datetime2` | `NOT NULL` |

### 2. `Pets` (Thú cưng)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `pet_id` | `int identity` | `NOT NULL` |
| **FK** | `owner_id` | `int` | `NOT NULL` → `Users(user_id)` |
| | `name` | `nvarchar(100)` | `NOT NULL` |
| | `species` | `nvarchar(50)` | `NOT NULL` |
| | `breed` | `nvarchar(100)` | `NULL` |
| | `weight_kg` | `decimal(5,2)` | `CHECK (> 0)` |
| | `birth_date` | `date` | `NULL` |
| | `medical_notes` | `nvarchar(max)` | `NULL` |
| | `created_at` | `datetime2` | `NOT NULL` |

### 3. `Services` (Dịch vụ)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `service_id` | `int identity` | `NOT NULL` |
| | `name` | `nvarchar(100)` | `NOT NULL` |
| | `description` | `nvarchar(500)` | `NULL` |
| | `category` | `varchar(20)` | `NOT NULL` (`GROOMING`, `MEDICAL`, `VACCINATION`, `BOARDING`, `OTHER`) |
| | `duration_minutes` | `int` | `NOT NULL DEFAULT 30` |
| | `price` | `decimal(10,2)` | `NOT NULL CHECK (>= 0)` |
| | `is_active` | `bit` | `NOT NULL DEFAULT 1` |

### 4. `Combos` (Gói combo dịch vụ)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `combo_id` | `int identity` | `NOT NULL` |
| | `name` | `nvarchar(100)` | `NOT NULL` |
| | `description` | `nvarchar(500)` | `NULL` |
| | `price` | `decimal(10,2)` | `NOT NULL CHECK (>= 0)` |
| | `is_active` | `bit` | `NOT NULL DEFAULT 1` |

### 5. `ComboServices` (Chi tiết dịch vụ trong Combo — N–N)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK, FK** | `combo_id` | `int` | `NOT NULL` → `Combos(combo_id)` |
| **PK, FK** | `service_id` | `int` | `NOT NULL` → `Services(service_id)` |

### 6. `StaffSkills` (Kỹ năng dịch vụ của Nhân viên — N–N)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK, FK** | `staff_id` | `int` | `NOT NULL` → `Users(user_id)` |
| **PK, FK** | `service_id` | `int` | `NOT NULL` → `Services(service_id)` |

### 7. `Shifts` (Ca làm việc nhân viên)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `shift_id` | `int identity` | `NOT NULL` |
| **FK** | `staff_id` | `int` | `NOT NULL` → `Users(user_id)` |
| | `work_date` | `date` | `NOT NULL` |
| | `start_time` | `time` | `NOT NULL` |
| | `end_time` | `time` | `NOT NULL` (`start_time < end_time`) |

### 8. `BusinessHours` (Giờ mở cửa — bảng danh mục độc lập)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `day_of_week` | `tinyint` | `CHECK (0..6)` |
| | `open_time` | `time` | `NULL` |
| | `close_time` | `time` | `NULL` |
| | `is_closed` | `bit` | `NOT NULL DEFAULT 0` |

### 9. `Rooms` (Phòng lưu trú)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `room_id` | `int identity` | `NOT NULL` |
| **UQ** | `room_code` | `nvarchar(20)` | `NOT NULL, UNIQUE` |
| | `room_type` | `nvarchar(50)` | `NULL` |
| | `daily_rate` | `decimal(10,2)` | `NOT NULL CHECK (>= 0)` |
| | `status` | `varchar(20)` | `NOT NULL` (`AVAILABLE`, `OCCUPIED`, `MAINTENANCE`) |

### 10. `Appointments` (Lịch hẹn — bảng trung tâm)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `appointment_id` | `int identity` | `NOT NULL` |
| **FK** | `customer_id` | `int` | `NOT NULL` → `Users(user_id)` |
| **FK** | `pet_id` | `int` | `NOT NULL` → `Pets(pet_id)` |
| **FK** | `combo_id` | `int` | `NULL` → `Combos(combo_id)` |
| | `appointment_type` | `varchar(10)` | `NOT NULL` (`SERVICE`, `BOARDING`) |
| | `status` | `varchar(20)` | `NOT NULL` (`DRAFT`..`COMPLETED`/`CANCELLED`/`NO_SHOW`) |
| | `cancel_reason` | `nvarchar(255)` | `NULL` |
| | `subtotal_amount` | `decimal(12,2)` | `NOT NULL DEFAULT 0` |
| | `combo_price_at_booking` | `decimal(10,2)` | `NULL` |
| | `adjustment_amount` | `decimal(12,2)` | `NOT NULL DEFAULT 0` |
| | `total_amount` | `decimal(12,2)` | `PERSISTED` (`subtotal + adjustment`) |
| | `created_at` | `datetime2` | `NOT NULL` |
| | `updated_at` | `datetime2` | `NOT NULL` |

### 11. `AppointmentServices` (Chi tiết dịch vụ trong lịch hẹn)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK, FK** | `appointment_id` | `int` | `NOT NULL` → `Appointments(appointment_id)` |
| **PK, FK** | `service_id` | `int` | `NOT NULL` → `Services(service_id)` |
| **FK** | `staff_id` | `int` | `NOT NULL` → `Users(user_id)` & `StaffSkills(staff_id, service_id)` |
| | `scheduled_start` | `datetime2` | `NOT NULL` |
| | `scheduled_end` | `datetime2` | `NOT NULL` |
| | `price_at_booking` | `decimal(10,2)` | `NOT NULL` |
| | `line_status` | `varchar(20)` | `NOT NULL` (`PENDING`, `IN_PROGRESS`, `COMPLETED`, `CANCELLED`) |

### 12. `BoardingDetails` (Chi tiết lưu trú — 1–1 với `Appointments`)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK, FK** | `appointment_id` | `int` | `NOT NULL` → `Appointments(appointment_id)` |
| **FK** | `room_id` | `int` | `NOT NULL` → `Rooms(room_id)` |
| | `check_in_date` | `date` | `NOT NULL` |
| | `check_out_date` | `date` | `NOT NULL` |
| | `daily_rate_at_booking` | `decimal(10,2)` | `NOT NULL` |
| | `actual_check_in` | `datetime2` | `NULL` |
| | `actual_check_out` | `datetime2` | `NULL` |

### 13. `Payments` (Thanh toán & Hoàn tiền)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `payment_id` | `int identity` | `NOT NULL` |
| **FK** | `appointment_id` | `int` | `NOT NULL` → `Appointments(appointment_id)` |
| **FK** | `original_payment_id` | `int` | `NULL` → `Payments(payment_id)` (tự tham chiếu khi `REFUND`) |
| | `amount` | `decimal(12,2)` | `NOT NULL CHECK (> 0)` |
| | `method` | `varchar(10)` | `NOT NULL` (`CASH`, `ONLINE`) |
| | `status` | `varchar(10)` | `NOT NULL` (`PENDING`, `PAID`, `FAILED`) |
| **UQ** | `transaction_ref` | `nvarchar(100)` | `NULL, UNIQUE (filtered)` |
| | `paid_at` | `datetime2` | `NULL` |
| **UQ** | `payment_key` | `uniqueidentifier` | `NOT NULL, UNIQUE` |
| | `payment_type` | `varchar(6)` | `NOT NULL` (`CHARGE`, `REFUND`) |

### 14. `Reviews` (Đánh giá — 1–1 với `Appointments`)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `review_id` | `int identity` | `NOT NULL` |
| **FK, UQ** | `appointment_id` | `int` | `NOT NULL, UNIQUE` → `Appointments(appointment_id)` |
| **FK** | `customer_id` | `int` | `NOT NULL` → `Users(user_id)` |
| | `rating` | `tinyint` | `NOT NULL CHECK (1..5)` |
| | `comment` | `nvarchar(1000)` | `NULL` |
| | `created_at` | `datetime2` | `NOT NULL` |

### 15. `Notifications` (Thông báo)
| Khóa | Tên cột | Kiểu dữ liệu (SQL Server) | Ràng buộc |
| --- | --- | --- | --- |
| **PK** | `notification_id` | `int identity` | `NOT NULL` |
| **FK** | `user_id` | `int` | `NOT NULL` → `Users(user_id)` |
| **FK** | `appointment_id` | `int` | `NULL` → `Appointments(appointment_id)` |
| | `type` | `varchar(20)` | `NOT NULL` (`REMINDER`, `CONFIRMATION`, `CANCELLATION`, `OTHER`) |
| | `channel` | `varchar(10)` | `NOT NULL` (`EMAIL`, `SMS`, `PUSH`) |
| | `content` | `nvarchar(500)` | `NULL` |
| | `status` | `varchar(10)` | `NOT NULL` (`PENDING`, `SENT`, `FAILED`) |
| | `created_at` | `datetime2` | `NOT NULL` |

---

## 2. 3 bảng mở rộng (Xác thực Email, Quên mật khẩu, Media hồ sơ)

### 16. `PasswordResetTokens`
- **PK** `token_id` (`int identity`) | **FK** `user_id` (`int` → `Users`) | **UQ** `token_hash` (`char(64)`) | `expires_at` (`datetime2`) | `used_at` (`datetime2`) | `created_at` (`datetime2`) | `failed_attempts` (`int`)

### 17. `EmailVerificationTokens`
- **PK** `token_id` (`int identity`) | **FK** `user_id` (`int` → `Users`) | **UQ** `token_hash` (`char(64)`) | `expires_at` (`datetime2`) | `used_at` (`datetime2`) | `created_at` (`datetime2`) | `failed_attempts` (`int`)

### 18. `UserMedia` (1–1 với `Users`)
- **PK, FK** `user_id` (`int` → `Users`) | `avatar_url` (`nvarchar(500)`) | `banner_url` (`nvarchar(500)`) | `updated_at` (`datetime2`)

---

## 3. Danh sách toàn bộ mối quan hệ (Cardinality)

| Bảng cha (1) | Quan hệ | Bảng con (N / 1) | Nhãn quan hệ |
| --- | --- | --- | --- |
| `Users` | `1 — N` | `Pets` | sở hữu |
| `Users` | `1 — N` | `Appointments` | đặt lịch |
| `Users` | `1 — N` | `Shifts` | có ca trực |
| `Users` | `1 — N` | `StaffSkills` | có kỹ năng |
| `Users` | `1 — N` | `AppointmentServices` | thực hiện |
| `Users` | `1 — N` | `Reviews` | viết đánh giá |
| `Users` | `1 — N` | `Notifications` | nhận thông báo |
| `Users` | `1 — 0..1` | `UserMedia` | có ảnh hồ sơ |
| `Users` | `1 — N` | `PasswordResetTokens` | yêu cầu đặt lại MK |
| `Users` | `1 — N` | `EmailVerificationTokens` | xác thực email |
| `Pets` | `1 — N` | `Appointments` | được đặt lịch |
| `Combos` | `1 — N` | `ComboServices` | gồm dịch vụ |
| `Combos` | `1 — N` | `Appointments` | áp dụng gói |
| `Services` | `1 — N` | `ComboServices` | thuộc combo |
| `Services` | `1 — N` | `StaffSkills` | yêu cầu kỹ năng |
| `Services` | `1 — N` | `AppointmentServices` | được chọn |
| `Rooms` | `1 — N` | `BoardingDetails` | được đặt phòng |
| `Appointments` | `1 — N` | `AppointmentServices` | gồm chi tiết DV |
| `Appointments` | `1 — 0..1` | `BoardingDetails` | có chi tiết lưu trú |
| `Appointments` | `1 — N` | `Payments` | có giao dịch |
| `Appointments` | `1 — 0..1` | `Reviews` | được đánh giá |
| `Appointments` | `1 — N` | `Notifications` | phát sinh thông báo |
| `Payments` | `1 — N` | `Payments` | hoàn tiền từ (`original_payment_id`) |

---

## 4. Mã DBML (dán trực tiếp vào https://dbdiagram.io để xuất hình ERD Level 3)

```dbml
Table Users {
  user_id int [pk, increment]
  full_name nvarchar(100) [not null]
  email nvarchar(100) [not null, unique]
  phone nvarchar(20)
  password_hash nvarchar(255) [not null]
  role varchar(20) [not null]
  is_active bit [not null, default: 1]
  created_at datetime2 [not null]
}

Table UserMedia {
  user_id int [pk, ref: - Users.user_id]
  avatar_url nvarchar(500)
  banner_url nvarchar(500)
  updated_at datetime2 [not null]
}

Table PasswordResetTokens {
  token_id int [pk, increment]
  user_id int [not null, ref: > Users.user_id]
  token_hash char(64) [not null, unique]
  expires_at datetime2 [not null]
  used_at datetime2
  created_at datetime2 [not null]
}

Table EmailVerificationTokens {
  token_id int [pk, increment]
  user_id int [not null, ref: > Users.user_id]
  token_hash char(64) [not null, unique]
  expires_at datetime2 [not null]
  used_at datetime2
  created_at datetime2 [not null]
}

Table Pets {
  pet_id int [pk, increment]
  owner_id int [not null, ref: > Users.user_id]
  name nvarchar(100) [not null]
  species nvarchar(50) [not null]
  breed nvarchar(100)
  weight_kg decimal(5,2)
  birth_date date
  medical_notes nvarchar(max)
  created_at datetime2 [not null]
}

Table Services {
  service_id int [pk, increment]
  name nvarchar(100) [not null]
  description nvarchar(500)
  category varchar(20) [not null]
  duration_minutes int [not null, default: 30]
  price decimal(10,2) [not null]
  is_active bit [not null, default: 1]
}

Table Combos {
  combo_id int [pk, increment]
  name nvarchar(100) [not null]
  description nvarchar(500)
  price decimal(10,2) [not null]
  is_active bit [not null, default: 1]
}

Table ComboServices {
  combo_id int [pk, ref: > Combos.combo_id]
  service_id int [pk, ref: > Services.service_id]
}

Table StaffSkills {
  staff_id int [pk, ref: > Users.user_id]
  service_id int [pk, ref: > Services.service_id]
}

Table Shifts {
  shift_id int [pk, increment]
  staff_id int [not null, ref: > Users.user_id]
  work_date date [not null]
  start_time time [not null]
  end_time time [not null]
}

Table BusinessHours {
  day_of_week tinyint [pk]
  open_time time
  close_time time
  is_closed bit [not null, default: 0]
}

Table Rooms {
  room_id int [pk, increment]
  room_code nvarchar(20) [not null, unique]
  room_type nvarchar(50)
  daily_rate decimal(10,2) [not null]
  status varchar(20) [not null, default: 'AVAILABLE']
}

Table Appointments {
  appointment_id int [pk, increment]
  customer_id int [not null, ref: > Users.user_id]
  pet_id int [not null, ref: > Pets.pet_id]
  appointment_type varchar(10) [not null]
  combo_id int [ref: > Combos.combo_id]
  status varchar(20) [not null]
  cancel_reason nvarchar(255)
  subtotal_amount decimal(12,2) [not null]
  combo_price_at_booking decimal(10,2)
  adjustment_amount decimal(12,2) [not null]
  total_amount decimal(12,2)
  created_at datetime2 [not null]
  updated_at datetime2 [not null]
}

Table AppointmentServices {
  appointment_id int [pk, ref: > Appointments.appointment_id]
  service_id int [pk, ref: > Services.service_id]
  staff_id int [not null, ref: > Users.user_id]
  scheduled_start datetime2 [not null]
  scheduled_end datetime2 [not null]
  price_at_booking decimal(10,2) [not null]
  line_status varchar(20) [not null]
}

Table BoardingDetails {
  appointment_id int [pk, ref: - Appointments.appointment_id]
  room_id int [not null, ref: > Rooms.room_id]
  check_in_date date [not null]
  check_out_date date [not null]
  daily_rate_at_booking decimal(10,2) [not null]
  actual_check_in datetime2
  actual_check_out datetime2
}

Table Payments {
  payment_id int [pk, increment]
  appointment_id int [not null, ref: > Appointments.appointment_id]
  amount decimal(12,2) [not null]
  method varchar(10) [not null]
  status varchar(10) [not null]
  transaction_ref nvarchar(100) [unique]
  paid_at datetime2
  payment_key uniqueidentifier [not null, unique]
  payment_type varchar(6) [not null]
  original_payment_id int [ref: > Payments.payment_id]
}

Table Reviews {
  review_id int [pk, increment]
  appointment_id int [not null, unique, ref: - Appointments.appointment_id]
  customer_id int [not null, ref: > Users.user_id]
  rating tinyint [not null]
  comment nvarchar(1000)
  created_at datetime2 [not null]
}

Table Notifications {
  notification_id int [pk, increment]
  user_id int [not null, ref: > Users.user_id]
  appointment_id int [ref: > Appointments.appointment_id]
  type varchar(20) [not null]
  channel varchar(10) [not null]
  content nvarchar(500)
  status varchar(10) [not null]
  created_at datetime2 [not null]
}
```
