<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Thông báo của tôi | PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=4" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1" />
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-skeleton-variant="customer" data-skeleton-entry>
    <%@ include file="/WEB-INF/includes/customerNav.jspf" %>

    <main class="pc-main">
        <!-- HERO BANNER -->
        <section class="bk-hero" aria-label="Hộp thư thông báo khách hàng">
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
                            <span>HỘP THƯ THÔNG BÁO &amp; CẬP NHẬT TỨC THỜI</span>
                        </span>
                        <h1>Thông báo của tôi</h1>
                        <p class="bk-hero-sub">Quản lý hộp thư thông báo, đánh dấu đã đọc, ghim thông báo quan trọng và tùy chỉnh kênh nhận thông báo.</p>
                    </div>
                    <div class="bk-hero-actions">
                        <a href="${pageContext.request.contextPath}/customer/lich-hen" class="bk-btn-white">
                            <span>Xem lịch hẹn của tôi</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thanh-toan" class="bk-btn-glass">
                            <span>Thanh toán hóa đơn</span>
                        </a>
                    </div>
                </div>
            </div>
        </section>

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

        <!-- 4 CLICKABLE KPI CARDS -->
        <div class="pc-kpi-grid">
            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL&amp;state=ALL"
               class="pc-kpi-card${typeFilter == 'ALL' && stateFilter == 'ALL' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Tất cả thông báo</div>
                    <div class="pc-kpi-val">${totalCount != null ? totalCount : fn:length(notifications)}</div>
                    <div class="pc-kpi-sub">${unreadCount != null ? unreadCount : 0} chưa đọc &bull; ${pinnedCount != null ? pinnedCount : 0} đã ghim</div>
                </div>
                <span class="pc-kpi-ico" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"></path>
                        <path d="M13.73 21a2 2 0 0 1-3.46 0"></path>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL&amp;state=UNREAD"
               class="pc-kpi-card${stateFilter == 'UNREAD' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Chưa đọc</div>
                    <div class="pc-kpi-val warn">${unreadCount != null ? unreadCount : 0}</div>
                    <div class="pc-kpi-sub">Thông báo mới cần xem</div>
                </div>
                <span class="pc-kpi-ico tone-amber" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <circle cx="12" cy="12" r="9"></circle>
                        <circle cx="12" cy="12" r="3" fill="currentColor"></circle>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CONFIRMATION&amp;state=ALL"
               class="pc-kpi-card${typeFilter == 'CONFIRMATION' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Xác nhận đặt lịch</div>
                    <div class="pc-kpi-val success">${confirmCount != null ? confirmCount : 0}</div>
                    <div class="pc-kpi-sub">Đặt lịch &amp; xác nhận dịch vụ</div>
                </div>
                <span class="pc-kpi-ico tone-emerald" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                        <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                        <polyline points="22 4 12 14.01 9 11.01"></polyline>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CANCELLATION&amp;state=ALL"
               class="pc-kpi-card${typeFilter == 'CANCELLATION' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Thông báo hủy lịch</div>
                    <div class="pc-kpi-val danger">${cancelCount != null ? cancelCount : 0}</div>
                    <div class="pc-kpi-sub">Lịch hẹn đã hủy theo yêu cầu</div>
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

        <!-- NOTIFICATION PREFERENCES PANEL -->
        <details class="pc-prefs-card" style="margin-bottom:20px;">
            <summary class="pc-prefs-summary">
                <span>
                    <strong>Cài đặt nhận thông báo</strong>
                    <span class="pc-hint" style="margin:0 0 0 8px;">Tùy chỉnh loại thông báo lưu vào hộp thư</span>
                </span>
                <span class="pc-badge pc-badge-primary">Tùy chỉnh</span>
            </summary>
            <form method="post" action="${pageContext.request.contextPath}/customer/thong-bao" class="pc-prefs-form">
                <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                <input type="hidden" name="action" value="savePrefs" />
                <input type="hidden" name="type" value="${fn:escapeXml(typeFilter)}" />
                <input type="hidden" name="state" value="${fn:escapeXml(stateFilter)}" />
                <div class="pc-prefs-grid">
                    <label class="pc-pref-item">
                        <input type="checkbox" name="notifyBooking" ${notificationPrefs == null || notificationPrefs.notifyBooking ? 'checked' : ''} />
                        <span>Xác nhận &amp; hủy lịch hẹn</span>
                    </label>
                    <label class="pc-pref-item">
                        <input type="checkbox" name="notifyReminder" ${notificationPrefs == null || notificationPrefs.notifyReminder ? 'checked' : ''} />
                        <span>Nhắc giờ hẹn chăm sóc</span>
                    </label>
                    <label class="pc-pref-item">
                        <input type="checkbox" name="notifyPayment" ${notificationPrefs == null || notificationPrefs.notifyPayment ? 'checked' : ''} />
                        <span>Biên nhận &amp; thanh toán</span>
                    </label>
                    <label class="pc-pref-item">
                        <input type="checkbox" name="notifyReview" ${notificationPrefs == null || notificationPrefs.notifyReview ? 'checked' : ''} />
                        <span>Ghi nhận đánh giá dịch vụ</span>
                    </label>
                    <label class="pc-pref-item">
                        <input type="checkbox" name="emailAlerts" ${notificationPrefs != null && notificationPrefs.emailAlerts ? 'checked' : ''} />
                        <span>Nhận cảnh báo qua email</span>
                    </label>
                </div>
                <div style="display:flex;justify-content:flex-end;margin-top:12px;">
                    <button type="submit" class="pc-btn pc-btn-primary pc-btn-sm">Lưu cài đặt</button>
                </div>
            </form>
        </details>

        <div data-pc-list-scope>
            <!-- TOOLBAR: CATEGORY & STATE CHIPS + BULK ACTIONS + LIVE SEARCH -->
            <div class="pc-toolbar">
                <div class="pc-toolbar-row">
                    <div class="pc-filter-group" aria-label="Lọc danh mục thông báo">
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL&amp;state=ALL"
                           class="pc-chip ${typeFilter == 'ALL' && stateFilter == 'ALL' ? 'active' : ''}">
                            <span>Tất cả</span>
                            <span class="pc-pill-count">${totalCount != null ? totalCount : fn:length(notifications)}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=${fn:escapeXml(typeFilter)}&amp;state=UNREAD"
                           class="pc-chip ${stateFilter == 'UNREAD' ? 'active' : ''}">
                            <span>Chưa đọc</span>
                            <span class="pc-pill-count">${unreadCount != null ? unreadCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=${fn:escapeXml(typeFilter)}&amp;state=PINNED"
                           class="pc-chip ${stateFilter == 'PINNED' ? 'active' : ''}">
                            <span>Đã ghim</span>
                            <span class="pc-pill-count">${pinnedCount != null ? pinnedCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CONFIRMATION&amp;state=${fn:escapeXml(stateFilter)}"
                           class="pc-chip ${typeFilter == 'CONFIRMATION' ? 'active' : ''}">
                            <span>Xác nhận lịch</span>
                            <span class="pc-pill-count">${confirmCount != null ? confirmCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=REMINDER&amp;state=${fn:escapeXml(stateFilter)}"
                           class="pc-chip ${typeFilter == 'REMINDER' ? 'active' : ''}">
                            <span>Nhắc lịch</span>
                            <span class="pc-pill-count">${reminderCount != null ? reminderCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CANCELLATION&amp;state=${fn:escapeXml(stateFilter)}"
                           class="pc-chip ${typeFilter == 'CANCELLATION' ? 'active' : ''}">
                            <span>Hủy lịch</span>
                            <span class="pc-pill-count">${cancelCount != null ? cancelCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=OTHER&amp;state=${fn:escapeXml(stateFilter)}"
                           class="pc-chip ${typeFilter == 'OTHER' ? 'active' : ''}">
                            <span>Hệ thống &amp; Thanh toán</span>
                            <span class="pc-pill-count">${otherCount != null ? otherCount : 0}</span>
                        </a>
                    </div>

                    <div class="pc-search-wrap">
                        <span class="pc-search-ico" aria-hidden="true">
                            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                <circle cx="11" cy="11" r="8"></circle>
                                <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                            </svg>
                        </span>
                        <input type="search" class="pc-search-input" data-pc-search
                               aria-label="Tìm nội dung thông báo"
                               placeholder="Tìm theo mã lịch hẹn, nội dung..." />
                        <button type="button" class="pc-search-clear" data-pc-search-clear hidden aria-label="Xóa từ khóa">&times;</button>
                    </div>
                </div>

                <c:if test="${totalCount != null && totalCount > 0}">
                    <div class="pc-btn-group" style="margin-top:12px;padding-top:12px;border-top:1px solid var(--pc-border);">
                        <c:if test="${unreadCount != null && unreadCount > 0}">
                            <form method="post" action="${pageContext.request.contextPath}/customer/thong-bao" style="margin:0;">
                                <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                <input type="hidden" name="action" value="markAllRead" />
                                <input type="hidden" name="type" value="${fn:escapeXml(typeFilter)}" />
                                <input type="hidden" name="state" value="${fn:escapeXml(stateFilter)}" />
                                <button type="submit" class="pc-btn pc-btn-outline pc-btn-sm">Đánh dấu tất cả đã đọc</button>
                            </form>
                        </c:if>
                        <form method="post" action="${pageContext.request.contextPath}/customer/thong-bao" style="margin:0;"
                              onsubmit="return confirm('Xóa tất cả thông báo đã đọc (trừ thông báo đã ghim)?');">
                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                            <input type="hidden" name="action" value="clearRead" />
                            <input type="hidden" name="type" value="${fn:escapeXml(typeFilter)}" />
                            <input type="hidden" name="state" value="${fn:escapeXml(stateFilter)}" />
                            <button type="submit" class="pc-btn pc-btn-ghost pc-btn-sm">Xóa thông báo đã đọc</button>
                        </form>
                    </div>
                </c:if>
            </div>

            <!-- NOTIFICATION FEED -->
            <section class="pc-card">
                <div class="pc-card-head">
                    <div class="bk-head-left">
                        <span class="bk-head-icon" aria-hidden="true">
                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"></path>
                                <path d="M13.73 21a2 2 0 0 1-3.46 0"></path>
                            </svg>
                        </span>
                        <div>
                            <h2>Danh sách thông báo (${fn:length(notifications)})</h2>
                            <p class="bk-head-sub">Thông báo ghim luôn hiển thị ở đầu danh sách</p>
                        </div>
                    </div>
                    <c:if test="${not empty notifications}">
                        <span class="pc-result-counter">Hiển thị <strong data-pc-visible-count>${fn:length(notifications)} / ${fn:length(notifications)}</strong></span>
                    </c:if>
                </div>

                <c:choose>
                    <c:when test="${empty notifications}">
                        <div class="pc-empty-state">
                            <div class="pc-empty-illust" aria-hidden="true">
                                <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                    <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"></path>
                                    <path d="M13.73 21a2 2 0 0 1-3.46 0"></path>
                                </svg>
                            </div>
                            <c:choose>
                                <c:when test="${typeFilter != 'ALL' || stateFilter != 'ALL'}">
                                    <h3>Chưa có thông báo trong bộ lọc này</h3>
                                    <p>Bạn có thể chuyển sang mục "Tất cả" để xem toàn bộ lịch sử thông báo trên tài khoản.</p>
                                    <div class="pc-empty-actions">
                                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL&amp;state=ALL" class="pc-btn pc-btn-outline pc-btn-sm">Xem tất cả thông báo</a>
                                    </div>
                                </c:when>
                                <c:otherwise>
                                    <h3>Hộp thư chưa có thông báo nào</h3>
                                    <p>Ngay khi bạn đặt lịch, thanh toán hóa đơn hoặc gửi đánh giá, thông báo tự động sẽ được lưu trữ tại đây.</p>
                                    <div class="pc-empty-actions">
                                        <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary pc-btn-sm">+ Đặt lịch ngay</a>
                                    </div>
                                </c:otherwise>
                            </c:choose>
                        </div>
                    </c:when>

                    <c:otherwise>
                        <div class="pc-empty-state" data-pc-no-match hidden>
                            <h3>Không tìm thấy thông báo phù hợp</h3>
                            <p>Hãy thử từ khóa khác hoặc xóa từ khóa tìm kiếm.</p>
                        </div>

                        <c:forEach var="n" items="${notifications}">
                            <c:set var="icoClass" value="${n.type == 'CANCELLATION' ? 'is-cancel' : (n.type == 'REMINDER' ? 'is-reminder' : (n.type == 'OTHER' ? 'is-other' : ''))}" />
                            <article class="pc-notif-card${not n.read ? ' is-unread' : ''}${n.pinned ? ' is-pinned' : ''}" data-pc-item>
                                <span class="pc-notif-ico ${icoClass}" aria-hidden="true">
                                    <c:choose>
                                        <c:when test="${n.type == 'CANCELLATION'}">
                                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                                <circle cx="12" cy="12" r="10"></circle>
                                                <line x1="15" y1="9" x2="9" y2="15"></line>
                                                <line x1="9" y1="9" x2="15" y2="15"></line>
                                            </svg>
                                        </c:when>
                                        <c:when test="${n.type == 'REMINDER'}">
                                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                                <circle cx="12" cy="12" r="9"></circle>
                                                <polyline points="12 7 12 12 15 15"></polyline>
                                            </svg>
                                        </c:when>
                                        <c:when test="${n.type == 'OTHER'}">
                                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                                <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                                                <line x1="1" y1="10" x2="23" y2="10"></line>
                                            </svg>
                                        </c:when>
                                        <c:otherwise>
                                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"></path>
                                                <polyline points="22 4 12 14.01 9 11.01"></polyline>
                                            </svg>
                                        </c:otherwise>
                                    </c:choose>
                                </span>

                                <div class="pc-notif-body">
                                    <div class="pc-notif-top">
                                        <div class="pc-appt-title-row">
                                            <c:if test="${not n.read}">
                                                <span class="pc-unread-dot" title="Chưa đọc" aria-label="Chưa đọc"></span>
                                            </c:if>
                                            <span class="pc-badge ${n.type == 'CANCELLATION' ? 'pc-badge-cancelled' : (n.type == 'CONFIRMATION' ? 'pc-badge-completed' : 'pc-badge-confirmed')}">
                                                ${n.typeLabel}
                                            </span>
                                            <c:if test="${n.pinned}">
                                                <span class="pc-badge pc-badge-pending">Đã ghim</span>
                                            </c:if>
                                            <span class="pc-badge pc-badge-neutral">${fn:escapeXml(n.channel)}</span>
                                            <c:if test="${not empty n.appointmentId}">
                                                <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${PublicIds.code('appointment',n.appointmentId)}#appt-${PublicIds.code('appointment',n.appointmentId)}"
                                                   class="bk-link-pill" style="padding:3px 10px;font-size:0.75rem;">
                                                    <span>Xem lịch hẹn #${PublicIds.code('appointment',n.appointmentId)}</span>
                                                    <span>&rarr;</span>
                                                </a>
                                            </c:if>
                                        </div>
                                        <span style="font-size:0.78rem;color:var(--pc-muted);font-variant-numeric:tabular-nums;">${n.formattedCreatedAt}</span>
                                    </div>
                                    <p style="margin:0;font-size:0.88rem;color:var(--pc-text);line-height:1.52;">${fn:escapeXml(PublicIds.notification(n.content))}</p>

                                    <div class="pc-notif-actions">
                                        <form method="post" action="${pageContext.request.contextPath}/customer/thong-bao" style="margin:0;">
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                            <input type="hidden" name="notificationId" value="${PublicIds.code('notification',n.notificationId)}" />
                                            <input type="hidden" name="action" value="${n.read ? 'markUnread' : 'markRead'}" />
                                            <input type="hidden" name="type" value="${fn:escapeXml(typeFilter)}" />
                                            <input type="hidden" name="state" value="${fn:escapeXml(stateFilter)}" />
                                            <button type="submit" class="pc-mini-action">${n.read ? 'Đánh dấu chưa đọc' : 'Đánh dấu đã đọc'}</button>
                                        </form>
                                        <form method="post" action="${pageContext.request.contextPath}/customer/thong-bao" style="margin:0;">
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                            <input type="hidden" name="notificationId" value="${PublicIds.code('notification',n.notificationId)}" />
                                            <input type="hidden" name="action" value="togglePin" />
                                            <input type="hidden" name="type" value="${fn:escapeXml(typeFilter)}" />
                                            <input type="hidden" name="state" value="${fn:escapeXml(stateFilter)}" />
                                            <button type="submit" class="pc-mini-action">${n.pinned ? 'Bỏ ghim' : 'Ghim'}</button>
                                        </form>
                                        <form method="post" action="${pageContext.request.contextPath}/customer/thong-bao" style="margin:0;">
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                            <input type="hidden" name="notificationId" value="${PublicIds.code('notification',n.notificationId)}" />
                                            <input type="hidden" name="action" value="dismiss" />
                                            <input type="hidden" name="type" value="${fn:escapeXml(typeFilter)}" />
                                            <input type="hidden" name="state" value="${fn:escapeXml(stateFilter)}" />
                                            <button type="submit" class="pc-mini-action is-danger">Xóa</button>
                                        </form>
                                    </div>
                                </div>
                            </article>
                        </c:forEach>
                    </c:otherwise>
                </c:choose>
            </section>
        </div>
    </main>

    <script src="${pageContext.request.contextPath}/assets/js/customer.js?v=4"></script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
</body>
</html>
