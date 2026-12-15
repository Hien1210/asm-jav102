-- Nâng cấp PetCare hiện có sang tên bảng và cột tiếng Việt.
-- Mở file này trong SSMS và Execute một lần trên instance chứa database PetCare.
USE [PetCare];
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

BEGIN TRY
    BEGIN TRANSACTION;
    EXEC sys.sp_executesql N'DECLARE @names TABLE (old_name SYSNAME PRIMARY KEY, new_name SYSNAME NOT NULL);
INSERT @names VALUES
    (N''Users'', N''TaiKhoan''),
    (N''Pets'', N''ThuCung''),
    (N''Services'', N''DichVu''),
    (N''Combos'', N''GoiDichVu''),
    (N''ComboServices'', N''ChiTietGoiDichVu''),
    (N''StaffSkills'', N''KyNangNhanVien''),
    (N''Shifts'', N''CaLamViec''),
    (N''BusinessHours'', N''GioMoCua''),
    (N''Rooms'', N''PhongLuuTru''),
    (N''Appointments'', N''LichHen''),
    (N''AppointmentServices'', N''ChiTietLichHen''),
    (N''Payments'', N''ThanhToan''),
    (N''Notifications'', N''ThongBao''),
    (N''UserTokens'', N''MaXacThuc'');

BEGIN TRY
    BEGIN TRANSACTION;

    IF OBJECT_ID(N''dbo.BoardingDetails'', ''V'') IS NULL
       OR OBJECT_ID(N''dbo.AssertPetCareIntegrity'', ''P'') IS NULL
       OR (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID(N''dbo'') AND name <> N''sysdiagrams'') <> 14
        THROW 51172, ''Expected the installed PetCare schema with 14 tables.'', 1;

    IF NOT EXISTS (SELECT 1 FROM @names WHERE OBJECT_ID(N''dbo.'' + new_name, ''U'') IS NULL
        OR OBJECT_ID(N''dbo.'' + old_name) IS NOT NULL)
    BEGIN
        COMMIT;
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM @names WHERE OBJECT_ID(N''dbo.'' + old_name, ''U'') IS NULL
        OR OBJECT_ID(N''dbo.'' + new_name) IS NOT NULL)
        THROW 51173, ''Unexpected mix of old and new table names.'', 1;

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
    WHERE o.schema_id = SCHEMA_ID(N''dbo'') AND o.is_ms_shipped = 0
        -- Database Diagrams belongs to SSMS and keeps its own schema.
        AND o.name NOT IN (N''sp_alterdiagram'', N''sp_creatediagram'', N''sp_dropdiagram'',
            N''sp_helpdiagramdefinition'', N''sp_helpdiagrams'', N''sp_renamediagram'',
            N''sp_upgraddiagrams'', N''fn_diagramobjects'')
        AND o.type IN (''P'', ''V'', ''TR'', ''FN'', ''IF'', ''TF'') AND m.definition IS NOT NULL;

    DECLARE @old SYSNAME, @new SYSNAME, @qualified NVARCHAR(300);
    DECLARE table_names CURSOR LOCAL FAST_FORWARD FOR
        SELECT old_name, new_name FROM @names ORDER BY LEN(old_name) DESC, old_name;
    OPEN table_names;
    FETCH NEXT FROM table_names INTO @old, @new;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @qualified = N''dbo.'' + QUOTENAME(@old);
        EXEC sys.sp_rename @objname = @qualified, @newname = @new, @objtype = ''OBJECT'';
        UPDATE @modules
        SET updated_definition = REPLACE(REPLACE(REPLACE(REPLACE(updated_definition,
            N''dbo.'' + @old, N''dbo.'' + @new),
            N''dbo.'' + QUOTENAME(@old), N''dbo.'' + QUOTENAME(@new)),
            N''[dbo].'' + @old, N''[dbo].'' + @new),
            N''[dbo].'' + QUOTENAME(@old), N''[dbo].'' + QUOTENAME(@new));
        FETCH NEXT FROM table_names INTO @old, @new;
    END;
    CLOSE table_names;
    DEALLOCATE table_names;

    DECLARE @definition NVARCHAR(MAX), @object_id INT, @disabled SYSNAME, @restore NVARCHAR(600);
    DECLARE updated_modules CURSOR LOCAL FAST_FORWARD FOR
        SELECT m.object_id, m.updated_definition, m.disabled_trigger
        FROM @modules m JOIN sys.objects o ON o.object_id = m.object_id
        WHERE m.original_definition <> m.updated_definition
        ORDER BY CASE o.type WHEN ''V'' THEN 1 WHEN ''TR'' THEN 3 ELSE 2 END, m.object_id;
    OPEN updated_modules;
    FETCH NEXT FROM updated_modules INTO @object_id, @definition, @disabled;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Định nghĩa có thể bắt đầu bằng chú thích. Chỉ đổi từ khóa ở khai báo module.
        DECLARE @kind NVARCHAR(12), @name SYSNAME, @header_at INT, @prefix NVARCHAR(MAX);
        SELECT @name = name, @kind = CASE type WHEN ''P'' THEN N''PROCEDURE''
            WHEN ''V'' THEN N''VIEW'' WHEN ''TR'' THEN N''TRIGGER'' ELSE N''FUNCTION'' END
        FROM sys.objects WHERE object_id = @object_id;
        SET @header_at = COALESCE(
            NULLIF(CHARINDEX(@kind + N'' dbo.'' + @name, @definition), 0),
            NULLIF(CHARINDEX(@kind + N'' dbo.'' + QUOTENAME(@name), @definition), 0));
        SET @prefix = RTRIM(LEFT(@definition, @header_at - 1));
        IF UPPER(RIGHT(@prefix, 6)) = N''CREATE''
            SET @definition = STUFF(@definition, LEN(@prefix) - 5, 6, N''ALTER'');
        ELSE IF @prefix IS NULL OR UPPER(RIGHT(@prefix, 5)) <> N''ALTER''
        BEGIN
            DECLARE @message NVARCHAR(2048) = N''Unexpected definition for dbo.'' + @name;
            THROW 51174, @message, 1;
        END;

        BEGIN TRY
            EXEC sys.sp_executesql @definition;
        END TRY
        BEGIN CATCH
            DECLARE @module_error NVARCHAR(2048) = N''dbo.'' + @name + N'': '' + ERROR_MESSAGE();
            THROW 51177, @module_error, 1;
        END CATCH;
        IF @disabled IS NOT NULL
        BEGIN
            SELECT @restore = N''DISABLE TRIGGER dbo.'' + QUOTENAME(@disabled)
                + N'' ON dbo.'' + QUOTENAME(OBJECT_NAME(parent_id))
            FROM sys.triggers WHERE object_id = @object_id;
            EXEC sys.sp_executesql @restore;
        END;
        FETCH NEXT FROM updated_modules INTO @object_id, @definition, @disabled;
    END;
    CLOSE updated_modules;
    DEALLOCATE updated_modules;

    EXEC sys.sp_executesql N''EXEC dbo.AssertPetCareIntegrity;'';
    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
';

    EXEC sys.sp_executesql N'DECLARE @names TABLE (old_name SYSNAME PRIMARY KEY, new_name SYSNAME NOT NULL);
INSERT @names VALUES
    (N''failed_attempts'', N''so_lan_that_bai''),
    (N''actual_check_in'', N''nhan_phong_thuc_te''),
    (N''actual_check_out'', N''tra_phong_thuc_te''),
    (N''adjustment_amount'', N''tien_dieu_chinh''),
    (N''amount'', N''so_tien''),
    (N''appointment_id'', N''ma_lich_hen''),
    (N''appointment_type'', N''loai_lich_hen''),
    (N''avatar_url'', N''duong_dan_anh_dai_dien''),
    (N''banner_url'', N''duong_dan_anh_bia''),
    (N''birth_date'', N''ngay_sinh''),
    (N''breed'', N''giong''),
    (N''cancel_reason'', N''ly_do_huy''),
    (N''category'', N''nhom_dich_vu''),
    (N''channel'', N''kenh''),
    (N''check_in_date'', N''ngay_nhan_phong''),
    (N''check_out_date'', N''ngay_tra_phong''),
    (N''close_time'', N''gio_dong_cua''),
    (N''combo_id'', N''ma_goi_dich_vu''),
    (N''combo_price_at_booking'', N''gia_goi_khi_dat''),
    (N''content'', N''noi_dung''),
    (N''created_at'', N''ngay_tao''),
    (N''customer_id'', N''ma_khach_hang''),
    (N''daily_rate'', N''gia_moi_ngay''),
    (N''daily_rate_at_booking'', N''gia_moi_ngay_khi_dat''),
    (N''day_of_week'', N''thu_trong_tuan''),
    (N''description'', N''mo_ta''),
    (N''duration_minutes'', N''thoi_luong_phut''),
    (N''email'', N''thu_dien_tu''),
    (N''end_time'', N''gio_ket_thuc''),
    (N''expires_at'', N''het_han_luc''),
    (N''full_name'', N''ho_ten''),
    (N''is_active'', N''dang_hoat_dong''),
    (N''is_closed'', N''da_dong_cua''),
    (N''line_status'', N''trang_thai_chi_tiet''),
    (N''media_updated_at'', N''cap_nhat_anh_luc''),
    (N''medical_notes'', N''ghi_chu_suc_khoe''),
    (N''method'', N''phuong_thuc''),
    (N''name'', N''ten''),
    (N''notification_id'', N''ma_thong_bao''),
    (N''open_time'', N''gio_mo_cua''),
    (N''original_payment_id'', N''ma_thanh_toan_goc''),
    (N''owner_id'', N''ma_chu_so_huu''),
    (N''paid_at'', N''thanh_toan_luc''),
    (N''password_hash'', N''mat_khau_bam''),
    (N''payment_id'', N''ma_thanh_toan''),
    (N''payment_key'', N''khoa_thanh_toan''),
    (N''payment_type'', N''loai_thanh_toan''),
    (N''pet_id'', N''ma_thu_cung''),
    (N''phone'', N''so_dien_thoai''),
    (N''price'', N''gia''),
    (N''price_at_booking'', N''gia_khi_dat''),
    (N''purpose'', N''muc_dich''),
    (N''rating'', N''diem_danh_gia''),
    (N''review_comment'', N''nhan_xet_danh_gia''),
    (N''review_created_at'', N''danh_gia_luc''),
    (N''review_id'', N''ma_danh_gia''),
    (N''role'', N''vai_tro''),
    (N''room_code'', N''ky_hieu_phong''),
    (N''room_id'', N''ma_phong''),
    (N''room_type'', N''loai_phong''),
    (N''scheduled_end'', N''ket_thuc_du_kien''),
    (N''scheduled_start'', N''bat_dau_du_kien''),
    (N''service_id'', N''ma_dich_vu''),
    (N''shift_id'', N''ma_ca''),
    (N''species'', N''loai_thu_cung''),
    (N''staff_id'', N''ma_nhan_vien''),
    (N''start_time'', N''gio_bat_dau''),
    (N''status'', N''trang_thai''),
    (N''subtotal_amount'', N''tien_tam_tinh''),
    (N''token_hash'', N''ma_xac_thuc_bam''),
    (N''token_id'', N''ma_ban_ghi_xac_thuc''),
    (N''total_amount'', N''tong_tien''),
    (N''transaction_ref'', N''ma_tham_chieu_giao_dich''),
    (N''type'', N''loai''),
    (N''updated_at'', N''cap_nhat_luc''),
    (N''used_at'', N''su_dung_luc''),
    (N''user_id'', N''ma_tai_khoan''),
    (N''weight_kg'', N''can_nang_kg''),
    (N''work_date'', N''ngay_lam_viec''),
    (N''comment'', N''nhan_xet'');

BEGIN TRY
    BEGIN TRANSACTION;
    IF OBJECT_ID(N''dbo.TaiKhoan'', ''U'') IS NULL OR OBJECT_ID(N''dbo.MaXacThuc'', ''U'') IS NULL
        OR (SELECT COUNT(*) FROM sys.tables WHERE schema_id = SCHEMA_ID(N''dbo'') AND name <> N''sysdiagrams'') <> 14
        THROW 51175, ''Apply the PetCare table rename migration first.'', 1;

    DECLARE @columns TABLE (table_name SYSNAME, old_name SYSNAME, new_name SYSNAME);
    INSERT @columns
    SELECT t.name, c.name, n.new_name
    FROM sys.tables t JOIN sys.columns c ON c.object_id = t.object_id
    JOIN @names n ON n.old_name = c.name
    WHERE t.schema_id = SCHEMA_ID(N''dbo'') AND t.name <> N''sysdiagrams'';

    IF EXISTS (
        SELECT 1 FROM sys.tables t JOIN sys.columns c ON t.object_id = c.object_id
        WHERE t.schema_id = SCHEMA_ID(N''dbo'') AND t.name <> N''sysdiagrams''
        AND NOT EXISTS (SELECT 1 FROM @names n WHERE c.name IN (n.old_name, n.new_name))
    )
        THROW 51176, ''Unexpected column in PetCare schema.'', 1;

    IF NOT EXISTS (SELECT 1 FROM @columns)
    BEGIN
        COMMIT;
        PRINT N''PetCare đã dùng tên cột tiếng Việt.'';
        RETURN;
    END;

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
    WHERE o.schema_id = SCHEMA_ID(N''dbo'') AND o.is_ms_shipped = 0
        -- Database Diagrams belongs to SSMS and keeps its own schema.
        AND o.name NOT IN (N''sp_alterdiagram'', N''sp_creatediagram'', N''sp_dropdiagram'',
            N''sp_helpdiagramdefinition'', N''sp_helpdiagrams'', N''sp_renamediagram'',
            N''sp_upgraddiagrams'', N''fn_diagramobjects'')
        AND o.type IN (''P'', ''V'', ''TR'', ''FN'', ''IF'', ''TF'') AND m.definition IS NOT NULL;

    -- SQL Server blocks renaming columns referenced by CHECK expressions or filtered indexes.
    DECLARE @checks TABLE (
        object_id INT PRIMARY KEY, table_name SYSNAME, check_name SYSNAME,
        definition NVARCHAR(MAX), is_disabled BIT, is_not_trusted BIT, is_not_for_replication BIT
    );
    INSERT @checks
    SELECT c.object_id, t.name, c.name, c.definition, c.is_disabled, c.is_not_trusted, c.is_not_for_replication
    FROM sys.check_constraints c JOIN sys.tables t ON t.object_id = c.parent_object_id
    WHERE t.schema_id = SCHEMA_ID(N''dbo'')
        AND EXISTS (SELECT 1 FROM @columns n WHERE n.table_name = t.name);

    DECLARE @ddl NVARCHAR(MAX);
    SELECT @ddl = STRING_AGG(CONVERT(NVARCHAR(MAX), N''ALTER TABLE dbo.'' + QUOTENAME(table_name)
        + N'' DROP CONSTRAINT '' + QUOTENAME(check_name) + N'';''), NCHAR(10)) FROM @checks;
    IF @ddl IS NOT NULL EXEC sys.sp_executesql @ddl;

    DECLARE @filtered_indexes TABLE (table_name SYSNAME, index_name SYSNAME, create_sql NVARCHAR(1000));
    INSERT @filtered_indexes VALUES
        (N''ThanhToan'', N''UX_Payments_TransactionRef'', N''CREATE UNIQUE INDEX UX_Payments_TransactionRef ON dbo.ThanhToan(ma_tham_chieu_giao_dich) WHERE ma_tham_chieu_giao_dich IS NOT NULL;''),
        (N''LichHen'', N''UX_Appointments_ReviewId'', N''CREATE UNIQUE INDEX UX_Appointments_ReviewId ON dbo.LichHen(ma_danh_gia) WHERE ma_danh_gia IS NOT NULL;''),
        (N''LichHen'', N''IX_Appointments_Boarding_Room_Date'', N''CREATE INDEX IX_Appointments_Boarding_Room_Date ON dbo.LichHen(ma_phong,ngay_nhan_phong,ngay_tra_phong) WHERE ma_phong IS NOT NULL;'');
    DELETE f FROM @filtered_indexes f
    WHERE NOT EXISTS (SELECT 1 FROM sys.indexes i WHERE i.name = f.index_name
        AND i.object_id = OBJECT_ID(N''dbo.'' + f.table_name));
    SELECT @ddl = STRING_AGG(CONVERT(NVARCHAR(MAX), N''DROP INDEX '' + QUOTENAME(index_name)
        + N'' ON dbo.'' + QUOTENAME(table_name) + N'';''), NCHAR(10)) FROM @filtered_indexes;
    IF @ddl IS NOT NULL EXEC sys.sp_executesql @ddl;

    DECLARE @restore_total BIT = 0;
    IF COL_LENGTH(N''dbo.LichHen'', N''total_amount'') IS NOT NULL
    BEGIN
        SET @restore_total = 1;
        ALTER TABLE dbo.LichHen DROP COLUMN total_amount;
        DELETE FROM @columns WHERE table_name = N''LichHen'' AND old_name = N''total_amount'';
    END;

    DECLARE @table SYSNAME, @column SYSNAME, @new_column SYSNAME, @qualified NVARCHAR(776);
    DECLARE table_columns CURSOR LOCAL FAST_FORWARD FOR SELECT table_name, old_name, new_name FROM @columns;
    OPEN table_columns;
    FETCH NEXT FROM table_columns INTO @table, @column, @new_column;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @qualified = N''dbo.'' + QUOTENAME(@table) + N''.'' + QUOTENAME(@column);
        EXEC sys.sp_rename @objname = @qualified, @newname = @new_column, @objtype = ''COLUMN'';
        FETCH NEXT FROM table_columns INTO @table, @column, @new_column;
    END;
    CLOSE table_columns;
    DEALLOCATE table_columns;

    IF @restore_total = 1
        EXEC sys.sp_executesql N''ALTER TABLE dbo.LichHen ADD tong_tien
            AS CONVERT(DECIMAL(12,2), tien_tam_tinh + tien_dieu_chinh) PERSISTED;'';

    -- Match whole SQL identifiers and preserve existing named procedure parameters.
    DECLARE @pattern NVARCHAR(256);
    DECLARE column_names CURSOR LOCAL FAST_FORWARD FOR SELECT old_name, new_name FROM @names;
    OPEN column_names;
    FETCH NEXT FROM column_names INTO @column, @new_column;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @pattern = N''%[^a-zA-Z0-9_@]'' + REPLACE(@column, N''_'', N''[_]'') + N''[^a-zA-Z0-9_]%'';
        WHILE EXISTS (SELECT 1 FROM @modules
            WHERE PATINDEX(@pattern, (N'' '' + updated_definition + N'' '') COLLATE Latin1_General_100_BIN2) > 0)
        BEGIN
            UPDATE m
            SET updated_definition = STUFF(m.updated_definition, hit.position, LEN(@column), @new_column)
            FROM @modules m
            CROSS APPLY (SELECT PATINDEX(@pattern,
                (N'' '' + m.updated_definition + N'' '') COLLATE Latin1_General_100_BIN2)) hit(position)
            WHERE hit.position > 0;
        END;
        WHILE EXISTS (SELECT 1 FROM @checks
            WHERE PATINDEX(@pattern, (N'' '' + definition + N'' '') COLLATE Latin1_General_100_BIN2) > 0)
        BEGIN
            UPDATE c
            SET definition = STUFF(c.definition, hit.position, LEN(@column), @new_column)
            FROM @checks c
            CROSS APPLY (SELECT PATINDEX(@pattern,
                (N'' '' + c.definition + N'' '') COLLATE Latin1_General_100_BIN2)) hit(position)
            WHERE hit.position > 0;
        END;
        FETCH NEXT FROM column_names INTO @column, @new_column;
    END;
    CLOSE column_names;
    DEALLOCATE column_names;

    DECLARE @definition NVARCHAR(MAX), @object_id INT, @disabled SYSNAME, @restore NVARCHAR(600);
    DECLARE updated_modules CURSOR LOCAL FAST_FORWARD FOR
        SELECT m.object_id, m.updated_definition, m.disabled_trigger
        FROM @modules m JOIN sys.objects o ON o.object_id = m.object_id
        WHERE m.original_definition <> m.updated_definition
        ORDER BY CASE o.type WHEN ''V'' THEN 1 WHEN ''TR'' THEN 3 ELSE 2 END, m.object_id;
    OPEN updated_modules;
    FETCH NEXT FROM updated_modules INTO @object_id, @definition, @disabled;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Định nghĩa có thể bắt đầu bằng chú thích. Chỉ đổi từ khóa ở khai báo module.
        DECLARE @kind NVARCHAR(12), @name SYSNAME, @header_at INT, @prefix NVARCHAR(MAX);
        SELECT @name = name, @kind = CASE type WHEN ''P'' THEN N''PROCEDURE''
            WHEN ''V'' THEN N''VIEW'' WHEN ''TR'' THEN N''TRIGGER'' ELSE N''FUNCTION'' END
        FROM sys.objects WHERE object_id = @object_id;
        SET @header_at = COALESCE(
            NULLIF(CHARINDEX(@kind + N'' dbo.'' + @name, @definition), 0),
            NULLIF(CHARINDEX(@kind + N'' dbo.'' + QUOTENAME(@name), @definition), 0));
        SET @prefix = RTRIM(LEFT(@definition, @header_at - 1));
        IF UPPER(RIGHT(@prefix, 6)) = N''CREATE''
            SET @definition = STUFF(@definition, LEN(@prefix) - 5, 6, N''ALTER'');
        ELSE IF @prefix IS NULL OR UPPER(RIGHT(@prefix, 5)) <> N''ALTER''
        BEGIN
            DECLARE @message NVARCHAR(2048) = N''Unexpected definition for dbo.'' + @name;
            THROW 51174, @message, 1;
        END;

        IF @name = N''BookServiceAppointment''
        BEGIN
            SET @definition = REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(@definition,
                N''i.ma_dich_vu'', N''i.service_id''), N''i.ma_nhan_vien'', N''i.staff_id''),
                N''i.bat_dau_du_kien'', N''i.scheduled_start''), N''i.ket_thuc_du_kien'', N''i.scheduled_end''),
                N''SELECT ma_dich_vu FROM @items'', N''SELECT service_id FROM @items'');
        END;
        BEGIN TRY
            EXEC sys.sp_executesql @definition;
        END TRY
        BEGIN CATCH
            DECLARE @module_error NVARCHAR(2048) = N''dbo.'' + @name + N'': '' + ERROR_MESSAGE();
            THROW 51177, @module_error, 1;
        END CATCH;
        IF @disabled IS NOT NULL
        BEGIN
            SELECT @restore = N''DISABLE TRIGGER dbo.'' + QUOTENAME(@disabled)
                + N'' ON dbo.'' + QUOTENAME(OBJECT_NAME(parent_id))
            FROM sys.triggers WHERE object_id = @object_id;
            EXEC sys.sp_executesql @restore;
        END;
        FETCH NEXT FROM updated_modules INTO @object_id, @definition, @disabled;
    END;
    CLOSE updated_modules;
    DEALLOCATE updated_modules;

    SELECT @ddl = STRING_AGG(CONVERT(NVARCHAR(MAX), create_sql), NCHAR(10)) FROM @filtered_indexes;
    IF @ddl IS NOT NULL EXEC sys.sp_executesql @ddl;
    SELECT @ddl = STRING_AGG(CONVERT(NVARCHAR(MAX), N''ALTER TABLE dbo.'' + QUOTENAME(table_name)
        + CASE WHEN is_not_trusted = 1 THEN N'' WITH NOCHECK'' ELSE N'' WITH CHECK'' END
        + N'' ADD CONSTRAINT '' + QUOTENAME(check_name) + N'' CHECK ''
        + CASE WHEN is_not_for_replication = 1 THEN N''NOT FOR REPLICATION '' ELSE N'''' END
        + definition + N'';''
        + CASE WHEN is_disabled = 1 THEN N''ALTER TABLE dbo.'' + QUOTENAME(table_name)
            + N'' NOCHECK CONSTRAINT '' + QUOTENAME(check_name) + N'';'' ELSE N'''' END), NCHAR(10))
    FROM @checks;
    IF @ddl IS NOT NULL EXEC sys.sp_executesql @ddl;
    EXEC sys.sp_executesql N''EXEC dbo.AssertPetCareIntegrity;'';
    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
';
    COMMIT;
    PRINT N'Đã hoàn tất cập nhật tên bảng và cột PetCare.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    THROW;
END CATCH;
