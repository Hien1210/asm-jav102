<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Lịch hẹn của tôi | PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=2" />
    <style>
        .appt-search {display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,210px),1fr));gap:14px}
        .appt-search label {display:grid;gap:6px;font-size:13px;font-weight:600;min-width:0}
        .appt-search input,.appt-search select {min-width:0;width:100%;box-sizing:border-box}
        .appt-search .wide {grid-column:1/-1}
        .appt-search .actions {display:flex;align-items:center;gap:10px;flex-wrap:wrap}
        .appt-search output {margin-left:auto;color:var(--pc-muted);font-size:14px}
    </style>
</head>
<body data-ctx="${pageContext.request.contextPath}" data-user-id="${sessionScope.loggedInUserId}">
    <%@ include file="/WEB-INF/includes/customerNav.jspf" %>

    <main class="pc-main">
        <div class="pc-page-head">
            <div>
                <h1>Lịch hẹn của tôi</h1>
                <p class="pc-page-sub">Theo dõi chi tiết lịch dịch vụ, gói combo, phòng lưu trú, trạng thái thanh toán và hủy lịch khi cần.</p>
            </div>
            <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary">+ Đặt lịch mới</a>
        </div>

        <c:if test="${not empty errorMessage}">
            <div class="pc-alert pc-alert-error">${fn:escapeXml(errorMessage)}</div>
        </c:if>
        <c:if test="${not empty successMessage}">
            <div class="pc-alert pc-alert-success">${fn:escapeXml(successMessage)}</div>
        </c:if>

        <!-- KPI tổng quan -->
        <div class="pc-grid-4">
            <div class="pc-kpi">
                <div class="pc-kpi-label">Tổng lịch hẹn</div>
                <div class="pc-kpi-val">${totalCount}</div>
            </div>
            <div class="pc-kpi">
                <div class="pc-kpi-label">Đang hoạt động</div>
                <div class="pc-kpi-val primary">${activeCount}</div>
            </div>
            <div class="pc-kpi">
                <div class="pc-kpi-label">Đã hoàn thành</div>
                <div class="pc-kpi-val success">${completedCount}</div>
            </div>
            <div class="pc-kpi">
                <div class="pc-kpi-label">Đã hủy / Vắng mặt</div>
                <div class="pc-kpi-val danger">${cancelledCount}</div>
            </div>
        </div>

        <!-- Bộ lọc -->
        <div class="pc-card" style="padding:14px 18px;">
            <form method="get" action="${pageContext.request.contextPath}/customer/lich-hen" class="appt-search" role="search">
                <label class="wide">Tìm lịch hẹn và hóa đơn
                    <input class="pc-input" type="search" name="q" maxlength="100" value="${fn:escapeXml(param.q)}"
                           placeholder="Mã lịch, thú cưng, dịch vụ, combo, nhân viên hoặc phòng" />
                </label>
                <label>Trạng thái lịch
                <select name="status" class="pc-select">
                    <option value="ALL" ${statusFilter == 'ALL' ? 'selected' : ''}>Tất cả trạng thái</option>
                    <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ xác nhận</option>
                    <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>Đã xác nhận</option>
                    <option value="CHECKED_IN" ${statusFilter == 'CHECKED_IN' ? 'selected' : ''}>Đã check-in</option>
                    <option value="IN_PROGRESS" ${statusFilter == 'IN_PROGRESS' ? 'selected' : ''}>Đang thực hiện</option>
                    <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>Hoàn thành</option>
                    <option value="CANCELLED" ${statusFilter == 'CANCELLED' ? 'selected' : ''}>Đã hủy</option>
                    <option value="NO_SHOW" ${statusFilter == 'NO_SHOW' ? 'selected' : ''}>Vắng mặt</option>
                </select></label>
                <label>Loại lịch
                <select name="type" class="pc-select">
                    <option value="ALL" ${typeFilter == 'ALL' ? 'selected' : ''}>Tất cả loại</option>
                    <option value="SERVICE" ${typeFilter == 'SERVICE' ? 'selected' : ''}>Dịch vụ / Combo</option>
                    <option value="BOARDING" ${typeFilter == 'BOARDING' ? 'selected' : ''}>Lưu trú khách sạn</option>
                </select></label>
                <label>Thanh toán
                    <select name="payment" class="pc-select">
                        <option value="ALL">Tất cả hóa đơn</option>
                        <option value="DUE" ${param.payment == 'DUE' ? 'selected' : ''}>Còn phải trả</option>
                        <option value="PENDING" ${param.payment == 'PENDING' ? 'selected' : ''}>Có khoản đang chờ</option>
                        <option value="PAID" ${param.payment == 'PAID' ? 'selected' : ''}>Đã trả đủ</option>
                        <option value="REFUND" ${param.payment == 'REFUND' ? 'selected' : ''}>Có hoàn tiền</option>
                    </select>
                </label>
                <label>Ngày tạo lịch từ<input class="pc-input" type="date" name="from" value="${fn:escapeXml(param.from)}"></label>
                <label>Đến hết ngày<input class="pc-input" type="date" name="to" value="${fn:escapeXml(param.to)}"></label>
                <label>Tổng tiền từ (đ)<input class="pc-input" type="number" min="0" name="min" placeholder="0" value="${fn:escapeXml(param.min)}"></label>
                <label>Tổng tiền đến (đ)<input class="pc-input" type="number" min="0" name="max" placeholder="Không giới hạn" value="${fn:escapeXml(param.max)}"></label>
                <div class="wide actions">
                    <button type="submit" class="pc-btn pc-btn-primary">Tìm kiếm</button>
                    <a href="${pageContext.request.contextPath}/customer/lich-hen" class="pc-btn pc-btn-ghost">Xóa bộ lọc</a>
                    <c:if test="${appointments != null}"><output>${fn:length(appointments)} / ${totalCount} lịch hẹn</output></c:if>
                </div>
            </form>
        </div>

        <!-- Danh sách lịch hẹn -->
        <c:choose>
            <c:when test="${appointments == null and not empty errorMessage}"></c:when>
            <c:when test="${empty appointments and totalCount gt 0}">
                <div class="pc-card pc-empty">
                    <h3>Không tìm thấy lịch hẹn phù hợp</h3>
                    <a class="pc-btn pc-btn-outline" href="${pageContext.request.contextPath}/customer/lich-hen">Xem tất cả lịch hẹn</a>
                </div>
            </c:when>
            <c:when test="${empty appointments}">
                <div class="pc-card pc-empty">
                    <h3>Chưa có lịch hẹn nào</h3>
                    <p>Bạn chưa có lịch hẹn phù hợp với bộ lọc hiện tại.</p>
                    <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary">Đặt lịch ngay</a>
                </div>
            </c:when>
            <c:otherwise>
                <c:forEach var="appt" items="${appointments}">
                    <article class="pc-card">
                        <div class="pc-card-head" style="flex-wrap:wrap;">
                            <div>
                                <h2 style="display:inline-flex;align-items:center;gap:8px;flex-wrap:wrap;">
                                    <span>Lịch hẹn #${appt.appointmentId}</span>
                                    <span class="pc-badge pc-badge-${fn:toLowerCase(appt.status)}">${appt.statusLabel}</span>
                                    <span class="pc-badge pc-badge-primary">${appt.typeLabel}</span>
                                </h2>
                                <div style="font-size:13px;color:var(--pc-muted);margin-top:4px;">
                                    Bé: <strong>${fn:escapeXml(appt.petName)}</strong> (${fn:escapeXml(appt.petSpecies)})
                                    &bull; Đặt lúc: ${appt.formattedCreatedAt}
                                    <c:if test="${not empty appt.comboName}">
                                        &bull; Combo: <strong>${fn:escapeXml(appt.comboName)}</strong>
                                    </c:if>
                                </div>
                            </div>

                            <div class="pc-btn-group">
                                <a class="pc-btn pc-btn-outline pc-btn-sm" href="${pageContext.request.contextPath}/customer/lich-hen?invoiceId=${appt.appointmentId}">Chi tiết hóa đơn</a>
                                <c:if test="${appt.payable}">
                                    <a href="${pageContext.request.contextPath}/customer/thanh-toan?appointmentId=${appt.appointmentId}"
                                       class="pc-btn pc-btn-primary pc-btn-sm">Thanh toán (${appt.formattedRemainingAmount})</a>
                                </c:if>
                                <c:if test="${appt.reviewable}">
                                    <a href="${pageContext.request.contextPath}/customer/danh-gia?appointmentId=${appt.appointmentId}"
                                       class="pc-btn pc-btn-outline pc-btn-sm">Viết đánh giá</a>
                                </c:if>
                            </div>
                        </div>

                        <%@ include file="/WEB-INF/includes/appointmentItems.jspf" %>

                        <!-- Tóm tắt tài chính -->
                        <div class="pc-meta-grid">
                            <div class="pc-meta-item">
                                <span>Tạm tính</span>
                                <strong>${appt.formattedSubtotalAmount}</strong>
                            </div>
                            <c:if test="${appt.adjustmentAmount > 0}">
                                <div class="pc-meta-item">
                                    <span>Phụ thu điều chỉnh</span>
                                    <strong>${appt.formattedAdjustmentAmount}</strong>
                                </div>
                            </c:if>
                            <div class="pc-meta-item">
                                <span>Tổng tiền hóa đơn</span>
                                <strong style="color:var(--pc-primary);">${appt.formattedTotalAmount}</strong>
                            </div>
                            <div class="pc-meta-item">
                                <span>Đã thanh toán / Đang chờ</span>
                                <strong>${appt.formattedPaidAmount} / ${appt.formattedPendingAmount}</strong>
                            </div>
                            <div class="pc-meta-item">
                                <span>Còn phải thanh toán</span>
                                <strong style="color:${appt.remainingAmount > 0 ? 'var(--pc-warn)' : 'var(--pc-success)'};">
                                    ${appt.formattedRemainingAmount}
                                </strong>
                            </div>
                        </div>

                        <c:if test="${appt.status == 'CANCELLED' && not empty appt.cancelReason}">
                            <div class="pc-alert pc-alert-error" style="margin-top:10px;margin-bottom:0;">
                                <span><strong>Lý do hủy:</strong> ${fn:escapeXml(appt.cancelReason)}</span>
                            </div>
                        </c:if>

                        <c:if test="${not empty appt.review}">
                            <div style="margin-top:10px;padding:10px 14px;background:#fffbeb;border:1px solid #fde68a;border-radius:8px;font-size:13.5px;">
                                <span class="pc-stars">
                                    <c:forEach begin="1" end="${appt.review.rating}">&#9733;</c:forEach>
                                </span>
                                <strong style="margin-left:6px;">Đánh giá của bạn (${appt.review.rating}/5):</strong>
                                <c:if test="${not empty appt.review.comment}">
                                    <span>${fn:escapeXml(appt.review.comment)}</span>
                                </c:if>
                            </div>
                        </c:if>

                        <c:if test="${appt.cancellable}">
                            <details style="margin-top:12px;">
                                <summary style="color:var(--pc-danger);">Hủy lịch hẹn này</summary>
                                <form method="post" action="${pageContext.request.contextPath}/customer/lich-hen"
                                      style="margin-top:10px;padding:12px;background:#fef2f2;border:1px solid #fecaca;border-radius:8px;"
                                      onsubmit="return confirm('Bạn chắc chắn muốn hủy lịch hẹn #${appt.appointmentId}?');">
                                    <input type="hidden" name="action" value="cancel" />
                                    <input type="hidden" name="appointmentId" value="${appt.appointmentId}" />
                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                    <div class="pc-form-group" style="margin-bottom:10px;">
                                        <label>Lý do hủy lịch <span class="pc-req">*</span></label>
                                        <input class="pc-input" type="text" name="cancelReason" required maxlength="255"
                                               placeholder="Ví dụ: Bận công việc đột xuất, muốn đổi sang ngày khác..." />
                                    </div>
                                    <c:if test="${appt.paidAmount > 0}">
                                        <p class="pc-hint" style="color:#991b1b;margin-bottom:10px;">
                                            Lưu ý: Lịch hẹn này đã có khoản thanh toán ${appt.formattedPaidAmount}. Sau khi hủy, vui lòng liên hệ quầy PetCare để được hỗ trợ hoàn tiền.
                                        </p>
                                    </c:if>
                                    <button type="submit" class="pc-btn pc-btn-danger pc-btn-sm">Xác nhận hủy lịch</button>
                                </form>
                            </details>
                        </c:if>
                    </article>
                </c:forEach>
            </c:otherwise>
        </c:choose>
    </main>

    <script src="${pageContext.request.contextPath}/assets/js/notifications.js"></script>
</body>
</html>
