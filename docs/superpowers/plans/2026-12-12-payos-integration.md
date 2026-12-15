# Tích hợp PayOS cho thanh toán Online — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace PetCare's simulated ONLINE payment confirmation with a real
PayOS checkout: the customer actually pays via PayOS's hosted page, and the
server verifies the real payment status with PayOS's API before marking a
charge PAID — no webhook, since the project runs on a local machine with no
public domain.

**Architecture:** A thin `PayOSGateway` interface (mirroring the existing
`PaymentDAO` seam) is implemented by a new `PayOSClient` wrapping the
`vn.payos:payos-java` SDK. `PaymentService` gains a `createPayOSCheckoutUrl`
method (creates the PayOS link, returns the URL to redirect to) and its
existing `confirmOnlinePayment` is changed to call PayOS's "get payment
status" endpoint instead of trusting the caller. `ThanhToanServlet` redirects
the browser to PayOS on initiate, and handles PayOS's Return URL (a plain
GET redirect back to the same page) by calling `confirmOnlinePayment` or
`cancelPendingPayment` depending on whether the customer paid or cancelled.

**Tech Stack:** Java 17, Jakarta Servlet/JSP, SQL Server, `vn.payos:payos-java:2.0.1`.

**Spec:** `docs/superpowers/specs/2026-12-12-payos-integration-design.md`

## Global Constraints

- Java 17 / Maven / plain Jakarta Servlet 6 — no Spring, no new web framework.
- Config via `ConfigUtil.get(key, envVar, fallback)`; template placeholders
  (`CHANGE_ME`) go in `src/main/resources/application.properties` (committed);
  real values already exist in `application-local.properties` (git-ignored,
  verified present: `payos.client.id`, `payos.api.key`, `payos.checksum.key`).
- No new DB columns or tables. Reuse `Payments.transaction_ref` exactly as it
  works today; do not change `dbo.RecordPayment` or `dbo.SetPaymentStatus`.
- Dependency: `vn.payos:payos-java:2.0.1` (Maven Central).
- The 3 PayOS keys are a **live merchant account** — real money moves on
  every successful checkout. No automated test (JUnit/CI) may call PayOS's
  real API. Manual end-to-end verification must use the smallest sensible
  VND amount and run only once per behavior, not in a loop.
- No webhook, no ngrok, no cron/scheduler — Return URL + one manual
  "Kiểm tra lại trạng thái" recheck path only.
- Never log `payos.api.key` or `payos.checksum.key` values.
- `settleAtCounter()` (staff counter ONLINE) and the entire CASH flow
  (`PaymentDAOImpl.confirmCounterCash`, `dbo.ConfirmCounterCash`,
  `/staff/thu-tien`) are out of scope — do not modify them.
- After the last task, update `PROJECT_STRUCTURE.md` and `dalam.md`
  (required by the project's `CLAUDE.md`).

## Review Focus

- PayOS unreachable/errors while creating the checkout link → the
  just-created PENDING charge must not become an orphan the customer can
  never act on again; it must be auto-cancelled (FAILED) before the error
  is surfaced. (Task 2)
- Re-confirming a payment that is already PAID (stale Return URL reload,
  double-click) → a friendly "already final" error, no second PayOS call,
  no crash. (Task 2)
- A payment amount with a non-zero VND fraction (e.g. `150000.50`) → must be
  rounded to a whole number before being sent to PayOS (PayOS amounts are
  integer VND), never truncated silently or sent as-is. (Task 2)
- PayOS reports any status string other than the literal `"PAID"` (e.g.
  `"PROCESSING"`, `"PENDING"`, `"CANCELLED"`) → treated uniformly as "not
  paid yet", never matched against an incomplete enum of known values.
  (Task 2)
- `paymentId` on the Return URL or the recheck form belongs to a different
  customer (tampering, or a stale link) → rejected by the existing
  ownership-scoped DAO lookup before any PayOS call is made. (Task 2)

---

## Task 1: PayOS configuration and low-level client

**Files:**
- Modify: `pom.xml` (add dependency)
- Modify: `src/main/resources/application.properties` (add placeholders)
- Create: `src/main/java/com/petcare/services/PayOSGateway.java`
- Create: `src/main/java/com/petcare/utils/PayOSClient.java`

**Interfaces:**
- Produces: `PayOSGateway` interface —
  `PaymentLinkResult createPaymentLink(long orderCode, BigDecimal amount, String description, String returnUrl, String cancelUrl) throws IOException`
  and `String getPaymentStatus(long orderCode) throws IOException`; nested
  record `PayOSGateway.PaymentLinkResult(String checkoutUrl, long orderCode)`.
- Produces: `PayOSClient` — public no-arg constructor, implements
  `PayOSGateway`; throws `IllegalStateException` immediately if
  `payos.client.id` / `payos.api.key` / `payos.checksum.key` are missing or
  still `CHANGE_ME`.

- [ ] **Step 1: Add the PayOS SDK dependency**

In `pom.xml`, inside `<dependencies>`, add:

```xml
<dependency>
  <groupId>vn.payos</groupId>
  <artifactId>payos-java</artifactId>
  <version>2.0.1</version>
</dependency>
```

If Maven times out resolving it (the project has hit this before with
`angus-mail`), delete the matching `*.lastUpdated` file under
`~/.m2/repository/vn/payos/` and retry; if it still cannot resolve, fall
back to calling PayOS's REST API directly with `java.net.http.HttpClient`
in Step 4/5 below, following the exact pattern `CloudinaryUtil` already
uses in this project (pure-JDK `HttpClient`, manual JSON field extraction
via regex, HMAC computed with `javax.crypto.Mac` — no new JSON/HTTP
dependency needed either way).

- [ ] **Step 2: Add template placeholders to `application.properties`**

Append, matching the existing `cloudinary.*` block's style:

```properties
# PayOS payment gateway (https://payos.vn). Real credentials go in
# application-local.properties (git-ignored) — never commit real values here.
payos.client.id=CHANGE_ME
payos.api.key=CHANGE_ME
payos.checksum.key=CHANGE_ME
```

- [ ] **Step 3: Define `PayOSGateway`**

```java
package com.petcare.services;

import java.io.IOException;
import java.math.BigDecimal;

public interface PayOSGateway {
    PaymentLinkResult createPaymentLink(long orderCode, BigDecimal amount, String description,
                                         String returnUrl, String cancelUrl) throws IOException;

    String getPaymentStatus(long orderCode) throws IOException;

    record PaymentLinkResult(String checkoutUrl, long orderCode) { }
}
```

- [ ] **Step 4: Implement `PayOSClient.createPaymentLink(...)`**

In `src/main/java/com/petcare/utils/PayOSClient.java`, follow
`CloudinaryUtil`'s structure: a private static method reading
`payos.client.id` / `payos.api.key` / `payos.checksum.key` via
`ConfigUtil.get(key, ENV_NAME, "")`, throwing `IllegalStateException` (Vietnamese
message) if any is blank or equals `"CHANGE_ME"` (case-insensitive) — build
the SDK's `vn.payos.PayOS` instance from those 3 values once, in the
constructor. `createPaymentLink` builds a
`vn.payos.model.v2.paymentRequests.CreatePaymentLinkRequest` with
`orderCode`, `amount` (VND, whole number — caller passes an already-rounded
`BigDecimal`, convert with `longValueExact()`), `description`, `returnUrl`,
`cancelUrl`, calls `payOS.paymentRequests().create(request)`, and returns
`new PayOSGateway.PaymentLinkResult(result.getCheckoutUrl(), orderCode)`.
Catch any exception the SDK throws, log it with SLF4J at `warn` (message
only, never the request/response body, never the API keys), and rethrow as
`IOException("Không thể tạo liên kết thanh toán PayOS. Vui lòng thử lại.", e)`.

- [ ] **Step 5: Implement `PayOSClient.getPaymentStatus(long orderCode)`**

Look up the exact method the installed `payos-java:2.0.1` SDK exposes for
`GET /v2/payment-requests/{id}` (its Java SDK docs confirm `create()` and
`webhooks().verify()` exist; the retrieval method's exact name must be
confirmed from the installed jar's javadoc/source — likely under
`payOS.paymentRequests()`). Call it with `orderCode`, read the response's
`status` field, and return it as-is (expected values include `"PENDING"`,
`"PAID"`, `"PROCESSING"`, `"CANCELLED"` — do not translate or validate
against an enum here, the caller decides what counts as paid). If the SDK
has no such method, call
`GET https://api-merchant.payos.vn/v2/payment-requests/{orderCode}` directly
with `java.net.http.HttpClient`, headers `x-client-id` / `x-api-key`,
and extract `data.status` from the JSON body with a regex, mirroring
`CloudinaryUtil.extractJsonString`. Same exception handling as Step 4,
message `"Không thể kiểm tra trạng thái thanh toán PayOS. Vui lòng thử lại."`.

- [ ] **Step 6: Compile**

Run: `mvn -q compile` (or the project's IntelliJ-bundled Maven, per
`dalam.md`'s documented command)
Expected: BUILD SUCCESS, no errors in the two new files.

- [ ] **Step 7: Commit**

```bash
git add pom.xml src/main/resources/application.properties src/main/java/com/petcare/services/PayOSGateway.java src/main/java/com/petcare/utils/PayOSClient.java
git commit -m "feat: add PayOS SDK dependency and low-level client"
```

---

## Task 2: PaymentService — real PayOS checkout + verified confirmation

**Files:**
- Modify: `src/main/java/com/petcare/services/PaymentService.java`
- Test: `src/test/java/com/petcare/services/PaymentServiceTest.java`

**Interfaces:**
- Consumes: `PayOSGateway` and `PayOSGateway.PaymentLinkResult` from Task 1;
  `PayOSClient` (Task 1) as the production default.
- Produces:
  `PaymentService.createPayOSCheckoutUrl(int customerId, int paymentId, String returnUrl, String cancelUrl): String throws SQLException, IOException`
  and the changed
  `PaymentService.confirmOnlinePayment(int customerId, int paymentId): Payments throws SQLException, IOException`
  (signature widened with `IOException`) — both used by Task 3's servlet.

- [ ] **Step 1: Write the failing tests for `createPayOSCheckoutUrl`**

Add to `PaymentServiceTest.java`, using the same `Proxy.newProxyInstance`
mocking style already used for `PaymentDAO` in this file, but mocking
`PayOSGateway` too:

```java
@Test
void createPayOSCheckoutUrlRoundsAmountAndReturnsCheckoutUrl() throws Exception {
    Payments pendingOnline = new Payments();
    pendingOnline.setPaymentId(77);
    pendingOnline.setAppointmentId(10);
    pendingOnline.setAmount(new BigDecimal("150000.50"));
    pendingOnline.setMethod(Payments.METHOD_ONLINE);
    pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
    pendingOnline.setStatus(Payments.STATUS_PENDING);

    AtomicReference<BigDecimal> capturedAmount = new AtomicReference<>();
    AtomicReference<Long> capturedOrderCode = new AtomicReference<>();

    PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
            (p, m, a) -> "findByIdForCustomer".equals(m.getName()) ? pendingOnline : null);
    PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
            (p, m, a) -> {
                if ("createPaymentLink".equals(m.getName())) {
                    capturedOrderCode.set((Long) a[0]);
                    capturedAmount.set((BigDecimal) a[1]);
                    return new PayOSGateway.PaymentLinkResult("https://pay.payos.vn/web/abc", (Long) a[0]);
                }
                return null;
            });

    PaymentService service = new PaymentService(dao, gateway);
    String checkoutUrl = service.createPayOSCheckoutUrl(1, 77, "https://x/return", "https://x/return");

    assertEquals("https://pay.payos.vn/web/abc", checkoutUrl);
    assertEquals(77L, capturedOrderCode.get());
    assertEquals(new BigDecimal("150001"), capturedAmount.get()); // HALF_UP rounding
}

@Test
void createPayOSCheckoutUrlRejectsNonOnlineOrNonPending() {
    Payments cash = new Payments();
    cash.setPaymentId(1);
    cash.setMethod(Payments.METHOD_CASH);
    cash.setStatus(Payments.STATUS_PENDING);

    Payments alreadyPaid = new Payments();
    alreadyPaid.setPaymentId(2);
    alreadyPaid.setMethod(Payments.METHOD_ONLINE);
    alreadyPaid.setStatus(Payments.STATUS_PAID);

    PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
            (p, m, a) -> {
                int pid = (Integer) a[0];
                if ("findByIdForCustomer".equals(m.getName())) {
                    return pid == 1 ? cash : (pid == 2 ? alreadyPaid : null);
                }
                return null;
            });
    PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class}, (p, m, a) -> null);

    PaymentService service = new PaymentService(dao, gateway);
    assertThrows(IllegalArgumentException.class, () -> service.createPayOSCheckoutUrl(1, 1, "r", "c"));
    assertThrows(IllegalArgumentException.class, () -> service.createPayOSCheckoutUrl(1, 2, "r", "c"));
    assertThrows(IllegalArgumentException.class, () -> service.createPayOSCheckoutUrl(1, 999, "r", "c"));
}

@Test
void createPayOSCheckoutUrlCancelsPendingChargeWhenPayOSFails() {
    Payments pendingOnline = new Payments();
    pendingOnline.setPaymentId(77);
    pendingOnline.setAmount(new BigDecimal("150000"));
    pendingOnline.setMethod(Payments.METHOD_ONLINE);
    pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
    pendingOnline.setStatus(Payments.STATUS_PENDING);

    AtomicReference<String> capturedStatus = new AtomicReference<>();
    PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
            (p, m, a) -> switch (m.getName()) {
                case "findByIdForCustomer" -> pendingOnline;
                case "setStatus" -> { capturedStatus.set((String) a[1]); yield null; }
                default -> null;
            });
    PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
            (p, m, a) -> { throw new IOException("PayOS down"); });

    PaymentService service = new PaymentService(dao, gateway);
    assertThrows(IOException.class, () -> service.createPayOSCheckoutUrl(1, 77, "r", "c"));
    assertEquals(Payments.STATUS_FAILED, capturedStatus.get());
}
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `mvn -q test -Dtest=PaymentServiceTest`
Expected: compile error (`createPayOSCheckoutUrl` / the new constructor / `PayOSGateway` import don't exist yet).

- [ ] **Step 3: Add the `PayOSGateway`-aware constructor**

```java
private final PayOSGateway payOSGateway;

public PaymentService() {
    this(new PaymentDAOImpl(), new PayOSClient());
}

public PaymentService(PaymentDAO paymentDAO) {
    this(paymentDAO, new PayOSClient());
}

public PaymentService(PaymentDAO paymentDAO, PayOSGateway payOSGateway) {
    this.paymentDAO = paymentDAO;
    this.payOSGateway = payOSGateway;
}
```

- [ ] **Step 4: Implement `createPayOSCheckoutUrl(int customerId, int paymentId, String returnUrl, String cancelUrl)`**

Load the payment with `paymentDAO.findByIdForCustomer(paymentId, customerId)`.
Guard in this order, each throwing `IllegalArgumentException` with a
Vietnamese message on failure (reuse `getStatusLabel()` for the last one):
payment `== null`; `!Payments.METHOD_ONLINE.equals(payment.getMethod())`;
`!Payments.STATUS_PENDING.equals(payment.getStatus())`. Round the amount to
whole VND with `payment.getAmount().setScale(0, RoundingMode.HALF_UP)`.
Build a short description (e.g. `"PetCare LH" + payment.getAppointmentId()`,
truncated defensively to 25 characters — PayOS's exact description limit
should be confirmed from the SDK's own validation error if it rejects a
longer one). Call
`payOSGateway.createPaymentLink(paymentId, roundedAmount, description, returnUrl, cancelUrl)`.
On `IOException` from that call: call `cancelPendingPayment(customerId, paymentId)`
to move the orphaned PENDING charge to FAILED (swallow any exception from
that cleanup call itself, so the original `IOException` is what propagates),
then rethrow the original `IOException`. On success, return
`result.checkoutUrl()`.

- [ ] **Step 5: Run the 3 new tests to verify they pass**

Run: `mvn -q test -Dtest=PaymentServiceTest`
Expected: PASS for `createPayOSCheckoutUrlRoundsAmountAndReturnsCheckoutUrl`,
`createPayOSCheckoutUrlRejectsNonOnlineOrNonPending`,
`createPayOSCheckoutUrlCancelsPendingChargeWhenPayOSFails`.

- [ ] **Step 6: Update `onlinePaymentGeneratesTransactionRefAndCanBeConfirmed` and write 2 new confirm tests**

The existing test constructs `new PaymentService(dao)` and expects
`confirmOnlinePayment(1, 77)` to succeed unconditionally — that assumption
is no longer true. Change its DAO/gateway wiring to
`new PaymentService(dao, gateway)` where `gateway`'s `getPaymentStatus`
returns `"PAID"`, keeping the rest of the test (and its assertions) as-is.

Add:

```java
@Test
void confirmOnlinePaymentRejectsWhenPayOSNotYetPaid() {
    Payments pendingOnline = new Payments();
    pendingOnline.setPaymentId(77);
    pendingOnline.setMethod(Payments.METHOD_ONLINE);
    pendingOnline.setPaymentType(Payments.TYPE_CHARGE);
    pendingOnline.setStatus(Payments.STATUS_PENDING);

    AtomicBoolean setStatusCalled = new AtomicBoolean(false);
    PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
            (p, m, a) -> switch (m.getName()) {
                case "findByIdForCustomer" -> pendingOnline;
                case "setStatus" -> { setStatusCalled.set(true); yield null; }
                default -> null;
            });
    PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
            (p, m, a) -> "PROCESSING");

    PaymentService service = new PaymentService(dao, gateway);
    assertThrows(IllegalArgumentException.class, () -> service.confirmOnlinePayment(1, 77));
    assertFalse(setStatusCalled.get());
}

@Test
void confirmOnlinePaymentOnAlreadyPaidPaymentNeverCallsPayOSAgain() {
    Payments alreadyPaid = new Payments();
    alreadyPaid.setPaymentId(77);
    alreadyPaid.setMethod(Payments.METHOD_ONLINE);
    alreadyPaid.setPaymentType(Payments.TYPE_CHARGE);
    alreadyPaid.setStatus(Payments.STATUS_PAID);

    AtomicBoolean gatewayCalled = new AtomicBoolean(false);
    PaymentDAO dao = (PaymentDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PaymentDAO.class},
            (p, m, a) -> "findByIdForCustomer".equals(m.getName()) ? alreadyPaid : null);
    PayOSGateway gateway = (PayOSGateway) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{PayOSGateway.class},
            (p, m, a) -> { gatewayCalled.set(true); return "PAID"; });

    PaymentService service = new PaymentService(dao, gateway);
    assertThrows(IllegalArgumentException.class, () -> service.confirmOnlinePayment(1, 77));
    assertFalse(gatewayCalled.get());
}
```

- [ ] **Step 7: Implement the `confirmOnlinePayment` change**

Keep every existing guard in `confirmOnlinePayment` exactly as-is and in the
same order (payment null check, CASH rejection, non-PENDING rejection).
Immediately after those guards pass (so a CASH payment or an already-final
payment never reaches this line) and before the existing
`paymentDAO.setStatus(...)` call, insert:

```java
String payosStatus = payOSGateway.getPaymentStatus(paymentId);
if (!Payments.STATUS_PAID.equals(payosStatus)) {
    throw new IllegalArgumentException(
            "PayOS chưa ghi nhận thanh toán này (trạng thái: " + payosStatus
                    + "). Vui lòng hoàn tất thanh toán trên PayOS rồi kiểm tra lại.");
}
```

Widen the method's `throws` clause to `SQLException, IOException`.

- [ ] **Step 8: Run all `PaymentServiceTest` tests**

Run: `mvn -q test -Dtest=PaymentServiceTest`
Expected: all tests PASS (the 3 pre-existing CASH/cancel tests unaffected,
the updated ONLINE test and the 4 new tests passing).

- [ ] **Step 9: Commit**

```bash
git add src/main/java/com/petcare/services/PaymentService.java src/test/java/com/petcare/services/PaymentServiceTest.java
git commit -m "feat: verify PayOS payment status before confirming ONLINE charges"
```

---

## Task 3: Wire ThanhToanServlet to PayOS, drop the simulated flow

**Files:**
- Modify: `src/main/java/com/petcare/controllers/ThanhToanServlet.java`
- Modify: `src/main/webapp/customer/thanhToan.jsp`
- Modify: `PROJECT_STRUCTURE.md`, `dalam.md`

**Interfaces:**
- Consumes: `PaymentService.createPayOSCheckoutUrl(...)` and the changed
  `PaymentService.confirmOnlinePayment(...)` from Task 2. No new
  `PaymentService` methods are added in this task.

- [ ] **Step 1: Remove the simulated "instant confirm" branch**

In `handleInitiatePayment`, delete the `instantOnline` variable and the
`if (instantOnline) { ... } else { ... }` split for the `METHOD_ONLINE`
branch (currently around line 118-135) — the ONLINE branch no longer ever
calls `confirmOnlinePayment` inline. Remove the now-unused
`legacyInstantOnline` parameter and its only caller
(`handleInitiatePayment(request, session, customerId, customerName, action.isEmpty())`
→ drop the trailing boolean argument).

- [ ] **Step 2: Change `handleInitiatePayment` to return the PayOS checkout URL**

`handleInitiatePayment` currently returns `void`. Change its signature to
`private String handleInitiatePayment(HttpServletRequest request, HttpSession session, int customerId, String customerName) throws SQLException`
(the `legacyInstantOnline` parameter is already gone from Step 1). It
returns `null` in every case except one: a successful ONLINE initiate,
where it returns the PayOS `checkoutUrl` string. Still inside the method,
after `int paymentId = paymentService.initiatePayment(...)` and
`session.removeAttribute(SESSION_PAYMENT_KEY)`, replace the deleted ONLINE
branch with:

```java
if (Payments.METHOD_ONLINE.equals(method)) {
    String baseUrl = request.getScheme() + "://" + request.getServerName()
            + (("http".equals(request.getScheme()) && request.getServerPort() == 80)
               || ("https".equals(request.getScheme()) && request.getServerPort() == 443)
               ? "" : ":" + request.getServerPort())
            + request.getContextPath() + "/customer/thanh-toan";
    try {
        return paymentService.createPayOSCheckoutUrl(customerId, paymentId, baseUrl, baseUrl);
    } catch (java.io.IOException e) {
        session.setAttribute("payError", "Không thể kết nối tới PayOS. Vui lòng thử lại sau.");
        return null;
    }
}
// existing CASH branch below is unchanged, falls through to `return null;` at the method's end
```

- [ ] **Step 3: Have `doPost` redirect to the returned checkout URL**

In `doPost`'s `action.isEmpty() || "pay".equals(action)` branch, capture
`handleInitiatePayment(...)`'s return value. If it is non-null,
`response.sendRedirect(checkoutUrl); return;` immediately — skipping the
method's existing final `response.sendRedirect(.../customer/thanh-toan)`
for this one case only. Every other action (`confirmOnline`, `cancelPending`,
the CASH path, and the error path) keeps redirecting locally exactly as
today, since `handleInitiatePayment` returns `null` for all of them.

- [ ] **Step 4: Handle PayOS's Return URL in `doGet`**

PayOS redirects the customer's browser back with a plain GET carrying
`orderCode`, `status`, `cancel`, `id`, `code` query parameters. At the top
of `doGet`, after the existing `requireCustomer` check and before
`popFlash`/`loadPaymentData`, add:

```java
String orderCodeParam = trim(request.getParameter("orderCode"));
String cancelParam = trim(request.getParameter("cancel"));
if (!orderCodeParam.isEmpty() && !cancelParam.isEmpty()) {
    int paymentId = Integer.parseInt(orderCodeParam); // orderCode == our payment_id
    HttpSession session = request.getSession(true);
    try {
        if ("true".equalsIgnoreCase(cancelParam)) {
            paymentService.cancelPendingPayment(customerId, paymentId);
            session.setAttribute("paySuccess", "Bạn đã hủy thanh toán online.");
        } else {
            Payments settled = paymentService.confirmOnlinePayment(customerId, paymentId);
            session.setAttribute("paySuccess", "Thanh toán trực tuyến thành công! Giao dịch #"
                    + paymentId + " (" + settled.getFormattedAmount() + ") đã hoàn tất.");
            notifyPaid(customerId, SessionUtil.getCurrentUser(request).getFullName(),
                    settled.getAppointmentId(), paymentId, settled.getFormattedAmount());
        }
    } catch (IllegalArgumentException | SQLException | java.io.IOException e) {
        session.setAttribute("payError", e.getMessage());
    }
    response.sendRedirect(request.getContextPath() + "/customer/thanh-toan");
    return;
}
```

Wrap `Integer.parseInt(orderCodeParam)` so a malformed `orderCode` sets
`payError` and redirects the same way instead of throwing a 500 — a
`NumberFormatException` catch alongside the others covers it.

- [ ] **Step 5: Widen `doPost`'s existing catch to include `IOException`**

In the existing `catch (IllegalArgumentException | SQLException e)` block
in `doPost`, add `IOException` (from `confirmOnlinePayment`'s widened
signature, now reachable from the `"confirmOnline".equals(action)` branch
too — that branch is unchanged code, just now backed by a method that can
throw `IOException`).

- [ ] **Step 6: Update `thanhToan.jsp` — drop the simulated transfer card and checkbox**

Remove the `<div id="pcOnlineInstantWrap">...</div>` block (the
"Xác nhận hoàn tất thanh toán Online ngay trong 1 bước" checkbox) entirely.
Replace the `<c:when test="${p.method == 'ONLINE'}">` block's
`pc-transfer-card` content (the "Thông tin chuyển khoản mô phỏng" text and
the fake STK) with a short note: *"Nếu bạn đã thanh toán trên PayOS nhưng
trang chưa cập nhật, bấm 'Kiểm tra lại trạng thái' bên dưới."* Change the
button label from `✓ Xác nhận đã chuyển khoản` to `Kiểm tra lại trạng thái`
(the form, its `action=confirmOnline`, and its hidden `paymentId` field are
unchanged — Task 2 already made that action perform a real PayOS check).
Update the ONLINE method-choice card's subtitle from "Tự sinh mã giao dịch
chống trùng, xác nhận tức thì" to "Chuyển sang PayOS để quét QR / chuyển
khoản thật".

- [ ] **Step 7: Compile**

Run: `mvn -q compile`
Expected: BUILD SUCCESS.

- [ ] **Step 8: Manual end-to-end verification (live PayOS — run once, smallest amount)**

Start the app against the real PayOS merchant account. As a test customer
with one payable appointment:
1. Choose ONLINE, submit → browser lands on a real `pay.payos.vn` page
   showing a real QR/bank transfer for the exact amount. (Confirms Step 2-3.)
2. Pay the smallest sensible amount via the PayOS page, get redirected back
   to `/customer/thanh-toan` → see "Thanh toán trực tuyến thành công!" and
   the appointment's remaining balance decreased. (Confirms Step 4 and
   Task 2's `confirmOnlinePayment`.)
3. Repeat step 1, this time click "Hủy" on the PayOS page → redirected back
   with "Bạn đã hủy thanh toán online.", the charge shows as cancelled, not
   blocking a retry. (Confirms the `cancel=true` branch.)
4. Repeat step 1 once more, close the browser tab on PayOS's page *without*
   paying or cancelling, reopen `/customer/thanh-toan` → the charge shows
   under "Giao dịch đang chờ" with a "Kiểm tra lại trạng thái" button; pay
   it on a separate visit to the PayOS checkout link if still reachable, or
   verify the button correctly reports "chưa ghi nhận" while unpaid.
   (Confirms the manual-recheck path and Review Focus item 2/4.)

- [ ] **Step 9: Update project docs**

In `PROJECT_STRUCTURE.md`, update the `ThanhToanServlet.java` and
`PaymentService.java` bullet points (controllers/services sections) to
describe the real PayOS checkout + verified confirmation flow in place of
the old "mô phỏng" wording. In `dalam.md`, append a dated section
summarizing: what changed (real PayOS integration, no webhook, Return URL +
manual recheck), what was tested (the 4 manual scenarios from Step 8, with
actual amounts/payment IDs used), and any limitation observed (e.g. no
sandbox — every test moved real money).

- [ ] **Step 10: Commit**

```bash
git add src/main/java/com/petcare/controllers/ThanhToanServlet.java src/main/webapp/customer/thanhToan.jsp PROJECT_STRUCTURE.md dalam.md
git commit -m "feat: redirect ONLINE payments to PayOS and verify on return"
```
