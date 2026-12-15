package com.petcare.daos;

import com.petcare.models.Services;
import com.petcare.utils.DBUtil;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

public class ServiceDAOImpl implements ServiceDAO {

    private Services mapRow(ResultSet rs) throws SQLException {
        Services service = new Services();
        service.setServiceId(rs.getInt("ma_dich_vu"));
        service.setName(rs.getString("ten"));
        service.setDescription(rs.getString("mo_ta"));
        service.setCategory(rs.getString("nhom_dich_vu"));
        service.setDurationMinutes(rs.getInt("thoi_luong_phut"));
        service.setPrice(rs.getBigDecimal("gia"));
        service.setActive(rs.getBoolean("dang_hoat_dong"));
        return service;
    }

    private Services mapLocalRow(String[] cols) {
        Services service = new Services();
        service.setServiceId(Integer.parseInt(cols[0]));
        service.setName(cols[1]);
        service.setDescription(cols[2]);
        service.setCategory(cols[3]);
        service.setDurationMinutes(Integer.parseInt(cols[4]));
        service.setPrice(new BigDecimal(cols[5]));
        service.setActive("1".equals(cols[6]) || "true".equalsIgnoreCase(cols[6]));
        return service;
    }

    @Override
    public List<Services> findActiveBookable() throws SQLException {
        List<Services> services = new ArrayList<>();
        String sql = "SELECT ma_dich_vu, ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong "
                + "FROM dbo.DichVu WHERE dang_hoat_dong = 1 AND nhom_dich_vu <> 'BOARDING' ORDER BY nhom_dich_vu, ten";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            while (rs.next()) {
                services.add(mapRow(rs));
            }
            return services;
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                for (String[] cols : DBUtil.queryLocalSql(sql)) {
                    services.add(mapLocalRow(cols));
                }
                return services;
            }
            throw e;
        }
    }

    @Override
    public Services findById(int serviceId) throws SQLException {
        String sql = "SELECT ma_dich_vu, ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong "
                + "FROM dbo.DichVu WHERE ma_dich_vu = ?";
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            stmt.setInt(1, serviceId);
            try (ResultSet rs = stmt.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                String localSql = "SELECT ma_dich_vu, ten, mo_ta, nhom_dich_vu, thoi_luong_phut, gia, dang_hoat_dong "
                        + "FROM dbo.DichVu WHERE ma_dich_vu = @p0";
                List<String[]> rows = DBUtil.queryLocalSql(localSql, DBUtil.localIntParam(serviceId));
                return rows.isEmpty() ? null : mapLocalRow(rows.get(0));
            }
            throw e;
        }
    }
}
