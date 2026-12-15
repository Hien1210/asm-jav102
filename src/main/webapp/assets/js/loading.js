/* PetCare Skeleton Loading (Khung Xương) & Auth Loading Controller (v1) */
(function () {
    "use strict";

    var NAV_KEY = "pc_nav_skeleton_variant";
    var safetyTimer = null;
    var entryTimer = null;
    var screenEl = null;
    var progressEl = null;

    function inferVariant(pathname) {
        var path = (pathname || window.location.pathname || "").toLowerCase();
        if (path.indexOf("/profile") !== -1 || path.indexOf("/ho-so") !== -1) return "profile";
        if (path.indexOf("/admin/") !== -1 || path.indexOf("/staff/") !== -1) return "workspace";
        if (path.indexOf("/customer/") !== -1) return "customer";
        return "home";
    }

    function getCurrentVariant() {
        var body = document.body;
        var declared = body ? body.getAttribute("data-skeleton-variant") : "";
        return declared || inferVariant();
    }

    function ensureTopProgress() {
        if (progressEl && document.body.contains(progressEl)) return progressEl;
        progressEl = document.createElement("div");
        progressEl.className = "pc-top-progress";
        progressEl.setAttribute("aria-hidden", "true");
        progressEl.innerHTML = '<div class="pc-top-progress-bar"></div>';
        document.body.appendChild(progressEl);
        return progressEl;
    }

    function showTopProgress() {
        if (!document.body) return;
        ensureTopProgress().classList.add("is-active");
    }

    function hideTopProgress() {
        if (progressEl) {
            progressEl.classList.remove("is-active");
        }
    }

    function buildSkeletonHtml(variant) {
        var topbar =
            '<div class="pc-sk-topbar">' +
                '<div class="pc-sk-row">' +
                    '<div class="pc-sk-block" style="width:40px;height:40px;border-radius:12px;"></div>' +
                    '<div class="pc-sk-line is-lg" style="width:128px;"></div>' +
                '</div>' +
                '<div class="pc-sk-row">' +
                    '<div class="pc-sk-pill" style="width:88px;"></div>' +
                    '<div class="pc-sk-pill" style="width:104px;"></div>' +
                    '<div class="pc-sk-circle" style="width:36px;height:36px;"></div>' +
                '</div>' +
            '</div>';

        if (variant === "profile") {
            return (
                '<div class="pc-sk-shell">' +
                    topbar +
                    '<div class="pc-sk-profile-cover">' +
                        '<div class="pc-sk-block pc-sk-profile-banner"></div>' +
                        '<div class="pc-sk-profile-head">' +
                            '<div class="pc-sk-circle" style="width:74px;height:74px;"></div>' +
                            '<div class="pc-sk-stack" style="flex:1;max-width:340px;">' +
                                '<div class="pc-sk-line is-lg" style="width:65%;"></div>' +
                                '<div class="pc-sk-line" style="width:88%;"></div>' +
                            '</div>' +
                        '</div>' +
                    '</div>' +
                    '<div class="pc-sk-profile-grid">' +
                        '<div class="pc-sk-card pc-sk-stack">' +
                            '<div class="pc-sk-line is-lg" style="width:55%;"></div>' +
                            '<div class="pc-sk-kpi-grid" style="grid-template-columns:repeat(2,minmax(0,1fr));">' +
                                '<div class="pc-sk-block" style="height:78px;"></div>' +
                                '<div class="pc-sk-block" style="height:78px;"></div>' +
                                '<div class="pc-sk-block" style="height:78px;"></div>' +
                                '<div class="pc-sk-block" style="height:78px;"></div>' +
                            '</div>' +
                            '<div class="pc-sk-block" style="height:120px;"></div>' +
                        '</div>' +
                        '<div class="pc-sk-card pc-sk-stack">' +
                            '<div class="pc-sk-line is-lg" style="width:45%;"></div>' +
                            '<div class="pc-sk-block" style="height:46px;"></div>' +
                            '<div class="pc-sk-row">' +
                                '<div class="pc-sk-block" style="flex:1;height:46px;"></div>' +
                                '<div class="pc-sk-block" style="flex:1;height:46px;"></div>' +
                            '</div>' +
                            '<div class="pc-sk-block" style="height:110px;"></div>' +
                            '<div class="pc-sk-pill" style="width:180px;height:42px;align-self:flex-end;"></div>' +
                        '</div>' +
                    '</div>' +
                '</div>'
            );
        }

        if (variant === "workspace") {
            var rows = "";
            for (var i = 0; i < 6; i++) {
                rows +=
                    '<div class="pc-sk-table-row">' +
                        '<div class="pc-sk-line" style="width:60%;"></div>' +
                        '<div class="pc-sk-line" style="width:82%;"></div>' +
                        '<div class="pc-sk-line" style="width:74%;"></div>' +
                        '<div class="pc-sk-pill" style="width:92px;height:26px;"></div>' +
                        '<div class="pc-sk-pill" style="width:76px;height:30px;"></div>' +
                    '</div>';
            }
            return (
                '<div class="pc-sk-shell">' +
                    topbar +
                    '<div class="pc-sk-kpi-grid">' +
                        '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:50%;"></div><div class="pc-sk-line is-lg" style="width:38%;"></div></div>' +
                        '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:55%;"></div><div class="pc-sk-line is-lg" style="width:42%;"></div></div>' +
                        '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:48%;"></div><div class="pc-sk-line is-lg" style="width:36%;"></div></div>' +
                        '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:58%;"></div><div class="pc-sk-line is-lg" style="width:44%;"></div></div>' +
                    '</div>' +
                    '<div class="pc-sk-card pc-sk-stack">' +
                        '<div class="pc-sk-row" style="justify-content:space-between;">' +
                            '<div class="pc-sk-row">' +
                                '<div class="pc-sk-pill" style="width:92px;"></div>' +
                                '<div class="pc-sk-pill" style="width:108px;"></div>' +
                                '<div class="pc-sk-pill" style="width:96px;"></div>' +
                            '</div>' +
                            '<div class="pc-sk-block" style="width:240px;height:38px;"></div>' +
                        '</div>' +
                        '<div class="pc-sk-table">' + rows + '</div>' +
                    '</div>' +
                '</div>'
            );
        }

        if (variant === "home") {
            return (
                '<div class="pc-sk-shell">' +
                    topbar +
                    '<div class="pc-sk-card pc-sk-home-hero">' +
                        '<div class="pc-sk-stack">' +
                            '<div class="pc-sk-pill" style="width:190px;height:26px;"></div>' +
                            '<div class="pc-sk-line is-lg" style="width:88%;height:30px;"></div>' +
                            '<div class="pc-sk-line is-lg" style="width:72%;height:30px;"></div>' +
                            '<div class="pc-sk-line" style="width:92%;"></div>' +
                            '<div class="pc-sk-line" style="width:78%;"></div>' +
                            '<div class="pc-sk-row" style="margin-top:6px;">' +
                                '<div class="pc-sk-pill" style="width:154px;height:44px;"></div>' +
                                '<div class="pc-sk-pill" style="width:140px;height:44px;"></div>' +
                            '</div>' +
                        '</div>' +
                        '<div class="pc-sk-block" style="height:260px;border-radius:20px;"></div>' +
                    '</div>' +
                    '<div class="pc-sk-card-grid">' +
                        '<div class="pc-sk-card pc-sk-stack"><div class="pc-sk-block" style="height:130px;"></div><div class="pc-sk-line is-lg" style="width:68%;"></div><div class="pc-sk-line" style="width:90%;"></div></div>' +
                        '<div class="pc-sk-card pc-sk-stack"><div class="pc-sk-block" style="height:130px;"></div><div class="pc-sk-line is-lg" style="width:62%;"></div><div class="pc-sk-line" style="width:85%;"></div></div>' +
                        '<div class="pc-sk-card pc-sk-stack"><div class="pc-sk-block" style="height:130px;"></div><div class="pc-sk-line is-lg" style="width:70%;"></div><div class="pc-sk-line" style="width:88%;"></div></div>' +
                    '</div>' +
                '</div>'
            );
        }

        /* Default: customer */
        return (
            '<div class="pc-sk-shell">' +
                topbar +
                '<div class="pc-sk-hero">' +
                    '<div class="pc-sk-pill" style="width:180px;height:24px;"></div>' +
                    '<div class="pc-sk-line is-lg" style="width:36%;max-width:300px;"></div>' +
                    '<div class="pc-sk-line" style="width:62%;max-width:520px;"></div>' +
                '</div>' +
                '<div class="pc-sk-kpi-grid">' +
                    '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:52%;"></div><div class="pc-sk-line is-lg" style="width:40%;"></div><div class="pc-sk-line is-sm" style="width:72%;"></div></div>' +
                    '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:56%;"></div><div class="pc-sk-line is-lg" style="width:36%;"></div><div class="pc-sk-line is-sm" style="width:68%;"></div></div>' +
                    '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:48%;"></div><div class="pc-sk-line is-lg" style="width:44%;"></div><div class="pc-sk-line is-sm" style="width:74%;"></div></div>' +
                    '<div class="pc-sk-card pc-sk-kpi"><div class="pc-sk-line is-sm" style="width:54%;"></div><div class="pc-sk-line is-lg" style="width:38%;"></div><div class="pc-sk-line is-sm" style="width:70%;"></div></div>' +
                '</div>' +
                '<div class="pc-sk-split">' +
                    '<div class="pc-sk-card pc-sk-stack">' +
                        '<div class="pc-sk-line is-lg" style="width:52%;"></div>' +
                        '<div class="pc-sk-block" style="height:46px;"></div>' +
                        '<div class="pc-sk-block" style="height:46px;"></div>' +
                        '<div class="pc-sk-block" style="height:94px;"></div>' +
                        '<div class="pc-sk-pill" style="width:100%;height:44px;"></div>' +
                    '</div>' +
                    '<div class="pc-sk-card pc-sk-stack">' +
                        '<div class="pc-sk-line is-lg" style="width:48%;"></div>' +
                        '<div class="pc-sk-block" style="height:108px;"></div>' +
                        '<div class="pc-sk-block" style="height:108px;"></div>' +
                    '</div>' +
                '</div>' +
            '</div>'
        );
    }

    function showSkeleton(variant) {
        if (!document.body) return;
        var chosen = variant || getCurrentVariant();
        if (!screenEl || !document.body.contains(screenEl)) {
            screenEl = document.createElement("div");
            screenEl.className = "pc-sk-screen";
            screenEl.setAttribute("role", "status");
            screenEl.setAttribute("aria-live", "polite");
            screenEl.setAttribute("aria-label", "Đang tải nội dung...");
            document.body.appendChild(screenEl);
        }
        screenEl.innerHTML = buildSkeletonHtml(chosen);
        showTopProgress();
        screenEl.classList.add("is-visible");

        clearTimeout(safetyTimer);
        safetyTimer = setTimeout(resetAll, 12000);
    }

    function hideSkeleton() {
        clearTimeout(entryTimer);
        hideTopProgress();
        if (screenEl) {
            screenEl.classList.remove("is-visible");
        }
    }

    function showAuthLoading(card, title, subtitle) {
        if (!card) return;
        var overlay = card.querySelector(".pc-auth-overlay");
        if (!overlay) {
            overlay = document.createElement("div");
            overlay.className = "pc-auth-overlay";
            overlay.setAttribute("role", "status");
            overlay.setAttribute("aria-live", "polite");
            overlay.innerHTML =
                '<div class="pc-auth-progress" aria-hidden="true"></div>' +
                '<div class="pc-auth-loader-ring" aria-hidden="true">' +
                    '<svg viewBox="0 0 24 24" fill="currentColor">' +
                        '<circle cx="7" cy="7.5" r="2.2"></circle>' +
                        '<circle cx="12" cy="5.2" r="2.2"></circle>' +
                        '<circle cx="17" cy="7.5" r="2.2"></circle>' +
                        '<circle cx="4.3" cy="12.2" r="2"></circle>' +
                        '<circle cx="19.7" cy="12.2" r="2"></circle>' +
                        '<path d="M12 11.2c-3.4 0-6.2 2.4-6.2 5.4 0 2 1.7 3.4 3.8 3.4 1 0 1.7-.3 2.4-.3s1.4.3 2.4.3c2.1 0 3.8-1.4 3.8-3.4 0-3-2.8-5.4-6.2-5.4z"></path>' +
                    '</svg>' +
                '</div>' +
                '<p class="pc-auth-loading-title"></p>' +
                '<p class="pc-auth-loading-sub"></p>';
            card.appendChild(overlay);
        }
        var titleEl = overlay.querySelector(".pc-auth-loading-title");
        var subEl = overlay.querySelector(".pc-auth-loading-sub");
        if (titleEl) titleEl.textContent = title || "Đang xử lý...";
        if (subEl) subEl.textContent = subtitle || "Vui lòng đợi trong giây lát.";
        showTopProgress();
    }

    function applyButtonLoading(btn, label) {
        if (!btn) return;
        if (!btn.dataset.pcOrigHtml) {
            btn.dataset.pcOrigHtml = btn.innerHTML;
        }
        btn.classList.add("is-loading");
        btn.innerHTML =
            '<span class="pc-btn-spinner" aria-hidden="true"></span>' +
            '<span>' + label + '</span>';
        /* Disable asynchronously so button name/value parameters still submit */
        setTimeout(function () {
            btn.disabled = true;
        }, 0);
    }

    function resetAll() {
        clearTimeout(safetyTimer);
        hideSkeleton();
        document.querySelectorAll("form[data-pc-submitting]").forEach(function (f) {
            delete f.dataset.pcSubmitting;
        });
        document.querySelectorAll(".is-loading").forEach(function (btn) {
            btn.classList.remove("is-loading");
            btn.disabled = false;
            if (btn.dataset.pcOrigHtml) {
                btn.innerHTML = btn.dataset.pcOrigHtml;
            }
        });
        document.querySelectorAll(".pc-auth-overlay").forEach(function (ov) {
            ov.remove();
        });
    }

    function bindAuthForms() {
        document.querySelectorAll("form[data-auth-loading]").forEach(function (form) {
            form.addEventListener("submit", function (ev) {
                if (ev.defaultPrevented) return;
                if (typeof form.checkValidity === "function" && !form.checkValidity()) return;
                if (form.dataset.pcSubmitting === "1") {
                    ev.preventDefault();
                    return;
                }
                form.dataset.pcSubmitting = "1";

                var submitter = ev.submitter || form.querySelector('button[type="submit"]');
                var btnLabel = (submitter && submitter.getAttribute("data-loading-btn"))
                    || form.getAttribute("data-loading-btn")
                    || "Đang xử lý...";
                applyButtonLoading(submitter, btnLabel);

                var card = form.closest(".login-card, .auth-card-shell");
                var title = form.getAttribute("data-loading-title") || "Đang xử lý...";
                var sub = form.getAttribute("data-loading-sub") || "Hệ thống đang kiểm tra thông tin của bạn.";
                showAuthLoading(card, title, sub);

                clearTimeout(safetyTimer);
                safetyTimer = setTimeout(resetAll, 15000);
            });
        });
    }

    function bindEntrySkeleton() {
        if (!document.body || !document.body.hasAttribute("data-skeleton-entry")) return;
        var navVariant = null;
        try {
            navVariant = sessionStorage.getItem(NAV_KEY);
            sessionStorage.removeItem(NAV_KEY);
        } catch (ignored) {
            navVariant = null;
        }
        if (navVariant || document.readyState === "loading") {
            showSkeleton(navVariant || getCurrentVariant());
            var dismiss = function () {
                clearTimeout(entryTimer);
                entryTimer = setTimeout(hideSkeleton, 220);
            };
            if (document.readyState === "complete") {
                dismiss();
            } else {
                window.addEventListener("load", dismiss, { once: true });
                setTimeout(hideSkeleton, 1200);
            }
        }
    }

    function bindNavigationAndGeneralForms() {
        document.addEventListener("click", function (ev) {
            if (ev.defaultPrevented || ev.button !== 0 || ev.ctrlKey || ev.metaKey || ev.shiftKey || ev.altKey) {
                return;
            }
            var link = ev.target && ev.target.closest ? ev.target.closest("a[href]") : null;
            if (!link) return;
            if (link.hasAttribute("data-no-skeleton") || link.hasAttribute("download")) return;
            var target = link.getAttribute("target");
            if (target && target !== "_self") return;

            var href = link.getAttribute("href") || "";
            if (!href || href.charAt(0) === "#" || href.indexOf("javascript:") === 0
                    || href.indexOf("mailto:") === 0 || href.indexOf("tel:") === 0) {
                return;
            }
            if (href.indexOf("format=csv") !== -1) return;

            var url;
            try {
                url = new URL(link.href, window.location.href);
            } catch (e) {
                return;
            }
            if (url.origin !== window.location.origin) return;
            if (url.pathname === window.location.pathname && url.search === window.location.search && url.hash) {
                return;
            }

            var targetVariant = inferVariant(url.pathname);
            try {
                sessionStorage.setItem(NAV_KEY, targetVariant);
            } catch (ignored) { }
            showSkeleton(targetVariant);
        });

        document.addEventListener("submit", function (ev) {
            var form = ev.target;
            if (!form || form.hasAttribute("data-auth-loading") || form.hasAttribute("data-no-skeleton")) return;
            if (ev.defaultPrevented) return;
            if ((form.getAttribute("method") || "get").toLowerCase() === "dialog") return;
            if (typeof form.checkValidity === "function" && !form.checkValidity()) return;

            var submitter = ev.submitter || form.querySelector('button[type="submit"]');
            if (submitter && !submitter.classList.contains("pc-mini-action")) {
                var text = submitter.getAttribute("data-loading-btn") || "Đang xử lý...";
                applyButtonLoading(submitter, text);
            }
            showTopProgress();
            if ((form.getAttribute("method") || "get").toLowerCase() === "get") {
                try {
                    sessionStorage.setItem(NAV_KEY, getCurrentVariant());
                } catch (ignored) { }
                showSkeleton(getCurrentVariant());
            }
        });
    }

    function bindImageShimmer() {
        document.querySelectorAll("img").forEach(function (img) {
            if (img.complete) return;
            img.classList.add("pc-sk-img-loading");
            var clear = function () {
                img.classList.remove("pc-sk-img-loading");
            };
            img.addEventListener("load", clear, { once: true });
            img.addEventListener("error", clear, { once: true });
        });
    }

    function init() {
        bindAuthForms();
        bindEntrySkeleton();
        bindNavigationAndGeneralForms();
        bindImageShimmer();
    }

    window.addEventListener("pageshow", resetAll);

    if (document.readyState === "loading") {
        document.addEventListener("DOMContentLoaded", init);
    } else {
        init();
    }

    window.PetCareLoading = {
        showSkeleton: showSkeleton,
        hideSkeleton: hideSkeleton,
        showAuthLoading: showAuthLoading,
        resetAll: resetAll
    };
})();
