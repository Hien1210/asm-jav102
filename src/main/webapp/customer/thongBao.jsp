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
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=3" />
</head>
<body data-ctx="${pageContext.request.contextPath}" data-user-id="${sessionScope.loggedInUserId}">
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
                        <p class="bk-hero-sub">Lưu trữ đầy đủ thông báo xác nhận đặt lịch, nhắc giờ hẹn, hủy lịch, biên nhận thanh toán và phản hồi dịch vụ dành riêng cho bạn.</p>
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

        <!-- 4 CLICKABLE KPI CARDS -->
        <div class="pc-kpi-grid">
            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL"
               class="pc-kpi-card${typeFilter == 'ALL' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Tất cả thông báo</div>
                    <div class="pc-kpi-val">${totalCount != null ? totalCount : fn:length(notifications)}</div>
                    <div class="pc-kpi-sub">Toàn bộ lịch sử hộp thư</div>
                </div>
                <span class="pc-kpi-ico" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"></path>
                        <path d="M13.73 21a2 2 0 0 1-3.46 0"></path>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CONFIRMATION"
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

            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=OTHER"
               class="pc-kpi-card${typeFilter == 'OTHER' || typeFilter == 'REMINDER' ? ' is-active-filter' : ''}">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Thanh toán &amp; Nhắc lịch</div>
                    <div class="pc-kpi-val primary">${(otherCount != null ? otherCount : 0) + (reminderCount != null ? reminderCount : 0)}</div>
                    <div class="pc-kpi-sub">Biên nhận, đánh giá &amp; nhắc giờ</div>
                </div>
                <span class="pc-kpi-ico tone-blue" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                        <line x1="1" y1="10" x2="23" y2="10"></line>
                    </svg>
                </span>
            </a>

            <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CANCELLATION"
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

        <div data-pc-list-scope>
            <!-- TOOLBAR: CATEGORY CHIPS WITH COUNTS + LIVE SEARCH -->
            <div class="pc-toolbar">
                <div class="pc-toolbar-row">
                    <div class="pc-filter-group" aria-label="Lọc danh mục thông báo">
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL"
                           class="pc-chip ${typeFilter == 'ALL' ? 'active' : ''}">
                            <span>Tất cả</span>
                            <span class="pc-pill-count">${totalCount != null ? totalCount : fn:length(notifications)}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CONFIRMATION"
                           class="pc-chip ${typeFilter == 'CONFIRMATION' ? 'active' : ''}">
                            <span>Xác nhận lịch</span>
                            <span class="pc-pill-count">${confirmCount != null ? confirmCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=REMINDER"
                           class="pc-chip ${typeFilter == 'REMINDER' ? 'active' : ''}">
                            <span>Nhắc lịch</span>
                            <span class="pc-pill-count">${reminderCount != null ? reminderCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=CANCELLATION"
                           class="pc-chip ${typeFilter == 'CANCELLATION' ? 'active' : ''}">
                            <span>Hủy lịch</span>
                            <span class="pc-pill-count">${cancelCount != null ? cancelCount : 0}</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=OTHER"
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
                               placeholder="Tìm theo mã lịch hẹn #ID, nội dung thông báo..." />
                        <button type="button" class="pc-search-clear" data-pc-search-clear hidden aria-label="Xóa từ khóa">&times;</button>
                    </div>
                </div>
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
                            <p class="bk-head-sub">Nhấn vào mã lịch hẹn đính kèm để xem chi tiết từng dịch vụ</p>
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
                                <c:when test="${typeFilter != 'ALL'}">
                                    <h3>Chưa có thông báo trong danh mục này</h3>
                                    <p>Bạn có thể chuyển sang mục "Tất cả" để xem toàn bộ lịch sử thông báo trên tài khoản.</p>
                                    <div class="pc-empty-actions">
                                        <a href="${pageContext.request.contextPath}/customer/thong-bao?type=ALL" class="pc-btn pc-btn-outline pc-btn-sm">Xem tất cả thông báo</a>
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
                            <article class="pc-notif-card" data-pc-item>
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
                                            <span class="pc-badge ${n.type == 'CANCELLATION' ? 'pc-badge-cancelled' : (n.type == 'CONFIRMATION' ? 'pc-badge-completed' : 'pc-badge-confirmed')}">
                                                ${n.typeLabel}
                                            </span>
                                            <span class="pc-badge pc-badge-neutral">${fn:escapeXml(n.channel)}</span>
                                            <c:if test="${not empty n.appointmentId}">
                                                <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${n.appointmentId}#appt-${n.appointmentId}"
                                                   class="bk-link-pill" style="padding:3px 10px;font-size:0.75rem;">
                                                    <span>Xem lịch hẹn #${n.appointmentId}</span>
                                                    <span>&rarr;</span>
                                                </a>
                                            </c:if>
                                        </div>
                                        <span style="font-size:0.78rem;color:var(--pc-muted);font-variant-numeric:tabular-nums;">${n.formattedCreatedAt}</span>
                                    </div>
                                    <p style="margin:0;font-size:0.88rem;color:var(--pc-text);line-height:1.52;">${fn:escapeXml(n.content)}</p>
                                </div>
                            </article>
                        </c:forEach>
                    </c:otherwise>
                </c:choose>
            </section>
        </div>
    </main>

    <script src="${pageContext.request.contextPath}/assets/js/customer.js?v=3"></script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js"></script>
</body>
</html>
