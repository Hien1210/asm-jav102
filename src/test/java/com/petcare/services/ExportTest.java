package com.petcare.services;

import com.itextpdf.text.pdf.PdfReader;
import com.itextpdf.text.pdf.parser.PdfTextExtractor;
import com.petcare.models.*;
import java.io.ByteArrayInputStream;
import java.math.BigDecimal;
import java.nio.file.Path;
import java.time.LocalDate;
import java.util.*;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class ExportTest {
    @Test void pdfPreservesVietnameseAndPaginates() throws Exception {
        var a = new Appointments();
        a.setAppointmentId(42);
        a.setPetName("Đậu Đỏ");
        a.setStatus("CONFIRMED");
        a.setCreatedAt(LocalDate.of(2026, 12, 12).atStartOfDay());
        a.setTotalAmount(BigDecimal.valueOf(120000));
        var line = new AppointmentServices();
        line.setScheduledStart(a.getCreatedAt());
        line.setServiceName("Tắm dưỡng lông");
        line.setPriceAtBooking(BigDecimal.valueOf(1200));
        a.setServiceLines(Collections.nCopies(100, line));
        byte[] bytes = InvoicePdf.create(a, "Nguyễn Thị Như", List.of(),
                Path.of("src/main/webapp/assets/images/logo.png").toUri().toURL());
        var pdf = new PdfReader(bytes);
        try {
            assertTrue(pdf.getNumberOfPages() > 1);
            StringBuilder text = new StringBuilder();
            for (int i = 1; i <= pdf.getNumberOfPages(); i++) text.append(PdfTextExtractor.getTextFromPage(pdf, i));
            assertTrue(text.toString().contains("Nguyễn Thị Như"));
            assertTrue(text.toString().contains("Đậu Đỏ"));
            assertTrue(text.toString().contains("120.000 đ"));
            assertTrue(text.toString().contains("Chưa có giao dịch"));
        } finally {
            pdf.close();
        }
    }

    @Test void excelPreservesNumbersChartAndText() throws Exception {
        var date = LocalDate.of(2026, 12, 12);
        var day = new AdminReport.Day(date, BigDecimal.TEN, BigDecimal.ONE, 2);
        var report = new AdminReport(List.of(day), Map.of("COMPLETED", 2L),
                List.of(Map.of("name", "=Dịch vụ", "uses", 2)), 1, 0);
        var previous = new AdminReport(List.of(), Map.of(), List.of(), 0, 0);
        try (var book = new XSSFWorkbook(new ByteArrayInputStream(ReportExcel.create(report, previous, List.of())))) {
            assertEquals(6, book.getNumberOfSheets());
            assertEquals("Không có hóa đơn trong kỳ", book.getSheetAt(4).getRow(1).getCell(0).getStringCellValue());
            var sheet = book.getSheet("Tổng quan");
            assertEquals(9, sheet.getRow(5).getCell(3).getNumericCellValue());
            assertEquals(1, sheet.getDrawingPatriarch().getCharts().size());
            assertEquals(date, book.getSheet("Theo ngày").getRow(1).getCell(0).getLocalDateTimeCellValue().toLocalDate());
            assertEquals("=Dịch vụ", book.getSheet("Top dịch vụ").getRow(1).getCell(0).getStringCellValue());
        }
    }
    @Test void invoiceSheetsLinkBothWaysAndSubtotalOncePerCombo() throws Exception {
        var date = LocalDate.of(2026, 12, 12);
        var report = new AdminReport(List.of(), Map.of(), List.of(), 0, 0);
        var combo = new ReportInvoice(42, date, "An", "Milo", "CONFIRMED", BigDecimal.TEN,
                BigDecimal.ONE, BigDecimal.ONE, BigDecimal.ZERO, List.of(
                new ReportInvoice.Item("Combo", "", 1, BigDecimal.TEN, ""),
                new ReportInvoice.Item("Tắm", "Lan", 1, null, "Trong combo")));
        var room = new ReportInvoice(43, date, "Mai", "Miu", "CANCELLED", BigDecimal.valueOf(20),
                BigDecimal.TEN, BigDecimal.ZERO, BigDecimal.TEN, List.of(
                new ReportInvoice.Item("Phòng A", "", 2, BigDecimal.TEN, "Đêm")));
        byte[] bytes = ReportExcel.create(report, null, List.of(combo, room));
        try (var book = new XSSFWorkbook(new ByteArrayInputStream(bytes))) {
            var list = book.getSheet("Danh sách hóa đơn");
            var lines = book.getSheet("Chi tiết hóa đơn");
            assertEquals("'Chi tiết hóa đơn'!A4", list.getRow(2).getCell(0).getHyperlink().getAddress());
            assertEquals("'Danh sách hóa đơn'!A2", lines.getRow(2).getCell(0).getHyperlink().getAddress());
            assertEquals("Đã hoàn tiền", list.getRow(2).getCell(5).getStringCellValue());
            assertEquals(0, list.getRow(2).getCell(11).getNumericCellValue());
            assertEquals(8, list.getRow(1).getCell(11).getNumericCellValue());
            assertEquals(30, list.getRow(3).getCell(6).getNumericCellValue());
            assertEquals(30, lines.getRow(4).getCell(5).getNumericCellValue());
            assertEquals("SUBTOTAL(9,F2:F4)", lines.getRow(4).getCell(5).getCellFormula());
            assertTrue(list.getCTWorksheet().isSetAutoFilter());
            assertTrue(lines.getCTWorksheet().isSetAutoFilter());
        }
    }
}
