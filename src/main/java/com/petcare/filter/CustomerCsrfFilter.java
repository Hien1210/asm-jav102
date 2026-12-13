package com.petcare.filter;

import com.petcare.models.Users;
import com.petcare.utils.SessionUtil;
import jakarta.servlet.*;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.util.UUID;

/** Protects every customer POST (pets, booking, payment, reviews, appointment cancel). */
@WebFilter(filterName="CustomerCsrfFilter",urlPatterns="/customer/*")
public class CustomerCsrfFilter implements Filter {
    @Override public void doFilter(ServletRequest request,ServletResponse response,FilterChain chain)
            throws IOException,ServletException {
        HttpServletRequest req=(HttpServletRequest)request;
        HttpServletResponse resp=(HttpServletResponse)response;
        req.setCharacterEncoding("UTF-8");
        if(SessionUtil.hasRole(req,Users.ROLE_CUSTOMER)) {
            HttpSession session=req.getSession(false);
            if("POST".equalsIgnoreCase(req.getMethod())) {
                Object expected=session.getAttribute("customerCsrfToken");
                if(!(expected instanceof String)||!expected.equals(req.getParameter("csrfToken"))) {
                    resp.sendError(403,"Phiên biểu mẫu không hợp lệ. Vui lòng tải lại trang.");
                    return;
                }
            } else if("GET".equalsIgnoreCase(req.getMethod())&&session.getAttribute("customerCsrfToken")==null) {
                session.setAttribute("customerCsrfToken",UUID.randomUUID().toString());
            }
        }
        chain.doFilter(request,response);
    }
}
