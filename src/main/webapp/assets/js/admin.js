(() => {
    document.querySelectorAll('.delete-form').forEach(form => {
        form.addEventListener('submit', event => {
            if (!window.confirm('Xóa dữ liệu này? Thao tác không thể hoàn tác.')) event.preventDefault();
        });
    });

    const table = document.querySelector('#admin-table');
    const search = document.querySelector('#admin-search');
    const filter = document.querySelector('#admin-filter');
    const rows = table ? Array.from(table.querySelectorAll('tbody tr[data-record]')) : [];
    const normalize = text => text.toLocaleLowerCase('vi').normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd');
    if (table && search && filter) {
        const labels = Array.from(new Set(rows.map(row => row.dataset.filter).filter(Boolean))).sort((a, b) => a.localeCompare(b, 'vi'));
        labels.forEach(label => {
            const option = document.createElement('option');
            option.value = label;
            option.textContent = label;
            filter.append(option);
        });
        const indexedRows = rows.map(row => ({ row, text: normalize(Array.from(row.cells).filter(cell => !cell.hasAttribute('data-stt')).map(cell => cell.textContent).join(' ')) }));
        const applyFilters = () => {
            const query = normalize(search.value.trim());
            let visible = 0;
            indexedRows.forEach(({ row, text }) => {
                const match = text.includes(query) && (!filter.value || row.dataset.filter === filter.value);
                row.hidden = !match;
                if (!match) return;
                visible++;
                const number = row.querySelector('[data-stt]');
                if (number) {
                    number.textContent = visible;
                    row.querySelectorAll('[aria-label*=" dòng "]').forEach(action => {
                        action.setAttribute('aria-label', action.textContent.trim() + ' dòng ' + visible);
                    });
                }
            });
            const message = `${visible} / ${rows.length} bản ghi`;
            document.querySelector('.visible-count').textContent = message;
            document.querySelector('.search-result').textContent = `Hiển thị ${message}`;
            document.querySelector('.no-results').hidden = visible > 0 || rows.length === 0;
        };
        search.addEventListener('input', applyFilters);
        filter.addEventListener('change', applyFilters);
        applyFilters();
    }

    const appointmentStatus = document.querySelector('#appointment-status');
    const cancelReason = document.querySelector('#cancel-reason');
    if (appointmentStatus && cancelReason) {
        const updateReasonRequirement = () => { cancelReason.required = appointmentStatus.value === 'CANCELLED'; };
        appointmentStatus.addEventListener('change', updateReasonRequirement);
        updateReasonRequirement();
    }

})();
