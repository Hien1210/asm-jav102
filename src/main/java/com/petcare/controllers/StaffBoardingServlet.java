package com.petcare.controllers;

import com.petcare.daos.AppointmentDAOImpl;
import com.petcare.daos.StaffWorkspaceDAO;
import com.petcare.models.Appointments;
import com.petcare.services.StaffViewPolicy;
import com.petcare.utils.DateUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.*;

@WebServlet("/staff/luu-tru")
public class StaffBoardingServlet extends HttpServlet {
    private final StaffWorkspaceDAO workspace = new StaffWorkspaceDAO();

    static String next(Map<String,Object> row, LocalDate today, Set<Object> occupied) {
        if (row.get("appointment_id")==null || "MAINTENANCE".equals(row.get("room_state"))) return "";
        LocalDate arrival=((java.sql.Date)row.get("arrival")).toLocalDate();
        return switch ((String)row.get("booking_state")) {
            case "PENDING" -> !arrival.isBefore(today) ? "CONFIRMED" : "";
            case "CONFIRMED" -> arrival.equals(today) && !occupied.contains(row.get("room_code")) ? "CHECKED_IN" : "";
            case "CHECKED_IN","IN_PROGRESS" -> "COMPLETED";
            default -> "";
        };
    }

    private List<Map<String,Object>> rooms(LocalDate day) throws SQLException {
        var rows=workspace.boarding(day);
        LocalDate today=DateUtil.todayVn();
        Set<Object> occupied=new HashSet<>();
        for (var row:rows) {
            if ("CHECKED_IN".equals(row.get("booking_state")) || "IN_PROGRESS".equals(row.get("booking_state")))
                occupied.add(row.get("room_code"));
        }
        for (var row:rows) {
            var appt=new Appointments();
            appt.setStatus((String)row.get("booking_state"));
            row.put("label",appt.getStatusLabel());
            row.put("next",day.isBefore(today) || (day.isAfter(today) && !"PENDING".equals(row.get("booking_state"))) ? "" : next(row,today,occupied));
        }
        return rows;
    }

    @Override protected void doGet(HttpServletRequest req,HttpServletResponse resp) throws IOException,ServletException {
        resp.setHeader("Cache-Control","no-store");
        try {
            var day=StaffViewPolicy.date(req.getParameter("date"),DateUtil.todayVn());
            req.setAttribute("day",day);
            req.setAttribute("rooms",rooms(day));
        } catch (IllegalArgumentException e) {
            resp.sendError(400); return;
        } catch (SQLException e) {
            log("Load boarding rooms",e);
            req.setAttribute("error","Không tải được phòng lưu trú. Vui lòng thử lại.");
        }
        req.getRequestDispatcher("/WEB-INF/views/staff/luuTru.jsp").forward(req,resp);
    }

    @Override protected void doPost(HttpServletRequest req,HttpServletResponse resp) throws IOException,ServletException {
        try {
            var day=StaffViewPolicy.date(req.getParameter("date"),DateUtil.todayVn());
            int id=Integer.parseInt(req.getParameter("appointmentId"));
            String action=req.getParameter("next");
            if (action==null || action.isBlank() || rooms(day).stream().noneMatch(r ->
                    Integer.valueOf(id).equals(r.get("appointment_id")) && action.equals(r.get("next"))
                    && ("CONFIRMED".equals(action) || day.equals(DateUtil.todayVn())))) {
                req.setAttribute("error","Không thể thực hiện thao tác này. Kiểm tra ngày nhận phòng và trạng thái hiện tại.");
            } else {
                new AppointmentDAOImpl().setStatus(id,action,null);
                resp.sendRedirect(req.getContextPath()+"/staff/luu-tru?date="+day);
                return;
            }
        } catch (IllegalArgumentException e) {
            resp.sendError(400); return;
        } catch (SQLException e) {
            log("Update boarding",e);
            req.setAttribute("error","Không cập nhật được lịch lưu trú. Hãy kiểm tra trạng thái và thử lại.");
        }
        doGet(req,resp);
    }
}
