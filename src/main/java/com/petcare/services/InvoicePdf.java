package com.petcare.services;

import com.petcare.utils.PublicIds;

import com.itextpdf.text.*;
import com.itextpdf.text.pdf.*;
import com.petcare.models.Appointments;
import com.petcare.models.Payments;
import com.petcare.utils.DateUtil;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.net.URL;
import java.nio.file.Files;
import java.nio.file.Path;
import java.text.Normalizer;
import java.util.List;

public final class InvoicePdf {
    private static final BaseColor GREEN = new BaseColor(23, 93, 78);
    private final BaseFont face;

    private InvoicePdf() throws IOException, DocumentException {
        String font = System.getProperty("petcare.pdf.font",
                Files.exists(Path.of("C:/Windows/Fonts/arial.ttf")) ? "C:/Windows/Fonts/arial.ttf"
                        : "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf");
        face = BaseFont.createFont(font, BaseFont.IDENTITY_H, BaseFont.EMBEDDED);
    }

    public static byte[] create(Appointments a, String customer, List<Payments> payments, URL logo)
            throws IOException {
        try {
            return new InvoicePdf().render(a, customer, payments, logo);
        } catch (DocumentException e) {
            throw new IOException("Không tạo được hóa đơn PDF", e);
        }
    }

    private Phrase text(String value, int size, BaseColor color) {
        return new Phrase(Normalizer.normalize(value == null ? "" : value, Normalizer.Form.NFC),
                new Font(face, size, Font.NORMAL, color));
    }

    private PdfPTable table(float[] widths, String... labels) throws DocumentException {
        PdfPTable table = new PdfPTable(widths);
        table.setWidthPercentage(100);
        table.setSpacingBefore(14);
        table.setHeaderRows(1);
        table.setSplitLate(false);
        row(table, labels);
        return table;
    }

    private void row(PdfPTable table, String... values) {
        boolean header = table.size() == 0;
        for (int i = 0; i < values.length; i++) {
            PdfPCell cell = new PdfPCell(text(values[i], 10, header ? BaseColor.WHITE : BaseColor.DARK_GRAY));
            cell.setBackgroundColor(header ? GREEN : table.size() % 2 == 1
                    ? new BaseColor(238, 246, 243) : BaseColor.WHITE);
            cell.setBorder(Rectangle.NO_BORDER);
            cell.setPadding(7);
            if (i == values.length - 1) cell.setHorizontalAlignment(Element.ALIGN_RIGHT);
            table.addCell(cell);
        }
    }

    private byte[] render(Appointments a, String customer, List<Payments> payments, URL logo)
            throws IOException, DocumentException {
        ByteArrayOutputStream out = new ByteArrayOutputStream();
        Document doc = new Document(PageSize.A4, 40, 40, 40, 40);
        PdfWriter.getInstance(doc, out);
        doc.open();
        try {
            doc.addTitle("PetCare - Hóa đơn #" + PublicIds.code("appointment", a.getAppointmentId()));
            if (logo != null) {
                Image image = Image.getInstance(logo);
                image.scaleToFit(52, 52);
                image.setAbsolutePosition(doc.right() - 52, doc.top() - 52);
                doc.add(image);
            }
            doc.add(new Paragraph(text("PetCare   /   HÓA ĐƠN #" + PublicIds.code("appointment", a.getAppointmentId()), 20, GREEN)));
            doc.add(new Paragraph(text(a.getFormattedCreatedAt() + "   •   " + a.getStatusLabel(), 11, GREEN)));
            var info = table(new float[]{2, 3}, "Khách hàng", "Thú cưng");
            row(info, customer, a.getPetName());
            doc.add(info);
            if (a.getComboName() != null) doc.add(new Paragraph(text("Combo: " + a.getComboName(), 12, GREEN)));
            if (!a.getServiceLines().isEmpty()) {
                var lines = table(new float[]{3, 2, 2, 2}, "Dịch vụ", "Bắt đầu", "Trạng thái", "Đơn giá");
                for (var line : a.getServiceLines())
                    row(lines, line.getServiceName(), line.getFormattedStart(), line.getLineStatusLabel(), line.getFormattedPrice());
                doc.add(lines);
            }
            var room = a.getBoardingDetail();
            if (room != null) {
                var rooms = table(new float[]{3, 3, 1, 2}, "Phòng", "Lưu trú", "Đêm", "Giá/đêm");
                row(rooms, room.getRoomCode() + " • " + room.getRoomType(),
                        room.getFormattedCheckInDate() + " – " + room.getFormattedCheckOutDate(),
                        String.valueOf(room.getNights()), room.getFormattedDailyRate());
                doc.add(rooms);
            }
            var totals = table(new float[]{3, 2}, "Chi tiết thanh toán", "Số tiền");
            row(totals, "Tạm tính", a.getFormattedSubtotalAmount());
            row(totals, "Điều chỉnh", a.getFormattedAdjustmentAmount());
            row(totals, "Tổng hóa đơn", a.getFormattedTotalAmount());
            row(totals, "Đã thu", a.getFormattedPaidAmount());
            row(totals, "Đang chờ xác nhận", a.getFormattedPendingAmount());
            row(totals, "Đã hoàn", DateUtil.formatVnd(a.getRefundedAmount()));
            row(totals, "Còn phải trả sau khoản chờ", a.isPayable() ? a.getFormattedRemainingAmount() : "0 đ");
            doc.add(totals);
            var history = table(new float[]{2, 2, 2, 2, 2}, "Giao dịch", "Xác nhận", "Phương thức", "Trạng thái", "Số tiền");
            for (Payments p : payments)
                row(history, "#" + PublicIds.code("payment", p.getPaymentId()) + " " + p.getPaymentTypeLabel(), p.getFormattedPaidAt(),
                        p.getMethodLabel(), p.getStatusLabel(), p.getFormattedAmount());
            if (payments.isEmpty()) doc.add(new Paragraph(text("Chưa có giao dịch.", 11, GREEN)));
            else doc.add(history);
        } finally {
            doc.close();
        }
        return out.toByteArray();
    }
}
