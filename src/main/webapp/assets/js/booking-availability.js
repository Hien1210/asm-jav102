(() => {
    const base = document.currentScript.dataset.base;
    const rooms = document.getElementById('boardingRoomSelect');
    const choices = 'select[name="staffChoice"],select[name="multiStaffChoice"]';
    const requests = new WeakMap();

    async function query(path, params, signal) {
        const res = await fetch(base + path + '?' + new URLSearchParams(params), {signal, redirect:'error'});
        if (!res.ok) throw new Error();
        return res.text();
    }

    function begin(select) {
        requests.get(select)?.abort();
        const controller = new AbortController();
        requests.set(select, controller);
        return controller.signal;
    }

    function hint(select, text) {
        let note = select.nextElementSibling;
        if (!note?.matches('.availability-note')) {
            note = document.createElement('p');
            note.className = 'availability-note';
            note.setAttribute('role','status');
            select.after(note);
        }
        note.textContent = text;
        note.classList.remove('stay-conflict');
        return note;
    }

    function filter(select, options, unavailable, prompt) {
        let lost = false;
        for (const option of options) {
            const hide = unavailable(option);
            if (option.selected && hide) lost = true;
            option.hidden = option.disabled = hide;
        }
        if (lost || (!select.value && !select.querySelector('[data-placeholder]'))) {
            let blank = select.querySelector('[data-placeholder]');
            if (!blank) {
                blank = new Option(prompt,'');
                blank.dataset.placeholder = 'true';
                blank.disabled = true;
                select.prepend(blank);
            }
            select.value = '';
            select.dispatchEvent(new Event('change', {bubbles:true}));
        }
        return lost;
    }

    function clearBoardingError() {
        document.querySelector('[data-booking-error="boarding"]')?.remove();
    }

    if (rooms) {
        const {checkInDate, checkOutDate} = rooms.form.elements;
        function syncDates() {
            if (!checkInDate.valueAsDate) return;
            const next = checkInDate.valueAsDate;
            next.setUTCDate(next.getUTCDate()+1);
            checkOutDate.min = next.toISOString().slice(0,10);
            if (!checkOutDate.value || checkOutDate.value < checkOutDate.min) {
                checkOutDate.value = checkOutDate.min;
                checkOutDate.dispatchEvent(new Event('change'));
            }
        }
        checkInDate.addEventListener('change',syncDates);
        syncDates();
        rooms.addEventListener('change', () => {
            if (rooms.value) {
                clearBoardingError();
                hint(rooms,'Phòng còn trống trong khoảng ngày đã chọn. Kiểm tra tổng tiền trước khi xác nhận.');
            }
        });
    }

    async function checkRooms() {
        if (!rooms) return;
        const signal = begin(rooms);
        const form = rooms.form;
        const start = form.elements.checkInDate.value;
        const end = form.elements.checkOutDate.value;
        const submit = form.querySelector('button[type=submit]');
        rooms.disabled = submit.disabled = true;
        if (!start || !end || end <= start) {
            hint(rooms, 'Chọn ngày trả phòng sau ngày nhận ít nhất một ngày.');
            return;
        }
        hint(rooms,'Đang kiểm tra phòng theo ngày nhận và trả…');
        try {
            const result = await query('phong-trong',{in:start,out:end,pet:form.elements.petId.value},signal);
            if (signal.aborted) return;
            const conflict = /^PET_BUSY:(\d+):([\s\S]+)$/.exec(result);
            const busy = !!conflict || result === 'PET_BUSY';
            const ids = new Set(result.split(',').filter(Boolean));
            const options = [...rooms.querySelectorAll('option[data-rate]')];
            const previous = rooms.selectedOptions[0]?.textContent.trim().split(' — ')[0];
            const lost = filter(rooms,options,o => busy || !ids.has(o.value),'Chọn phòng còn trống');
            const count = options.filter(o => !o.disabled).length;
            rooms.disabled = submit.disabled = count === 0;
            if (busy) {
                const note = hint(rooms, conflict ? conflict[2] : 'Bé đã có lịch lưu trú trùng ngày. Hãy đổi ngày hoặc kiểm tra lịch đã đặt.');
                note.classList.add('stay-conflict');
                const link = document.createElement('a');
                link.href = base + 'lich-hen' + (conflict ? '?highlight=' + conflict[1] + '#appt-' + conflict[1] : '');
                link.textContent = conflict ? 'Xem lịch #' + conflict[1] : 'Xem lịch hẹn của tôi';
                note.append(' ', link);
                return;
            }
            const alternatives = options.filter(o => !o.disabled).slice(0,3)
                .map(o => o.textContent.trim().split(' — ')[0]).join(', ');
            const note = hint(rooms, !count ? 'Không còn phòng trống trong khoảng này. Hãy đổi ngày nhận hoặc trả phòng.'
                : (lost ? 'Phòng ' + previous + ' đang bận. ' : '') + 'Còn ' + count + ' phòng phù hợp từ '
                    + start.split('-').reverse().join('/') + ' đến ' + end.split('-').reverse().join('/')
                    + (rooms.value ? '.' : '. Bạn có thể chọn ' + alternatives + '.'));
            if (lost || !count) note.classList.add('stay-conflict');
        } catch {
            if (!signal.aborted) {
                hint(rooms,'Chưa kiểm tra được phòng. Thử lại hoặc đổi ngày.');
                const retry = document.createElement('button');
                retry.type = 'button';
                retry.textContent = 'Kiểm tra lại';
                retry.onclick = checkRooms;
                rooms.nextElementSibling.append(' ',retry);
            }
        }
    }

    async function checkStaff(select, start, duration) {
        const signal = begin(select);
        const options = [...select.options].filter(o => /^([0-9]+_)?[0-9]+$/.test(o.value));
        if (!options.length) return;
        const minutes = o => duration || Number(o.parentElement.dataset.duration);
        try {
            const busy = new Map();
            if (start) {
                await Promise.all([...new Set(options.map(minutes))].map(async n => {
                    const ids = await query('nhan-vien-ban',{start,minutes:n},signal);
                    busy.set(n,new Set(ids.split(',')));
                }));
            }
            if (signal.aborted) return;
            const lost = filter(select,options,o => busy.get(minutes(o))?.has(o.value.split('_').pop()),
                'Chọn nhân viên còn trống');
            const hidden = options.some(o => o.hidden);
            hint(select, lost ? 'Nhân viên vừa chọn đang bận. Chọn người khác hoặc đổi giờ.'
                : hidden ? 'Đã ẩn nhân viên có lịch trùng giờ. Bạn có thể đổi giờ để xem thêm.' : '');
        } catch {
            if (!signal.aborted) hint(select,'Chưa kiểm tra được lịch bận. Hệ thống sẽ kiểm tra lại khi xác nhận.');
        }
    }

    function refreshStaff() {
        const now = new Date(Date.now() + 7 * 3600000).toISOString();
        for (const select of document.querySelectorAll(choices)) {
            const row = select.closest('.pc-multi-row') || select.form;
            const date = row.querySelector('input[type=date]').value;
            const time = row.querySelector('input[type=time]').value;
            const live = !time && date === now.slice(0,10);
            checkStaff(select, live ? now.slice(0,16) : date && time ? date+'T'+time : '', live ? 1 : null);
        }
        const combo = document.getElementById('comboSelector');
        if (!combo) return;
        const date = document.getElementById('comboBookingDate')?.value;
        const time = document.getElementById('comboBookingTime')?.value;
        let cursor = date && time ? Date.parse(date+'T'+time+'Z') : 0;
        for (const box of document.querySelectorAll('.combo-detail-box')) {
            if (box.dataset.comboId !== combo.value) continue;
            for (const select of box.querySelectorAll('.combo-staff-select')) {
                const minutes = Number(select.dataset.serviceDuration);
                checkStaff(select,cursor ? new Date(cursor).toISOString().slice(0,16) : '',minutes);
                if (cursor) cursor += minutes*60000;
            }
        }
    }
    document.addEventListener('change', e => {
        if (['petId','checkInDate','checkOutDate'].includes(e.target.name)) {
            clearBoardingError();
            checkRooms();
        }
        if (e.target.matches('input[type=date],input[type=time],#comboSelector')) refreshStaff();
    });
    checkRooms();
    refreshStaff();
    setInterval(() => { if (!document.hidden) refreshStaff(); },30000);
})();
