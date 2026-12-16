package com.petcare.controllers;

import com.petcare.daos.ServiceStaffDAO;
import com.petcare.models.Users;
import jakarta.servlet.http.*;
import org.junit.jupiter.api.Test;
import java.lang.reflect.Proxy;
import java.util.Map;
import static org.junit.jupiter.api.Assertions.*;

class ServiceStaffServletTest {
    private int target, error;
    private final ServiceStaffServlet servlet = new ServiceStaffServlet(new ServiceStaffDAO() {
        @Override public void assign(int actor, int staff, int service, boolean assign) {
            assertEquals(7, actor);
            assertEquals(8, service);
            target = staff;
        }
    });

    @Test void staffCanOnlyAssignSelf() throws Exception {
        post("STAFF", "/staff/dich-vu", "assign", "valid");
        assertEquals(7, target);
    }

    @Test void staffCannotRemoveAssignments() throws Exception {
        post("STAFF", "/staff/dich-vu", "remove", "valid");
        assertEquals(403, error);
        assertEquals(0, target);
    }

    @Test void adminCanSelectStaff() throws Exception {
        post("ADMIN", "/admin/phan-cong", "assign", "valid");
        assertEquals(24, target);
    }

    @Test void invalidTokenCannotWrite() throws Exception {
        post("ADMIN", "/admin/phan-cong", "assign", "wrong");
        assertEquals(403, error);
        assertEquals(0, target);
    }

    private void post(String role, String path, String action, String token) throws Exception {
        Users actor = new Users(7,"QA","qa@example.test","0901111222",null,role,true,null);
        Map<String,String> params = Map.of("staff","24","service","8","token",token,"action",action);
        var loader = getClass().getClassLoader();
        var session = (HttpSession) Proxy.newProxyInstance(loader,new Class[]{HttpSession.class},
            (p,m,a) -> m.getName().equals("getAttribute") ?
                    ("currentUser".equals(a[0]) ? actor : "valid") : null);
        var req = (HttpServletRequest) Proxy.newProxyInstance(loader,new Class[]{HttpServletRequest.class},
            (p,m,a) -> switch(m.getName()) {
                case "getSession" -> session;
                case "getServletPath" -> path;
                case "getParameter" -> params.get(a[0]);
                case "getContextPath" -> "";
                default -> null;
            });
        var resp = (HttpServletResponse) Proxy.newProxyInstance(loader,new Class[]{HttpServletResponse.class},
            (p,m,a) -> {
                if (m.getName().equals("sendError")) error=(int)a[0];
                return null;
            });
        servlet.doPost(req,resp);
    }
}
