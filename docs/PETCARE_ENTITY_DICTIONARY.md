# 3.3 Chi tiết thực thể

Các bảng sau mô tả 14 thực thể vật lý của PetCare. PK là khóa chính, FK là khóa ngoại.

## 3.3.1 Thực thể Người dùng (TaiKhoan)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_tai_khoan | INT | Mã người dùng (PK) |
| ho_ten | NVARCHAR(100) | Họ và tên |
| thu_dien_tu | NVARCHAR(100) | Địa chỉ email duy nhất |
| so_dien_thoai | NVARCHAR(20) | Số điện thoại |
| mat_khau_bam | NVARCHAR(255) | Giá trị băm của mật khẩu |
| vai_tro | VARCHAR(20) | Vai trò khách hàng, nhân viên hoặc quản trị viên |
| dang_hoat_dong | BIT | Cờ hoạt động của bản ghi |
| ngay_tao | DATETIME2 | Thời điểm tạo bản ghi |
| duong_dan_anh_dai_dien | NVARCHAR(500) | URL ảnh đại diện |
| duong_dan_anh_bia | NVARCHAR(500) | URL ảnh bìa |
| cap_nhat_anh_luc | DATETIME2 | Thời điểm cập nhật ảnh hồ sơ |

## 3.3.2 Thực thể Thú cưng (ThuCung)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_thu_cung | INT | Mã thú cưng (PK) |
| ma_chu_so_huu | INT | Mã chủ sở hữu thú cưng (FK → TaiKhoan.ma_tai_khoan) |
| ten | NVARCHAR(100) | Tên hiển thị |
| loai_thu_cung | NVARCHAR(50) | Loài thú cưng |
| giong | NVARCHAR(100) | Giống thú cưng |
| can_nang_kg | DECIMAL(5,2) | Cân nặng theo kg, lớn hơn 0 nếu có |
| ngay_sinh | DATE | Ngày sinh của thú cưng |
| ghi_chu_suc_khoe | NVARCHAR(MAX) | Ghi chú sức khỏe của thú cưng |
| ngay_tao | DATETIME2 | Thời điểm tạo bản ghi |

## 3.3.3 Thực thể Dịch vụ (DichVu)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_dich_vu | INT | Mã dịch vụ (PK) |
| ten | NVARCHAR(100) | Tên hiển thị |
| mo_ta | NVARCHAR(500) | Mô tả dịch vụ hoặc gói |
| nhom_dich_vu | VARCHAR(20) | Nhóm dịch vụ |
| thoi_luong_phut | INT | Thời lượng phục vụ theo phút, lớn hơn 0 |
| gia | DECIMAL(10,2) | Giá niêm yết, không âm |
| dang_hoat_dong | BIT | Cờ hoạt động của bản ghi |

## 3.3.4 Thực thể Gói dịch vụ (GoiDichVu)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_goi_dich_vu | INT | Mã gói dịch vụ (PK) |
| ten | NVARCHAR(100) | Tên hiển thị |
| mo_ta | NVARCHAR(500) | Mô tả dịch vụ hoặc gói |
| gia | DECIMAL(10,2) | Giá niêm yết, không âm |
| dang_hoat_dong | BIT | Cờ hoạt động của bản ghi |

## 3.3.5 Thực thể Dịch vụ trong gói (ChiTietGoiDichVu)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_goi_dich_vu | INT | Mã gói dịch vụ (Thành phần PK ghép, FK → GoiDichVu.ma_goi_dich_vu) |
| ma_dich_vu | INT | Mã dịch vụ (Thành phần PK ghép, FK → DichVu.ma_dich_vu) |

## 3.3.6 Thực thể Kỹ năng nhân viên (KyNangNhanVien)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_nhan_vien | INT | Mã nhân viên (Thành phần PK ghép, FK → TaiKhoan.ma_tai_khoan) |
| ma_dich_vu | INT | Mã dịch vụ (Thành phần PK ghép, FK → DichVu.ma_dich_vu) |

## 3.3.7 Thực thể Ca làm việc (CaLamViec)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_ca | INT | Mã ca làm việc (PK) |
| ma_nhan_vien | INT | Mã nhân viên (FK → TaiKhoan.ma_tai_khoan) |
| ngay_lam_viec | DATE | Ngày làm việc |
| gio_bat_dau | TIME | Giờ bắt đầu ca |
| gio_ket_thuc | TIME | Giờ kết thúc ca, sau giờ bắt đầu |

## 3.3.8 Thực thể Giờ mở cửa (GioMoCua)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| thu_trong_tuan | TINYINT | Thứ trong tuần, 0 là Chủ nhật và 6 là Thứ bảy (PK) |
| gio_mo_cua | TIME | Giờ mở cửa |
| gio_dong_cua | TIME | Giờ đóng cửa |
| da_dong_cua | BIT | Cờ nghỉ trong ngày |

## 3.3.9 Thực thể Phòng lưu trú (PhongLuuTru)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_phong | INT | Mã định danh phòng lưu trú (PK) |
| ky_hieu_phong | NVARCHAR(20) | Mã phòng hiển thị duy nhất |
| loai_phong | NVARCHAR(50) | Loại phòng |
| gia_moi_ngay | DECIMAL(10,2) | Đơn giá một ngày lưu trú |
| trang_thai | VARCHAR(20) | Trạng thái nghiệp vụ hiện tại |

## 3.3.10 Thực thể Lịch hẹn (LichHen)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_lich_hen | INT | Mã lịch hẹn (PK) |
| ma_khach_hang | INT | Mã khách hàng đặt lịch (FK → TaiKhoan.ma_tai_khoan) |
| ma_thu_cung | INT | Mã thú cưng (FK → ThuCung.ma_thu_cung) |
| loai_lich_hen | VARCHAR(10) | Loại lịch dịch vụ hoặc lưu trú |
| ma_goi_dich_vu | INT | Mã gói dịch vụ (FK → GoiDichVu.ma_goi_dich_vu) |
| trang_thai | VARCHAR(20) | Trạng thái nghiệp vụ hiện tại |
| ly_do_huy | NVARCHAR(255) | Lý do, bắt buộc khi hủy lịch |
| ngay_tao | DATETIME2 | Thời điểm tạo bản ghi |
| cap_nhat_luc | DATETIME2 | Thời điểm cập nhật lịch hẹn |
| tien_tam_tinh | DECIMAL(12,2) | Tạm tính của lịch hẹn |
| gia_goi_khi_dat | DECIMAL(10,2) | Giá gói được lưu tại thời điểm đặt |
| tien_dieu_chinh | DECIMAL(12,2) | Khoản điều chỉnh của lịch hẹn |
| tong_tien | DECIMAL(12,2) | Cột tính toán lưu bền, bằng tạm tính cộng khoản điều chỉnh |
| ma_phong | INT | Mã định danh phòng lưu trú (FK → PhongLuuTru.ma_phong) |
| ngay_nhan_phong | DATE | Ngày nhận phòng dự kiến |
| ngay_tra_phong | DATE | Ngày trả phòng dự kiến, sau ngày nhận |
| gia_moi_ngay_khi_dat | DECIMAL(10,2) | Đơn giá ngày tại thời điểm đặt phòng |
| nhan_phong_thuc_te | DATETIME2 | Thời điểm nhận phòng thực tế |
| tra_phong_thuc_te | DATETIME2 | Thời điểm trả phòng thực tế |
| ma_danh_gia | INT | Mã đánh giá, duy nhất khi có giá trị |
| diem_danh_gia | TINYINT | Điểm từ 1 đến 5 của lịch đã hoàn thành |
| nhan_xet_danh_gia | NVARCHAR(1000) | Nội dung nhận xét |
| danh_gia_luc | DATETIME2 | Thời điểm gửi đánh giá |

## 3.3.11 Thực thể Chi tiết dịch vụ của lịch hẹn (ChiTietLichHen)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_lich_hen | INT | Mã lịch hẹn (Thành phần PK ghép, FK → LichHen.ma_lich_hen) |
| ma_dich_vu | INT | Mã dịch vụ (Thành phần PK ghép, FK → DichVu.ma_dich_vu) |
| ma_nhan_vien | INT | Mã nhân viên (FK → TaiKhoan.ma_tai_khoan) |
| bat_dau_du_kien | DATETIME2 | Thời điểm bắt đầu dịch vụ theo lịch |
| ket_thuc_du_kien | DATETIME2 | Thời điểm kết thúc dịch vụ theo lịch |
| gia_khi_dat | DECIMAL(10,2) | Giá dịch vụ tại thời điểm đặt |
| trang_thai_chi_tiet | VARCHAR(20) | Trạng thái từng dòng dịch vụ |

## 3.3.12 Thực thể Thanh toán (ThanhToan)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_thanh_toan | INT | Mã giao dịch (PK) |
| ma_lich_hen | INT | Mã lịch hẹn (FK → LichHen.ma_lich_hen) |
| so_tien | DECIMAL(12,2) | Số tiền giao dịch, lớn hơn 0 |
| phuong_thuc | VARCHAR(10) | Phương thức CASH hoặc ONLINE |
| trang_thai | VARCHAR(10) | Trạng thái nghiệp vụ hiện tại |
| ma_tham_chieu_giao_dich | NVARCHAR(100) | Mã đối soát, bắt buộc cho phương thức ONLINE |
| thanh_toan_luc | DATETIME2 | Thời điểm thanh toán thành công |
| khoa_thanh_toan | UNIQUEIDENTIFIER | Khóa giao dịch duy nhất để chống ghi nhận lặp |
| loai_thanh_toan | VARCHAR(6) | Loại giao dịch thu tiền hoặc hoàn tiền |
| ma_thanh_toan_goc | INT | Mã giao dịch thu gốc khi hoàn tiền (FK → ThanhToan.ma_thanh_toan) |

## 3.3.13 Thực thể Thông báo (ThongBao)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_thong_bao | INT | Mã thông báo (PK) |
| ma_tai_khoan | INT | Mã người dùng (FK → TaiKhoan.ma_tai_khoan) |
| ma_lich_hen | INT | Mã lịch hẹn (FK → LichHen.ma_lich_hen) |
| loai | VARCHAR(20) | Loại thông báo theo nghiệp vụ |
| kenh | VARCHAR(10) | Kênh EMAIL, SMS hoặc PUSH |
| noi_dung | NVARCHAR(500) | Nội dung thông báo |
| trang_thai | VARCHAR(10) | Trạng thái nghiệp vụ hiện tại |
| ngay_tao | DATETIME2 | Thời điểm tạo bản ghi |

## 3.3.14 Thực thể Mã xác thực và đặt lại mật khẩu (MaXacThuc)

| Thuộc tính | Kiểu dữ liệu | Mô tả |
| --- | --- | --- |
| ma_ban_ghi_xac_thuc | BIGINT | Mã bản ghi token (PK) |
| muc_dich | VARCHAR(18) | Mục đích xác thực email hoặc đặt lại mật khẩu |
| ma_tai_khoan | INT | Mã người dùng (FK → TaiKhoan.ma_tai_khoan) |
| ma_xac_thuc_bam | CHAR(64) | Giá trị băm của token, duy nhất theo mục đích |
| het_han_luc | DATETIME2 | Thời điểm hết hạn token |
| su_dung_luc | DATETIME2 | Thời điểm đã sử dụng token |
| so_lan_that_bai | INT | Số lần xác thực thất bại, mặc định 0 |
| ngay_tao | DATETIME2 | Thời điểm tạo bản ghi |

**Quan hệ ghép và tương thích**

Khóa ngoại ghép (ma_thu_cung, customer_id) của LichHen tham chiếu ThuCung(ma_thu_cung, owner_id). Khóa ngoại ghép (ma_nhan_vien, service_id) của ChiTietLichHen tham chiếu KyNangNhanVien. Các tên BoardingDetails, Reviews, UserMedia, EmailVerificationTokens và PasswordResetTokens là view tương thích.

Nguồn đối chiếu: `database/petcare.sql`.
