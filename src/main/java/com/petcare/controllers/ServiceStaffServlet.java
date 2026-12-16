package com.petcare.controllers;

import com.petcare.daos.ServiceDAOImpl;
import com.petcare.daos.ServiceStaffDAO;
import com.petcare.models.Users;
import com.petcare.utils.SessionUtil;
import com.petcare.websocket.NotificationEndpoint;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.SQLException;
import java.util.UUID;

@WebServlet({"/admin/phan-cong", "/staff/dich-vu"})
public class ServiceStaffServlet extends HttpServlet {
    private final ServiceStaffDAO dao;
    public ServiceStaffServlet() { this(new ServiceStaffDAO()); }
    ServiceStaffServlet(ServiceStaffDAO dao) { this.dao=dao; }
    private static final String TOKEN="assignmentToken";

    @Override protected void doGet(HttpServletRequest req,HttpServletResponse resp) throws IOException,ServletException {
        Users actor=SessionUtil.getCurrentUser(req);
        boolean admin=req.getServletPath().equals("/admin/phan-cong");
        if (admin ? !actor.isAdmin() : !SessionUtil.hasRole(req,Users.ROLE_STAFF)) {
            resp.sendError(403);
            return;
        }
        var session=req.getSession();
        if (session.getAttribute(TOKEN)==null) session.setAttribute(TOKEN,UUID.randomUUID().toString());
        req.setAttribute("adminMode",admin);
        req.setAttribute("notice",session.getAttribute("assignmentNotice"));
        session.removeAttribute("assignmentNotice");
        try {
            int staff = admin ? 0 : actor.getUserId();
            if (admin && req.getParameter("staff") != null) staff = Integer.parseInt(req.getParameter("staff"));
            req.setAttribute("rows",dao.list(staff));
        } catch (NumberFormatException e) {
            resp.sendError(400);
            return;
        } catch (SQLException e) {
            log("Loading staff assignments",e);
            req.setAttribute("notice","Không tải được phân công. Vui lòng thử lại.");
        }
        req.getRequestDispatcher("/WEB-INF/views/serviceStaff.jsp").forward(req,resp);
    }

    @Override protected void doPost(HttpServletRequest req,HttpServletResponse resp) throws IOException {
        Users actor=SessionUtil.getCurrentUser(req);
        boolean admin=req.getServletPath().equals("/admin/phan-cong");
        var session=req.getSession();
        String action=req.getParameter("action");
        if (!(session.getAttribute(TOKEN) instanceof String token) || !token.equals(req.getParameter("token"))
                || (admin ? !actor.isAdmin() : !SessionUtil.hasRole(req,Users.ROLE_STAFF))
                || !("assign".equals(action) || admin && "remove".equals(action))) {
            resp.sendError(403);
            return;
        }
        String notice;
        try {
            int staff=admin ? Integer.parseInt(req.getParameter("staff")) : actor.getUserId();
            int service=Integer.parseInt(req.getParameter("service"));
            dao.assign(actor.getUserId(),staff,service,"assign".equals(action));
            notice="assign".equals(action) ? "Đã nhận dịch vụ. Kiểm tra ca làm để khách có giờ đặt." : "Đã gỡ phân công.";
            if (admin && "assign".equals(action)) notifyServiceAssigned(staff,service);
        } catch (NumberFormatException e) {
            resp.sendError(400);
            return;
        } catch (SQLException e) {
            log("Updating staff assignment",e);
            notice=e.getErrorCode()==547 ? "Không thể gỡ vì nhân viên đã có lịch sử đặt dịch vụ này."
                    : "Không thể cập nhật. Hãy kiểm tra lại nhân viên và dịch vụ đang hoạt động.";
        }
        session.setAttribute("assignmentNotice",notice);
        resp.sendRedirect(req.getContextPath()+req.getServletPath());
    }

    /** Best-effort realtime ping; never blocks or fails the assignment that already succeeded. */
    private void notifyServiceAssigned(int staff,int service) {
        try {
            var svc=new ServiceDAOImpl().findById(service);
            String name=svc==null ? ("#"+service) : svc.getName();
            NotificationEndpoint.notifyUser(staff,"staff_service_assigned","Dịch vụ mới được phân công",
                    "Bạn vừa được phân công thực hiện dịch vụ \""+name+"\". Kiểm tra ca làm để khách có giờ đặt.");
        } catch (Exception ignored) {
        }
    }
}
