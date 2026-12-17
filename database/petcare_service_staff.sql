-- Apply in PetCare after petcare.sql. Existing assignments and appointments are retained.
CREATE OR ALTER PROCEDURE dbo.SetServiceStaff
    @actor int, @staff int, @service int, @assign bit
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRAN;
    IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan=@actor AND dang_hoat_dong=1
        AND (vai_tro='ADMIN' OR (vai_tro='STAFF' AND @actor=@staff AND @assign=1)))
        THROW 51201, 'Invalid assignment actor', 1;
    IF NOT EXISTS (SELECT 1 FROM dbo.TaiKhoan WHERE ma_tai_khoan=@staff AND vai_tro='STAFF' AND dang_hoat_dong=1)
        OR NOT EXISTS (SELECT 1 FROM dbo.DichVu WHERE ma_dich_vu=@service AND dang_hoat_dong=1 AND nhom_dich_vu<>'BOARDING')
        THROW 51202, 'Invalid staff or service', 1;
    IF @assign=1
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM dbo.KyNangNhanVien WITH (UPDLOCK,HOLDLOCK)
                       WHERE ma_nhan_vien=@staff AND ma_dich_vu=@service)
            INSERT dbo.KyNangNhanVien(ma_nhan_vien,ma_dich_vu) VALUES (@staff,@service);
    END
    ELSE
        DELETE dbo.KyNangNhanVien WHERE ma_nhan_vien=@staff AND ma_dich_vu=@service;
    COMMIT;
END;
GO
GRANT EXECUTE ON dbo.SetServiceStaff TO petcare_admin_app;
GO
CREATE OR ALTER PROCEDURE dbo.ListServiceSlots
    @staff int, @service int, @pet int, @owner int, @day date
AS
BEGIN
    SET NOCOUNT ON;
    ;WITH ticks AS (
        SELECT 0 AS n UNION ALL SELECT n+1 FROM ticks WHERE n<95
    ), slots AS (
        SELECT DATEADD(minute,n*15,DATEADD(day,day_offset,CAST(@day AS datetime2))) AS starts
        FROM ticks CROSS JOIN (VALUES(0),(1),(2),(3),(4),(5),(6)) days(day_offset)
    )
    SELECT DISTINCT starts, e.ends
    FROM slots
    JOIN dbo.DichVu d ON d.ma_dich_vu=@service AND d.dang_hoat_dong=1 AND d.nhom_dich_vu<>'BOARDING'
    JOIN dbo.KyNangNhanVien k ON k.ma_dich_vu=d.ma_dich_vu AND k.ma_nhan_vien=@staff
    JOIN dbo.TaiKhoan u ON u.ma_tai_khoan=@staff AND u.vai_tro='STAFF' AND u.dang_hoat_dong=1
    JOIN dbo.CaLamViec c ON c.ma_nhan_vien=@staff AND c.ngay_lam_viec=CAST(starts AS date)
    JOIN dbo.GioMoCua g ON g.thu_trong_tuan=DATEDIFF(day,'19000107',starts)%7 AND g.da_dong_cua=0
    CROSS APPLY (SELECT DATEADD(minute,d.thoi_luong_phut,starts) AS ends) e
    WHERE starts>DATEADD(hour,7,SYSUTCDATETIME()) AND CAST(e.ends AS date)=c.ngay_lam_viec
      AND EXISTS (SELECT 1 FROM dbo.ThuCung WHERE ma_thu_cung=@pet AND ma_chu_so_huu=@owner)
      AND CAST(starts AS time)>=c.gio_bat_dau AND CAST(e.ends AS time)<=c.gio_ket_thuc
      AND CAST(starts AS time)>=g.gio_mo_cua AND CAST(e.ends AS time)<=g.gio_dong_cua
      AND NOT EXISTS (
        SELECT 1 FROM dbo.ChiTietLichHen x JOIN dbo.LichHen a ON a.ma_lich_hen=x.ma_lich_hen
        WHERE a.trang_thai IN ('PENDING','CONFIRMED','CHECKED_IN','IN_PROGRESS')
          AND x.trang_thai_chi_tiet<>'CANCELLED' AND (x.ma_nhan_vien=@staff OR a.ma_thu_cung=@pet)
          AND x.bat_dau_du_kien<e.ends AND x.ket_thuc_du_kien>starts)
    ORDER BY starts;
END;
GO
GRANT EXECUTE ON dbo.ListServiceSlots TO petcare_booking_app;
GO
