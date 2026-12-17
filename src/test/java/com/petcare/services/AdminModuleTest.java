package com.petcare.services;

import org.junit.jupiter.api.Test;
import java.util.*;
import static org.junit.jupiter.api.Assertions.*;

class AdminModuleTest {
    @Test void distinguishesVietnameseTablesFromSqlProcedureSuffixes() {
        assertEquals("CaLamViec", AdminModule.SHIFTS.getTable());
        assertEquals("Shifts", AdminModule.SHIFTS.getProcedureSuffix());
        assertEquals("Services", AdminModule.SERVICES.getProcedureSuffix());
        assertEquals("Combos", AdminModule.COMBOS.getProcedureSuffix());
        assertEquals("Rooms", AdminModule.ROOMS.getProcedureSuffix());
        assertEquals("Pets", AdminModule.PETS.getProcedureSuffix());
    }

    private Map<String,String> service() {
        return new HashMap<>(Map.of("ten","Tắm sấy","nhom_dich_vu","GROOMING","thoi_luong_phut","30","gia","120000","dang_hoat_dong","1"));
    }
    @Test void acceptsValidServiceAndNormalizesOptionalFields() {
        var result=AdminModule.SERVICES.validate(service());
        assertEquals(30,result.get("thoi_luong_phut"));
        assertNull(result.get("mo_ta"));
    }
    @Test void rejectsInvalidServiceValues() {
        for(var invalid:Map.of("ten","x".repeat(101),"nhom_dich_vu","ADMIN","thoi_luong_phut","0","gia","-1","dang_hoat_dong","true").entrySet()) {
            var data=service(); data.put(invalid.getKey(),invalid.getValue());
            assertThrows(IllegalArgumentException.class,()->AdminModule.SERVICES.validate(data),invalid.getKey());
        }
    }
    @Test void rejectsMoneyOverflowAndFractionsBelowCent() {
        for(String value:List.of("100000000","1.001","NaN","1e1000000")) {
            var data=service(); data.put("gia",value);
            assertThrows(IllegalArgumentException.class,()->AdminModule.SERVICES.validate(data));
        }
    }
    @Test void rejectsOvernightOrEmptyShifts() {
        for(String end:List.of("09:00","08:00")) {
            var data=Map.of("ma_nhan_vien","2","ngay_lam_viec","2026-12-01","gio_bat_dau","09:00","gio_ket_thuc",end);
            assertThrows(IllegalArgumentException.class,()->AdminModule.SHIFTS.validate(data));
        }
    }
    @Test void rejectsUnknownRoomStatus() {
        assertThrows(IllegalArgumentException.class,()->AdminModule.ROOMS.validate(Map.of("ky_hieu_phong","A1","gia_moi_ngay","100","trang_thai","FREE")));
    }
    @Test void rejectsFutureBirthDateAndZeroWeight() {
        var data=new HashMap<>(Map.of("ma_chu_so_huu","5","ten","Miu","loai_thu_cung","Mèo","ngay_sinh","9999-12-31"));
        assertThrows(IllegalArgumentException.class,()->AdminModule.PETS.validate(data));
        data.remove("ngay_sinh"); data.put("can_nang_kg","0");
        assertThrows(IllegalArgumentException.class,()->AdminModule.PETS.validate(data));
    }
}
