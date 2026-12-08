<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<%@ taglib prefix="fn" uri="jakarta.tags.functions" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Đặt lại mật khẩu — PetCare</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/login.css?v=2" />
</head>
<body>
<main class="login-main">
    <div class="login-card">
        <div class="login-card-top">
            <h1 class="login-title">Đặt lại mật khẩu</h1>
            <p class="login-subtitle">Nhập mã OTP 6 chữ số trong email và mật khẩu mới. Mã có hiệu lực 15 phút.</p>
        </div>
        <c:if test="${not empty successMessage}"><div class="login-alert login-alert-success" role="status">${fn:escapeXml(successMessage)}</div></c:if>
        <c:if test="${not empty errorMessage}"><div class="login-alert login-alert-error" role="alert">${fn:escapeXml(errorMessage)}</div></c:if>
        <form action="${pageContext.request.contextPath}/dat-lai-mat-khau" method="post" class="login-form">
            <div class="form-group">
                <label for="identifier" class="form-label">Email hoặc số điện thoại tài khoản</label>
                <input id="identifier" name="identifier" type="text" class="form-control"
                       value="${fn:escapeXml(identifier)}" autocomplete="username" required />
            </div>
            <div class="form-group">
                <label for="otp" class="form-label">Mã OTP</label>
                <input id="otp" name="otp" type="text" class="form-control" inputmode="numeric"
                       pattern="[0-9]{6}" maxlength="6" autocomplete="one-time-code" required />
            </div>
            <div class="form-group">
                <label for="newPassword" class="form-label">Mật khẩu mới</label>
                <input id="newPassword" name="newPassword" type="password" class="form-control"
                       minlength="8" autocomplete="new-password" required />
            </div>
            <div class="form-group">
                <label for="confirmPassword" class="form-label">Nhập lại mật khẩu mới</label>
                <input id="confirmPassword" name="confirmPassword" type="password" class="form-control"
                       minlength="8" autocomplete="new-password" required />
            </div>
            <button type="submit" class="btn-login-submit">Đặt lại mật khẩu</button>
        </form>
        <div class="register-prompt">
            <a href="${pageContext.request.contextPath}/quen-mat-khau">Yêu cầu mã mới</a>
            <a href="${pageContext.request.contextPath}/login">Quay lại đăng nhập</a>
        </div>
    </div>
</main>
</body>
</html>
