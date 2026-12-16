package com.petcare.services;

import com.petcare.daos.*;
import com.petcare.models.*;
import java.lang.reflect.Proxy;
import java.util.*;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.*;

class StaffWorkflowTest {
    private WalkInBookingService counter(Users existing) {
        var accounts = (AccountDAO)Proxy.newProxyInstance(getClass().getClassLoader(),new Class[]{AccountDAO.class},
                (proxy,method,args) -> switch(method.getName()) {
                    case "findByPhone" -> existing;
                    case "create" -> args[0];
                    default -> throw new AssertionError(method.getName());
                });
        return new WalkInBookingService(accounts);
    }

    @Test void lookupCannotOverwriteCustomer() throws Exception {
        var customer=new Users();
        customer.setRole(Users.ROLE_CUSTOMER);
        customer.setActive(true);
        customer.setFullName("Tên gốc");
        var service=counter(customer);
        assertSame(customer, service.findOrCreateCustomer("Tên khác","0912345678",null));
        assertThrows(IllegalArgumentException.class,()->service.findOrCreateCustomer("Tên khác","0912345678","anotherPassword"));
        assertEquals("Tên gốc",customer.getFullName());
    }

    @Test void creationRequiresCustomerPassword() throws Exception {
        var service=counter(null);
        for (String password:new String[]{null,"","short","        "})
            assertThrows(IllegalArgumentException.class,()->service.findOrCreateCustomer("Khách","0912345678",password));
        var user=service.findOrCreateCustomer("Khách","0912345678","testPassword23");
        assertTrue(AuthService.verifyPassword("testPassword23",user.getPasswordHash()));
    }

    @Test void onlyAssignedStaffCanAdvanceToday() throws Exception {
        var written = new ArrayList<String>();
        var line=new AppointmentServices();
        line.setAppointmentId(57);
        var dao=(AppointmentDAO)Proxy.newProxyInstance(getClass().getClassLoader(),new Class[]{AppointmentDAO.class},
                (proxy,method,args) -> switch(method.getName()) {
                    case "isSoleStaffOnAppointment" -> args[1].equals(7);
                    case "findServiceLinesByStaff" -> List.of(line);
                    case "setStatus" -> { written.add((String)args[1]); yield null; }
                    default -> throw new AssertionError(method.getName());
                });
        var service=new StaffScheduleService(null,dao);
        assertThrows(IllegalArgumentException.class,()->service.advanceStatus(8,57,"CONFIRMED"));
        assertThrows(IllegalArgumentException.class,()->service.advanceStatus(7,58,"CHECKED_IN"));
        var steps=List.of("CONFIRMED","CHECKED_IN","IN_PROGRESS","COMPLETED");
        for (String step:steps) service.advanceStatus(7,57,step);
        assertEquals(steps,written);
    }
}
