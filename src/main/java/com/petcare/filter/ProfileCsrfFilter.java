package com.petcare.filter;

import com.petcare.utils.SessionUtil;
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.util.UUID;

/** Protects /profile and /profile/media POSTs for every logged-in role. */
@WebFilter(filterName = "ProfileCsrfFilter", urlPatterns = {"/profile", "/profile/*", "/ho-so"})
public class ProfileCsrfFilter implements Filter {

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        HttpServletResponse resp = (HttpServletResponse) response;
        req.setCharacterEncoding("UTF-8");

        if (SessionUtil.isLoggedIn(req)) {
            HttpSession session = req.getSession(true);
            if ("POST".equalsIgnoreCase(req.getMethod())) {
                Object expected = session.getAttribute("profileCsrfToken");
                String provided = req.getHeader("X-CSRF-Token");
                if (provided == null || provided.isBlank()) {
                    provided = req.getParameter("csrfToken");
                }
                if (!(expected instanceof String) || !expected.equals(provided)) {
                    resp.sendError(HttpServletResponse.SC_FORBIDDEN,
                            "Phiên biểu mẫu không hợp lệ. Vui lòng tải lại trang.");
                    return;
                }
            } else if ("GET".equalsIgnoreCase(req.getMethod())
                    && session.getAttribute("profileCsrfToken") == null) {
                session.setAttribute("profileCsrfToken", UUID.randomUUID().toString());
            }
        }
        chain.doFilter(request, response);
    }
}
