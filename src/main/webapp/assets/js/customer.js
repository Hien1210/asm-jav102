/* PetCare Customer Portal Interactive Utilities (v3) */
(function () {
    "use strict";

    function stripAccents(str) {
        if (!str) return "";
        return String(str)
            .normalize("NFD")
            .replace(/[\u0300-\u036f]/g, "")
            .replace(/đ/g, "d")
            .replace(/Đ/g, "D")
            .toLowerCase()
            .trim();
    }

    /* 1. Accent-insensitive live search + optional client-side filter chips */
    document.querySelectorAll("[data-pc-list-scope]").forEach(function (scope) {
        var searchInput = scope.querySelector("[data-pc-search]");
        var clearBtn = scope.querySelector("[data-pc-search-clear]");
        var items = Array.prototype.slice.call(scope.querySelectorAll("[data-pc-item]"));
        var counterEl = scope.querySelector("[data-pc-visible-count]");
        var noMatchEl = scope.querySelector("[data-pc-no-match]");
        var filterBtns = Array.prototype.slice.call(scope.querySelectorAll("[data-pc-client-filter]"));
        var activeFilter = "ALL";

        function applyFilters() {
            if (!items.length) return;
            var query = searchInput ? stripAccents(searchInput.value) : "";
            if (clearBtn && searchInput) {
                clearBtn.hidden = !searchInput.value;
            }
            var shown = 0;
            items.forEach(function (el) {
                var haystack = stripAccents(el.getAttribute("data-pc-search-text") || el.textContent);
                var cat = el.getAttribute("data-pc-category") || "ALL";
                var matchQuery = !query || haystack.indexOf(query) !== -1;
                var matchCat = activeFilter === "ALL" || cat === activeFilter || cat.split(/\s+/).indexOf(activeFilter) !== -1;
                var visible = matchQuery && matchCat;
                el.hidden = !visible;
                if (visible) shown++;
            });
            if (counterEl) {
                counterEl.textContent = shown + " / " + items.length;
            }
            if (noMatchEl) {
                noMatchEl.hidden = shown > 0;
            }
        }

        if (searchInput) {
            searchInput.addEventListener("input", applyFilters);
        }
        if (clearBtn && searchInput) {
            clearBtn.addEventListener("click", function () {
                searchInput.value = "";
                applyFilters();
                searchInput.focus();
            });
        }
        filterBtns.forEach(function (btn) {
            btn.addEventListener("click", function () {
                activeFilter = btn.getAttribute("data-pc-client-filter") || "ALL";
                filterBtns.forEach(function (b) {
                    b.classList.toggle("active", b === btn);
                });
                applyFilters();
            });
        });

        applyFilters();
    });

    /* 2. Shared native <dialog> helper */
    function bindDialogBackdropAndClose(dialog) {
        if (!dialog) return;
        dialog.querySelectorAll("[data-close-dialog]").forEach(function (btn) {
            btn.addEventListener("click", function () {
                dialog.close();
            });
        });
        dialog.addEventListener("click", function (ev) {
            if (ev.target !== dialog) return;
            var rect = dialog.getBoundingClientRect();
            if (ev.clientX < rect.left || ev.clientX > rect.right || ev.clientY < rect.top || ev.clientY > rect.bottom) {
                dialog.close();
            }
        });
    }

    /* 3. Cancel Appointment Modal (/customer/lich-hen) */
    var cancelDialog = document.getElementById("pcCancelApptDialog");
    if (cancelDialog && typeof cancelDialog.showModal === "function") {
        bindDialogBackdropAndClose(cancelDialog);
        var cancelIdInput = document.getElementById("pcCancelApptId");
        var cancelLabelEl = document.getElementById("pcCancelApptLabel");
        var cancelReasonInput = document.getElementById("pcCancelReasonInput");
        var cancelPaidWarn = document.getElementById("pcCancelPaidWarn");
        var cancelPaidAmt = document.getElementById("pcCancelPaidAmt");

        document.querySelectorAll("[data-open-cancel-modal]").forEach(function (btn) {
            btn.hidden = false;
            var fallbackDetails = btn.nextElementSibling;
            if (fallbackDetails && fallbackDetails.tagName === "DETAILS") {
                fallbackDetails.hidden = true;
            }
            btn.addEventListener("click", function () {
                var apptId = btn.getAttribute("data-appt-id") || "";
                var petName = btn.getAttribute("data-pet-name") || "";
                var paidFormatted = btn.getAttribute("data-paid-formatted") || "";
                var hasPaid = btn.getAttribute("data-has-paid") === "true";

                if (cancelIdInput) cancelIdInput.value = apptId;
                if (cancelLabelEl) cancelLabelEl.textContent = "#" + apptId + (petName ? " — Bé " + petName : "");
                if (cancelReasonInput) cancelReasonInput.value = "";
                if (cancelPaidWarn) cancelPaidWarn.hidden = !hasPaid;
                if (cancelPaidAmt) cancelPaidAmt.textContent = paidFormatted;

                cancelDialog.showModal();
                if (cancelReasonInput) cancelReasonInput.focus();
            });
        });

        cancelDialog.querySelectorAll("[data-fill-reason]").forEach(function (chip) {
            chip.addEventListener("click", function () {
                if (!cancelReasonInput) return;
                cancelReasonInput.value = chip.getAttribute("data-fill-reason") || "";
                cancelReasonInput.focus();
            });
        });
    }

    /* 4. Delete Pet Confirmation Modal (/customer/thu-cung) */
    var deletePetDialog = document.getElementById("pcDeletePetDialog");
    if (deletePetDialog && typeof deletePetDialog.showModal === "function") {
        bindDialogBackdropAndClose(deletePetDialog);
        var delPetIdInput = document.getElementById("pcDeletePetId");
        var delPetNameEl = document.getElementById("pcDeletePetName");

        document.querySelectorAll("[data-open-delete-pet]").forEach(function (btn) {
            btn.hidden = false;
            var inlineForm = btn.nextElementSibling;
            if (inlineForm && inlineForm.tagName === "FORM") {
                inlineForm.hidden = true;
            }
            btn.addEventListener("click", function () {
                if (delPetIdInput) delPetIdInput.value = btn.getAttribute("data-pet-id") || "";
                if (delPetNameEl) delPetNameEl.textContent = btn.getAttribute("data-pet-name") || "";
                deletePetDialog.showModal();
            });
        });
    }

    /* 5. Pet quick-fill species & breed buttons (/customer/thu-cung) */
    document.querySelectorAll("[data-set-input]").forEach(function (btn) {
        btn.addEventListener("click", function () {
            var targetId = btn.getAttribute("data-set-input");
            var val = btn.getAttribute("data-set-value") || "";
            var input = targetId ? document.getElementById(targetId) : null;
            if (input) {
                input.value = val;
                input.focus();
            }
        });
    });

    /* 6. Payment smart calculator, method cards & clipboard copy (/customer/thanh-toan) */
    var payApptSelect = document.getElementById("payApptSelect");
    var payAmountInput = document.getElementById("payAmount");
    var payRemReadout = document.getElementById("payRemainingReadout");
    if (payApptSelect && payAmountInput) {
        var getSelectedRemaining = function () {
            var opt = payApptSelect.options[payApptSelect.selectedIndex];
            if (!opt) return 0;
            var raw = parseFloat(opt.getAttribute("data-remaining") || "0");
            return isNaN(raw) ? 0 : raw;
        };

        var syncPaymentAppointment = function () {
            var opt = payApptSelect.options[payApptSelect.selectedIndex];
            var rem = getSelectedRemaining();
            if (rem > 0) {
                payAmountInput.max = rem;
                payAmountInput.value = Math.round(rem);
            }
            if (payRemReadout && opt) {
                payRemReadout.textContent = opt.getAttribute("data-remaining-formatted") || (rem.toLocaleString("vi-VN") + " đ");
            }
        };

        payApptSelect.addEventListener("change", syncPaymentAppointment);
        syncPaymentAppointment();

        document.querySelectorAll("[data-pay-ratio]").forEach(function (chip) {
            chip.addEventListener("click", function () {
                var ratio = parseFloat(chip.getAttribute("data-pay-ratio") || "1");
                var rem = getSelectedRemaining();
                if (rem > 0 && !isNaN(ratio)) {
                    var computed = Math.max(1, Math.round(rem * ratio));
                    if (computed > rem) computed = Math.floor(rem);
                    payAmountInput.value = computed;
                }
            });
        });

        document.querySelectorAll("[data-select-pay-appt]").forEach(function (btn) {
            btn.addEventListener("click", function () {
                var id = btn.getAttribute("data-select-pay-appt");
                if (!id) return;
                payApptSelect.value = id;
                syncPaymentAppointment();
                payApptSelect.scrollIntoView({ behavior: "smooth", block: "center" });
                payAmountInput.focus({ preventScroll: true });
            });
        });
    }

    var methodRadios = document.querySelectorAll('input[name="method"][data-method-card]');
    var onlineInstantBox = document.getElementById("pcOnlineInstantWrap");
    if (methodRadios.length) {
        var syncMethodCards = function () {
            var selectedVal = "ONLINE";
            methodRadios.forEach(function (r) {
                var card = r.closest(".pc-method-card");
                if (card) card.classList.toggle("is-selected", r.checked);
                if (r.checked) selectedVal = r.value;
            });
            if (onlineInstantBox) {
                onlineInstantBox.hidden = selectedVal !== "ONLINE";
            }
        };
        methodRadios.forEach(function (r) {
            r.addEventListener("change", syncMethodCards);
        });
        syncMethodCards();
    }

    document.querySelectorAll("[data-copy-text]").forEach(function (btn) {
        btn.addEventListener("click", function () {
            var text = btn.getAttribute("data-copy-text") || "";
            if (!text || !navigator.clipboard) return;
            var labelEl = btn.querySelector("[data-copy-label]");
            var original = labelEl ? labelEl.textContent : "";
            navigator.clipboard.writeText(text).then(function () {
                if (labelEl) {
                    labelEl.textContent = "Đã sao chép!";
                    setTimeout(function () {
                        labelEl.textContent = original;
                    }, 1600);
                }
            });
        });
    });

    /* 7. Review star sentiment, quick comment tags & char counter (/customer/danh-gia) */
    var starLabels = {
        "5": "5/5 — Tuyệt vời xuất sắc!",
        "4": "4/5 — Hài lòng tốt",
        "3": "3/5 — Bình thường, ổn",
        "2": "2/5 — Cần cải thiện thêm",
        "1": "1/5 — Trải nghiệm chưa tốt"
    };
    var sentimentEl = document.getElementById("pcStarSentiment");
    document.querySelectorAll('input[name="rating"]').forEach(function (radio) {
        radio.addEventListener("change", function () {
            if (sentimentEl && radio.checked) {
                sentimentEl.textContent = starLabels[radio.value] || "";
            }
        });
    });

    var reviewTextarea = document.getElementById("reviewComment");
    var reviewCharCount = document.getElementById("pcReviewCharCount");
    if (reviewTextarea) {
        var updateCount = function () {
            if (reviewCharCount) {
                reviewCharCount.textContent = reviewTextarea.value.length + " / 1000";
            }
        };
        reviewTextarea.addEventListener("input", updateCount);
        updateCount();

        document.querySelectorAll("[data-append-comment]").forEach(function (tagBtn) {
            tagBtn.addEventListener("click", function () {
                var snippet = tagBtn.getAttribute("data-append-comment") || "";
                if (!snippet) return;
                var cur = reviewTextarea.value.trim();
                if (cur.indexOf(snippet) !== -1) return;
                var next = cur ? (cur + (/[.!?]$/.test(cur) ? " " : ". ") + snippet + ".") : (snippet + ".");
                if (next.length <= 1000) {
                    reviewTextarea.value = next;
                    updateCount();
                    reviewTextarea.focus();
                }
            });
        });
    }

    /* 8. Edit Review Modal (/customer/danh-gia) */
    var editReviewDialog = document.getElementById("pcEditReviewDialog");
    if (editReviewDialog && typeof editReviewDialog.showModal === "function") {
        bindDialogBackdropAndClose(editReviewDialog);
        var editReviewIdInput = document.getElementById("pcEditReviewId");
        var editReviewLabelEl = document.getElementById("pcEditReviewLabel");
        var editCommentEl = document.getElementById("pcEditReviewComment");
        var editCharCountEl = document.getElementById("pcEditReviewCharCount");
        var editSentimentEl = document.getElementById("pcEditStarSentiment");

        var updateEditReviewCount = function () {
            if (editCommentEl && editCharCountEl) {
                editCharCountEl.textContent = editCommentEl.value.length + " / 1000";
            }
        };
        if (editCommentEl) {
            editCommentEl.addEventListener("input", updateEditReviewCount);
        }

        editReviewDialog.querySelectorAll('input[name="rating"]').forEach(function (radio) {
            radio.addEventListener("change", function () {
                if (editSentimentEl && radio.checked) {
                    editSentimentEl.textContent = starLabels[radio.value] || "";
                }
            });
        });

        document.querySelectorAll("[data-open-edit-review]").forEach(function (btn) {
            btn.hidden = false;
            var fallbackDetails = btn.nextElementSibling;
            if (fallbackDetails && fallbackDetails.tagName === "DETAILS") {
                fallbackDetails.hidden = true;
            }
            btn.addEventListener("click", function () {
                var reviewId = btn.getAttribute("data-review-id") || "";
                var apptId = btn.getAttribute("data-appt-id") || "";
                var petName = btn.getAttribute("data-pet-name") || "";
                var rating = btn.getAttribute("data-rating") || "5";
                var comment = btn.getAttribute("data-comment") || "";

                if (editReviewIdInput) editReviewIdInput.value = reviewId;
                if (editReviewLabelEl) {
                    editReviewLabelEl.textContent = "#" + apptId + (petName ? " — Bé " + petName : "");
                }
                if (editCommentEl) editCommentEl.value = comment;
                updateEditReviewCount();

                var starInput = document.getElementById("editStar" + rating);
                if (starInput) starInput.checked = true;
                if (editSentimentEl) editSentimentEl.textContent = starLabels[rating] || "";

                editReviewDialog.showModal();
                if (editCommentEl) editCommentEl.focus();
            });
        });
    }

    /* 9. Auto-scroll & highlight deep-linked appointment (#appt-123) */
    if (window.location.hash && window.location.hash.indexOf("#appt-") === 0) {
        var targetCard = document.querySelector(window.location.hash);
        if (targetCard) {
            targetCard.classList.add("is-highlighted");
            setTimeout(function () {
                targetCard.scrollIntoView({ behavior: "smooth", block: "center" });
            }, 120);
        }
    }
})();
