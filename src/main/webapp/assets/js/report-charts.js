/* Progressive enhancement for the report charts: hover tooltip, click-to-detail dialog, grow-in animation. */
(() => {
    const hits = document.querySelectorAll('.chart-hit');
    if (!hits.length) return;

    const tooltip = document.createElement('div');
    tooltip.className = 'chart-tooltip';
    tooltip.hidden = true;
    document.body.append(tooltip);

    const positionTooltip = (x, y) => {
        const pad = 14;
        const rect = tooltip.getBoundingClientRect();
        let left = x + pad, top = y + pad;
        if (left + rect.width > window.innerWidth) left = x - rect.width - pad;
        if (top + rect.height > window.innerHeight) top = y - rect.height - pad;
        tooltip.style.left = `${Math.max(4, left)}px`;
        tooltip.style.top = `${Math.max(4, top)}px`;
    };

    const showTooltip = (el, x, y) => {
        tooltip.textContent = '';
        const strong = document.createElement('strong');
        strong.textContent = el.dataset.label || '';
        tooltip.append(strong);
        const line = document.createElement('div');
        line.textContent = el.dataset.pct ? `${el.dataset.value} · ${el.dataset.pct}%` : (el.dataset.value || '');
        tooltip.append(line);
        tooltip.hidden = false;
        positionTooltip(x, y);
    };
    const hideTooltip = () => { tooltip.hidden = true; };

    let dialog, dialogTitle, dialogValue, dialogSub, dialogActions;
    const ensureDialog = () => {
        if (dialog) return dialog;
        if (!('HTMLDialogElement' in window)) return null;
        dialog = document.createElement('dialog');
        dialog.className = 'chart-detail-dialog';
        const form = document.createElement('form');
        form.method = 'dialog';
        form.className = 'chart-detail-form';
        const close = document.createElement('button');
        close.type = 'submit';
        close.className = 'chart-detail-close';
        close.setAttribute('aria-label', 'Đóng');
        close.textContent = '×';
        dialogTitle = document.createElement('h3');
        dialogTitle.className = 'chart-detail-title';
        dialogValue = document.createElement('p');
        dialogValue.className = 'chart-detail-value';
        dialogSub = document.createElement('p');
        dialogSub.className = 'chart-detail-sub';
        dialogActions = document.createElement('div');
        dialogActions.className = 'chart-detail-actions';
        form.append(close, dialogTitle, dialogValue, dialogSub, dialogActions);
        dialog.append(form);
        document.body.append(dialog);
        dialog.addEventListener('close', resetDonutSelection);
        return dialog;
    };

    const resetDonutSelection = () => {
        document.querySelectorAll('[data-kind="status"]').forEach(el => el.classList.remove('slice-dim', 'slice-active', 'legend-active'));
    };

    const selectStatus = (index) => {
        document.querySelectorAll('[data-kind="status"]').forEach(el => {
            const match = el.dataset.statusIndex === index;
            el.classList.toggle('slice-dim', !match);
            el.classList.toggle('slice-active', match && el.tagName.toLowerCase() === 'circle');
            el.classList.toggle('legend-active', match && el.classList.contains('donut-legend-row'));
        });
    };

    const openDetail = (el) => {
        const dlg = ensureDialog();
        if (!dlg) return;
        dialogTitle.textContent = el.dataset.label || '';
        dialogValue.textContent = el.dataset.value || '';
        dialogSub.textContent = el.dataset.pct ? `Chiếm ${el.dataset.pct}% tổng` : '';
        dialogSub.hidden = !el.dataset.pct;
        dialogActions.textContent = '';
        if (el.dataset.day) {
            const btn = document.createElement('button');
            btn.type = 'button';
            btn.className = 'button';
            btn.textContent = 'Xem dòng chi tiết';
            btn.addEventListener('click', () => {
                dlg.close();
                const row = document.getElementById(`day-row-${el.dataset.day}`);
                if (row) {
                    row.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    row.classList.add('row-highlight');
                    setTimeout(() => row.classList.remove('row-highlight'), 2000);
                }
            });
            dialogActions.append(btn);
        }
        if (el.dataset.kind === 'status' && el.dataset.statusIndex) selectStatus(el.dataset.statusIndex);
        dlg.showModal();
    };

    window.addEventListener('scroll', hideTooltip, true);

    hits.forEach(el => {
        el.addEventListener('mouseenter', (e) => showTooltip(el, e.clientX, e.clientY));
        el.addEventListener('mousemove', (e) => positionTooltip(e.clientX, e.clientY));
        el.addEventListener('mouseleave', hideTooltip);
        el.addEventListener('focus', () => {
            const r = el.getBoundingClientRect();
            showTooltip(el, r.left + r.width / 2, r.bottom);
        });
        el.addEventListener('blur', hideTooltip);
        el.addEventListener('click', () => { hideTooltip(); openDetail(el); });
        el.addEventListener('keydown', (e) => {
            if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); hideTooltip(); openDetail(el); }
        });
    });

    requestAnimationFrame(() => requestAnimationFrame(() => {
        document.querySelectorAll('.column-bar, .diverging-bar, .compare-col-bar').forEach(bar => {
            const target = bar.style.getPropertyValue('--h');
            if (target) bar.style.height = target;
        });
    }));
})();
