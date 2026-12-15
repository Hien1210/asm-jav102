package com.petcare.filter;

import com.petcare.utils.SessionUtil;
import jakarta.servlet.*;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.util.UUID;

/** Protects /profile and /profile/media POSTs for every logged-in role. */
@WebFilter(filterName="ProfileCsrfFilter",urlPatterns={"/profile","/profile/*","/ho-so"})
public class ProfileCsrfFilter implements Filter {
    @Override public void doFilter(ServletRequest request,ServletResponse response,FilterChain chain)
            throws IOException,ServletException {
        HttpServletRequest req=(HttpServletRequest)request;
        HttpServletResponse resp=(HttpServletResponse)response;
        req.setCharacterEncoding("UTF-8");
        if(SessionUtil.isLoggedIn(req)) {
            HttpSession session=req.getSession(false);
            if("POST".equalsIgnoreCase(req.getMethod())) {
                Object expected=session.getAttribute("profileCsrfToken");
                if(!(expected instanceof String)||!expected.equals(req.getParameter("csrfToken"))) {
                    resp.sendError(403,"Phiên biểu mẫu không hợp lệ. Vui lòng tải lại trang.");
                    return;
                }
            } else if("GET".equalsIgnoreCase(req.getMethod())&&session.getAttribute("profileCsrfToken")==null) {
                session.setAttribute("profileCsrfToken",UUID.randomUUID().toString());
            }
        }
        chain.doFilter(request,response);
    }
}
