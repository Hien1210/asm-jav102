package com.petcare.services;

import at.favre.lib.crypto.bcrypt.BCrypt;
import com.petcare.daos.AccountDAO;
import com.petcare.daos.AccountDAOImpl;
import com.petcare.daos.EmailVerificationDAO;
import com.petcare.daos.EmailVerificationDAOImpl;
import com.petcare.daos.PasswordResetDAO;
import com.petcare.daos.PasswordResetDAOImpl;
import com.petcare.models.Users;
import com.petcare.utils.EmailTemplateUtil;
import com.petcare.utils.MailUtil;
import com.petcare.utils.ValidationUtil;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.sql.SQLException;
import java.time.LocalDateTime;
import java.util.logging.Level;
import java.util.logging.Logger;

public class AuthService {
    private static final int BCRYPT_COST = 12;
    private static final int RESET_TOKEN_VALID_MINUTES = 15;
    private static final int VERIFICATION_TOKEN_VALID_HOURS = 24;
    private static final Logger LOGGER = Logger.getLogger(AuthService.class.getName());
    private static final SecureRandom OTP_RANDOM = new SecureRandom();
    private final AccountDAO accountDAO;
    private final PasswordResetDAO passwordResetDAO;
    private final EmailVerificationDAO emailVerificationDAO;
    private final MailSender mailSender;

    @FunctionalInterface
    public interface MailSender {
        void send(String to, String subject, String htmlBody) throws Exception;
    }

    public AuthService() {
        this(new AccountDAOImpl(), new PasswordResetDAOImpl());
    }

    public AuthService(AccountDAO accountDAO) {
        this(accountDAO, new PasswordResetDAOImpl());
    }

    public AuthService(AccountDAO accountDAO, PasswordResetDAO passwordResetDAO) {
        this(accountDAO, passwordResetDAO, new EmailVerificationDAOImpl(), MailUtil::send);
    }

    public AuthService(AccountDAO accountDAO, PasswordResetDAO passwordResetDAO, MailSender mailSender) {
        this(accountDAO, passwordResetDAO, new EmailVerificationDAOImpl(), mailSender);
    }

    public AuthService(AccountDAO accountDAO, PasswordResetDAO passwordResetDAO,
                        EmailVerificationDAO emailVerificationDAO, MailSender mailSender) {
        this.accountDAO = accountDAO;
        this.passwordResetDAO = passwordResetDAO;
        this.emailVerificationDAO = emailVerificationDAO;
        this.mailSender = mailSender;
    }

    public static String hashPassword(String rawPassword) {
        if (rawPassword == null || rawPassword.isEmpty()) {
            throw new IllegalArgumentException("Mật khẩu không được để trống.");
        }
        return BCrypt.withDefaults().hashToString(BCRYPT_COST, rawPassword.toCharArray());
    }

    public static boolean verifyPassword(String rawPassword, String storedHash) {
        if (rawPassword == null || storedHash == null || storedHash.isEmpty()) {
            return false;
        }
        if (storedHash.startsWith("$2a$") || storedHash.startsWith("$2b$") || storedHash.startsWith("$2y$")) {
            BCrypt.Result result = BCrypt.verifyer().verify(rawPassword.toCharArray(), storedHash);
            return result.verified;
        }
        return MessageDigest.isEqual(
                rawPassword.getBytes(StandardCharsets.UTF_8),
                storedHash.getBytes(StandardCharsets.UTF_8)
        );
    }

    public Users registerCustomer(String fullName, String phone, String email, String rawPassword) throws SQLException {
        String cleanName = fullName != null ? fullName.trim() : "";
        String cleanPhone = ValidationUtil.normalizePhone(phone);
        String cleanEmail = ValidationUtil.normalizeEmail(email);

        if (cleanName.isEmpty() || cleanName.length() > 100) {
            throw new IllegalArgumentException("Vui lòng nhập họ và tên.");
        }
        if (!ValidationUtil.isValidPhone(cleanPhone)) {
            throw new IllegalArgumentException("Số điện thoại không hợp lệ (ví dụ: 0912345678).");
        }
        if (cleanEmail.isEmpty() || !ValidationUtil.isValidEmail(cleanEmail)) {
            throw new IllegalArgumentException("Địa chỉ Email không đúng định dạng.");
        }
        if (rawPassword == null || rawPassword.length() < 8) {
            throw new IllegalArgumentException("Mật khẩu tạo mới phải có tối thiểu 8 ký tự.");
        }

        if (accountDAO.existsByPhone(cleanPhone)) {
            throw new IllegalArgumentException("Số điện thoại này đã được đăng ký tài khoản.");
        }
        if (accountDAO.existsByEmail(cleanEmail)) {
            throw new IllegalArgumentException("Địa chỉ Email này đã được sử dụng.");
        }

        Users newUser = new Users();
        newUser.setFullName(cleanName);
        newUser.setPhone(cleanPhone);
        newUser.setEmail(cleanEmail);
        newUser.setPasswordHash(hashPassword(rawPassword));
        newUser.setRole(Users.ROLE_CUSTOMER);
        newUser.setActive(true);

        Users created = accountDAO.create(newUser);
        sendVerificationOtp(created);
        return created;
    }

    private void sendVerificationOtp(Users user) throws SQLException {
        String otp = generateOtp();
        emailVerificationDAO.createToken(user.getUserId(), otpHash("verify", user.getUserId(), otp),
                LocalDateTime.now().plusHours(VERIFICATION_TOKEN_VALID_HOURS));
        try {
            mailSender.send(user.getEmail(), "PetCare - Mã xác thực email",
                    EmailTemplateUtil.buildVerificationOtpHtml(user.getFullName(), otp, VERIFICATION_TOKEN_VALID_HOURS));
        } catch (Exception mailError) {
            LOGGER.log(Level.WARNING, "Không gửi được OTP xác thực email.", mailError);
        }
    }

    public void resendVerificationOtp(String identifier) throws SQLException {
        if (identifier == null || identifier.isBlank()) return;
        Users user = accountDAO.findByIdentifier(identifier.trim());
        if (user != null && user.isActive() && emailVerificationDAO.hasPendingVerification(user.getUserId())) {
            try {
                sendVerificationOtp(user);
            } catch (SQLException e) {
                if (e.getErrorCode() != 51072) throw e;
            }
        }
    }

    public void verifyEmail(String identifier, String otp) throws SQLException {
        if (!isValidOtp(otp) || identifier == null || identifier.isBlank()) {
            throw new IllegalArgumentException("Mã xác thực không hợp lệ hoặc đã hết hạn.");
        }
        Users user = accountDAO.findByIdentifier(identifier.trim());
        if (user == null || !emailVerificationDAO.consumeOtp(user.getUserId(),
                otpHash("verify", user.getUserId(), otp))) {
            throw new IllegalArgumentException("Mã xác thực không hợp lệ hoặc đã hết hạn.");
        }
    }

    public Users authenticate(String identifier, String rawPassword) throws SQLException {
        if (identifier == null || identifier.isBlank() || rawPassword == null || rawPassword.isEmpty()) {
            throw new IllegalArgumentException("Vui lòng nhập đầy đủ số điện thoại/email và mật khẩu.");
        }
        Users user = accountDAO.findByIdentifier(identifier);
        if (user == null || !verifyPassword(rawPassword, user.getPasswordHash())) {
            throw new IllegalArgumentException("Số điện thoại/Email hoặc mật khẩu không chính xác.");
        }
        if (!user.isActive()) {
            throw new IllegalArgumentException("Tài khoản của bạn hiện đang bị khóa. Vui lòng liên hệ quản trị viên.");
        }
        if (emailVerificationDAO.hasPendingVerification(user.getUserId())) {
            throw new IllegalArgumentException(
                    "Vui lòng nhập mã OTP đã gửi qua email để xác thực tài khoản.");
        }
        return user;
    }

    public Users getUserById(int userId) throws SQLException {
        return accountDAO.findById(userId);
    }

    public Users updateProfile(int userId, String fullName, String phone, String email) throws SQLException {
        String cleanName = fullName != null ? fullName.trim() : "";
        String cleanPhone = ValidationUtil.normalizePhone(phone);
        String cleanEmail = ValidationUtil.normalizeEmail(email);

        if (cleanName.isEmpty() || cleanName.length() > 100) {
            throw new IllegalArgumentException("Vui lòng nhập họ và tên.");
        }
        if (!ValidationUtil.isValidPhone(cleanPhone)) {
            throw new IllegalArgumentException("Số điện thoại không hợp lệ (ví dụ: 0912345678).");
        }
        if (cleanEmail.isEmpty() || !ValidationUtil.isValidEmail(cleanEmail)) {
            throw new IllegalArgumentException("Địa chỉ Email không đúng định dạng.");
        }

        Users current = accountDAO.findById(userId);
        if (current == null) {
            throw new IllegalArgumentException("Không tìm thấy thông tin tài khoản.");
        }

        String existingPhone = ValidationUtil.normalizePhone(current.getPhone());
        if (!cleanPhone.equals(existingPhone)) {
            Users byPhone = accountDAO.findByPhone(cleanPhone);
            if (byPhone != null && byPhone.getUserId() != userId) {
                throw new IllegalArgumentException("Số điện thoại này đã được sử dụng bởi tài khoản khác.");
            }
        }

        String existingEmail = ValidationUtil.normalizeEmail(current.getEmail());
        if (!cleanEmail.equals(existingEmail)) {
            Users byEmail = accountDAO.findByEmail(cleanEmail);
            if (byEmail != null && byEmail.getUserId() != userId) {
                throw new IllegalArgumentException("Địa chỉ Email này đã được sử dụng bởi tài khoản khác.");
            }
        }

        current.setFullName(cleanName);
        current.setPhone(cleanPhone);
        current.setEmail(cleanEmail);
        if (!accountDAO.updateProfile(current)) {
            throw new SQLException("Không thể cập nhật hồ sơ tài khoản.");
        }
        return current;
    }

    public void changePassword(int userId, String currentPassword, String newPassword) throws SQLException {
        Users current = accountDAO.findById(userId);
        if (current == null) {
            throw new IllegalArgumentException("Không tìm thấy thông tin tài khoản.");
        }
        current = accountDAO.findByIdentifier(current.getEmail());
        if (current == null || current.getUserId() != userId) {
            throw new IllegalArgumentException("Không tìm thấy thông tin tài khoản.");
        }
        if (currentPassword == null || !verifyPassword(currentPassword, current.getPasswordHash())) {
            throw new IllegalArgumentException("Mật khẩu hiện tại không chính xác.");
        }
        if (newPassword == null || newPassword.length() < 8) {
            throw new IllegalArgumentException("Mật khẩu mới phải có tối thiểu 8 ký tự.");
        }
        if (!accountDAO.updatePassword(userId, hashPassword(newPassword))) {
            throw new SQLException("Không thể cập nhật mật khẩu tài khoản.");
        }
    }

    /**
     * Looks up the account and, if found and active, emails a reset OTP. Always returns
     * normally (never reveals whether the identifier matched an account) so the caller can
     * show the same message regardless; a mail-send failure is swallowed for the same reason.
     */
    public void requestPasswordReset(String identifier) throws SQLException {
        if (identifier == null || identifier.isBlank()) {
            return;
        }
        Users user = accountDAO.findByIdentifier(identifier.trim());
        if (user == null || !user.isActive() || user.getEmail() == null || user.getEmail().isBlank()) {
            return;
        }
        String otp = generateOtp();
        try {
            passwordResetDAO.createToken(user.getUserId(), otpHash("reset", user.getUserId(), otp),
                    LocalDateTime.now().plusMinutes(RESET_TOKEN_VALID_MINUTES));
        } catch (SQLException e) {
            if (e.getErrorCode() == 51072) return;
            throw e;
        }
        try {
            mailSender.send(user.getEmail(), "PetCare - Mã đặt lại mật khẩu",
                    EmailTemplateUtil.buildPasswordResetOtpHtml(user.getFullName(), otp, RESET_TOKEN_VALID_MINUTES));
        } catch (Exception mailError) {
            LOGGER.log(Level.WARNING, "Không gửi được OTP đặt lại mật khẩu.", mailError);
        }
    }

    public void resetPasswordWithOtp(String identifier, String otp, String newPassword) throws SQLException {
        if (identifier == null || identifier.isBlank() || !isValidOtp(otp)) {
            throw new IllegalArgumentException("Mã OTP không hợp lệ hoặc đã hết hạn.");
        }
        if (newPassword == null || newPassword.length() < 8) {
            throw new IllegalArgumentException("Mật khẩu mới phải có tối thiểu 8 ký tự.");
        }
        Users user = accountDAO.findByIdentifier(identifier.trim());
        if (user == null || !user.isActive() || !passwordResetDAO.consumeOtp(user.getUserId(),
                otpHash("reset", user.getUserId(), otp))) {
            throw new IllegalArgumentException("Mã OTP không hợp lệ hoặc đã hết hạn.");
        }
        if (!accountDAO.updatePassword(user.getUserId(), hashPassword(newPassword))) {
            throw new SQLException("Không thể cập nhật mật khẩu tài khoản.");
        }
    }

    /**
     * Step 1 of the dedicated 3-step password reset flow: validates email, optionally enforces
     * match against the logged-in user, stores an OTP hash, and sends the email via SMTP.
     */
    public void requestPasswordResetByEmail(String email, Integer loggedInUserId) throws SQLException {
        String cleanEmail = ValidationUtil.normalizeEmail(email);
        if (cleanEmail.isEmpty() || !ValidationUtil.isValidEmail(cleanEmail)) {
            throw new IllegalArgumentException("Vui lòng nhập địa chỉ email hợp lệ.");
        }

        if (loggedInUserId != null) {
            Users current = accountDAO.findById(loggedInUserId);
            if (current == null || !current.isActive()) {
                throw new IllegalArgumentException("Tài khoản không còn hoạt động.");
            }
            String registeredEmail = ValidationUtil.normalizeEmail(current.getEmail());
            if (!cleanEmail.equalsIgnoreCase(registeredEmail)) {
                throw new IllegalArgumentException(
                        "Email nhập vào không khớp với email đăng ký của tài khoản đang đăng nhập.");
            }
        }

        Users user = accountDAO.findByEmail(cleanEmail);
        if (user == null || !user.isActive() || user.getEmail() == null || user.getEmail().isBlank()) {
            return;
        }

        String otp = generateOtp();
        try {
            passwordResetDAO.createToken(user.getUserId(), otpHash("reset", user.getUserId(), otp),
                    LocalDateTime.now().plusMinutes(RESET_TOKEN_VALID_MINUTES));
        } catch (SQLException e) {
            if (e.getErrorCode() == 51072) {
                throw new IllegalArgumentException("Bạn vừa yêu cầu mã OTP. Vui lòng đợi 60 giây trước khi gửi lại.");
            }
            throw e;
        }

        try {
            mailSender.send(user.getEmail(), "PetCare - Mã OTP đặt lại mật khẩu",
                    EmailTemplateUtil.buildPasswordResetOtpHtml(user.getFullName(), otp, RESET_TOKEN_VALID_MINUTES));
        } catch (Exception mailError) {
            LOGGER.log(Level.WARNING, "Không gửi được OTP đặt lại mật khẩu qua SMTP.", mailError);
            String msg = mailError.getMessage();
            if (msg != null && msg.contains("Chưa cấu hình Gmail SMTP")) {
                throw new IllegalStateException(
                        "Hệ thống chưa cấu hình Gmail SMTP trong application-local.properties nên chưa thể gửi mã OTP tới email. "
                                + "Vui lòng cấu hình mail.smtp.username và mail.smtp.password.");
            }
            throw new IllegalStateException(
                    "Không thể gửi email chứa mã OTP lúc này. Vui lòng kiểm tra cấu hình SMTP hoặc thử lại sau.");
        }
    }

    /**
     * Step 2 of the dedicated 3-step password reset flow: verifies and consumes the 6-digit OTP
     * before revealing the new password form.
     */
    public Users verifyPasswordResetOtp(String email, String otp) throws SQLException {
        String cleanOtp = otp == null ? "" : otp.trim();
        if (email == null || email.isBlank() || !isValidOtp(cleanOtp)) {
            throw new IllegalArgumentException(
                    "Mã OTP không chính xác, đã hết hạn (15 phút) hoặc đã nhập sai quá 5 lần. Vui lòng kiểm tra lại hoặc yêu cầu mã mới.");
        }
        Users user = accountDAO.findByIdentifier(email.trim());
        if (user == null || !user.isActive() || !passwordResetDAO.consumeOtp(
                user.getUserId(), otpHash("reset", user.getUserId(), cleanOtp))) {
            throw new IllegalArgumentException(
                    "Mã OTP không chính xác, đã hết hạn (15 phút) hoặc đã nhập sai quá 5 lần. Vui lòng kiểm tra lại hoặc yêu cầu mã mới.");
        }
        return user;
    }

    /**
     * Step 3 of the dedicated 3-step password reset flow: updates the password for the user
     * whose OTP was already verified in the current session.
     */
    public void completeVerifiedPasswordReset(int userId, String newPassword) throws SQLException {
        if (newPassword == null || newPassword.length() < 8) {
            throw new IllegalArgumentException("Mật khẩu mới phải có tối thiểu 8 ký tự.");
        }
        Users user = accountDAO.findById(userId);
        if (user == null || !user.isActive()) {
            throw new IllegalArgumentException("Tài khoản không tồn tại hoặc đã bị khóa.");
        }
        if (!accountDAO.updatePassword(userId, hashPassword(newPassword))) {
            throw new SQLException("Không thể cập nhật mật khẩu tài khoản.");
        }
    }

    private static String generateOtp() {
        return String.format(java.util.Locale.ROOT, "%06d", OTP_RANDOM.nextInt(1_000_000));
    }

    private static boolean isValidOtp(String otp) {
        return otp != null && otp.matches("[0-9]{6}");
    }

    private static String otpHash(String purpose, int userId, String otp) {
        return sha256Hex(purpose + ":" + userId + ":" + otp);
    }

    private static String sha256Hex(String value) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8));
            StringBuilder hex = new StringBuilder(digest.length * 2);
            for (byte b : digest) {
                hex.append(String.format("%02x", b));
            }
            return hex.toString();
        } catch (java.security.NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }
}
