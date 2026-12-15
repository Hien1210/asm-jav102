package com.petcare.services;

import com.petcare.daos.ReviewDAO;
import org.junit.jupiter.api.Test;

import java.lang.reflect.Proxy;
import java.sql.SQLException;
import java.util.concurrent.atomic.AtomicInteger;

import static org.junit.jupiter.api.Assertions.*;

class ReviewServiceTest {

    @Test
    void rejectsOutOfRangeRatingAndOverlongComment() {
        ReviewService service = new ReviewService(null);
        assertThrows(IllegalArgumentException.class, () -> service.submitReview(1, 10, 0, "ok"));
        assertThrows(IllegalArgumentException.class, () -> service.submitReview(1, 10, 6, "ok"));
        assertThrows(IllegalArgumentException.class, () -> service.submitReview(1, 10, 5, "x".repeat(1001)));
    }

    @Test
    void translatesDuplicateAndIncompleteSqlErrors() {
        ReviewDAO dupDao = (ReviewDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{ReviewDAO.class},
                (p, m, a) -> { throw new SQLException("Duplicate", "23000", 2627); });
        SQLException dupEx = assertThrows(SQLException.class, () ->
                new ReviewService(dupDao).submitReview(1, 10, 5, "Tốt"));
        assertTrue(dupEx.getMessage().contains("đã được đánh giá"));

        ReviewDAO notDoneDao = (ReviewDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{ReviewDAO.class},
                (p, m, a) -> { throw new SQLException("Not completed", "S0000", 51044); });
        SQLException notDoneEx = assertThrows(SQLException.class, () ->
                new ReviewService(notDoneDao).submitReview(1, 10, 5, "Tốt"));
        assertTrue(notDoneEx.getMessage().contains("hoàn thành"));
    }

    @Test
    void submitsValidReview() throws Exception {
        AtomicInteger savedRating = new AtomicInteger();
        ReviewDAO okDao = (ReviewDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{ReviewDAO.class},
                (p, m, a) -> {
                    if ("submitReview".equals(m.getName())) {
                        savedRating.set((int) a[2]);
                    }
                    return null;
                });
        new ReviewService(okDao).submitReview(1, 10, 5, "Rất hài lòng!");
        assertEquals(5, savedRating.get());
    }

    @Test
    void updatesAndDeletesOwnedReviewWithValidation() throws Exception {
        AtomicInteger updatedRating = new AtomicInteger();
        AtomicInteger deletedId = new AtomicInteger();
        ReviewDAO okDao = (ReviewDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{ReviewDAO.class},
                (p, m, a) -> {
                    if ("updateReview".equals(m.getName())) {
                        updatedRating.set((int) a[2]);
                    } else if ("deleteReview".equals(m.getName())) {
                        deletedId.set((int) a[0]);
                    }
                    return null;
                });
        ReviewService service = new ReviewService(okDao);
        assertThrows(IllegalArgumentException.class, () -> service.updateReview(1, 0, 5, "ok"));
        assertThrows(IllegalArgumentException.class, () -> service.updateReview(1, 9, 0, "ok"));
        assertThrows(IllegalArgumentException.class, () -> service.updateReview(1, 9, 5, "x".repeat(1001)));
        assertThrows(IllegalArgumentException.class, () -> service.deleteReview(1, -1));

        service.updateReview(1, 9, 4, "Cập nhật nhận xét");
        assertEquals(4, updatedRating.get());
        service.deleteReview(1, 9);
        assertEquals(9, deletedId.get());

        ReviewDAO notOwnedDao = (ReviewDAO) Proxy.newProxyInstance(getClass().getClassLoader(), new Class[]{ReviewDAO.class},
                (p, m, a) -> { throw new SQLException("Not owned", "S0000", 51072); });
        SQLException ex = assertThrows(SQLException.class, () -> new ReviewService(notOwnedDao).deleteReview(1, 9));
        assertTrue(ex.getMessage().contains("không thuộc tài khoản"));
    }
}
