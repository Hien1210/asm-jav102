package com.petcare.controllers;

import com.petcare.services.AuthService;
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

@WebServlet(name = "XacThucEmailServlet", urlPatterns = {"/xac-thuc-email"})
public class XacThucEmailServlet extends HttpServlet {
    private static final Logger LOGGER = Logger.getLogger(XacThucEmailServlet.class.getName());
    private final AuthService authService = new AuthService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        HttpSession session = request.getSession(false);
        if (session != null) {
            request.setAttribute("identifier", session.getAttribute("otpIdentifier"));
        }
        request.getRequestDispatcher("/xacThucEmail.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");
        String identifier = request.getParameter("identifier");
        request.setAttribute("identifier", identifier);
        try {
            if ("resend".equals(request.getParameter("action"))) {
                authService.resendVerificationOtp(identifier);
                request.setAttribute("successMessage",
                        "Nếu tài khoản đang chờ xác thực, PetCare sẽ gửi mã mới. Vui lòng kiểm tra email (kể cả Spam).");
            } else {
                authService.verifyEmail(identifier, request.getParameter("otp"));
                HttpSession session = request.getSession(true);
                session.removeAttribute("otpIdentifier");
                session.setAttribute("successMessage", "Xác thực email thành công! Bạn có thể đăng nhập.");
                response.sendRedirect(request.getContextPath() + "/login");
                return;
            }
        } catch (IllegalArgumentException e) {
            request.setAttribute("errorMessage", e.getMessage());
        } catch (SQLException e) {
            LOGGER.log(Level.SEVERE, "Xác thực email bằng OTP thất bại.", e);
            request.setAttribute("errorMessage", "Không thể xử lý lúc này. Vui lòng thử lại sau.");
        }
        request.getRequestDispatcher("/xacThucEmail.jsp").forward(request, response);
    }
}
