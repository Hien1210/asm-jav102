<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Xác thực email — PetCare</title>
    <link rel="icon" type="image/png" href="${pageContext.request.contextPath}/assets/images/logo.png?v=4" />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Plus+Jakarta+Sans:wght@500;600;700;800&display=swap" rel="stylesheet" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/home.css?v=16" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/login.css?v=3" />
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/loading.css?v=1" />
</head>
<body>
<header class="site-header">
    <div class="header-inner">
        <a href="${pageContext.request.contextPath}/home" class="brand-wrap" aria-label="Pet care — Trang chủ">
            <span class="brand-icon-box">
                <img src="${pageContext.request.contextPath}/assets/images/logo.png?v=4" alt="PetCare Logo" class="brand-logo-img" />
            </span>
        </a>
        <nav class="main-nav" aria-label="Điều hướng chính">
            <a href="${pageContext.request.contextPath}/home">Trang chủ</a>
            <a href="${pageContext.request.contextPath}/branches.jsp">Giới thiệu &amp; Cơ sở</a>
            <a href="${pageContext.request.contextPath}/services.jsp">Bảng giá &amp; Dịch vụ</a>
        </nav>
        <div class="header-auth-actions">
            <a href="${pageContext.request.contextPath}/login" class="btn-login-outline">Đăng nhập</a>
            <a href="${pageContext.request.contextPath}/register" class="btn-register-solid">Đăng ký tài khoản</a>
        </div>
    </div>
</header>

<main class="login-main">
    <div class="login-glow-mint"></div>

    <div class="login-card reset-card">
        <div class="login-card-top">
            <h1 class="login-title">Xác thực email</h1>
            <p class="login-subtitle">Nhập mã OTP 6 chữ số đã gửi tới email đăng ký. Mã có hiệu lực 24 giờ.</p>
        </div>

        <c:if test="${not empty successMessage}">
            <div class="login-alert login-alert-success" role="status">
                <span>${fn:escapeXml(successMessage)}</span>
            </div>
        </c:if>
        <c:if test="${not empty errorMessage}">
            <div class="login-alert login-alert-error" role="alert">
                <span>${fn:escapeXml(errorMessage)}</span>
            </div>
        </c:if>

        <form action="${pageContext.request.contextPath}/xac-thuc-email" method="post" class="login-form"
              data-auth-loading
              data-loading-title="Đang xác thực email..."
              data-loading-sub="Hệ thống đang kiểm tra mã OTP xác thực tài khoản."
              data-loading-btn="Đang xác thực...">
            <div class="form-group">
                <div class="form-label-row">
                    <label for="identifier" class="form-label">Email đăng ký <span class="req">*</span></label>
                </div>
                <div class="input-wrapper">
                    <span class="input-icon-left">
                        <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                            <path d="M4 4h16c1.1 0 2 .9 2 2v12c0 1.1-.9 2-2 2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z" />
                            <polyline points="22,6 12,13 2,6" />
                        </svg>
                    </span>
                    <input id="identifier" name="identifier" type="email" class="form-control"
                           placeholder="email@domain.com"
                           value="${fn:escapeXml(identifier)}" autocomplete="email" required />
                </div>
            </div>

            <div class="form-group">
                <div class="form-label-row">
                    <label for="otp" class="form-label">Mã OTP 6 chữ số <span class="req">*</span></label>
                    <span class="form-label-hint">Tối đa 5 lần nhập sai</span>
                </div>
                <input id="otp" name="otp" type="text" class="form-control otp-input" inputmode="numeric"
                       pattern="[0-9]{6}" maxlength="6" placeholder="000000" autocomplete="one-time-code" required />
            </div>

            <button type="submit" class="btn-login-submit">
                <span>Xác thực email</span>
                <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4">
                    <line x1="5" y1="12" x2="19" y2="12" />
                    <polyline points="12 5 19 12 12 19" />
                </svg>
            </button>
        </form>

        <form action="${pageContext.request.contextPath}/xac-thuc-email" method="post"
              data-auth-loading
              data-loading-title="Đang gửi lại mã OTP..."
              data-loading-sub="Hệ thống đang gửi mã OTP mới tới hộp thư của bạn."
              data-loading-btn="Đang gửi lại...">
            <input type="hidden" name="identifier" value="${fn:escapeXml(identifier)}" />
            <input type="hidden" name="action" value="resend" />
            <button type="submit" class="btn-secondary-outline">Gửi lại mã OTP</button>
        </form>

        <div class="login-divider"></div>

        <div class="register-prompt">
            <a href="${pageContext.request.contextPath}/login">Quay lại đăng nhập</a>
        </div>
    </div>
</main>

<footer class="site-footer">
    <div class="container">
        <div class="footer-bottom" style="border-top:none;padding-top:0;">
            <span>&copy; 2026 Pet care Pet Grooming &amp; Spa Salon. Toàn bộ quyền được bảo lưu.</span>
            <span class="footer-verified">&#10003; Chứng nhận Salon Grooming Chuyên Nghiệp Việt Nam</span>
        </div>
    </div>
</footer>
<script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1"></script>
</body>
</html>
