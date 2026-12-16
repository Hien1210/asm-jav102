package com.petcare.controllers;

import com.petcare.daos.ComboDAO;
import com.petcare.daos.ComboDAOImpl;
import com.petcare.daos.RoomDAO;
import com.petcare.daos.RoomDAOImpl;
import com.petcare.daos.ServiceDAO;
import com.petcare.daos.ServiceDAOImpl;
import com.petcare.model.ReviewItem;
import com.petcare.models.Combos;
import com.petcare.models.Rooms;
import com.petcare.models.Services;
import com.petcare.model.ServiceCard;
import com.petcare.models.Reviews;
import com.petcare.services.ReviewService;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;
import java.util.ArrayList;
import java.sql.SQLException;
import java.util.List;

@WebServlet(name = "HomeServlet", urlPatterns = {"/home", "/trang-chu", "/dat-lich"})
public class HomeServlet extends HttpServlet {

    private final ServiceDAO serviceDAO = new ServiceDAOImpl();
    private final ComboDAO comboDAO = new ComboDAOImpl();
    private final RoomDAO roomDAO = new RoomDAOImpl();

    private List<ServiceCard> loadCatalog() throws SQLException {
        List<ServiceCard> cards = new ArrayList<>();
        for (Services service : serviceDAO.findActiveBookable()) {
            boolean grooming = "GROOMING".equals(service.getCategory());
            cards.add(new ServiceCard(grooming ? "grooming" : "other",
                    grooming ? "service-grooming.jpg" : "service-petshop.jpg",
                    service.getCategoryLabel(), service.getName(), service.getDescription(),
                    List.of("Thời lượng: " + service.getDurationMinutes() + " phút"),
                    service.getFormattedPrice(), "/lần", ""));
        }
        for (Combos combo : comboDAO.findActiveWithServices()) {
            List<Services> items = combo.getServices();
            if (items.stream().anyMatch(service -> !service.isActive() || "BOARDING".equals(service.getCategory()))) {
                continue;
            }
            cards.add(new ServiceCard("boarding", "service-bath.jpg", "Combo",
                    combo.getName(), combo.getDescription(), items.stream().map(Services::getName).toList(),
                    combo.getFormattedPrice(), "/combo", "?tab=combo"));
        }
        for (Rooms room : roomDAO.findBookableRooms()) {
            cards.add(new ServiceCard("boarding", "service-boarding.jpg", "Lưu trú",
                    "Phòng " + room.getRoomCode(), room.getRoomType(), List.of(),
                    room.getFormattedDailyRate(), "/ngày", "?tab=boarding"));
        }
        return cards;
    }

    public static List<ReviewItem> buildDefaultReviews() {
        List<ReviewItem> reviews = new ArrayList<>();

        reviews.add(new ReviewItem(
                "2 ngày trước",
                "\"Bé Miu nhà mình lông dày và hay rụng nhiều. Đưa đến Pet care làm gói tắm thảo mộc và chải lông tơ, về nhà lông mượt mà thơm nức mũi cả tuần. Các bạn chuyên viên cực kỳ cưng và nhẹ nhàng với mèo.\"",
                "assets/images/review-cat-miu.jpg",
                "Chị Thảo My & Bé Miu (Mèo Anh)",
                "Cơ sở Nguyễn Đình Chiểu, Q.3"
        ));

        reviews.add(new ReviewItem(
                "1 tuần trước",
                "\"Quy trình đặt lịch giữ chỗ 15 phút rất tiện. Đưa bé Bơ đến là được vào bồn tắm sấy ngay không cần chờ đợi. Kỹ thuật viên mài móng không làm bé giật mình, form mông trái tim cắt siêu đáng yêu!\"",
                "assets/images/review-dog-bo.jpg",
                "Anh Tuấn Khang & Bé Bơ (Corgi)",
                "Cơ sở Hoàng Cầu, Hà Nội"
        ));

        reviews.add(new ReviewItem(
                "3 tuần trước",
                "\"Gói Spa cắt tỉa ở đây là số 1! Các bạn kỹ thuật viên rất kiên nhẫn với các bé nhút nhát. Tắm xong thơm tho sạch sẽ và cắt tỉa form gấu bông siêu cưng. Lại còn được tặng 100 điểm tích lũy thành viên nữa.\"",
                "assets/images/review-dog-may.jpg",
                "Chị Lan Phương & Bé Mây (Poodle)",
                "Cơ sở Nguyễn Đình Chiểu, Q.3"
        ));

        return reviews;
    }

    private final ReviewService reviewService = new ReviewService();

    private void loadHomePageData(HttpServletRequest req) {
        try {
            req.setAttribute("services", loadCatalog());
        } catch (SQLException | IllegalStateException e) {
            getServletContext().log("Không tải được danh mục dịch vụ trang chủ", e);
            req.setAttribute("services", List.of());
            req.setAttribute("catalogUnavailable", true);
        }
        List<ReviewItem> reviews = new ArrayList<>();
        try {
            List<Reviews> dbReviews = reviewService.getRecentPublicReviews(3);
            for (Reviews r : dbReviews) {
                if (r.getComment() != null && !r.getComment().isBlank()) {
                    String stars = "★".repeat(Math.max(1, Math.min(5, r.getRating())));
                    reviews.add(new ReviewItem(
                            stars + " • " + r.getFormattedCreatedAt(),
                            "\"" + r.getComment() + "\"",
                            "assets/images/review-dog-may.jpg",
                            r.getCustomerName() + " & Bé " + r.getPetName() + " (" + r.getPetSpecies() + ")",
                            r.getSummaryLabel()
                    ));
                }
            }
        } catch (Exception ignored) {
            // Fall back to default marketing reviews if DB is unavailable.
        }
        if (reviews.isEmpty()) {
            reviews = buildDefaultReviews();
        }
        req.setAttribute("reviews", reviews);
    }

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");
        resp.setCharacterEncoding("UTF-8");

        if ("/dat-lich".equals(req.getServletPath())) {
            resp.sendRedirect(req.getContextPath() + "/customer/dat-lich");
            return;
        }

        HttpSession session = req.getSession(false);
        if (session != null) {
            Object profileSuccess = session.getAttribute("profileSuccess");
            if (profileSuccess != null) {
                req.setAttribute("profileSuccess", profileSuccess);
                session.removeAttribute("profileSuccess");
            }
            Object profileError = session.getAttribute("profileError");
            if (profileError != null) {
                req.setAttribute("profileError", profileError);
                session.removeAttribute("profileError");
            }
        }

        loadHomePageData(req);
        req.getRequestDispatcher("/index.jsp").forward(req, resp);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        req.setCharacterEncoding("UTF-8");
        resp.setCharacterEncoding("UTF-8");

        resp.sendRedirect(req.getContextPath() + "/customer/dat-lich");
    }
}
