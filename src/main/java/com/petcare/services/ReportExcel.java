package com.petcare.services;

import com.petcare.models.AdminReport;
import com.petcare.models.ReportInvoice;
import java.util.List;
import java.util.EnumMap;
import org.apache.poi.common.usermodel.HyperlinkType;
import org.apache.poi.ss.util.CellReference;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.time.LocalDate;
import org.apache.poi.ss.usermodel.*;
import org.apache.poi.ss.util.CellRangeAddress;
import org.apache.poi.xddf.usermodel.chart.*;
import org.apache.poi.xssf.usermodel.*;

public final class ReportExcel {
    private final XSSFWorkbook book;
    private final CellStyle heading, number, date;

    private ReportExcel(XSSFWorkbook book) {
        this.book = book;
        heading = book.createCellStyle();
        heading.setFillForegroundColor(IndexedColors.TEAL.getIndex());
        heading.setFillPattern(FillPatternType.SOLID_FOREGROUND);
        Font font = book.createFont();
        font.setBold(true);
        font.setColor(IndexedColors.WHITE.getIndex());
        heading.setFont(font);
        number = book.createCellStyle();
        number.setDataFormat(book.createDataFormat().getFormat("#,##0.00;[Red]-#,##0.00;0"));
        date = book.createCellStyle();
        date.setDataFormat(book.createDataFormat().getFormat("dd/mm/yyyy"));
    }

    public static byte[] create(AdminReport report, AdminReport previous, List<ReportInvoice> invoices) throws IOException {
        try (var book = new XSSFWorkbook(); var out = new ByteArrayOutputStream()) {
            var export = new ReportExcel(book);
            export.populate(report, previous);
            export.invoiceSheets(invoices);
            book.getCreationHelper().createFormulaEvaluator().evaluateAll();
            book.write(out);
            return out.toByteArray();
        }
    }

    private XSSFSheet sheet(String name, String... labels) {
        var sheet = book.createSheet(name);
        sheet.setDisplayGridlines(false);
        sheet.createFreezePane(0, 1);
        sheet.setDefaultColumnWidth(22);
        sheet.setColumnWidth(0, 36 * 256);
        row(sheet, (Object[]) labels);
        sheet.getRow(0).setHeightInPoints(24);
        return sheet;
    }

    private void row(XSSFSheet sheet, Object... values) {
        var row = sheet.createRow(sheet.getPhysicalNumberOfRows());
        row.setHeightInPoints(19);
        for (int i = 0; i < values.length; i++) {
            var cell = row.createCell(i);
            Object v = values[i];
            if (v instanceof LocalDate d) {
                cell.setCellValue(d);
                cell.setCellStyle(date);
            } else if (v instanceof Number n) {
                cell.setCellValue(n.doubleValue());
                if (v instanceof java.math.BigDecimal) cell.setCellStyle(number);
            } else if (v != null) {
                cell.setCellValue(v.toString());
            }
            if (row.getRowNum() == 0) cell.setCellStyle(heading);
        }
    }

    private void populate(AdminReport current, AdminReport previous) {
        var summary = sheet("Tổng quan", "PetCare • Báo cáo", "Kỳ này", "Kỳ trước", "Chênh lệch");
        Object[] before = previous == null ? null : metrics(previous);
        Object[] now = metrics(current);
        String[] labels = {"Từ ngày", "Đến ngày", "Tiền thu (đ)", "Tiền hoàn (đ)", "Thực thu (đ)",
                "Bình quân mỗi ngày (đ)", "Lịch tạo", "Đã hoàn thành", "Khách mới", "Thú cưng mới",
                "Hoàn thành (%)", "Hủy hoặc vắng (%)", "Ngày tạo nhiều lịch nhất"};
        for (int i = 0; i < labels.length; i++) {
            Object prior = before == null ? null : before[i];
            row(summary, labels[i], now[i], prior);
            if (now[i] instanceof Number && prior instanceof Number) {
                int index = summary.getLastRowNum();
                var cell = summary.getRow(index).createCell(3);
                cell.setCellFormula("B" + (index + 1) + "-C" + (index + 1));
                cell.setCellStyle(summary.getRow(index).getCell(1).getCellStyle());
            }
        }
        row(summary, "Chênh lệch tỷ lệ tính theo điểm %");
        var daily = sheet("Theo ngày", "Ngày", "Lịch tạo", "Tiền thu (đ)", "Hoàn tiền (đ)", "Thực thu (đ)");
        for (var d : current.getDays())
            row(daily, d.getDay(), d.getAppointments(), d.getCharges(), d.getRefunds(), d.getNet());
        if (daily.getLastRowNum() > 0) daily.setAutoFilter(new CellRangeAddress(0, daily.getLastRowNum(), 0, 4));
        var states = sheet("Trạng thái", "Trạng thái lịch", "Số lịch");
        AdminOperationsPolicy.STATUS_LABELS.forEach((key, label) ->
                row(states, label, current.getStatuses().getOrDefault(key, 0L)));
        var services = sheet("Top dịch vụ", "Dịch vụ", "Số lượt");
        for (var service : current.getServices()) row(services, service.get("name"), service.get("uses"));
        if (current.getServices().isEmpty()) row(services, "Chưa có lượt dịch vụ");
        if (!current.getDays().isEmpty()) chart(summary, daily);
    }

    private final EnumMap<IndexedColors, CellStyle> badges = new EnumMap<>(IndexedColors.class);

    private void highlight(Cell cell, IndexedColors color) {
        cell.setCellStyle(badges.computeIfAbsent(color, key -> {
            CellStyle style = book.createCellStyle();
            style.setFillForegroundColor(key.getIndex());
            style.setFillPattern(FillPatternType.SOLID_FOREGROUND);
            return style;
        }));
    }

    private void invoiceSheets(List<ReportInvoice> invoices) {
        var list = sheet("Danh sách hóa đơn", "Mã HĐ • Xem chi tiết", "Ngày tạo", "Khách hàng", "Thú cưng",
                "Lịch hẹn", "Thanh toán", "Tổng tiền (đ)", "Đã thu (đ)", "Chờ xác nhận (đ)",
                "Đã hoàn (đ)", "Thu ròng (đ)", "Còn phải trả (đ)");
        var details = sheet("Chi tiết hóa đơn", "Mã HĐ • Về danh sách", "Dịch vụ / Phòng", "Nhân viên",
                "Số lượng", "Đơn giá (đ)", "Thành tiền (đ)", "Ghi chú", "Lịch hẹn");
        list.setColumnWidth(2, 32 * 256);
        list.setColumnWidth(5, 26 * 256);
        details.setColumnWidth(1, 42 * 256);
        details.setColumnWidth(2, 30 * 256);
        details.setColumnWidth(6, 28 * 256);
        list.createFreezePane(1, 1);
        details.createFreezePane(1, 1);
        var linkStyle = book.createCellStyle();
        var font = book.createFont();
        font.setColor(IndexedColors.BLUE.getIndex());
        font.setUnderline(Font.U_SINGLE);
        linkStyle.setFont(font);
        for (var invoice : invoices) {
            String code = "HD" + invoice.id();
            String status = AdminOperationsPolicy.STATUS_LABELS.getOrDefault(invoice.status(), invoice.status());
            row(list, code, invoice.date(), invoice.customer(), invoice.pet(), status, invoice.paymentLabel(),
                    invoice.total(), invoice.paid(), invoice.pending(), invoice.refunded(),
                    invoice.paid().subtract(invoice.refunded()), invoice.due());
            var entry = list.getRow(list.getLastRowNum());
            link(entry.getCell(0), details, details.getLastRowNum() + 2, linkStyle);
            boolean closed = "CANCELLED".equals(invoice.status()) || "NO_SHOW".equals(invoice.status());
            if (closed) highlight(entry.getCell(4), IndexedColors.ROSE);
            highlight(entry.getCell(5), invoice.refunded().signum() > 0 ? IndexedColors.LIGHT_CORNFLOWER_BLUE
                    : invoice.pending().signum() > 0 ? IndexedColors.LIGHT_YELLOW
                    : invoice.paid().compareTo(invoice.total()) >= 0 ? IndexedColors.LIGHT_GREEN
                    : invoice.paid().signum() > 0 ? IndexedColors.LIGHT_ORANGE : IndexedColors.ROSE);
            var items = invoice.items().isEmpty()
                    ? List.of(new ReportInvoice.Item("Không có chi tiết", "", 1, invoice.total(), "Theo tổng hóa đơn"))
                    : invoice.items();
            for (var item : items) {
                row(details, code, item.name(), item.staff(), item.quantity(), item.price(),
                        item.price() == null ? null : item.price().multiply(java.math.BigDecimal.valueOf(item.quantity())),
                        item.note(), status);
                var line = details.getRow(details.getLastRowNum());
                link(line.getCell(0), list, entry.getRowNum() + 1, linkStyle);
                if (closed) highlight(line.getCell(7), IndexedColors.ROSE);
            }
        }
        totals(list, 6, 11);
        totals(details, 5, 5);
        row(list, "Theo ngày tạo lịch, trừ bản nháp. Các khoản thu, chờ và hoàn tính tại thời điểm xuất.");
        row(list, "Tổng tiền gồm cả lịch hủy và vắng mặt. Còn phải trả đã trừ khoản chờ xác nhận.");
        row(details, "Giá lúc đặt. Dịch vụ trong combo đã tính vào giá gói. Số lượng phòng tính theo đêm.");
    }

    private void link(Cell cell, XSSFSheet target, int rowNumber, CellStyle style) {
        var link = book.getCreationHelper().createHyperlink(HyperlinkType.DOCUMENT);
        link.setAddress("'" + target.getSheetName() + "'!A" + rowNumber);
        cell.setHyperlink(link);
        cell.setCellStyle(style);
    }

    private void totals(XSSFSheet sheet, int first, int last) {
        int end = sheet.getLastRowNum();
        if (end == 0) {
            row(sheet, "Không có hóa đơn trong kỳ");
            return;
        }
        sheet.setAutoFilter(new CellRangeAddress(0, end, 0, sheet.getRow(0).getLastCellNum() - 1));
        row(sheet, "Tổng theo bộ lọc");
        var total = sheet.getRow(end + 1);
        total.getCell(0).setCellStyle(heading);
        for (int column = first; column <= last; column++) {
            String col = CellReference.convertNumToColString(column);
            var cell = total.createCell(column);
            cell.setCellFormula("SUBTOTAL(9," + col + "2:" + col + (end + 1) + ")");
            cell.setCellStyle(number);
        }
    }

    private Object[] metrics(AdminReport r) {
        var days = r.getDays();
        return new Object[]{days.isEmpty() ? null : days.get(0).getDay(),
                days.isEmpty() ? null : days.get(days.size() - 1).getDay(),
                r.getCharges(), r.getRefunds(), r.getNet(), r.getDailyAverage(), r.getAppointments(),
                r.getCompleted(), r.getCustomers(), r.getPets(), r.getCompletionRate(), r.getLossRate(),
                r.getPeakDay() == null ? null : r.getPeakDay().getDay()};
    }

    private void chart(XSSFSheet summary, XSSFSheet daily) {
        var drawing = summary.createDrawingPatriarch();
        var chart = drawing.createChart(drawing.createAnchor(0, 0, 0, 0, 0, 16, 4, 32));
        chart.setTitleText("Thực thu theo ngày (đ)");
        var x = chart.createCategoryAxis(AxisPosition.BOTTOM);
        x.setNumberFormat("dd/mm");
        var y = chart.createValueAxis(AxisPosition.LEFT);
        var bars = (XDDFBarChartData) chart.createData(ChartTypes.BAR, x, y);
        bars.setBarDirection(BarDirection.COL);
        int end = daily.getLastRowNum();
        bars.addSeries(XDDFDataSourcesFactory.fromNumericCellRange(daily, new CellRangeAddress(1, end, 0, 0)),
                XDDFDataSourcesFactory.fromNumericCellRange(daily, new CellRangeAddress(1, end, 4, 4)))
                .setTitle("Thực thu", null);
        chart.plot(bars);
    }
}
