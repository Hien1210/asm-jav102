<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!DOCTYPE html>
<html lang="vi">

<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Reset mật khẩu qua Email OTP — PetCare</title>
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
                <a href="${pageContext.request.contextPath}/home#quy-trinh-section">Quy trình chăm sóc</a>
                <a href="${pageContext.request.contextPath}/home#quyen-loi-section">Tra cứu &amp; Hướng dẫn</a>
            </nav>

            <div class="header-auth-actions">
                <c:choose>
                    <c:when test="${isLoggedIn}">
                        <a href="${pageContext.request.contextPath}/profile" class="btn-login-outline">Quay lại Hồ sơ</a>
                    </c:when>
                    <c:otherwise>
                        <a href="${pageContext.request.contextPath}/login" class="btn-login-outline">Đăng nhập</a>
                        <a href="${pageContext.request.contextPath}/register" class="btn-register-solid">Đăng ký tài khoản</a>
                    </c:otherwise>
                </c:choose>
            </div>
        </div>
    </header>

    <main class="login-main">
        <div class="login-glow-mint"></div>

        <div class="login-card reset-card">
            <div class="reset-stepper" aria-label="Tiến trình đặt lại mật khẩu">
                <div class="reset-step ${step == 'email' ? 'is-active' : 'is-done'}">
                    <span class="reset-step-num">${step == 'email' ? '1' : '✓'}</span>
                    <span>Nhập Email</span>
                </div>
                <div class="reset-step ${step == 'otp' ? 'is-active' : (step == 'password' ? 'is-done' : '')}">
                    <span class="reset-step-num">${step == 'password' ? '✓' : '2'}</span>
                    <span>Nhập mã OTP</span>
                </div>
                <div class="reset-step ${step == 'password' ? 'is-active' : ''}">
                    <span class="reset-step-num">3</span>
                    <span>Mật khẩu mới</span>
                </div>
            </div>

            <div class="login-card-top">
                <c:choose>
                    <c:when test="${step == 'otp'}">
                        <h1 class="login-title">Xác nhận mã OTP</h1>
                        <p class="login-subtitle">
                            Nhập mã OTP 6 chữ số đã được gửi tới hộp thư của bạn. Mã có hiệu lực trong 15 phút.
                        </p>
                    </c:when>
                    <c:when test="${step == 'password'}">
                        <h1 class="login-title">Tạo mật khẩu mới</h1>
                        <p class="login-subtitle">
                            Mã OTP đã được xác thực. Hãy đặt mật khẩu mới (tối thiểu 8 ký tự) cho tài khoản của bạn.
                        </p>
                    </c:when>
                    <c:otherwise>
                        <h1 class="login-title">Reset mật khẩu</h1>
                        <p class="login-subtitle">
                            Nhập địa chỉ email đã đăng ký tài khoản PetCare. Chúng tôi sẽ gửi mã OTP 6 chữ số về email của bạn.
                        </p>
                    </c:otherwise>
                </c:choose>
            </div>

            <c:if test="${not empty successMessage}">
                <div class="login-alert login-alert-success" role="status">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                        <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" />
                        <polyline points="22 4 12 14.01 9 11.01" />
                    </svg>
                    <span>${fn:escapeXml(successMessage)}</span>
                </div>
            </c:if>

            <c:if test="${not empty errorMessage}">
                <div class="login-alert login-alert-error" role="alert">
                    <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                        <circle cx="12" cy="12" r="10" />
                        <line x1="12" y1="8" x2="12" y2="12" />
                        <line x1="12" y1="16" x2="12.01" y2="16" />
                    </svg>
                    <span>${fn:escapeXml(errorMessage)}</span>
                </div>
            </c:if>

            <c:choose>
                <c:when test="${step == 'otp'}">
                    <div class="reset-email-chip">
                        <span class="reset-email-chip-info">
                            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                <path d="M4 4h16c1.1 0 2 .9 2 2v12c0 1.1-.9 2-2 2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z" />
                                <polyline points="22,6 12,13 2,6" />
                            </svg>
                            <span>Email nhận mã: <strong>${fn:escapeXml(email)}</strong></span>
                        </span>
                        <form action="${pageContext.request.contextPath}/reset-mat-khau" method="post" style="margin:0;">
                            <input type="hidden" name="action" value="changeEmail" />
                            <button type="submit" class="reset-change-email-btn">Đổi email</button>
                        </form>
                    </div>

                    <form action="${pageContext.request.contextPath}/reset-mat-khau" method="post" class="login-form"
                          data-auth-loading
                          data-loading-title="Đang xác thực mã OTP..."
                          data-loading-sub="Hệ thống đang kiểm tra mã OTP 6 chữ số của bạn."
                          data-loading-btn="Đang xác nhận...">
                        <input type="hidden" name="action" value="verifyOtp" />
                        <input type="hidden" name="email" value="${fn:escapeXml(email)}" />

                        <div class="form-group">
                            <div class="form-label-row">
                                <label for="otp" class="form-label">Mã OTP 6 chữ số <span class="req">*</span></label>
                                <span class="form-label-hint">Tối đa 5 lần nhập sai</span>
                            </div>
                            <input type="text" id="otp" name="otp" class="form-control otp-input"
                                   inputmode="numeric" pattern="[0-9]{6}" maxlength="6"
                                   placeholder="000000" autocomplete="one-time-code" required autofocus />
                        </div>

                        <button type="submit" class="btn-login-submit">
                            <span>Xác nhận mã OTP</span>
                            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4">
                                <line x1="5" y1="12" x2="19" y2="12" />
                                <polyline points="12 5 19 12 12 19" />
                            </svg>
                        </button>
                    </form>

                    <form action="${pageContext.request.contextPath}/reset-mat-khau" method="post"
                          data-auth-loading
                          data-loading-title="Đang gửi lại mã OTP..."
                          data-loading-sub="Hệ thống đang gửi mã OTP mới tới email của bạn."
                          data-loading-btn="Đang gửi lại...">
                        <input type="hidden" name="action" value="resendOtp" />
                        <input type="hidden" name="email" value="${fn:escapeXml(email)}" />
                        <button type="submit" class="btn-secondary-outline">
                            <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                <polyline points="23 4 23 10 17 10" />
                                <path d="M20.49 15a9 9 0 1 1-2.12-9.36L23 10" />
                            </svg>
                            <span>Gửi lại mã OTP</span>
                        </button>
                    </form>
                </c:when>

                <c:when test="${step == 'password'}">
                    <div class="reset-email-chip">
                        <span class="reset-email-chip-info">
                            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                                <path d="M22 11.08V12a10 10 0 1 1-5.93-9.14" />
                                <polyline points="22 4 12 14.01 9 11.01" />
                            </svg>
                            <span>Đã xác thực OTP cho: <strong>${fn:escapeXml(email)}</strong></span>
                        </span>
                    </div>

                    <form action="${pageContext.request.contextPath}/reset-mat-khau" method="post" class="login-form" id="resetPasswordForm"
                          data-auth-loading
                          data-loading-title="Đang cập nhật mật khẩu..."
                          data-loading-sub="Hệ thống đang mã hóa BCrypt và lưu mật khẩu mới cho bạn."
                          data-loading-btn="Đang đặt lại mật khẩu...">
                        <input type="hidden" name="action" value="resetPassword" />

                        <div class="form-group">
                            <div class="form-label-row">
                                <label for="newPassword" class="form-label">Mật khẩu mới <span class="req">*</span></label>
                                <span class="form-label-hint">Tối thiểu 8 ký tự</span>
                            </div>
                            <div class="input-wrapper">
                                <span class="input-icon-left">
                                    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                        <rect x="3" y="11" width="18" height="11" rx="2" ry="2" />
                                        <path d="M7 11V7a5 5 0 0 1 10 0v4" />
                                    </svg>
                                </span>
                                <input type="password" id="newPassword" name="newPassword"
                                       class="form-control has-pw-toggle" minlength="8"
                                       placeholder="Nhập mật khẩu mới" autocomplete="new-password" required autofocus />
                                <button type="button" class="pw-toggle-btn" aria-label="Hiện mật khẩu" title="Hiện mật khẩu" aria-pressed="false">
                                    <svg class="icon-eye" width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                        <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                                        <circle cx="12" cy="12" r="3" />
                                    </svg>
                                    <svg class="icon-eye-off" width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                        <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24" />
                                        <line x1="1" y1="1" x2="23" y2="23" />
                                    </svg>
                                </button>
                            </div>
                        </div>

                        <div class="form-group">
                            <div class="form-label-row">
                                <label for="confirmPassword" class="form-label">Nhập lại mật khẩu mới <span class="req">*</span></label>
                                <span class="form-label-hint" id="resetPwMatchLabel" aria-live="polite"></span>
                            </div>
                            <div class="input-wrapper">
                                <span class="input-icon-left">
                                    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                        <polyline points="20 6 9 17 4 12" />
                                    </svg>
                                </span>
                                <input type="password" id="confirmPassword" name="confirmPassword"
                                       class="form-control has-pw-toggle" minlength="8"
                                       placeholder="Xác nhận mật khẩu mới" autocomplete="new-password" required />
                                <button type="button" class="pw-toggle-btn" aria-label="Hiện mật khẩu" title="Hiện mật khẩu" aria-pressed="false">
                                    <svg class="icon-eye" width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                        <path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z" />
                                        <circle cx="12" cy="12" r="3" />
                                    </svg>
                                    <svg class="icon-eye-off" width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                                        <path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24" />
                                        <line x1="1" y1="1" x2="23" y2="23" />
                                    </svg>
                                </button>
                            </div>
                        </div>

                        <div class="reset-pw-meter" aria-live="polite">
                            <div class="reset-pw-meter-top">
                                <span>Độ mạnh mật khẩu</span>
                                <span id="resetPwStrengthLabel">Chưa nhập</span>
                            </div>
                            <div class="reset-pw-bars">
                                <span class="reset-pw-seg"></span>
                                <span class="reset-pw-seg"></span>
                                <span class="reset-pw-seg"></span>
                                <span class="reset-pw-seg"></span>
                            </div>
                            <div class="reset-pw-rules">
                                <span class="reset-pw-rule" data-r="len">&#10003; Từ 8 ký tự</span>
                                <span class="reset-pw-rule" data-r="case">&#10003; Chữ hoa &amp; thường</span>
                                <span class="reset-pw-rule" data-r="num">&#10003; Có chữ số</span>
                                <span class="reset-pw-rule" data-r="sym">&#10003; Ký tự đặc biệt</span>
                            </div>
                        </div>

                        <button type="submit" class="btn-login-submit">
                            <span>Xác nhận đặt lại mật khẩu</span>
                            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4">
                                <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" />
                                <polyline points="9 12 11 14 15 10" />
                            </svg>
                        </button>
                    </form>
                </c:when>

                <c:otherwise>
                    <form action="${pageContext.request.contextPath}/reset-mat-khau" method="post" class="login-form"
                          data-auth-loading
                          data-loading-title="Đang gửi mã OTP..."
                          data-loading-sub="Hệ thống đang tạo và gửi mã OTP 6 chữ số về email của bạn."
                          data-loading-btn="Đang gửi mã OTP...">
                        <input type="hidden" name="action" value="sendOtp" />

                        <div class="form-group">
                            <div class="form-label-row">
                                <label for="email" class="form-label">Email tài khoản <span class="req">*</span></label>
                                <c:if test="${isLoggedIn}">
                                    <span class="form-label-hint">Khớp email đăng ký của bạn</span>
                                </c:if>
                            </div>
                            <div class="input-wrapper">
                                <span class="input-icon-left">
                                    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1">
                                        <path d="M4 4h16c1.1 0 2 .9 2 2v12c0 1.1-.9 2-2 2H4c-1.1 0-2-.9-2-2V6c0-1.1.9-2 2-2z" />
                                        <polyline points="22,6 12,13 2,6" />
                                    </svg>
                                </span>
                                <input type="email" id="email" name="email" class="form-control"
                                       placeholder="Ví dụ: petcare@gmail.com"
                                       value="${fn:escapeXml(email)}" required autocomplete="email" autofocus />
                            </div>
                        </div>

                        <button type="submit" class="btn-login-submit">
                            <span>Gửi mã OTP về email</span>
                            <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4">
                                <line x1="5" y1="12" x2="19" y2="12" />
                                <polyline points="12 5 19 12 12 19" />
                            </svg>
                        </button>
                    </form>
                </c:otherwise>
            </c:choose>

            <div class="login-divider"></div>

            <div class="register-prompt">
                <c:choose>
                    <c:when test="${isLoggedIn}">
                        <a href="${pageContext.request.contextPath}/profile">
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6">
                                <polyline points="15 18 9 12 15 6" />
                            </svg>
                            Quay lại hồ sơ cá nhân
                        </a>
                    </c:when>
                    <c:otherwise>
                        <a href="${pageContext.request.contextPath}/login">
                            <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6">
                                <polyline points="15 18 9 12 15 6" />
                            </svg>
                            Quay lại đăng nhập
                        </a>
                    </c:otherwise>
                </c:choose>
            </div>
        </div>

        <div class="security-note">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2">
                <path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z" />
                <polyline points="9 12 11 14 15 10" />
            </svg>
            <span>Mã OTP 6 chữ số &bull; Hiệu lực 15 phút &bull; Băm SHA-256 &amp; BCrypt</span>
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

    <script src="${pageContext.request.contextPath}/assets/js/pw-toggle.js?v=1"></script>
    <script src="${pageContext.request.contextPath}/assets/js/loading.js?v=1"></script>
    <script>
        (function () {
            var otpInput = document.getElementById("otp");
            if (otpInput) {
                otpInput.addEventListener("input", function () {
                    this.value = this.value.replace(/\D+/g, "").slice(0, 6);
                });
            }

            var pw = document.getElementById("newPassword");
            var cf = document.getElementById("confirmPassword");
            var segs = document.querySelectorAll(".reset-pw-seg");
            var lbl = document.getElementById("resetPwStrengthLabel");
            var matchLbl = document.getElementById("resetPwMatchLabel");
            if (!pw) return;

            function refresh() {
                var v = pw.value || "";
                var checks = {
                    len: v.length >= 8,
                    case: /[A-Z]/.test(v) && /[a-z]/.test(v),
                    num: /[0-9]/.test(v),
                    sym: /[^A-Za-z0-9]/.test(v)
                };
                Object.keys(checks).forEach(function (k) {
                    var el = document.querySelector('.reset-pw-rule[data-r="' + k + '"]');
                    if (el) el.classList.toggle("is-met", checks[k]);
                });
                var score = 0;
                if (v.length > 0) {
                    if (checks.len) score++;
                    if (checks.case) score++;
                    if (checks.num) score++;
                    if (checks.sym) score++;
                    score = Math.max(1, score);
                }
                var colors = ["#e2e8f0", "#ef4444", "#f59e0b", "#10b981", "#075c45"];
                var labels = ["Chưa nhập", "Yếu (cần tối thiểu 8 ký tự)", "Trung bình", "Khá mạnh", "Rất mạnh"];
                segs.forEach(function (s, idx) {
                    s.style.background = idx < score ? colors[score] : "#e2e8f0";
                });
                if (lbl) {
                    lbl.textContent = labels[score];
                    lbl.style.color = score > 0 ? colors[score] : "#607080";
                }
                if (cf && matchLbl) {
                    if (!cf.value) {
                        matchLbl.textContent = "";
                    } else if (cf.value === v) {
                        matchLbl.textContent = "✓ Khớp mật khẩu";
                        matchLbl.style.color = "#075C45";
                    } else {
                        matchLbl.textContent = "Chưa khớp";
                        matchLbl.style.color = "#DC2626";
                    }
                }
            }

            pw.addEventListener("input", refresh);
            if (cf) cf.addEventListener("input", refresh);
        })();
    </script>
</body>

</html>
