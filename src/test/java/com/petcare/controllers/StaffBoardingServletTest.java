package com.petcare.controllers;

import java.sql.Date;
import java.time.LocalDate;
import java.util.*;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class StaffBoardingServletTest {
    @Test void roomMustBeFreeOnArrival() {
        var day=LocalDate.of(2026,12,17);
        Map<String,Object> row=new HashMap<>();
        row.put("appointment_id",1);
        row.put("room_code","BC-DEMO");
        row.put("arrival",Date.valueOf(day));
        row.put("booking_state","PENDING");
        assertEquals("CONFIRMED", StaffBoardingServlet.next(row,day.minusDays(1),Set.of()));
        row.put("booking_state","CONFIRMED");
        assertEquals("",StaffBoardingServlet.next(row,day.minusDays(1),Set.of()));
        assertEquals("",StaffBoardingServlet.next(row,day,Set.of("BC-DEMO")));
        assertEquals("CHECKED_IN",StaffBoardingServlet.next(row,day,Set.of()));
        row.put("booking_state","CHECKED_IN");
        assertEquals("COMPLETED",StaffBoardingServlet.next(row,day,Set.of("BC-DEMO")));
        row.put("booking_state","COMPLETED");
        assertEquals("",StaffBoardingServlet.next(row,day,Set.of()));
    }
}
