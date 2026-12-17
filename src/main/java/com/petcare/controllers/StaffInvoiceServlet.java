package com.petcare.controllers;

import com.petcare.daos.*;
import com.petcare.services.InvoicePdf;
import com.petcare.utils.DateUtil;
import com.petcare.utils.PublicIds;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.sql.SQLException;

@WebServlet("/staff/hoa-don")
public class StaffInvoiceServlet extends HttpServlet {
    @Override protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException, ServletException {
        resp.setHeader("Cache-Control","private, no-store");
        try {
            int id=Integer.parseInt(req.getParameter("invoiceId"));
            var owner=new StaffWorkspaceDAO().invoiceOwner(id);
            if (owner==null) { resp.sendError(404); return; }
            var appt=new AppointmentDAOImpl().findDetailByIdForCustomer(id,(int)owner.get("customer_id"));
            if (appt==null) { resp.sendError(404); return; }
            String name=(String)owner.get("customer_name");
            var payments=new PaymentDAOImpl().findByAppointment(id);
            if ("pdf".equals(req.getParameter("format"))) {
                byte[] pdf=InvoicePdf.create(appt,name,payments,getServletContext().getResource("/assets/images/logo.png"));
                resp.setContentType("application/pdf");
                resp.setHeader("Content-Disposition","attachment; filename=petcare-hoa-don-"+PublicIds.code("appointment",id)+".pdf");
                resp.setContentLength(pdf.length);
                resp.getOutputStream().write(pdf);
                return;
            }
            req.setAttribute("staffInvoice",true);
            req.setAttribute("payments",payments);
            req.setAttribute("appt",appt);
            req.setAttribute("customerName",name);
            req.setAttribute("refunded",DateUtil.formatVnd(appt.getRefundedAmount()));
            req.getRequestDispatcher("/WEB-INF/views/customer/hoaDon.jsp").forward(req,resp);
        } catch (NumberFormatException e) {
            resp.sendError(400);
        } catch (SQLException e) {
            log("Staff invoice",e);
            resp.sendError(503,"Không tải được hóa đơn.");
        }
    }
}
