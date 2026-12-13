<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Thanh toán hóa đơn | PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=3" />
</head>
<body data-ctx="${pageContext.request.contextPath}" data-user-id="${sessionScope.loggedInUserId}">
    <%@ include file="/WEB-INF/includes/customerNav.jspf" %>

    <main class="pc-main">
        <!-- HERO BANNER -->
        <section class="bk-hero" aria-label="Trung tâm thanh toán và hóa đơn">
            <div class="bk-hero-accent">
                <svg class="bk-hero-paw" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true">
                    <circle cx="7" cy="7.5" r="2.2" />
                    <circle cx="12" cy="5.2" r="2.2" />
                    <circle cx="17" cy="7.5" r="2.2" />
                    <circle cx="4.3" cy="12.2" r="2" />
                    <circle cx="19.7" cy="12.2" r="2" />
                    <path d="M12 11.2c-3.4 0-6.2 2.4-6.2 5.4 0 2 1.7 3.4 3.8 3.4 1 0 1.7-.3 2.4-.3s1.4.3 2.4.3c2.1 0 3.8-1.4 3.8-3.4 0-3-2.8-5.4-6.2-5.4z" />
                </svg>

                <div class="bk-hero-row">
                    <div>
                        <span class="bk-hero-kicker">
                            <span class="bk-hero-kicker-dot" aria-hidden="true"></span>
                            <span>TRUNG TÂM THANH TOÁN &amp; QUẢN LÝ HÓA ĐƠN</span>
                        </span>
                        <h1>Thanh toán hóa đơn</h1>
                        <p class="bk-hero-sub">Thanh toán trực tuyến nhanh chóng, đăng ký thanh toán tiền mặt tại quầy và đối soát minh bạch toàn bộ lịch sử giao dịch của bạn.</p>
                    </div>
                    <div class="bk-hero-actions">
                        <a href="${pageContext.request.contextPath}/customer/lich-hen" class="bk-btn-white">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" aria-hidden="true">
                                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"></path>
                                <polyline points="14 2 14 8 20 8"></polyline>
                                <line x1="16" y1="13" x2="8" y2="13"></line>
                                <line x1="16" y1="17" x2="8" y2="17"></line>
                            </svg>
                            <span>Lịch hẹn của tôi</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/dat-lich" class="bk-btn-glass">
                            <span>+ Đặt lịch mới</span>
                        </a>
                    </div>
                </div>
            </div>
        </section>

        <!-- ALERTS -->
        <c:if test="${not empty errorMessage}">
            <div class="pc-alert pc-alert-error" role="alert">
                <span>${fn:escapeXml(errorMessage)}</span>
            </div>
        </c:if>
        <c:if test="${not empty successMessage}">
            <div class="pc-alert pc-alert-success" role="status">
                <span>${fn:escapeXml(successMessage)}</span>
            </div>
        </c:if>

        <!-- 4 KPI CARDS -->
        <div class="pc-kpi-grid">
            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Còn phải thanh toán</div>
                    <div class="pc-kpi-val warn">${not empty formattedTotalRemaining ? formattedTotalRemaining : '0 đ'}</div>
                    <div class="pc-kpi-sub">Tổng số dư chưa tất toán</div>
                </div>
                <span class="pc-kpi-ico tone-amber" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                        <line x1="1" y1="10" x2="23" y2="10"></line>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Hóa đơn còn nợ</div>
                    <div class="pc-kpi-val primary">${payableCount != null ? payableCount : 0}</div>
                    <div class="pc-kpi-sub">Lịch hẹn có thể thanh toán</div>
                </div>
                <span class="pc-kpi-ico tone-blue" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"></path>
                        <polyline points="14 2 14 8 20 8"></polyline>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Tổng đã thanh toán</div>
                    <div class="pc-kpi-val success">${not empty formattedTotalPaid ? formattedTotalPaid : '0 đ'}</div>
                    <div class="pc-kpi-sub">Đã trừ các khoản hoàn tiền</div>
                </div>
                <span class="pc-kpi-ico tone-emerald" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                        <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                        <polyline points="22 4 12 14.01 9 11.01"></polyline>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Giao dịch đang chờ</div>
                    <div class="pc-kpi-val">${pendingCount != null ? pendingCount : 0}</div>
                    <div class="pc-kpi-sub">Chờ xác nhận Online / Quầy</div>
                </div>
                <span class="pc-kpi-ico" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <circle cx="12" cy="12" r="9"></circle>
                        <polyline points="12 7 12 12 15 15"></polyline>
                    </svg>
                </span>
            </div>
        </div>

        <!-- PENDING TRANSACTIONS REQUIRING ACTION -->
        <c:if test="${not empty pendingPayments}">
            <section class="pc-card" style="border-color:#fcd34d;background:linear-gradient(180deg,#fffef9 0%,#fffdf5 100%);">
                <div class="pc-card-head">
                    <div class="bk-head-left">
                        <span class="pc-kpi-ico tone-amber" aria-hidden="true">
                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <circle cx="12" cy="12" r="9"></circle>
                                <polyline points="12 7 12 12 15 15"></polyline>
                            </svg>
                        </span>
                        <div>
                            <h2>Giao dịch đang chờ xác nhận (${fn:length(pendingPayments)})</h2>
                            <p class="bk-head-sub">Hoàn tất xác nhận chuyển khoản trực tuyến hoặc hủy yêu cầu để đổi phương thức khác</p>
                        </div>
                    </div>
                </div>

                <c:forEach var="p" items="${pendingPayments}">
                    <article class="pc-item-card" style="background:#ffffff;">
                        <div style="display:flex;justify-content:space-between;align-items:flex-start;gap:14px;flex-wrap:wrap;">
                            <div style="flex:1;min-width:240px;">
                                <div class="pc-appt-title-row">
                                    <strong>Giao dịch #${p.paymentId}</strong>
                                    <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${p.appointmentId}#appt-${p.appointmentId}" class="pc-badge pc-badge-primary">
                                        Lịch hẹn #${p.appointmentId}
                                    </a>
                                    <span class="pc-badge pc-badge-pending">${p.statusLabel}</span>
                                </div>

                                <div style="font-size:0.85rem;margin-top:6px;color:var(--pc-text-2);">
                                    Số tiền: <strong style="color:var(--pc-primary);font-size:0.95rem;">${p.formattedAmount}</strong>
                                    &bull; Phương thức: <strong>${p.methodLabel}</strong>
                                </div>

                                <c:choose>
                                    <c:when test="${p.method == 'ONLINE'}">
                                        <div class="pc-transfer-card">
                                            <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;flex-wrap:wrap;">
                                                <span><strong>Thông tin chuyển khoản mô phỏng:</strong> Ngân hàng MB Bank &bull; STK <code>0988123456</code> (PETCARE SPA)</span>
                                                <c:if test="${not empty p.transactionRef}">
                                                    <button type="button" class="pc-copy-code" data-copy-text="${fn:escapeXml(p.transactionRef)}" title="Sao chép mã nội dung chuyển khoản">
                                                        <span>${fn:escapeXml(p.transactionRef)}</span>
                                                        <span data-copy-label style="font-family:inherit;font-size:0.72rem;color:var(--pc-muted);">Sao chép</span>
                                                    </button>
                                                </c:if>
                                            </div>
                                            <div style="margin-top:4px;font-size:0.76rem;color:#047857;">
                                                Sau khi đối chiếu nội dung chuyển khoản, nhấn <strong>"Xác nhận đã chuyển khoản"</strong> để hệ thống ghi nhận hoàn tất ngay.
                                            </div>
                                        </div>
                                    </c:when>
                                    <c:otherwise>
                                        <div class="pc-hint" style="margin-top:6px;">
                                            Vui lòng cung cấp mã lịch hẹn <strong>#${p.appointmentId}</strong> cho lễ tân khi đến cơ sở để nhân viên xác nhận thu tiền mặt.
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                            </div>

                            <div class="pc-btn-group">
                                <c:if test="${p.method == 'ONLINE'}">
                                    <form method="post" action="${pageContext.request.contextPath}/customer/thanh-toan" style="display:inline;">
                                        <input type="hidden" name="action" value="confirmOnline" />
                                        <input type="hidden" name="paymentId" value="${p.paymentId}" />
                                        <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                        <button type="submit" class="pc-btn pc-btn-primary pc-btn-sm">
                                            &#10003; Xác nhận đã chuyển khoản
                                        </button>
                                    </form>
                                </c:if>

                                <form method="post" action="${pageContext.request.contextPath}/customer/thanh-toan" style="display:inline;">
                                    <input type="hidden" name="action" value="cancelPending" />
                                    <input type="hidden" name="paymentId" value="${p.paymentId}" />
                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                    <button type="submit" class="pc-btn pc-btn-danger-outline pc-btn-sm">
                                        Hủy yêu cầu
                                    </button>
                                </form>
                            </div>
                        </div>
                    </article>
                </c:forEach>
            </section>
        </c:if>

        <div class="pc-layout-split">
            <!-- LEFT: INITIATE PAYMENT FORM -->
            <section class="pc-card" id="paymentFormSection">
                <div class="pc-card-head">
                    <div class="bk-head-left">
                        <span class="bk-head-icon" aria-hidden="true">
                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                                <line x1="1" y1="10" x2="23" y2="10"></line>
                            </svg>
                        </span>
                        <div>
                            <h2>Thực hiện thanh toán</h2>
                            <p class="bk-head-sub">Chọn lịch hẹn, mức thanh toán và phương thức phù hợp</p>
                        </div>
                    </div>
                </div>

                <c:choose>
                    <c:when test="${empty payableAppointments}">
                        <div class="pc-empty-state" style="padding:28px 14px;">
                            <div class="pc-empty-illust" aria-hidden="true">
                                <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                    <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                                    <polyline points="22 4 12 14.01 9 11.01"></polyline>
                                </svg>
                            </div>
                            <h3>Không có hóa đơn chờ thanh toán</h3>
                            <p>Tất cả lịch hẹn hiện tại của bạn đã được thanh toán đầy đủ hoặc đang chờ nhân viên xác nhận.</p>
                            <div class="pc-empty-actions">
                                <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary pc-btn-sm">+ Đặt lịch mới</a>
                                <a href="${pageContext.request.contextPath}/customer/lich-hen" class="pc-btn pc-btn-outline pc-btn-sm">Xem lịch hẹn</a>
                            </div>
                        </div>
                    </c:when>

                    <c:otherwise>
                        <form method="post" action="${pageContext.request.contextPath}/customer/thanh-toan">
                            <input type="hidden" name="action" value="pay" />
                            <input type="hidden" name="paymentKey" value="${fn:escapeXml(paymentKey)}" />
                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />

                            <div class="pc-form-group">
                                <label for="payApptSelect">Chọn lịch hẹn cần thanh toán <span class="pc-req">*</span></label>
                                <select id="payApptSelect" class="pc-select" name="appointmentId" required>
                                    <c:forEach var="appt" items="${payableAppointments}" varStatus="st">
                                        <option value="${appt.appointmentId}"
                                                data-remaining="${appt.remainingAmount}"
                                                data-remaining-formatted="${appt.formattedRemainingAmount}"
                                                ${(not empty selectedAppointmentId && selectedAppointmentId == appt.appointmentId.toString()) || (empty selectedAppointmentId && st.first) ? 'selected' : ''}>
                                            #${appt.appointmentId} — Bé ${fn:escapeXml(appt.petName)} (${appt.typeLabel} &bull; Còn lại: ${appt.formattedRemainingAmount})
                                        </option>
                                    </c:forEach>
                                </select>
                            </div>

                            <div class="bk-estimate-box" style="margin-bottom:14px;">
                                <span class="bk-estimate-label">Số dư còn phải trả của lịch hẹn</span>
                                <span class="bk-estimate-val" id="payRemainingReadout">${payableAppointments[0].formattedRemainingAmount}</span>
                            </div>

                            <div class="pc-form-group">
                                <label for="payAmount">Số tiền thanh toán (VNĐ) <span class="pc-req">*</span></label>
                                <input id="payAmount" class="pc-input" type="number" name="amount"
                                       min="1" step="1"
                                       max="${payableAppointments[0].remainingAmount}"
                                       value="${payableAppointments[0].remainingAmount}" required />
                                <div class="pc-quick-amounts">
                                    <button type="button" class="pc-amt-chip" data-pay-ratio="1">Thanh toán đủ 100%</button>
                                    <button type="button" class="pc-amt-chip" data-pay-ratio="0.5">Tạm ứng / Đặt cọc 50%</button>
                                </div>
                            </div>

                            <div class="pc-form-group">
                                <label>Phương thức thanh toán <span class="pc-req">*</span></label>
                                <div class="pc-method-grid">
                                    <label class="pc-method-card is-selected">
                                        <input type="radio" name="method" value="ONLINE" checked data-method-card />
                                        <span class="pc-method-body">
                                            <strong>Trực tuyến (Online)</strong>
                                            <span>Tự sinh mã giao dịch chống trùng, xác nhận tức thì</span>
                                        </span>
                                    </label>

                                    <label class="pc-method-card">
                                        <input type="radio" name="method" value="CASH" data-method-card />
                                        <span class="pc-method-body">
                                            <strong>Tiền mặt tại quầy</strong>
                                            <span>Tạo phiếu thu chờ nhân viên lễ tân xác nhận</span>
                                        </span>
                                    </label>
                                </div>

                                <div id="pcOnlineInstantWrap" style="margin-top:8px;padding:10px 12px;border-radius:11px;background:var(--pc-surface-alt);border:1px solid var(--pc-border);font-size:0.8rem;">
                                    <label style="display:flex;align-items:center;gap:8px;margin:0;font-weight:600;cursor:pointer;">
                                        <input type="checkbox" name="instantConfirm" value="true" checked style="width:16px;height:16px;accent-color:var(--pc-primary);" />
                                        <span>Xác nhận hoàn tất thanh toán Online ngay trong 1 bước (bỏ chọn nếu muốn xem mã chuyển khoản trước)</span>
                                    </label>
                                </div>
                            </div>

                            <div class="bk-form-footer">
                                <span class="bk-form-note">Mỗi giao dịch đều được bảo vệ bằng khóa UUID chống thanh toán trùng.</span>
                                <button type="submit" class="pc-btn pc-btn-primary" style="width:100%;">
                                    Xác nhận thanh toán
                                </button>
                            </div>
                        </form>
                    </c:otherwise>
                </c:choose>
            </section>

            <!-- RIGHT: BALANCE OVERVIEW & FULL TRANSACTION HISTORY -->
            <div>
                <section class="pc-card">
                    <div class="pc-card-head">
                        <div class="bk-head-left">
                            <span class="bk-head-icon" aria-hidden="true">
                                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <line x1="12" y1="1" x2="12" y2="23"></line>
                                    <path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6"></path>
                                </svg>
                            </span>
                            <div>
                                <h2>Công nợ theo lịch hẹn (${fn:length(allBalances)})</h2>
                                <p class="bk-head-sub">Tổng hợp hóa đơn của các lịch hẹn đang hoạt động &amp; đã hoàn thành</p>
                            </div>
                        </div>
                    </div>

                    <c:choose>
                        <c:when test="${empty allBalances}">
                            <div class="pc-empty" style="padding:20px;">
                                <p>Chưa có lịch hẹn phát sinh hóa đơn.</p>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <div class="pc-table-wrap">
                                <table class="pc-table">
                                    <thead>
                                        <tr>
                                            <th>Lịch hẹn</th>
                                            <th>Thú cưng / Loại</th>
                                            <th>Tổng hóa đơn</th>
                                            <th>Đã trả / Đang chờ</th>
                                            <th>Còn lại</th>
                                            <th>Thao tác</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <c:forEach var="b" items="${allBalances}">
                                            <tr>
                                                <td>
                                                    <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${b.appointmentId}#appt-${b.appointmentId}" style="font-weight:700;">
                                                        #${b.appointmentId}
                                                    </a>
                                                    <div><span class="pc-badge pc-badge-${fn:toLowerCase(b.status)}" style="margin-top:3px;">${b.statusLabel}</span></div>
                                                </td>
                                                <td>
                                                    <strong>${fn:escapeXml(b.petName)}</strong>
                                                    <div style="font-size:0.76rem;color:var(--pc-muted);">
                                                        ${b.typeLabel}
                                                        <c:if test="${not empty b.description}"> &bull; ${fn:escapeXml(b.description)}</c:if>
                                                    </div>
                                                </td>
                                                <td><strong>${b.formattedTotalAmount}</strong></td>
                                                <td>${b.formattedPaidOrPendingAmount}</td>
                                                <td>
                                                    <strong style="color:${b.remainingAmount > 0 ? 'var(--pc-warn)' : 'var(--pc-success)'};">
                                                        ${b.formattedRemainingAmount}
                                                    </strong>
                                                </td>
                                                <td>
                                                    <c:choose>
                                                        <c:when test="${b.remainingAmount > 0}">
                                                            <button type="button" class="pc-btn pc-btn-outline pc-btn-sm" data-select-pay-appt="${b.appointmentId}">
                                                                Chọn trả
                                                            </button>
                                                        </c:when>
                                                        <c:otherwise>
                                                            <span class="pc-badge pc-badge-paid">Đã tất toán</span>
                                                        </c:otherwise>
                                                    </c:choose>
                                                </td>
                                            </tr>
                                        </c:forEach>
                                    </tbody>
                                </table>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </section>

                <section class="pc-card" data-pc-list-scope>
                    <div class="pc-card-head">
                        <div class="bk-head-left">
                            <span class="bk-head-icon" aria-hidden="true">
                                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <polyline points="22 12 18 12 15 21 9 3 6 12 2 12"></polyline>
                                </svg>
                            </span>
                            <div>
                                <h2>Lịch sử giao dịch (${fn:length(paymentHistory)})</h2>
                                <p class="bk-head-sub">Bao gồm cả giao dịch thanh toán và hoàn tiền</p>
                            </div>
                        </div>
                        <c:if test="${not empty paymentHistory}">
                            <span class="pc-result-counter">Hiển thị <strong data-pc-visible-count>${fn:length(paymentHistory)} / ${fn:length(paymentHistory)}</strong></span>
                        </c:if>
                    </div>

                    <c:if test="${not empty paymentHistory}">
                        <div class="pc-toolbar-row" style="margin-bottom:14px;">
                            <div class="pc-filter-group">
                                <button type="button" class="pc-chip active" data-pc-client-filter="ALL">Tất cả</button>
                                <button type="button" class="pc-chip" data-pc-client-filter="PAID">Đã thanh toán</button>
                                <button type="button" class="pc-chip" data-pc-client-filter="PENDING">Đang chờ</button>
                                <button type="button" class="pc-chip" data-pc-client-filter="REFUND">Hoàn tiền</button>
                                <button type="button" class="pc-chip" data-pc-client-filter="FAILED">Đã hủy</button>
                            </div>
                            <div class="pc-search-wrap" style="max-width:250px;">
                                <span class="pc-search-ico" aria-hidden="true">
                                    <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                        <circle cx="11" cy="11" r="8"></circle>
                                        <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                                    </svg>
                                </span>
                                <input type="search" class="pc-search-input" data-pc-search
                                       aria-label="Tìm giao dịch"
                                       placeholder="Tìm mã GD, mã tham chiếu..." />
                                <button type="button" class="pc-search-clear" data-pc-search-clear hidden aria-label="Xóa">&times;</button>
                            </div>
                        </div>
                    </c:if>

                    <c:choose>
                        <c:when test="${empty paymentHistory}">
                            <div class="pc-empty" style="padding:22px;">
                                <p>Bạn chưa phát sinh giao dịch thanh toán nào.</p>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <div class="pc-empty" data-pc-no-match hidden>
                                <p>Không tìm thấy giao dịch khớp điều kiện lọc.</p>
                            </div>
                            <div class="pc-table-wrap">
                                <table class="pc-table">
                                    <thead>
                                        <tr>
                                            <th>Mã GD</th>
                                            <th>Lịch hẹn</th>
                                            <th>Loại</th>
                                            <th>Số tiền</th>
                                            <th>Phương thức</th>
                                            <th>Trạng thái</th>
                                            <th>Mã tham chiếu / Thời gian</th>
                                        </tr>
                                    </thead>
                                    <tbody>
                                        <c:forEach var="p" items="${paymentHistory}">
                                            <tr data-pc-item data-pc-category="${p.status} ${p.paymentType}">
                                                <td><strong>#${p.paymentId}</strong></td>
                                                <td>
                                                    <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${p.appointmentId}#appt-${p.appointmentId}" style="font-weight:700;">
                                                        #${p.appointmentId}
                                                    </a>
                                                </td>
                                                <td>
                                                    <span class="pc-badge ${p.paymentType == 'REFUND' ? 'pc-badge-confirmed' : 'pc-badge-neutral'}">
                                                        ${p.paymentTypeLabel}
                                                    </span>
                                                </td>
                                                <td><strong>${p.formattedAmount}</strong></td>
                                                <td>${p.methodLabel}</td>
                                                <td><span class="pc-badge pc-badge-${fn:toLowerCase(p.status)}">${p.statusLabel}</span></td>
                                                <td style="font-size:0.78rem;color:var(--pc-muted);">
                                                    <c:if test="${not empty p.transactionRef}">
                                                        <div><code>${fn:escapeXml(p.transactionRef)}</code></div>
                                                    </c:if>
                                                    <div>${not empty p.formattedPaidAt ? p.formattedPaidAt : 'Chưa chốt thời gian'}</div>
                                                </td>
                                            </tr>
                                        </c:forEach>
                                    </tbody>
                                </table>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </section>
            </div>
        </div>
    </main>

    <script src="${pageContext.request.contextPath}/assets/js/customer.js?v=3"></script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js"></script>
</body>
</html>
