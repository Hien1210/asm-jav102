package com.petcare.daos;

import java.sql.SQLException;
import java.time.LocalDateTime;

public interface PasswordResetDAO {

    /** Invalidates any still-usable tokens for the user, then stores a fresh one. */
    void createToken(int userId, String tokenHash, LocalDateTime expiresAt) throws SQLException;

    /** Consumes a matching OTP; five wrong attempts invalidate it. */
    boolean consumeOtp(int userId, String tokenHash) throws SQLException;
}
