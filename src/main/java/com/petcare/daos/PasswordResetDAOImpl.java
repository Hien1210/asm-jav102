package com.petcare.daos;

import com.petcare.utils.DBUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;

public class PasswordResetDAOImpl implements PasswordResetDAO {

    @Override
    public void createToken(int userId, String tokenHash, LocalDateTime expiresAt) throws SQLException {
        try (Connection conn = DBUtil.getConnection()) {
            try (CallableStatement cs = conn.prepareCall("{call dbo.CreatePasswordResetToken(?, ?, ?)}")) {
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
                            "DELETE FROM dbo.PasswordResetTokens WHERE ma_tai_khoan = ? AND su_dung_luc IS NULL")) {
                        del.setInt(1, userId);
                        del.executeUpdate();
                    }
                    try (PreparedStatement ins = conn.prepareStatement(
                            "INSERT INTO dbo.PasswordResetTokens(ma_tai_khoan, ma_xac_thuc_bam, het_han_luc) VALUES (?, ?, ?)")) {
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
                        "EXEC dbo.CreatePasswordResetToken @user_id = @p0, @token_hash = @p1, @expires_at = @p2;",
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
            try (CallableStatement cs = conn.prepareCall("{call dbo.ConsumePasswordResetOtp(?, ?, ?)}")) {
                cs.setInt(1, userId);
                cs.setString(2, tokenHash);
                cs.registerOutParameter(3, java.sql.Types.BIT);
                cs.execute();
                return cs.getBoolean(3);
            }
        } catch (SQLException e) {
            if (DBUtil.isConnectionFailure(e)) {
                return DBUtil.executeLocalScalarInt(
                        "DECLARE @m BIT = 0; EXEC dbo.ConsumePasswordResetOtp @user_id = @p0, @token_hash = @p1, "
                                + "@matched = @m OUTPUT; SELECT CAST(@m AS INT);",
                        DBUtil.localIntParam(userId),
                        DBUtil.localStringParam(tokenHash)) == 1;
            }
            throw e;
        }
    }
}
