package com.petcare.controllers;

import com.petcare.daos.RoomDAOImpl;
import com.petcare.daos.ServiceStaffDAO;
import com.petcare.utils.SessionUtil;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.SQLException;
import java.time.*;
import java.util.stream.Collectors;

@WebServlet({"/customer/phong-trong", "/customer/nhan-vien-ban", "/staff/nhan-vien-ban"})
public class AvailabilityServlet extends HttpServlet {
    private final RoomDAOImpl rooms = new RoomDAOImpl();
    private final ServiceStaffDAO staff = new ServiceStaffDAO();

    @Override protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setHeader("Cache-Control","no-store");
        resp.setContentType("text/plain;charset=UTF-8");
        try {
            if ("/customer/phong-trong".equals(req.getServletPath())) {
                int owner = SessionUtil.getCurrentUser(req).getUserId();
                int pet = Integer.parseInt(req.getParameter("pet"));
                LocalDate in = LocalDate.parse(java.util.Objects.toString(req.getParameter("in"), ""));
                LocalDate out = LocalDate.parse(java.util.Objects.toString(req.getParameter("out"), ""));
                if (!out.isAfter(in)) {
                    resp.sendError(400);
                    return;
                }
                var stay = rooms.overlappingStay(owner, pet, in, out);
                if (stay != null) {
                    resp.getWriter().print("PET_BUSY:" + stay.id() + ":" + stay.message());
                    return;
                }
                resp.getWriter().print(rooms.findAvailableRoomsForDates(in,out).stream()
                        .map(room -> room.getRoomId().toString()).collect(Collectors.joining(",")));
            } else {
                LocalDateTime start = LocalDateTime.parse(java.util.Objects.toString(req.getParameter("start"), ""));
                int minutes = Integer.parseInt(req.getParameter("minutes"));
                if (minutes < 1 || minutes > 1440) {
                    resp.sendError(400);
                    return;
                }
                resp.getWriter().print(String.join(",", staff.busy(start,start.plusMinutes(minutes))));
            }
        } catch (DateTimeException | NumberFormatException e) {
            resp.sendError(400);
        } catch (SQLException e) {
            log("Availability lookup failed", e);
            resp.sendError(503);
        }
    }
}
