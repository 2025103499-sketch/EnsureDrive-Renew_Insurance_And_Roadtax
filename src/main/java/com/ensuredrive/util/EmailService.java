package com.ensuredrive.util;

import java.io.UnsupportedEncodingException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Properties;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import jakarta.mail.Authenticator;
import jakarta.mail.Message;
import jakarta.mail.MessagingException;
import jakarta.mail.PasswordAuthentication;
import jakarta.mail.Session;
import jakarta.mail.Transport;
import jakarta.mail.internet.InternetAddress;
import jakarta.mail.internet.MimeMessage;
import jakarta.servlet.http.HttpServletRequest;

public class EmailService {

    // ── Verified EnsureDrive JSP Paths ──
    public static final String PATH_LOGIN             = "/login.jsp?tab=customer";
    public static final String PATH_CUSTOMER_DASH     = "/customer/dashboard.jsp";
    public static final String PATH_CUSTOMER_TRACKER  = "/customer/tracker.jsp";
    public static final String PATH_CUSTOMER_RENEWAL  = "/customer/renewal.jsp";
    public static final String PATH_CUSTOMER_PAYMENT  = "/customer/payment.jsp";
    public static final String PATH_CUSTOMER_NOTIFS   = "/customer/notifications.jsp";
    public static final String PATH_ADMIN_DASH        = "/admin/dashboard.jsp";
    public static final String PATH_ADMIN_APPS        = "/admin/applications.jsp";
    public static final String PATH_ADMIN_APP_DETAIL  = "/admin/application-detail.jsp";
    public static final String PATH_ADMIN_NOTIFS      = "/admin/notification.jsp";

    private static final String DEFAULT_SMTP_HOST   = "smtp.gmail.com";
    private static final String DEFAULT_SMTP_PORT   = "587";
    private static final String SENDER_DISPLAY_NAME = "EnsureDrive Notifications";

    // Background daemon worker pool so HTTP requests do not block on SMTP latency
    private static final ExecutorService MAIL_EXECUTOR = Executors.newFixedThreadPool(2, r -> {
        Thread t = new Thread(r, "ensuredrive-email-worker");
        t.setDaemon(true);
        return t;
    });

    private EmailService() {}

    // Reads the first non-empty key from environment variables or system properties
    private static String readConfig(String key, String fallback) {
        String env = System.getenv(key);
        if (env != null && !env.trim().isEmpty()) {
            return env.trim();
        }
        String prop = System.getProperty(key);
        if (prop != null && !prop.trim().isEmpty()) {
            return prop.trim();
        }
        return fallback;
    }

    // Supports both MAIL_* and SMTP_* naming conventions in Heroku Config Vars
    private static String readConfigAlias(String primaryKey, String aliasKey, String fallback) {
        String val = readConfig(primaryKey, "");
        if (!val.isEmpty()) {
            return val;
        }
        return readConfig(aliasKey, fallback);
    }

    public static boolean isConfigured() {
        String user = readConfigAlias("MAIL_USERNAME", "SMTP_USER", "");
        String pass = readConfigAlias("MAIL_PASSWORD", "SMTP_PASS", "");
        return !user.isEmpty() && !pass.isEmpty();
    }

    // Collects admin recipients from ADMIN_ALERT_EMAIL env var AND EMPLOYEE table (deduplicated)
    public static List<String> getAdminAlertEmails() {
        Set<String> uniqueEmails = new LinkedHashSet<>();

        String raw = readConfig("ADMIN_ALERT_EMAIL", "");
        if (!raw.isEmpty()) {
            for (String part : raw.split(",")) {
                String trimmed = part.trim().toLowerCase();
                if (!trimmed.isEmpty()) {
                    uniqueEmails.add(trimmed);
                }
            }
        }

        try (Connection conn = DBConnection.getConnection()) {
            Set<String> cols = new HashSet<>();
            try (PreparedStatement psMeta = conn.prepareStatement(
                    "SELECT column_name FROM information_schema.columns " +
                    "WHERE table_schema = 'public' AND LOWER(table_name) = 'employee'");
                 ResultSet rsMeta = psMeta.executeQuery()) {
                while (rsMeta.next()) {
                    cols.add(rsMeta.getString(1).toUpperCase());
                }
            }

            String emailCol = cols.contains("EMAIL") ? "EMAIL" :
                              (cols.contains("EMP_EMAIL") ? "EMP_EMAIL" :
                              (cols.contains("EMPLOYEE_EMAIL") ? "EMPLOYEE_EMAIL" : null));

            if (emailCol != null) {
                String sql = "SELECT " + emailCol + " FROM EMPLOYEE " +
                             "WHERE " + emailCol + " IS NOT NULL AND TRIM(" + emailCol + ") <> ''";
                try (PreparedStatement ps = conn.prepareStatement(sql);
                     ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        String em = rs.getString(1);
                        if (em != null && !em.trim().isEmpty()) {
                            uniqueEmails.add(em.trim().toLowerCase());
                        }
                    }
                }
            }
        } catch (Exception e) {
            System.err.println("[EmailService] Unable to load admin emails from EMPLOYEE table: " + e.getMessage());
        }

        return new ArrayList<>(uniqueEmails);
    }

    public static String getBaseUrl(HttpServletRequest request) {
        String configured = readConfig("APP_BASE_URL", "");
        if (!configured.isEmpty()) {
            return stripTrailingSlash(configured);
        }
        if (request == null) {
            return "http://localhost:8080";
        }
        String forwardedProto = request.getHeader("X-Forwarded-Proto");
        String scheme = (forwardedProto != null && !forwardedProto.trim().isEmpty())
                ? forwardedProto.split(",")[0].trim()
                : request.getScheme();
        String host = request.getServerName();
        int port = request.getServerPort();
        String ctx = request.getContextPath();

        boolean standardPort = ("http".equalsIgnoreCase(scheme) && port == 80)
                || ("https".equalsIgnoreCase(scheme) && port == 443)
                || (forwardedProto != null && !forwardedProto.trim().isEmpty());

        StringBuilder sb = new StringBuilder();
        sb.append(scheme).append("://").append(host);
        if (!standardPort) {
            sb.append(":").append(port);
        }
        if (ctx != null && !ctx.isEmpty()) {
            sb.append(ctx);
        }
        return stripTrailingSlash(sb.toString());
    }

    public static String getConfiguredBaseUrl() {
        return stripTrailingSlash(readConfig("APP_BASE_URL", "http://localhost:8080"));
    }

    private static String resolveBaseUrl(String baseUrl) {
        if (baseUrl != null && !baseUrl.trim().isEmpty()) {
            return stripTrailingSlash(baseUrl);
        }
        return getConfiguredBaseUrl();
    }

    private static String stripTrailingSlash(String url) {
        String clean = (url == null) ? "" : url.trim();
        while (clean.endsWith("/")) {
            clean = clean.substring(0, clean.length() - 1);
        }
        return clean;
    }

    // ────────────────────────────────────────────────────────────────────────
    // 1. REGISTRATION COMPLETED (Customer + Admin Alert)
    // ────────────────────────────────────────────────────────────────────────
    public static void sendRegistrationWelcome(String toEmail, String customerName, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String subject = "Welcome to EnsureDrive - Account Created Successfully";
        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>Your EnsureDrive account has been registered successfully. You can now sign in to add your vehicles, submit insurance &amp; road tax renewal applications, and track your status in real time.</p>" +
                buildInfoBox("Registered Email", escHtml(safeText(toEmail)), "Account Status", "Active");

        String html = buildEmailTemplate(
                "Account Activated",
                "Welcome aboard! Your account is ready to use.",
                bodyHtml,
                "Sign In to EnsureDrive",
                safeBase + PATH_LOGIN
        );
        sendAsync(toEmail, subject, html);
    }

    public static void sendAdminNewCustomerAlert(String customerName, String customerEmail,
                                                 String phone, String baseUrl) {
        List<String> adminEmails = getAdminAlertEmails();
        if (adminEmails.isEmpty()) return;

        String safeBase = resolveBaseUrl(baseUrl);
        String subject = "[EnsureDrive Admin] New Customer Registered - " + safeName(customerName);
        String bodyHtml =
                "<p>A new customer account has been registered on EnsureDrive.</p>" +
                buildInfoBox("Customer Name", escHtml(safeName(customerName)),
                             "Email / Phone", escHtml(safeText(customerEmail)) + " &middot; " + escHtml(safeText(phone)));

        String html = buildEmailTemplate(
                "New Customer Registration",
                "A new customer joined EnsureDrive.",
                bodyHtml,
                "Open Admin Dashboard",
                safeBase + PATH_ADMIN_DASH
        );
        for (String adminEmail : adminEmails) {
            sendAsync(adminEmail, subject, html);
        }
    }

    // ────────────────────────────────────────────────────────────────────────
    // 2. RENEWAL APPLICATION SUBMITTED (Customer + Admin)
    // ────────────────────────────────────────────────────────────────────────
    public static void sendApplicationSubmittedCustomer(String toEmail, String customerName,
                                                        int renewalId, String plateNumber, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "Application Received (" + refId + ") - " + safeText(plateNumber);
        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>We have received your insurance and road tax renewal application along with your supporting documents. Our administrator will review your submission and prepare your quotation.</p>" +
                buildInfoBox("Application ID", escHtml(refId),
                             "Vehicle Plate", escHtml(safeText(plateNumber)));

        String html = buildEmailTemplate(
                "Application Submitted",
                "Your renewal request is now Pending Review.",
                bodyHtml,
                "Track Application Status",
                safeBase + PATH_CUSTOMER_TRACKER
        );
        sendAsync(toEmail, subject, html);
    }

    public static void sendApplicationSubmittedAdmin(String customerName, String customerEmail,
                                                     int renewalId, String plateNumber, String baseUrl) {
        List<String> adminEmails = getAdminAlertEmails();
        if (adminEmails.isEmpty()) return;

        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "[EnsureDrive Admin] New Renewal Application - " + refId + " (" + safeText(plateNumber) + ")";
        String bodyHtml =
                "<p>A customer has submitted a new renewal application requiring administrator review and quotation.</p>" +
                buildInfoBox("Application / Plate", escHtml(refId) + " &middot; " + escHtml(safeText(plateNumber)),
                             "Customer", escHtml(safeName(customerName)) + " (" + escHtml(safeText(customerEmail)) + ")");

        String html = buildEmailTemplate(
                "New Application Needs Review",
                "Action required by EnsureDrive Administrator.",
                bodyHtml,
                "Manage Application",
                safeBase + PATH_ADMIN_APP_DETAIL + "?id=" + renewalId
        );
        for (String adminEmail : adminEmails) {
            sendAsync(adminEmail, subject, html);
        }
    }

    // ────────────────────────────────────────────────────────────────────────
    // 3. RENEWAL APPROVED -> PAYMENT REQUIRED (Customer)
    // ────────────────────────────────────────────────────────────────────────
    public static void sendRenewalApprovedPaymentRequired(String toEmail, String customerName,
                                                          int renewalId, String plateNumber,
                                                          String totalAmountDisplay, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "Renewal Approved - Payment Required (" + refId + ")";
        String amountText = (totalAmountDisplay != null && !totalAmountDisplay.trim().isEmpty())
                ? totalAmountDisplay.trim() : "See payment page for total";

        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>Great news! Your renewal application for vehicle <strong>" + escHtml(safeText(plateNumber)) + "</strong> has been approved. Please complete your online payment to proceed with policy issuance and road tax renewal.</p>" +
                buildInfoBox("Application ID", escHtml(refId),
                             "Amount Payable", escHtml(amountText));

        // Link to tracker without ?renewalId= so customers with multiple applications always pay the right card
        String html = buildEmailTemplate(
                "Renewal Approved",
                "Please proceed to complete your payment.",
                bodyHtml,
                "View Quotation & Pay Now",
                safeBase + PATH_CUSTOMER_TRACKER
        );
        sendAsync(toEmail, subject, html);
    }

    // ────────────────────────────────────────────────────────────────────────
    // 4. PAYMENT COMPLETED (Customer + Admin)
    // ────────────────────────────────────────────────────────────────────────
    public static void sendPaymentCompletedCustomer(String toEmail, String customerName,
                                                    int renewalId, String plateNumber,
                                                    String amountDisplay, String paymentRef,
                                                    String paymentMethod, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "Payment Confirmed (" + refId + ") - EnsureDrive Receipt";
        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>Thank you! Your payment for vehicle <strong>" + escHtml(safeText(plateNumber)) + "</strong> has been completed successfully. Our team is now issuing your cover note and road tax documents.</p>" +
                buildInfoBox("Receipt Ref / Method",
                             escHtml(safeText(paymentRef)) + "<br><span style='font-weight:400;font-size:12px;color:#6B7280;'>" + escHtml(safeText(paymentMethod)) + "</span>",
                             "Amount Paid", escHtml(safeText(amountDisplay)));

        String html = buildEmailTemplate(
                "Payment Completed",
                "Your renewal payment has been confirmed.",
                bodyHtml,
                "View Status & Tracker",
                safeBase + PATH_CUSTOMER_TRACKER
        );
        sendAsync(toEmail, subject, html);
    }

    public static void sendPaymentCompletedAdmin(String customerName, int renewalId, String plateNumber,
                                                 String amountDisplay, String paymentRef,
                                                 String paymentMethod, String baseUrl) {
        List<String> adminEmails = getAdminAlertEmails();
        if (adminEmails.isEmpty()) return;

        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "[EnsureDrive Admin] Payment Received - " + refId + " (" + safeText(amountDisplay) + ")";
        String bodyHtml =
                "<p>A customer has completed payment for an approved renewal application. Please verify the payment and upload the official renewal documents.</p>" +
                buildInfoBox("Customer / Plate", escHtml(safeName(customerName)) + " &middot; " + escHtml(safeText(plateNumber)),
                             "Amount / Method",
                             escHtml(safeText(amountDisplay)) + "<br><span style='font-weight:400;font-size:12px;color:#6B7280;'>" + escHtml(safeText(paymentRef)) + " &middot; " + escHtml(safeText(paymentMethod)) + "</span>");

        String html = buildEmailTemplate(
                "Payment Received",
                "Verify payment and complete the renewal.",
                bodyHtml,
                "Verify & Manage Application",
                safeBase + PATH_ADMIN_APP_DETAIL + "?id=" + renewalId
        );
        for (String adminEmail : adminEmails) {
            sendAsync(adminEmail, subject, html);
        }
    }

    // ────────────────────────────────────────────────────────────────────────
    // 5. RENEWAL COMPLETED (Customer)
    // ────────────────────────────────────────────────────────────────────────
    public static void sendRenewalCompletedCustomer(String toEmail, String customerName,
                                                      int renewalId, String plateNumber, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "Renewal Completed (" + refId + ") - Documents Ready";
        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>Your insurance and road tax renewal for vehicle <strong>" + escHtml(safeText(plateNumber)) + "</strong> is now complete. Visit your tracker to view pickup instructions or download your official documents.</p>" +
                buildInfoBox("Application ID", escHtml(refId),
                             "Status", "Renewal Completed");

        String html = buildEmailTemplate(
                "Renewal Completed",
                "Your official documents are ready to view.",
                bodyHtml,
                "View Tracker & Documents",
                safeBase + PATH_CUSTOMER_TRACKER
        );
        sendAsync(toEmail, subject, html);
    }

    // ────────────────────────────────────────────────────────────────────────
    // 6. RENEWAL REJECTED (Customer)
    // ────────────────────────────────────────────────────────────────────────
    public static void sendRenewalRejected(String toEmail, String customerName,
                                           int renewalId, String plateNumber, String reason, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String refId = formatRenewalId(renewalId);
        String subject = "Update on Your Renewal Application (" + refId + ")";
        String reasonText = (reason != null && !reason.trim().isEmpty())
                ? reason.trim() : "Please check your application tracker or contact EnsureDrive support for details.";

        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>Unfortunately, your renewal application for <strong>" + escHtml(safeText(plateNumber)) + "</strong> could not be approved at this time.</p>" +
                buildInfoBox("Application ID", escHtml(refId),
                             "Remarks", escHtml(reasonText));

        String html = buildEmailTemplate(
                "Application Update",
                "Action or clarification required for your renewal.",
                bodyHtml,
                "View Application Tracker",
                safeBase + PATH_CUSTOMER_TRACKER
        );
        sendAsync(toEmail, subject, html);
    }

    // ────────────────────────────────────────────────────────────────────────
    // 7. RENEWAL EXPIRY REMINDER (Sync method for RenewalReminderScheduler)
    // ────────────────────────────────────────────────────────────────────────
    public static boolean sendRenewalReminderSync(String toEmail, String customerName,
                                                  String plateNumber, String brandModel,
                                                  String expiryDate, long daysLeft, String baseUrl) {
        String safeBase = resolveBaseUrl(baseUrl);
        String timeLabel = (daysLeft <= 0) ? "today" : (daysLeft == 1 ? "in 1 day" : "in " + daysLeft + " days");
        String subject = "Renewal Reminder: " + safeText(plateNumber) + " expires " + timeLabel;
        String vehicleDesc = safeText(plateNumber) +
                ((brandModel != null && !brandModel.trim().isEmpty()) ? " (" + brandModel.trim() + ")" : "");

        String bodyHtml =
                "<p>Hi <strong>" + escHtml(safeName(customerName)) + "</strong>,</p>" +
                "<p>This is a friendly reminder that the insurance policy for your vehicle <strong>" + escHtml(vehicleDesc) + "</strong> is expiring <strong>" + escHtml(timeLabel) + "</strong>.</p>" +
                "<p>Submit your renewal request early to avoid lapses in coverage or road tax penalties.</p>" +
                buildInfoBox("Vehicle", escHtml(vehicleDesc),
                             "Expiry Date", escHtml(safeText(expiryDate)));

        String html = buildEmailTemplate(
                "Insurance Expiry Reminder",
                "Your vehicle policy is expiring " + timeLabel + ".",
                bodyHtml,
                "Renew Now",
                safeBase + PATH_CUSTOMER_RENEWAL
        );
        return sendHtmlEmailInternal(toEmail, subject, html);
    }

    // ────────────────────────────────────────────────────────────────────────
    // Core SMTP Sending & HTML Builder
    // ────────────────────────────────────────────────────────────────────────
    private static void sendAsync(String toEmail, String subject, String htmlBody) {
        if (toEmail == null || toEmail.trim().isEmpty()) {
            return;
        }
        final String recipient = toEmail.trim();
        MAIL_EXECUTOR.submit(() -> sendHtmlEmailInternal(recipient, subject, htmlBody));
    }

    private static boolean sendHtmlEmailInternal(String toEmail, String subject, String htmlBody) {
        if (toEmail == null || toEmail.trim().isEmpty()) {
            System.err.println("[EmailService] Skipped sending email: Recipient address is empty.");
            return false;
        }

        String host = readConfigAlias("MAIL_HOST", "SMTP_HOST", DEFAULT_SMTP_HOST);
        String port = readConfigAlias("MAIL_PORT", "SMTP_PORT", DEFAULT_SMTP_PORT);
        String username = readConfigAlias("MAIL_USERNAME", "SMTP_USER", "");
        String password = readConfigAlias("MAIL_PASSWORD", "SMTP_PASS", "").replaceAll("\\s+", "");
        String fromEmail = readConfig("MAIL_FROM", username);

        if (username.isEmpty() || password.isEmpty()) {
            System.err.println("[EmailService] SMTP is not configured. Set MAIL_USERNAME/MAIL_PASSWORD or SMTP_USER/SMTP_PASS environment variables.");
            return false;
        }

        Properties props = new Properties();
        props.put("mail.smtp.auth", "true");
        props.put("mail.smtp.host", host);
        props.put("mail.smtp.port", port);
        props.put("mail.smtp.connectiontimeout", "10000");
        props.put("mail.smtp.timeout", "10000");
        props.put("mail.smtp.writetimeout", "10000");

        if ("465".equals(port)) {
            props.put("mail.smtp.ssl.enable", "true");
        } else {
            props.put("mail.smtp.starttls.enable", "true");
        }

        Session mailSession = Session.getInstance(props, new Authenticator() {
            @Override
            protected PasswordAuthentication getPasswordAuthentication() {
                return new PasswordAuthentication(username, password);
            }
        });

        try {
            MimeMessage message = new MimeMessage(mailSession);
            message.setFrom(new InternetAddress(fromEmail, SENDER_DISPLAY_NAME, "UTF-8"));
            message.setRecipients(Message.RecipientType.TO, InternetAddress.parse(toEmail.trim()));
            message.setSubject(subject, "UTF-8");
            message.setContent(htmlBody, "text/html; charset=UTF-8");
            Transport.send(message);
            System.out.println("[EmailService] Email sent successfully to " + toEmail + " | Subject: " + subject);
            return true;
        } catch (MessagingException | UnsupportedEncodingException e) {
            System.err.println("[EmailService] Failed to send email to " + toEmail + ": " + e.getMessage());
            e.printStackTrace();
            return false;
        }
    }

    private static String buildEmailTemplate(String title, String subtitle, String bodyHtml,
                                             String ctaLabel, String ctaUrl) {
        return "<!DOCTYPE html><html><head><meta charset='UTF-8'></head>" +
               "<body style='margin:0;padding:0;background:#F5F6F8;font-family:Arial,Helvetica,sans-serif;color:#333333;'>" +
               "<table role='presentation' width='100%' cellspacing='0' cellpadding='0' style='background:#F5F6F8;padding:28px 14px;'>" +
               "<tr><td align='center'>" +
               "<table role='presentation' width='100%' style='max-width:560px;background:#FFFFFF;border-radius:16px;overflow:hidden;border:1px solid #E5E7EB;'>" +
               "<tr><td style='background:#202124;padding:22px 28px;'>" +
               "<div style='font-size:18px;font-weight:800;color:#F5F6F8;'>Ensure<span style='color:#2878C7;'>Drive</span></div>" +
               "<div style='font-size:10px;letter-spacing:1.2px;text-transform:uppercase;color:#F5D001;margin-top:4px;'>Renew with Confidence</div>" +
               "</td></tr>" +
               "<tr><td style='padding:28px;'>" +
               "<h2 style='margin:0 0 6px 0;font-size:20px;color:#202124;'>" + escHtml(title) + "</h2>" +
               "<p style='margin:0 0 18px 0;font-size:13px;color:#6B7280;'>" + escHtml(subtitle) + "</p>" +
               "<div style='font-size:14px;line-height:1.6;color:#333333;'>" + bodyHtml + "</div>" +
               "<div style='margin-top:24px;text-align:center;'>" +
               "<a href='" + escHtml(ctaUrl) + "' style='display:inline-block;padding:12px 26px;background:#F5D001;color:#202124;font-weight:700;font-size:14px;text-decoration:none;border-radius:10px;'>" +
               escHtml(ctaLabel) + " &rarr;</a></div>" +
               "<p style='margin:20px 0 0 0;font-size:11px;color:#9CA3AF;word-break:break-all;'>If the button does not work, copy this link into your browser:<br>" +
               escHtml(ctaUrl) + "</p>" +
               "</td></tr>" +
               "<tr><td style='background:#FAFAFB;padding:16px 28px;border-top:1px solid #E5E7EB;font-size:11px;color:#6B7280;text-align:center;'>" +
               "This is an automated notification from EnsureDrive. Please do not reply directly to this email." +
               "</td></tr></table></td></tr></table></body></html>";
    }

    private static String buildInfoBox(String label1, String val1Html, String label2, String val2Html) {
        return "<table role='presentation' width='100%' cellspacing='0' cellpadding='0' " +
               "style='margin-top:18px;background:#F5F6F8;border:1px solid #E5E7EB;border-radius:10px;'>" +
               "<tr>" +
               "<td style='padding:12px 16px;width:50%;border-right:1px solid #E5E7EB;vertical-align:top;'>" +
               "<div style='font-size:10px;text-transform:uppercase;color:#6B7280;font-weight:700;'>" + escHtml(label1) + "</div>" +
               "<div style='font-size:13px;font-weight:700;color:#202124;margin-top:3px;'>" + val1Html + "</div></td>" +
               "<td style='padding:12px 16px;width:50%;vertical-align:top;'>" +
               "<div style='font-size:10px;text-transform:uppercase;color:#6B7280;font-weight:700;'>" + escHtml(label2) + "</div>" +
               "<div style='font-size:13px;font-weight:700;color:#202124;margin-top:3px;'>" + val2Html + "</div></td>" +
               "</tr></table>";
    }

    private static String formatRenewalId(int renewalId) {
        return String.format("REN-%03d", renewalId);
    }

    private static String safeName(String name) {
        return (name != null && !name.trim().isEmpty()) ? name.trim() : "Customer";
    }

    private static String safeText(String val) {
        return (val != null && !val.trim().isEmpty()) ? val.trim() : "N/A";
    }

    private static String escHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }
    
    // ────────────────────────────────────────────────────────────────────────
    // 8. PASSWORD RESET LINK (Customer)
    // ────────────────────────────────────────────────────────────────────────
    public static boolean sendPasswordResetEmail(String toEmail, String resetUrl) {
        String subject = "Reset Your EnsureDrive Password";
        String bodyHtml =
                "<p>Hi,</p>" +
                "<p>We received a request to reset the password for your EnsureDrive account (<strong>" + escHtml(safeText(toEmail)) + "</strong>).</p>" +
                "<p>Click the button below to create a new password. This link will expire in <strong>30 minutes</strong>.</p>" +
                buildInfoBox("Account Email", escHtml(safeText(toEmail)),
                             "Link Expiry", "30 Minutes");

        String html = buildEmailTemplate(
                "Reset Your Password",
                "Use the link below to set a new password.",
                bodyHtml,
                "Reset Password",
                resetUrl
        );
        return sendHtmlEmailInternal(toEmail, subject, html);
    }
}