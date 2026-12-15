-- Chọn database PetCare hiện có trước khi chạy.
SET NOCOUNT ON;
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;

IF @@TRANCOUNT <> 0
    THROW 51171, 'Run this migration outside an existing transaction.', 1;

DECLARE @names TABLE (old_name SYSNAME PRIMARY KEY, new_name SYSNAME NOT NULL);
INSERT @names VALUES
    (N'Users', N'TaiKhoan'),
    (N'Pets', N'ThuCung'),
    (N'Services', N'DichVu'),
    (N'Combos', N'GoiDichVu'),
    (N'ComboServices', N'ChiTietGoiDichVu'),
    (N'StaffSkills', N'KyNangNhanVien'),
    (N'Shifts', N'CaLamViec'),
    (N'BusinessHours', N'GioMoCua'),
    (N'Rooms', N'PhongLuuTru'),
    (N'Appointments', N'LichHen'),
    (N'AppointmentServices', N'ChiTietLichHen'),
    (N'Payments', N'ThanhToan'),
    (N'Notifications', N'ThongBao'),
    (N'UserTokens', N'MaXacThuc');

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N'dbo.BoardingDetails', 'V') IS NULL
       OR OBJECT_ID(N'dbo.AssertPetCareIntegrity', 'P') IS NULL
       OR (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID(N'dbo') AND name <> N'sysdiagrams') <> 14
        THROW 51172, 'Expected the installed PetCare schema with 14 tables.', 1;

    IF NOT EXISTS (SELECT 1 FROM @names WHERE OBJECT_ID(N'dbo.' + new_name, 'U') IS NULL
        OR OBJECT_ID(N'dbo.' + old_name) IS NOT NULL)
    BEGIN
        COMMIT;
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM @names WHERE OBJECT_ID(N'dbo.' + old_name, 'U') IS NULL
        OR OBJECT_ID(N'dbo.' + new_name) IS NOT NULL)
        THROW 51173, 'Unexpected mix of old and new table names.', 1;

    DECLARE @modules TABLE (
        object_id INT PRIMARY KEY,
        original_definition NVARCHAR(MAX) NOT NULL,
        updated_definition NVARCHAR(MAX) NOT NULL,
        disabled_trigger SYSNAME NULL
    );
    INSERT @modules
    SELECT m.object_id, m.definition, m.definition, CASE WHEN t.is_disabled = 1 THEN t.name END
    FROM sys.sql_modules m
    JOIN sys.objects o ON o.object_id = m.object_id
    LEFT JOIN sys.triggers t ON t.object_id = m.object_id
    WHERE o.schema_id = SCHEMA_ID(N'dbo') AND o.is_ms_shipped = 0
        -- Database Diagrams belongs to SSMS and keeps its own schema.
        AND o.name NOT IN (N'sp_alterdiagram', N'sp_creatediagram', N'sp_dropdiagram',
            N'sp_helpdiagramdefinition', N'sp_helpdiagrams', N'sp_renamediagram',
            N'sp_upgraddiagrams', N'fn_diagramobjects')
        AND o.type IN ('P', 'V', 'TR', 'FN', 'IF', 'TF') AND m.definition IS NOT NULL;

    DECLARE @old SYSNAME, @new SYSNAME, @qualified NVARCHAR(300);
    DECLARE table_names CURSOR LOCAL FAST_FORWARD FOR
        SELECT old_name, new_name FROM @names ORDER BY LEN(old_name) DESC, old_name;
    OPEN table_names;
    FETCH NEXT FROM table_names INTO @old, @new;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @qualified = N'dbo.' + QUOTENAME(@old);
        EXEC sys.sp_rename @objname = @qualified, @newname = @new, @objtype = 'OBJECT';
        UPDATE @modules
        SET updated_definition = REPLACE(REPLACE(REPLACE(REPLACE(updated_definition,
            N'dbo.' + @old, N'dbo.' + @new),
            N'dbo.' + QUOTENAME(@old), N'dbo.' + QUOTENAME(@new)),
            N'[dbo].' + @old, N'[dbo].' + @new),
            N'[dbo].' + QUOTENAME(@old), N'[dbo].' + QUOTENAME(@new));
        FETCH NEXT FROM table_names INTO @old, @new;
    END;
    CLOSE table_names;
    DEALLOCATE table_names;

    DECLARE @definition NVARCHAR(MAX), @object_id INT, @disabled SYSNAME, @restore NVARCHAR(600);
    DECLARE updated_modules CURSOR LOCAL FAST_FORWARD FOR
        SELECT m.object_id, m.updated_definition, m.disabled_trigger
        FROM @modules m JOIN sys.objects o ON o.object_id = m.object_id
        WHERE m.original_definition <> m.updated_definition
        ORDER BY CASE o.type WHEN 'V' THEN 1 WHEN 'TR' THEN 3 ELSE 2 END, m.object_id;
    OPEN updated_modules;
    FETCH NEXT FROM updated_modules INTO @object_id, @definition, @disabled;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Định nghĩa có thể bắt đầu bằng chú thích. Chỉ đổi từ khóa ở khai báo module.
        DECLARE @kind NVARCHAR(12), @name SYSNAME, @header_at INT, @prefix NVARCHAR(MAX);
        SELECT @name = name, @kind = CASE type WHEN 'P' THEN N'PROCEDURE'
            WHEN 'V' THEN N'VIEW' WHEN 'TR' THEN N'TRIGGER' ELSE N'FUNCTION' END
        FROM sys.objects WHERE object_id = @object_id;
        SET @header_at = COALESCE(
            NULLIF(CHARINDEX(@kind + N' dbo.' + @name, @definition), 0),
            NULLIF(CHARINDEX(@kind + N' dbo.' + QUOTENAME(@name), @definition), 0));
        SET @prefix = RTRIM(LEFT(@definition, @header_at - 1));
        IF UPPER(RIGHT(@prefix, 6)) = N'CREATE'
            SET @definition = STUFF(@definition, LEN(@prefix) - 5, 6, N'ALTER');
        ELSE IF @prefix IS NULL OR UPPER(RIGHT(@prefix, 5)) <> N'ALTER'
        BEGIN
            DECLARE @message NVARCHAR(2048) = N'Unexpected definition for dbo.' + @name;
            THROW 51174, @message, 1;
        END;

        BEGIN TRY
            EXEC sys.sp_executesql @definition;
        END TRY
        BEGIN CATCH
            DECLARE @module_error NVARCHAR(2048) = N'dbo.' + @name + N': ' + ERROR_MESSAGE();
            THROW 51177, @module_error, 1;
        END CATCH;
        IF @disabled IS NOT NULL
        BEGIN
            SELECT @restore = N'DISABLE TRIGGER dbo.' + QUOTENAME(@disabled)
                + N' ON dbo.' + QUOTENAME(OBJECT_NAME(parent_id))
            FROM sys.triggers WHERE object_id = @object_id;
            EXEC sys.sp_executesql @restore;
        END;
        FETCH NEXT FROM updated_modules INTO @object_id, @definition, @disabled;
    END;
    CLOSE updated_modules;
    DEALLOCATE updated_modules;

    EXEC sys.sp_executesql N'EXEC dbo.AssertPetCareIntegrity;';
    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
