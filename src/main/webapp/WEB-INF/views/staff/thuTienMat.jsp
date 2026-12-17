<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %><fmt:setLocale value="vi_VN"/>
<!doctype html><html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Thanh toán tại quầy | PetCare</title><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/staff.css?v=figma-20261128"><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/workspace.css?v=20261128-popup1"><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1">
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-user-id="${sessionScope.loggedInUserId}" data-skeleton-variant="workspace" data-skeleton-entry><c:set var="staffPage" value="cash"/><%@ include file="/WEB-INF/includes/staffHeader.jspf" %><main id="staff-main">
<div class="page-heading"><div><p class="eyebrow">04 / THANH TOÁN TẠI QUẦY</p><h1>Thanh toán tại quầy</h1><p class="sub">Đối soát khoản chờ thu và xác nhận tiền đã nhận.</p></div></div>
<form class="date-range" method="get">
<div><label for="day">Ngày đối soát</label><input type="date" id="day" name="date" value="${cashDay}" required></div>
<button class="btn btn-primary">Xem theo ngày</button></form>
<p class="sub">Khoản chờ thu theo ngày hẹn hoặc ngày nhận phòng. Khoản đã thu theo ngày nhận tiền. Tra mã lịch để xem yêu cầu của lịch đó ở mọi ngày.</p>
<c:if test="${not empty onlineResult}"><div class="alert" role="status"><c:out value="${onlineResult}"/></div></c:if>
<c:if test="${not empty error}"><div class="alert alert-error" role="alert"><c:out value="${error}"/></div></c:if><c:if test="${not empty cashWorkspaceError}"><div class="alert alert-error" role="alert"><c:out value="${cashWorkspaceError}"/></div></c:if><c:if test="${not empty cashReceipt}"><div class="alert alert-success" role="status">Đã ghi nhận thu tiền mặt.</div></c:if>
<c:if test="${cashLoaded}"><div class="overview figma-kpis"><div class="overview-item"><div><small>TIỀN MẶT ĐÃ THU TRONG NGÀY</small><strong class="money-value"><fmt:formatNumber value="${cashPaidTotal}" maxFractionDigits="0"/> đ</strong><span class="metric-caption">Toàn hệ thống · CHARGE đã PAID</span></div></div><div class="overview-item"><div><small>CHỜ THU (PENDING)</small><strong>${fn:length(pendingCashRows)} <em>giao dịch</em></strong><span class="metric-caption">${empty appointmentId ? 'Lịch trong ngày' : 'Trong lịch đang tra cứu'}</span></div></div><div class="overview-item"><div><small>TỔNG KHOẢN ĐANG CHỜ</small><strong class="money-value"><fmt:formatNumber value="${cashPendingTotal}" maxFractionDigits="0"/> đ</strong><span class="metric-caption">Các giao dịch tiền mặt trong danh sách</span></div></div></div></c:if>
<c:if test="${not empty appointmentId}"><p><a class="btn btn-primary" href="${pageContext.request.contextPath}/staff/hoa-don?invoiceId=${PublicIds.code('appointment',appointmentId)}">Xem và xuất hóa đơn</a></p></c:if>
<div class="cash-layout"><section class="card"><div class="section-heading"><div><h2>Danh sách chờ thu tại quầy</h2><p class="sub">Chỉ xác nhận khi đã nhận đủ tiền mặt.</p></div><c:if test="${not empty appointmentId}"><a href="${pageContext.request.contextPath}/staff/thu-tien?date=${cashDay}">Xem tất cả</a></c:if></div>
<c:if test="${cashLoaded && empty pendingCashRows}"><p class="empty-note">Không có khoản tiền mặt đang chờ thu${not empty appointmentId ? ' cho lịch này' : ''}.</p></c:if>
<c:if test="${not empty pendingCashRows}"><div class="table-scroll" role="region" aria-label="Danh sách tiền mặt đang chờ" tabindex="0"><table><thead><tr><th scope="col">Lịch hẹn</th><th scope="col">Khách hàng &amp; Thú cưng</th><th scope="col">Cần thu</th><th scope="col">Thao tác</th></tr></thead><tbody><c:forEach var="payment" items="${pendingCashRows}"><tr><td><strong>#${PublicIds.code('appointment',payment.appointment_id)}<small class="cell-note"><a target="_blank" rel="noopener" href="${pageContext.request.contextPath}/staff/hoa-don?invoiceId=${PublicIds.code('appointment',payment.appointment_id)}">Xem / In hóa đơn</a></small></strong><small class="cell-note">${payment.visit_day}</small></td><td><strong><c:out value="${payment.customer_name}"/></strong><small class="cell-note"><c:out value="${payment.pet_name}"/></small></td><td class="amount"><fmt:formatNumber value="${payment.amount}" maxFractionDigits="0"/> đ</td><td><form method="post" action="${pageContext.request.contextPath}/staff/thu-tien"><input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}"><input type="hidden" name="appointmentId" value="${PublicIds.code('appointment',payment.appointment_id)}"><input type="hidden" name="date" value="${cashDay}"><input type="hidden" name="paymentId" value="${PublicIds.code('payment',payment.payment_id)}"><input type="hidden" name="action" value="cash"><button type="submit" class="btn btn-primary">Đã nhận tiền</button></form></td></tr></c:forEach></tbody></table></div></c:if></section>
<aside><div class="card"><div class="step-heading"><span class="step-number">⌕</span><div><h2>Tra cứu lịch hẹn</h2><p>Lọc khoản chờ thu theo mã lịch.</p></div></div><form method="get" action="${pageContext.request.contextPath}/staff/thu-tien"><input type="hidden" name="date" value="${cashDay}"><label for="appointmentId">Mã lịch hẹn</label><input type="text" inputmode="numeric" pattern="[1-9][0-9]{8}" maxlength="9" required id="appointmentId" name="appointmentId" value="${PublicIds.code('appointment',appointmentId)}" placeholder="Mã lịch hẹn gồm 9 chữ số"><button class="btn btn-primary" type="submit">Tra cứu khoản thu</button></form></div><div class="rail-card accent"><h2>Kiểm tra trước khi xác nhận</h2><p>Chỉ bấm “Đã nhận tiền” khi thực tế đã nhận đủ khoản tiền của giao dịch. Thao tác này chốt trạng thái PAID.</p><p>Số liệu trong ngày là toàn hệ thống, không phải riêng ca trực.</p></div></aside></div>
<section class="card"><div class="section-heading"><div><h2>Lịch sử thu tiền mặt ngày ${cashDay}</h2><p class="sub">Giao dịch CASH / CHARGE đã chốt PAID trong ngày · toàn hệ thống.</p></div></div><c:if test="${cashLoaded && empty cashHistory}"><p class="empty-note">Chưa có giao dịch tiền mặt đã thu trong ngày.</p></c:if><c:if test="${not empty cashHistory}"><div class="table-scroll" tabindex="0" role="region" aria-label="Lịch sử tiền mặt"><table><thead><tr><th scope="col">STT</th><th scope="col">Thời gian</th><th scope="col">Mã lịch</th><th scope="col">Khách &amp; Thú cưng</th><th scope="col">Đã thu</th></tr></thead><tbody><c:forEach var="payment" items="${cashHistory}" varStatus="i"><tr><td>${i.count}</td><td><fmt:formatDate value="${payment.paid_at}" pattern="HH:mm"/></td><td>#${PublicIds.code('appointment',payment.appointment_id)}<small class="cell-note"><a target="_blank" rel="noopener" href="${pageContext.request.contextPath}/staff/hoa-don?invoiceId=${PublicIds.code('appointment',payment.appointment_id)}">Xem / In hóa đơn</a></small></td><td><c:out value="${payment.customer_name}"/> · <c:out value="${payment.pet_name}"/></td><td class="amount"><fmt:formatNumber value="${payment.amount}" maxFractionDigits="0"/> đ <span class="badge badge-done">PAID</span></td></tr></c:forEach></tbody></table></div></c:if></section>
<section class="card">
<h2 id="online">Tra cứu chuyển khoản PayOS</h2>
<form action="${pageContext.request.contextPath}/staff/thu-tien#online" method="get" class="filter-panel">
<div class="filter-row">
<div><label for="paidDay">Ngày đối soát</label><input type="date" id="paidDay" required name="date" value="${cashDay}"></div>
<div><label for="payer">Tên hoặc số điện thoại</label><input type="search" id="payer" name="q" maxlength="100" value="${fn:escapeXml(param.q)}"></div>
<div><label for="booking">Mã lịch (mọi ngày)</label><input id="booking" name="booking" maxlength="10" placeholder="9 chữ số" value="${not empty appointmentId ? PublicIds.code('appointment',appointmentId) : fn:escapeXml(param.booking)}"></div>
<div><label for="state">Trạng thái</label><select id="state" name="state">
<option value="">Tất cả</option><option value="PENDING" ${param.state == 'PENDING' ? 'selected' : ''}>Đang chờ</option>
<option value="PAID" ${param.state == 'PAID' ? 'selected' : ''}>Đã nhận</option>
<option value="FAILED" ${param.state == 'FAILED' ? 'selected' : ''}>Thất bại / đã hủy</option></select></div>
<button class="btn btn-primary">Tra cứu</button><a href="${pageContext.request.contextPath}/staff/thu-tien#online">Xóa lọc</a>
</div></form>
<p class="sub">Chỉ PayOS xác nhận tiền đã về. Chọn kiểm tra để cập nhật trạng thái.</p>
<c:if test="${cashLoaded && empty onlineRows}"><p class="empty-note">Không có chuyển khoản phù hợp.</p></c:if>
<c:if test="${not empty onlineRows}"><div class="table-scroll"><table>
<thead><tr><th>Lịch hẹn</th><th>Khách hàng</th><th>Số tiền</th><th>Trạng thái</th></tr></thead>
<tbody><c:forEach var="p" items="${onlineRows}"><tr>
<td>#${PublicIds.code('appointment',p.appointment_id)}<small class="cell-note"><a target="_blank" rel="noopener" href="${pageContext.request.contextPath}/staff/hoa-don?invoiceId=${PublicIds.code('appointment',p.appointment_id)}">Xem / In hóa đơn</a></small> · ${p.visit_day}</td>
<td><c:out value="${p.customer_name}"/> · <c:out value="${p.pet_name}"/></td>
<td><fmt:formatNumber value="${p.amount}" maxFractionDigits="0"/> đ</td>
<td><c:choose><c:when test="${p.payment_status == 'PAID'}">Đã nhận · <fmt:formatDate value="${p.paid_at}" pattern="HH:mm dd/MM/yyyy"/></c:when>
<c:when test="${p.payment_status == 'FAILED'}">Thất bại / đã hủy</c:when>
<c:otherwise>Đang chờ <form method="post" action="${pageContext.request.contextPath}/staff/thu-tien">
<input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}">
<input type="hidden" name="paymentId" value="${PublicIds.code('payment',p.payment_id)}">
<input type="hidden" name="appointmentId" value="${PublicIds.code('appointment',p.appointment_id)}">
<input type="hidden" name="date" value="${cashDay}">
<input type="hidden" name="action" value="checkOnline"><button class="btn btn-primary">Kiểm tra PayOS</button>
</form></c:otherwise></c:choose></td>
</tr></c:forEach></tbody></table></div></c:if></section>
</main><script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script><script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1" defer></script></body></html>
