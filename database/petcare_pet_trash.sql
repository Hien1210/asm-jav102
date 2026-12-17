-- Apply to PetCare after petcare.sql. Keep the same ID and all pet details.
IF COL_LENGTH('dbo.ThuCung','xoa_luc') IS NULL
    ALTER TABLE dbo.ThuCung ADD xoa_luc datetime2 NULL;
GO
CREATE OR ALTER PROCEDURE dbo.SetPetTrash @pet int, @owner int, @deleted bit
AS
BEGIN
    SET XACT_ABORT ON;
    SET NOCOUNT ON;
    BEGIN TRAN;
    UPDATE p SET xoa_luc=CASE WHEN @deleted=1 THEN DATEADD(hour,7,SYSUTCDATETIME()) END
    FROM dbo.ThuCung p
    WHERE p.ma_thu_cung=@pet AND p.ma_chu_so_huu=@owner
      AND ((@deleted=0 AND p.xoa_luc IS NOT NULL)
        OR (@deleted=1 AND p.xoa_luc IS NULL AND NOT EXISTS (
            SELECT 1 FROM dbo.LichHen WITH (UPDLOCK,HOLDLOCK) WHERE ma_thu_cung=@pet)));
    IF @@ROWCOUNT<>1 THROW 51205, 'Pet unavailable or has appointments', 1;
    COMMIT;
END;
GO
GRANT EXECUTE ON dbo.SetPetTrash TO petcare_booking_app;
GO
CREATE OR ALTER TRIGGER dbo.TR_BlockTrashedPetBooking ON dbo.LichHen AFTER INSERT,UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN dbo.ThuCung p ON p.ma_thu_cung=i.ma_thu_cung
               WHERE p.xoa_luc IS NOT NULL)
        THROW 51206, 'Restore the pet before booking', 1;
END;
GO
