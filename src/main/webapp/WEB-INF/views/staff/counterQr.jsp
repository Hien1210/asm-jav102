<%@ page import="com.petcare.utils.PublicIds" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<!doctype html>
<html lang="vi">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width,initial-scale=1">
    <title>Thu tiền tại quầy | PetCare</title>
    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/css/staff.css">
    <style>#retry[hidden], #qr[hidden] { display:none }</style>
</head>
<body>
<main class="card" style="max-width:520px;margin:5vh auto;text-align:center;padding:28px">
    <p class="eyebrow">PetCare · Thu tiền tại quầy</p>
    <h1>Lịch hẹn #${PublicIds.code('appointment',appointmentId)}</h1>
    <h2 id="amount"></h2>
    <img id="qr" hidden alt="Mã QR PayOS để quét bằng ứng dụng ngân hàng" style="max-width:100%">
    <p id="timer"></p>
    <p role="status" id="state">Đang kiểm tra thanh toán PayOS…</p>
    <input type="hidden" id="csrf" value="${sessionScope.staffCsrfToken}">
    <button type="button" class="btn btn-primary" id="retry" hidden>Kiểm tra lại</button>
    <p><a href="${pageContext.request.contextPath}/staff/dat-lich-tai-quay">Quay lại quầy</a></p>
    <small>Giữ trang mở để tự xác nhận. Nếu khách đã chuyển tiền, hãy kiểm tra trạng thái trước khi thu lại.</small>
</main>
<script src="${pageContext.request.contextPath}/assets/js/counter-qr.js"></script>
</body>
</html>
