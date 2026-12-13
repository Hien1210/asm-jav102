/**
 * Pet care — Modern Premium Pet Spa Interactive Scripts
 */
document.addEventListener('DOMContentLoaded', function () {
    // 1. Sticky Header Scroll Effect & Mobile Menu Toggle
    const siteHeader = document.querySelector('.site-header');
    const mobileMenuBtn = document.getElementById('mobileMenuBtn');
    const mainNav = document.querySelector('.main-nav');

    function handleHeaderScroll() {
        if (!siteHeader) return;
        if (window.scrollY > 12) {
            siteHeader.classList.add('is-scrolled');
        } else {
            siteHeader.classList.remove('is-scrolled');
        }
    }
    window.addEventListener('scroll', handleHeaderScroll, { passive: true });
    handleHeaderScroll();

    if (mobileMenuBtn && mainNav) {
        mobileMenuBtn.addEventListener('click', function () {
            const expanded = mainNav.classList.toggle('is-open');
            mobileMenuBtn.setAttribute('aria-expanded', expanded ? 'true' : 'false');
        });

        mainNav.querySelectorAll('a').forEach(function (link) {
            link.addEventListener('click', function () {
                mainNav.classList.remove('is-open');
                mobileMenuBtn.setAttribute('aria-expanded', 'false');
            });
        });
    }

    // 2. Scroll Fade-Up Reveal Observer
    const revealEls = document.querySelectorAll('.reveal-up');
    if ('IntersectionObserver' in window && revealEls.length > 0) {
        const revealObserver = new IntersectionObserver(function (entries) {
            entries.forEach(function (entry) {
                if (entry.isIntersecting) {
                    entry.target.classList.add('is-visible');
                    revealObserver.unobserve(entry.target);
                }
            });
        }, { threshold: 0.1, rootMargin: '0px 0px -40px 0px' });

        revealEls.forEach(function (el) {
            revealObserver.observe(el);
        });
    } else {
        revealEls.forEach(function (el) {
            el.classList.add('is-visible');
        });
    }

    const serviceCards = document.querySelectorAll('.service-price-card[data-category]');

    // 3. Category Filter Tabs for Services Section
    const filterBtns = document.querySelectorAll('[data-filter]');

    filterBtns.forEach(function (btn) {
        btn.addEventListener('click', function () {
            filterBtns.forEach(function (b) { b.classList.remove('active'); });
            btn.classList.add('active');
            const filter = btn.getAttribute('data-filter');

            let visibleIndex = 0;
            serviceCards.forEach(function (card) {
                const matches = (filter === 'all' || card.getAttribute('data-category') === filter);
                card.classList.remove('is-pulling-out');

                if (matches) {
                    card.classList.remove('is-hidden-card');
                    card.style.display = 'flex';
                    card.style.animationDelay = (visibleIndex * 60) + 'ms';
                    void card.offsetWidth;
                    card.classList.add('is-pulling-out');
                    visibleIndex++;
                } else {
                    card.classList.add('is-hidden-card');
                    card.style.display = 'none';
                }
            });
        });
    });

    // All booking entry points use the persisted, authenticated booking flow.
    document.querySelectorAll('[data-open-booking]').forEach(function (trigger) {
        trigger.addEventListener('click', function (event) {
            event.preventDefault();
            const contextPath = document.body.getAttribute('data-ctx') || '';
            window.location.assign(contextPath + '/customer/dat-lich');
        });
    });
});