<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Chi tiết hóa đơn | PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=3" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1" />
    <style>
        .invoice {max-width: 920px; margin: 24px auto}
        .invoice h2 {font-size: 18px; margin: 24px 0 12px}
        .invoice dl {max-width: 440px; margin: 20px 0 0 auto}
        .invoice dl div {display:flex; justify-content:space-between; gap:12px; padding:8px 0}
        .invoice dd {margin:0; font-weight:600}
        .invoice .total {border-top:1px solid #ddd; color:var(--pc-primary); font-weight:700}
        @media print {
            body > :not(main), .invoice-actions {display:none!important}
            .invoice, .invoice .pc-card {margin:0; box-shadow:none; padding:0}
            .invoice .pc-table {min-width:0; white-space:normal}
        }
    </style>
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-skeleton-variant="customer" data-skeleton-entry>
    <c:if test="${not staffInvoice}"><%@ include file="/WEB-INF/includes/customerNav.jspf" %></c:if>

    <main class="pc-main invoice">
        <div class="pc-btn-group invoice-actions">
            <a class="pc-btn pc-btn-outline" href="${pageContext.request.contextPath}${staffInvoice ? '/staff/thu-tien' : '/customer/lich-hen'}">← ${staffInvoice ? 'Thanh toán tại quầy' : 'Lịch hẹn của tôi'}</a>
            <a class="pc-btn pc-btn-outline" data-no-skeleton href="${pageContext.request.contextPath}${staffInvoice ? '/staff/hoa-don' : '/customer/lich-hen'}?invoiceId=${PublicIds.code('appointment',appt.appointmentId)}&amp;format=pdf">Tải PDF</a>
            <button class="pc-btn pc-btn-outline" type="button" onclick="window.print()">In hóa đơn</button>
            <c:if test="${not staffInvoice && appt.payable}">
                <a class="pc-btn pc-btn-primary" href="${pageContext.request.contextPath}/customer/thanh-toan?appointmentId=${PublicIds.code('appointment',appt.appointmentId)}">Thanh toán</a>
            </c:if>
        </div>
        <article class="pc-card">
            <div class="pc-card-head">
                <h1>Hóa đơn lịch hẹn #${PublicIds.code('appointment',appt.appointmentId)}</h1>
                <span class="pc-badge pc-badge-primary">${appt.statusLabel}</span>
            </div>
            <p>Khách hàng <strong><c:out value="${customerName}"/></strong> · Thú cưng <strong><c:out value="${appt.petName}"/></strong></p>
            <p>Đặt lúc ${appt.formattedCreatedAt}</p>
            <h2>${appt.typeLabel}<c:if test="${not empty appt.comboName}"> · <c:out value="${appt.comboName}"/></c:if></h2>
            <%@ include file="/WEB-INF/includes/appointmentItems.jspf" %>
            <dl>
                <div><dt>Tạm tính</dt><dd>${appt.formattedSubtotalAmount}</dd></div>
                <div><dt>Điều chỉnh</dt><dd>${appt.formattedAdjustmentAmount}</dd></div>
                <div class="total"><dt>Tổng hóa đơn</dt><dd>${appt.formattedTotalAmount}</dd></div>
                <div><dt>Đã thu</dt><dd>${appt.formattedPaidAmount}</dd></div>
                <div><dt>Đang chờ xác nhận</dt><dd>${appt.formattedPendingAmount}</dd></div>
                <div><dt>Đã hoàn</dt><dd>${refunded}</dd></div>
                <c:choose>
                    <c:when test="${appt.status == 'CANCELLED' or appt.status == 'NO_SHOW'}">
                        <div class="total"><dt>Không thu thêm cho lịch này</dt></div>
                    </c:when>
                    <c:otherwise>
                        <div class="total"><dt>Còn phải trả sau khoản chờ</dt><dd>${appt.formattedRemainingAmount}</dd></div>
                    </c:otherwise>
                </c:choose>
            </dl>
            <h2>Lịch sử giao dịch</h2>
            <c:if test="${empty payments}"><p>Chưa có giao dịch.</p></c:if>
            <c:if test="${not empty payments}">
                <div class="pc-table-wrap">
                    <table class="pc-table">
                        <thead><tr><th>Giao dịch</th><th>Thời điểm xác nhận</th><th>Phương thức</th><th>Trạng thái</th><th>Số tiền</th></tr></thead>
                        <tbody>
                            <c:forEach var="tx" items="${payments}">
                                <tr>
                                    <td>#${PublicIds.code('payment',tx.paymentId)} · <c:out value="${tx.paymentTypeLabel}"/></td>
                                    <td>${empty tx.paidAt ? '—' : tx.formattedPaidAt}</td>
                                    <td><c:out value="${tx.methodLabel}"/></td>
                                    <td><c:out value="${tx.statusLabel}"/></td>
                                    <td>${tx.formattedAmount}</td>
                                </tr>
                            </c:forEach>
                        </tbody>
                    </table>
                </div>
            </c:if>
        </article>
    </main>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
</body>
</html>
