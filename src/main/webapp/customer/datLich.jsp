<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Đặt lịch chăm sóc &amp; lưu trú | PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=7" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1" />
    <style>
        .bk-schedule-hint {
            margin: 4px 0 14px;
            padding: 10px 13px;
            border-radius: 12px;
            font-size: 0.82rem;
            line-height: 1.45;
            display: flex;
            align-items: center;
            justify-content: space-between;
            flex-wrap: wrap;
            gap: 8px;
            border: 1px solid var(--pc-border);
            background: var(--pc-surface-alt);
            color: var(--pc-text-2);
        }
        .bk-schedule-hint.is-ok {
            background: #ecfdf5;
            border-color: #a7f3d0;
            color: #065f46;
        }
        .bk-schedule-hint.is-warn {
            background: #fffbeb;
            border-color: #fde68a;
            color: #92400e;
        }
        .bk-schedule-hint.is-error {
            background: #fef2f2;
            border-color: #fecaca;
            color: #991b1b;
        }
        .bk-hint-apply-btn {
            border: 1px solid currentColor;
            background: #ffffff;
            color: inherit;
            border-radius: 999px;
            padding: 4px 11px;
            font-size: 0.76rem;
            font-weight: 700;
            cursor: pointer;
            white-space: nowrap;
        }
        .bk-hint-apply-btn:hover {
            opacity: 0.88;
        }
        .bk-shift-item[data-shift-date] {
            cursor: pointer;
            transition: border-color 0.15s ease, background-color 0.15s ease, transform 0.15s ease;
        }
        .bk-shift-item[data-shift-date]:hover,
        .bk-shift-item[data-shift-date]:focus-visible {
            border-color: var(--pc-primary);
            background: #f0fdf8;
            outline: none;
        }
        .bk-shift-use {
            font-size: 0.72rem;
            font-weight: 700;
            color: var(--pc-primary);
            background: var(--pc-primary-soft);
            padding: 3px 9px;
            border-radius: 999px;
            flex-shrink: 0;
        }
    </style>
<link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/service-slots.css?v=3">
</head>
<body data-ctx="${pageContext.request.contextPath}" data-authenticated="${not empty sessionScope.currentUser}" data-today="${todayIso}" data-tomorrow="${tomorrowIso}" data-skeleton-variant="customer" data-skeleton-entry>
    <%@ include file="/WEB-INF/includes/customerNav.jspf" %>

    <c:set var="petCount" value="${fn:length(pets)}" />
    <c:set var="hasPets" value="${not empty pets}" />
    <c:set var="hasBookingError" value="${not empty errorMessage}" />
    <c:set var="effectivePetId" value="${hasBookingError && not empty param.petId ? param.petId : preselectedPetId}" />
    <c:set var="effectiveComboId" value="${hasBookingError && not empty param.comboId ? param.comboId : preselectedComboId}" />
    <c:set var="effectiveRoomId" value="${hasBookingError && not empty param.roomId ? param.roomId : preselectedRoomId}" />

    <main class="pc-main">
        <!-- BOOKING HERO BANNER + 2-STEP PROGRESS -->
        <section class="bk-hero" aria-label="Đặt lịch chăm sóc và lưu trú">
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
                            <span>TRUNG TÂM ĐẶT LỊCH SPA &amp; KHÁCH SẠN THÚ CƯNG</span>
                        </span>
                        <h1>Đặt lịch chăm sóc &amp; lưu trú</h1>
                        <p class="bk-hero-sub">Hỗ trợ đặt dịch vụ lẻ, gộp nhiều dịch vụ cùng lúc, gói Combo tiết kiệm và phòng lưu trú khách sạn thú cưng.</p>
                    </div>
                    <div class="bk-hero-actions">
                        <a href="${pageContext.request.contextPath}/customer/thu-cung" class="bk-btn-white">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                <circle cx="11" cy="4" r="2"></circle>
                                <circle cx="18" cy="8" r="2"></circle>
                                <circle cx="20" cy="16" r="2"></circle>
                                <path d="M9 10a5 5 0 0 1 5 5v3.5a3.5 3.5 0 0 1-6.84 1.045Q6.52 17.48 4.46 16.84A3.5 3.5 0 0 1 5.5 10Z"></path>
                            </svg>
                            <span>Quản lý thú cưng</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen" class="bk-btn-glass">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" aria-hidden="true">
                                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"></path>
                                <polyline points="14 2 14 8 20 8"></polyline>
                                <line x1="16" y1="13" x2="8" y2="13"></line>
                                <line x1="16" y1="17" x2="8" y2="17"></line>
                            </svg>
                            <span>Lịch hẹn của tôi</span>
                        </a>
                    </div>
                </div>
            </div>

            <div class="bk-stepper" aria-label="Tiến trình đặt lịch">
                <div class="bk-step ${hasPets ? 'is-done' : 'is-active'}">
                    <span class="bk-step-num" aria-hidden="true">
                        <c:choose>
                            <c:when test="${hasPets}">&#10003;</c:when>
                            <c:otherwise>1</c:otherwise>
                        </c:choose>
                    </span>
                    <div class="bk-step-text">
                        <strong>Bước 1: Hồ sơ thú cưng (${petCount} bé)</strong>
                        <span>
                            <c:choose>
                                <c:when test="${hasPets}">Đã sẵn sàng — chọn bé hoặc thêm bé mới</c:when>
                                <c:otherwise>Thêm bé cưng đầu tiên để bắt đầu đặt lịch</c:otherwise>
                            </c:choose>
                        </span>
                    </div>
                </div>
                <div class="bk-step ${hasPets ? 'is-active' : ''}">
                    <span class="bk-step-num" aria-hidden="true">2</span>
                    <div class="bk-step-text">
                        <strong>Bước 2: Chọn dịch vụ &amp; khung giờ</strong>
                        <span>Dịch vụ lẻ, nhiều dịch vụ, gói Combo hoặc lưu trú</span>
                    </div>
                </div>
            </div>
        </section>

        <!-- ALERTS -->
        <c:if test="${not empty errorMessage}">
            <div class="pc-alert pc-alert-error" role="alert" data-booking-error="${param.action == 'bookBoarding' ? 'boarding' : 'other'}">
                <span>${fn:escapeXml(errorMessage)}</span>
            </div>
        </c:if>
        <c:if test="${not empty successMessage}">
            <div class="pc-alert pc-alert-success" role="status">
                <span>${fn:escapeXml(successMessage)}</span>
                <c:if test="${not empty createdAppointmentId}">
                    <span class="pc-btn-group">
                        <a href="${pageContext.request.contextPath}/customer/lich-hen?highlight=${PublicIds.code('appointment',createdAppointmentId)}#appt-${PublicIds.code('appointment',createdAppointmentId)}" class="pc-btn pc-btn-ghost pc-btn-sm">Xem lịch hẹn</a>
                        <a href="${pageContext.request.contextPath}/customer/thanh-toan?appointmentId=${PublicIds.code('appointment',createdAppointmentId)}" class="pc-btn pc-btn-primary pc-btn-sm">Thanh toán ngay</a>
                    </span>
                </c:if>
            </div>
        </c:if>

        <div class="pc-layout-sidebar">
            <!-- LEFT MAIN COLUMN -->
            <div>
                <!-- Bước 1: Thú cưng của bạn -->
                <section class="pc-card">
                    <div class="pc-card-head">
                        <div class="bk-head-left">
                            <span class="bk-head-icon" aria-hidden="true">
                                <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <circle cx="11" cy="4" r="2"></circle>
                                    <circle cx="18" cy="8" r="2"></circle>
                                    <circle cx="20" cy="16" r="2"></circle>
                                    <path d="M9 10a5 5 0 0 1 5 5v3.5a3.5 3.5 0 0 1-6.84 1.045Q6.52 17.48 4.46 16.84A3.5 3.5 0 0 1 5.5 10Z"></path>
                                </svg>
                            </span>
                            <div>
                                <h2>1. Thú cưng của bạn (${petCount})</h2>
                                <p class="bk-head-sub">
                                    <c:choose>
                                        <c:when test="${hasPets}">Chọn nhanh bé cưng bên dưới hoặc thêm hồ sơ mới</c:when>
                                        <c:otherwise>Thêm nhanh thông tin bé cưng chỉ trong 10 giây</c:otherwise>
                                    </c:choose>
                                </p>
                            </div>
                        </div>
                        <a href="${pageContext.request.contextPath}/customer/thu-cung" class="bk-link-pill">
                            <span>Quản lý chi tiết</span>
                            <span>&rarr;</span>
                        </a>
                    </div>

                    <c:choose>
                        <c:when test="${empty pets}">
                            <div class="bk-empty-callout">
                                <span class="bk-empty-callout-ico" aria-hidden="true">
                                    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                        <circle cx="12" cy="12" r="10"></circle>
                                        <line x1="12" y1="16" x2="12" y2="12"></line>
                                        <line x1="12" y1="8" x2="12.01" y2="8"></line>
                                    </svg>
                                </span>
                                <div>
                                    <strong>Chưa có hồ sơ bé cưng nào</strong>
                                    <p>Hãy điền tên và loài của bé ở biểu mẫu bên dưới — ngay sau khi thêm, toàn bộ dịch vụ Spa, Combo và phòng lưu trú sẽ mở sẵn để bạn đặt lịch.</p>
                                </div>
                            </div>
                        </c:when>
                        <c:otherwise>
                            <div class="bk-pet-chips" role="group" aria-label="Chọn nhanh thú cưng">
                                <c:forEach var="pet" items="${pets}" varStatus="pst">
                                    <c:set var="isSelectedPet" value="${(not empty effectivePetId && effectivePetId == pet.petId.toString()) || (empty effectivePetId && pst.first)}" />
                                    <button type="button"
                                            class="bk-pet-chip${isSelectedPet ? ' is-selected' : ''}"
                                            data-quick-pet="${PublicIds.code('pet',pet.petId)}">
                                        <span class="bk-pet-chip-av" aria-hidden="true">
                                            ${fn:toUpperCase(fn:substring(fn:trim(pet.name), 0, 1))}
                                        </span>
                                        <span class="bk-pet-chip-info">
                                            <strong>${fn:escapeXml(pet.name)}</strong>
                                            <span class="bk-pet-chip-meta">${fn:escapeXml(pet.species)}<c:if test="${not empty pet.weightKg}"> &bull; ${pet.weightKg} kg</c:if></span>
                                        </span>
                                    </button>
                                </c:forEach>
                            </div>
                        </c:otherwise>
                    </c:choose>

                    <details class="bk-quick-add" ${empty pets || (hasBookingError && param.action == 'addPet') ? 'open' : ''}>
                        <summary>
                            <span class="bk-summary-left">
                                <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" aria-hidden="true">
                                    <line x1="12" y1="5" x2="12" y2="19"></line>
                                    <line x1="5" y1="12" x2="19" y2="12"></line>
                                </svg>
                                <span>Thêm thú cưng nhanh</span>
                            </span>
                            <svg class="bk-summary-chev" width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                <polyline points="6 9 12 15 18 9"></polyline>
                            </svg>
                        </summary>
                        <div class="bk-quick-add-body">
                            <form method="post" action="${pageContext.request.contextPath}/customer/dat-lich">
                                <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                <input type="hidden" name="action" value="addPet" />
                                <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                <div class="pc-form-row">
                                    <div class="pc-form-group">
                                        <label for="quickPetName">Tên thú cưng <span class="pc-req">*</span></label>
                                        <input id="quickPetName" class="pc-input" type="text" name="petName" required maxlength="100" value="${hasBookingError && param.action == 'addPet' ? fn:escapeXml(param.petName) : ''}" placeholder="Ví dụ: Bé Miu, Mochi..." />
                                    </div>
                                    <div class="pc-form-group">
                                        <label for="quickPetSpecies">
                                            Loài <span class="pc-req">*</span>
                                            <span class="bk-species-pills">
                                                <button type="button" class="bk-species-pill" data-fill-species="Chó">Chó</button>
                                                <button type="button" class="bk-species-pill" data-fill-species="Mèo">Mèo</button>
                                            </span>
                                        </label>
                                        <input id="quickPetSpecies" class="pc-input" type="text" name="petSpecies" required maxlength="50" value="${hasBookingError && param.action == 'addPet' ? fn:escapeXml(param.petSpecies) : ''}" placeholder="Chó / Mèo..." />
                                    </div>
                                </div>
                                <div class="pc-form-row">
                                    <div class="pc-form-group">
                                        <label for="quickPetBreed">Giống (không bắt buộc)</label>
                                        <input id="quickPetBreed" class="pc-input" type="text" name="petBreed" maxlength="100" value="${hasBookingError && param.action == 'addPet' ? fn:escapeXml(param.petBreed) : ''}" placeholder="Poodle, Corgi, Anh Lông Ngắn..." />
                                    </div>
                                    <div class="pc-form-group">
                                        <label for="quickPetWeight">Cân nặng kg (không bắt buộc)</label>
                                        <input id="quickPetWeight" class="pc-input" type="number" name="petWeight" step="0.01" min="0.01" max="999.99" value="${hasBookingError && param.action == 'addPet' ? fn:escapeXml(param.petWeight) : ''}" placeholder="Ví dụ: 4.5" />
                                    </div>
                                </div>
                                <div class="bk-form-footer">
                                    <span class="bk-form-note">Bạn có thể bổ sung ngày sinh và ghi chú sức khỏe sau tại mục Thú cưng của tôi.</span>
                                    <button type="submit" class="pc-btn pc-btn-primary">
                                        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" aria-hidden="true">
                                            <line x1="12" y1="5" x2="12" y2="19"></line>
                                            <line x1="5" y1="12" x2="19" y2="12"></line>
                                        </svg>
                                        <span>Thêm thú cưng</span>
                                    </button>
                                </div>
                            </form>
                        </div>
                    </details>
                </section>

                <!-- Bước 2: Đặt lịch theo 4 chế độ (hoặc xem trước khi chưa có thú cưng) -->
                <c:choose>
                    <c:when test="${empty pets}">
                        <section class="bk-preview-card" aria-label="Các hình thức đặt lịch hỗ trợ">
                            <div class="bk-head-left">
                                <span class="bk-head-icon" aria-hidden="true">
                                    <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                        <rect x="3" y="4" width="18" height="18" rx="2"></rect>
                                        <line x1="16" y1="2" x2="16" y2="6"></line>
                                        <line x1="8" y1="2" x2="8" y2="6"></line>
                                        <line x1="3" y1="10" x2="21" y2="10"></line>
                                    </svg>
                                </span>
                                <div>
                                    <h2 style="margin:0;font-size:1.03rem;">2. Sẵn sàng 4 hình thức đặt lịch linh hoạt</h2>
                                    <p class="bk-head-sub">Hoàn tất Bước 1 (thêm bé cưng) để mở khóa chọn dịch vụ, nhân viên và khung giờ mong muốn.</p>
                                </div>
                            </div>

                            <div class="bk-preview-grid">
                                <div class="bk-preview-item">
                                    <span class="bk-preview-item-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <path d="M12 2L2 7l10 5 10-5-10-5z"></path>
                                            <polyline points="2 17 12 22 22 17"></polyline>
                                        </svg>
                                    </span>
                                    <div>
                                        <strong>Dịch vụ lẻ</strong>
                                        <span>Tắm thảo mộc, cắt tỉa lông, vệ sinh tai móng và chọn chuyên viên yêu thích.</span>
                                    </div>
                                </div>
                                <div class="bk-preview-item">
                                    <span class="bk-preview-item-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <rect x="3" y="3" width="7" height="7" rx="1.5"></rect>
                                            <rect x="14" y="3" width="7" height="7" rx="1.5"></rect>
                                            <rect x="14" y="14" width="7" height="7" rx="1.5"></rect>
                                            <rect x="3" y="14" width="7" height="7" rx="1.5"></rect>
                                        </svg>
                                    </span>
                                    <div>
                                        <strong>Nhiều dịch vụ cùng lúc</strong>
                                        <span>Gộp tối đa 10 dịch vụ trong cùng 1 lịch hẹn, tự động kiểm tra tránh trùng giờ.</span>
                                    </div>
                                </div>
                                <div class="bk-preview-item">
                                    <span class="bk-preview-item-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <polyline points="20 12 20 22 4 22 4 12"></polyline>
                                            <rect x="2" y="7" width="20" height="5"></rect>
                                            <line x1="12" y1="22" x2="12" y2="7"></line>
                                        </svg>
                                    </span>
                                    <div>
                                        <strong>Gói Combo ưu đãi</strong>
                                        <span>Tiết kiệm chi phí hơn dịch vụ lẻ, tự động xếp giờ nối tiếp liền mạch.</span>
                                    </div>
                                </div>
                                <div class="bk-preview-item">
                                    <span class="bk-preview-item-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"></path>
                                            <polyline points="9 22 9 12 15 12 15 22"></polyline>
                                        </svg>
                                    </span>
                                    <div>
                                        <strong>Phòng lưu trú khách sạn</strong>
                                        <span>Đặt phòng điều hòa sạch sẽ theo ngày Check-in / Check-out với báo giá tự động.</span>
                                    </div>
                                </div>
                            </div>
                        </section>
                    </c:when>

                    <c:otherwise>
                        <section class="pc-card">
                            <div class="pc-card-head">
                                <div class="bk-head-left">
                                    <span class="bk-head-icon" aria-hidden="true">
                                        <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                            <rect x="3" y="4" width="18" height="18" rx="2"></rect>
                                            <line x1="16" y1="2" x2="16" y2="6"></line>
                                            <line x1="8" y1="2" x2="8" y2="6"></line>
                                            <line x1="3" y1="10" x2="21" y2="10"></line>
                                        </svg>
                                    </span>
                                    <div>
                                        <h2>2. Chọn hình thức đặt lịch</h2>
                                        <p class="bk-head-sub">Chọn chế độ phù hợp với nhu cầu chăm sóc bé cưng</p>
                                    </div>
                                </div>
                            </div>

                            <div class="bk-mode-grid" role="tablist">
                                <button type="button" class="bk-mode-btn pc-tab-btn ${activeTab == 'service' || empty activeTab ? 'active' : ''}" data-tab="service">
                                    <span class="bk-mode-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <path d="M12 2L2 7l10 5 10-5-10-5z"></path>
                                            <polyline points="2 17 12 22 22 17"></polyline>
                                        </svg>
                                    </span>
                                    <strong>Dịch vụ lẻ</strong>
                                    <span>Tắm, cắt tỉa, spa</span>
                                </button>

                                <button type="button" class="bk-mode-btn pc-tab-btn ${activeTab == 'multi' ? 'active' : ''}" data-tab="multi">
                                    <span class="bk-mode-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <rect x="3" y="3" width="7" height="7" rx="1.5"></rect>
                                            <rect x="14" y="3" width="7" height="7" rx="1.5"></rect>
                                            <rect x="14" y="14" width="7" height="7" rx="1.5"></rect>
                                            <rect x="3" y="14" width="7" height="7" rx="1.5"></rect>
                                        </svg>
                                    </span>
                                    <strong>Nhiều dịch vụ</strong>
                                    <span>Gộp trong 1 lịch</span>
                                </button>

                                <button type="button" class="bk-mode-btn pc-tab-btn ${activeTab == 'combo' ? 'active' : ''}" data-tab="combo">
                                    <span class="bk-mode-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <polyline points="20 12 20 22 4 22 4 12"></polyline>
                                            <rect x="2" y="7" width="20" height="5"></rect>
                                            <line x1="12" y1="22" x2="12" y2="7"></line>
                                        </svg>
                                    </span>
                                    <strong>Gói Combo</strong>
                                    <span>Ưu đãi tiết kiệm</span>
                                </button>

                                <button type="button" class="bk-mode-btn pc-tab-btn ${activeTab == 'boarding' ? 'active' : ''}" data-tab="boarding">
                                    <span class="bk-mode-ico" aria-hidden="true">
                                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                            <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"></path>
                                            <polyline points="9 22 9 12 15 12 15 22"></polyline>
                                        </svg>
                                    </span>
                                    <strong>Phòng lưu trú</strong>
                                    <span>Khách sạn thú cưng</span>
                                </button>
                            </div>

                            <!-- TAB 1: Đặt 1 dịch vụ lẻ -->
                            <div class="pc-tab-panel ${activeTab == 'service' || empty activeTab ? 'active' : ''}" id="tab-service">
                                <form method="post" action="${pageContext.request.contextPath}/customer/dat-lich" id="singleServiceForm">
                                    <p class="pc-hint">Chọn bé cưng → chọn dịch vụ và nhân viên → chọn ngày và một giờ trống → xác nhận đặt lịch.</p>
                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                    <input type="hidden" name="action" value="book" />
                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />

                                    <div class="pc-form-group">
                                        <label>Thú cưng <span class="pc-req">*</span></label>
                                        <select class="pc-select" name="petId" required>
                                            <c:forEach var="pet" items="${pets}">
                                                <option value="${PublicIds.code('pet',pet.petId)}"${effectivePetId == pet.petId.toString() ? ' selected' : ''}>${fn:escapeXml(pet.name)} (${fn:escapeXml(pet.species)})</option>
                                            </c:forEach>
                                        </select>
                                    </div>

                                    <div class="pc-form-group">
                                        <label>Chọn dịch vụ và nhân viên <span class="pc-req">*</span></label>
                                        <c:choose>
                                            <c:when test="${empty staffByService}">
                                                <p class="pc-hint">Hiện chưa có dịch vụ nào mở để đặt lịch.</p>
                                            </c:when>
                                            <c:otherwise>
                                                <select class="pc-select" name="staffChoice" id="singleStaffChoice" required>
                                                    <c:forEach var="entry" items="${staffByService}">
                                                        <optgroup label="${fn:escapeXml(entry.key.name)} (${entry.key.durationMinutes} phút - ${entry.key.formattedPrice})" data-duration="${entry.key.durationMinutes}">
                                                            <c:forEach var="staff" items="${entry.value}">
                                                                <c:set var="singleChoiceKey" value="${entry.key.serviceId}_${staff.staffId}" />
                                                                <option value="${PublicIds.code('service',entry.key.serviceId)}_${PublicIds.code('account',staff.staffId)}"${hasBookingError && param.action == 'book' && param.staffChoice == singleChoiceKey ? ' selected' : ''}>${fn:escapeXml(entry.key.name)} — ${fn:escapeXml(staff.fullName)}</option>
                                                            </c:forEach>
                                                            <c:if test="${empty entry.value}">
                                                                <option disabled value="">Tạm ngừng nhận lịch · chưa có nhân viên</option>
                                                            </c:if>
                                                        </optgroup>
                                                    </c:forEach>
                                                </select>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>

                                    <div class="pc-form-row">
                                        <div class="pc-form-group">
                                            <label for="singleBookingDate">Ngày hẹn <span class="pc-req">*</span></label>
                                            <input id="singleBookingDate" class="pc-input" type="date" name="bookingDate" min="${todayIso}" value="${hasBookingError && param.action == 'book' && not empty param.bookingDate ? fn:escapeXml(param.bookingDate) : tomorrowIso}" required />
                                        </div>
                                        <div class="pc-form-group">
                                            <label for="singleBookingTime">Giờ hẹn <span class="pc-req">*</span></label>
                                            <input id="singleBookingTime" class="pc-input" type="time" name="bookingTime" value="${hasBookingError && param.action == 'book' && not empty param.bookingTime ? fn:escapeXml(param.bookingTime) : ''}" required />
                                        </div>
                                    </div>

                                    <div class="bk-schedule-hint" id="singleScheduleHint" hidden></div>

                                    <div class="bk-form-footer">
                                        <span class="bk-form-note">Chọn ngày, bấm vào giờ trống rồi xác nhận. Giờ kết thúc đã tính theo thời lượng dịch vụ.</span>
                                        <button type="submit" class="pc-btn pc-btn-primary">Xác nhận đặt lịch</button>
                                    </div>
                                </form>
                            </div>

                            <!-- TAB 2: Đặt nhiều dịch vụ trong 1 lịch hẹn -->
                            <div class="pc-tab-panel ${activeTab == 'multi' ? 'active' : ''}" id="tab-multi">
                                <form method="post" action="${pageContext.request.contextPath}/customer/dat-lich" id="multiServiceForm">
                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                    <input type="hidden" name="action" value="bookMulti" />
                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />

                                    <div class="pc-form-group">
                                        <label>Thú cưng <span class="pc-req">*</span></label>
                                        <select class="pc-select" name="petId" required>
                                            <c:forEach var="pet" items="${pets}">
                                                <option value="${PublicIds.code('pet',pet.petId)}"${effectivePetId == pet.petId.toString() ? ' selected' : ''}>${fn:escapeXml(pet.name)} (${fn:escapeXml(pet.species)})</option>
                                            </c:forEach>
                                        </select>
                                    </div>

                                    <p class="pc-hint" style="margin-top:0;margin-bottom:14px;">
                                        Mỗi dịch vụ trong cùng lịch hẹn phải là dịch vụ khác nhau, khung giờ không chồng chéo và nằm trong ca trực của nhân viên được chọn.
                                    </p>

                                    <div id="multiRowsContainer">
                                        <c:choose>
                                            <c:when test="${hasBookingError && param.action == 'bookMulti' && not empty paramValues.multiStaffChoice}">
                                                <c:forEach var="selMultiChoice" items="${paramValues.multiStaffChoice}" varStatus="mst">
                                                    <div class="pc-multi-row">
                                                        <div class="pc-form-group">
                                                            <label>Dịch vụ &amp; nhân viên #${mst.count} <span class="pc-req">*</span></label>
                                                            <select class="pc-select" name="multiStaffChoice" required>
                                                                <c:forEach var="entry" items="${staffByService}">
                                                                    <optgroup data-duration="${entry.key.durationMinutes}" label="${fn:escapeXml(entry.key.name)} (${entry.key.durationMinutes} phút - ${entry.key.formattedPrice})">
                                                                        <c:forEach var="staff" items="${entry.value}">
                                                                            <c:set var="multiChoiceKey" value="${entry.key.serviceId}_${staff.staffId}" />
                                                                            <option value="${PublicIds.code('service',entry.key.serviceId)}_${PublicIds.code('account',staff.staffId)}"${selMultiChoice == multiChoiceKey ? ' selected' : ''}>${fn:escapeXml(entry.key.name)} — ${fn:escapeXml(staff.fullName)}</option>
                                                                        </c:forEach>
                                                                    </optgroup>
                                                                </c:forEach>
                                                            </select>
                                                        </div>
                                                        <div class="pc-form-row">
                                                            <div class="pc-form-group" style="margin-bottom:0;">
                                                                <label>Ngày hẹn</label>
                                                                <input class="pc-input" type="date" name="multiDate" min="${todayIso}" value="${not empty paramValues.multiDate[mst.index] ? fn:escapeXml(paramValues.multiDate[mst.index]) : tomorrowIso}" required />
                                                            </div>
                                                            <div class="pc-form-group" style="margin-bottom:0;">
                                                                <label>Giờ bắt đầu</label>
                                                                <input class="pc-input" type="time" name="multiTime" value="${not empty paramValues.multiTime[mst.index] ? fn:escapeXml(paramValues.multiTime[mst.index]) : ''}" required />
                                                            </div>
                                                        </div>
                                                        <c:if test="${mst.index > 0}">
                                                            <button type="button" class="pc-btn pc-btn-danger-outline pc-btn-sm" data-remove-multi-row style="margin-top:12px;">Xóa dòng này</button>
                                                        </c:if>
                                                    </div>
                                                </c:forEach>
                                            </c:when>
                                            <c:otherwise>
                                                <div class="pc-multi-row">
                                                    <div class="pc-form-group">
                                                        <label>Dịch vụ &amp; nhân viên #1 <span class="pc-req">*</span></label>
                                                        <select class="pc-select" name="multiStaffChoice" required>
                                                            <c:forEach var="entry" items="${staffByService}">
                                                                <optgroup data-duration="${entry.key.durationMinutes}" label="${fn:escapeXml(entry.key.name)} (${entry.key.durationMinutes} phút - ${entry.key.formattedPrice})">
                                                                    <c:forEach var="staff" items="${entry.value}">
                                                                        <option value="${PublicIds.code('service',entry.key.serviceId)}_${PublicIds.code('account',staff.staffId)}">${fn:escapeXml(entry.key.name)} — ${fn:escapeXml(staff.fullName)}</option>
                                                                    </c:forEach>
                                                                </optgroup>
                                                            </c:forEach>
                                                        </select>
                                                    </div>
                                                    <div class="pc-form-row">
                                                        <div class="pc-form-group" style="margin-bottom:0;">
                                                            <label>Ngày hẹn</label>
                                                            <input class="pc-input" type="date" name="multiDate" min="${todayIso}" value="${tomorrowIso}" required />
                                                        </div>
                                                        <div class="pc-form-group" style="margin-bottom:0;">
                                                            <label>Giờ bắt đầu</label>
                                                            <input class="pc-input" type="time" name="multiTime" value="" required />
                                                        </div>
                                                    </div>
                                                </div>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>

                                    <div class="bk-form-footer">
                                        <button type="button" class="pc-btn pc-btn-outline pc-btn-sm" id="btnAddServiceRow">+ Thêm dịch vụ khác</button>
                                        <button type="submit" class="pc-btn pc-btn-primary">Đặt lịch nhiều dịch vụ</button>
                                    </div>
                                </form>
                            </div>

                            <!-- TAB 3: Đặt gói Combo -->
                            <div class="pc-tab-panel ${activeTab == 'combo' ? 'active' : ''}" id="tab-combo">
                                <c:choose>
                                    <c:when test="${empty combos}">
                                        <div class="pc-empty">
                                            <p>Hiện chưa có gói Combo nào đang mở bán.</p>
                                        </div>
                                    </c:when>
                                    <c:otherwise>
                                        <form method="post" action="${pageContext.request.contextPath}/customer/dat-lich" id="comboBookingForm">
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                            <input type="hidden" name="action" value="bookCombo" />
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />

                                            <div class="pc-form-group">
                                                <label>Thú cưng <span class="pc-req">*</span></label>
                                                <select class="pc-select" name="petId" required>
                                                    <c:forEach var="pet" items="${pets}">
                                                        <option value="${PublicIds.code('pet',pet.petId)}"${effectivePetId == pet.petId.toString() ? ' selected' : ''}>${fn:escapeXml(pet.name)} (${fn:escapeXml(pet.species)})</option>
                                                    </c:forEach>
                                                </select>
                                            </div>

                                            <div class="pc-form-group">
                                                <label>Chọn gói Combo <span class="pc-req">*</span></label>
                                                <select class="pc-select" name="comboId" id="comboSelector" required>
                                                    <c:forEach var="combo" items="${combos}" varStatus="st">
                                                        <option value="${PublicIds.code('combo',combo.comboId)}" data-duration="${combo.totalDurationMinutes}"
                                                                ${(not empty effectiveComboId && effectiveComboId == combo.comboId.toString()) || (empty effectiveComboId && st.first) ? 'selected' : ''}>
                                                            ${fn:escapeXml(combo.name)} — ${combo.formattedPrice} (${combo.totalDurationMinutes} phút)
                                                        </option>
                                                    </c:forEach>
                                                </select>
                                            </div>

                                            <div class="pc-form-row">
                                                <div class="pc-form-group">
                                                    <label for="comboBookingDate">Ngày hẹn <span class="pc-req">*</span></label>
                                                    <input id="comboBookingDate" class="pc-input" type="date" name="comboDate" min="${todayIso}" value="${hasBookingError && param.action == 'bookCombo' && not empty param.comboDate ? fn:escapeXml(param.comboDate) : tomorrowIso}" required />
                                                </div>
                                                <div class="pc-form-group">
                                                    <label for="comboBookingTime">Giờ bắt đầu dịch vụ đầu tiên <span class="pc-req">*</span></label>
                                                    <input id="comboBookingTime" class="pc-input" type="time" name="comboTime" value="${hasBookingError && param.action == 'bookCombo' && not empty param.comboTime ? fn:escapeXml(param.comboTime) : '09:00'}" required />
                                                    <div class="pc-hint">Hệ thống tự động xếp nối tiếp thời lượng các dịch vụ trong gói.</div>
                                                </div>
                                            </div>

                                            <div class="bk-schedule-hint" id="comboScheduleHint" hidden></div>

                                            <c:forEach var="combo" items="${combos}" varStatus="st">
                                                <div class="pc-item-card combo-detail-box" data-combo-id="${PublicIds.code('combo',combo.comboId)}"
                                                     style="${(not empty effectiveComboId && effectiveComboId == combo.comboId.toString()) || (empty effectiveComboId && st.first) ? '' : 'display:none;'}">
                                                    <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:8px;margin-bottom:10px;">
                                                        <strong style="font-size:0.95rem;">${fn:escapeXml(combo.name)}</strong>
                                                        <div>
                                                            <c:if test="${combo.savingsAmount > 0}">
                                                                <span class="pc-price-strike">${combo.formattedOriginalTotalPrice}</span>
                                                            </c:if>
                                                            <span class="pc-price-highlight">${combo.formattedPrice}</span>
                                                            <c:if test="${combo.savingsAmount > 0}">
                                                                <span class="pc-badge pc-badge-completed" style="margin-left:6px;">Tiết kiệm ${combo.formattedSavingsAmount}</span>
                                                            </c:if>
                                                        </div>
                                                    </div>
                                                    <c:if test="${not empty combo.description}">
                                                        <p style="margin:0 0 14px;font-size:0.82rem;color:var(--pc-muted);">${fn:escapeXml(combo.description)}</p>
                                                    </c:if>
                                                    <c:forEach var="svc" items="${combo.services}">
                                                        <c:set var="comboStaffKey" value="comboStaff_${combo.comboId}_${svc.serviceId}" />
                                                        <div class="pc-form-group">
                                                            <label>
                                                                Nhân viên cho <strong>${fn:escapeXml(svc.name)}</strong> (${svc.durationMinutes} phút) <span class="pc-req">*</span>
                                                            </label>
                                                            <select class="pc-select combo-staff-select"
                                                                    name="comboStaff_${PublicIds.code('combo',combo.comboId)}_${PublicIds.code('service',svc.serviceId)}"
                                                                    data-service-duration="${svc.durationMinutes}">
                                                                <c:forEach var="staff" items="${staffByServiceId[svc.serviceId]}">
                                                                    <option value="${PublicIds.code('account',staff.staffId)}"${hasBookingError && param.action == 'bookCombo' && param[comboStaffKey] == staff.staffId.toString() ? ' selected' : ''}>${fn:escapeXml(staff.fullName)}</option>
                                                                </c:forEach>
                                                                <c:if test="${empty staffByServiceId[svc.serviceId]}">
                                                                    <option value="" disabled selected>Chưa có nhân viên phụ trách dịch vụ này</option>
                                                                </c:if>
                                                            </select>
                                                        </div>
                                                    </c:forEach>
                                                </div>
                                            </c:forEach>

                                            <div class="bk-form-footer">
                                                <span class="bk-form-note">Giá ưu đãi của gói Combo được giữ cố định tại thời điểm đặt lịch.</span>
                                                <button type="submit" class="pc-btn pc-btn-primary">Xác nhận đặt gói Combo</button>
                                            </div>
                                        </form>
                                    </c:otherwise>
                                </c:choose>
                            </div>

                            <!-- TAB 4: Đặt phòng lưu trú (Boarding) -->
                            <div class="pc-tab-panel ${activeTab == 'boarding' ? 'active' : ''}" id="tab-boarding">
                                <c:choose>
                                    <c:when test="${empty rooms}">
                                        <div class="pc-empty">
                                            <p>Hiện chưa có phòng lưu trú nào đang mở đặt.</p>
                                        </div>
                                    </c:when>
                                    <c:otherwise>
                                        <form method="post" action="${pageContext.request.contextPath}/customer/dat-lich" id="boardingForm">
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                            <input type="hidden" name="action" value="bookBoarding" />
                                            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />

                                            <div class="pc-form-group">
                                                <label>Thú cưng <span class="pc-req">*</span></label>
                                                <select class="pc-select" name="petId" required>
                                                    <c:forEach var="pet" items="${pets}">
                                                        <option value="${PublicIds.code('pet',pet.petId)}"${effectivePetId == pet.petId.toString() ? ' selected' : ''}>${fn:escapeXml(pet.name)} (${fn:escapeXml(pet.species)})</option>
                                                    </c:forEach>
                                                </select>
                                            </div>

                                            <p class="pc-hint">Chọn ngày nhận và trả phòng để xem các phòng còn trống cho bé.</p>
                                            <div class="pc-form-row">
                                                <div class="pc-form-group">
                                                    <label>Ngày nhận phòng (Check-in) <span class="pc-req">*</span></label>
                                                    <input class="pc-input" type="date" name="checkInDate" id="checkInDate"
                                                           min="${todayIso}" value="${hasBookingError && param.action == 'bookBoarding' && not empty param.checkInDate ? fn:escapeXml(param.checkInDate) : tomorrowIso}" required />
                                                </div>
                                                <div class="pc-form-group">
                                                    <label>Ngày trả phòng (Check-out) <span class="pc-req">*</span></label>
                                                    <input class="pc-input" type="date" name="checkOutDate" id="checkOutDate"
                                                           min="${tomorrowIso}" value="${hasBookingError && param.action == 'bookBoarding' && not empty param.checkOutDate ? fn:escapeXml(param.checkOutDate) : dayAfterTomorrowIso}" required />
                                                </div>
                                            </div>

                                            <div class="pc-form-group">
                                                <label for="boardingRoomSelect">Chọn phòng lưu trú <span class="pc-req">*</span></label>
                                                <select class="pc-select" name="roomId" id="boardingRoomSelect" required>
                                                    <c:forEach var="room" items="${rooms}">
                                                        <option value="${PublicIds.code('room',room.roomId)}" data-rate="${room.dailyRate}"
                                                                ${effectiveRoomId == room.roomId.toString() ? 'selected' : ''}>
                                                            ${fn:escapeXml(room.roomCode)} — ${fn:escapeXml(room.roomType)} (${room.formattedDailyRate}/đêm)
                                                        </option>
                                                    </c:forEach>
                                                </select>
                                            </div>

                                            <div class="bk-estimate-box" id="boardingEstimateBox">
                                                <span class="bk-estimate-label">
                                                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                                        <rect x="1" y="4" width="22" height="16" rx="2"></rect>
                                                        <line x1="1" y1="10" x2="23" y2="10"></line>
                                                    </svg>
                                                    <span>Ước tính chi phí lưu trú</span>
                                                </span>
                                                <span class="bk-estimate-val" id="boardingEstimateText">1 đêm</span>
                                            </div>

                                            <div class="bk-form-footer">
                                                <span class="bk-form-note">Phòng được vệ sinh khử khuẩn và theo dõi 24/7.</span>
                                                <button type="submit" class="pc-btn pc-btn-primary" id="boardingSubmitBtn">Xác nhận đặt phòng lưu trú</button>
                                            </div>
                                        </form>
                                    </c:otherwise>
                                </c:choose>
                            </div>
                        </section>
                    </c:otherwise>
                </c:choose>
            </div>

            <!-- RIGHT SIDEBAR: Giờ mở cửa & Ca trực nhân viên -->
            <aside aria-label="Thông tin giờ mở cửa và ca trực">
                <section class="pc-card">
                    <div class="pc-card-head">
                        <div class="bk-head-left">
                            <span class="bk-head-icon" aria-hidden="true">
                                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <circle cx="12" cy="12" r="10"></circle>
                                    <polyline points="12 6 12 12 16 14"></polyline>
                                </svg>
                            </span>
                            <div>
                                <h2>Giờ mở cửa cơ sở</h2>
                                <p class="bk-head-sub">Lịch phục vụ hằng tuần</p>
                            </div>
                        </div>
                        <span class="pc-badge pc-badge-primary">Mở cửa</span>
                    </div>
                    <c:choose>
                        <c:when test="${empty businessHours}">
                            <p class="pc-hint">Chưa cấu hình giờ mở cửa.</p>
                        </c:when>
                        <c:otherwise>
                            <div class="bk-hours-list">
                                <c:forEach var="bh" items="${businessHours}">
                                    <div class="bk-hour-row"
                                         data-bh-day="${bh.dayOfWeek}"
                                         data-bh-label="${fn:escapeXml(bh.dayLabel)}"
                                         data-bh-open="${bh.openTime}"
                                         data-bh-close="${bh.closeTime}"
                                         data-bh-closed="${bh.closed}">
                                        <span class="bk-hour-day">${bh.dayLabel}</span>
                                        <span class="bk-hour-pill${bh.closed ? ' is-closed' : ''}">${bh.formattedRange}</span>
                                    </div>
                                </c:forEach>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </section>

                <section class="pc-card">
                    <div class="pc-card-head">
                        <div class="bk-head-left">
                            <span class="bk-head-icon" aria-hidden="true">
                                <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                    <path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"></path>
                                    <circle cx="9" cy="7" r="4"></circle>
                                    <path d="M23 21v-2a4 4 0 0 0-3-3.87"></path>
                                    <path d="M16 3.13a4 4 0 0 1 0 7.75"></path>
                                </svg>
                            </span>
                            <div>
                                <h2>Ca trực sắp tới</h2>
                                <p class="bk-head-sub">Lịch chuyên viên trong 7 ngày tới</p>
                            </div>
                        </div>
                        <c:if test="${not empty upcomingShifts}">
                            <span class="pc-badge pc-badge-primary">${fn:length(upcomingShifts)} ca</span>
                        </c:if>
                    </div>
                    <c:choose>
                        <c:when test="${empty upcomingShifts}">
                            <p class="pc-hint">Chưa có ca trực trong 7 ngày tới.</p>
                        </c:when>
                        <c:otherwise>
                            <div class="bk-shift-list">
                                <c:forEach var="sh" items="${upcomingShifts}">
                                    <div class="bk-shift-item"
                                         role="button"
                                         tabindex="0"
                                         title="Bấm để điền nhanh ngày, giờ và nhân viên theo ca trực này"
                                         data-shift-staff-id="${PublicIds.code('account',sh.staffId)}"
                                         data-shift-staff-name="${fn:escapeXml(sh.staffName)}"
                                         data-shift-date="${sh.workDate}"
                                         data-shift-date-label="${sh.formattedWorkDate}"
                                         data-shift-start="${sh.startTime}"
                                         data-shift-end="${sh.endTime}"
                                         data-shift-range="${sh.formattedRange}">
                                        <span class="bk-shift-av" aria-hidden="true">
                                            ${fn:toUpperCase(fn:substring(fn:trim(sh.staffName), 0, 1))}
                                        </span>
                                        <div class="bk-shift-body">
                                            <div class="bk-shift-name">${fn:escapeXml(sh.staffName)}</div>
                                            <div class="bk-shift-time">
                                                <span>${sh.formattedWorkDate}</span>
                                                <span>&bull;</span>
                                                <span>${sh.formattedRange}</span>
                                            </div>
                                        </div>
                                        <span class="bk-shift-use">Chọn ca</span>
                                    </div>
                                </c:forEach>
                            </div>
                        </c:otherwise>
                    </c:choose>
                </section>

                <section class="pc-card" style="margin-bottom:0;">
                    <div class="pc-card-head" style="margin-bottom:14px;padding-bottom:12px;">
                        <h2>Lưu ý khi đặt lịch</h2>
                    </div>
                    <ul class="bk-tips-list">
                        <li>
                            <span class="bk-tip-dot" aria-hidden="true">&#10003;</span>
                            <span>Thời gian đặt lịch phải ở <strong>tương lai</strong>, nằm trong <strong>giờ mở cửa</strong> và khớp <strong>ca trực của nhân viên</strong> (bấm trực tiếp vào một ca ở trên để điền nhanh).</span>
                        </li>
                        <li>
                            <span class="bk-tip-dot" aria-hidden="true">&#10003;</span>
                            <span>Vui lòng đưa bé đến trước giờ hẹn khoảng <strong>10 phút</strong> để nhân viên kiểm tra tình trạng lông &amp; da.</span>
                        </li>
                        <li>
                            <span class="bk-tip-dot" aria-hidden="true">&#10003;</span>
                            <span>Với gói <strong>Combo</strong>, hệ thống tự động sắp xếp giờ nối tiếp giữa các dịch vụ.</span>
                        </li>
                        <li>
                            <span class="bk-tip-dot" aria-hidden="true">&#10003;</span>
                            <span>Bạn có thể theo dõi trạng thái, thanh toán hoặc hủy lịch tại mục <strong>Lịch hẹn của tôi</strong>.</span>
                        </li>
                    </ul>
                </section>
            </aside>
        </div>
    </main>

    <script>
        (function () {
            // Quick species buttons in Add Pet form
            var speciesInput = document.getElementById("quickPetSpecies");
            document.querySelectorAll("[data-fill-species]").forEach(function (btn) {
                btn.addEventListener("click", function () {
                    if (speciesInput) {
                        speciesInput.value = btn.getAttribute("data-fill-species");
                        speciesInput.focus();
                    }
                });
            });

            // Quick pet chip selection syncs all booking pet dropdowns
            var petChips = document.querySelectorAll("[data-quick-pet]");
            var petSelects = document.querySelectorAll('select[name="petId"]');
            petChips.forEach(function (chip) {
                chip.addEventListener("click", function () {
                    var pid = chip.getAttribute("data-quick-pet");
                    petChips.forEach(function (c) { c.classList.toggle("is-selected", c === chip); });
                    petSelects.forEach(function (sel) { sel.value = pid; });
                    if (petSelects.length) petSelects[0].dispatchEvent(new Event("change", { bubbles: true }));
                });
            });
            petSelects.forEach(function (sel) {
                sel.addEventListener("change", function () {
                    var pid = sel.value;
                    petChips.forEach(function (c) { c.classList.toggle("is-selected", c.getAttribute("data-quick-pet") === pid); });
                    petSelects.forEach(function (other) { if (other !== sel) other.value = pid; });
                });
            });

            // Booking mode tabs
            var tabButtons = document.querySelectorAll(".pc-tab-btn");
            var tabPanels = document.querySelectorAll(".pc-tab-panel");
            tabButtons.forEach(function (btn) {
                btn.addEventListener("click", function () {
                    var target = btn.getAttribute("data-tab");
                    tabButtons.forEach(function (b) { b.classList.toggle("active", b === btn); });
                    tabPanels.forEach(function (p) { p.classList.toggle("active", p.id === "tab-" + target); });
                });
            });

            // Combo selector toggles detail card
            var comboSelect = document.getElementById("comboSelector");
            if (comboSelect) {
                var updateComboBoxes = function () {
                    var chosen = comboSelect.value;
                    document.querySelectorAll(".combo-detail-box").forEach(function (box) {
                        box.style.display = box.getAttribute("data-combo-id") === chosen ? "block" : "none";
                    });
                };
                comboSelect.addEventListener("change", updateComboBoxes);
                updateComboBoxes();
            }

            // Multi-service dynamic row cloning & removal
            var addBtn = document.getElementById("btnAddServiceRow");
            var container = document.getElementById("multiRowsContainer");
            function bindMultiRowRemove(btn, row) {
                if (!btn || !row) return;
                btn.addEventListener("click", function () { row.remove(); });
            }
            if (container) {
                container.querySelectorAll("[data-remove-multi-row]").forEach(function (btn) {
                    bindMultiRowRemove(btn, btn.closest(".pc-multi-row"));
                });
            }
            if (addBtn && container) {
                addBtn.addEventListener("click", function () {
                    var rows = container.querySelectorAll(".pc-multi-row");
                    if (rows.length >= 10) return;
                    var clone = rows[0].cloneNode(true);
                    var idx = rows.length + 1;
                    var lbl = clone.querySelector("label");
                    if (lbl) lbl.innerHTML = 'Dịch vụ &amp; nhân viên #' + idx + ' <span class="pc-req">*</span>';
                    var removeBtn = document.createElement("button");
                    removeBtn.type = "button";
                    removeBtn.className = "pc-btn pc-btn-danger-outline pc-btn-sm";
                    removeBtn.style.marginTop = "12px";
                    removeBtn.textContent = "Xóa dòng này";
                    bindMultiRowRemove(removeBtn, clone);
                    clone.appendChild(removeBtn);
                    container.appendChild(clone);
                    clone.querySelector("select").dispatchEvent(new Event("change", { bubbles: true }));
                });
            }

            // Live schedule validation hints (future time + BusinessHours + upcoming Shifts)
            var todayIso = document.body.getAttribute("data-today") || "";
            var bhByDay = {};
            document.querySelectorAll("[data-bh-day]").forEach(function (el) {
                bhByDay[el.getAttribute("data-bh-day")] = {
                    label: el.getAttribute("data-bh-label") || "",
                    open: (el.getAttribute("data-bh-open") || "").slice(0, 5),
                    close: (el.getAttribute("data-bh-close") || "").slice(0, 5),
                    closed: el.getAttribute("data-bh-closed") === "true"
                };
            });

            function toMinutes(hhmm) {
                if (!hhmm || hhmm.indexOf(":") === -1) return null;
                var parts = hhmm.split(":");
                var h = parseInt(parts[0], 10);
                var m = parseInt(parts[1], 10);
                return (isNaN(h) || isNaN(m)) ? null : (h * 60 + m);
            }

            function minutesToTime(totalMin) {
                var h = Math.floor(totalMin / 60);
                var m = totalMin % 60;
                return (h < 10 ? "0" : "") + h + ":" + (m < 10 ? "0" : "") + m;
            }

            function getVnNowParts() {
                try {
                    var fmt = new Intl.DateTimeFormat("en-GB", {
                        timeZone: "Asia/Ho_Chi_Minh",
                        year: "numeric",
                        month: "2-digit",
                        day: "2-digit",
                        hour: "2-digit",
                        minute: "2-digit",
                        hour12: false
                    });
                    var map = {};
                    fmt.formatToParts(new Date()).forEach(function (p) { map[p.type] = p.value; });
                    var hr = map.hour === "24" ? "00" : map.hour;
                    return {
                        date: map.year + "-" + map.month + "-" + map.day,
                        time: hr + ":" + map.minute
                    };
                } catch (e) {
                    var d = new Date();
                    var pad = function (n) { return n < 10 ? "0" + n : "" + n; };
                    return {
                        date: d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate()),
                        time: pad(d.getHours()) + ":" + pad(d.getMinutes())
                    };
                }
            }

            function addDaysIso(isoDate, days) {
                var p = isoDate.split("-");
                if (p.length !== 3) return "";
                var dt = new Date(Date.UTC(parseInt(p[0], 10), parseInt(p[1], 10) - 1, parseInt(p[2], 10) + days));
                return dt.toISOString().slice(0, 10);
            }

            var maxShiftDate = todayIso ? addDaysIso(todayIso, 6) : "";
            var shifts = [];
            document.querySelectorAll(".bk-shift-item[data-shift-date]").forEach(function (el) {
                var startStr = (el.getAttribute("data-shift-start") || "").slice(0, 5);
                var endStr = (el.getAttribute("data-shift-end") || "").slice(0, 5);
                shifts.push({
                    el: el,
                    staffId: el.getAttribute("data-shift-staff-id") || "",
                    staffName: el.getAttribute("data-shift-staff-name") || "",
                    date: el.getAttribute("data-shift-date") || "",
                    dateLabel: el.getAttribute("data-shift-date-label") || "",
                    start: startStr,
                    end: endStr,
                    startMin: toMinutes(startStr),
                    endMin: toMinutes(endStr),
                    range: el.getAttribute("data-shift-range") || (startStr + " - " + endStr)
                });
            });

            function suggestStartTimeForShift(shift, durationMin, nowParts) {
                var startMin = shift.startMin;
                if (shift.date === nowParts.date) {
                    var nowMin = toMinutes(nowParts.time);
                    if (nowMin !== null && nowMin >= startMin) {
                        var bumped = Math.ceil((nowMin + 5) / 5) * 5;
                        startMin = Math.max(startMin, bumped);
                    }
                }
                if (startMin === null || shift.endMin === null || (startMin + durationMin) > shift.endMin) {
                    return null;
                }
                return minutesToTime(startMin);
            }

            function findSuggestedShift(staffId, durationMin) {
                var nowParts = getVnNowParts();
                var match = null;
                for (var i = 0; i < shifts.length; i++) {
                    var sh = shifts[i];
                    if (staffId && sh.staffId !== staffId) continue;
                    if (sh.date < nowParts.date) continue;
                    var suggestedTime = suggestStartTimeForShift(sh, durationMin, nowParts);
                    if (suggestedTime) {
                        match = { shift: sh, time: suggestedTime };
                        break;
                    }
                }
                return match;
            }

            function renderScheduleHint(box, state, message, suggestion, onApply) {
                if (!box) return;
                box.className = "bk-schedule-hint" + (state ? (" is-" + state) : "");
                box.textContent = "";
                var span = document.createElement("span");
                span.textContent = message;
                box.appendChild(span);
                if (suggestion && onApply) {
                    var btn = document.createElement("button");
                    btn.type = "button";
                    btn.className = "bk-hint-apply-btn";
                    btn.textContent = "Chọn " + suggestion.shift.dateLabel + " (" + suggestion.time + ")";
                    btn.addEventListener("click", function () { onApply(suggestion); });
                    box.appendChild(btn);
                }
                box.hidden = false;
            }

            function evaluateTimeSlot(dateStr, timeStr, durationMin, staffId) {
                if (!dateStr || !timeStr) return null;
                var nowParts = getVnNowParts();
                var startMin = toMinutes(timeStr);
                var nowMin = toMinutes(nowParts.time);
                if (startMin === null) return null;

                if (dateStr < nowParts.date || (dateStr === nowParts.date && nowMin !== null && startMin <= nowMin)) {
                    return {
                        state: "error",
                        message: "Thời gian đặt lịch phải ở trong tương lai (hiện tại là " + nowParts.time + ").",
                        suggestion: findSuggestedShift(staffId, durationMin)
                    };
                }

                var endMin = startMin + durationMin;
                if (endMin > 24 * 60) {
                    return {
                        state: "error",
                        message: "Dịch vụ (" + durationMin + " phút) phải bắt đầu và kết thúc trong cùng một ngày.",
                        suggestion: findSuggestedShift(staffId, durationMin)
                    };
                }

                var dParts = dateStr.split("-");
                if (dParts.length === 3) {
                    var dow = new Date(parseInt(dParts[0], 10), parseInt(dParts[1], 10) - 1, parseInt(dParts[2], 10)).getDay();
                    var bh = bhByDay[String(dow)];
                    if (bh) {
                        if (bh.closed) {
                            return {
                                state: "error",
                                message: "Cơ sở nghỉ vào " + bh.label + ". Vui lòng chọn ngày khác.",
                                suggestion: findSuggestedShift(staffId, durationMin)
                            };
                        }
                        var openMin = toMinutes(bh.open);
                        var closeMin = toMinutes(bh.close);
                        if (openMin !== null && closeMin !== null && (startMin < openMin || endMin > closeMin)) {
                            return {
                                state: "error",
                                message: "Khung giờ (" + timeStr + " - " + minutesToTime(endMin) + ") nằm ngoài giờ mở cửa " + bh.label + " (" + bh.open + " - " + bh.close + ").",
                                suggestion: findSuggestedShift(staffId, durationMin)
                            };
                        }
                    }
                }

                if (todayIso && maxShiftDate && dateStr >= todayIso && dateStr <= maxShiftDate) {
                    var matchedShift = null;
                    for (var i = 0; i < shifts.length; i++) {
                        var sh = shifts[i];
                        if ((!staffId || sh.staffId === staffId) && sh.date === dateStr
                                && sh.startMin !== null && sh.endMin !== null
                                && sh.startMin <= startMin && sh.endMin >= endMin) {
                            matchedShift = sh;
                            break;
                        }
                    }
                    if (matchedShift) {
                        return {
                            state: "ok",
                            message: "Trong ca của " + matchedShift.staffName + " (" + matchedShift.range + "). Hệ thống sẽ kiểm tra lịch trùng khi bạn xác nhận.",
                            suggestion: null
                        };
                    }
                    var nextShift = findSuggestedShift(staffId, durationMin);
                    return {
                        state: "warn",
                        message: nextShift
                            ? "Nhân viên này chưa có ca trực khớp khung giờ đã chọn. Hãy chọn theo ca trực bên dưới hoặc ở cột bên phải."
                            : "Nhân viên này chưa có ca trực phù hợp trong 7 ngày tới — hãy chọn nhân viên khác hoặc ngày xa hơn.",
                        suggestion: nextShift
                    };
                }

                return {
                    state: "info",
                    message: "Khung giờ nằm trong giờ mở cửa; hệ thống sẽ đối chiếu ca trực nhân viên khi bạn xác nhận.",
                    suggestion: null
                };
            }

            // Tab 1 (single service) hint wiring
            var singleStaffSel = document.getElementById("singleStaffChoice");
            var singleDateEl = document.getElementById("singleBookingDate");
            var singleTimeEl = document.getElementById("singleBookingTime");
            var singleHintEl = document.getElementById("singleScheduleHint");
            function updateSingleHint() {
                if (!singleStaffSel || !singleDateEl || !singleTimeEl || !singleHintEl) return;
                var opt = singleStaffSel.options[singleStaffSel.selectedIndex];
                if (!opt || !opt.value || opt.value.indexOf("_") === -1) {
                    singleHintEl.hidden = true;
                    return;
                }
                var staffId = opt.value.split("_")[1];
                var parentGrp = opt.parentElement;
                var duration = parentGrp ? parseInt(parentGrp.getAttribute("data-duration") || "30", 10) : 30;
                if (isNaN(duration) || duration <= 0) duration = 30;
                var res = evaluateTimeSlot(singleDateEl.value, singleTimeEl.value, duration, staffId);
                if (!res) {
                    singleHintEl.hidden = true;
                    return;
                }
                renderScheduleHint(singleHintEl, res.state, res.message, res.suggestion, function (sug) {
                    singleDateEl.value = sug.shift.date;
                    singleTimeEl.value = sug.time;
                    singleDateEl.dispatchEvent(new Event("change", { bubbles: true }));
                    updateSingleHint();
                });
            }
            if (singleStaffSel && singleDateEl && singleTimeEl) {
                singleStaffSel.addEventListener("change", updateSingleHint);
                singleDateEl.addEventListener("change", updateSingleHint);
                singleTimeEl.addEventListener("change", updateSingleHint);
                singleTimeEl.addEventListener("input", updateSingleHint);
                updateSingleHint();
            }

            // Tab 3 (combo) hint wiring
            var comboDateEl = document.getElementById("comboBookingDate");
            var comboTimeEl = document.getElementById("comboBookingTime");
            var comboHintEl = document.getElementById("comboScheduleHint");
            function updateComboHint() {
                if (!comboSelect || !comboDateEl || !comboTimeEl || !comboHintEl) return;
                var opt = comboSelect.options[comboSelect.selectedIndex];
                var totalDuration = opt ? parseInt(opt.getAttribute("data-duration") || "60", 10) : 60;
                if (isNaN(totalDuration) || totalDuration <= 0) totalDuration = 60;
                var activeBox = document.querySelector('.combo-detail-box[data-combo-id="' + comboSelect.value + '"]');
                var staffSelects = activeBox ? Array.prototype.slice.call(activeBox.querySelectorAll(".combo-staff-select")) : [];

                if (!staffSelects.length) {
                    var res = evaluateTimeSlot(comboDateEl.value, comboTimeEl.value, totalDuration, "");
                    if (!res) { comboHintEl.hidden = true; return; }
                    renderScheduleHint(comboHintEl, res.state, res.message, res.suggestion, function (sug) {
                        comboDateEl.value = sug.shift.date;
                        comboTimeEl.value = sug.time;
                        updateComboHint();
                    });
                    return;
                }

                var cursorMin = toMinutes(comboTimeEl.value);
                if (cursorMin === null) { comboHintEl.hidden = true; return; }
                var finalRes = null;
                for (var idx = 0; idx < staffSelects.length; idx++) {
                    var sSel = staffSelects[idx];
                    var svcDur = parseInt(sSel.getAttribute("data-service-duration") || "30", 10);
                    if (isNaN(svcDur) || svcDur <= 0) svcDur = 30;
                    var segRes = evaluateTimeSlot(comboDateEl.value, minutesToTime(cursorMin), svcDur, sSel.value || "");
                    if (!segRes) { comboHintEl.hidden = true; return; }
                    if (segRes.state === "error" || segRes.state === "warn") {
                        finalRes = segRes;
                        break;
                    }
                    finalRes = segRes;
                    cursorMin += svcDur;
                }
                if (!finalRes) { comboHintEl.hidden = true; return; }
                renderScheduleHint(comboHintEl, finalRes.state, finalRes.message, finalRes.suggestion, function (sug) {
                    comboDateEl.value = sug.shift.date;
                    comboTimeEl.value = sug.time;
                    updateComboHint();
                });
            }
            if (comboSelect && comboDateEl && comboTimeEl) {
                comboSelect.addEventListener("change", updateComboHint);
                comboDateEl.addEventListener("change", updateComboHint);
                comboTimeEl.addEventListener("change", updateComboHint);
                comboTimeEl.addEventListener("input", updateComboHint);
                document.querySelectorAll(".combo-staff-select").forEach(function (s) {
                    s.addEventListener("change", updateComboHint);
                });
                updateComboHint();
            }

            // Clickable sidebar shift cards -> auto-fill active form
            function applyShiftCardToForm(sh) {
                var nowParts = getVnNowParts();
                var activeBtn = document.querySelector(".pc-tab-btn.active");
                var activeTab = activeBtn ? activeBtn.getAttribute("data-tab") : "service";
                if (activeTab === "boarding") {
                    var serviceTabBtn = document.querySelector('.pc-tab-btn[data-tab="service"]');
                    if (serviceTabBtn) serviceTabBtn.click();
                    activeTab = "service";
                }

                if (activeTab === "combo" && comboDateEl && comboTimeEl) {
                    var cTime = suggestStartTimeForShift(sh, 15, nowParts) || sh.start;
                    comboDateEl.value = sh.date;
                    comboTimeEl.value = cTime;
                    if (comboSelect) {
                        var activeBox = document.querySelector('.combo-detail-box[data-combo-id="' + comboSelect.value + '"]');
                        if (activeBox) {
                            activeBox.querySelectorAll(".combo-staff-select").forEach(function (sel) {
                                for (var i = 0; i < sel.options.length; i++) {
                                    if (sel.options[i].value === sh.staffId) {
                                        sel.value = sh.staffId;
                                        break;
                                    }
                                }
                            });
                        }
                    }
                    updateComboHint();
                    comboDateEl.dispatchEvent(new Event("change", {bubbles:true}));
                    comboDateEl.scrollIntoView({ behavior: "smooth", block: "center" });
                    return;
                }

                if (activeTab === "multi" && container) {
                    var firstRow = container.querySelector(".pc-multi-row");
                    if (firstRow) {
                        var mSel = firstRow.querySelector('select[name="multiStaffChoice"]');
                        var mDate = firstRow.querySelector('input[name="multiDate"]');
                        var mTime = firstRow.querySelector('input[name="multiTime"]');
                        if (mSel) {
                            for (var j = 0; j < mSel.options.length; j++) {
                                if (mSel.options[j].value.endsWith("_" + sh.staffId)) {
                                    mSel.value = mSel.options[j].value;
                                    break;
                                }
                            }
                        }
                        if (mDate) mDate.value = sh.date;
                        if (mTime) mTime.value = suggestStartTimeForShift(sh, 15, nowParts) || sh.start;
                        if (mDate) mDate.dispatchEvent(new Event("change", { bubbles: true }));
                        firstRow.scrollIntoView({ behavior: "smooth", block: "center" });
                    }
                    return;
                }

                if (singleStaffSel && singleDateEl && singleTimeEl) {
                    var currentVal = singleStaffSel.value || "";
                    if (!currentVal.endsWith("_" + sh.staffId)) {
                        for (var k = 0; k < singleStaffSel.options.length; k++) {
                            var o = singleStaffSel.options[k];
                            if (!o.disabled && o.value.endsWith("_" + sh.staffId)) {
                                singleStaffSel.value = o.value;
                                break;
                            }
                        }
                    }
                    var chosenOpt = singleStaffSel.options[singleStaffSel.selectedIndex];
                    var dur = chosenOpt && chosenOpt.parentElement
                        ? parseInt(chosenOpt.parentElement.getAttribute("data-duration") || "30", 10)
                        : 30;
                    if (isNaN(dur) || dur <= 0) dur = 30;
                    singleDateEl.value = sh.date;
                    singleTimeEl.value = suggestStartTimeForShift(sh, dur, nowParts) || sh.start;
                    updateSingleHint();
                    singleDateEl.dispatchEvent(new Event("change", { bubbles: true }));
                    singleDateEl.scrollIntoView({ behavior: "smooth", block: "center" });
                }
            }

            shifts.forEach(function (sh) {
                sh.el.addEventListener("click", function () { applyShiftCardToForm(sh); });
                sh.el.addEventListener("keydown", function (ev) {
                    if (ev.key === "Enter" || ev.key === " ") {
                        ev.preventDefault();
                        applyShiftCardToForm(sh);
                    }
                });
            });

            // Boarding price estimator
            var roomSel = document.getElementById("boardingRoomSelect");
            var inEl = document.getElementById("checkInDate");
            var outEl = document.getElementById("checkOutDate");
            var estBox = document.getElementById("boardingEstimateBox");
            var estText = document.getElementById("boardingEstimateText");
            var boardingSubmitBtn = document.getElementById("boardingSubmitBtn");

            function updateCheckOutMin() {
                if (!inEl || !outEl) return;
                var d = new Date(inEl.value);
                if (isNaN(d.getTime())) return;
                d.setDate(d.getDate() + 1);
                outEl.min = d.toISOString().slice(0, 10);
            }

            function updateBoardingEstimate() {
                if (!roomSel || !inEl || !outEl || !estBox || !estText) return;
                var opt = roomSel.options[roomSel.selectedIndex];
                if (!opt || !opt.value) { estText.textContent = "Chọn phòng để xem giá"; return; }
                var rate = opt ? parseFloat(opt.getAttribute("data-rate") || "0") : 0;
                var d1 = new Date(inEl.value);
                var d2 = new Date(outEl.value);
                var nights = Math.round((d2 - d1) / (1000 * 60 * 60 * 24));
                var invalid = isNaN(nights) || nights <= 0;
                if (invalid) {
                    estText.textContent = "Ngày trả phòng phải sau ngày nhận phòng";
                } else {
                    var total = nights * rate;
                    estText.textContent = nights + " đêm × " + rate.toLocaleString("vi-VN") + " đ = " + total.toLocaleString("vi-VN") + " đ";
                }
                estBox.classList.toggle("is-error", invalid);
                estText.classList.toggle("is-error", invalid);
                if (boardingSubmitBtn) boardingSubmitBtn.disabled = invalid;
            }
            if (roomSel && inEl && outEl) {
                roomSel.addEventListener("change", updateBoardingEstimate);
                inEl.addEventListener("change", function () {
                    updateCheckOutMin();
                    updateBoardingEstimate();
                });
                outEl.addEventListener("change", updateBoardingEstimate);
                updateCheckOutMin();
                updateBoardingEstimate();
            }
        })();
    </script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js?v=auth1"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
<script src="${pageContext.request.contextPath}/assets/js/service-slots.js" data-url="${pageContext.request.contextPath}/customer/gio-trong"></script>
<script src="${pageContext.request.contextPath}/assets/js/booking-availability.js?v=boarding3" data-base="${pageContext.request.contextPath}/customer/"></script>
</body>
</html>
