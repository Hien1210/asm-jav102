package com.petcare.daos;

import com.petcare.utils.DBUtil;

import java.sql.CallableStatement;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.LocalDateTime;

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
                            "DELETE FROM dbo.EmailVerificationTokens WHERE user_id = ? AND used_at IS NULL")) {
                        del.setInt(1, userId);
                        del.executeUpdate();
                    }
                    try (PreparedStatement ins = conn.prepareStatement(
                            "INSERT INTO dbo.EmailVerificationTokens(user_id, token_hash, expires_at) VALUES (?, ?, ?)")) {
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
        }
    }

    @Override
    public boolean hasPendingVerification(int userId) throws SQLException {
        try (Connection conn = DBUtil.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT 1 FROM dbo.EmailVerificationTokens "
                     + "WHERE user_id = ? AND used_at IS NULL")) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }
}
