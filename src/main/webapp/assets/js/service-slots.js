(() => {
    const endpoint = document.currentScript.dataset.url;
    const selector = 'select[name="staffChoice"],select[name="multiStaffChoice"]';
    const requests = new WeakMap();
    function load(choice) {
        const form = choice.form;
        const row = choice.closest('.pc-multi-row') || form;
        const date = row.querySelector('input[type=date]');
        const time = row.querySelector('input[type=time]');
        const pet = form.elements.petId;
        if (!pet || !date || !time) return;
        let box = row.querySelector('.service-slots');
        if (!box) {
            box = document.createElement('section');
            box.className = 'service-slots';
            box.setAttribute('aria-live', 'polite');
            time.parentElement.parentElement.after(box);
        }
        requests.get(choice)?.abort();
        const request = new AbortController();
        requests.set(choice, request);
        const [service, staff] = choice.value.split('_');
        if (!staff || !pet.value) {
            box.textContent = 'Chọn thú cưng và dịch vụ có nhân viên phụ trách để xem giờ trống.';
            return;
        }
        if (!date.value) date.value = date.min;
        const day = date.value;
        const option = choice.selectedOptions[0];
        const label = option.parentElement.label + ' · ' + (option.dataset.staff || option.textContent.split(' — ').pop());
        box.textContent = 'Đang kiểm tra ca làm và lịch hẹn…';
        const params = new URLSearchParams({staff, service, pet: pet.value, day,
            customer: form.elements.customerId?.value || ''});
        fetch(endpoint + '?' + params, {signal: request.signal, redirect: 'error'})
            .then(response => {
                if (!response.ok) throw new Error();
                return response.text();
            }).then(text => {
                if (request.signal.aborted) return;
                const slots = text ? text.split(',') : [];
                const dates = [...new Set(slots.map(s => s.slice(0,10)))];
                const title = document.createElement('strong');
                title.textContent = label;
                box.replaceChildren(title);
                const note = document.createElement('p');
                note.textContent = !dates.length
                    ? 'Không có giờ phù hợp trong 7 ngày từ ngày đã chọn. Hãy đổi nhân viên hoặc chọn ngày khác.'
                    : dates.includes(day) ? 'Chọn giờ bắt đầu – kết thúc. Lịch được kiểm tra lại khi xác nhận.'
                    : 'Ngày này chưa có giờ phù hợp. Chọn một ngày còn trống bên dưới.';
                box.append(note);
                const days = document.createElement('div');
                const list = document.createElement('div');
                box.append(days,list);
                function button(parent, caption, active, click) {
                    const b = document.createElement('button');
                    b.type = 'button';
                    b.textContent = caption;
                    b.setAttribute('aria-pressed', String(active));
                    b.onclick = click;
                    parent.append(b);
                }
                dates.forEach(d => button(days, d.split('-').reverse().join('/'), d === day, () => {
                    if (d === day) return;
                    date.value = d;
                    time.value = '';
                    date.dispatchEvent(new Event('change',{bubbles:true}));
                }));
                slots.filter(s => s.startsWith(day)).forEach(s => {
                    const start = s.slice(11,16);
                    button(list, s.slice(11), time.value === start, () => {
                        time.value = start;
                        time.dispatchEvent(new Event('change',{bubbles:true}));
                        list.querySelectorAll('button').forEach(b =>
                            b.setAttribute('aria-pressed',String(b.textContent.startsWith(start))));
                    });
                });
            }).catch(() => {
                if (!request.signal.aborted) box.textContent = 'Chưa tải được giờ trống. Kiểm tra ca làm và nhập giờ thủ công.';
            });
    }
    document.querySelectorAll(selector).forEach(load);
    document.addEventListener('change', event => {
        const field = event.target;
        if (field.matches(selector)) {
            const row = field.closest('.pc-multi-row') || field.form;
            const time = row.querySelector('input[type=time]');
            if (field.value && !field.querySelector('[data-placeholder]')) {
                time.value = '';
                time.dispatchEvent(new Event('change',{bubbles:true}));
            }
            load(field);
        }
        else if (field.name === 'petId') document.querySelectorAll(selector).forEach(load);
        else if (field.matches('input[type=date]')) {
            const choice = (field.closest('.pc-multi-row') || field.form)?.querySelector(selector);
            if (choice) load(choice);
        } else if (field.matches('input[type=time]')) {
            (field.closest('.pc-multi-row') || field.form)?.querySelectorAll('.service-slots div:last-child button')
                .forEach(b => b.setAttribute('aria-pressed',String(!!field.value && b.textContent.startsWith(field.value))));
        }
    });
})();
