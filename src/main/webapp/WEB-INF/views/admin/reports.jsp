<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<fmt:setLocale value="vi_VN"/><c:set var="adminPage" value="bao-cao"/><c:set var="adminTitle" value="Báo cáo hệ thống"/>
<!doctype html><html lang="vi"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Báo cáo hệ thống | PetCare</title><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/admin.css?v=20261215c"><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/workspace.css?v=20261128-popup1"><link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1">
</head><body data-skeleton-variant="workspace" data-skeleton-entry>
<%@ include file="shell-start.jspf" %>
<main id="main-content">
    <div class="page-heading"><div><p class="eyebrow">TỔNG QUAN HOẠT ĐỘNG</p><h1>Báo cáo hệ thống</h1><p class="sub">Theo dõi lịch hẹn và dòng tiền đã xác nhận theo kỳ.</p></div><c:if test="${not empty report}"><div style="display:flex;gap:8px;flex-wrap:wrap"><c:url var="excelUrl" value="/admin/bao-cao"><c:param name="from" value="${fromDate}"/><c:param name="to" value="${toDate}"/><c:param name="format" value="xlsx"/></c:url><a class="button" data-no-skeleton href="${fn:escapeXml(excelUrl)}">Xuất Excel</a><c:url var="csvUrl" value="/admin/bao-cao"><c:param name="from" value="${fromDate}"/><c:param name="to" value="${toDate}"/><c:param name="format" value="csv"/></c:url><a class="button" data-no-skeleton href="${fn:escapeXml(csvUrl)}">Xuất CSV</a></div></c:if></div>
    <c:if test="${not empty errorMessage}"><p class="alert error" role="alert"><c:out value="${errorMessage}"/></p></c:if>
    <section class="card"><div class="card-body"><%@ include file="operations-filters.jspf" %><p class="form-hint">Số lịch/khách/thú cưng mới theo ngày tạo. Thu và hoàn tiền theo ngày xác nhận thanh toán, gồm trọn ngày cuối kỳ. Tối đa 366 ngày.</p></div></section>
    <c:if test="${not empty report}">
        <div class="report-metrics">
            <div class="overview-card"><div><small>Tiền đã thu</small><strong><fmt:formatNumber value="${report.charges}" maxFractionDigits="2"/> <small>đ</small></strong></div></div>
            <div class="overview-card"><div><small>Tiền đã hoàn</small><strong><fmt:formatNumber value="${report.refunds}" maxFractionDigits="2"/> <small>đ</small></strong></div></div>
            <div class="overview-card secondary-card"><div><small>Thực thu = thu − hoàn</small><strong><fmt:formatNumber value="${report.net}" maxFractionDigits="2"/> đ</strong></div></div>
            <div class="overview-card"><div><small>Lịch tạo trong kỳ</small><strong>${report.appointments}</strong></div></div>
        </div>
        <p class="report-caption">Trong số lịch tạo kỳ này: <strong>${report.completed}</strong> lịch hoàn thành · <strong>${report.customers}</strong> khách hàng mới · <strong>${report.pets}</strong> hồ sơ thú cưng mới. Giao dịch chờ xác nhận/thất bại không tính vào tiền đã thu.</p>
        <section class="card">
            <div class="card-heading"><h2>Thống kê nâng cao</h2>
                <span class="section-description">${fn:length(report.days)} ngày · Tỷ lệ tính trên ${report.published} lịch không phải bản nháp</span>
            </div>
            <div class="card-body report-metrics">
                <div class="overview-card"><div><small>Thực thu bình quân/ngày</small>
                    <strong><fmt:formatNumber value="${report.dailyAverage}" maxFractionDigits="2"/> đ</strong></div></div>
                <div class="overview-card"><div><small>Đã hoàn thành</small>
                    <strong><c:choose><c:when test="${report.published gt 0}"><fmt:formatNumber value="${report.completionRate}"/>%</c:when><c:otherwise>—</c:otherwise></c:choose></strong></div></div>
                <div class="overview-card"><div><small>Hủy hoặc vắng mặt</small>
                    <strong><c:choose><c:when test="${report.published gt 0}"><fmt:formatNumber value="${report.lossRate}"/>%</c:when><c:otherwise>—</c:otherwise></c:choose></strong></div></div>
                <div class="overview-card"><div><small>Ngày tạo nhiều lịch nhất</small>
                    <c:choose><c:when test="${not empty report.peakDay}"><strong>${report.peakDay.appointments} lịch</strong><small>${report.peakDay.day}</small></c:when><c:otherwise><strong>—</strong></c:otherwise></c:choose>
                </div></div>
            </div>
        </section>
        <section class="card">
            <div class="card-heading"><h2>So sánh với kỳ trước</h2>
                <span class="section-description"><c:if test="${not empty previous}">${previousFrom} đến ${previousTo}</c:if></span>
            </div>
            <div class="card-body">
            <c:choose>
            <c:when test="${not empty previous}">
                <div class="compare-legend"><span><span class="dot" style="background:var(--green)"></span>Kỳ này</span><span><span class="dot" style="background:#c7d0c9"></span>Kỳ trước</span></div>
                <div class="compare-grid">
                <c:forEach var="metric" items="net,charges,refunds" varStatus="row">
                    <c:set var="label" value="${row.index==0?'Thực thu (đ)':(row.index==1?'Tiền thu (đ)':'Hoàn tiền (đ)')}"/>
                    <c:set var="cur" value="${report[metric]}"/><c:set var="prev" value="${previous[metric]}"/>
                    <c:set var="curAbs" value="${cur lt 0 ? (0 - cur) : cur}"/><c:set var="prevAbs" value="${prev lt 0 ? (0 - prev) : prev}"/>
                    <c:set var="mx" value="${curAbs gt prevAbs ? curAbs : prevAbs}"/>
                    <c:set var="pctCur" value="${mx gt 0 ? (curAbs * 100.0 / mx) : 0}"/>
                    <c:set var="pctPrev" value="${mx gt 0 ? (prevAbs * 100.0 / mx) : 0}"/>
                    <c:set var="delta" value="${cur - prev}"/>
                    <c:set var="isRefund" value="${row.index==2}"/>
                    <c:set var="deltaClass" value="${delta eq 0 ? '' : (isRefund ? (delta gt 0 ? 'down' : 'up') : (delta gt 0 ? 'up' : 'down'))}"/>
                    <fmt:formatNumber value="${cur}" maxFractionDigits="2" var="curFmt"/>
                    <fmt:formatNumber value="${prev}" maxFractionDigits="2" var="prevFmt"/>
                    <fmt:formatNumber value="${delta}" maxFractionDigits="2" var="deltaFmt"/>
                    <div class="compare-card">
                        <h3>${label}</h3>
                        <div class="compare-columns">
                            <div class="compare-col-item chart-hit" tabindex="0" role="button" data-label="${fn:escapeXml(label)} - Kỳ này" data-value="${curFmt} đ"><span class="compare-col-value">${curFmt}</span><div class="compare-col-track"><div class="compare-col-bar current" style="--h:${pctCur}%"></div></div><span class="compare-col-tag">Kỳ này</span></div>
                            <div class="compare-col-item chart-hit" tabindex="0" role="button" data-label="${fn:escapeXml(label)} - Kỳ trước" data-value="${prevFmt} đ"><span class="compare-col-value">${prevFmt}</span><div class="compare-col-track"><div class="compare-col-bar previous" style="--h:${pctPrev}%"></div></div><span class="compare-col-tag">Kỳ trước</span></div>
                        </div>
                        <p class="compare-delta ${deltaClass}">${delta gt 0 ? '+' : ''}${deltaFmt}</p>
                    </div>
                </c:forEach>
                <c:forEach var="metric" items="appointments,completed,customers,pets" varStatus="row">
                    <c:set var="label" value="${row.index==0?'Lịch tạo':(row.index==1?'Lịch hoàn thành':(row.index==2?'Khách mới':'Thú cưng mới'))}"/>
                    <c:set var="cur" value="${report[metric]}"/><c:set var="prev" value="${previous[metric]}"/>
                    <c:set var="mx" value="${cur gt prev ? cur : prev}"/>
                    <c:set var="pctCur" value="${mx gt 0 ? (cur * 100.0 / mx) : 0}"/>
                    <c:set var="pctPrev" value="${mx gt 0 ? (prev * 100.0 / mx) : 0}"/>
                    <c:set var="delta" value="${cur - prev}"/>
                    <c:set var="deltaClass" value="${delta eq 0 ? '' : (delta gt 0 ? 'up' : 'down')}"/>
                    <div class="compare-card">
                        <h3>${label}</h3>
                        <div class="compare-columns">
                            <div class="compare-col-item chart-hit" tabindex="0" role="button" data-label="${fn:escapeXml(label)} - Kỳ này" data-value="${cur}"><span class="compare-col-value">${cur}</span><div class="compare-col-track"><div class="compare-col-bar current" style="--h:${pctCur}%"></div></div><span class="compare-col-tag">Kỳ này</span></div>
                            <div class="compare-col-item chart-hit" tabindex="0" role="button" data-label="${fn:escapeXml(label)} - Kỳ trước" data-value="${prev}"><span class="compare-col-value">${prev}</span><div class="compare-col-track"><div class="compare-col-bar previous" style="--h:${pctPrev}%"></div></div><span class="compare-col-tag">Kỳ trước</span></div>
                        </div>
                        <p class="compare-delta ${deltaClass}">${delta gt 0 ? '+' : ''}${delta}</p>
                    </div>
                </c:forEach>
                </div>
            </c:when>
            <c:otherwise><p class="empty-state">Không có dữ liệu kỳ trước để so sánh.</p></c:otherwise>
            </c:choose>
            </div>
        </section>
        <section class="card"><div class="card-heading"><h2>Thực thu theo ${report.monthly ? 'tháng' : 'ngày'}</h2><span class="section-description">Cột xanh là thực thu dương, cột đỏ là âm · Di chuột vào cột để xem số tiền</span></div><div class="card-body">
            <div class="diverging-chart">
            <c:forEach var="day" items="${report.trend}">
                <fmt:formatNumber value="${day.net}" maxFractionDigits="2" var="dayNetFmt"/>
                <c:set var="dayLabelText" value="${report.monthly ? fn:substring(day.day, 0, 7) : day.day}"/>
                <div class="diverging-col chart-hit" tabindex="0" role="button" data-label="${dayLabelText}" data-value="${dayNetFmt} đ" <c:if test="${!report.monthly}">data-day="${day.day}"</c:if>>
                    <div class="diverging-zone-pos"><c:if test="${day.net.signum() >= 0}"><div class="diverging-bar" style="--h:${day.barPercent}%"></div></c:if></div>
                    <div class="diverging-baseline"></div>
                    <div class="diverging-zone-neg"><c:if test="${day.net.signum() < 0}"><div class="diverging-bar negative" style="--h:${day.barPercent}%"></div></c:if></div>
                    <span class="diverging-label">${dayLabelText}</span>
                </div>
            </c:forEach>
            </div>
        </div></section>
        <section class="card"><div class="card-heading"><h2>Trạng thái lịch tạo trong kỳ</h2></div><div class="card-body">
        <c:choose>
        <c:when test="${report.appointments gt 0}">
            <c:set var="circumference" value="376.99"/>
            <c:set var="cum" value="0"/>
            <div class="donut-wrap">
                <svg class="donut-svg" viewBox="0 0 160 160" width="180" height="180" role="img" aria-label="Tỷ lệ trạng thái lịch hẹn trong kỳ">
                    <circle cx="80" cy="80" r="60" class="donut-track"/>
                    <g transform="rotate(-90 80 80)">
                    <c:forEach var="state" items="${statusLabels}" varStatus="st">
                        <c:set var="cnt" value="${empty report.statuses[state.key] ? 0 : report.statuses[state.key]}"/>
                        <c:if test="${cnt gt 0}">
                            <c:set var="pct" value="${cnt * 100.0 / report.appointments}"/>
                            <c:set var="dash" value="${pct / 100.0 * circumference}"/>
                            <fmt:formatNumber value="${pct}" maxFractionDigits="1" var="pctFmt"/>
                            <circle cx="80" cy="80" r="60" class="status-color-${st.index+1} chart-hit" tabindex="0" role="button" data-kind="status" data-status-index="${st.index+1}" data-label="${fn:escapeXml(state.value)}" data-value="${cnt} lịch" data-pct="${pctFmt}" stroke-dasharray="${dash} ${circumference - dash}" stroke-dashoffset="${0 - cum}"/>
                            <c:set var="cum" value="${cum + dash}"/>
                        </c:if>
                    </c:forEach>
                    </g>
                    <text x="80" y="76" text-anchor="middle" class="donut-center-label">${report.appointments}</text>
                    <text x="80" y="92" text-anchor="middle" class="donut-center-sub">lịch</text>
                </svg>
                <div class="donut-legend">
                <c:forEach var="state" items="${statusLabels}" varStatus="st">
                    <c:set var="cnt" value="${empty report.statuses[state.key] ? 0 : report.statuses[state.key]}"/>
                    <c:set var="pct" value="${report.appointments gt 0 ? (cnt * 100.0 / report.appointments) : 0}"/>
                    <fmt:formatNumber value="${pct}" maxFractionDigits="1" var="pctFmt"/>
                    <div class="donut-legend-row chart-hit" tabindex="0" role="button" data-kind="status" data-status-index="${st.index+1}" data-label="${fn:escapeXml(state.value)}" data-value="${cnt} lịch" data-pct="${pctFmt}"><span class="dot status-color-${st.index+1}"></span><span class="donut-legend-label"><c:out value="${state.value}"/></span><span class="donut-legend-value">${cnt}</span></div>
                </c:forEach>
                </div>
            </div>
        </c:when>
        <c:otherwise><p class="empty-state">Chưa có lịch trong kỳ.</p></c:otherwise>
        </c:choose>
        </div></section>
        <section class="card"><div class="card-heading"><h2>Dịch vụ được đặt nhiều</h2><span class="section-description">Không gồm lịch nháp/hủy/vắng mặt</span></div><div class="card-body">
        <c:choose>
        <c:when test="${not empty report.services}">
            <div class="column-chart">
            <c:forEach var="service" items="${report.services}">
                <c:set var="pct" value="${report.maxServiceUses gt 0 ? (service.uses * 100.0 / report.maxServiceUses) : 0}"/>
                <fmt:formatNumber value="${pct}" maxFractionDigits="0" var="pctFmt"/>
                <div class="column-item chart-hit" tabindex="0" role="button" data-label="${fn:escapeXml(service.name)}" data-value="${service.uses} lượt" data-pct="${pctFmt}">
                    <span class="column-value">${service.uses}</span>
                    <div class="column-track"><div class="column-bar" style="--h:${pct}%"></div></div>
                    <span class="column-label"><c:out value="${service.name}"/></span>
                </div>
            </c:forEach>
            </div>
        </c:when>
        <c:otherwise><p class="empty-state">Chưa có lượt dịch vụ trong kỳ.</p></c:otherwise>
        </c:choose>
        </div></section>
        <section class="card"><div class="card-heading"><h2>Chi tiết theo ngày</h2><span class="section-description">Dữ liệu dùng cho CSV</span></div><div class="table-scroll report-table" tabindex="0" role="region" aria-label="Báo cáo theo ngày"><table><thead><tr><th scope="col">Ngày</th><th scope="col">Lịch tạo</th><th scope="col">Tiền thu</th><th scope="col">Hoàn tiền</th><th scope="col">Thực thu</th></tr></thead><tbody><c:forEach var="day" items="${report.days}"><tr id="day-row-${day.day}"><td><c:out value="${day.day}"/></td><td>${day.appointments}</td><td class="numeric-cell"><fmt:formatNumber value="${day.charges}" maxFractionDigits="2"/> đ</td><td class="numeric-cell"><fmt:formatNumber value="${day.refunds}" maxFractionDigits="2"/> đ</td><td class="numeric-cell"><fmt:formatNumber value="${day.net}" maxFractionDigits="2"/> đ</td></tr></c:forEach></tbody></table></div></section>
    </c:if>
</main><%@ include file="shell-end.jspf" %>
<script src="${pageContext.request.contextPath}/assets/js/report-charts.js?v=20261215b" defer></script>
<script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1" defer></script>
</body></html>
