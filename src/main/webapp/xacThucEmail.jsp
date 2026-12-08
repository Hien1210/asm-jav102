<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Xác thực email — PetCare</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/login.css?v=2" />
</head>
<body>
<main class="login-main">
    <div class="login-card">
        <div class="login-card-top">
            <h1 class="login-title">Xác thực email</h1>
            <p class="login-subtitle">Nhập mã OTP 6 chữ số đã gửi tới email đăng ký. Mã có hiệu lực 24 giờ.</p>
        </div>
        <c:if test="${not empty successMessage}"><div class="login-alert login-alert-success" role="status">${fn:escapeXml(successMessage)}</div></c:if>
        <c:if test="${not empty errorMessage}"><div class="login-alert login-alert-error" role="alert">${fn:escapeXml(errorMessage)}</div></c:if>
        <form action="${pageContext.request.contextPath}/xac-thuc-email" method="post" class="login-form">
            <div class="form-group">
                <label for="identifier" class="form-label">Email đăng ký</label>
                <input id="identifier" name="identifier" type="email" class="form-control"
                       value="${fn:escapeXml(identifier)}" autocomplete="email" required />
            </div>
            <div class="form-group">
                <label for="otp" class="form-label">Mã OTP</label>
                <input id="otp" name="otp" type="text" class="form-control" inputmode="numeric"
                       pattern="[0-9]{6}" maxlength="6" autocomplete="one-time-code" required />
            </div>
            <button type="submit" class="btn-login-submit">Xác thực email</button>
        </form>
        <form action="${pageContext.request.contextPath}/xac-thuc-email" method="post">
            <input type="hidden" name="identifier" value="${fn:escapeXml(identifier)}" />
            <input type="hidden" name="action" value="resend" />
            <button type="submit" class="btn-login-submit">Gửi lại mã OTP</button>
        </form>
        <div class="register-prompt"><a href="${pageContext.request.contextPath}/login">Quay lại đăng nhập</a></div>
    </div>
</main>
</body>
</html>
