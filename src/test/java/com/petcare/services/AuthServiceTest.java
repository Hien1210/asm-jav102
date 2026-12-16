package com.petcare.services;

import com.petcare.daos.AccountDAO;
import com.petcare.daos.EmailVerificationDAO;
import com.petcare.daos.PasswordResetDAO;
import com.petcare.models.Users;
import org.junit.jupiter.api.Test;
import java.lang.reflect.Proxy;
import java.sql.SQLException;
import java.time.LocalDateTime;
import static org.junit.jupiter.api.Assertions.*;

class AuthServiceTest {
    private AccountDAO dao(boolean updateResult) {
        return (AccountDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
                new Class[]{AccountDAO.class}, (p, m, a) -> switch (m.getName()) {
                    case "findById", "findByIdentifier" -> new Users(7, "QA", "qa@example.test",
                            "0901111222", "OldPass@123", "CUSTOMER", true, null);
                    case "existsByEmail", "existsByPhone" -> false;
                    case "updateProfile", "updatePassword" -> updateResult;
                    default -> null;
                });
    }

    @Test void overlongNameIsRejectedBeforeDatabaseWrite() {
        AuthService service = new AuthService(dao(true));
        assertThrows(IllegalArgumentException.class, () -> service.registerCustomer(
                "a".repeat(101), "0901111222", "qa@example.test", "Password@123"));
    }

    @Test void unsuccessfulProfileUpdateCannotReportSuccess() {
        assertThrows(SQLException.class, () -> new AuthService(dao(false)).updateProfile(
                7, "QA", "0901111222", "qa@example.test"));
    }

    @Test void unsuccessfulPasswordUpdateCannotReportSuccess() {
        assertThrows(SQLException.class, () -> new AuthService(dao(false)).changePassword(
                7, "OldPass@123", "NewPass@123"));
    }

    @Test void passwordChangeWorksWhenProfileProcedureOmitsHash() throws Exception {
        // findById intentionally has no hash; authentication supplies it separately.
        AccountDAO repository = (AccountDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
                new Class[]{AccountDAO.class}, (p, m, a) -> switch (m.getName()) {
                    case "findById" -> new Users(7, "QA", "qa@example.test", "0901111222",
                            null, "CUSTOMER", true, null);
                    case "findByIdentifier" -> new Users(7, "QA", "qa@example.test", "0901111222",
                            "OldPass@123", "CUSTOMER", true, null);
                    case "updatePassword" -> true;
                    default -> null;
                });
        new AuthService(repository).changePassword(7, "OldPass@123", "NewPass@123");
    }

    private AccountDAO dao(boolean updateResult, Users createResult) {
        return (AccountDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
                new Class[]{AccountDAO.class}, (p, m, a) -> switch (m.getName()) {
                    case "findById", "findByIdentifier" -> new Users(7, "QA", "qa@example.test",
                            "0901111222", "OldPass@123", "CUSTOMER", true, null);
                    case "existsByEmail", "existsByPhone" -> false;
                    case "updateProfile", "updatePassword" -> updateResult;
                    case "create" -> createResult;
                    default -> null;
                });
    }

    private static class FakeEmailVerificationDAO implements EmailVerificationDAO {
        int createCalls = 0;
        boolean pending;
        String consumeReturns;

        @Override
        public void createToken(int userId, String tokenHash, LocalDateTime expiresAt) {
            createCalls++;
        }

        @Override
        public boolean consumeOtp(int userId, String tokenHash) {
            return "match".equals(consumeReturns);
        }

        @Override
        public boolean hasPendingVerification(int userId) {
            return pending;
        }
    }

    @Test void registeringSendsAVerificationEmailAndStoresItsToken() throws Exception {
        Users created = new Users(9, "QA", "qa@example.test", "0901111222",
                "hash", "CUSTOMER", true, null);
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO();
        AuthService service = new AuthService(dao(true, created), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, body) -> { });
        service.registerCustomer("QA", "0901111222", "qa@example.test", "Password@123");
        assertEquals(1, verificationDao.createCalls);
    }

    @Test void verificationOtpIsSixDigitsAndStoredAsScopedHash() throws Exception {
        Users created = new Users(9, "QA", "qa@example.test", "0901111222",
                "hash", "CUSTOMER", true, null);
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO() {
            @Override public void createToken(int userId, String tokenHash, LocalDateTime expiresAt) {
                super.createToken(userId, tokenHash, expiresAt);
                assertEquals(9, userId);
                assertEquals(64, tokenHash.length());
                assertTrue(expiresAt.isAfter(LocalDateTime.now().plusHours(23)));
            }
        };
        String[] body = new String[1];
        AuthService service = new AuthService(dao(true, created), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, html) -> body[0] = html);
        service.registerCustomer("QA", "0901111222", "qa@example.test", "Password@123");
        assertNotNull(body[0]);
        assertTrue(body[0].matches("(?s).*>[0-9]{6}</p>.*"));
        assertFalse(body[0].contains("?token="));
    }

    @Test void verificationOtpCanBeUsedOnlyOnceAndOnlyForMatchingCode() throws Exception {
        Users created = new Users(7, "QA", "qa@example.test", "0901111222",
                "hash", "CUSTOMER", true, null);
        final String[] storedHash = new String[1];
        final boolean[] used = new boolean[1];
        EmailVerificationDAO verificationDao = new EmailVerificationDAO() {
            @Override public void createToken(int userId, String hash, LocalDateTime expiresAt) {
                storedHash[0] = hash;
            }
            @Override public boolean consumeOtp(int userId, String hash) {
                if (userId != 7 || used[0] || !hash.equals(storedHash[0])) return false;
                used[0] = true;
                return true;
            }
            @Override public boolean hasPendingVerification(int userId) { return !used[0]; }
        };
        String[] body = new String[1];
        AuthService service = new AuthService(dao(true, created), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, html) -> body[0] = html);
        service.registerCustomer("QA", "0901111222", "qa@example.test", "Password@123");
        String otp = body[0].replaceFirst("(?s).*letter-spacing:8px;color:#075C45\\\">([0-9]{6})</p>.*", "$1");
        String wrong = otp.equals("000000") ? "000001" : "000000";
        assertThrows(IllegalArgumentException.class, () -> service.verifyEmail("qa@example.test", wrong));
        assertDoesNotThrow(() -> service.verifyEmail("qa@example.test", otp));
        assertThrows(IllegalArgumentException.class, () -> service.verifyEmail("qa@example.test", otp));
    }

    @Test void registrationMailOutageStillStoresAVerificationToken() throws Exception {
        Users created = new Users(9, "QA", "qa@example.test", "0901111222",
                "hash", "CUSTOMER", true, null);
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO();
        AuthService.MailSender brokenSender = (to, subject, body) -> { throw new RuntimeException("SMTP down"); };
        AuthService service = new AuthService(dao(true, created), new PasswordResetDAOImplStub(),
                verificationDao, brokenSender);
        assertDoesNotThrow(() -> service.registerCustomer(
                "QA", "0901111222", "qa@example.test", "Password@123"));
        assertEquals(1, verificationDao.createCalls);
    }

    @Test void loginIsBlockedWhileEmailVerificationIsPending() {
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO();
        verificationDao.pending = true;
        AuthService service = new AuthService(dao(true, null), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, body) -> { });
        assertThrows(IllegalArgumentException.class,
                () -> service.authenticate("qa@example.test", "OldPass@123"));
    }

    @Test void loginSucceedsOnceEmailVerificationIsNoLongerPending() throws Exception {
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO();
        verificationDao.pending = false;
        AuthService service = new AuthService(dao(true, null), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, body) -> { });
        assertDoesNotThrow(() -> service.authenticate("qa@example.test", "OldPass@123"));
    }

    @Test void verifyingWithAnInvalidTokenIsRejected() {
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO();
        verificationDao.consumeReturns = "no-match";
        AuthService service = new AuthService(dao(true, null), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, body) -> { });
        assertThrows(IllegalArgumentException.class, () -> service.verifyEmail("qa@example.test", "123456"));
    }

    @Test void verifyingWithAValidTokenSucceeds() {
        FakeEmailVerificationDAO verificationDao = new FakeEmailVerificationDAO();
        verificationDao.consumeReturns = "match";
        AuthService service = new AuthService(dao(true, null), new PasswordResetDAOImplStub(),
                verificationDao, (to, subject, body) -> { });
        assertDoesNotThrow(() -> service.verifyEmail("qa@example.test", "123456"));
    }

    private static class PasswordResetDAOImplStub implements PasswordResetDAO {
        @Override public void createToken(int userId, String tokenHash, LocalDateTime expiresAt) { }
        @Override public boolean consumeOtp(int userId, String tokenHash) { return false; }
    }

    private static class FakePasswordResetDAO implements PasswordResetDAO {
        int createCalls = 0;
        String consumeReturns;
        String lastTokenHash;

        @Override
        public void createToken(int userId, String tokenHash, LocalDateTime expiresAt) {
            createCalls++;
            lastTokenHash = tokenHash;
        }

        @Override
        public boolean consumeOtp(int userId, String tokenHash) {
            return "match".equals(consumeReturns);
        }
    }

    @Test void requestingResetForUnknownIdentifierNeverCreatesAToken() throws Exception {
        AccountDAO repository = (AccountDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
                new Class[]{AccountDAO.class}, (p, m, a) -> switch (m.getName()) {
                    case "findByIdentifier" -> null;
                    default -> null;
                });
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        new AuthService(repository, resetDao).requestPasswordReset("khong-ton-tai@example.test");
        assertEquals(0, resetDao.createCalls);
    }

    @Test void requestingResetForKnownActiveUserCreatesAToken() throws Exception {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        AuthService service = new AuthService(dao(true), resetDao, (to, subject, body) -> { });
        service.requestPasswordReset("qa@example.test");
        assertEquals(1, resetDao.createCalls);
        assertNotNull(resetDao.lastTokenHash);
    }

    @Test void resetOtpEmailContainsSixDigitsAndStoresOnlyHash() throws Exception {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        String[] body = new String[1];
        AuthService service = new AuthService(dao(true), resetDao, (to, subject, html) -> body[0] = html);
        service.requestPasswordReset("qa@example.test");
        assertNotNull(body[0]);
        assertTrue(body[0].matches("(?s).*>[0-9]{6}</p>.*"));
        assertEquals(64, resetDao.lastTokenHash.length());
        assertFalse(body[0].contains(resetDao.lastTokenHash));
    }

    @Test void resetOtpRejectsWrongCodeAndReplay() throws Exception {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO() {
            boolean used;
            @Override public boolean consumeOtp(int userId, String hash) {
                if (userId != 7 || used || !hash.equals(lastTokenHash)) return false;
                used = true;
                return true;
            }
        };
        String[] body = new String[1];
        AuthService service = new AuthService(dao(true), resetDao, (to, subject, html) -> body[0] = html);
        service.requestPasswordReset("qa@example.test");
        String otp = body[0].replaceFirst("(?s).*letter-spacing:8px;color:#075C45\\\">([0-9]{6})</p>.*", "$1");
        String wrong = otp.equals("000000") ? "000001" : "000000";
        assertThrows(IllegalArgumentException.class,
                () -> service.resetPasswordWithOtp("qa@example.test", wrong, "NewPass@123"));
        assertDoesNotThrow(() -> service.resetPasswordWithOtp("qa@example.test", otp, "NewPass@123"));
        assertThrows(IllegalArgumentException.class,
                () -> service.resetPasswordWithOtp("qa@example.test", otp, "NewPass@123"));
    }

    @Test void resettingWithAnInvalidTokenIsRejected() {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        resetDao.consumeReturns = "no-match";
        AuthService service = new AuthService(dao(true), resetDao);
        assertThrows(IllegalArgumentException.class,
                () -> service.resetPasswordWithOtp("qa@example.test", "123456", "NewPass@123"));
    }

    @Test void resettingWithAValidTokenUpdatesThePassword() throws Exception {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        resetDao.consumeReturns = "match";
        AuthService service = new AuthService(dao(true), resetDao);
        assertDoesNotThrow(() -> service.resetPasswordWithOtp("qa@example.test", "123456", "NewPass@123"));
    }

    @Test void resetPasswordRejectsTooShortNewPassword() {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        resetDao.consumeReturns = "match";
        AuthService service = new AuthService(dao(true), resetDao);
        assertThrows(IllegalArgumentException.class,
                () -> service.resetPasswordWithOtp("qa@example.test", "123456", "short"));
    }

    @Test void dedicatedResetRejectsLoggedInEmailMismatch() {
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        AuthService service = new AuthService(dao(true), resetDao, (to, subject, html) -> { });
        assertThrows(IllegalArgumentException.class,
                () -> service.requestPasswordResetByEmail("other@example.test", 7));
        assertEquals(0, resetDao.createCalls);
    }

    @Test void dedicatedResetThrowsWhenMailConfigMissing() {
        AccountDAO repo = (AccountDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
                new Class[]{AccountDAO.class}, (p, m, a) -> switch (m.getName()) {
                    case "findById", "findByEmail", "findByIdentifier" -> new Users(7, "QA", "qa@example.test",
                            "0901111222", "OldPass@123", "CUSTOMER", true, null);
                    default -> null;
                });
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO();
        AuthService service = new AuthService(repo, resetDao, (to, subject, html) -> {
            throw new RuntimeException("Chưa cấu hình Gmail SMTP");
        });
        assertThrows(IllegalStateException.class,
                () -> service.requestPasswordResetByEmail("qa@example.test", 7));
    }

    @Test void dedicatedThreeStepResetVerifiesOtpThenUpdatesPassword() throws Exception {
        AccountDAO repo = (AccountDAO) Proxy.newProxyInstance(getClass().getClassLoader(),
                new Class[]{AccountDAO.class}, (p, m, a) -> switch (m.getName()) {
                    case "findById", "findByEmail", "findByIdentifier" -> new Users(7, "QA", "qa@example.test",
                            "0901111222", "OldPass@123", "CUSTOMER", true, null);
                    case "updatePassword" -> true;
                    default -> null;
                });
        FakePasswordResetDAO resetDao = new FakePasswordResetDAO() {
            boolean used;
            @Override public boolean consumeOtp(int userId, String hash) {
                if (userId != 7 || used || !hash.equals(lastTokenHash)) return false;
                used = true;
                return true;
            }
        };
        String[] body = new String[1];
        AuthService service = new AuthService(repo, resetDao, (to, subject, html) -> body[0] = html);
        service.requestPasswordResetByEmail("qa@example.test", 7);
        String otp = body[0].replaceFirst("(?s).*letter-spacing:8px;color:#075C45\\\">([0-9]{6})</p>.*", "$1");

        String wrong = otp.equals("000000") ? "000001" : "000000";
        assertThrows(IllegalArgumentException.class,
                () -> service.verifyPasswordResetOtp("qa@example.test", wrong));

        Users verified = service.verifyPasswordResetOtp("qa@example.test", otp);
        assertEquals(7, verified.getUserId());
        assertThrows(IllegalArgumentException.class,
                () -> service.verifyPasswordResetOtp("qa@example.test", otp));

        assertThrows(IllegalArgumentException.class,
                () -> service.completeVerifiedPasswordReset(7, "short"));
        assertDoesNotThrow(() -> service.completeVerifiedPasswordReset(7, "NewStrong@123"));
    }
}
