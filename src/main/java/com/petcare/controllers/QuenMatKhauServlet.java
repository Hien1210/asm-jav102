package com.petcare.controllers;

import com.petcare.models.Users;
import com.petcare.services.AuthService;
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

@WebServlet(name = "QuenMatKhauServlet", urlPatterns = {"/quen-mat-khau"})
public class QuenMatKhauServlet extends HttpServlet {

    private static final Logger LOGGER = Logger.getLogger(QuenMatKhauServlet.class.getName());
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");
        response.sendRedirect(request.getContextPath() + "/reset-mat-khau?step=email");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        String identifier = request.getParameter("identifier");
        if (identifier == null || identifier.isBlank()) {
            identifier = request.getParameter("email");
        }
        identifier = (identifier != null) ? identifier.trim() : "";

        HttpSession session = request.getSession(true);
        if (identifier.isEmpty()) {
            session.setAttribute("resetStep", "email");
            session.setAttribute("resetError", "Vui lòng nhập email đã đăng ký.");
            response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
            return;
        }

        Users loggedIn = SessionUtil.getCurrentUser(request);
        try {
            authService.requestPasswordResetByEmail(
                    identifier, loggedIn != null ? loggedIn.getUserId() : null);
            String normalized = ValidationUtil.normalizeEmail(identifier);
            session.setAttribute("resetEmail", normalized);
            session.setAttribute("resetStep", "otp");
            session.setAttribute("resetSuccess",
                    "Mã OTP 6 chữ số đã được gửi tới email " + normalized
                            + ". Vui lòng kiểm tra hộp thư (kể cả mục Spam) và nhập mã trong vòng 15 phút.");
        } catch (IllegalArgumentException | IllegalStateException e) {
            session.setAttribute("resetEmail", identifier);
            session.setAttribute("resetStep", "email");
            session.setAttribute("resetError", e.getMessage());
        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE, "Yêu cầu đặt lại mật khẩu thất bại do lỗi cơ sở dữ liệu.", e);
            session.setAttribute("resetEmail", identifier);
            session.setAttribute("resetStep", "email");
            session.setAttribute("resetError", "Không thể xử lý yêu cầu lúc này. Vui lòng thử lại sau.");
        }
        response.sendRedirect(request.getContextPath() + "/reset-mat-khau");
    }
}
