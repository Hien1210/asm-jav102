package com.petcare.filter;

import com.petcare.utils.PublicIds;
import jakarta.servlet.*;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.*;
import java.io.IOException;
import java.util.*;

@WebFilter(urlPatterns = {"/customer/*", "/staff/*", "/admin/*"})
public final class PublicIdFilter implements Filter {
    @Override public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest req = (HttpServletRequest) request;
        req.setCharacterEncoding("UTF-8");
        Map<String,String[]> params;
        try {
            params = decode(req.getServletPath(), req.getParameterMap());
        } catch (IllegalArgumentException ex) {
            ((HttpServletResponse) response).sendError(400, "Mã không hợp lệ. Vui lòng mở lại danh sách.");
            return;
        }
        chain.doFilter(new HttpServletRequestWrapper(req) {
            @Override public Map<String,String[]> getParameterMap() { return params; }
            @Override public Enumeration<String> getParameterNames() { return Collections.enumeration(params.keySet()); }
            @Override public String[] getParameterValues(String key) { return params.get(key); }
            @Override public String getParameter(String key) {
                String[] values = params.get(key);
                return values == null || values.length == 0 ? null : values[0];
            }
        }, response);
    }

    static Map<String,String[]> decode(String path, Map<String,String[]> raw) {
        Map<String,String[]> result = new LinkedHashMap<>();
        raw.forEach((name, values) -> {
            String type = switch (name) {
                case "id" -> path.startsWith("/admin/") ? path.substring(path.lastIndexOf('/')+1) : null;
                case "appointmentId","invoiceId","highlight" -> "appointment";
                case "paymentId" -> "payment";
                case "userId","staff","customer","customerId","ma_nhan_vien","ma_chu_so_huu" -> "account";
                case "pet","petId","editId" -> "pet";
                case "roomId" -> "room";
                case "comboId" -> "combo";
                case "service","serviceIds","serviceId" -> "service";
                case "reviewId" -> "review";
                case "notificationId" -> "notification";
                case "staffChoice","multiStaffChoice" -> "pair";
                default -> name.startsWith("comboStaff_") ? "account" : null;
            };
            String key = name;
            if (name.startsWith("comboStaff_")) {
                String[] parts = name.split("_",-1);
                if (parts.length != 3) throw new IllegalArgumentException();
                key = "comboStaff_" + PublicIds.resolve("combo",parts[1]) + "_" + PublicIds.resolve("service",parts[2]);
            }
            String[] decoded = values.clone();
            if (type != null) for (int i=0; i<values.length; i++) {
                String value = values[i];
                if (value.isEmpty()) continue;
                if ("pair".equals(type)) {
                    String[] parts = value.split("_",-1);
                    if (parts.length != 2) throw new IllegalArgumentException();
                    decoded[i] = PublicIds.resolve("service",parts[0]) + "_" + PublicIds.resolve("account",parts[1]);
                } else decoded[i] = PublicIds.resolve(type,value);
            }
            result.put(key, decoded);
        });
        return Collections.unmodifiableMap(result);
    }
}
