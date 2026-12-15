package com.petcare.daos;

import com.petcare.utils.DBUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.util.List;

public class EmailVerificationDAOImpl implements EmailVerificationDAO {

    @Override
    public void createToken(int userId, String tokenHash, LocalDateTime expiresAt) throws SQLException {
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement cs = conn.prepareCall("{call dbo.CreateEmailVerificationToken(?, ?, ?)}")) {
                cs.setInt(1, userId);
                cs.setString(2, tokenHash);
                cs.setTimestamp(3, Timestamp.valueOf(expiresAt));
                cs.execute();
            } catch (SQLException procErr) {
                if (procErr.getErrorCode() != 2812 && procErr.getErrorCode() != 229) {
                    throw procErr;
                }
                conn.setAutoCommit(false);
                try {
                    try (PreparedStatement del = conn.prepareStatement(
                            "DELETE FROM dbo.EmailVerificationTokens WHERE ma_tai_khoan = ? AND su_dung_luc IS NULL")) {
                        del.setInt(1, userId);
                        del.executeUpdate();
                    }
                    try (PreparedStatement ins = conn.prepareStatement(
                            "INSERT INTO dbo.EmailVerificationTokens(ma_tai_khoan, ma_xac_thuc_bam, het_han_luc) VALUES (?, ?, ?)")) {
                        ins.setInt(1, userId);
                        ins.setString(2, tokenHash);
                        ins.setTimestamp(3, Timestamp.valueOf(expiresAt));
                        ins.executeUpdate();
                    }
                    conn.commit();
                } catch (SQLException e) {
                    conn.rollback();
                    throw e;
                } finally {
                    conn.setAutoCommit(true);
                }
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                DBUtil.executeLocalNonQuery(
                        "EXEC dbo.CreateEmailVerificationToken @user_id = @p0, @token_hash = @p1, @expires_at = @p2;",
                        DBUtil.localIntParam(userId),
                        DBUtil.localStringParam(tokenHash),
                        DBUtil.localLocalDateTimeParam(expiresAt));
                return;
            }
            throw e;
        }
    }

    @Override
    public boolean consumeOtp(int userId, String tokenHash) throws SQLException {
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement cs = conn.prepareCall("{call dbo.ConsumeEmailVerificationOtp(?, ?, ?)}")) {
                cs.setInt(1, userId);
                cs.setString(2, tokenHash);
                cs.registerOutParameter(3, java.sql.Types.BIT);
                cs.execute();
                return cs.getBoolean(3);
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                return DBUtil.executeLocalScalarInt(
                        "DECLARE @m BIT = 0; EXEC dbo.ConsumeEmailVerificationOtp @user_id = @p0, @token_hash = @p1, "
                                + "@matched = @m OUTPUT; SELECT CAST(@m AS INT);",
                        DBUtil.localIntParam(userId),
                        DBUtil.localStringParam(tokenHash)) == 1;
            }
            throw e;
        }
    }

    @Override
    public boolean hasPendingVerification(int userId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT 1 FROM dbo.EmailVerificationTokens "
                     + "WHERE ma_tai_khoan = ? AND su_dung_luc IS NULL AND het_han_luc > SYSDATETIME()")) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                try {
                    List<String[]> rows = DBUtil.queryLocalSql(
                            "SELECT TOP (1) 1 FROM dbo.EmailVerificationTokens WHERE user_id = @p0 AND used_at IS NULL",
                            DBUtil.localIntParam(userId));
                    return !rows.isEmpty();
                } catch (SQLException localErr) {
                    if (localErr.getErrorCode() == 208 || localErr.getErrorCode() == 229) {
                        return false;
                    }
                    throw localErr;
                }
            }
            if (e.getErrorCode() == 208 || e.getErrorCode() == 229) {
                return false;
            }
            throw e;
        }
    }
}
