<%@ page import="com.petcare.utils.PublicIds" %>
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
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=3" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1" />
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-skeleton-variant="customer" data-skeleton-entry>
    <%@ include file="/WEB-INF/includes/customerNav.jspf" %>

    <main class="pc-main">
        <!-- HERO BANNER -->
        <section class="bk-hero" aria-label="Quản lý lịch hẹn của tôi">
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
                            <span>QUẢN LÝ LỊCH HẸN &amp; TIẾN ĐỘ CHĂM SÓC</span>
                        </span>
                        <h1>Lịch hẹn của tôi</h1>
                        <p class="bk-hero-sub">Theo dõi chi tiết lịch dịch vụ, gói combo, phòng lưu trú, trạng thái thanh toán, đánh giá và chủ động hủy lịch khi cần.</p>
                    </div>
                    <div class="bk-hero-actions">
                        <a href="${pageContext.request.contextPath}/customer/dat-lich" class="bk-btn-white">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" aria-hidden="true">
                                <line x1="12" y1="5" x2="12" y2="19"></line>
                                <line x1="5" y1="12" x2="19" y2="12"></line>
                            </svg>
                            <span>Đặt lịch mới</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thanh-toan" class="bk-btn-glass">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" aria-hidden="true">
                                <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                                <line x1="1" y1="10" x2="23" y2="10"></line>
                            </svg>
                            <span>Thanh toán hóa đơn</span>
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

        <!-- KPI CARDS (CLICKABLE QUICK FILTERS) -->
        <div class="pc-kpi-grid">
            <a href="${pageContext.request.contextPath}/customer/lich-hen?status=ALL&amp;type=${fn:escapeXml(typeFilter)}"
               class="pc-kpi-card${statusFilter == 'ALL' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Tổng lịch hẹn</div>
                    <div class="pc-kpi-val">${totalCount != null ? totalCount : 0}</div>
                    <div class="pc-kpi-sub">Toàn bộ lịch sử đặt lịch</div>
                </div>
                <span class="pc-kpi-ico" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <rect x="3" y="4" width="18" height="18" rx="2"></rect>
                        <line x1="16" y1="2" x2="16" y2="6"></line>
                        <line x1="8" y1="2" x2="8" y2="6"></line>
                        <line x1="3" y1="10" x2="21" y2="10"></line>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/lich-hen?status=PENDING&amp;type=${fn:escapeXml(typeFilter)}"
               class="pc-kpi-card${statusFilter == 'PENDING' || statusFilter == 'CONFIRMED' || statusFilter == 'CHECKED_IN' || statusFilter == 'IN_PROGRESS' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Đang hoạt động</div>
                    <div class="pc-kpi-val primary">${activeCount != null ? activeCount : 0}</div>
                    <div class="pc-kpi-sub">Chờ xác nhận &amp; đang phục vụ</div>
                </div>
                <span class="pc-kpi-ico tone-blue" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <circle cx="12" cy="12" r="9"></circle>
                        <polyline points="12 7 12 12 15 15"></polyline>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/lich-hen?status=COMPLETED&amp;type=${fn:escapeXml(typeFilter)}"
               class="pc-kpi-card${statusFilter == 'COMPLETED' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Đã hoàn thành</div>
                    <div class="pc-kpi-val success">${completedCount != null ? completedCount : 0}</div>
                    <div class="pc-kpi-sub">Sẵn sàng gửi đánh giá</div>
                </div>
                <span class="pc-kpi-ico tone-emerald" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                        <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                        <polyline points="22 4 12 14.01 9 11.01"></polyline>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/lich-hen?status=CANCELLED&amp;type=${fn:escapeXml(typeFilter)}"
               class="pc-kpi-card${statusFilter == 'CANCELLED' || statusFilter == 'NO_SHOW' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Đã hủy / Vắng mặt</div>
                    <div class="pc-kpi-val danger">${cancelledCount != null ? cancelledCount : 0}</div>
                    <div class="pc-kpi-sub">Có thể đặt lại bất kỳ lúc nào</div>
                </div>
                <span class="pc-kpi-ico tone-rose" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <circle cx="12" cy="12" r="10"></circle>
                        <line x1="15" y1="9" x2="9" y2="15"></line>
                        <line x1="9" y1="9" x2="15" y2="15"></line>
                    </svg>
                </span>
            </a>
        </div>

        <!-- ACTIONABLE CALLOUTS FOR UNPAID OR REVIEWABLE APPOINTMENTS -->
        <c:if test="${(unpaidCount != null && unpaidCount > 0) || (reviewableCount != null && reviewableCount > 0)}">
            <div class="pc-callout-row">
                <c:if test="${unpaidCount != null && unpaidCount > 0}">
                    <div class="pc-callout tone-amber">
                        <div class="pc-callout-left">
                            <span class="pc-kpi-ico tone-amber" aria-hidden="true">
                                <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                                    <line x1="1" y1="10" x2="23" y2="10"></line>
                                </svg>
                            </span>
                            <div class="pc-callout-text">
                                <strong>Có ${unpaidCount} lịch hẹn còn số dư cần thanh toán (${formattedTotalUnpaid})</strong>
                                <span>Thanh toán trực tuyến nhanh chóng hoặc đăng ký thanh toán tiền mặt tại quầy.</span>
                            </div>
                        </div>
                        <a href="${pageContext.request.contextPath}/customer/thanh-toan" class="pc-btn pc-btn-primary pc-btn-sm">Thanh toán ngay</a>
                    </div>
                </c:if>

                <c:if test="${reviewableCount != null && reviewableCount > 0}">
                    <div class="pc-callout tone-emerald">
                        <div class="pc-callout-left">
                            <span class="pc-kpi-ico tone-emerald" aria-hidden="true">
                                <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"></polygon>
                                </svg>
                            </span>
                            <div class="pc-callout-text">
                                <strong>Bạn có ${reviewableCount} lịch hẹn đã hoàn thành chờ đánh giá</strong>
                                <span>Chia sẻ cảm nhận để giúp đội ngũ PetCare chăm sóc bé ngày càng tốt hơn.</span>
                            </div>
                        </div>
                        <a href="${pageContext.request.contextPath}/customer/danh-gia" class="pc-btn pc-btn-outline pc-btn-sm">Đánh giá dịch vụ</a>
                    </div>
                </c:if>
            </div>
        </c:if>

        <div data-pc-list-scope>
            <!-- UNIFIED FILTER & SEARCH TOOLBAR -->
            <div class="pc-toolbar">
                <div class="pc-toolbar-row">
                    <form method="get" action="${pageContext.request.contextPath}/customer/lich-hen" class="pc-filter-group" style="flex:1;flex-wrap:wrap;gap:8px;">
                        <input class="pc-input" type="search" name="q" maxlength="100"
                               value="${fn:escapeXml(param.q)}"
                               style="width:auto;min-width:220px;flex:1;min-height:40px;padding:6px 12px;"
                               aria-label="Tìm lịch hẹn và hóa đơn"
                               placeholder="Tìm mã lịch hẹn, tên bé, dịch vụ, combo, nhân viên, phòng..." />

                        <select name="status" class="pc-select" style="width:auto;min-width:155px;min-height:40px;padding:6px 12px;" aria-label="Lọc trạng thái lịch hẹn" onchange="this.form.submit()">
                            <option value="ALL" ${statusFilter == 'ALL' ? 'selected' : ''}>Tất cả trạng thái</option>
                            <option value="PENDING" ${statusFilter == 'PENDING' ? 'selected' : ''}>Chờ xác nhận</option>
                            <option value="CONFIRMED" ${statusFilter == 'CONFIRMED' ? 'selected' : ''}>Đã xác nhận</option>
                            <option value="CHECKED_IN" ${statusFilter == 'CHECKED_IN' ? 'selected' : ''}>Đã check-in</option>
                            <option value="IN_PROGRESS" ${statusFilter == 'IN_PROGRESS' ? 'selected' : ''}>Đang thực hiện</option>
                            <option value="COMPLETED" ${statusFilter == 'COMPLETED' ? 'selected' : ''}>Hoàn thành</option>
                            <option value="CANCELLED" ${statusFilter == 'CANCELLED' ? 'selected' : ''}>Đã hủy</option>
                            <option value="NO_SHOW" ${statusFilter == 'NO_SHOW' ? 'selected' : ''}>Vắng mặt</option>
                        </select>

                        <select name="type" class="pc-select" style="width:auto;min-width:145px;min-height:40px;padding:6px 12px;" aria-label="Lọc loại lịch hẹn" onchange="this.form.submit()">
                            <option value="ALL" ${typeFilter == 'ALL' ? 'selected' : ''}>Tất cả loại</option>
                            <option value="SERVICE" ${typeFilter == 'SERVICE' ? 'selected' : ''}>Dịch vụ / Combo</option>
                            <option value="BOARDING" ${typeFilter == 'BOARDING' ? 'selected' : ''}>Lưu trú khách sạn</option>
                        </select>

                        <select name="payment" class="pc-select" style="width:auto;min-width:145px;min-height:40px;padding:6px 12px;" aria-label="Lọc thanh toán" onchange="this.form.submit()">
                            <option value="ALL" ${empty param.payment || param.payment == 'ALL' ? 'selected' : ''}>Mọi thanh toán</option>
                            <option value="DUE" ${param.payment == 'DUE' ? 'selected' : ''}>Còn phải trả</option>
                            <option value="PENDING" ${param.payment == 'PENDING' ? 'selected' : ''}>Chờ xác nhận</option>
                            <option value="PAID" ${param.payment == 'PAID' ? 'selected' : ''}>Đã trả đủ</option>
                            <option value="REFUND" ${param.payment == 'REFUND' ? 'selected' : ''}>Có hoàn tiền</option>
                        </select>

                        <input class="pc-input" type="date" name="from" value="${fn:escapeXml(param.from)}"
                               style="width:auto;min-height:40px;padding:6px 10px;" aria-label="Từ ngày tạo" title="Từ ngày tạo" />
                        <input class="pc-input" type="date" name="to" value="${fn:escapeXml(param.to)}"
                               style="width:auto;min-height:40px;padding:6px 10px;" aria-label="Đến ngày tạo" title="Đến ngày tạo" />
                        <input class="pc-input" type="number" name="min" min="0" step="1000" value="${fn:escapeXml(param.min)}"
                               style="width:115px;min-height:40px;padding:6px 10px;" aria-label="Tiền tối thiểu" placeholder="Từ (đ)" />
                        <input class="pc-input" type="number" name="max" min="0" step="1000" value="${fn:escapeXml(param.max)}"
                               style="width:115px;min-height:40px;padding:6px 10px;" aria-label="Tiền tối đa" placeholder="Đến (đ)" />

                        <button type="submit" class="pc-btn pc-btn-primary pc-btn-sm">Tìm &amp; Lọc</button>
                        <c:if test="${statusFilter != 'ALL' || typeFilter != 'ALL' || not empty param.q || (not empty param.payment && param.payment != 'ALL') || not empty param.from || not empty param.to || not empty param.min || not empty param.max}">
                            <a href="${pageContext.request.contextPath}/customer/lich-hen" class="pc-btn pc-btn-ghost pc-btn-sm">Xóa bộ lọc</a>
                        </c:if>
                    </form>

                    <div class="pc-search-wrap" style="max-width:240px;">
                        <span class="pc-search-ico" aria-hidden="true">
                            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                <circle cx="11" cy="11" r="8"></circle>
                                <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                            </svg>
                        </span>
                        <input type="search" class="pc-search-input" data-pc-search
                               aria-label="Lọc nhanh trên trang"
                               placeholder="Lọc nhanh trên danh sách..." />
                        <button type="button" class="pc-search-clear" data-pc-search-clear hidden aria-label="Xóa từ khóa">&times;</button>
                    </div>
                </div>

                <div class="pc-toolbar-row" style="border-top:1px solid var(--pc-border);padding-top:11px;">
                    <div class="pc-filter-group" aria-label="Lọc nhanh trạng thái">
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?status=ALL&amp;type=${fn:escapeXml(typeFilter)}"
                           class="pc-chip ${statusFilter == 'ALL' ? 'active' : ''}">Tất cả</a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?status=PENDING&amp;type=${fn:escapeXml(typeFilter)}"
                           class="pc-chip ${statusFilter == 'PENDING' ? 'active' : ''}">Chờ xác nhận</a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?status=CONFIRMED&amp;type=${fn:escapeXml(typeFilter)}"
                           class="pc-chip ${statusFilter == 'CONFIRMED' ? 'active' : ''}">Đã xác nhận</a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?status=IN_PROGRESS&amp;type=${fn:escapeXml(typeFilter)}"
                           class="pc-chip ${statusFilter == 'IN_PROGRESS' ? 'active' : ''}">Đang thực hiện</a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?status=COMPLETED&amp;type=${fn:escapeXml(typeFilter)}"
                           class="pc-chip ${statusFilter == 'COMPLETED' ? 'active' : ''}">Hoàn thành</a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?status=CANCELLED&amp;type=${fn:escapeXml(typeFilter)}"
                           class="pc-chip ${statusFilter == 'CANCELLED' ? 'active' : ''}">Đã hủy</a>
                    </div>
                    <c:if test="${not empty appointments}">
                        <span class="pc-result-counter">Hiển thị <strong data-pc-visible-count>${fn:length(appointments)} / ${fn:length(appointments)}</strong> lịch hẹn</span>
                    </c:if>
                </div>
            </div>

            <!-- APPOINTMENT LIST -->
            <c:choose>
                <c:when test="${empty appointments}">
                    <div class="pc-card pc-empty-state">
                        <div class="pc-empty-illust" aria-hidden="true">
                            <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                <rect x="3" y="4" width="18" height="18" rx="2"></rect>
                                <line x1="16" y1="2" x2="16" y2="6"></line>
                                <line x1="8" y1="2" x2="8" y2="6"></line>
                                <line x1="3" y1="10" x2="21" y2="10"></line>
                            </svg>
                        </div>
                        <c:choose>
                            <c:when test="${statusFilter != 'ALL' || typeFilter != 'ALL'}">
                                <h3>Không có lịch hẹn khớp bộ lọc</h3>
                                <p>Chưa tìm thấy lịch hẹn nào phù hợp với điều kiện lọc hiện tại. Bạn có thể xóa bộ lọc để xem toàn bộ danh sách hoặc tạo lịch hẹn mới.</p>
                                <div class="pc-empty-actions">
                                    <a href="${pageContext.request.contextPath}/customer/lich-hen" class="pc-btn pc-btn-outline">Xem tất cả lịch hẹn</a>
                                    <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary">+ Đặt lịch mới</a>
                                </div>
                            </c:when>
                            <c:otherwise>
                                <h3>Chưa có lịch hẹn nào</h3>
                                <p>Bạn chưa đặt lịch chăm sóc Spa, gói Combo hay phòng lưu trú khách sạn nào cho bé cưng. Hãy đặt lịch đầu tiên chỉ trong vài bước đơn giản!</p>
                                <div class="pc-empty-actions">
                                    <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary">+ Đặt lịch ngay</a>
                                    <a href="${pageContext.request.contextPath}/customer/thu-cung" class="pc-btn pc-btn-outline">Quản lý thú cưng</a>
                                </div>
                            </c:otherwise>
                        </c:choose>
                    </div>
                </c:when>

                <c:otherwise>
                    <div class="pc-card pc-empty-state" data-pc-no-match hidden>
                        <div class="pc-empty-illust" aria-hidden="true">
                            <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                <circle cx="11" cy="11" r="8"></circle>
                                <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                            </svg>
                        </div>
                        <h3>Không tìm thấy lịch hẹn phù hợp từ khóa</h3>
                        <p>Hãy thử tìm bằng mã lịch hẹn (ví dụ: #12), tên thú cưng, tên dịch vụ hoặc tên nhân viên.</p>
                    </div>

                    <c:forEach var="appt" items="${appointments}">
                        <c:set var="isHighlighted" value="${not empty highlightId && highlightId == appt.appointmentId.toString()}" />
                        <article id="appt-${PublicIds.code('appointment',appt.appointmentId)}"
                                 class="pc-card pc-appt-card${isHighlighted ? ' is-highlighted' : ''}"
                                 data-pc-item>
                            <div class="pc-card-head">
                                <div>
                                    <div class="pc-appt-title-row">
                                        <h2>Lịch hẹn #${PublicIds.code('appointment',appt.appointmentId)}</h2>
                                        <span class="pc-badge pc-badge-${fn:toLowerCase(appt.status)}">${appt.statusLabel}</span>
                                        <span class="pc-badge pc-badge-primary">${appt.typeLabel}</span>
                                        <c:if test="${not empty appt.comboName}">
                                            <span class="pc-badge pc-badge-completed">Combo: ${fn:escapeXml(appt.comboName)}</span>
                                        </c:if>
                                    </div>
                                    <div class="pc-appt-subline">
                                        <span>Bé: <strong>${fn:escapeXml(appt.petName)}</strong> (${fn:escapeXml(appt.petSpecies)})</span>
                                        <span>&bull;</span>
                                        <span>Đặt lúc: ${appt.formattedCreatedAt}</span>
                                    </div>
                                </div>

                                <div class="pc-btn-group">
                                    <c:if test="${appt.status != 'DRAFT'}">
                                        <a href="${pageContext.request.contextPath}/customer/lich-hen?invoiceId=${PublicIds.code('appointment',appt.appointmentId)}"
                                           class="pc-btn pc-btn-outline pc-btn-sm">
                                            Chi tiết hóa đơn
                                        </a>
                                        <a href="${pageContext.request.contextPath}/customer/lich-hen?invoiceId=${PublicIds.code('appointment',appt.appointmentId)}&amp;format=pdf"
                                           data-no-skeleton
                                           class="pc-btn pc-btn-ghost pc-btn-sm">
                                            Tải PDF
                                        </a>
                                    </c:if>
                                    <c:if test="${appt.payable}">
                                        <a href="${pageContext.request.contextPath}/customer/thanh-toan?appointmentId=${PublicIds.code('appointment',appt.appointmentId)}"
                                           class="pc-btn pc-btn-primary pc-btn-sm">
                                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                                <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                                                <line x1="1" y1="10" x2="23" y2="10"></line>
                                            </svg>
                                            <span>Thanh toán (${appt.formattedRemainingAmount})</span>
                                        </a>
                                    </c:if>
                                    <c:if test="${appt.reviewable}">
                                        <a href="${pageContext.request.contextPath}/customer/danh-gia?appointmentId=${PublicIds.code('appointment',appt.appointmentId)}"
                                           class="pc-btn pc-btn-outline pc-btn-sm">
                                            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                                <polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"></polygon>
                                            </svg>
                                            <span>Viết đánh giá</span>
                                        </a>
                                    </c:if>
                                </div>
                            </div>

                            <!-- 4-STEP LIFECYCLE PROGRESS FOR NON-CANCELLED APPOINTMENTS -->
                            <c:if test="${appt.status != 'CANCELLED' && appt.status != 'NO_SHOW'}">
                                <div class="pc-lifecycle" aria-label="Tiến độ xử lý lịch hẹn">
                                    <div class="pc-life-step ${appt.status == 'PENDING' ? 'is-current' : 'is-done'}">
                                        <span class="pc-life-dot" aria-hidden="true">${appt.status == 'PENDING' ? '1' : '&#10003;'}</span>
                                        <span>1. Chờ xác nhận</span>
                                    </div>
                                    <div class="pc-life-step ${appt.status == 'CONFIRMED' ? 'is-current' : (appt.status == 'CHECKED_IN' || appt.status == 'IN_PROGRESS' || appt.status == 'COMPLETED' ? 'is-done' : '')}">
                                        <span class="pc-life-dot" aria-hidden="true">${appt.status == 'CHECKED_IN' || appt.status == 'IN_PROGRESS' || appt.status == 'COMPLETED' ? '&#10003;' : '2'}</span>
                                        <span>2. Đã xác nhận</span>
                                    </div>
                                    <div class="pc-life-step ${appt.status == 'CHECKED_IN' || appt.status == 'IN_PROGRESS' ? 'is-current' : (appt.status == 'COMPLETED' ? 'is-done' : '')}">
                                        <span class="pc-life-dot" aria-hidden="true">${appt.status == 'COMPLETED' ? '&#10003;' : '3'}</span>
                                        <span>3. Check-in &amp; Thực hiện</span>
                                    </div>
                                    <div class="pc-life-step ${appt.status == 'COMPLETED' ? 'is-done' : ''}">
                                        <span class="pc-life-dot" aria-hidden="true">${appt.status == 'COMPLETED' ? '&#10003;' : '4'}</span>
                                        <span>4. Hoàn thành</span>
                                    </div>
                                </div>
                            </c:if>

                            <!-- SERVICE LINES OR BOARDING DETAILS -->
                            <c:if test="${appt.appointmentType == 'SERVICE' && not empty appt.serviceLines}">
                                <div class="pc-table-wrap" style="margin-bottom:12px;">
                                    <table class="pc-table">
                                        <thead>
                                            <tr>
                                                <th>Dịch vụ chăm sóc</th>
                                                <th>Chuyên viên phụ trách</th>
                                                <th>Khung giờ hẹn</th>
                                                <th>Đơn giá lúc đặt</th>
                                                <th>Trạng thái</th>
                                            </tr>
                                        </thead>
                                        <tbody>
                                            <c:forEach var="line" items="${appt.serviceLines}">
                                                <tr>
                                                    <td><strong>${fn:escapeXml(line.serviceName)}</strong></td>
                                                    <td>${fn:escapeXml(line.staffName)}</td>
                                                    <td>${line.formattedStart} &ndash; ${line.formattedEndTime}</td>
                                                    <td>${line.formattedPrice}</td>
                                                    <td><span class="pc-badge pc-badge-${fn:toLowerCase(line.lineStatus)}">${line.lineStatusLabel}</span></td>
                                                </tr>
                                            </c:forEach>
                                        </tbody>
                                    </table>
                                </div>
                            </c:if>

                            <c:if test="${appt.appointmentType == 'BOARDING' && not empty appt.boardingDetail}">
                                <div class="pc-meta-grid">
                                    <div class="pc-meta-item">
                                        <span>Phòng lưu trú</span>
                                        <strong>${fn:escapeXml(appt.boardingDetail.roomCode)} &mdash; ${fn:escapeXml(appt.boardingDetail.roomType)}</strong>
                                    </div>
                                    <div class="pc-meta-item">
                                        <span>Nhận phòng (Check-in)</span>
                                        <strong>${appt.boardingDetail.formattedCheckInDate}</strong>
                                    </div>
                                    <div class="pc-meta-item">
                                        <span>Trả phòng (Check-out)</span>
                                        <strong>${appt.boardingDetail.formattedCheckOutDate} (${appt.boardingDetail.nights} đêm)</strong>
                                    </div>
                                    <div class="pc-meta-item">
                                        <span>Giá phòng / đêm</span>
                                        <strong>${appt.boardingDetail.formattedDailyRate}</strong>
                                    </div>
                                    <c:if test="${not empty appt.boardingDetail.actualCheckIn}">
                                        <div class="pc-meta-item">
                                            <span>Check-in thực tế</span>
                                            <strong>${appt.boardingDetail.formattedActualCheckIn}</strong>
                                        </div>
                                    </c:if>
                                    <c:if test="${not empty appt.boardingDetail.actualCheckOut}">
                                        <div class="pc-meta-item">
                                            <span>Check-out thực tế</span>
                                            <strong>${appt.boardingDetail.formattedActualCheckOut}</strong>
                                        </div>
                                    </c:if>
                                </div>
                            </c:if>

                            <!-- FINANCIAL SUMMARY -->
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
                                    <span><strong>Lý do hủy lịch:</strong> ${fn:escapeXml(appt.cancelReason)}</span>
                                </div>
                            </c:if>

                            <c:if test="${not empty appt.review}">
                                <div style="margin-top:10px;padding:12px 15px;background:#fffbeb;border:1px solid #fde68a;border-radius:12px;font-size:0.84rem;">
                                    <span class="pc-stars">
                                        <c:forEach begin="1" end="${appt.review.rating}">&#9733;</c:forEach>
                                    </span>
                                    <strong style="margin-left:6px;">Đánh giá của bạn (${appt.review.rating}/5):</strong>
                                    <c:if test="${not empty appt.review.comment}">
                                        <span>${fn:escapeXml(appt.review.comment)}</span>
                                    </c:if>
                                </div>
                            </c:if>

                            <!-- CARD FOOTER ACTIONS (REBOOK + CANCEL MODAL) -->
                            <c:set var="rebookUrl" value="${pageContext.request.contextPath}/customer/dat-lich?petId=${PublicIds.code('pet',appt.petId)}${appt.appointmentType == 'BOARDING' ? '&tab=boarding' : (not empty appt.comboId ? '&tab=combo&comboId='.concat(PublicIds.code('combo',appt.comboId)) : '')}" />
                            <div class="pc-appt-footer">
                                <a href="${rebookUrl}" class="pc-btn pc-btn-ghost pc-btn-sm">
                                    <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                        <polyline points="23 4 23 10 17 10"></polyline>
                                        <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10"></path>
                                    </svg>
                                    <span>Đặt lại cho bé ${fn:escapeXml(appt.petName)}</span>
                                </a>

                                <c:if test="${appt.cancellable}">
                                    <div>
                                        <button type="button"
                                                class="pc-btn pc-btn-danger-outline pc-btn-sm"
                                                hidden
                                                data-open-cancel-modal
                                                data-appt-id="${PublicIds.code('appointment',appt.appointmentId)}"
                                                data-pet-name="${fn:escapeXml(appt.petName)}"
                                                data-has-paid="${appt.paidAmount > 0}"
                                                data-paid-formatted="${appt.formattedPaidAmount}">
                                            Hủy lịch hẹn
                                        </button>

                                        <!-- Progressive enhancement fallback when JS disabled -->
                                        <details>
                                            <summary style="color:var(--pc-danger);font-size:0.82rem;font-weight:700;cursor:pointer;">Hủy lịch hẹn này</summary>
                                            <form method="post" action="${pageContext.request.contextPath}/customer/lich-hen"
                                                  style="margin-top:10px;padding:12px;background:#fef2f2;border:1px solid #fecaca;border-radius:12px;">
                                                <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                                <input type="hidden" name="action" value="cancel" />
                                                <input type="hidden" name="appointmentId" value="${PublicIds.code('appointment',appt.appointmentId)}" />
                                                <div class="pc-form-group" style="margin-bottom:10px;">
                                                    <label for="cancelReason_${PublicIds.code('appointment',appt.appointmentId)}">Lý do hủy lịch <span class="pc-req">*</span></label>
                                                    <input id="cancelReason_${PublicIds.code('appointment',appt.appointmentId)}" class="pc-input" type="text" name="cancelReason" required maxlength="255"
                                                           placeholder="Ví dụ: Bận công việc đột xuất, muốn đổi sang ngày khác..." />
                                                </div>
                                                <button type="submit" class="pc-btn pc-btn-danger pc-btn-sm">Xác nhận hủy lịch</button>
                                            </form>
                                        </details>
                                    </div>
                                </c:if>
                            </div>
                        </article>
                    </c:forEach>
                </c:otherwise>
            </c:choose>
        </div>
    </main>

    <!-- NATIVE MODAL FOR CANCELLING APPOINTMENT -->
    <dialog id="pcCancelApptDialog" class="pc-dialog" aria-labelledby="pcCancelDialogTitle">
        <form method="post" action="${pageContext.request.contextPath}/customer/lich-hen">
            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
            <input type="hidden" name="action" value="cancel" />
            <input type="hidden" id="pcCancelApptId" name="appointmentId" value="" />

            <div class="pc-dialog-head">
                <h3 id="pcCancelDialogTitle">Xác nhận hủy lịch hẹn <span id="pcCancelApptLabel" style="color:var(--pc-danger);"></span></h3>
                <button type="button" class="pc-dialog-close" data-close-dialog aria-label="Đóng hộp thoại">&times;</button>
            </div>

            <div class="pc-dialog-body">
                <p style="margin:0 0 14px;font-size:0.85rem;color:var(--pc-muted);">
                    Vui lòng cho PetCare biết lý do hủy để giải phóng khung giờ cho khách hàng khác.
                </p>

                <div id="pcCancelPaidWarn" class="pc-alert pc-alert-error" style="margin-bottom:14px;font-size:0.8rem;" hidden>
                    <span>Lưu ý: Lịch hẹn đã ghi nhận thanh toán <strong id="pcCancelPaidAmt"></strong>. Sau khi hủy, vui lòng liên hệ lễ tân PetCare để được hỗ trợ hoàn tiền.</span>
                </div>

                <div class="pc-form-group" style="margin-bottom:0;">
                    <label for="pcCancelReasonInput">Lý do hủy lịch <span class="pc-req">*</span></label>
                    <input id="pcCancelReasonInput" class="pc-input" type="text" name="cancelReason" required maxlength="255"
                           placeholder="Nhập lý do hủy lịch của bạn..." />
                    <div class="pc-tag-list">
                        <button type="button" class="pc-tag-btn" data-fill-reason="Bận công việc đột xuất">Bận việc đột xuất</button>
                        <button type="button" class="pc-tag-btn" data-fill-reason="Muốn đổi sang khung giờ / ngày khác">Đổi sang giờ khác</button>
                        <button type="button" class="pc-tag-btn" data-fill-reason="Bé cưng chưa khỏe, hẹn dịp sau">Bé chưa khỏe</button>
                        <button type="button" class="pc-tag-btn" data-fill-reason="Đặt nhầm dịch vụ, cần đặt lại">Đặt nhầm dịch vụ</button>
                    </div>
                </div>
            </div>

            <div class="pc-dialog-foot">
                <button type="button" class="pc-btn pc-btn-ghost pc-btn-sm" data-close-dialog>Giữ lại lịch hẹn</button>
                <button type="submit" class="pc-btn pc-btn-danger pc-btn-sm">Xác nhận hủy lịch</button>
            </div>
        </form>
    </dialog>

    <script src="${pageContext.request.contextPath}/assets/js/customer.js?v=3"></script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
</body>
</html>
