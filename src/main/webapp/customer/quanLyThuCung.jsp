<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Thú cưng của tôi | PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/customer.css?v=3" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1" />
</head>
<body data-ctx="${pageContext.request.contextPath}" data-user-id="${sessionScope.loggedInUserId}" data-skeleton-variant="customer" data-skeleton-entry>
    <%@ include file="/WEB-INF/includes/customerNav.jspf" %>

    <main class="pc-main">
        <!-- HERO BANNER -->
        <section class="bk-hero" aria-label="Sổ sức khỏe và hồ sơ thú cưng">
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
                            <span>SỔ SỨC KHỎE &amp; HỒ SƠ THÚ CƯNG</span>
                        </span>
                        <h1>Thú cưng của tôi</h1>
                        <p class="bk-hero-sub">Quản lý đầy đủ hồ sơ từng bé cưng (loài, giống, cân nặng, ngày sinh, lưu ý dị ứng &amp; sức khỏe) để chuyên viên chăm sóc chuẩn xác nhất.</p>
                    </div>
                    <div class="bk-hero-actions">
                        <a href="${pageContext.request.contextPath}/customer/dat-lich" class="bk-btn-white">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" aria-hidden="true">
                                <rect x="3" y="4" width="18" height="18" rx="2"></rect>
                                <line x1="16" y1="2" x2="16" y2="6"></line>
                                <line x1="8" y1="2" x2="8" y2="6"></line>
                                <line x1="3" y1="10" x2="21" y2="10"></line>
                            </svg>
                            <span>Đặt lịch chăm sóc</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/customer/lich-hen" class="bk-btn-glass">
                            <span>Lịch hẹn của tôi</span>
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

        <!-- KPI CARDS -->
        <div class="pc-kpi-grid">
            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Tổng số bé cưng</div>
                    <div class="pc-kpi-val primary">${petTotalCount != null ? petTotalCount : fn:length(pets)}</div>
                    <div class="pc-kpi-sub">Đang lưu trong sổ thành viên</div>
                </div>
                <span class="pc-kpi-ico" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <circle cx="11" cy="4" r="2"></circle>
                        <circle cx="18" cy="8" r="2"></circle>
                        <circle cx="20" cy="16" r="2"></circle>
                        <path d="M9 10a5 5 0 0 1 5 5v3.5a3.5 3.5 0 0 1-6.84 1.045Q6.52 17.48 4.46 16.84A3.5 3.5 0 0 1 5.5 10Z"></path>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Phân loại loài</div>
                    <div class="pc-kpi-val" style="font-size:1.25rem;">${petDogCount != null ? petDogCount : 0} Chó &bull; ${petCatCount != null ? petCatCount : 0} Mèo</div>
                    <div class="pc-kpi-sub">${petOtherCount != null && petOtherCount > 0 ? petOtherCount.toString().concat(' bé loài khác') : 'Hồ sơ chi tiết theo giống'}</div>
                </div>
                <span class="pc-kpi-ico tone-blue" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z"></path>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Lưu ý sức khỏe</div>
                    <div class="pc-kpi-val warn">${petWithNotesCount != null ? petWithNotesCount : 0}</div>
                    <div class="pc-kpi-sub">Bé có ghi chú dị ứng / y tế</div>
                </div>
                <span class="pc-kpi-ico tone-amber" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <path d="M22 12h-4l-3 9L9 3l-3 9H2"></path>
                    </svg>
                </span>
            </div>

            <div class="pc-kpi-card">
                <div class="pc-kpi-meta">
                    <div class="pc-kpi-label">Tổng lượt đặt lịch</div>
                    <div class="pc-kpi-val success">${petTotalAppointments != null ? petTotalAppointments : 0}</div>
                    <div class="pc-kpi-sub">Lịch sử Spa &amp; Lưu trú</div>
                </div>
                <span class="pc-kpi-ico tone-emerald" aria-hidden="true">
                    <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                        <rect x="3" y="4" width="18" height="18" rx="2"></rect>
                        <line x1="16" y1="2" x2="16" y2="6"></line>
                        <line x1="8" y1="2" x2="8" y2="6"></line>
                        <line x1="3" y1="10" x2="21" y2="10"></line>
                    </svg>
                </span>
            </div>
        </div>

        <div class="pc-layout-split">
            <!-- LEFT: CREATE / EDIT PET FORM -->
            <section class="pc-card" id="petFormCard">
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
                            <h2>
                                <c:choose>
                                    <c:when test="${not empty editingPet}">Cập nhật bé ${fn:escapeXml(editingPet.name)} (#${editingPet.petId})</c:when>
                                    <c:otherwise>Thêm hồ sơ bé cưng</c:otherwise>
                                </c:choose>
                            </h2>
                            <p class="bk-head-sub">
                                <c:choose>
                                    <c:when test="${not empty editingPet}">Chỉnh sửa thông tin cân nặng, ngày sinh hoặc lưu ý y tế</c:when>
                                    <c:otherwise>Điền thông tin cơ bản để mở đặt lịch nhanh</c:otherwise>
                                </c:choose>
                            </p>
                        </div>
                    </div>
                    <c:if test="${not empty editingPet}">
                        <a href="${pageContext.request.contextPath}/customer/thu-cung" class="pc-btn pc-btn-ghost pc-btn-sm">+ Thêm mới</a>
                    </c:if>
                </div>

                <form method="post" action="${pageContext.request.contextPath}/customer/thu-cung">
                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                    <c:choose>
                        <c:when test="${not empty editingPet}">
                            <input type="hidden" name="action" value="update" />
                            <input type="hidden" name="petId" value="${editingPet.petId}" />
                        </c:when>
                        <c:otherwise>
                            <input type="hidden" name="action" value="create" />
                        </c:otherwise>
                    </c:choose>

                    <div class="pc-form-group">
                        <label for="petName">Tên thú cưng <span class="pc-req">*</span></label>
                        <input id="petName" class="pc-input" type="text" name="name" required maxlength="100"
                               placeholder="Ví dụ: Bé Miu, Bơ, Mochi, Corgi..."
                               value="${not empty editingPet ? fn:escapeXml(editingPet.name) : fn:escapeXml(petDraftName)}" />
                    </div>

                    <div class="pc-form-group">
                        <label for="petSpecies">
                            Loài <span class="pc-req">*</span>
                            <span class="bk-species-pills">
                                <button type="button" class="bk-species-pill" data-set-input="petSpecies" data-set-value="Chó">Chó</button>
                                <button type="button" class="bk-species-pill" data-set-input="petSpecies" data-set-value="Mèo">Mèo</button>
                                <button type="button" class="bk-species-pill" data-set-input="petSpecies" data-set-value="Thỏ">Thỏ</button>
                                <button type="button" class="bk-species-pill" data-set-input="petSpecies" data-set-value="Hamster">Hamster</button>
                            </span>
                        </label>
                        <input id="petSpecies" class="pc-input" type="text" name="species" required maxlength="50"
                               list="speciesSuggestions" placeholder="Chó, Mèo..."
                               value="${not empty editingPet ? fn:escapeXml(editingPet.species) : fn:escapeXml(petDraftSpecies)}" />
                        <datalist id="speciesSuggestions">
                            <option value="Chó"></option>
                            <option value="Mèo"></option>
                            <option value="Thỏ"></option>
                            <option value="Hamster"></option>
                        </datalist>
                    </div>

                    <div class="pc-form-group">
                        <label for="petBreed">Giống thú cưng</label>
                        <input id="petBreed" class="pc-input" type="text" name="breed" maxlength="100"
                               placeholder="Ví dụ: Poodle, Corgi, Mèo Anh Lông Ngắn..."
                               value="${not empty editingPet ? fn:escapeXml(editingPet.breed) : fn:escapeXml(petDraftBreed)}" />
                        <div class="pc-tag-list">
                            <button type="button" class="pc-tag-btn" data-set-input="petBreed" data-set-value="Poodle">Poodle</button>
                            <button type="button" class="pc-tag-btn" data-set-input="petBreed" data-set-value="Corgi">Corgi</button>
                            <button type="button" class="pc-tag-btn" data-set-input="petBreed" data-set-value="Pomeranian">Phốc Sóc</button>
                            <button type="button" class="pc-tag-btn" data-set-input="petBreed" data-set-value="Mèo Anh Lông Ngắn">Mèo ALN</button>
                            <button type="button" class="pc-tag-btn" data-set-input="petBreed" data-set-value="Mèo Ba Tư">Mèo Ba Tư</button>
                        </div>
                    </div>

                    <div class="pc-form-row">
                        <div class="pc-form-group">
                            <label for="petWeight">Cân nặng (kg)</label>
                            <input id="petWeight" class="pc-input" type="number" name="weightKg" step="0.01" min="0.01" max="999.99"
                                   placeholder="Ví dụ: 4.5"
                                   value="${not empty editingPet ? (not empty editingPet.weightKg ? editingPet.weightKg : '') : fn:escapeXml(petDraftWeight)}" />
                        </div>

                        <div class="pc-form-group">
                            <label for="petBirthDate">Ngày sinh</label>
                            <input id="petBirthDate" class="pc-input" type="date" name="birthDate" max="${todayIso}"
                                   value="${not empty editingPet ? editingPet.birthDateIso : fn:escapeXml(petDraftBirthDate)}" />
                        </div>
                    </div>

                    <div class="pc-form-group">
                        <label for="petMedicalNotes">Ghi chú sức khỏe / dị ứng / tính cách</label>
                        <textarea id="petMedicalNotes" class="pc-textarea" name="medicalNotes" maxlength="4000"
                                  placeholder="Ví dụ: Dị ứng sữa tắm mùi nồng, đã tiêm đủ mũi dại &amp; 7 bệnh, hơi nhát người lạ...">${not empty editingPet ? fn:escapeXml(editingPet.medicalNotes) : fn:escapeXml(petDraftNotes)}</textarea>
                        <div class="pc-hint">Thông tin này hiển thị trực tiếp cho chuyên viên khi thực hiện dịch vụ chăm sóc cho bé.</div>
                    </div>

                    <div class="bk-form-footer">
                        <c:if test="${not empty editingPet}">
                            <a href="${pageContext.request.contextPath}/customer/thu-cung" class="pc-btn pc-btn-ghost">Hủy chỉnh sửa</a>
                        </c:if>
                        <button type="submit" class="pc-btn pc-btn-primary" style="flex:1;">
                            <c:choose>
                                <c:when test="${not empty editingPet}">Lưu cập nhật hồ sơ</c:when>
                                <c:otherwise>+ Lưu hồ sơ thú cưng</c:otherwise>
                            </c:choose>
                        </button>
                    </div>
                </form>
            </section>

            <!-- RIGHT: PET ROSTER WITH SEARCH & SPECIES FILTER -->
            <section class="pc-card" data-pc-list-scope>
                <div class="pc-card-head">
                    <div class="bk-head-left">
                        <span class="bk-head-icon" aria-hidden="true">
                            <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"></path>
                                <polyline points="14 2 14 8 20 8"></polyline>
                                <line x1="16" y1="13" x2="8" y2="13"></line>
                                <line x1="16" y1="17" x2="8" y2="17"></line>
                            </svg>
                        </span>
                        <div>
                            <h2>Danh sách bé cưng (${fn:length(pets)})</h2>
                            <p class="bk-head-sub">Chọn nhanh bé để đặt lịch hoặc cập nhật sổ sức khỏe</p>
                        </div>
                    </div>
                    <c:if test="${not empty pets}">
                        <span class="pc-result-counter">Hiển thị <strong data-pc-visible-count>${fn:length(pets)} / ${fn:length(pets)}</strong></span>
                    </c:if>
                </div>

                <c:if test="${not empty pets}">
                    <div class="pc-toolbar-row" style="margin-bottom:16px;">
                        <div class="pc-filter-group">
                            <button type="button" class="pc-chip active" data-pc-client-filter="ALL">Tất cả</button>
                            <button type="button" class="pc-chip" data-pc-client-filter="DOG">Chó</button>
                            <button type="button" class="pc-chip" data-pc-client-filter="CAT">Mèo</button>
                            <c:if test="${petOtherCount != null && petOtherCount > 0}">
                                <button type="button" class="pc-chip" data-pc-client-filter="OTHER">Khác</button>
                            </c:if>
                        </div>
                        <div class="pc-search-wrap" style="max-width:280px;">
                            <span class="pc-search-ico" aria-hidden="true">
                                <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                    <circle cx="11" cy="11" r="8"></circle>
                                    <line x1="21" y1="21" x2="16.65" y2="16.65"></line>
                                </svg>
                            </span>
                            <input type="search" class="pc-search-input" data-pc-search
                                   aria-label="Tìm thú cưng"
                                   placeholder="Tìm tên bé, giống, ghi chú..." />
                            <button type="button" class="pc-search-clear" data-pc-search-clear hidden aria-label="Xóa từ khóa">&times;</button>
                        </div>
                    </div>
                </c:if>

                <c:choose>
                    <c:when test="${empty pets}">
                        <div class="pc-empty-state">
                            <div class="pc-empty-illust" aria-hidden="true">
                                <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                    <circle cx="11" cy="4" r="2"></circle>
                                    <circle cx="18" cy="8" r="2"></circle>
                                    <circle cx="20" cy="16" r="2"></circle>
                                    <path d="M9 10a5 5 0 0 1 5 5v3.5a3.5 3.5 0 0 1-6.84 1.045Q6.52 17.48 4.46 16.84A3.5 3.5 0 0 1 5.5 10Z"></path>
                                </svg>
                            </div>
                            <h3>Chưa có hồ sơ bé cưng nào</h3>
                            <p>Hãy điền tên và loài thú cưng ở biểu mẫu bên trái để tạo hồ sơ đầu tiên và bắt đầu đặt lịch chăm sóc Spa hoặc lưu trú khách sạn.</p>
                        </div>
                    </c:when>

                    <c:otherwise>
                        <div class="pc-empty-state" data-pc-no-match hidden>
                            <h3>Không tìm thấy bé cưng phù hợp</h3>
                            <p>Hãy thử từ khóa khác hoặc chọn bộ lọc "Tất cả".</p>
                        </div>

                        <c:forEach var="pet" items="${pets}">
                            <c:set var="spLower" value="${fn:toLowerCase(pet.species)}" />
                            <c:set var="spCat" value="${fn:contains(spLower, 'chó') || fn:contains(spLower, 'cho') || fn:contains(spLower, 'dog') || fn:contains(spLower, 'cún') ? 'DOG' : (fn:contains(spLower, 'mèo') || fn:contains(spLower, 'meo') || fn:contains(spLower, 'cat') ? 'CAT' : 'OTHER')}" />
                            <article class="pc-pet-card${not empty editingPet && editingPet.petId == pet.petId ? ' is-editing' : ''}"
                                     data-pc-item
                                     data-pc-category="${spCat}">
                                <div class="pc-pet-head">
                                    <div class="pc-pet-ident">
                                        <span class="pc-pet-av-lg" aria-hidden="true">
                                            ${fn:toUpperCase(fn:substring(fn:trim(pet.name), 0, 1))}
                                        </span>
                                        <div>
                                            <div class="pc-appt-title-row">
                                                <h3 style="margin:0;font-size:1.05rem;">${fn:escapeXml(pet.name)}</h3>
                                                <span class="pc-badge pc-badge-primary">${fn:escapeXml(pet.species)}</span>
                                                <c:if test="${not empty pet.ageDisplay}">
                                                    <span class="pc-badge pc-badge-neutral">${pet.ageDisplay}</span>
                                                </c:if>
                                            </div>
                                            <div style="font-size:0.8rem;color:var(--pc-muted);margin-top:3px;">
                                                Mã bé #${pet.petId}
                                                <c:if test="${not empty pet.breed}"> &bull; Giống: <strong>${fn:escapeXml(pet.breed)}</strong></c:if>
                                            </div>
                                        </div>
                                    </div>

                                    <div class="pc-btn-group">
                                        <a href="${pageContext.request.contextPath}/customer/dat-lich?petId=${pet.petId}"
                                           class="pc-btn pc-btn-primary pc-btn-sm">Đặt lịch</a>
                                        <a href="${pageContext.request.contextPath}/customer/thu-cung?editId=${pet.petId}#petFormCard"
                                           class="pc-btn pc-btn-outline pc-btn-sm">Chỉnh sửa</a>
                                        <c:choose>
                                            <c:when test="${pet.appointmentCount == 0}">
                                                <button type="button"
                                                        class="pc-btn pc-btn-danger-outline pc-btn-sm"
                                                        hidden
                                                        data-open-delete-pet
                                                        data-pet-id="${pet.petId}"
                                                        data-pet-name="${fn:escapeXml(pet.name)}">
                                                    Xóa
                                                </button>
                                                <form method="post" action="${pageContext.request.contextPath}/customer/thu-cung" style="display:inline;">
                                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                                    <input type="hidden" name="action" value="delete" />
                                                    <input type="hidden" name="petId" value="${pet.petId}" />
                                                    <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
                                                    <button type="submit" class="pc-btn pc-btn-danger-outline pc-btn-sm">Xóa</button>
                                                </form>
                                            </c:when>
                                            <c:otherwise>
                                                <span class="pc-badge pc-badge-neutral" title="Thú cưng đã có lịch hẹn nên được bảo vệ không thể xóa">
                                                    ${pet.appointmentCount} lịch hẹn
                                                </span>
                                            </c:otherwise>
                                        </c:choose>
                                    </div>
                                </div>

                                <div class="pc-meta-grid">
                                    <div class="pc-meta-item">
                                        <span>Cân nặng</span>
                                        <strong>
                                            <c:choose>
                                                <c:when test="${not empty pet.weightKg}">${pet.weightKg} kg</c:when>
                                                <c:otherwise>Chưa cập nhật</c:otherwise>
                                            </c:choose>
                                        </strong>
                                    </div>
                                    <div class="pc-meta-item">
                                        <span>Ngày sinh</span>
                                        <strong>
                                            <c:choose>
                                                <c:when test="${not empty pet.formattedBirthDate}">${pet.formattedBirthDate}</c:when>
                                                <c:otherwise>Chưa cập nhật</c:otherwise>
                                            </c:choose>
                                        </strong>
                                    </div>
                                    <div class="pc-meta-item">
                                        <span>Lịch sử chăm sóc</span>
                                        <strong>${pet.appointmentCount} lịch hẹn</strong>
                                    </div>
                                    <div class="pc-meta-item">
                                        <span>Ngày mở hồ sơ</span>
                                        <strong>${not empty pet.formattedCreatedAt ? pet.formattedCreatedAt : '—'}</strong>
                                    </div>
                                </div>

                                <c:if test="${not empty pet.medicalNotes}">
                                    <div class="pc-pet-health-box">
                                        <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" style="flex-shrink:0;margin-top:2px;" aria-hidden="true">
                                            <path d="M22 12h-4l-3 9L9 3l-3 9H2"></path>
                                        </svg>
                                        <div>
                                            <strong>Lưu ý sức khỏe &amp; chăm sóc:</strong> ${fn:escapeXml(pet.medicalNotes)}
                                        </div>
                                    </div>
                                </c:if>
                            </article>
                        </c:forEach>
                    </c:otherwise>
                </c:choose>
            </section>
        </div>
    </main>

    <!-- NATIVE MODAL FOR DELETING PET -->
    <dialog id="pcDeletePetDialog" class="pc-dialog" aria-labelledby="pcDeletePetTitle">
        <form method="post" action="${pageContext.request.contextPath}/customer/thu-cung">
            <input type="hidden" name="csrfToken" value="${fn:escapeXml(sessionScope.customerCsrfToken)}" />
            <input type="hidden" name="action" value="delete" />
            <input type="hidden" id="pcDeletePetId" name="petId" value="" />

            <div class="pc-dialog-head">
                <h3 id="pcDeletePetTitle">Xóa hồ sơ thú cưng?</h3>
                <button type="button" class="pc-dialog-close" data-close-dialog aria-label="Đóng hộp thoại">&times;</button>
            </div>

            <div class="pc-dialog-body">
                <p style="margin:0;font-size:0.88rem;color:var(--pc-text-2);line-height:1.55;">
                    Bạn có chắc chắn muốn xóa hồ sơ của bé <strong id="pcDeletePetName" style="color:var(--pc-danger);"></strong> khỏi tài khoản không? Thao tác này không thể hoàn tác.
                </p>
            </div>

            <div class="pc-dialog-foot">
                <button type="button" class="pc-btn pc-btn-ghost pc-btn-sm" data-close-dialog>Giữ lại</button>
                <button type="submit" class="pc-btn pc-btn-danger pc-btn-sm">Xác nhận xóa</button>
            </div>
        </form>
    </dialog>

    <script src="${pageContext.request.contextPath}/assets/js/customer.js?v=3"></script>
    <script src="${pageContext.request.contextPath}/assets/js/notifications.js"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
</body>
</html>
