package com.ensuredrive.controller;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import com.ensuredrive.dao.CustomerDAO;
import com.ensuredrive.util.EmailService;

@WebServlet("/ForgotPasswordServlet")
public class ForgotPasswordServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final long TOKEN_EXPIRY_MS = 30L * 60L * 1000L; // 30 minit

    // Kunci rahsia untuk tandatangan token (diambil dari ENV jika ada)
    private static String getSigningSecret() {
        String env = System.getenv("APP_SECRET");
        if (env != null && !env.trim().isEmpty()) {
            return env.trim();
        }
        String mailPass = System.getenv("MAIL_PASSWORD");
        if (mailPass != null && !mailPass.trim().isEmpty()) {
            return "ED-RESET-" + mailPass.trim();
        }
        return "EnsureDrive-Default-Reset-Secret-2027";
    }

    private static String hmacSha256(String data) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            SecretKeySpec keySpec = new SecretKeySpec(getSigningSecret().getBytes(StandardCharsets.UTF_8), "HmacSHA256");
            mac.init(keySpec);
            byte[] raw = mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
            return Base64.getUrlEncoder().withoutPadding().encodeToString(raw);
        } catch (Exception e) {
            throw new RuntimeException("Failed to sign reset token", e);
        }
    }

    private static String generateToken(String email) {
        long expiry = System.currentTimeMillis() + TOKEN_EXPIRY_MS;
        String encodedEmail = Base64.getUrlEncoder().withoutPadding()
                .encodeToString(email.trim().toLowerCase().getBytes(StandardCharsets.UTF_8));
        String payload = encodedEmail + "." + expiry;
        String signature = hmacSha256(payload);
        return payload + "." + signature;
    }

    // Mengembalikan email jika token sah & belum luput; null jika tidak sah
    private static String verifyTokenAndGetEmail(String token) {
        if (token == null || token.trim().isEmpty()) return null;
        String[] parts = token.trim().split("\\.");
        if (parts.length != 3) return null;

        String payload = parts[0] + "." + parts[1];
        String providedSig = parts[2];
        String expectedSig = hmacSha256(payload);
        if (!expectedSig.equals(providedSig)) return null;

        try {
            long expiry = Long.parseLong(parts[1]);
            if (System.currentTimeMillis() > expiry) return null;
            byte[] emailBytes = Base64.getUrlDecoder().decode(parts[0]);
            return new String(emailBytes, StandardCharsets.UTF_8);
        } catch (Exception e) {
            return null;
        }
    }

    // Pengguna klik pautan reset daripada emel
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String token = request.getParameter("token");
        if (token == null || token.trim().isEmpty()) {
            request.setAttribute("step", "email");
            request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
            return;
        }

        String verifiedEmail = verifyTokenAndGetEmail(token);
        if (verifiedEmail == null) {
            request.setAttribute("step", "email");
            request.setAttribute("emailError", "This password reset link is invalid or has expired. Please request a new link.");
            request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
            return;
        }

        request.setAttribute("step", "reset");
        request.setAttribute("email", verifiedEmail);
        request.setAttribute("token", token.trim());
        request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String action = request.getParameter("action");
        String email  = request.getParameter("email");
        String token  = request.getParameter("token");

        CustomerDAO customerDAO = new CustomerDAO();

        try {
            if ("verifyEmail".equals(action)) {
                if (email == null || email.trim().isEmpty()) {
                    request.setAttribute("step", "email");
                    request.setAttribute("emailError", "Please enter your email address.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                String cleanEmail = email.trim();
                if (!customerDAO.emailExists(cleanEmail)) {
                    request.setAttribute("step", "email");
                    request.setAttribute("email", cleanEmail);
                    request.setAttribute("emailError", "Email address not found. Please check your email or register a new account.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                if (!EmailService.isConfigured()) {
                    request.setAttribute("step", "email");
                    request.setAttribute("email", cleanEmail);
                    request.setAttribute("emailError", "Email service (SMTP) is not configured on the server yet.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                String resetToken = generateToken(cleanEmail);
                String baseUrl = EmailService.getBaseUrl(request);
                String resetUrl = baseUrl + "/ForgotPasswordServlet?token=" + resetToken;

                boolean sent = EmailService.sendPasswordResetEmail(cleanEmail, resetUrl);
                if (!sent) {
                    request.setAttribute("step", "email");
                    request.setAttribute("email", cleanEmail);
                    request.setAttribute("emailError", "Failed to send reset email. Please check your email address or try again later.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                request.setAttribute("step", "sent");
                request.setAttribute("email", cleanEmail);
                request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);

            } else if ("resetPassword".equals(action)) {
                String verifiedEmail = verifyTokenAndGetEmail(token);
                if (verifiedEmail == null) {
                    request.setAttribute("step", "email");
                    request.setAttribute("emailError", "This password reset link is invalid or has expired. Please request a new link.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                String newPw     = request.getParameter("newPassword");
                String confirmPw = request.getParameter("confirmPassword");

                List<String> pwErrors = new ArrayList<>();
                if (newPw == null || newPw.length() < 8) {
                    pwErrors.add("At least 8 characters");
                }
                if (newPw == null || !newPw.matches(".*[A-Z].*")) {
                    pwErrors.add("At least one uppercase letter");
                }
                if (newPw == null || !newPw.matches(".*[0-9].*")) {
                    pwErrors.add("At least one number");
                }
                if (newPw == null || confirmPw == null || !newPw.equals(confirmPw)) {
                    pwErrors.add("Passwords do not match");
                }

                if (!pwErrors.isEmpty()) {
                    request.setAttribute("step", "reset");
                    request.setAttribute("email", verifiedEmail);
                    request.setAttribute("token", token);
                    request.setAttribute("pwErrors", pwErrors);
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                boolean updated = customerDAO.updatePassword(verifiedEmail, newPw);
                if (updated) {
                    request.setAttribute("step", "done");
                    request.setAttribute("email", verifiedEmail);
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                } else {
                    pwErrors.add("Unable to reset password. Account email not found.");
                    request.setAttribute("step", "reset");
                    request.setAttribute("email", verifiedEmail);
                    request.setAttribute("token", token);
                    request.setAttribute("pwErrors", pwErrors);
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("step", "email");
            request.setAttribute("email", email);
            request.setAttribute("emailError", "Database error: " + e.getMessage());
            request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
        }
    }
}