package com.petcare.controllers;

import com.petcare.models.Notifications;
import com.petcare.models.Users;
import com.petcare.services.AuthService;
import com.petcare.services.NotificationService;
import com.petcare.utils.SessionUtil;
import com.petcare.utils.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.sql.SQLException;
import java.util.logging.Level;
import java.util.logging.Logger;

@WebServlet(name = "DatLaiMatKhauServlet", urlPatterns = {"/dat-lai-mat-khau", "/reset-mat-khau", "/doi-mat-khau"})
public class DatLaiMatKhauServlet extends HttpServlet {

    private static final Logger LOGGER = Logger.getLogger(DatLaiMatKhauServlet.class.getName());
    private static final long VERIFIED_WINDOW_MS = 10 * 60_000L;

    private static final String ATTR_STEP = "resetStep";
    private static final String ATTR_EMAIL = "resetEmail";
    private static final String ATTR_VERIFIED_UID = "resetVerifiedUserId";
    private static final String ATTR_VERIFIED_EMAIL = "resetVerifiedEmail";
    private static final String ATTR_VERIFIED_EXP = "resetVerifiedExpiresAt";
    private static final String ATTR_SUCCESS = "resetSuccess";
    private static final String ATTR_ERROR = "resetError";

    private final AuthService authService = new AuthService();
    private final NotificationService notificationService = new NotificationService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        popFlash(request, session);

        if ("email".equalsIgnoreCase(request.getParameter("step"))) {
            if (session != null) {
                session.setAttribute(ATTR_STEP, "email");
                clearVerifiedState(session);
            }
        }

        String step = "email";
        String email = "";
        if (session != null) {
            Object stepObj = session.getAttribute(ATTR_STEP);
            if (stepObj instanceof String s && ("email".equals(s) || "otp".equals(s) || "password".equals(s))) {
                step = s;
            }
            Object emailObj = session.getAttribute(ATTR_EMAIL);
            if (emailObj instanceof String e) {
                email = e;
            }

            if ("password".equals(step)) {
                if (!hasValidVerifiedSession(session)) {
                    clearVerifiedState(session);
                    session.setAttribute(ATTR_STEP, "email");
                    step = "email";
                    if (request.getAttribute("errorMessage") == null) {
                        request.setAttribute("errorMessage",
                                "Phiên xác thực OTP đã hết hạn. Vui lòng nhập email để nhận mã OTP mới.");
                    }
                } else {
                    Object verifiedEmailObj = session.getAttribute(ATTR_VERIFIED_EMAIL);
                    if (verifiedEmailObj instanceof String ve && !ve.isBlank()) {
                        email = ve;
                    }
                }
            } else if ("otp".equals(step) && email.isBlank()) {
                step = "email";
                session.setAttribute(ATTR_STEP, "email");
            }
        }

        Users loggedIn = SessionUtil.getCurrentUser(request);
        if (email.isBlank() && loggedIn != null && loggedIn.getEmail() != null) {
            email = loggedIn.getEmail();
        }

        request.setAttribute("step", step);
        request.setAttribute("email", email);
        request.setAttribute("identifier", email);
        request.setAttribute("isLoggedIn", loggedIn != null);
        request.getRequestDispatcher("/datLaiMatKhau.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        String action = trim(request.getParameter("action"));
        HttpSession session = request.getSession(true);
        Users loggedIn = SessionUtil.getCurrentUser(request);

        if ("changeEmail".equals(action)) {
            session.setAttribute(ATTR_STEP, "email");
            clearVerifiedState(session);
            response.sendRedirect(request.getContextPath() + "/reset-mat-khau?step=email");
            return;
        }

        if ("sendOtp".equals(action) || "resendOtp".equals(action)) {
            boolean isResend = "resendOtp".equals(action);
            String emailInput = trim(request.getParameter("email"));
            if (emailInput.isEmpty() && isResend) {
                Object saved = session.getAttribute(ATTR_EMAIL);
                if (saved instanceof String s) {
                    emailInput = s;
                }
            }
            if (emailInput.isEmpty() && loggedIn != null && loggedIn.getEmail() != null) {
                emailInput = loggedIn.getEmail();
            }

            try {
                authService.requestPasswordResetByEmail(
                        emailInput, loggedIn != null ? loggedIn.getUserId() : null);
                String normalized = ValidationUtil.normalizeEmail(emailInput);
                session.setAttribute(ATTR_EMAIL, normalized);
                session.setAttribute(ATTR_STEP, "otp");
                clearVerifiedState(session);
                session.setAttribute(ATTR_SUCCESS,
                        "Mã OTP 6 chữ số đã được gửi tới email " + normalized
                                + ". Vui lòng kiểm tra hộp thư (kể cả mục Spam) và nhập mã trong vòng 15 phút.");
            } catch (IllegalArgumentException | IllegalStateException e) {
                session.setAttribute(ATTR_EMAIL, emailInput);
                session.setAttribute(ATTR_STEP, isResend ? "otp" : "email");
                session.setAttribute(ATTR_ERROR, e.getMessage());
            } catch (SQLException e) {
                LOGGER.log(Level.SEVERE, "Gửi OTP đặt lại mật khẩu thất bại do lỗi cơ sở dữ liệu.", e);
                session.setAttribute(ATTR_EMAIL, emailInput);
                session.setAttribute(ATTR_STEP, isResend ? "otp" : "email");
                session.setAttribute(ATTR_ERROR, "Không thể xử lý yêu cầu lúc này. Vui lòng thử lại sau.");
            }
            response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
            return;
        }

        if ("verifyOtp".equals(action)) {
            String email = trim(request.getParameter("email"));
            if (email.isEmpty()) {
                Object saved = session.getAttribute(ATTR_EMAIL);
                if (saved instanceof String s) {
                    email = s;
                }
            }
            String otp = trim(request.getParameter("otp"));

            try {
                Users verified = authService.verifyPasswordResetOtp(email, otp);
                session.setAttribute(ATTR_EMAIL, verified.getEmail());
                session.setAttribute(ATTR_VERIFIED_UID, verified.getUserId());
                session.setAttribute(ATTR_VERIFIED_EMAIL, verified.getEmail());
                session.setAttribute(ATTR_VERIFIED_EXP, System.currentTimeMillis() + VERIFIED_WINDOW_MS);
                session.setAttribute(ATTR_STEP, "password");
                session.setAttribute(ATTR_SUCCESS,
                        "Xác thực mã OTP thành công! Vui lòng nhập mật khẩu mới cho tài khoản của bạn.");
            } catch (IllegalArgumentException e) {
                session.setAttribute(ATTR_EMAIL, email);
                session.setAttribute(ATTR_STEP, "otp");
                session.setAttribute(ATTR_ERROR, e.getMessage());
            } catch (SQLException e) {
                LOGGER.log(Level.SEVERE, "Xác thực OTP đặt lại mật khẩu thất bại.", e);
                session.setAttribute(ATTR_EMAIL, email);
                session.setAttribute(ATTR_STEP, "otp");
                session.setAttribute(ATTR_ERROR, "Không thể xác thực mã OTP lúc này. Vui lòng thử lại sau.");
            }
            response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
            return;
        }

        if ("resetPassword".equals(action)) {
            if (!hasValidVerifiedSession(session)) {
                clearVerifiedState(session);
                session.setAttribute(ATTR_STEP, "email");
                session.setAttribute(ATTR_ERROR,
                        "Phiên xác thực OTP đã hết hạn hoặc không hợp lệ. Vui lòng yêu cầu mã OTP mới.");
                response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
                return;
            }

            Integer verifiedUserId = (Integer) session.getAttribute(ATTR_VERIFIED_UID);
            String newPassword = request.getParameter("newPassword");
            String confirmPassword = request.getParameter("confirmPassword");
            newPassword = newPassword != null ? newPassword : "";
            confirmPassword = confirmPassword != null ? confirmPassword : "";

            if (!newPassword.equals(confirmPassword)) {
                session.setAttribute(ATTR_STEP, "password");
                session.setAttribute(ATTR_ERROR, "Mật khẩu nhập lại không khớp với mật khẩu vừa tạo.");
                response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
                return;
            }

            try {
                authService.completeVerifiedPasswordReset(verifiedUserId, newPassword);
                notificationService.notifyCustomer(
                        verifiedUserId,
                        null,
                        Notifications.TYPE_OTHER,
                        "password_reset",
                        "Đặt lại mật khẩu thành công",
                        "Mật khẩu tài khoản PetCare của bạn vừa được đặt lại qua mã OTP email.");
                clearAllResetSession(session);
                if (loggedIn != null) {
                    session.setAttribute("profileSuccess", "Reset mật khẩu qua Email OTP thành công!");
                    response.sendRedirect(request.getContextPath() + "/profile");
                } else {
                    session.setAttribute("successMessage",
                            "Đặt lại mật khẩu thành công. Vui lòng đăng nhập lại bằng mật khẩu mới.");
                    response.sendRedirect(request.getContextPath() + "/login");
                }
                return;
            } catch (IllegalArgumentException e) {
                session.setAttribute(ATTR_STEP, "password");
                session.setAttribute(ATTR_ERROR, e.getMessage());
            } catch (SQLException e) {
                LOGGER.log(Level.SEVERE, "Lưu mật khẩu mới thất bại.", e);
                session.setAttribute(ATTR_STEP, "password");
                session.setAttribute(ATTR_ERROR, "Không thể đặt lại mật khẩu lúc này. Vui lòng thử lại sau.");
            }
            response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
            return;
        }

        // Legacy one-step POST compatibility (identifier + otp + newPassword + confirmPassword)
        String identifier = trim(request.getParameter("identifier"));
        String otp = trim(request.getParameter("otp"));
        String newPassword = request.getParameter("newPassword");
        String confirmPassword = request.getParameter("confirmPassword");
        newPassword = (newPassword != null) ? newPassword : "";
        confirmPassword = (confirmPassword != null) ? confirmPassword : "";

        if (!newPassword.equals(confirmPassword)) {
            request.setAttribute("step", "email");
            request.setAttribute("email", identifier);
            request.setAttribute("identifier", identifier);
            request.setAttribute("errorMessage", "Mật khẩu nhập lại không khớp với mật khẩu vừa tạo.");
            request.getRequestDispatcher("/datLaiMatKhau.jsp").forward(request, response);
            return;
        }

        try {
            authService.resetPasswordWithOtp(identifier, otp, newPassword);
            clearAllResetSession(session);
            session.setAttribute("successMessage", "Đặt lại mật khẩu thành công. Vui lòng đăng nhập lại.");
            response.sendRedirect(request.getContextPath() + "/login");
        } catch (IllegalArgumentException e) {
            request.setAttribute("step", "email");
            request.setAttribute("email", identifier);
            request.setAttribute("identifier", identifier);
            request.setAttribute("errorMessage", e.getMessage());
            request.getRequestDispatcher("/datLaiMatKhau.jsp").forward(request, response);
        } catch (SQLException e) {
            request.setAttribute("step", "email");
            request.setAttribute("email", identifier);
            request.setAttribute("identifier", identifier);
            request.setAttribute("errorMessage", "Không thể đặt lại mật khẩu lúc này. Vui lòng thử lại sau.");
            request.getRequestDispatcher("/datLaiMatKhau.jsp").forward(request, response);
        }
    }

    private static boolean hasValidVerifiedSession(HttpSession session) {
        if (session == null) {
            return false;
        }
        Object uidObj = session.getAttribute(ATTR_VERIFIED_UID);
        Object expObj = session.getAttribute(ATTR_VERIFIED_EXP);
        return (uidObj instanceof Integer uid && uid > 0)
                && (expObj instanceof Long exp && exp > System.currentTimeMillis());
    }

    private static void popFlash(HttpServletRequest request, HttpSession session) {
        if (session == null) {
            return;
        }
        Object success = session.getAttribute(ATTR_SUCCESS);
        if (success == null) {
            success = session.getAttribute("resetNotice");
        }
        if (success != null) {
            request.setAttribute("successMessage", success);
            session.removeAttribute(ATTR_SUCCESS);
            session.removeAttribute("resetNotice");
        }
        Object error = session.getAttribute(ATTR_ERROR);
        if (error != null) {
            request.setAttribute("errorMessage", error);
            session.removeAttribute(ATTR_ERROR);
        }
    }

    private static void clearVerifiedState(HttpSession session) {
        session.removeAttribute(ATTR_VERIFIED_UID);
        session.removeAttribute(ATTR_VERIFIED_EMAIL);
        session.removeAttribute(ATTR_VERIFIED_EXP);
    }

    private static void clearAllResetSession(HttpSession session) {
        session.removeAttribute(ATTR_STEP);
        session.removeAttribute(ATTR_EMAIL);
        session.removeAttribute("resetIdentifier");
        session.removeAttribute("resetNotice");
        session.removeAttribute(ATTR_SUCCESS);
        session.removeAttribute(ATTR_ERROR);
        clearVerifiedState(session);
    }

    private static String trim(String s) {
        return s == null ? "" : s.trim();
    }
}
