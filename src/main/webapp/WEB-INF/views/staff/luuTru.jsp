<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %><fmt:setLocale value="vi_VN"/>
<!doctype html><html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Phòng lưu trú | PetCare</title><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/staff.css?v=figma-20261128"><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/workspace.css?v=20261128-popup1"><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1">
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-skeleton-variant="workspace" data-skeleton-entry><c:set var="staffPage" value="boarding"/><%@ include file="/WEB-INF/includes/staffHeader.jspf" %><main id="staff-main">
<div class="page-heading"><div><h1>Phòng lưu trú</h1>
<p class="sub">Xem lịch nhận và trả phòng theo ngày. Chỉ nhận phòng vào ngày đến. Trả phòng khi đã bàn giao bé cho khách.</p></div></div>
<form method="get" class="date-range"><div><label for="day">Ngày lưu trú</label>
<input type="date" name="date" id="day" value="${day}" required></div><button class="btn btn-primary">Xem phòng</button></form>
<c:if test="${not empty error}"><p class="alert alert-error" role="alert"><c:out value="${error}"/></p></c:if>
<section class="card"><div class="table-scroll"><table>
<thead><tr><th>Phòng</th><th>Thú cưng · Khách hàng</th><th>Nhận → Trả</th><th>Trạng thái</th><th>Thao tác</th></tr></thead>
<tbody><c:forEach var="r" items="${rooms}"><tr>
<td><strong><c:out value="${r.room_code}"/></strong><small class="cell-note"><c:out value="${r.room_type}"/></small></td>
<c:choose><c:when test="${empty r.appointment_id}"><td colspan="4">${r.room_state == 'MAINTENANCE' ? 'Đang bảo trì' : 'Không có lịch trong ngày'}</td></c:when>
<c:otherwise><td><c:out value="${r.pet_name}"/> · <c:out value="${r.customer_name}"/><small class="cell-note">#${PublicIds.code('appointment',r.appointment_id)}</small></td>
<td><fmt:formatDate value="${r.arrival}" pattern="dd/MM/yyyy"/> → <fmt:formatDate value="${r.departure}" pattern="dd/MM/yyyy"/></td>
<td><c:out value="${r.label}"/></td><td>
<c:if test="${not empty r.next}"><form method="post" action="${pageContext.request.contextPath}/staff/luu-tru">
<input type="hidden" name="date" value="${day}">
<input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}">
<input type="hidden" name="appointmentId" value="${PublicIds.code('appointment',r.appointment_id)}">
<button name="next" value="${r.next}" class="btn btn-primary">${r.next == 'CONFIRMED' ? 'Xác nhận lịch' : r.next == 'CHECKED_IN' ? 'Nhận phòng' : 'Trả phòng'}</button>
</form></c:if></td></c:otherwise></c:choose></tr></c:forEach></tbody></table></div></section>
</main><script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script><script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script></body></html>
