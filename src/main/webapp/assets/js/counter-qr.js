(() => {
    const qr = document.getElementById('qr');
    const state = document.getElementById('state');
    const retry = document.getElementById('retry');
    const timer = document.getElementById('timer');
    let expires = 0;
    function tick() {
        if (!expires) return;
        const left = Math.max(0, Math.ceil(expires - Date.now() / 1000));
        timer.textContent = left ? 'Mã còn hiệu lực ' + left + ' giây' : 'Đang kiểm tra trạng thái cuối với PayOS…';
        if (!left) qr.hidden = true;
    }
    function stop() {
        expires = 0;
        qr.hidden = true;
        timer.textContent = '';
    }
    async function check(action) {
        retry.hidden = true;
        try {
            const response = await fetch(location.pathname + location.search, {
                method: 'POST',
                redirect: 'manual',
                body: new URLSearchParams({action, csrfToken: document.getElementById('csrf').value})
            });
            if (response.type === 'opaqueredirect' || [401, 403, 404].includes(response.status)) {
                stop();
                state.textContent = 'Phiên thu tiền đã hết. Đăng nhập lại và kiểm tra giao dịch trước khi thu tiền.';
                return;
            }
            if (!response.ok) throw new Error();
            const result = await response.text();
            if (result.startsWith('data:image/png;base64,')) {
                qr.src = result;
                qr.hidden = false;
                expires = Number(response.headers.get('X-Expires'));
                document.getElementById('amount').textContent =
                    Number(response.headers.get('X-Amount')).toLocaleString('vi-VN') + ' đ · GD #' + response.headers.get('X-Payment');
                tick();
            } else if (result === 'PAID') {
                stop();
                state.textContent = 'Đã nhận tiền qua PayOS. Thanh toán thành công!';
                return;
            } else if (['CLOSED', 'FAILED', 'EXPIRED', 'CANCELLED'].includes(result)) {
                stop();
                state.textContent = 'Giao dịch đã đóng. Lịch hẹn vẫn được giữ.';
                retry.textContent = 'Tạo mã QR mới cho lịch này';
                retry.onclick = () => check('retry');
                retry.hidden = false;
                return;
            } else if (result !== 'PENDING') throw new Error();
            state.textContent = 'Chờ khách quét QR và thanh toán qua ứng dụng ngân hàng.';
            setTimeout(() => check('poll'), 4000);
        } catch {
            state.textContent = 'Chưa xác minh được giao dịch. Lịch đã tạo, không đặt lại.';
            if (action === 'poll') {
                setTimeout(() => check('poll'), 8000);
            } else {
                retry.textContent = 'Kiểm tra lại';
                retry.onclick = () => check('start');
                retry.hidden = false;
            }
        }
    }
    setInterval(tick, 1000);
    check('start');
})();
