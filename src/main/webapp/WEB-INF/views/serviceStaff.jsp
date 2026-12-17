<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<c:set var="adminPage" value="phan-cong"/>
<c:set var="staffPage" value="skills"/>
<c:set var="adminTitle" value="${adminMode ? 'Phân công dịch vụ' : 'Dịch vụ của tôi'}"/>
<!doctype html>
<html lang="vi">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>${adminTitle} | PetCare</title>
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/${adminMode ? 'admin' : 'staff'}.css">
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/workspace.css">
<style>
.assign-list{display:grid;gap:16px;margin:20px 0}
.assign-list section{background:white;border:1px solid #dae6e2;border-radius:18px;padding:18px}
.assign-list h2{font-size:18px;margin:0 0 10px}
.assign-list form{display:flex;align-items:center;gap:12px;flex-wrap:wrap;border-top:1px solid #edf1ef;padding:12px 0}
.assign-list form strong{flex:1 1 160px}
.assign-list small{color:#506576;display:block;font-weight:400}
.assign-list button{background:#07634d;color:white;border:none;border-radius:10px;padding:10px 14px;cursor:pointer;font-weight:600}
.assign-list button[value=remove]{color:#973428;background:#fff1eb}
.assigned{color:#07634d;font-weight:600}
</style>
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}">
<c:if test="${adminMode}"><%@ include file="admin/shell-start.jspf" %></c:if>
<c:if test="${!adminMode}"><%@ include file="/WEB-INF/includes/staffHeader.jspf" %></c:if>
<main id="${adminMode ? 'main-content' : 'staff-main'}">
<h1>${adminTitle}</h1>
<c:if test="${adminMode && not empty param.staff}"><a href="${pageContext.request.contextPath}/admin/phan-cong">Xem tất cả nhân viên</a></c:if>
<p>${adminMode ? 'Chọn người phụ trách từng dịch vụ, sau đó xếp ca để khách có giờ đặt.' : 'Nhận dịch vụ bạn đủ chuyên môn thực hiện. Liên hệ quản trị viên để đổi phân công hoặc thêm ca.'}</p>
<a href="${pageContext.request.contextPath}${adminMode ? '/admin/ca-lam-viec' : '/staff/lich-lam-viec'}">${adminMode ? 'Xếp ca làm việc' : 'Xem lịch làm việc'} →</a>
<c:if test="${not empty notice}"><p role="status"><c:out value="${notice}"/></p></c:if>
<c:if test="${empty rows && empty notice}"><p>Chưa có dịch vụ hoặc nhân viên đang hoạt động.</p></c:if>
<div class="assign-list">
<c:forEach items="${rows}" var="r" varStatus="i">
    <c:if test="${i.first || rows[i.index-1].serviceId != r.serviceId}">
        <section><h2><c:out value="${r.service}"/></h2>
        <c:if test="${adminMode && empty param.staff && r.count == 0}"><p>Chưa có nhân viên phụ trách. Khách chưa thể đặt dịch vụ này.</p></c:if>
    </c:if>
    <form method="post">
        <input type="hidden" name="token" value="${sessionScope.assignmentToken}">
        <input type="hidden" name="csrfToken" value="${sessionScope.staffCsrfToken}">
        <input type="hidden" name="service" value="${PublicIds.code('service',r.serviceId)}">
        <input type="hidden" name="staff" value="${PublicIds.code('account',r.staffId)}">
        <strong><c:out value="${r.staff}"/><small>Ca gần nhất · ${r.shift}</small></strong>
        <c:if test="${r.assigned}"><span class="assigned">Đang phụ trách</span></c:if>
        <c:if test="${!r.assigned}"><button name="action" value="assign">${adminMode ? 'Phân công' : 'Nhận dịch vụ'}</button></c:if>
        <c:if test="${adminMode && r.assigned}"><button name="action" value="remove">Gỡ phân công</button></c:if>
    </form>
    <c:if test="${i.last || rows[i.index+1].serviceId != r.serviceId}"></section></c:if>
</c:forEach>
</div>
</main>
<c:if test="${adminMode}"><%@ include file="admin/shell-end.jspf" %></c:if>
<script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script>
</body></html>
