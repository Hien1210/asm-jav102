package com.petcare.daos;

import com.petcare.utils.PublicIds;

import com.petcare.models.Rooms;

import java.sql.SQLException;
import java.time.LocalDate;
import java.util.List;

public interface RoomDAO {
    record Stay(int id, String pet, String room, LocalDate arrival, LocalDate departure, String status) {
        public String message() {
            var format = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy");
            String state = switch (status) {
                case "PENDING" -> "chờ xác nhận";
                case "CONFIRMED" -> "đã xác nhận";
                default -> "đang lưu trú";
            };
            return "Bé " + pet + " đã có lịch #" + PublicIds.code("appointment",id) + " (" + state + ") tại phòng " + room
                    + " từ " + arrival.format(format) + " đến " + departure.format(format)
                    + ". Đổi phòng vẫn trùng lịch của bé. Hãy chọn ngày khác hoặc kiểm tra lịch đã đặt.";
        }
    }

    record ServiceConflict(int id, String pet, String service, java.time.LocalDateTime start, java.time.LocalDateTime end) {
        public String message() {
            var format = java.time.format.DateTimeFormatter.ofPattern("HH:mm dd/MM/yyyy");
            return "Bé " + pet + " có lịch " + service + " #" + PublicIds.code("appointment",id)
                    + " từ " + start.format(format) + " đến " + end.format(format)
                    + ". Đổi phòng vẫn trùng giờ dịch vụ. Hãy đổi ngày lưu trú hoặc dời lịch dịch vụ.";
        }
    }
    ServiceConflict overlappingService(int owner, int pet, LocalDate in, LocalDate out) throws SQLException;

    Stay overlappingStay(int owner, int pet, LocalDate in, LocalDate out) throws SQLException;

    record Stay(int id, String pet, String room, LocalDate arrival, LocalDate departure, String status) {
        public String message() {
            var format = java.time.format.DateTimeFormatter.ofPattern("dd/MM/yyyy");
            String state = switch (status) {
                case "PENDING" -> "chờ xác nhận";
                case "CONFIRMED" -> "đã xác nhận";
                default -> "đang lưu trú";
            };
            return "Bé " + pet + " đã có lịch #" + id + " (" + state + ") tại phòng " + room
                    + " từ " + arrival.format(format) + " đến " + departure.format(format)
                    + ". Đổi phòng vẫn trùng lịch của bé. Hãy chọn ngày khác hoặc kiểm tra lịch đã đặt.";
        }
    }

    record ServiceConflict(int id, String pet, String service, java.time.LocalDateTime start, java.time.LocalDateTime end) {
        public String message() {
            var format = java.time.format.DateTimeFormatter.ofPattern("HH:mm dd/MM/yyyy");
            return "Bé " + pet + " có lịch " + service + " #" + id
                    + " từ " + start.format(format) + " đến " + end.format(format)
                    + ". Đổi phòng vẫn trùng giờ dịch vụ. Hãy đổi ngày lưu trú hoặc dời lịch dịch vụ.";
        }
    }

    ServiceConflict overlappingService(int owner, int pet, LocalDate in, LocalDate out) throws SQLException;

    Stay overlappingStay(int owner, int pet, LocalDate in, LocalDate out) throws SQLException;

    /** Non-maintenance rooms that can be booked for boarding. */
    List<Rooms> findBookableRooms() throws SQLException;

    /** Non-maintenance rooms without overlapping active stays in [checkIn, checkOut). */
    List<Rooms> findAvailableRoomsForDates(LocalDate checkIn, LocalDate checkOut) throws SQLException;

    Rooms findById(int roomId) throws SQLException;
}
