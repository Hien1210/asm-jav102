package com.petcare.controllers;

import com.petcare.models.Pets;
import com.petcare.models.Users;
import com.petcare.services.PetService;
import com.petcare.utils.DateUtil;
import com.petcare.utils.SessionUtil;
import com.petcare.utils.ValidationUtil;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import java.io.IOException;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;

@WebServlet(name = "ThuCungServlet", urlPatterns = {"/customer/thu-cung"})
public class ThuCungServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private final PetService petService = new PetService();

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        if (!SessionUtil.isLoggedIn(request)) {
            response.sendRedirect(request.getContextPath() + "/login");
            return;
        }
        if (!SessionUtil.hasRole(request, Users.ROLE_CUSTOMER)) {
            response.sendRedirect(request.getContextPath() + "/home");
            return;
        }

        render(request, response, SessionUtil.getCurrentUser(request).getUserId());
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        response.setCharacterEncoding("UTF-8");

        if (!SessionUtil.isLoggedIn(request)) {
            response.sendRedirect(request.getContextPath() + "/login");
            return;
        }
        if (!SessionUtil.hasRole(request, Users.ROLE_CUSTOMER)) {
            response.sendRedirect(request.getContextPath() + "/home");
            return;
        }

        int customerId = SessionUtil.getCurrentUser(request).getUserId();
        String action = request.getParameter("action");

        try {
            if ("create".equals(action)) {
                handleCreate(request, customerId);
            } else if ("update".equals(action)) {
                handleUpdate(request, customerId);
            } else if ("delete".equals(action)) {
                handleDelete(request, customerId);
            } else {
                throw new IllegalArgumentException("Hành động không hợp lệ.");
            }
        } catch (IllegalArgumentException e) {
            request.setAttribute("errorMessage", e.getMessage());
        } catch (SQLException e) {
            log("Could not save pet for customer " + customerId, e);
            request.setAttribute("errorMessage", e.getMessage());
        }

        render(request, response, customerId);
    }

    private void handleCreate(HttpServletRequest request, int customerId) throws SQLException {
        String name = trim(request.getParameter("name"));
        petService.createPet(customerId, name, trim(request.getParameter("species")),
                trim(request.getParameter("breed")), parseWeight(request.getParameter("weightKg")),
                parseBirthDate(request.getParameter("birthDate")), trim(request.getParameter("medicalNotes")));
        request.setAttribute("successMessage", "Đã thêm thú cưng \"" + name + "\".");
    }

    private void handleUpdate(HttpServletRequest request, int customerId) throws SQLException {
        int petId = parsePetId(request.getParameter("petId"));
        String name = trim(request.getParameter("name"));
        petService.updatePet(customerId, petId, name, trim(request.getParameter("species")),
                trim(request.getParameter("breed")), parseWeight(request.getParameter("weightKg")),
                parseBirthDate(request.getParameter("birthDate")), trim(request.getParameter("medicalNotes")));
        request.setAttribute("successMessage", "Đã cập nhật thú cưng \"" + name + "\".");
    }

    private void handleDelete(HttpServletRequest request, int customerId) throws SQLException {
        int petId = parsePetId(request.getParameter("petId"));
        petService.deletePet(customerId, petId);
        request.setAttribute("successMessage", "Đã xóa thú cưng.");
    }

    private void render(HttpServletRequest request, HttpServletResponse response, int customerId)
            throws ServletException, IOException {
        request.setAttribute("activeCustomerNav", "pets");
        request.setAttribute("todayIso", DateUtil.todayVn().toString());

        try {
            request.setAttribute("pets", petService.listMyPets(customerId));

            String editIdParam = request.getParameter("editId");
            if (!ValidationUtil.isBlank(editIdParam)) {
                try {
                    int editId = Integer.parseInt(editIdParam.trim());
                    Pets editingPet = petService.getMyPet(customerId, editId);
                    if (editingPet != null) {
                        request.setAttribute("editingPet", editingPet);
                    }
                } catch (NumberFormatException ignored) {
                    // Not a valid edit request; fall back to the create form.
                }
            }
        } catch (SQLException e) {
            if (request.getAttribute("errorMessage") == null) {
                request.setAttribute("errorMessage", "Không tải được danh sách thú cưng. Vui lòng thử lại.");
            }
        }

        request.getRequestDispatcher("/customer/quanLyThuCung.jsp").forward(request, response);
    }

    private int parsePetId(String value) {
        if (ValidationUtil.isBlank(value)) {
            throw new IllegalArgumentException("Thiếu mã thú cưng.");
        }
        try {
            return Integer.parseInt(value.trim());
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("Mã thú cưng không hợp lệ.");
        }
    }

    private BigDecimal parseWeight(String value) {
        String clean = trim(value);
        if (clean.isEmpty()) {
            return null;
        }
        try {
            return new BigDecimal(clean.replace(',', '.'));
        } catch (NumberFormatException e) {
            throw new IllegalArgumentException("Cân nặng thú cưng không hợp lệ.");
        }
    }

    private LocalDate parseBirthDate(String value) {
        String clean = trim(value);
        if (clean.isEmpty()) {
            return null;
        }
        try {
            return LocalDate.parse(clean);
        } catch (DateTimeParseException e) {
            throw new IllegalArgumentException("Ngày sinh thú cưng không hợp lệ.");
        }
    }

    private String trim(String value) {
        return value == null ? "" : value.trim();
    }
}
