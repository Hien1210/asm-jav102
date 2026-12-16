<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Đánh giá dịch vụ | PetCare</title>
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
        <section class="bk-hero" aria-label="Đánh giá chất lượng dịch vụ">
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
                            <span>CẢM NHẬN KHÁCH HÀNG &amp; CHẤT LƯỢNG DỊCH VỤ</span>
                        </span>
                        <h1>Đánh giá dịch vụ</h1>
                        <p class="bk-hero-sub">Chia sẻ trải nghiệm thực tế sau mỗi lịch hẹn hoàn thành để đội ngũ PetCare không ngừng nâng cao chất lượng chăm sóc cho các bé.</p>
                    </div>
                    <div class="bk-hero-actions">
                        <a href="${pageContext.request.contextPath}/customer/lich-hen" class="bk-btn-white">
                            <span>Xem lịch hẹn của tôi</span>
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
                    <div class="pc-kpi-label">Chờ đánh giá</div>
                    <div class="pc-kpi-val warn">${pendingReviewCount != null ? pendingReviewCount : fn:length(reviewableAppointments)}</div>
                    <div class="pc-kpi-sub">Lịch đã hoàn thành chưa nhận xét</div>
                </div>
                <span class="pc-kpi-ico tone-amber" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M12 20h9"></path>
                        <path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5z"></path>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Đánh giá đã gửi</div>
                    <div class="pc-kpi-val primary">${reviewCount != null ? reviewCount : fn:length(myReviews)}</div>
                    <div class="pc-kpi-sub">Hiển thị minh bạch trên hệ thống</div>
                </div>
                <span class="pc-kpi-ico" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"></path>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Điểm hài lòng TB</div>
                    <div class="pc-kpi-val success">${not empty averageRatingFormatted ? averageRatingFormatted : '—'}</div>
                    <div class="pc-kpi-sub">Trung bình các lượt đánh giá của bạn</div>
                </div>
                <span class="pc-kpi-ico tone-emerald" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"></polygon>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Trải nghiệm 5 sao</div>
                    <div class="pc-kpi-val">${fiveStarCount != null ? fiveStarCount : 0}</div>
                    <div class="pc-kpi-sub">Lượt đánh giá hài lòng tuyệt đối</div>
                </div>
                <span class="pc-kpi-ico tone-blue" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M14 9V5a3 3 0 0 0-3-3l-4 9v11h11.28a2 2 0 0 0 2-1.7l1.38-9a2 2 0 0 0-2-2.3zM7 22H4a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2h3"></path>
                    </svg>
                </span>
            </div>
        </div>

        <div class="pc-layout-split">
            <!-- LEFT: SUBMIT NEW REVIEW -->
            <section class="pc-card">
                <div class="pc-card-head">
                    <div class="bk-head-left">
                        <span class="bk-head-icon" aria-hidden="true">
                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"></polygon>
                            </svg>
                        </span>
                        <div>
                            <h2>Gửi đánh giá mới</h2>
                            <p class="bk-head-sub">Áp dụng cho lịch hẹn đã ở trạng thái Hoàn thành</p>
                        </div>
                    </div>
                </div>

                <c:choose>
                    <c:when test="${empty reviewableAppointments}">
                        <div class="pc-empty-state" style="padding:28px 14px;">
                            <div class="pc-empty-illust" aria-hidden="true">
                                <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                    <polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2"></polygon>
                                </svg>
                            </div>
                            <h3>Chưa có lịch hẹn chờ đánh giá</h3>
                            <p>Chỉ những lịch hẹn đã chuyển sang trạng thái <strong>Hoàn thành</strong> và chưa gửi nhận xét mới xuất hiện tại đây.</p>
                            <div class="pc-empty-actions">
                                <a href="${pageContext.request.contextPath}/customer/lich-hen" class="pc-btn pc-btn-outline pc-btn-sm">Xem lịch hẹn của tôi</a>
                                <a href="${pageContext.request.contextPath}/customer/dat-lich" class="pc-btn pc-btn-primary pc-btn-sm">+ Đặt lịch mới</a>
                            </div>
                        </div>
                    </c:when>

                    <c:otherwise>
                        <form method="post" action="${pageContext.request.contextPath}/customer/danh-gia">
                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                            <input type="hidden" name="action" value="submit" />
                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />

                            <div class="pc-form-group">
                                <label for="reviewAppt">Chọn lịch hẹn đã hoàn thành <span class="pc-req">*</span></label>
                                <select id="reviewAppt" class="pc-select" name="appointmentId" required>
                                    <c:forEach var="appt" items="${reviewableAppointments}">
                                        <option value="${PublicIds.code('appointment',appt.appointmentId)}"
                                                ${selectedAppointmentId == appt.appointmentId.toString() ? 'selected' : ''}>
                                            #${PublicIds.code('appointment',appt.appointmentId)} — Bé ${fn:escapeXml(appt.petName)} (${appt.typeLabel} &bull; ${appt.formattedTotalAmount})
                                        </option>
                                    </c:forEach>
                                </select>
                            </div>

                            <div class="pc-form-group">
                                <label>Mức độ hài lòng của bạn <span class="pc-req">*</span></label>
                                <div class="pc-star-box">
                                    <div class="pc-star-radio" role="radiogroup" aria-label="Chọn số sao từ 1 đến 5">
                                        <input type="radio" id="star5" name="rating" value="5" checked />
                                        <label for="star5" title="5 sao - Tuyệt vời">&#9733;</label>
                                        <input type="radio" id="star4" name="rating" value="4" />
                                        <label for="star4" title="4 sao - Hài lòng">&#9733;</label>
                                        <input type="radio" id="star3" name="rating" value="3" />
                                        <label for="star3" title="3 sao - Bình thường">&#9733;</label>
                                        <input type="radio" id="star2" name="rating" value="2" />
                                        <label for="star2" title="2 sao - Chưa hài lòng">&#9733;</label>
                                        <input type="radio" id="star1" name="rating" value="1" />
                                        <label for="star1" title="1 sao - Rất tệ">&#9733;</label>
                                    </div>
                                    <span class="pc-star-sentiment" id="pcStarSentiment">5/5 — Tuyệt vời xuất sắc!</span>
                                </div>
                            </div>

                            <div class="pc-form-group">
                                <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:7px;">
                                    <label for="reviewComment" style="margin-bottom:0;">Nhận xét chi tiết</label>
                                    <span id="pcReviewCharCount" style="font-size:0.74rem;color:var(--pc-muted);font-weight:600;">0 / 1000</span>
                                </div>
                                <textarea id="reviewComment" class="pc-textarea" name="comment" maxlength="1000"
                                          placeholder="Chuyên viên chăm sóc bé có nhẹ nhàng không? Lông bé sau khi tắm sấy hoặc phòng lưu trú thế nào?"></textarea>

                                <div class="pc-tag-list" aria-label="Gợi ý nhận xét nhanh">
                                    <button type="button" class="pc-tag-btn" data-append-comment="Chuyên viên nhẹ nhàng và rất tận tâm với bé">+ Chuyên viên tận tâm</button>
                                    <button type="button" class="pc-tag-btn" data-append-comment="Lông bé sau khi tắm sấy rất thơm và mềm mượt">+ Lông thơm mềm mượt</button>
                                    <button type="button" class="pc-tag-btn" data-append-comment="Không gian Spa sạch sẽ, tiếp đón đúng giờ">+ Sạch sẽ, đúng giờ</button>
                                    <button type="button" class="pc-tag-btn" data-append-comment="Phòng lưu trú thoáng mát, cập nhật tình hình bé chu đáo">+ Lưu trú chu đáo</button>
                                </div>
                            </div>

                            <div class="bk-form-footer">
                                <span class="bk-form-note">Đánh giá mới nhất sẽ được vinh danh trên trang chủ PetCare.</span>
                                <button type="submit" class="pc-btn pc-btn-primary" style="width:100%;">
                                    Gửi đánh giá ngay
                                </button>
                            </div>
                        </form>
                    </c:otherwise>
                </c:choose>
            </section>

            <!-- RIGHT: SUBMITTED REVIEWS HISTORY -->
            <section class="pc-card" data-pc-list-scope>
                <div class="pc-card-head">
                    <div class="bk-head-left">
                        <span class="bk-head-icon" aria-hidden="true">
                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"></path>
                            </svg>
                        </span>
                        <div>
                            <h2>Đánh giá đã gửi (${fn:length(myReviews)})</h2>
                            <p class="bk-head-sub">Lịch sử phản hồi của bạn qua các lần sử dụng dịch vụ</p>
                        </div>
                    </div>
                    <c:if test="${not empty myReviews}">
                        <span class="pc-result-counter">Hiển thị <strong data-pc-visible-count>${fn:length(myReviews)} / ${fn:length(myReviews)}</strong></span>
                    </c:if>
                </div>

                <c:if test="${not empty myReviews}">
                    <div class="pc-toolbar-row" style="margin-bottom:16px;">
                        <div class="pc-filter-group">
                            <button type="button" class="pc-chip active" data-pc-client-filter="ALL">Tất cả</button>
                            <button type="button" class="pc-chip" data-pc-client-filter="STAR_5">5 &#9733;</button>
                            <button type="button" class="pc-chip" data-pc-client-filter="STAR_4">4 &#9733;</button>
                            <button type="button" class="pc-chip" data-pc-client-filter="STAR_LOW">1–3 &#9733;</button>
                        </div>
                        <div class="pc-search-wrap" style="max-width:260px;">
                            <span class="pc-search-ico" aria-hidden="true">
                                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                    <circle cx="11" cy="11" r="8"></circle>
                                    <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                                </svg>
                            </span>
                            <input type="search" class="pc-search-input" data-pc-search
                                   aria-label="Tìm trong đánh giá đã gửi"
                                   placeholder="Tìm tên bé, nhận xét..." />
                            <button type="button" class="pc-search-clear" data-pc-search-clear hidden aria-label="Xóa">&times;</button>
                        </div>
                    </div>
                </c:if>

                <c:choose>
                    <c:when test="${empty myReviews}">
                        <div class="pc-empty-state">
                            <div class="pc-empty-illust" aria-hidden="true">
                                <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                    <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"></path>
                                </svg>
                            </div>
                            <h3>Bạn chưa gửi đánh giá nào</h3>
                            <p>Các nhận xét và số sao đánh giá sau khi hoàn thành lịch hẹn sẽ được lưu trữ đầy đủ tại đây.</p>
                        </div>
                    </c:when>

                    <c:otherwise>
                        <div class="pc-empty-state" data-pc-no-match hidden>
                            <h3>Không tìm thấy đánh giá khớp điều kiện</h3>
                            <p>Thử xóa từ khóa hoặc chuyển về bộ lọc "Tất cả".</p>
                        </div>

                        <c:forEach var="rev" items="${myReviews}">
                            <c:set var="starGroup" value="${rev.rating == 5 ? 'STAR_5' : (rev.rating == 4 ? 'STAR_4' : 'STAR_LOW')}" />
                            <article class="pc-pet-card" data-pc-item data-pc-category="${starGroup}">
                                <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:8px;">
                                    <div class="pc-appt-title-row">
                                        <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${PublicIds.code('appointment',rev.appointmentId)}#appt-${PublicIds.code('appointment',rev.appointmentId)}" style="font-weight:800;">
                                            Lịch hẹn #${PublicIds.code('appointment',rev.appointmentId)}
                                        </a>
                                        <span>&bull; Bé <strong>${fn:escapeXml(rev.petName)}</strong> (${fn:escapeXml(rev.petSpecies)})</span>
                                        <span class="pc-badge pc-badge-primary">${fn:escapeXml(rev.summaryLabel)}</span>
                                    </div>
                                    <span style="font-size:0.78rem;color:var(--pc-muted);">${rev.formattedCreatedAt}</span>
                                </div>

                                <div style="margin:10px 0 8px;display:flex;align-items:center;gap:8px;">
                                    <span class="pc-stars">
                                        <c:forEach begin="1" end="${rev.rating}">&#9733;</c:forEach>
                                    </span>
                                    <span class="pc-badge pc-badge-completed">${rev.rating}/5 sao</span>
                                </div>

                                <c:choose>
                                    <c:when test="${not empty rev.comment}">
                                        <p style="margin:0;font-size:0.88rem;color:var(--pc-text);line-height:1.55;">${fn:escapeXml(rev.comment)}</p>
                                    </c:when>
                                    <c:otherwise>
                                        <p style="margin:0;font-size:0.82rem;color:var(--pc-muted);font-style:italic;">Không có nhận xét văn bản kèm theo.</p>
                                    </c:otherwise>
                                </c:choose>

                                <div class="pc-review-actions">
                                    <button type="button"
                                            class="pc-btn pc-btn-outline pc-btn-sm"
                                            hidden
                                            data-open-edit-review
                                            data-review-id="${PublicIds.code('review',rev.reviewId)}"
                                            data-appt-id="${PublicIds.code('appointment',rev.appointmentId)}"
                                            data-pet-name="${fn:escapeXml(rev.petName)}"
                                            data-rating="${rev.rating}"
                                            data-comment="${fn:escapeXml(rev.comment)}">
                                        Chỉnh sửa
                                    </button>
                                    <details>
                                        <summary class="pc-btn pc-btn-outline pc-btn-sm" style="list-style:none;">Chỉnh sửa</summary>
                                        <form method="post" action="${pageContext.request.contextPath}/customer/danh-gia"
                                              style="margin-top:10px;padding:12px;background:#f8fafc;border:1px solid #e2e8f0;border-radius:12px;">
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                            <input type="hidden" name="action" value="update" />
                                            <input type="hidden" name="reviewId" value="${PublicIds.code('review',rev.reviewId)}" />
                                            <div class="pc-form-group" style="margin-bottom:10px;">
                                                <label for="editRatingFallback_${PublicIds.code('review',rev.reviewId)}">Số sao (1–5)</label>
                                                <select id="editRatingFallback_${PublicIds.code('review',rev.reviewId)}" name="rating" class="pc-select">
                                                    <option value="5" ${rev.rating == 5 ? 'selected' : ''}>5 sao — Tuyệt vời</option>
                                                    <option value="4" ${rev.rating == 4 ? 'selected' : ''}>4 sao — Hài lòng</option>
                                                    <option value="3" ${rev.rating == 3 ? 'selected' : ''}>3 sao — Bình thường</option>
                                                    <option value="2" ${rev.rating == 2 ? 'selected' : ''}>2 sao — Chưa hài lòng</option>
                                                    <option value="1" ${rev.rating == 1 ? 'selected' : ''}>1 sao — Rất tệ</option>
                                                </select>
                                            </div>
                                            <div class="pc-form-group" style="margin-bottom:10px;">
                                                <label for="editCommentFallback_${PublicIds.code('review',rev.reviewId)}">Nhận xét</label>
                                                <textarea id="editCommentFallback_${PublicIds.code('review',rev.reviewId)}" name="comment" class="pc-textarea" maxlength="1000">${fn:escapeXml(rev.comment)}</textarea>
                                            </div>
                                            <button type="submit" class="pc-btn pc-btn-primary pc-btn-sm">Lưu thay đổi</button>
                                        </form>
                                    </details>

                                    <form method="post" action="${pageContext.request.contextPath}/customer/danh-gia"
                                          style="margin:0;"
                                          onsubmit="return confirm('Bạn có chắc muốn xóa đánh giá này không?');">
                                        <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                        <input type="hidden" name="action" value="delete" />
                                        <input type="hidden" name="reviewId" value="${PublicIds.code('review',rev.reviewId)}" />
                                        <button type="submit" class="pc-btn pc-btn-danger-outline pc-btn-sm">Xóa</button>
                                    </form>
                                </div>
                            </article>
                        </c:forEach>
                    </c:otherwise>
                </c:choose>
            </section>
        </div>
    </main>

    <!-- NATIVE MODAL FOR EDITING REVIEW -->
    <dialog id="pcEditReviewDialog" class="pc-dialog" aria-labelledby="pcEditReviewTitle">
        <form method="post" action="${pageContext.request.contextPath}/customer/danh-gia">
            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
            <input type="hidden" name="action" value="update" />
            <input type="hidden" id="pcEditReviewId" name="reviewId" value="" />

            <div class="pc-dialog-head">
                <h3 id="pcEditReviewTitle">Chỉnh sửa đánh giá <span id="pcEditReviewLabel" style="color:var(--pc-primary);"></span></h3>
                <button type="button" class="pc-dialog-close" data-close-dialog aria-label="Đóng">&times;</button>
            </div>

            <div class="pc-dialog-body">
                <div class="pc-form-group">
                    <label>Mức độ hài lòng <span class="pc-req">*</span></label>
                    <div class="pc-star-box">
                        <div class="pc-star-radio" role="radiogroup" aria-label="Chọn số sao từ 1 đến 5">
                            <input type="radio" id="editStar5" name="rating" value="5" />
                            <label for="editStar5" title="5 sao">&#9733;</label>
                            <input type="radio" id="editStar4" name="rating" value="4" />
                            <label for="editStar4" title="4 sao">&#9733;</label>
                            <input type="radio" id="editStar3" name="rating" value="3" />
                            <label for="editStar3" title="3 sao">&#9733;</label>
                            <input type="radio" id="editStar2" name="rating" value="2" />
                            <label for="editStar2" title="2 sao">&#9733;</label>
                            <input type="radio" id="editStar1" name="rating" value="1" />
                            <label for="editStar1" title="1 sao">&#9733;</label>
                        </div>
                        <span class="pc-star-sentiment" id="pcEditStarSentiment"></span>
                    </div>
                </div>

                <div class="pc-form-group" style="margin-bottom:0;">
                    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:7px;">
                        <label for="pcEditReviewComment" style="margin-bottom:0;">Nhận xét chi tiết</label>
                        <span id="pcEditReviewCharCount" style="font-size:0.74rem;color:var(--pc-muted);font-weight:600;">0 / 1000</span>
                    </div>
                    <textarea id="pcEditReviewComment" name="comment" class="pc-textarea" maxlength="1000"
                              placeholder="Cập nhật nhận xét của bạn..."></textarea>
                </div>
            </div>

            <div class="pc-dialog-foot">
                <button type="button" class="pc-btn pc-btn-ghost pc-btn-sm" data-close-dialog>Hủy</button>
                <button type="submit" class="pc-btn pc-btn-primary pc-btn-sm">Lưu đánh giá</button>
            </div>
        </form>
    </dialog>

    <script src="${pageContext.request.contextPath}/assets/js/customer.js?v=4"></script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
</body>
</html>
