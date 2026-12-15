-- Disposable fixture only. Never run on PetCare or any other non-QA database.
IF DB_NAME() NOT LIKE N'PetCareOperationsQA[_]%'
    THROW 51200, 'Operations fixture requires a disposable QA database.', 1;

INSERT dbo.TaiKhoan(ho_ten,thu_dien_tu,so_dien_thoai,mat_khau_bam,vai_tro,dang_hoat_dong) VALUES
(N'Ops Admin',N'ops-admin@petcare.test',N'0901000001',N'$2a$12$qLe67BZDZTzjw6fvEVfAcOs.05XjpDI2u1iT25JWLQQuZrBLZE2Yi','ADMIN',1),
(N'Ops Staff',N'ops-staff@petcare.test',N'0901000002',N'$2a$12$qLe67BZDZTzjw6fvEVfAcOs.05XjpDI2u1iT25JWLQQuZrBLZE2Yi','STAFF',1),
(N'Ops Customer',N'ops-customer@petcare.test',N'0901000003',N'$2a$12$qLe67BZDZTzjw6fvEVfAcOs.05XjpDI2u1iT25JWLQQuZrBLZE2Yi','CUSTOMER',1);
INSERT dbo.ThuCung(ma_chu_so_huu,ten,loai_thu_cung) VALUES(3,N'Ops Miu',N'Mèo'),(3,N'Ops Milo',N'Chó');
INSERT dbo.DichVu(ten,nhom_dich_vu,thoi_luong_phut,gia) VALUES(N'Ops Bath','GROOMING',30,150000),(N'Ops Trim','GROOMING',30,100000);
INSERT dbo.KyNangNhanVien(ma_nhan_vien,ma_dich_vu) VALUES(2,1),(2,2);
INSERT dbo.GioMoCua(thu_trong_tuan,gio_mo_cua,gio_dong_cua,da_dong_cua)
VALUES(0,'08:00','18:00',0),(1,'08:00','18:00',0),(2,'08:00','18:00',0),(3,'08:00','18:00',0),(4,'08:00','18:00',0),(5,'08:00','18:00',0),(6,'08:00','18:00',0);
INSERT dbo.CaLamViec(ma_nhan_vien,ngay_lam_viec,gio_bat_dau,gio_ket_thuc) VALUES(2,'20990601','08:00','18:00');
INSERT dbo.PhongLuuTru(ky_hieu_phong,gia_moi_ngay,trang_thai) VALUES(N'OPS-01',100000,'AVAILABLE');

DECLARE @items dbo.ServiceBookingItems, @aid INT, @pid INT, @original INT, @key UNIQUEIDENTIFIER;
INSERT @items VALUES(1,2,'2099-06-01T09:00:00','2099-06-01T09:30:00'),(2,2,'2099-06-01T10:00:00','2099-06-01T10:30:00');
EXEC dbo.BookServiceAppointment @customer_id=3,@pet_id=1,@items=@items,@appointment_id=@aid OUTPUT;
IF @aid<>1 THROW 51201, 'Fixture must start on an empty database.', 1;
DELETE @items;
INSERT @items VALUES(1,2,'2099-06-01T11:00:00','2099-06-01T11:30:00');
EXEC dbo.BookServiceAppointment @customer_id=3,@pet_id=2,@items=@items,@appointment_id=@aid OUTPUT;
EXEC dbo.BookBoardingAppointment @customer_id=3,@pet_id=2,@room_id=1,@check_in_date='20990602',@check_out_date='20990604',@appointment_id=@aid OUTPUT;

SET @key=NEWID();
EXEC dbo.RecordPayment @appointment_id=1,@amount=200000,@method='CASH',@payment_key=@key,@payment_id=@original OUTPUT;
EXEC dbo.SetPaymentStatus @payment_id=@original,@status='PAID';
SET @key=NEWID();
EXEC dbo.RecordPayment @appointment_id=2,@amount=150000,@method='CASH',@payment_key=@key,@payment_id=@pid OUTPUT;
EXEC dbo.SetPaymentStatus @payment_id=@pid,@status='PAID';
SET @key=NEWID();
EXEC dbo.RecordPayment @appointment_id=1,@amount=50000,@method='CASH',@payment_key=@key,@payment_id=@pid OUTPUT,@payment_type='REFUND',@original_payment_id=@original;
EXEC dbo.SetPaymentStatus @payment_id=@pid,@status='PAID';
-- These two attempts must not enter collected revenue.
SET @key=NEWID();
EXEC dbo.RecordPayment @appointment_id=1,@amount=10000,@method='CASH',@payment_key=@key,@payment_id=@pid OUTPUT;
SET @key=NEWID();
EXEC dbo.RecordPayment @appointment_id=1,@amount=1000,@method='CASH',@payment_key=@key,@payment_id=@pid OUTPUT;
EXEC dbo.SetPaymentStatus @payment_id=@pid,@status='FAILED';
