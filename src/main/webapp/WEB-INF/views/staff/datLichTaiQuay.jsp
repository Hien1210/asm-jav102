<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %><fmt:setLocale value="vi_VN"/>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Đặt lịch tại quầy | PetCare</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/staff.css?v=figma-20261128">
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/workspace.css?v=20261128-popup1">
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1">
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/service-slots.css">
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-user-id="${sessionScope.loggedInUserId}" data-skeleton-variant="workspace" data-skeleton-entry>
    <c:set var="staffPage" value="counter"/>
    <%@ include file="/WEB-INF/includes/staffHeader.jspf" %>
    <main id="staff-main">
        <div class="page-heading"><div><p class="eyebrow">ĐÓN TIẾP THẬT CHU ĐÁO</p><h1>Đặt lịch tại quầy</h1>
        <p class="sub">Tìm khách, chọn dịch vụ và hoàn tất thu tiền trong một quy trình.</p></div></div>
        <div class="counter-progress" aria-label="Các bước đặt lịch"><span class="${empty customer ? 'is-current' : ''}"><b>1</b>Khách hàng</span><i aria-hidden="true"></i><span class="${not empty customer && empty pets ? 'is-current' : ''}"><b>2</b>Thú cưng</span><i aria-hidden="true"></i><span class="${not empty pets ? 'is-current' : ''}"><b>3</b>Dịch vụ &amp; thu tiền</span></div>

        <c:if test="${not empty errorMessage}">
            <div class="alert alert-error" role="alert">${fn:escapeXml(errorMessage)}</div>
        </c:if>
        <c:if test="${not empty successMessage}">
            <div class="alert alert-success" role="status">${fn:escapeXml(successMessage)}</div>
        </c:if>

        <div class="counter-layout"><section aria-label="Thông tin đặt lịch">
        <div class="card">
            <div class="step-heading"><span class="step-number">01</span><div><h2>Tìm khách hàng</h2><p>Tra cứu bằng số điện thoại hoặc tạo hồ sơ cho khách mới.</p></div></div>
            <form method="post" action="${pageContext.request.contextPath}/staff/dat-lich-tai-quay">
                        <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}">
                <input type="hidden" name="action" value="timKhach" />
                <div class="row">
                    <div>
                        <label for="counter-phone">Số điện thoại</label><input id="counter-phone" type="tel" name="phone" autocomplete="tel" placeholder="Nhập số điện thoại khách" required maxlength="20"
                               value="${fn:escapeXml(not empty customer ? customer.phone : param.phone)}" />
                    </div>
                    <div><button type="submit" class="btn btn-primary" name="mode" value="find">Tìm khách</button></div>
                </div>
                <details ${param.mode == 'create' ? 'open' : ''}>
                    <summary>Tạo khách mới</summary>
                    <p>Nhập số điện thoại ở trên. Khách dùng số này và mật khẩu tự đặt để đăng nhập.</p>
                    <div class="row">
                        <div><label for="counter-fullName">Họ tên khách mới</label><input id="counter-fullName" name="fullName" maxlength="100" autocomplete="off" value="${fn:escapeXml(param.fullName)}"></div>
                        <div><label for="newPassword">Mật khẩu do khách nhập (từ 8 ký tự)</label><input type="password" autocomplete="new-password" id="newPassword" name="newPassword"></div>
                    </div>
                    <button class="btn btn-primary" name="mode" value="create">Tạo tài khoản khách</button>
                </details>
            </form>
        </div>

        <c:if test="${not empty customer}">
            <div class="customer-badge">
                <svg aria-hidden="true"><use href="#staff-check"/></svg>
                Khách: <strong>${fn:escapeXml(customer.fullName)}</strong> — ${fn:escapeXml(customer.phone)}
            </div>

            <div class="card">
                <div class="step-heading"><span class="step-number">02</span><div><h2>Thú cưng của khách</h2><p>Chọn hồ sơ có sẵn ở bước đặt lịch hoặc thêm bé mới.</p></div></div>
                <div class="pet-chips"><c:forEach var="pet" items="${pets}"><button type="button" class="pet-chip" data-select-pet="${PublicIds.code('pet',pet.petId)}" aria-pressed="false"><span class="pet-initial" aria-hidden="true">${fn:escapeXml(fn:substring(pet.name,0,1))}</span><span>${fn:escapeXml(pet.name)} <small>${fn:escapeXml(pet.species)}</small></span></button></c:forEach></div>
                <c:if test="${empty pets}">
                    <p class="empty-note">Khách chưa có thú cưng nào. Vui lòng thêm trước khi đặt lịch.</p>
                </c:if>
                <details data-popup-editor data-popup-title="Thêm thú cưng cho ${fn:escapeXml(customer.fullName)}" data-popup-auto="${param.action == 'themThuCung' && not empty errorMessage}" ${empty pets ? 'open' : ''}>
                    <summary>+ Thêm thú cưng mới</summary>
                    <form method="post" action="${pageContext.request.contextPath}/staff/dat-lich-tai-quay">
                        <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}">
                        <input type="hidden" name="action" value="themThuCung" />
                        <input type="hidden" name="customerId" value="${PublicIds.code('account',customer.userId)}" />
                        <label for="counter-petName">Tên thú cưng</label><input id="counter-petName" type="text" name="petName" value="${fn:escapeXml(param.petName)}" required maxlength="100" />
                        <label for="counter-petSpecies">Loài (chó, mèo, ...)</label><input id="counter-petSpecies" type="text" name="petSpecies" value="${fn:escapeXml(param.petSpecies)}" required maxlength="50" />
                        <label for="counter-petBreed">Giống (không bắt buộc)</label><input id="counter-petBreed" type="text" name="petBreed" value="${fn:escapeXml(param.petBreed)}" maxlength="100" />
                        <button type="submit" class="btn btn-ghost">Thêm thú cưng</button>
                    </form>
                </details>
            </div>

            <c:if test="${not empty pets}">
                <div class="card">
                    <div class="step-heading"><span class="step-number">03</span><div><h2>Dịch vụ &amp; thu tiền</h2><p>Kiểm tra thông tin trước khi xác nhận đặt lịch.</p></div></div><c:set var="availableAssignments" value="0"/><c:forEach var="entry" items="${staffByService}"><c:set var="availableAssignments" value="${availableAssignments + fn:length(entry.value)}"/></c:forEach>
                    <div class="row" role="tablist" aria-label="Loại đặt lịch" style="margin-bottom:12px">
                        <button type="button" class="btn btn-primary" id="counter-mode-service" aria-pressed="true">Dịch vụ</button>
                        <button type="button" class="btn btn-ghost" id="counter-mode-boarding" aria-pressed="false">Lưu trú (phòng)</button>
                    </div>
                    <div id="counter-panel-service">
                    <form method="post" action="${pageContext.request.contextPath}/staff/dat-lich-tai-quay">
                        <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}">
                        <input type="hidden" name="action" value="datLichVaThu" />
                        <input type="hidden" name="customerId" value="${PublicIds.code('account',customer.userId)}" />

                        <label for="counter-petId">Thú cưng</label><select id="counter-petId" name="petId" required>
                            <c:forEach var="pet" items="${pets}">
                                <option value="${PublicIds.code('pet',pet.petId)}" ${param.petId == pet.petId ? 'selected' : ''}>${fn:escapeXml(pet.name)} (${fn:escapeXml(pet.species)})</option>
                            </c:forEach>
                        </select>

                        <label for="counter-staffChoice">Chọn dịch vụ và nhân viên</label>
                        <c:choose>
                            <c:when test="${empty staffByService}">
                                <p class="empty-note">Hiện chưa có dịch vụ nào mở để đặt lịch.</p>
                            </c:when>
                            <c:otherwise>
                                <select id="counter-staffChoice" name="staffChoice" required>
                                    <c:forEach var="entry" items="${staffByService}">
                                        <fmt:formatNumber var="counterServicePrice" value="${entry.key.price}" maxFractionDigits="2"/><optgroup data-duration="${entry.key.durationMinutes}" label="${fn:escapeXml(entry.key.name)} (${entry.key.durationMinutes} phút - ${counterServicePrice} đ)">
                                            <c:forEach var="staff" items="${entry.value}">
                                                <c:set var="staffChoiceValue" value="${entry.key.serviceId}_${staff.staffId}"/><option value="${PublicIds.code('service',entry.key.serviceId)}_${PublicIds.code('account',staff.staffId)}" data-price="${entry.key.price}" data-service="${fn:escapeXml(entry.key.name)}" data-staff="${fn:escapeXml(staff.fullName)}" ${param.staffChoice == staffChoiceValue ? 'selected' : ''}>${fn:escapeXml(entry.key.name)} — ${fn:escapeXml(staff.fullName)}</option>
                                            </c:forEach>
                                            <c:if test="${empty entry.value}">
                                                <option disabled value="">Tạm ngừng nhận lịch · chưa có nhân viên</option>
                                            </c:if>
                                        </optgroup>
                                    </c:forEach>
                                </select>
                            </c:otherwise>
                        </c:choose>

                        <div class="row">
                            <div>
                                <label for="counter-bookingDate">Ngày hẹn</label><input id="counter-bookingDate" type="date" name="bookingDate" min="${minimumBookingDate}" value="${fn:escapeXml(param.bookingDate)}" required />
                            </div>
                            <div>
                                <label for="counter-bookingTime">Giờ hẹn</label><input id="counter-bookingTime" type="time" name="bookingTime" value="${fn:escapeXml(param.bookingTime)}" required />
                            </div>
                        </div>

                        <div class="row">
                            <div>
                                <label for="counter-method">Phương thức thu tiền</label><select id="counter-method" name="method" required>
                                    <option value="CASH" ${param.method != 'ONLINE' ? 'selected' : ''}>Tiền mặt</option>
                                    <option value="ONLINE" ${param.method == 'ONLINE' ? 'selected' : ''}>Quét QR PayOS</option>
                                </select>
                            </div>
                            <div>
                                <p id="counter-help">Chọn QR PayOS để khách quét mã bằng ứng dụng ngân hàng.</p>
                            </div>
                        </div>

                        <button type="submit" class="btn btn-primary" id="counter-confirm" ${availableAssignments == 0 ? 'disabled' : ''}>Xác nhận đặt lịch &amp; thu tiền</button>
                    </form>
                    </div>
                    <div id="counter-panel-boarding" hidden>
                        <form method="post" action="${pageContext.request.contextPath}/staff/dat-lich-tai-quay">
                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.staffCsrfToken)}">
                            <input type="hidden" name="action" value="datLichVaThu" />
                            <input type="hidden" name="bookingMode" value="boarding" />
                            <input type="hidden" name="customerId" value="${PublicIds.code('account',customer.userId)}" />

                            <label for="counter-boarding-petId">Thú cưng</label><select id="counter-boarding-petId" name="petId" required>
                                <c:forEach var="pet" items="${pets}">
                                    <option value="${PublicIds.code('pet',pet.petId)}">${fn:escapeXml(pet.name)} (${fn:escapeXml(pet.species)})</option>
                                </c:forEach>
                            </select>

                            <label for="counter-roomId">Phòng lưu trú</label>
                            <c:choose>
                                <c:when test="${empty rooms}">
                                    <p class="empty-note">Hiện chưa có phòng nào mở để đặt.</p>
                                </c:when>
                                <c:otherwise>
                                    <select id="counter-roomId" name="roomId" required>
                                        <c:forEach var="room" items="${rooms}">
                                            <fmt:formatNumber var="counterRoomRate" value="${room.dailyRate}" maxFractionDigits="0"/>
                                            <option value="${PublicIds.code('room',room.roomId)}">${fn:escapeXml(room.roomCode)} — ${fn:escapeXml(room.roomType)} (${counterRoomRate} đ/đêm)</option>
                                        </c:forEach>
                                    </select>
                                </c:otherwise>
                            </c:choose>

                            <div class="row">
                                <div>
                                    <label for="counter-checkIn">Ngày nhận phòng</label><input id="counter-checkIn" type="date" name="checkInDate" min="${minimumBookingDate}" required />
                                </div>
                                <div>
                                    <label for="counter-checkOut">Ngày trả phòng</label><input id="counter-checkOut" type="date" name="checkOutDate" min="${minimumBookingDate}" required />
                                </div>
                            </div>

                            <div class="row">
                                <div>
                                    <label for="counter-boarding-method">Phương thức thu tiền</label><select id="counter-boarding-method" name="method" required>
                                        <option value="CASH">Tiền mặt</option>
                                        <option value="ONLINE">Quét QR PayOS</option>
                                    </select>
                                </div>
                                <div>
                                    <p>Chọn QR PayOS để khách quét mã bằng ứng dụng ngân hàng.</p>
                                </div>
                            </div>

                            <button type="submit" class="btn btn-primary" ${empty rooms ? 'disabled' : ''}>Xác nhận đặt phòng &amp; thu tiền</button>
                        </form>
                    </div>
                </div>
            </c:if>
        </c:if>
        </section><aside class="workspace-rail counter-summary" aria-label="Tóm tắt đơn tại quầy"><div class="rail-card"><h2>Tóm tắt đơn tại quầy</h2><dl class="order-summary"><dt>Khách hàng</dt><dd><c:out value="${empty customer ? 'Chưa chọn khách' : customer.fullName}"/></dd><dt>Thú cưng</dt><dd data-summary-pet>Chưa chọn</dd><dt>Ngày hẹn</dt><dd data-summary-date>Chưa chọn</dd><dt>Giờ hẹn</dt><dd data-summary-time>Chưa chọn</dd><dt>Phụ trách</dt><dd data-summary-staff>Chưa chọn</dd><dt>Dịch vụ</dt><dd data-summary-service>Chưa chọn</dd></dl><div class="order-total"><span>Tổng tiền dự kiến</span><strong data-summary-price>—</strong></div><p class="support-note">Giá hiển thị theo dịch vụ đã chọn. Hệ thống kiểm tra lại khi xác nhận.</p><c:if test="${not empty pets}"><a class="btn btn-primary" href="#counter-confirm">Kiểm tra &amp; hoàn tất đơn</a></c:if></div><div class="rail-card accent"><h2>Trước khi hoàn tất</h2><p>Chỉ xác nhận tiền mặt khi đã nhận tiền. Với QR PayOS, giữ màn hình mở đến khi hệ thống xác nhận đã nhận tiền.</p><p>Tại quầy hỗ trợ đặt một dịch vụ hoặc một phòng lưu trú cho mỗi lần đặt.</p></div></aside></div>
        <footer class="page-footer"><span>PetCare · Không gian nhân viên</span><span>Đúng thông tin, trọn trải nghiệm.</span></footer>
    </main>
    <script src="${pageContext.request.contextPath}/assets/js/staff.js?v=boarding1" defer></script>
<script src="${pageContext.request.contextPath}/assets/js/workspace-dialog.js?v=1" defer></script>
<script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
<script src="${pageContext.request.contextPath}/assets/js/service-slots.js" data-url="${pageContext.request.contextPath}/staff/gio-trong"></script>
<script src="${pageContext.request.contextPath}/assets/js/booking-availability.js" data-base="${pageContext.request.contextPath}/staff/"></script>
<script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1" defer></script>
</body>
</html>
