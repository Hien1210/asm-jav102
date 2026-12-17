package com.petcare.controllers;

import com.petcare.daos.ServiceStaffDAO;
import com.petcare.utils.SessionUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;

@WebServlet({"/customer/gio-trong","/staff/gio-trong"})
public class ServiceSlotsServlet extends HttpServlet {
    private final ServiceStaffDAO dao=new ServiceStaffDAO();

    @Override protected void doGet(HttpServletRequest req,HttpServletResponse resp) throws IOException {
        resp.setHeader("Cache-Control","no-store");
        resp.setContentType("text/plain;charset=UTF-8");
        try {
            int owner=req.getServletPath().equals("/staff/gio-trong")
                    ? Integer.parseInt(req.getParameter("customer")) : SessionUtil.getCurrentUser(req).getUserId();
            int service=Integer.parseInt(req.getParameter("service"));
            int staff=Integer.parseInt(req.getParameter("staff"));
            int pet=Integer.parseInt(req.getParameter("pet"));
            LocalDate day=LocalDate.parse(req.getParameter("day")==null ? "" : req.getParameter("day"));
            resp.getWriter().print(String.join(",",dao.slots(staff,service,pet,owner,day)));
        } catch (NumberFormatException | DateTimeParseException e) {
            resp.sendError(400);
        } catch (SQLException e) {
            log("Loading service slots",e);
            resp.sendError(503);
        }
    }
}
