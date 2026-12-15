package com.petcare.models;

import org.junit.jupiter.api.Test;
import java.io.StringWriter;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.*;
import static org.junit.jupiter.api.Assertions.*;

class AdminReportTest {
    @Test void computesNetFromPaidDailyReceiptsAndRefundsAndExportsSameNumbers() throws Exception {
        var day=new AdminReport.Day(LocalDate.of(2026,11,19),new BigDecimal("350000.00"),new BigDecimal("50000.00"),3);
        var report=new AdminReport(List.of(day),Map.of("COMPLETED",1L,"PENDING",2L),List.of(),1,2);
        assertEquals(new BigDecimal("300000.00"),report.getNet());
        assertEquals(3,report.getAppointments()); assertEquals(1,report.getCompleted());
        StringWriter writer=new StringWriter(); report.writeCsv(writer);
        assertTrue(writer.toString().contains("2026-11-19,3,350000.00,50000.00,300000.00\r\n"));
        assertTrue(writer.toString().startsWith("\ufeffNgày"));
    }
    @Test void emptyReportAndRefundOnlyDayAreSafe() {
        var empty=new AdminReport(List.of(),Map.of(),List.of(),0,0);
        assertEquals(0,empty.getNet().signum());
        var day=new AdminReport.Day(LocalDate.of(2026,11,19),BigDecimal.ZERO,new BigDecimal("50000"),0);
        var report=new AdminReport(List.of(day),Map.of(),List.of(),0,0);
        assertEquals(new BigDecimal("-50000"),report.getNet()); assertEquals(100,day.getBarPercent());
    }
    @Test void excludesDraftsFromRatesAndHandlesMissingDenominator() {
        var report = new AdminReport(List.of(), Map.of("DRAFT", 3L, "COMPLETED", 2L,
                "CANCELLED", 1L, "NO_SHOW", 1L, "PENDING", 2L), List.of(), 0, 0);
        assertEquals(6, report.getPublished());
        assertEquals(new BigDecimal("33.3"), report.getCompletionRate());
        assertEquals(new BigDecimal("33.3"), report.getLossRate());
        var drafts = new AdminReport(List.of(), Map.of("DRAFT", 1L), List.of(), 0, 0);
        assertNull(drafts.getCompletionRate());
        assertNull(drafts.getLossRate());
        assertNull(drafts.getPeakDay());
    }

    @Test void groupsPartialMonthsAcrossYearsAndKeepsDailyTotals() {
        var start = LocalDate.of(2025, 12, 16);
        var days = new ArrayList<AdminReport.Day>();
        for (int i = 0; i < 32; i++) {
            days.add(new AdminReport.Day(start.plusDays(i), i == 0 ? BigDecimal.TEN : BigDecimal.ZERO,
                    i == 31 ? BigDecimal.valueOf(42) : BigDecimal.ZERO, i == 10 ? 2 : 0));
        }
        var report = new AdminReport(days, Map.of("COMPLETED", 2L), List.of(), 0, 0);
        assertEquals(new BigDecimal("-1.00"), report.getDailyAverage());
        assertEquals(start.plusDays(10), report.getPeakDay().getDay());
        assertTrue(report.isMonthly());
        var trend = report.getTrend();
        assertEquals(2, trend.size());
        assertEquals(BigDecimal.TEN, trend.get(0).getNet());
        assertEquals(BigDecimal.valueOf(-42), trend.get(1).getNet());
        assertEquals(100, trend.get(1).getBarPercent());
        assertEquals(32, report.getDays().size());
        assertEquals(report.getNet(), trend.get(0).getNet().add(trend.get(1).getNet()));
    }
}
