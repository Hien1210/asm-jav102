-- PetCare 14 bảng. Cài trên database trống bằng sqlcmd -b -f 65001.

USE master;
GO
IF DB_ID(N'PetCare') IS NULL
    EXEC(N'CREATE DATABASE [PetCare]');
GO
USE [PetCare];
GO

-- PetCare corrected schema v2 (SQL Server 2016 SP1+).
-- FRESH EMPTY DATABASE ONLY. Not an ALTER/migration script; never drops data.
-- Run with sqlcmd -b (stop on error), or a runner that stops/rolls back on any batch error.
-- Dates/times are local business time consistently. No overnight service/shift.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
IF EXISTS (SELECT 1 FROM sys.tables WHERE is_ms_shipped = 0)
    THROW 51000, 'Install only into an empty database.', 1;
BEGIN TRANSACTION;
GO
-- =========================================================
-- PetCare Smart Appointment - Database Schema
-- DBMS: SQL Server (T-SQL)
-- =========================================================

-- ============== 1. USERS & ROLES ==============
CREATE TABLE dbo.TaiKhoan (
    ma_tai_khoan         INT IDENTITY(1,1) CONSTRAINT PK_TaiKhoan PRIMARY KEY,
    ho_ten       NVARCHAR(100)   NOT NULL,
    thu_dien_tu           NVARCHAR(100)   NOT NULL CONSTRAINT UQ_TaiKhoan_thu_dien_tu UNIQUE,
    so_dien_thoai           NVARCHAR(20),
    mat_khau_bam   NVARCHAR(255)   NOT NULL,
    vai_tro            VARCHAR(20)     NOT NULL
                    CHECK (vai_tro IN ('CUSTOMER','STAFF','ADMIN')),
    dang_hoat_dong       BIT             NOT NULL DEFAULT 1,
    ngay_tao      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== 2. PETS ==============
CREATE TABLE dbo.ThuCung (
    ma_thu_cung          INT IDENTITY(1,1) CONSTRAINT PK_ThuCung PRIMARY KEY,
    ma_chu_so_huu        INT             NOT NULL CONSTRAINT FK_ThuCung_ma_chu_so_huu REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    ten            NVARCHAR(100)   NOT NULL,
    loai_thu_cung         NVARCHAR(50)    NOT NULL,   -- chó, mèo, ...
    giong           NVARCHAR(100),
    can_nang_kg       DECIMAL(5,2) CHECK (can_nang_kg > 0),
    ngay_sinh      DATE,
    ghi_chu_suc_khoe   NVARCHAR(MAX),              -- lịch sử khám tóm tắt
    ngay_tao      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== 3. SERVICES ==============
CREATE TABLE dbo.DichVu (
    ma_dich_vu      INT IDENTITY(1,1) CONSTRAINT PK_DichVu PRIMARY KEY,
    ten            NVARCHAR(100)   NOT NULL,
    mo_ta     NVARCHAR(500),
    nhom_dich_vu        VARCHAR(20)     NOT NULL
                    CHECK (nhom_dich_vu IN ('GROOMING','MEDICAL','VACCINATION','BOARDING','OTHER')),
    thoi_luong_phut INT            NOT NULL DEFAULT 30 CHECK (thoi_luong_phut > 0),  -- không dùng cho BOARDING
    gia           DECIMAL(10,2)   NOT NULL CHECK (gia >= 0),
    dang_hoat_dong       BIT             NOT NULL DEFAULT 1
);

-- ============== 4. COMBOS (gói nhiều dịch vụ) ==============
CREATE TABLE dbo.GoiDichVu (
    ma_goi_dich_vu        INT IDENTITY(1,1) CONSTRAINT PK_GoiDichVu PRIMARY KEY,
    ten            NVARCHAR(100)   NOT NULL,
    mo_ta     NVARCHAR(500),
    gia           DECIMAL(10,2)   NOT NULL CHECK (gia >= 0),   -- giá gói (thường rẻ hơn tổng lẻ)
    dang_hoat_dong       BIT             NOT NULL DEFAULT 1
);

CREATE TABLE dbo.ChiTietGoiDichVu (
    ma_goi_dich_vu        INT             NOT NULL CONSTRAINT FK_ChiTietGoiDichVu_ma_goi_dich_vu REFERENCES dbo.GoiDichVu(ma_goi_dich_vu),
    ma_dich_vu      INT             NOT NULL CONSTRAINT FK_ChiTietGoiDichVu_ma_dich_vu REFERENCES dbo.DichVu(ma_dich_vu),
    CONSTRAINT PK_ChiTietGoiDichVu PRIMARY KEY (ma_goi_dich_vu, ma_dich_vu)
);

-- ============== 5. STAFF SKILLS (many-to-many) ==============
CREATE TABLE dbo.KyNangNhanVien (
    ma_nhan_vien        INT             NOT NULL CONSTRAINT FK_KyNangNhanVien_ma_nhan_vien REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    ma_dich_vu      INT             NOT NULL CONSTRAINT FK_KyNangNhanVien_ma_dich_vu REFERENCES dbo.DichVu(ma_dich_vu),
    CONSTRAINT PK_KyNangNhanVien PRIMARY KEY (ma_nhan_vien, ma_dich_vu)
);

-- ============== 6. SHIFTS (ca làm việc) ==============
CREATE TABLE dbo.CaLamViec (
    ma_ca        INT IDENTITY(1,1) CONSTRAINT PK_CaLamViec PRIMARY KEY,
    ma_nhan_vien        INT             NOT NULL CONSTRAINT FK_CaLamViec_ma_nhan_vien REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    ngay_lam_viec       DATE            NOT NULL,
    gio_bat_dau      TIME            NOT NULL,
    gio_ket_thuc        TIME            NOT NULL,
    CONSTRAINT CK_Shift_Time CHECK (gio_bat_dau < gio_ket_thuc)
);

-- ============== 7. BUSINESS HOURS ==============
CREATE TABLE dbo.GioMoCua (
    thu_trong_tuan     TINYINT         CONSTRAINT PK_GioMoCua PRIMARY KEY CHECK (thu_trong_tuan BETWEEN 0 AND 6),  -- 0=CN ... 6=Thứ 7
    gio_mo_cua       TIME,
    gio_dong_cua      TIME,
    da_dong_cua       BIT             NOT NULL DEFAULT 0,
    CONSTRAINT CK_BusinessHours_Time CHECK (
        (da_dong_cua = 1 AND gio_mo_cua IS NULL AND gio_dong_cua IS NULL) OR
        (da_dong_cua = 0 AND gio_mo_cua IS NOT NULL AND gio_dong_cua IS NOT NULL AND gio_mo_cua < gio_dong_cua))
);

-- ============== 8. ROOMS (cho boarding) ==============
CREATE TABLE dbo.PhongLuuTru (
    ma_phong         INT IDENTITY(1,1) CONSTRAINT PK_PhongLuuTru PRIMARY KEY,
    ky_hieu_phong       NVARCHAR(20)    NOT NULL CONSTRAINT UQ_PhongLuuTru_ky_hieu_phong UNIQUE,
    loai_phong       NVARCHAR(50),               -- size/loài phù hợp
    gia_moi_ngay      DECIMAL(10,2)   NOT NULL CHECK (gia_moi_ngay >= 0),
    trang_thai          VARCHAR(20)     NOT NULL DEFAULT 'AVAILABLE'
                    CHECK (trang_thai IN ('AVAILABLE','OCCUPIED','MAINTENANCE'))
);

-- ============== 9. APPOINTMENTS (bảng gốc) ==============
CREATE TABLE dbo.LichHen (
    ma_lich_hen  INT IDENTITY(1,1) CONSTRAINT PK_LichHen PRIMARY KEY,
    ma_khach_hang     INT             NOT NULL CONSTRAINT FK_LichHen_ma_khach_hang REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    ma_thu_cung          INT             NOT NULL CONSTRAINT FK_LichHen_ma_thu_cung REFERENCES dbo.ThuCung(ma_thu_cung),
    loai_lich_hen VARCHAR(10)    NOT NULL
                    CHECK (loai_lich_hen IN ('SERVICE','BOARDING')),
    ma_goi_dich_vu        INT             NULL CONSTRAINT FK_LichHen_ma_goi_dich_vu REFERENCES dbo.GoiDichVu(ma_goi_dich_vu),  -- NULL nếu đặt lẻ, không qua combo
    trang_thai          VARCHAR(20)     NOT NULL DEFAULT 'DRAFT'
                    CHECK (trang_thai IN ('DRAFT','PENDING','CONFIRMED','CHECKED_IN',
                                       'IN_PROGRESS','COMPLETED','CANCELLED','NO_SHOW')),
    ly_do_huy   NVARCHAR(255),
    ngay_tao      DATETIME2       NOT NULL DEFAULT SYSDATETIME(),
    cap_nhat_luc      DATETIME2       NOT NULL DEFAULT SYSDATETIME(),
    tien_tam_tinh DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (tien_tam_tinh >= 0),
    gia_goi_khi_dat DECIMAL(10,2) NULL CHECK (gia_goi_khi_dat >= 0),
    tien_dieu_chinh DECIMAL(12,2) NOT NULL DEFAULT 0 CHECK (tien_dieu_chinh >= 0),
    tong_tien AS CONVERT(DECIMAL(12,2), tien_tam_tinh + tien_dieu_chinh) PERSISTED,
    CONSTRAINT CK_Appointments_Combo CHECK (
       (ma_goi_dich_vu IS NULL AND gia_goi_khi_dat IS NULL) OR
       (ma_goi_dich_vu IS NOT NULL AND gia_goi_khi_dat IS NOT NULL AND loai_lich_hen = 'SERVICE')),
    CONSTRAINT CK_Appointments_CancelReason CHECK (
       trang_thai <> 'CANCELLED' OR (ly_do_huy IS NOT NULL AND LEN(LTRIM(RTRIM(ly_do_huy))) > 0)),
    CONSTRAINT UQ_LichHen_KhachHang UNIQUE (ma_lich_hen, ma_khach_hang)
);

-- ============== 10. APPOINTMENT SERVICES (1 lịch hẹn - nhiều dịch vụ) ==============
-- Mỗi dòng = 1 dịch vụ trong lịch hẹn, có thể khác nhân viên/khung giờ nhau.
CREATE TABLE dbo.ChiTietLichHen (
    ma_lich_hen  INT             NOT NULL CONSTRAINT FK_ChiTietLichHen_ma_lich_hen REFERENCES dbo.LichHen(ma_lich_hen),
    ma_dich_vu      INT             NOT NULL CONSTRAINT FK_ChiTietLichHen_ma_dich_vu REFERENCES dbo.DichVu(ma_dich_vu),
    ma_nhan_vien        INT             NOT NULL CONSTRAINT FK_ChiTietLichHen_ma_nhan_vien REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    bat_dau_du_kien DATETIME2       NOT NULL,
    ket_thuc_du_kien   DATETIME2       NOT NULL,
    gia_khi_dat DECIMAL(10,2)  NOT NULL CHECK (gia_khi_dat >= 0),   -- giá tại thời điểm đặt (phòng khi giá dịch vụ đổi sau này)
    trang_thai_chi_tiet     VARCHAR(20)     NOT NULL DEFAULT 'PENDING'
                    CHECK (trang_thai_chi_tiet IN ('PENDING','IN_PROGRESS','COMPLETED','CANCELLED')),
    CONSTRAINT PK_ChiTietLichHen PRIMARY KEY (ma_lich_hen, ma_dich_vu),
    CONSTRAINT CK_AppointmentServices_Time CHECK (bat_dau_du_kien < ket_thuc_du_kien),
    CONSTRAINT FK_ChiTietLichHen_KyNangNhanVien FOREIGN KEY (ma_nhan_vien, ma_dich_vu)
        REFERENCES dbo.KyNangNhanVien(ma_nhan_vien, ma_dich_vu)
);

-- ============== 11. BOARDING DETAILS (1-1, khi loai=BOARDING) ==============
CREATE TABLE dbo.BoardingDetails (
    ma_lich_hen  INT             CONSTRAINT PK_BoardingDetails PRIMARY KEY CONSTRAINT FK_BoardingDetails_ma_lich_hen REFERENCES dbo.LichHen(ma_lich_hen),
    ma_phong         INT             NOT NULL CONSTRAINT FK_BoardingDetails_ma_phong REFERENCES dbo.PhongLuuTru(ma_phong),
    ngay_nhan_phong   DATE            NOT NULL,
    ngay_tra_phong  DATE            NOT NULL,
    gia_moi_ngay_khi_dat DECIMAL(10,2) NOT NULL CHECK (gia_moi_ngay_khi_dat >= 0),
    nhan_phong_thuc_te DATETIME2,
    tra_phong_thuc_te DATETIME2,
    CONSTRAINT CK_Boarding_Actual CHECK (tra_phong_thuc_te IS NULL OR
        (nhan_phong_thuc_te IS NOT NULL AND nhan_phong_thuc_te < tra_phong_thuc_te)),
    CONSTRAINT CK_Boarding_Date CHECK (ngay_nhan_phong < ngay_tra_phong)
);

-- ============== 12. PAYMENTS ==============
-- Multiple immutable charge/refund attempts per appointment; settlement limits enforced below.
CREATE TABLE dbo.ThanhToan (
    ma_thanh_toan      INT IDENTITY(1,1) CONSTRAINT PK_ThanhToan PRIMARY KEY,
    ma_lich_hen  INT             NOT NULL CONSTRAINT FK_ThanhToan_ma_lich_hen REFERENCES dbo.LichHen(ma_lich_hen),
    so_tien          DECIMAL(12,2)   NOT NULL CHECK (so_tien > 0),
    phuong_thuc          VARCHAR(10)     NOT NULL CHECK (phuong_thuc IN ('CASH','ONLINE')),
    trang_thai          VARCHAR(10)     NOT NULL DEFAULT 'PENDING'
                    CHECK (trang_thai IN ('PENDING','PAID','FAILED')),
    ma_tham_chieu_giao_dich NVARCHAR(100),              -- mã giao dịch cổng thanh toán
    thanh_toan_luc         DATETIME2,
    khoa_thanh_toan UNIQUEIDENTIFIER NOT NULL DEFAULT NEWID() CONSTRAINT UQ_ThanhToan_khoa_thanh_toan UNIQUE,
    loai_thanh_toan VARCHAR(6) NOT NULL DEFAULT 'CHARGE' CHECK (loai_thanh_toan IN ('CHARGE','REFUND')),
    ma_thanh_toan_goc INT NULL CONSTRAINT FK_ThanhToan_ma_thanh_toan_goc REFERENCES dbo.ThanhToan(ma_thanh_toan),
    CONSTRAINT CK_Payments_Refund CHECK (
        (loai_thanh_toan = 'CHARGE' AND ma_thanh_toan_goc IS NULL) OR
        (loai_thanh_toan = 'REFUND' AND ma_thanh_toan_goc IS NOT NULL)),
    CONSTRAINT CK_Payments_PaidAt CHECK (
        (trang_thai = 'PAID' AND thanh_toan_luc IS NOT NULL) OR (trang_thai <> 'PAID' AND thanh_toan_luc IS NULL)),
    CONSTRAINT CK_Payments_OnlineRef CHECK (
        phuong_thuc <> 'ONLINE' OR (ma_tham_chieu_giao_dich IS NOT NULL AND LEN(LTRIM(RTRIM(ma_tham_chieu_giao_dich))) > 0))
);

-- ============== 13. REVIEWS ==============
CREATE TABLE dbo.Reviews (
    ma_danh_gia       INT IDENTITY(1,1) CONSTRAINT PK_Reviews PRIMARY KEY,
    ma_lich_hen  INT             NOT NULL CONSTRAINT FK_Reviews_ma_lich_hen REFERENCES dbo.LichHen(ma_lich_hen) CONSTRAINT UQ_Reviews_ma_lich_hen UNIQUE,
    ma_khach_hang     INT             NOT NULL CONSTRAINT FK_Reviews_ma_khach_hang REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    CONSTRAINT FK_Reviews_LichHen_KhachHang FOREIGN KEY (ma_lich_hen, ma_khach_hang)
        REFERENCES dbo.LichHen(ma_lich_hen, ma_khach_hang),
    diem_danh_gia          TINYINT         NOT NULL CHECK (diem_danh_gia BETWEEN 1 AND 5),
    nhan_xet         NVARCHAR(1000),
    ngay_tao      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== 14. NOTIFICATIONS ==============
CREATE TABLE dbo.ThongBao (
    ma_thong_bao INT IDENTITY(1,1) CONSTRAINT PK_ThongBao PRIMARY KEY,
    ma_tai_khoan         INT             NOT NULL CONSTRAINT FK_ThongBao_ma_tai_khoan REFERENCES dbo.TaiKhoan(ma_tai_khoan),
    ma_lich_hen  INT             NULL CONSTRAINT FK_ThongBao_ma_lich_hen REFERENCES dbo.LichHen(ma_lich_hen),
    loai            VARCHAR(20)     NOT NULL
                    CHECK (loai IN ('REMINDER','CONFIRMATION','CANCELLATION','OTHER')),
    kenh         VARCHAR(10)     NOT NULL CHECK (kenh IN ('EMAIL','SMS','PUSH')),
    noi_dung         NVARCHAR(500),
    trang_thai          VARCHAR(10)     NOT NULL DEFAULT 'PENDING'
                    CHECK (trang_thai IN ('PENDING','SENT','FAILED')),
    ngay_tao      DATETIME2       NOT NULL DEFAULT SYSDATETIME()
);

-- ============== INDEXES GỢI Ý ==============
CREATE INDEX IX_Pets_Owner ON dbo.ThuCung(ma_chu_so_huu);
CREATE INDEX IX_Appointments_Customer ON dbo.LichHen(ma_khach_hang);
CREATE INDEX IX_Appointments_Status ON dbo.LichHen(trang_thai);
CREATE INDEX IX_ApptServices_Staff_Time ON dbo.ChiTietLichHen(ma_nhan_vien, bat_dau_du_kien);
CREATE INDEX IX_ApptServices_Appointment ON dbo.ChiTietLichHen(ma_lich_hen);
CREATE INDEX IX_Shifts_Staff_Date ON dbo.CaLamViec(ma_nhan_vien, ngay_lam_viec);
CREATE INDEX IX_Boarding_Room_Date ON dbo.BoardingDetails(ma_phong, ngay_nhan_phong, ngay_tra_phong);

ALTER TABLE dbo.ThuCung ADD CONSTRAINT UQ_ThuCung_ChuSoHuu UNIQUE(ma_thu_cung, ma_chu_so_huu);
ALTER TABLE dbo.LichHen ADD CONSTRAINT FK_LichHen_ThuCung_ChuSoHuu
    FOREIGN KEY(ma_thu_cung, ma_khach_hang) REFERENCES dbo.ThuCung(ma_thu_cung, ma_chu_so_huu);
CREATE UNIQUE INDEX UX_Payments_TransactionRef ON dbo.ThanhToan(ma_tham_chieu_giao_dich) WHERE ma_tham_chieu_giao_dich IS NOT NULL;
CREATE INDEX IX_Payments_Appointment ON dbo.ThanhToan(ma_lich_hen, loai_thanh_toan, trang_thai);
CREATE INDEX IX_Appointments_Pet ON dbo.LichHen(ma_thu_cung, trang_thai);
GO
CREATE TYPE dbo.ServiceBookingItems AS TABLE (
    service_id INT NOT NULL PRIMARY KEY,
    staff_id INT NOT NULL,
    scheduled_start DATETIME2 NOT NULL,
    scheduled_end DATETIME2 NOT NULL,
    CHECK (scheduled_start < scheduled_end)
);
GO
CREATE PROCEDURE dbo.AcquirePetCareLock
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @result INT;
    EXEC @result = sys.sp_getapplock @Resource = N'PetCare:integrity:v2',
        @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = 10000;
    IF @result < 0 THROW 51001, 'Booking is busy. Retry the entire transaction.', 1;
END;
GO
-- One shared validator also runs after master-data edits, not only child inserts.
-- Coarse locking is intentional for a small deployment; no external calls in these transactions.
CREATE PROCEDURE dbo.AssertPetCareIntegrity
AS
BEGIN
    SET NOCOUNT ON;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    EXEC dbo.AcquirePetCareLock;

    IF EXISTS (SELECT 1 FROM dbo.ThuCung p JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=p.ma_chu_so_huu WHERE u.vai_tro <> 'CUSTOMER')
        THROW 51002, 'Pet owner must have CUSTOMER vai_tro.', 1;
    IF EXISTS (SELECT 1 FROM dbo.KyNangNhanVien s JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=s.ma_nhan_vien WHERE u.vai_tro <> 'STAFF')
       OR EXISTS (SELECT 1 FROM dbo.CaLamViec s JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=s.ma_nhan_vien WHERE u.vai_tro <> 'STAFF')
        THROW 51003, 'Skills and shifts require STAFF vai_tro.', 1;
    IF EXISTS (SELECT 1 FROM dbo.CaLamViec a JOIN dbo.CaLamViec b ON a.ma_nhan_vien=b.ma_nhan_vien
        AND a.ngay_lam_viec=b.ngay_lam_viec AND a.ma_ca<b.ma_ca
        AND a.gio_bat_dau<b.gio_ket_thuc AND b.gio_bat_dau<a.gio_ket_thuc)
        THROW 51004, 'Staff shifts overlap.', 1;

    IF EXISTS (SELECT 1 FROM dbo.ChiTietLichHen s JOIN dbo.LichHen a ON a.ma_lich_hen=s.ma_lich_hen
        WHERE a.loai_lich_hen <> 'SERVICE')
       OR EXISTS (SELECT 1 FROM dbo.BoardingDetails b JOIN dbo.LichHen a ON a.ma_lich_hen=b.ma_lich_hen
        WHERE a.loai_lich_hen <> 'BOARDING')
        THROW 51005, 'Detail table does not match appointment loai.', 1;

    IF EXISTS (SELECT 1 FROM dbo.LichHen a WHERE a.trang_thai <> 'DRAFT' AND
        ((a.loai_lich_hen='SERVICE' AND NOT EXISTS
            (SELECT 1 FROM dbo.ChiTietLichHen s WHERE s.ma_lich_hen=a.ma_lich_hen)) OR
         (a.loai_lich_hen='BOARDING' AND NOT EXISTS
            (SELECT 1 FROM dbo.BoardingDetails b WHERE b.ma_lich_hen=a.ma_lich_hen))))
        THROW 51006, 'Published appointment requires its details.', 1;

    IF EXISTS (SELECT 1 FROM dbo.LichHen a WHERE a.trang_thai <> 'DRAFT' AND a.tien_tam_tinh <>
        CASE WHEN a.loai_lich_hen='BOARDING' THEN
            (SELECT CONVERT(DECIMAL(12,2), DATEDIFF(DAY,b.ngay_nhan_phong,b.ngay_tra_phong)*b.gia_moi_ngay_khi_dat)
             FROM dbo.BoardingDetails b WHERE b.ma_lich_hen=a.ma_lich_hen)
        WHEN a.ma_goi_dich_vu IS NOT NULL THEN a.gia_goi_khi_dat
        ELSE (SELECT SUM(s.gia_khi_dat) FROM dbo.ChiTietLichHen s WHERE s.ma_lich_hen=a.ma_lich_hen) END)
        THROW 51007, 'Subtotal must match the immutable booking quote.', 1;

    IF EXISTS (SELECT 1 FROM dbo.LichHen a JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=a.ma_khach_hang
        WHERE a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND u.dang_hoat_dong=0)
        THROW 51008, 'Active appointments require an active customer.', 1;

    IF EXISTS (SELECT 1 FROM dbo.ChiTietLichHen s JOIN dbo.LichHen a ON a.ma_lich_hen=s.ma_lich_hen
        JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=s.ma_nhan_vien
        WHERE a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND s.trang_thai_chi_tiet <> 'CANCELLED' AND
        (u.dang_hoat_dong=0 OR CONVERT(DATE,s.bat_dau_du_kien)<>CONVERT(DATE,s.ket_thuc_du_kien) OR
         NOT EXISTS (SELECT 1 FROM dbo.CaLamViec h WHERE h.ma_nhan_vien=s.ma_nhan_vien
             AND h.ngay_lam_viec=CONVERT(DATE,s.bat_dau_du_kien)
             AND h.gio_bat_dau<=CONVERT(TIME,s.bat_dau_du_kien) AND h.gio_ket_thuc>=CONVERT(TIME,s.ket_thuc_du_kien)) OR
         NOT EXISTS (SELECT 1 FROM dbo.GioMoCua h
             WHERE h.thu_trong_tuan=((DATEDIFF(DAY,CONVERT(DATE,'19000107',112),CONVERT(DATE,s.bat_dau_du_kien))%7)+7)%7
             AND h.da_dong_cua=0 AND h.gio_mo_cua<=CONVERT(TIME,s.bat_dau_du_kien)
             AND h.gio_dong_cua>=CONVERT(TIME,s.ket_thuc_du_kien))))
        THROW 51009, 'Service must fit an active staff shift and business hours on one day.', 1;

    IF EXISTS (SELECT 1 FROM dbo.ChiTietLichHen x JOIN dbo.LichHen ax ON ax.ma_lich_hen=x.ma_lich_hen
        JOIN dbo.ChiTietLichHen y ON
          (x.ma_lich_hen<y.ma_lich_hen OR (x.ma_lich_hen=y.ma_lich_hen AND x.ma_dich_vu<y.ma_dich_vu))
          AND x.bat_dau_du_kien<y.ket_thuc_du_kien AND y.bat_dau_du_kien<x.ket_thuc_du_kien
        JOIN dbo.LichHen ay ON ay.ma_lich_hen=y.ma_lich_hen
        WHERE ax.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND ay.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND x.trang_thai_chi_tiet<>'CANCELLED' AND y.trang_thai_chi_tiet<>'CANCELLED'
          AND (x.ma_nhan_vien=y.ma_nhan_vien OR ax.ma_thu_cung=ay.ma_thu_cung))
        THROW 51010, 'Staff or pet already has an overlapping service.', 1;

    IF EXISTS (SELECT 1 FROM dbo.BoardingDetails b JOIN dbo.LichHen a ON a.ma_lich_hen=b.ma_lich_hen
        JOIN dbo.PhongLuuTru r ON r.ma_phong=b.ma_phong
        WHERE a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND r.trang_thai='MAINTENANCE')
        THROW 51011, 'Room under maintenance has an active booking.', 1;
    IF EXISTS (SELECT 1 FROM dbo.BoardingDetails x JOIN dbo.LichHen ax ON ax.ma_lich_hen=x.ma_lich_hen
        JOIN dbo.BoardingDetails y ON x.ma_lich_hen<y.ma_lich_hen
          AND x.ngay_nhan_phong<y.ngay_tra_phong AND y.ngay_nhan_phong<x.ngay_tra_phong
        JOIN dbo.LichHen ay ON ay.ma_lich_hen=y.ma_lich_hen
        WHERE ax.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND ay.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND (x.ma_phong=y.ma_phong OR ax.ma_thu_cung=ay.ma_thu_cung))
        THROW 51012, 'Room or pet already has an overlapping stay.', 1;
    IF EXISTS (SELECT 1 FROM dbo.BoardingDetails b JOIN dbo.LichHen ab ON ab.ma_lich_hen=b.ma_lich_hen
        JOIN dbo.LichHen a ON a.ma_thu_cung=ab.ma_thu_cung
        JOIN dbo.ChiTietLichHen s ON s.ma_lich_hen=a.ma_lich_hen
        WHERE ab.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS') AND s.trang_thai_chi_tiet<>'CANCELLED'
          AND s.bat_dau_du_kien<CONVERT(DATETIME2,b.ngay_tra_phong)
          AND s.ket_thuc_du_kien>CONVERT(DATETIME2,b.ngay_nhan_phong))
        THROW 51013, 'Pet has overlapping service and boarding appointments.', 1;

    IF EXISTS (SELECT 1 FROM dbo.LichHen a WHERE a.trang_thai='COMPLETED' AND
         ((a.loai_lich_hen='SERVICE' AND EXISTS (SELECT 1 FROM dbo.ChiTietLichHen s
             WHERE s.ma_lich_hen=a.ma_lich_hen AND s.trang_thai_chi_tiet NOT IN ('COMPLETED','CANCELLED'))) OR
          (a.loai_lich_hen='BOARDING' AND EXISTS (SELECT 1 FROM dbo.BoardingDetails b
             WHERE b.ma_lich_hen=a.ma_lich_hen AND (b.nhan_phong_thuc_te IS NULL OR b.tra_phong_thuc_te IS NULL)))))
        THROW 51014, 'Complete service lines or record boarding check-out first.', 1;
    IF EXISTS (SELECT 1 FROM dbo.Reviews r JOIN dbo.LichHen a ON a.ma_lich_hen=r.ma_lich_hen
        WHERE a.trang_thai<>'COMPLETED')
        THROW 51015, 'Only completed appointments can be reviewed.', 1;

    IF EXISTS (SELECT 1 FROM dbo.ThanhToan p JOIN dbo.LichHen a ON a.ma_lich_hen=p.ma_lich_hen
        WHERE p.loai_thanh_toan='CHARGE' AND a.trang_thai='DRAFT')
        THROW 51016, 'Cannot charge a draft appointment.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ThanhToan p LEFT JOIN dbo.ThanhToan original ON original.ma_thanh_toan=p.ma_thanh_toan_goc
        WHERE p.loai_thanh_toan='REFUND' AND
        (original.ma_thanh_toan IS NULL OR original.loai_thanh_toan<>'CHARGE' OR original.trang_thai<>'PAID'
         OR original.ma_lich_hen<>p.ma_lich_hen OR original.phuong_thuc<>p.phuong_thuc OR p.so_tien>original.so_tien))
        THROW 51017, 'Refund must reference a paid charge of the same appointment and phuong_thuc.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ThanhToan p JOIN dbo.LichHen a ON a.ma_lich_hen=p.ma_lich_hen
        WHERE p.loai_thanh_toan='CHARGE' AND p.trang_thai IN ('PENDING','PAID')
        GROUP BY p.ma_lich_hen,a.tong_tien HAVING SUM(p.so_tien)>a.tong_tien)
        THROW 51018, 'Reserved or captured charges exceed the appointment total.', 1;
    IF EXISTS (SELECT 1 FROM dbo.ThanhToan r JOIN dbo.ThanhToan p ON p.ma_thanh_toan=r.ma_thanh_toan_goc
        WHERE r.loai_thanh_toan='REFUND' AND r.trang_thai IN ('PENDING','PAID')
        GROUP BY r.ma_thanh_toan_goc,p.so_tien HAVING SUM(r.so_tien)>p.so_tien)
        THROW 51019, 'Reserved or settled refunds exceed the original captured charge.', 1;
END;
GO
CREATE TRIGGER dbo.TR_Appointments_Integrity ON dbo.LichHen AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRIGGER_NESTLEVEL(OBJECT_ID('dbo.TR_Appointments_Integrity'),'AFTER','DML')>1 RETURN;
    IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.ma_lich_hen=d.ma_lich_hen
        WHERE i.ma_lich_hen IS NULL AND d.trang_thai<>'DRAFT')
        THROW 51020, 'Published appointments cannot be deleted.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ma_lich_hen=i.ma_lich_hen
        WHERE d.trang_thai<>'DRAFT' AND (i.ma_khach_hang<>d.ma_khach_hang OR i.ma_thu_cung<>d.ma_thu_cung
        OR i.loai_lich_hen<>d.loai_lich_hen OR ISNULL(i.ma_goi_dich_vu,-1)<>ISNULL(d.ma_goi_dich_vu,-1)
        OR ISNULL(i.gia_goi_khi_dat,-1)<>ISNULL(d.gia_goi_khi_dat,-1)
        OR i.tien_tam_tinh<>d.tien_tam_tinh OR i.tien_dieu_chinh<>d.tien_dieu_chinh))
        THROW 51021, 'Published booking identity and quote are immutable; cancel and rebook.', 1;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ma_lich_hen=i.ma_lich_hen
        WHERE i.trang_thai<>d.trang_thai AND NOT (
            (d.trang_thai='DRAFT' AND i.trang_thai='PENDING') OR
            (d.trang_thai='PENDING' AND i.trang_thai IN ('CONFIRMED','CANCELLED','NO_SHOW')) OR
            (d.trang_thai='CONFIRMED' AND i.trang_thai IN ('CHECKED_IN','CANCELLED','NO_SHOW')) OR
            (d.trang_thai='CHECKED_IN' AND i.trang_thai IN ('IN_PROGRESS','COMPLETED','CANCELLED')) OR
            (d.trang_thai='IN_PROGRESS' AND i.trang_thai IN ('COMPLETED','CANCELLED'))))
        THROW 51022, 'Invalid appointment trang_thai transition.', 1;
    -- Check membership once when the quote is frozen. Later catalog changes do not rewrite history.
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ma_lich_hen=i.ma_lich_hen
        WHERE d.trang_thai='DRAFT' AND i.trang_thai='PENDING' AND i.ma_goi_dich_vu IS NOT NULL AND
        (EXISTS (SELECT cs.ma_dich_vu FROM dbo.ChiTietGoiDichVu cs WHERE cs.ma_goi_dich_vu=i.ma_goi_dich_vu
                 EXCEPT SELECT s.ma_dich_vu FROM dbo.ChiTietLichHen s WHERE s.ma_lich_hen=i.ma_lich_hen)
         OR EXISTS (SELECT s.ma_dich_vu FROM dbo.ChiTietLichHen s WHERE s.ma_lich_hen=i.ma_lich_hen
                    EXCEPT SELECT cs.ma_dich_vu FROM dbo.ChiTietGoiDichVu cs WHERE cs.ma_goi_dich_vu=i.ma_goi_dich_vu)))
        THROW 51023, 'Booked service set must exactly match the combo.', 1;
    EXEC dbo.AssertPetCareIntegrity;
    UPDATE a SET cap_nhat_luc=SYSDATETIME() FROM dbo.LichHen a JOIN inserted i ON i.ma_lich_hen=a.ma_lich_hen;
END;
GO
CREATE TRIGGER dbo.TR_AppointmentServices_Integrity ON dbo.ChiTietLichHen AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d
        ON d.ma_lich_hen=i.ma_lich_hen AND d.ma_dich_vu=i.ma_dich_vu
        JOIN dbo.LichHen a ON a.ma_lich_hen=i.ma_lich_hen
        WHERE a.trang_thai<>'DRAFT' AND (d.ma_lich_hen IS NULL OR i.ma_nhan_vien<>d.ma_nhan_vien
        OR i.bat_dau_du_kien<>d.bat_dau_du_kien OR i.ket_thuc_du_kien<>d.ket_thuc_du_kien OR i.gia_khi_dat<>d.gia_khi_dat))
       OR EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i
        ON d.ma_lich_hen=i.ma_lich_hen AND d.ma_dich_vu=i.ma_dich_vu
        JOIN dbo.LichHen a ON a.ma_lich_hen=d.ma_lich_hen
        WHERE a.trang_thai<>'DRAFT' AND i.ma_lich_hen IS NULL)
        THROW 51024, 'Published service identity, time and gia cannot change.', 1;
    EXEC dbo.AssertPetCareIntegrity;
    UPDATE a SET cap_nhat_luc=SYSDATETIME() FROM dbo.LichHen a WHERE a.ma_lich_hen IN
        (SELECT ma_lich_hen FROM inserted UNION SELECT ma_lich_hen FROM deleted);
END;
GO
CREATE TRIGGER dbo.TR_BoardingDetails_Integrity ON dbo.BoardingDetails AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN deleted d ON d.ma_lich_hen=i.ma_lich_hen
        JOIN dbo.LichHen a ON a.ma_lich_hen=i.ma_lich_hen WHERE a.trang_thai<>'DRAFT' AND
        (d.ma_lich_hen IS NULL OR i.ma_phong<>d.ma_phong OR i.ngay_nhan_phong<>d.ngay_nhan_phong
         OR i.ngay_tra_phong<>d.ngay_tra_phong OR i.gia_moi_ngay_khi_dat<>d.gia_moi_ngay_khi_dat))
       OR EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.ma_lich_hen=d.ma_lich_hen
        JOIN dbo.LichHen a ON a.ma_lich_hen=d.ma_lich_hen
        WHERE a.trang_thai<>'DRAFT' AND i.ma_lich_hen IS NULL)
        THROW 51025, 'Published room, dates and rate cannot change.', 1;
    EXEC dbo.AssertPetCareIntegrity;
    UPDATE a SET cap_nhat_luc=SYSDATETIME() FROM dbo.LichHen a WHERE a.ma_lich_hen IN
        (SELECT ma_lich_hen FROM inserted UNION SELECT ma_lich_hen FROM deleted);
END;
GO
CREATE TRIGGER dbo.TR_Payments_Integrity ON dbo.ThanhToan AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted d LEFT JOIN inserted i ON i.ma_thanh_toan=d.ma_thanh_toan
        WHERE i.ma_thanh_toan IS NULL OR i.ma_lich_hen<>d.ma_lich_hen OR i.so_tien<>d.so_tien
        OR i.phuong_thuc<>d.phuong_thuc OR i.khoa_thanh_toan<>d.khoa_thanh_toan OR i.loai_thanh_toan<>d.loai_thanh_toan
        OR ISNULL(i.ma_thanh_toan_goc,-1)<>ISNULL(d.ma_thanh_toan_goc,-1)
        OR ISNULL(i.ma_tham_chieu_giao_dich,N'')<>ISNULL(d.ma_tham_chieu_giao_dich,N'')
        OR (d.trang_thai<>'PENDING' AND i.trang_thai<>d.trang_thai)
        OR (d.thanh_toan_luc IS NOT NULL AND (i.thanh_toan_luc IS NULL OR i.thanh_toan_luc<>d.thanh_toan_luc)))
        THROW 51026, 'Payment identity is immutable; settled/failed attempts cannot be rewritten.', 1;
    EXEC dbo.AssertPetCareIntegrity;
END;
GO
-- Master-data changes must not invalidate existing active appointments.
DECLARE @table SYSNAME, @ddl NVARCHAR(MAX);
DECLARE validation_tables CURSOR LOCAL FAST_FORWARD FOR
    SELECT ten FROM (VALUES ('TaiKhoan'),('ThuCung'),('KyNangNhanVien'),('CaLamViec'),('GioMoCua'),('PhongLuuTru'),('Reviews')) t(ten);
OPEN validation_tables;
FETCH NEXT FROM validation_tables INTO @table;
WHILE @@FETCH_STATUS=0
BEGIN
    SET @ddl=N'CREATE TRIGGER dbo.'+QUOTENAME('TR_'+@table+'_Integrity')+N' ON dbo.'+QUOTENAME(@table)+
        N' AFTER INSERT,UPDATE,DELETE AS BEGIN SET NOCOUNT ON; EXEC dbo.AssertPetCareIntegrity; END;';
    EXEC sys.sp_executesql @ddl;
    FETCH NEXT FROM validation_tables INTO @table;
END;
CLOSE validation_tables;
DEALLOCATE validation_tables;
GO

CREATE PROCEDURE dbo.BookServiceAppointment
    @customer_id INT,
    @pet_id INT,
    @items dbo.ServiceBookingItems READONLY,
    @combo_id INT = NULL,
    @appointment_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SET @appointment_id=NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF NOT EXISTS (SELECT 1 FROM @items) OR (SELECT COUNT(*) FROM @items)>100
            THROW 51030, 'Supply between 1 and 100 distinct services.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ThuCung p JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=p.ma_chu_so_huu
            WHERE p.ma_thu_cung=@pet_id AND p.ma_chu_so_huu=@customer_id AND u.vai_tro='CUSTOMER' AND u.dang_hoat_dong=1)
            THROW 51031, 'Pet must belong to an active customer.', 1;
        IF EXISTS (SELECT 1 FROM @items i LEFT JOIN dbo.DichVu s ON s.ma_dich_vu=i.service_id
            LEFT JOIN dbo.KyNangNhanVien k ON k.ma_dich_vu=i.service_id AND k.ma_nhan_vien=i.staff_id
            LEFT JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=i.staff_id
            WHERE s.ma_dich_vu IS NULL OR s.dang_hoat_dong=0 OR s.nhom_dich_vu='BOARDING' OR k.ma_nhan_vien IS NULL
                OR u.vai_tro<>'STAFF' OR u.dang_hoat_dong=0
                OR i.scheduled_end<>DATEADD(MINUTE,s.thoi_luong_phut,i.scheduled_start))
            THROW 51032, 'Invalid service, staff skill or configured service duration.', 1;
        DECLARE @combo_price DECIMAL(10,2)=NULL, @subtotal DECIMAL(12,2);
        IF @combo_id IS NOT NULL
        BEGIN
            SELECT @combo_price=gia FROM dbo.GoiDichVu WHERE ma_goi_dich_vu=@combo_id AND dang_hoat_dong=1;
            IF @combo_price IS NULL THROW 51033, 'Combo is missing or inactive.', 1;
            IF EXISTS (SELECT ma_dich_vu FROM dbo.ChiTietGoiDichVu WHERE ma_goi_dich_vu=@combo_id EXCEPT SELECT service_id FROM @items)
                OR EXISTS (SELECT service_id FROM @items EXCEPT SELECT ma_dich_vu FROM dbo.ChiTietGoiDichVu WHERE ma_goi_dich_vu=@combo_id)
                THROW 51023, 'Booked service set must exactly match the combo.', 1;
            SET @subtotal=@combo_price;
        END
        ELSE
            SELECT @subtotal=SUM(CONVERT(DECIMAL(12,2),s.gia)) FROM @items i JOIN dbo.DichVu s ON s.ma_dich_vu=i.service_id;
        INSERT dbo.LichHen(ma_khach_hang,ma_thu_cung,loai_lich_hen,ma_goi_dich_vu,trang_thai,tien_tam_tinh,gia_goi_khi_dat)
            VALUES(@customer_id,@pet_id,'SERVICE',@combo_id,'DRAFT',@subtotal,@combo_price);
        SET @appointment_id=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.ChiTietLichHen(ma_lich_hen,ma_dich_vu,ma_nhan_vien,bat_dau_du_kien,ket_thuc_du_kien,gia_khi_dat)
            SELECT @appointment_id,i.service_id,i.staff_id,i.scheduled_start,i.scheduled_end,s.gia
            FROM @items i JOIN dbo.DichVu s ON s.ma_dich_vu=i.service_id;
        UPDATE dbo.LichHen SET trang_thai='PENDING' WHERE ma_lich_hen=@appointment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @appointment_id=NULL;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.BookBoardingAppointment
    @customer_id INT,
    @pet_id INT,
    @room_id INT,
    @check_in_date DATE,
    @check_out_date DATE,
    @appointment_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SET @appointment_id=NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @check_in_date IS NULL OR @check_out_date IS NULL OR @check_in_date>=@check_out_date
            THROW 51034, 'Check-out must be after check-in.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ThuCung p JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=p.ma_chu_so_huu
            WHERE p.ma_thu_cung=@pet_id AND p.ma_chu_so_huu=@customer_id AND u.vai_tro='CUSTOMER' AND u.dang_hoat_dong=1)
            THROW 51031, 'Pet must belong to an active customer.', 1;
        DECLARE @rate DECIMAL(10,2);
        SELECT @rate=gia_moi_ngay FROM dbo.PhongLuuTru WHERE ma_phong=@room_id AND trang_thai<>'MAINTENANCE';
        IF @rate IS NULL THROW 51035, 'Room does not exist or is under maintenance.', 1;
        INSERT dbo.LichHen(ma_khach_hang,ma_thu_cung,loai_lich_hen,trang_thai,tien_tam_tinh)
            VALUES(@customer_id,@pet_id,'BOARDING','DRAFT',CONVERT(DECIMAL(12,2),DATEDIFF(DAY,@check_in_date,@check_out_date)*@rate));
        SET @appointment_id=CONVERT(INT,SCOPE_IDENTITY());
        INSERT dbo.BoardingDetails(ma_lich_hen,ma_phong,ngay_nhan_phong,ngay_tra_phong,gia_moi_ngay_khi_dat)
            VALUES(@appointment_id,@room_id,@check_in_date,@check_out_date,@rate);
        UPDATE dbo.LichHen SET trang_thai='PENDING' WHERE ma_lich_hen=@appointment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @appointment_id=NULL;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.SetAppointmentStatus
    @appointment_id INT,
    @status VARCHAR(20),
    @cancel_reason NVARCHAR(255)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DECLARE @old VARCHAR(20), @type VARCHAR(10), @event_time DATETIME2=SYSDATETIME();
        SELECT @old=trang_thai,@type=loai_lich_hen FROM dbo.LichHen WHERE ma_lich_hen=@appointment_id;
        IF @old IS NULL THROW 51036, 'Appointment does not exist.', 1;
        IF @status IS NULL OR @status NOT IN ('CONFIRMED','CHECKED_IN','IN_PROGRESS','COMPLETED','CANCELLED','NO_SHOW')
            THROW 51022, 'Invalid appointment trang_thai transition.', 1;
        IF @status='CANCELLED' AND NULLIF(LTRIM(RTRIM(@cancel_reason)),N'') IS NULL
            THROW 51037, 'Cancellation reason is required.', 1;
        IF @status=@old BEGIN COMMIT; RETURN; END;
        -- Check before changing child states, in addition to the parent trigger.
        IF NOT ((@old='PENDING' AND @status IN ('CONFIRMED','CANCELLED','NO_SHOW')) OR
            (@old='CONFIRMED' AND @status IN ('CHECKED_IN','CANCELLED','NO_SHOW')) OR
            (@old='CHECKED_IN' AND @status IN ('IN_PROGRESS','COMPLETED','CANCELLED')) OR
            (@old='IN_PROGRESS' AND @status IN ('COMPLETED','CANCELLED')))
            THROW 51022, 'Invalid appointment trang_thai transition.', 1;
        IF @type='SERVICE'
        BEGIN
            IF @status='IN_PROGRESS'
                UPDATE dbo.ChiTietLichHen SET trang_thai_chi_tiet='IN_PROGRESS'
                    WHERE ma_lich_hen=@appointment_id AND trang_thai_chi_tiet='PENDING';
            IF @status='COMPLETED'
                UPDATE dbo.ChiTietLichHen SET trang_thai_chi_tiet='COMPLETED'
                    WHERE ma_lich_hen=@appointment_id AND trang_thai_chi_tiet IN ('PENDING','IN_PROGRESS');
            IF @status IN ('CANCELLED','NO_SHOW')
                UPDATE dbo.ChiTietLichHen SET trang_thai_chi_tiet='CANCELLED'
                    WHERE ma_lich_hen=@appointment_id AND trang_thai_chi_tiet IN ('PENDING','IN_PROGRESS');
        END
        ELSE
        BEGIN
            IF @status='CHECKED_IN'
                UPDATE dbo.BoardingDetails SET nhan_phong_thuc_te=@event_time WHERE ma_lich_hen=@appointment_id;
            IF @status='COMPLETED'
                UPDATE dbo.BoardingDetails SET tra_phong_thuc_te=@event_time WHERE ma_lich_hen=@appointment_id;
        END;
        UPDATE dbo.LichHen SET trang_thai=@status,ly_do_huy=CASE WHEN @status='CANCELLED' THEN @cancel_reason ELSE NULL END
            WHERE ma_lich_hen=@appointment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
-- Payment procedures are granted only to a trusted payment backend vai_tro.
-- They record verified cash/provider outcomes; they do not contact a payment provider.
CREATE PROCEDURE dbo.RecordPayment
    @appointment_id INT,
    @amount DECIMAL(12,2),
    @method VARCHAR(10),
    @payment_key UNIQUEIDENTIFIER,
    @payment_id INT OUTPUT,
    @payment_type VARCHAR(6)='CHARGE',
    @original_payment_id INT=NULL,
    @transaction_ref NVARCHAR(100)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    SET @payment_id=NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @payment_key IS NULL THROW 51038, 'A stable payment idempotency key is required.', 1;
        SELECT @payment_id=ma_thanh_toan FROM dbo.ThanhToan WHERE khoa_thanh_toan=@payment_key;
        IF @payment_id IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.ThanhToan WHERE ma_thanh_toan=@payment_id AND ma_lich_hen=@appointment_id
                AND so_tien=@amount AND phuong_thuc=@method AND loai_thanh_toan=@payment_type
                AND ISNULL(ma_thanh_toan_goc,-1)=ISNULL(@original_payment_id,-1)
                AND ISNULL(ma_tham_chieu_giao_dich,N'')=ISNULL(@transaction_ref,N''))
                THROW 51039, 'Idempotency key was already used for a different payment.', 1;
            COMMIT; RETURN;
        END;
        IF NOT EXISTS (SELECT 1 FROM dbo.LichHen WHERE ma_lich_hen=@appointment_id AND trang_thai<>'DRAFT')
            THROW 51040, 'A published appointment is required.', 1;
        IF @method='ONLINE' AND NULLIF(LTRIM(RTRIM(@transaction_ref)),N'') IS NULL
            THROW 51041, 'Online payments require a provider transaction reference.', 1;
        INSERT dbo.ThanhToan(ma_lich_hen,so_tien,phuong_thuc,khoa_thanh_toan,loai_thanh_toan,ma_thanh_toan_goc,ma_tham_chieu_giao_dich)
            VALUES(@appointment_id,@amount,@method,@payment_key,@payment_type,@original_payment_id,@transaction_ref);
        SET @payment_id=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        SET @payment_id=NULL;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.SetPaymentStatus @payment_id INT,@status VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DECLARE @old VARCHAR(10);
        SELECT @old=trang_thai FROM dbo.ThanhToan WHERE ma_thanh_toan=@payment_id;
        IF @old IS NULL THROW 51042, 'Payment does not exist.', 1;
        IF @status IS NULL OR @status NOT IN ('PAID','FAILED') THROW 51043, 'Invalid payment outcome.', 1;
        IF @old=@status BEGIN COMMIT; RETURN; END;
        IF @old<>'PENDING' THROW 51043, 'Final payment outcomes cannot be changed.', 1;
        UPDATE dbo.ThanhToan SET trang_thai=@status,thanh_toan_luc=CASE WHEN @status='PAID' THEN SYSDATETIME() ELSE NULL END
            WHERE ma_thanh_toan=@payment_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
CREATE PROCEDURE dbo.SubmitReview
    @appointment_id INT,@customer_id INT,@rating TINYINT,@comment NVARCHAR(1000)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF NOT EXISTS (SELECT 1 FROM dbo.LichHen WHERE ma_lich_hen=@appointment_id
            AND ma_khach_hang=@customer_id AND trang_thai='COMPLETED')
            THROW 51044, 'Only the appointment customer may review a completed appointment.', 1;
        INSERT dbo.Reviews(ma_lich_hen,ma_khach_hang,diem_danh_gia,nhan_xet) VALUES(@appointment_id,@customer_id,@rating,@comment);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
-- Empty database roles only; no logins/users are created or assigned automatically.
CREATE ROLE petcare_booking_app AUTHORIZATION dbo;
CREATE ROLE petcare_payment_app AUTHORIZATION dbo;
GRANT SELECT, INSERT, UPDATE ON dbo.TaiKhoan TO petcare_booking_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.ThuCung TO petcare_booking_app;
GRANT SELECT ON dbo.ThanhToan TO petcare_payment_app;
GRANT EXECUTE ON dbo.BookServiceAppointment TO petcare_booking_app;
GRANT EXECUTE ON dbo.BookBoardingAppointment TO petcare_booking_app;
GRANT EXECUTE ON dbo.SetAppointmentStatus TO petcare_booking_app;
GRANT EXECUTE ON dbo.SubmitReview TO petcare_booking_app;
GRANT EXECUTE,REFERENCES ON TYPE::dbo.ServiceBookingItems TO petcare_booking_app;
GRANT EXECUTE ON dbo.RecordPayment TO petcare_payment_app;
GRANT EXECUTE ON dbo.SetPaymentStatus TO petcare_payment_app;
COMMIT;
GO

-- =========================================================
-- PetCare - Account management procedures (admin backend).
-- Incremental migration: safe to re-run on the existing live
-- PetCare database (unlike petcare.sql, which only installs
-- into an empty database).
-- =========================================================
USE [PetCare];
GO

-- Dedicated vai_tro for the account-management (admin) backend connection.
-- Mutations go through procedures only, matching the existing
-- petcare_booking_app / petcare_payment_app pattern.
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_admin_app' AND type = 'R')
    EXEC(N'CREATE ROLE petcare_admin_app AUTHORIZATION dbo;');
GO
DENY INSERT, UPDATE, DELETE ON SCHEMA::dbo TO petcare_admin_app;
GO

CREATE OR ALTER PROCEDURE dbo.FindAccountByIdentifier
    @identifier NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan, ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong, ngay_tao
    FROM dbo.TaiKhoan
    WHERE thu_dien_tu = @identifier OR so_dien_thoai = @identifier;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListAccounts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan, ho_ten, thu_dien_tu, so_dien_thoai, vai_tro, dang_hoat_dong, ngay_tao
    FROM dbo.TaiKhoan
    ORDER BY ma_tai_khoan;
END;
GO

CREATE OR ALTER PROCEDURE dbo.GetAccountById
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan, ho_ten, thu_dien_tu, so_dien_thoai, vai_tro, dang_hoat_dong, ngay_tao
    FROM dbo.TaiKhoan
    WHERE ma_tai_khoan = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.CreateAccount
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @password_hash NVARCHAR(255),
    @role VARCHAR(20),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @user_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu = @email)
            THROW 51050, 'Email already registered.', 1;
        INSERT INTO dbo.TaiKhoan(ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong)
        VALUES (@full_name, @email, @phone, @password_hash, @role, 1);
        SET @user_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @user_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdateAccount
    @user_id INT,
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @role VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id)
            THROW 51051, 'Account does not exist.', 1;
        IF EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE thu_dien_tu = @email AND ma_tai_khoan <> @user_id)
            THROW 51050, 'Email already registered.', 1;
        UPDATE dbo.TaiKhoan
        SET ho_ten = @full_name, thu_dien_tu = @email, so_dien_thoai = @phone, vai_tro = @role
        WHERE ma_tai_khoan = @user_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.SetAccountActive
    @user_id INT,
    @is_active BIT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id)
            THROW 51051, 'Account does not exist.', 1;
        UPDATE dbo.TaiKhoan SET dang_hoat_dong = @is_active WHERE ma_tai_khoan = @user_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.ResetAccountPassword
    @user_id INT,
    @password_hash NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id)
            THROW 51051, 'Account does not exist.', 1;
        UPDATE dbo.TaiKhoan SET mat_khau_bam = @password_hash WHERE ma_tai_khoan = @user_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_admin_app;
GRANT EXECUTE ON dbo.ListAccounts         TO petcare_admin_app;
GRANT EXECUTE ON dbo.GetAccountById       TO petcare_admin_app;
GRANT EXECUTE ON dbo.CreateAccount        TO petcare_admin_app;
GRANT EXECUTE ON dbo.UpdateAccount        TO petcare_admin_app;
GRANT EXECUTE ON dbo.SetAccountActive     TO petcare_admin_app;
GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_admin_app;
GO

-- The app currently connects as a single login (petcare_backend) for every
-- feature, so it also needs this vai_tro to run account management and login.
IF DATABASE_PRINCIPAL_ID(N'petcare_backend') IS NOT NULL AND NOT EXISTS (
    SELECT 1 FROM sys.database_role_members rm
    JOIN sys.database_principals r ON r.principal_id = rm.role_principal_id
    JOIN sys.database_principals m ON m.principal_id = rm.member_principal_id
    WHERE r.name = N'petcare_admin_app' AND m.name = N'petcare_backend')
    ALTER ROLE petcare_admin_app ADD MEMBER petcare_backend;
GO

USE [PetCare];
GO

-- =========================================================================
-- CẤP QUYỀN ĐĂNG NHẬP / ĐĂNG KÝ CHO ROLE & USER TRÊN DATABASE PETCARE
-- Chạy script này bằng tài khoản quản trị (sa / Windows Admin) trên SQL Server
-- =========================================================================

-- 1. Gỡ lệnh DENY toàn cục trên SCHEMA::dbo (vì DENY trong SQL Server sẽ chặn mọi lệnh GRANT)
IF DATABASE_PRINCIPAL_ID('petcare_booking_app') IS NOT NULL
BEGIN
    REVOKE INSERT, UPDATE, DELETE ON SCHEMA::dbo FROM petcare_booking_app;
    GRANT SELECT, INSERT, UPDATE ON dbo.TaiKhoan TO petcare_booking_app;
    GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.ThuCung TO petcare_booking_app;
    GRANT SELECT ON dbo.DichVu TO petcare_booking_app;
    GRANT SELECT ON dbo.GoiDichVu TO petcare_booking_app;
    GRANT SELECT ON dbo.ChiTietGoiDichVu TO petcare_booking_app;
    GRANT SELECT ON dbo.GioMoCua TO petcare_booking_app;
    GRANT SELECT ON dbo.PhongLuuTru TO petcare_booking_app;
    GRANT SELECT ON dbo.LichHen TO petcare_booking_app;
    GRANT SELECT ON dbo.ChiTietLichHen TO petcare_booking_app;
    GRANT SELECT ON dbo.BoardingDetails TO petcare_booking_app;
    GRANT SELECT ON dbo.Reviews TO petcare_booking_app;
END;
GO

IF DATABASE_PRINCIPAL_ID('petcare_payment_app') IS NOT NULL
BEGIN
    REVOKE INSERT, UPDATE, DELETE ON SCHEMA::dbo FROM petcare_payment_app;
    GRANT SELECT ON dbo.ThanhToan TO petcare_payment_app;
END;
GO

-- 2. Cấp quyền trực tiếp cho user petcare_backend (nếu đã tạo trong DB)
IF DATABASE_PRINCIPAL_ID('petcare_backend') IS NOT NULL
BEGIN
    REVOKE INSERT, UPDATE, DELETE ON SCHEMA::dbo FROM petcare_backend;
    GRANT SELECT, INSERT, UPDATE ON dbo.TaiKhoan TO petcare_backend;
    GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.ThuCung TO petcare_backend;
END;
GO

-- 3. Stored Procedures quản lý tài khoản (Đăng ký / Đăng nhập / Quản trị)
CREATE OR ALTER PROCEDURE dbo.FindAccountByIdentifier
    @identifier NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @clean NVARCHAR(100) = LTRIM(RTRIM(ISNULL(@identifier, N'')));
    DECLARE @cleanPhone NVARCHAR(100) = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@clean, N' ', N''), N'-', N''), N'.', N''), N'(', N''), N')', N''), N'+84', N'0');

    SELECT TOP 1 ma_tai_khoan, ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong, ngay_tao
    FROM dbo.TaiKhoan
    WHERE (@clean <> N'' AND LOWER(thu_dien_tu) = LOWER(@clean))
       OR (@cleanPhone <> N'' AND REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ISNULL(so_dien_thoai, N''), N' ', N''), N'-', N''), N'.', N''), N'(', N''), N')', N''), N'+84', N'0') = @cleanPhone)
       OR (@clean <> N'' AND so_dien_thoai = @clean);
END;
GO

CREATE OR ALTER PROCEDURE dbo.GetAccountById
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan, ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong, ngay_tao
    FROM dbo.TaiKhoan
    WHERE ma_tai_khoan = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListAccounts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan, ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong, ngay_tao
    FROM dbo.TaiKhoan
    ORDER BY ngay_tao DESC;
END;
GO

CREATE OR ALTER PROCEDURE dbo.CreateAccount
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @password_hash NVARCHAR(255),
    @role VARCHAR(20),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.TaiKhoan (ho_ten, thu_dien_tu, so_dien_thoai, mat_khau_bam, vai_tro, dang_hoat_dong)
    VALUES (@full_name, @email, @phone, @password_hash, ISNULL(@role, 'CUSTOMER'), 1);

    SET @user_id = CONVERT(INT, SCOPE_IDENTITY());
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdateAccount
    @user_id INT,
    @full_name NVARCHAR(100),
    @email NVARCHAR(100),
    @phone NVARCHAR(20),
    @role VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.TaiKhoan
    SET ho_ten = @full_name,
        thu_dien_tu = @email,
        so_dien_thoai = @phone,
        vai_tro = @role
    WHERE ma_tai_khoan = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.SetAccountActive
    @user_id INT,
    @is_active BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.TaiKhoan
    SET dang_hoat_dong = @is_active
    WHERE ma_tai_khoan = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.ResetAccountPassword
    @user_id INT,
    @password_hash NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.TaiKhoan
    SET mat_khau_bam = @password_hash
    WHERE ma_tai_khoan = @user_id;
END;
GO

-- 4. Cấp quyền EXECUTE cho các vai_tro và user backend
IF DATABASE_PRINCIPAL_ID('petcare_booking_app') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_booking_app;
    GRANT EXECUTE ON dbo.GetAccountById TO petcare_booking_app;
    GRANT EXECUTE ON dbo.ListAccounts TO petcare_booking_app;
    GRANT EXECUTE ON dbo.CreateAccount TO petcare_booking_app;
    GRANT EXECUTE ON dbo.UpdateAccount TO petcare_booking_app;
    GRANT EXECUTE ON dbo.SetAccountActive TO petcare_booking_app;
    GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_booking_app;
END;
GO

IF DATABASE_PRINCIPAL_ID('petcare_admin_app') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_admin_app;
    GRANT EXECUTE ON dbo.GetAccountById TO petcare_admin_app;
    GRANT EXECUTE ON dbo.ListAccounts TO petcare_admin_app;
    GRANT EXECUTE ON dbo.CreateAccount TO petcare_admin_app;
    GRANT EXECUTE ON dbo.UpdateAccount TO petcare_admin_app;
    GRANT EXECUTE ON dbo.SetAccountActive TO petcare_admin_app;
    GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_admin_app;
END;
GO

IF DATABASE_PRINCIPAL_ID('petcare_backend') IS NOT NULL
BEGIN
    GRANT EXECUTE ON dbo.FindAccountByIdentifier TO petcare_backend;
    GRANT EXECUTE ON dbo.GetAccountById TO petcare_backend;
    GRANT EXECUTE ON dbo.ListAccounts TO petcare_backend;
    GRANT EXECUTE ON dbo.CreateAccount TO petcare_backend;
    GRANT EXECUTE ON dbo.UpdateAccount TO petcare_backend;
    GRANT EXECUTE ON dbo.SetAccountActive TO petcare_backend;
    GRANT EXECUTE ON dbo.ResetAccountPassword TO petcare_backend;
END;
GO

-- =========================================================
-- PetCare - Booking support procedures + demo seed data.
-- Incremental migration: safe to re-run on the existing live
-- PetCare database. Requires a DB-owner/sysadmin login, same
-- as database/petcare_accounts.sql.
-- =========================================================
USE [PetCare];
GO

-- Reuses the petcare_admin_app vai_tro created by petcare_accounts.sql
-- (petcare_backend is already a member of it).
CREATE OR ALTER PROCEDURE dbo.CreatePet
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100) = NULL,
    @weight_kg DECIMAL(5,2) = NULL,
    @birth_date DATE = NULL,
    @pet_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @pet_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @owner_id AND vai_tro = 'CUSTOMER' AND dang_hoat_dong = 1)
            THROW 51060, 'Owner must be an active customer account.', 1;
        INSERT INTO dbo.ThuCung(ma_chu_so_huu, ten, loai_thu_cung, giong, can_nang_kg, ngay_sinh)
        VALUES (@owner_id, @name, @species, @breed, @weight_kg, @birth_date);
        SET @pet_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @pet_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListActiveStaffForService
    @service_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT u.ma_tai_khoan, u.ho_ten
    FROM dbo.TaiKhoan u
    JOIN dbo.KyNangNhanVien sk ON sk.ma_nhan_vien = u.ma_tai_khoan
    WHERE sk.ma_dich_vu = @service_id AND u.vai_tro = 'STAFF' AND u.dang_hoat_dong = 1
    ORDER BY u.ho_ten;
END;
GO

GRANT EXECUTE ON dbo.CreatePet                 TO petcare_admin_app;
GRANT EXECUTE ON dbo.ListActiveStaffForService TO petcare_admin_app;
GO

-- =========================================================
-- PetCare - Customer Role Stored Procedures, Grants & Seed Data
-- Incremental migration: safe to re-run on the existing live
-- PetCare database (local SQLEXPRESS or remote SQL Server).
-- Run with a db_owner / sysadmin account.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- ============== 1. PET CRUD STORED PROCEDURES ==============
-- Keeps @medical_notes optional (default NULL) so older 7-parameter callers remain compatible.
CREATE OR ALTER PROCEDURE dbo.CreatePet
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100) = NULL,
    @weight_kg DECIMAL(5,2) = NULL,
    @birth_date DATE = NULL,
    @pet_id INT OUTPUT,
    @medical_notes NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @pet_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @owner_id AND vai_tro = 'CUSTOMER' AND dang_hoat_dong = 1)
            THROW 51060, 'Owner must be an active customer account.', 1;
        INSERT INTO dbo.ThuCung(ma_chu_so_huu, ten, loai_thu_cung, giong, can_nang_kg, ngay_sinh, ghi_chu_suc_khoe)
        VALUES (@owner_id, @name, @species, NULLIF(LTRIM(RTRIM(@breed)), N''), @weight_kg, @birth_date, NULLIF(LTRIM(RTRIM(@medical_notes)), N''));
        SET @pet_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @pet_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpdatePet
    @pet_id INT,
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100) = NULL,
    @weight_kg DECIMAL(5,2) = NULL,
    @birth_date DATE = NULL,
    @medical_notes NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @owner_id AND vai_tro = 'CUSTOMER' AND dang_hoat_dong = 1)
            THROW 51060, 'Owner must be an active customer account.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.ThuCung WHERE ma_thu_cung = @pet_id AND ma_chu_so_huu = @owner_id)
            THROW 51061, 'Pet does not exist or does not belong to this customer.', 1;

        UPDATE dbo.ThuCung
        SET ten = @name,
            loai_thu_cung = @species,
            giong = NULLIF(LTRIM(RTRIM(@breed)), N''),
            can_nang_kg = @weight_kg,
            ngay_sinh = @birth_date,
            ghi_chu_suc_khoe = NULLIF(LTRIM(RTRIM(@medical_notes)), N'')
        WHERE ma_thu_cung = @pet_id AND ma_chu_so_huu = @owner_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.DeletePet
    @pet_id INT,
    @owner_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.ThuCung WHERE ma_thu_cung = @pet_id AND ma_chu_so_huu = @owner_id)
            THROW 51061, 'Pet does not exist or does not belong to this customer.', 1;
        IF EXISTS (SELECT 1 FROM dbo.LichHen WHERE ma_thu_cung = @pet_id)
            THROW 51062, 'Cannot delete a pet that already has appointments.', 1;

        DELETE FROM dbo.ThuCung WHERE ma_thu_cung = @pet_id AND ma_chu_so_huu = @owner_id;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- ============== 2. STAFF LOOKUP PROCEDURE ==============
CREATE OR ALTER PROCEDURE dbo.ListActiveStaffForService
    @service_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT u.ma_tai_khoan, u.ho_ten
    FROM dbo.TaiKhoan u
    JOIN dbo.KyNangNhanVien sk ON sk.ma_nhan_vien = u.ma_tai_khoan
    WHERE sk.ma_dich_vu = @service_id AND u.vai_tro = 'STAFF' AND u.dang_hoat_dong = 1
    ORDER BY u.ho_ten;
END;
GO

-- ============== 3. NOTIFICATIONS PROCEDURES ==============
CREATE OR ALTER PROCEDURE dbo.CreateNotification
    @user_id INT,
    @appointment_id INT = NULL,
    @type VARCHAR(20),
    @channel VARCHAR(10),
    @content NVARCHAR(500),
    @status VARCHAR(10) = 'SENT',
    @notification_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @notification_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        INSERT INTO dbo.ThongBao(ma_tai_khoan, ma_lich_hen, loai, kenh, noi_dung, trang_thai)
        VALUES (@user_id, @appointment_id, @type, @channel, @content, ISNULL(@status, 'SENT'));
        SET @notification_id = CONVERT(INT, SCOPE_IDENTITY());
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @notification_id = NULL;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.ListUserNotifications
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_thong_bao, ma_tai_khoan, ma_lich_hen, loai, kenh, noi_dung, trang_thai, ngay_tao
    FROM dbo.ThongBao
    WHERE ma_tai_khoan = @user_id
    ORDER BY ngay_tao DESC, ma_thong_bao DESC;
END;
GO

-- ============== 4. PERMISSIONS FOR APP ROLES & BACKEND LOGIN ==============
DECLARE @principal SYSNAME;
DECLARE principal_cursor CURSOR LOCAL FAST_FORWARD FOR
    SELECT ten FROM (VALUES (N'petcare_booking_app'), (N'petcare_payment_app'), (N'petcare_admin_app'), (N'petcare_backend')) p(ten)
    WHERE DATABASE_PRINCIPAL_ID(ten) IS NOT NULL;

OPEN principal_cursor;
FETCH NEXT FROM principal_cursor INTO @principal;
WHILE @@FETCH_STATUS = 0
BEGIN
    DECLARE @sql NVARCHAR(MAX) =
        N'GRANT SELECT ON dbo.TaiKhoan TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.ThuCung TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.DichVu TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.GoiDichVu TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.ChiTietGoiDichVu TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.KyNangNhanVien TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.CaLamViec TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.GioMoCua TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.PhongLuuTru TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.LichHen TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.ChiTietLichHen TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.BoardingDetails TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.ThanhToan TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.Reviews TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT SELECT ON dbo.ThongBao TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.CreatePet TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.UpdatePet TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.DeletePet TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.ListActiveStaffForService TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.CreateNotification TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.ListUserNotifications TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.BookServiceAppointment TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.BookBoardingAppointment TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.SetAppointmentStatus TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.SubmitReview TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE, REFERENCES ON TYPE::dbo.ServiceBookingItems TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.RecordPayment TO ' + QUOTENAME(@principal) + N';' +
        N'GRANT EXECUTE ON dbo.SetPaymentStatus TO ' + QUOTENAME(@principal) + N';';
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM principal_cursor INTO @principal;
END;
CLOSE principal_cursor;
DEALLOCATE principal_cursor;
GO

-- Administration catalog migration. No data reset, trigger disabling, or direct write grants.
USE PetCare;
GO
IF DATABASE_PRINCIPAL_ID(N'petcare_admin_app') IS NULL CREATE ROLE petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveServices
    @id INT,
    @name NVARCHAR(100),
    @description NVARCHAR(500),
    @category VARCHAR(20),
    @duration_minutes INT,
    @price DECIMAL(10,2),
    @is_active BIT,
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.DichVu (ten,mo_ta,nhom_dich_vu,thoi_luong_phut,gia,dang_hoat_dong) VALUES (@name,@description,@category,@duration_minutes,@price,@is_active);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.DichVu SET ten=@name,mo_ta=@description,nhom_dich_vu=@category,thoi_luong_phut=@duration_minutes,gia=@price,dang_hoat_dong=@is_active WHERE ma_dich_vu=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveServices TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteServices @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.DichVu WHERE ma_dich_vu=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteServices TO petcare_admin_app;
GRANT SELECT ON dbo.DichVu TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveCombos
    @id INT,
    @name NVARCHAR(100),
    @description NVARCHAR(500),
    @price DECIMAL(10,2),
    @is_active BIT,
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.GoiDichVu (ten,mo_ta,gia,dang_hoat_dong) VALUES (@name,@description,@price,@is_active);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.GoiDichVu SET ten=@name,mo_ta=@description,gia=@price,dang_hoat_dong=@is_active WHERE ma_goi_dich_vu=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveCombos TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteCombos @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.ChiTietGoiDichVu WHERE ma_goi_dich_vu=@id;
        DELETE dbo.GoiDichVu WHERE ma_goi_dich_vu=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteCombos TO petcare_admin_app;
GRANT SELECT ON dbo.GoiDichVu TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveRooms
    @id INT,
    @room_code NVARCHAR(20),
    @room_type NVARCHAR(50),
    @daily_rate DECIMAL(10,2),
    @status VARCHAR(20),
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.PhongLuuTru (ky_hieu_phong,loai_phong,gia_moi_ngay,trang_thai) VALUES (@room_code,@room_type,@daily_rate,@status);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.PhongLuuTru SET ky_hieu_phong=@room_code,loai_phong=@room_type,gia_moi_ngay=@daily_rate,trang_thai=@status WHERE ma_phong=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveRooms TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteRooms @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.PhongLuuTru WHERE ma_phong=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteRooms TO petcare_admin_app;
GRANT SELECT ON dbo.PhongLuuTru TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSaveShifts
    @id INT,
    @staff_id INT,
    @work_date DATE,
    @start_time TIME,
    @end_time TIME,
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.CaLamViec (ma_nhan_vien,ngay_lam_viec,gio_bat_dau,gio_ket_thuc) VALUES (@staff_id,@work_date,@start_time,@end_time);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.CaLamViec SET ma_nhan_vien=@staff_id,ngay_lam_viec=@work_date,gio_bat_dau=@start_time,gio_ket_thuc=@end_time WHERE ma_ca=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSaveShifts TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeleteShifts @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.CaLamViec WHERE ma_ca=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeleteShifts TO petcare_admin_app;
GRANT SELECT ON dbo.CaLamViec TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSavePets
    @id INT,
    @owner_id INT,
    @name NVARCHAR(100),
    @species NVARCHAR(50),
    @breed NVARCHAR(100),
    @weight_kg DECIMAL(5,2),
    @birth_date DATE,
    @medical_notes NVARCHAR(MAX),
    @saved_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET ANSI_PADDING ON;
    SET ANSI_WARNINGS ON;
    SET ARITHABORT ON;
    SET CONCAT_NULL_YIELDS_NULL ON;
    SET NUMERIC_ROUNDABORT OFF;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF @id IS NULL
        BEGIN
            INSERT dbo.ThuCung (ma_chu_so_huu,ten,loai_thu_cung,giong,can_nang_kg,ngay_sinh,ghi_chu_suc_khoe) VALUES (@owner_id,@name,@species,@breed,@weight_kg,@birth_date,@medical_notes);
            SET @saved_id=CONVERT(INT,SCOPE_IDENTITY());
        END
        ELSE
        BEGIN
            UPDATE dbo.ThuCung SET ma_chu_so_huu=@owner_id,ten=@name,loai_thu_cung=@species,giong=@breed,can_nang_kg=@weight_kg,ngay_sinh=@birth_date,ghi_chu_suc_khoe=@medical_notes WHERE ma_thu_cung=@id;
            IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
            SET @saved_id=@id;
        END;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSavePets TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminDeletePets @id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        DELETE dbo.ThuCung WHERE ma_thu_cung=@id;
        IF @@ROWCOUNT=0 THROW 51101, 'Admin record does not exist.', 1;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminDeletePets TO petcare_admin_app;
GRANT SELECT ON dbo.ThuCung TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.AdminSetComboServices @combo_id INT, @service_ids NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;
        IF ISJSON(@service_ids)<>1 THROW 51102, 'Invalid service list.', 1;
        IF NOT EXISTS(SELECT 1 FROM OPENJSON(@service_ids)) THROW 51102, 'Combo requires services.', 1;
        IF EXISTS(SELECT 1 FROM OPENJSON(@service_ids) j LEFT JOIN dbo.DichVu s ON s.ma_dich_vu=TRY_CONVERT(INT,j.value)
                  WHERE s.ma_dich_vu IS NULL OR s.nhom_dich_vu='BOARDING' OR s.dang_hoat_dong=0)
            THROW 51102, 'Combo requires active non-boarding services.', 1;
        DELETE dbo.ChiTietGoiDichVu WHERE ma_goi_dich_vu=@combo_id;
        INSERT dbo.ChiTietGoiDichVu(ma_goi_dich_vu,ma_dich_vu)
            SELECT @combo_id,CONVERT(INT,value) FROM OPENJSON(@service_ids);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE()<>0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO
GRANT EXECUTE ON dbo.AdminSetComboServices TO petcare_admin_app;
GRANT SELECT ON dbo.ChiTietGoiDichVu TO petcare_admin_app;
GRANT SELECT ON dbo.TaiKhoan TO petcare_admin_app;
GO

CREATE OR ALTER PROCEDURE dbo.ConfirmCounterCash
    @payment_id INT,
    @actor_id INT,
    @appointment_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        EXEC dbo.AcquirePetCareLock;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.TaiKhoan WITH (UPDLOCK, HOLDLOCK)
            WHERE ma_tai_khoan = @actor_id AND dang_hoat_dong = 1 AND vai_tro IN ('STAFF', 'ADMIN')
        )
            THROW 51042, 'Invalid cashier.', 1;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.ThanhToan p
            JOIN dbo.LichHen a ON a.ma_lich_hen = p.ma_lich_hen
            WHERE p.ma_thanh_toan = @payment_id AND p.ma_lich_hen = @appointment_id AND p.phuong_thuc = 'CASH'
              AND p.loai_thanh_toan = 'CHARGE' AND p.trang_thai IN ('PENDING', 'PAID')
              AND a.trang_thai NOT IN ('DRAFT', 'CANCELLED', 'NO_SHOW')
        )
            THROW 51042, 'Cash payment is no longer payable.', 1;

        EXEC dbo.SetPaymentStatus @payment_id = @payment_id, @status = 'PAID';
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH;
END;
GO

IF DATABASE_PRINCIPAL_ID(N'petcare_payment_app') IS NOT NULL
    GRANT EXECUTE ON dbo.ConfirmCounterCash TO petcare_payment_app;
IF DATABASE_PRINCIPAL_ID(N'petcare_backend') IS NOT NULL
    GRANT EXECUTE ON dbo.ConfirmCounterCash TO petcare_backend;
GO

-- =========================================================
-- PetCare - Password reset tokens (Gmail SMTP "Quên mật khẩu")
-- Incremental migration: safe to re-run on the existing live
-- PetCare database. Run with a db_owner / sysadmin account.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.PasswordResetTokens', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.PasswordResetTokens (
        ma_ban_ghi_xac_thuc    INT IDENTITY(1,1) CONSTRAINT PK_PasswordResetTokens PRIMARY KEY,
        ma_tai_khoan     INT NOT NULL CONSTRAINT FK_PasswordResetTokens_ma_tai_khoan REFERENCES dbo.TaiKhoan(ma_tai_khoan),
        ma_xac_thuc_bam  CHAR(64) NOT NULL CONSTRAINT UQ_PasswordResetTokens_ma_xac_thuc_bam UNIQUE,  -- SHA-256 hex of the raw token mailed to the user
        het_han_luc  DATETIME2 NOT NULL,
        su_dung_luc     DATETIME2 NULL,
        ngay_tao  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_PasswordResetTokens_UserId ON dbo.PasswordResetTokens(ma_tai_khoan);
END
GO

-- Invalidates any still-usable tokens for the user, then issues a fresh one.
CREATE OR ALTER PROCEDURE dbo.CreatePasswordResetToken
    @user_id INT,
    @token_hash CHAR(64),
    @expires_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id AND dang_hoat_dong = 1)
            THROW 51070, 'Account does not exist or is not active.', 1;
        DELETE FROM dbo.PasswordResetTokens WHERE ma_tai_khoan = @user_id AND su_dung_luc IS NULL;
        INSERT INTO dbo.PasswordResetTokens(ma_tai_khoan, ma_xac_thuc_bam, het_han_luc)
        VALUES (@user_id, @token_hash, @expires_at);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- Atomically validates and marks a token used; returns @user_id = NULL when
-- the token is unknown, already used, or expired so the caller can reject it.
CREATE OR ALTER PROCEDURE dbo.ConsumePasswordResetToken
    @token_hash CHAR(64),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @user_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @user_id = ma_tai_khoan FROM dbo.PasswordResetTokens WITH (UPDLOCK, HOLDLOCK)
        WHERE ma_xac_thuc_bam = @token_hash AND su_dung_luc IS NULL AND het_han_luc > SYSDATETIME();
        IF @user_id IS NOT NULL
            UPDATE dbo.PasswordResetTokens SET su_dung_luc = SYSDATETIME() WHERE ma_xac_thuc_bam = @token_hash;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @user_id = NULL;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON dbo.CreatePasswordResetToken  TO petcare_admin_app;
GRANT EXECUTE ON dbo.ConsumePasswordResetToken TO petcare_admin_app;
GO

-- =========================================================
-- PetCare - Email verification tokens (Gmail SMTP "xác thực
-- thu_dien_tu khi đăng ký"). Incremental migration: safe to re-run
-- on the existing live PetCare database. Run with a db_owner
-- / sysadmin account, NOT petcare_backend.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.EmailVerificationTokens', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.EmailVerificationTokens (
        ma_ban_ghi_xac_thuc    INT IDENTITY(1,1) CONSTRAINT PK_EmailVerificationTokens PRIMARY KEY,
        ma_tai_khoan     INT NOT NULL CONSTRAINT FK_EmailVerificationTokens_ma_tai_khoan REFERENCES dbo.TaiKhoan(ma_tai_khoan),
        ma_xac_thuc_bam  CHAR(64) NOT NULL CONSTRAINT UQ_EmailVerificationTokens_ma_xac_thuc_bam UNIQUE,  -- SHA-256 hex of the raw token mailed to the user
        het_han_luc  DATETIME2 NOT NULL,
        su_dung_luc     DATETIME2 NULL,
        ngay_tao  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_EmailVerificationTokens_UserId ON dbo.EmailVerificationTokens(ma_tai_khoan);
END
GO

-- Invalidates any still-usable tokens for the user, then issues a fresh one.
CREATE OR ALTER PROCEDURE dbo.CreateEmailVerificationToken
    @user_id INT,
    @token_hash CHAR(64),
    @expires_at DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id)
            THROW 51071, 'Account does not exist.', 1;
        DELETE FROM dbo.EmailVerificationTokens WHERE ma_tai_khoan = @user_id AND su_dung_luc IS NULL;
        INSERT INTO dbo.EmailVerificationTokens(ma_tai_khoan, ma_xac_thuc_bam, het_han_luc)
        VALUES (@user_id, @token_hash, @expires_at);
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

-- Atomically validates and marks a token used; returns @user_id = NULL when
-- the token is unknown, already used, or expired so the caller can reject it.
CREATE OR ALTER PROCEDURE dbo.ConsumeEmailVerificationToken
    @token_hash CHAR(64),
    @user_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @user_id = NULL;
    BEGIN TRY
        BEGIN TRANSACTION;
        SELECT @user_id = ma_tai_khoan FROM dbo.EmailVerificationTokens WITH (UPDLOCK, HOLDLOCK)
        WHERE ma_xac_thuc_bam = @token_hash AND su_dung_luc IS NULL AND het_han_luc > SYSDATETIME();
        IF @user_id IS NOT NULL
            UPDATE dbo.EmailVerificationTokens SET su_dung_luc = SYSDATETIME() WHERE ma_xac_thuc_bam = @token_hash;
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        SET @user_id = NULL;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON dbo.CreateEmailVerificationToken  TO petcare_admin_app;
GRANT EXECUTE ON dbo.ConsumeEmailVerificationToken TO petcare_admin_app;
-- Login checks whether a pending token exists with a plain SELECT (no
-- procedure, so this needs a direct table grant unlike the two above).
GRANT SELECT ON dbo.EmailVerificationTokens TO petcare_admin_app;
GO

-- =========================================================
-- PetCare - User Avatar & Banner Media (Cloudinary URLs)
-- Incremental migration: safe to re-run on the existing live
-- PetCare database. Keeps dbo.TaiKhoan and existing account
-- stored procedures completely untouched.
-- =========================================================
USE [PetCare];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID('dbo.UserMedia', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.UserMedia (
        ma_tai_khoan     INT NOT NULL CONSTRAINT PK_UserMedia PRIMARY KEY CONSTRAINT FK_UserMedia_ma_tai_khoan REFERENCES dbo.TaiKhoan(ma_tai_khoan) ON DELETE CASCADE,
        duong_dan_anh_dai_dien  NVARCHAR(500) NULL,
        duong_dan_anh_bia  NVARCHAR(500) NULL,
        cap_nhat_luc  DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
END
GO

CREATE OR ALTER PROCEDURE dbo.GetUserMedia
    @user_id INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ma_tai_khoan, duong_dan_anh_dai_dien, duong_dan_anh_bia, cap_nhat_luc
    FROM dbo.UserMedia
    WHERE ma_tai_khoan = @user_id;
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpsertUserAvatar
    @user_id INT,
    @avatar_url NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id)
            THROW 51051, 'Account does not exist.', 1;

        IF EXISTS (SELECT 1 FROM dbo.UserMedia WHERE ma_tai_khoan = @user_id)
        BEGIN
            UPDATE dbo.UserMedia
            SET duong_dan_anh_dai_dien = @avatar_url,
                cap_nhat_luc = SYSDATETIME()
            WHERE ma_tai_khoan = @user_id;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.UserMedia (ma_tai_khoan, duong_dan_anh_dai_dien, cap_nhat_luc)
            VALUES (@user_id, @avatar_url, SYSDATETIME());
        END
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.UpsertUserBanner
    @user_id INT,
    @banner_url NVARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan = @user_id)
            THROW 51051, 'Account does not exist.', 1;

        IF EXISTS (SELECT 1 FROM dbo.UserMedia WHERE ma_tai_khoan = @user_id)
        BEGIN
            UPDATE dbo.UserMedia
            SET duong_dan_anh_bia = @banner_url,
                cap_nhat_luc = SYSDATETIME()
            WHERE ma_tai_khoan = @user_id;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.UserMedia (ma_tai_khoan, duong_dan_anh_bia, cap_nhat_luc)
            VALUES (@user_id, @banner_url, SYSDATETIME());
        END
        COMMIT;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_admin_app')
BEGIN
    GRANT EXECUTE ON dbo.GetUserMedia TO petcare_admin_app;
    GRANT EXECUTE ON dbo.UpsertUserAvatar TO petcare_admin_app;
    GRANT EXECUTE ON dbo.UpsertUserBanner TO petcare_admin_app;
    GRANT SELECT ON dbo.UserMedia TO petcare_admin_app;
END
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_booking_app')
BEGIN
    GRANT EXECUTE ON dbo.GetUserMedia TO petcare_booking_app;
    GRANT EXECUTE ON dbo.UpsertUserAvatar TO petcare_booking_app;
    GRANT EXECUTE ON dbo.UpsertUserBanner TO petcare_booking_app;
    GRANT SELECT ON dbo.UserMedia TO petcare_booking_app;
END
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'petcare_backend')
BEGIN
    GRANT EXECUTE ON dbo.GetUserMedia TO petcare_backend;
    GRANT EXECUTE ON dbo.UpsertUserAvatar TO petcare_backend;
    GRANT EXECUTE ON dbo.UpsertUserBanner TO petcare_backend;
    GRANT SELECT ON dbo.UserMedia TO petcare_backend;
END
GO

-- Run after the standard PetCare install scripts, on a backup restored for testing first.
-- Run with the intended database selected. Existing procedures and Java use compatibility views.
-- Do not rerun the original install scripts on the migrated database.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;

IF @@TRANCOUNT <> 0
    THROW 51170, 'Run this migration outside an existing transaction.', 1;
IF OBJECT_ID('dbo.MaXacThuc','U') IS NOT NULL
   AND OBJECT_ID('dbo.UserMedia','V') IS NOT NULL
   AND OBJECT_ID('dbo.BoardingDetails','V') IS NOT NULL
   AND OBJECT_ID('dbo.Reviews','V') IS NOT NULL
   AND OBJECT_ID('dbo.EmailVerificationTokens','V') IS NOT NULL
   AND OBJECT_ID('dbo.PasswordResetTokens','V') IS NOT NULL
   AND (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams')=14
BEGIN
    PRINT 'PetCare already has 14 application tables.';
    RETURN;
END;

IF EXISTS (
    SELECT required.ten FROM (VALUES ('TaiKhoan'),('ThuCung'),('DichVu'),('GoiDichVu'),
        ('ChiTietGoiDichVu'),('KyNangNhanVien'),('CaLamViec'),('GioMoCua'),('PhongLuuTru'),
        ('LichHen'),('ChiTietLichHen'),('BoardingDetails'),('ThanhToan'),
        ('Reviews'),('ThongBao'),('UserMedia'),('EmailVerificationTokens'),('PasswordResetTokens'))
        required(ten)
    WHERE OBJECT_ID('dbo.'+required.ten,'U') IS NULL)
   OR (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams')<>18
    THROW 51170, 'Expected the 18 PetCare application tables before migration.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC dbo.AcquirePetCareLock;

    -- Take exclusive locks on the source tables before copying their rows.
    DECLARE @locked_rows BIGINT;
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.BoardingDetails WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.Reviews WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.UserMedia WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.EmailVerificationTokens WITH (TABLOCKX,HOLDLOCK);
    SELECT @locked_rows=COUNT_BIG(*) FROM dbo.PasswordResetTokens WITH (TABLOCKX,HOLDLOCK);

    ALTER TABLE dbo.TaiKhoan ADD duong_dan_anh_dai_dien NVARCHAR(500) NULL, duong_dan_anh_bia NVARCHAR(500) NULL,
        cap_nhat_anh_luc DATETIME2 NULL;
    ALTER TABLE dbo.LichHen ADD ma_phong INT NULL CONSTRAINT FK_LichHen_ma_phong REFERENCES dbo.PhongLuuTru(ma_phong),
        ngay_nhan_phong DATE NULL, ngay_tra_phong DATE NULL,
        gia_moi_ngay_khi_dat DECIMAL(10,2) NULL, nhan_phong_thuc_te DATETIME2 NULL,
        tra_phong_thuc_te DATETIME2 NULL, ma_danh_gia INT NULL, diem_danh_gia TINYINT NULL,
        nhan_xet_danh_gia NVARCHAR(1000) NULL, danh_gia_luc DATETIME2 NULL;

    CREATE TABLE dbo.MaXacThuc (
        ma_ban_ghi_xac_thuc BIGINT IDENTITY(1,1) CONSTRAINT PK_MaXacThuc PRIMARY KEY,
        muc_dich VARCHAR(18) NOT NULL CHECK (muc_dich IN ('EMAIL_VERIFICATION','PASSWORD_RESET')),
        ma_tai_khoan INT NOT NULL CONSTRAINT FK_MaXacThuc_ma_tai_khoan REFERENCES dbo.TaiKhoan(ma_tai_khoan),
        ma_xac_thuc_bam CHAR(64) NOT NULL,
        het_han_luc DATETIME2 NOT NULL,
        su_dung_luc DATETIME2 NULL,
        ngay_tao DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
        so_lan_that_bai INT NOT NULL CONSTRAINT DF_MaXacThuc_so_lan_that_bai DEFAULT (0),
        CONSTRAINT UQ_MaXacThuc_MucDich_MaBam UNIQUE (muc_dich,ma_xac_thuc_bam)
    );
    CREATE INDEX IX_UserTokens_Purpose_User ON dbo.MaXacThuc(muc_dich,ma_tai_khoan);

    DECLARE @next_review_id BIGINT=(SELECT COALESCE(CONVERT(BIGINT,MAX(ma_danh_gia)),0)+1 FROM dbo.Reviews);
    DECLARE @sequence_sql NVARCHAR(250)=N'CREATE SEQUENCE dbo.PetCareReviewId AS INT START WITH '
        + CONVERT(NVARCHAR(20),@next_review_id) + N' INCREMENT BY 1;';
    EXEC sys.sp_executesql @sequence_sql;

    -- Backfill without treating this schema change as a booking update.
    DISABLE TRIGGER dbo.TR_Appointments_Integrity ON dbo.LichHen;
    EXEC sys.sp_executesql N'
        UPDATE u SET duong_dan_anh_dai_dien=m.duong_dan_anh_dai_dien,duong_dan_anh_bia=m.duong_dan_anh_bia,cap_nhat_anh_luc=m.cap_nhat_luc
        FROM dbo.TaiKhoan u JOIN dbo.UserMedia m ON m.ma_tai_khoan=u.ma_tai_khoan;

        UPDATE a SET ma_phong=b.ma_phong,ngay_nhan_phong=b.ngay_nhan_phong,ngay_tra_phong=b.ngay_tra_phong,
            gia_moi_ngay_khi_dat=b.gia_moi_ngay_khi_dat,nhan_phong_thuc_te=b.nhan_phong_thuc_te,
            tra_phong_thuc_te=b.tra_phong_thuc_te
        FROM dbo.LichHen a JOIN dbo.BoardingDetails b ON b.ma_lich_hen=a.ma_lich_hen;

        UPDATE a SET ma_danh_gia=r.ma_danh_gia,diem_danh_gia=r.diem_danh_gia,nhan_xet_danh_gia=r.nhan_xet,danh_gia_luc=r.ngay_tao
        FROM dbo.LichHen a JOIN dbo.Reviews r ON r.ma_lich_hen=a.ma_lich_hen;
    ';
    ENABLE TRIGGER dbo.TR_Appointments_Integrity ON dbo.LichHen;

    INSERT dbo.MaXacThuc(muc_dich,ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,ngay_tao)
    SELECT 'EMAIL_VERIFICATION',ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,ngay_tao FROM dbo.EmailVerificationTokens
    UNION ALL
    SELECT 'PASSWORD_RESET',ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,ngay_tao FROM dbo.PasswordResetTokens;

    EXEC sys.sp_executesql N'
        ALTER TABLE dbo.LichHen ADD
            CONSTRAINT CK_Appointments_BoardingFields CHECK (
                (ma_phong IS NULL AND ngay_nhan_phong IS NULL AND ngay_tra_phong IS NULL
                    AND gia_moi_ngay_khi_dat IS NULL AND nhan_phong_thuc_te IS NULL AND tra_phong_thuc_te IS NULL)
                OR (loai_lich_hen=''BOARDING'' AND ma_phong IS NOT NULL AND ngay_nhan_phong IS NOT NULL
                    AND ngay_tra_phong IS NOT NULL AND ngay_nhan_phong<ngay_tra_phong
                    AND gia_moi_ngay_khi_dat IS NOT NULL AND gia_moi_ngay_khi_dat>=0
                    AND (tra_phong_thuc_te IS NULL OR (nhan_phong_thuc_te IS NOT NULL AND nhan_phong_thuc_te<tra_phong_thuc_te)))),
            CONSTRAINT CK_Appointments_ReviewFields CHECK (
                (ma_danh_gia IS NULL AND diem_danh_gia IS NULL AND nhan_xet_danh_gia IS NULL AND danh_gia_luc IS NULL)
                OR (ma_danh_gia IS NOT NULL AND diem_danh_gia IS NOT NULL AND diem_danh_gia BETWEEN 1 AND 5
                    AND danh_gia_luc IS NOT NULL AND trang_thai=''COMPLETED''));
        CREATE UNIQUE INDEX UX_Appointments_ReviewId ON dbo.LichHen(ma_danh_gia) WHERE ma_danh_gia IS NOT NULL;
        CREATE INDEX IX_Appointments_Boarding_Room_Date
            ON dbo.LichHen(ma_phong,ngay_nhan_phong,ngay_tra_phong) WHERE ma_phong IS NOT NULL;
    ';

    -- Preserve existing object-level SELECT grants for the compatibility views.
    DECLARE @grants NVARCHAR(MAX);
    IF EXISTS (
        SELECT 1 FROM sys.database_permissions p
        WHERE p.class=1 AND p.major_id IN (OBJECT_ID('dbo.UserMedia'),OBJECT_ID('dbo.BoardingDetails'),
            OBJECT_ID('dbo.Reviews'),OBJECT_ID('dbo.EmailVerificationTokens'),OBJECT_ID('dbo.PasswordResetTokens'))
          AND (p.minor_id<>0 OR p.state<>'G' OR p.permission_name<>'SELECT'))
        THROW 51171, 'Review custom permissions on the five source tables before migration.', 1;
    SELECT @grants=STRING_AGG(CONVERT(NVARCHAR(MAX),
        N'GRANT SELECT ON dbo.'+QUOTENAME(OBJECT_NAME(p.major_id))+N' TO '+QUOTENAME(u.name)+N';'),NCHAR(10))
    FROM sys.database_permissions p JOIN sys.database_principals u ON u.principal_id=p.grantee_principal_id
    WHERE p.class=1 AND p.major_id IN (OBJECT_ID('dbo.UserMedia'),OBJECT_ID('dbo.BoardingDetails'),
        OBJECT_ID('dbo.Reviews'),OBJECT_ID('dbo.EmailVerificationTokens'),OBJECT_ID('dbo.PasswordResetTokens'));

    DROP TABLE dbo.UserMedia, dbo.BoardingDetails, dbo.Reviews, dbo.EmailVerificationTokens, dbo.PasswordResetTokens;

    EXEC sys.sp_executesql N'CREATE VIEW dbo.BoardingDetails AS
SELECT ma_lich_hen, ma_phong, ngay_nhan_phong, ngay_tra_phong, gia_moi_ngay_khi_dat,
       nhan_phong_thuc_te, tra_phong_thuc_te
FROM dbo.LichHen WHERE ma_phong IS NOT NULL;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.Reviews AS
SELECT ma_danh_gia, ma_lich_hen, ma_khach_hang, diem_danh_gia, nhan_xet_danh_gia AS nhan_xet,
       danh_gia_luc AS ngay_tao
FROM dbo.LichHen WHERE ma_danh_gia IS NOT NULL;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.UserMedia AS
SELECT ma_tai_khoan, duong_dan_anh_dai_dien, duong_dan_anh_bia, cap_nhat_anh_luc AS cap_nhat_luc
FROM dbo.TaiKhoan WHERE cap_nhat_anh_luc IS NOT NULL;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_BoardingDetails_Insert ON dbo.BoardingDetails INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.LichHen a ON a.ma_lich_hen=i.ma_lich_hen
               WHERE a.ma_lich_hen IS NULL OR a.loai_lich_hen<>''BOARDING'' OR a.trang_thai<>''DRAFT''
                  OR a.ma_phong IS NOT NULL OR i.ma_phong IS NULL)
       OR EXISTS (SELECT 1 FROM inserted GROUP BY ma_lich_hen HAVING COUNT(*)>1)
        THROW 51025, ''Boarding details require a draft boarding appointment without a room.'', 1;
    UPDATE a SET ma_phong=i.ma_phong, ngay_nhan_phong=i.ngay_nhan_phong, ngay_tra_phong=i.ngay_tra_phong,
        gia_moi_ngay_khi_dat=i.gia_moi_ngay_khi_dat, nhan_phong_thuc_te=i.nhan_phong_thuc_te,
        tra_phong_thuc_te=i.tra_phong_thuc_te
    FROM dbo.LichHen a JOIN inserted i ON i.ma_lich_hen=a.ma_lich_hen;
END;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_Appointments_BoardingQuote ON dbo.LichHen AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN deleted d ON d.ma_lich_hen=i.ma_lich_hen
               WHERE d.trang_thai<>''DRAFT'' AND EXISTS (
                   SELECT i.ma_phong,i.ngay_nhan_phong,i.ngay_tra_phong,i.gia_moi_ngay_khi_dat
                   EXCEPT
                   SELECT d.ma_phong,d.ngay_nhan_phong,d.ngay_tra_phong,d.gia_moi_ngay_khi_dat))
        THROW 51025, ''Published room, dates and rate cannot change.'', 1;
END;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_Reviews_Insert ON dbo.Reviews INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.LichHen a ON a.ma_lich_hen=i.ma_lich_hen
               WHERE a.ma_lich_hen IS NULL OR i.ma_khach_hang IS NULL OR i.ma_khach_hang<>a.ma_khach_hang
                  OR a.trang_thai<>''COMPLETED'' OR a.ma_danh_gia IS NOT NULL OR i.diem_danh_gia IS NULL)
       OR EXISTS (SELECT 1 FROM inserted GROUP BY ma_lich_hen HAVING COUNT(*)>1)
        THROW 51044, ''Only the appointment customer may review a completed appointment once.'', 1;
    UPDATE a SET ma_danh_gia=NEXT VALUE FOR dbo.PetCareReviewId, diem_danh_gia=i.diem_danh_gia,
        nhan_xet_danh_gia=i.nhan_xet, danh_gia_luc=COALESCE(i.ngay_tao,SYSDATETIME())
    FROM dbo.LichHen a JOIN inserted i ON i.ma_lich_hen=a.ma_lich_hen
    WHERE a.ma_danh_gia IS NULL;
    IF @@ROWCOUNT <> (SELECT COUNT(*) FROM inserted)
        THROW 51044, ''The appointment already has a review.'', 1;
END;';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_UserMedia_Insert ON dbo.UserMedia INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i LEFT JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=i.ma_tai_khoan
               WHERE u.ma_tai_khoan IS NULL OR u.cap_nhat_anh_luc IS NOT NULL)
       OR EXISTS (SELECT 1 FROM inserted GROUP BY ma_tai_khoan HAVING COUNT(*)>1)
        THROW 51051, ''Media requires an existing user without a media record.'', 1;
    UPDATE u SET duong_dan_anh_dai_dien=i.duong_dan_anh_dai_dien, duong_dan_anh_bia=i.duong_dan_anh_bia,
        cap_nhat_anh_luc=COALESCE(i.cap_nhat_luc,SYSDATETIME())
    FROM dbo.TaiKhoan u JOIN inserted i ON i.ma_tai_khoan=u.ma_tai_khoan
    WHERE u.cap_nhat_anh_luc IS NULL;
    IF @@ROWCOUNT <> (SELECT COUNT(*) FROM inserted)
        THROW 51051, ''The user already has a media record.'', 1;
END;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.EmailVerificationTokens AS
SELECT ma_ban_ghi_xac_thuc, ma_tai_khoan, ma_xac_thuc_bam, het_han_luc, su_dung_luc, ngay_tao
FROM dbo.MaXacThuc WHERE muc_dich=''EMAIL_VERIFICATION'';';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_EmailVerificationTokens_Insert ON dbo.EmailVerificationTokens INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.MaXacThuc(muc_dich,ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,ngay_tao)
    SELECT ''EMAIL_VERIFICATION'',ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,COALESCE(ngay_tao,SYSDATETIME())
    FROM inserted;
END;';

    EXEC sys.sp_executesql N'CREATE VIEW dbo.PasswordResetTokens AS
SELECT ma_ban_ghi_xac_thuc, ma_tai_khoan, ma_xac_thuc_bam, het_han_luc, su_dung_luc, ngay_tao
FROM dbo.MaXacThuc WHERE muc_dich=''PASSWORD_RESET'';';

    EXEC sys.sp_executesql N'CREATE TRIGGER dbo.TR_PasswordResetTokens_Insert ON dbo.PasswordResetTokens INSTEAD OF INSERT AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.MaXacThuc(muc_dich,ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,ngay_tao)
    SELECT ''PASSWORD_RESET'',ma_tai_khoan,ma_xac_thuc_bam,het_han_luc,su_dung_luc,COALESCE(ngay_tao,SYSDATETIME())
    FROM inserted;
END;';

    IF @grants IS NOT NULL EXEC sys.sp_executesql @grants;
    EXEC sys.sp_executesql N'EXEC dbo.AssertPetCareIntegrity;';
    IF (SELECT COUNT(*) FROM sys.tables WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams')<>14
        THROW 51172, 'Expected 14 application tables after migration.', 1;

    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE()<>0 ROLLBACK;
    THROW;
END CATCH;

SELECT name AS application_table FROM sys.tables
WHERE schema_id=SCHEMA_ID('dbo') AND name<>'sysdiagrams'
ORDER BY name;

GO
