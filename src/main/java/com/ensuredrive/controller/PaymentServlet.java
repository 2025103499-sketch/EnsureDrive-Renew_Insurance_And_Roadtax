package com.ensuredrive.controller;

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.YearMonth;
import java.time.ZoneId;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.dao.PaymentDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.model.Renewal;
import com.ensuredrive.util.EmailService;

@WebServlet("/PaymentServlet")
public class PaymentServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final ZoneId MYT_ZONE = ZoneId.of("Asia/Kuala_Lumpur");
    private static final int MAX_METHOD_LENGTH = 50;

    private static final Map<String, String> FPX_BANKS = new LinkedHashMap<>();
    static {
        FPX_BANKS.put("maybank", "Maybank2u");
        FPX_BANKS.put("cimb", "CIMB Clicks");
        FPX_BANKS.put("pbb", "Public Bank");
        FPX_BANKS.put("rhb", "RHB Now");
        FPX_BANKS.put("hlb", "Hong Leong");
        FPX_BANKS.put("bimb", "Bank Islam");
        FPX_BANKS.put("ambank", "AmBank");
        FPX_BANKS.put("bkrm", "Bank Rakyat");
    }

    private static String getPaymentMode() {
        String env = System.getenv("PAYMENT_MODE");
        if (env != null && !env.trim().isEmpty()) {
            return env.trim().toUpperCase(Locale.US);
        }
        String prop = System.getProperty("PAYMENT_MODE");
        if (prop != null && !prop.trim().isEmpty()) {
            return prop.trim().toUpperCase(Locale.US);
        }
        return "DEMO";
    }

    private String formatMethodWithMode(String baseLabel, boolean isDemoMode) {
        String suffix = isDemoMode ? " [Demo]" : "";
        int allowedBase = MAX_METHOD_LENGTH - suffix.length();
        String cleanBase = (baseLabel != null && !baseLabel.trim().isEmpty())
                ? baseLabel.trim() : "Online Payment";
        if (cleanBase.length() > allowedBase) {
            cleanBase = cleanBase.substring(0, Math.max(0, allowedBase)).trim();
        }
        return cleanBase + suffix;
    }

    private void redirectWithError(HttpServletResponse response, HttpSession session,
                                   String ctx, Integer renewalId, String message) throws IOException {
        session.setAttribute("paymentFlashError", message);
        if (renewalId != null && renewalId > 0) {
            session.setAttribute("paymentRenewalId", renewalId);
        } else {
            session.removeAttribute("paymentRenewalId");
        }
        session.removeAttribute("paymentReceiptActive");
        session.removeAttribute("paymentReceiptRenewalId");
        response.sendRedirect(ctx + "/customer/payment.jsp");
    }

    private String generateReceiptRef(int renewalId, boolean isDemoMode) {
        String prefix = isDemoMode ? "DEMO" : "ENS";
        String token = UUID.randomUUID().toString().replace("-", "")
                .substring(0, 6).toUpperCase(Locale.US);
        return String.format(Locale.US, "%s-REN-%03d-%s", prefix, renewalId, token);
    }

    private String sanitizeErrorMessage(String raw) {
        if (raw == null || raw.trim().isEmpty()) return "Unknown database error.";
        String cleaned = raw.replaceAll("[\\r\\n\\t]+", " ").trim();
        String low = cleaned.toLowerCase(Locale.US);
        if (low.contains("password") || low.contains("jdbc:") || low.contains("postgres://")) {
            return "Database connection or credential error — please check server logs.";
        }
        return (cleaned.length() > 180) ? cleaned.substring(0, 180) + "..." : cleaned;
    }

    private boolean isValidLuhn(String digits) {
        int sum = 0;
        boolean alternate = false;
        for (int i = digits.length() - 1; i >= 0; i--) {
            int n = digits.charAt(i) - '0';
            if (alternate) {
                n *= 2;
                if (n > 9) n -= 9;
            }
            sum += n;
            alternate = !alternate;
        }
        return (sum % 10 == 0);
    }

    private String validateAndFormatCard(HttpServletRequest request, boolean isDemoMode) {
        String cardName   = request.getParameter("cardName");
        String cardNumber = request.getParameter("cardNumber");
        String cardExpiry = request.getParameter("cardExpiry");
        String cardCvv    = request.getParameter("cardCvv");

        // Mod DEMO: jika semua medan kad kosong, terus guna kad ujian 1-klik
        if (isDemoMode
                && (cardName == null || cardName.trim().isEmpty())
                && (cardNumber == null || cardNumber.trim().isEmpty())
                && (cardExpiry == null || cardExpiry.trim().isEmpty())
                && (cardCvv == null || cardCvv.trim().isEmpty())) {
            return formatMethodWithMode("Debit / Credit Card (**** 4242)", true);
        }

        if (cardName == null || cardName.trim().length() < 2) {
            return "ERR:Please enter the cardholder name.";
        }

        String rawCard = (cardNumber == null) ? "" : cardNumber.trim();
        if (!rawCard.matches("^[0-9\\s-]+$")) {
            return "ERR:Card number may only contain digits, spaces, or hyphens.";
        }
        String digits = rawCard.replaceAll("[^0-9]", "");
        if (digits.length() < 13 || digits.length() > 19) {
            return "ERR:Please enter a valid card number (13 to 19 digits).";
        }
        if (!isDemoMode && !isValidLuhn(digits)) {
            return "ERR:Please enter a valid card number.";
        }

        String exp = (cardExpiry == null) ? "" : cardExpiry.trim();
        if (!exp.matches("^(0[1-9]|1[0-2])/\\d{2}$")) {
            return "ERR:Please enter card expiry in MM/YY format.";
        }
        int expMonth = Integer.parseInt(exp.substring(0, 2));
        int expYear  = 2000 + Integer.parseInt(exp.substring(3, 5));
        YearMonth expYm = YearMonth.of(expYear, expMonth);
        if (expYm.isBefore(YearMonth.now(MYT_ZONE))) {
            return "ERR:The card expiry date has already passed.";
        }

        String cvvDigits = (cardCvv == null) ? "" : cardCvv.trim();
        if (!cvvDigits.matches("^\\d{3,4}$")) {
            return "ERR:Please enter a valid 3 or 4 digit CVV.";
        }

        // Hanya 4 digit terakhir disimpan untuk label paparan resit
        String last4 = digits.substring(digits.length() - 4);
        return formatMethodWithMode("Debit / Credit Card (**** " + last4 + ")", isDemoMode);
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String ctx = request.getContextPath();
        HttpSession session = request.getSession(false);
        if (session == null || !(session.getAttribute("customer") instanceof Customer)) {
            response.sendRedirect(ctx + "/login.jsp?tab=customer");
            return;
        }
        response.sendRedirect(ctx + "/customer/payment.jsp");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String ctx = request.getContextPath();
        HttpSession session = request.getSession(false);

        if (session == null || !(session.getAttribute("customer") instanceof Customer)) {
            response.sendRedirect(ctx + "/login.jsp?tab=customer");
            return;
        }

        Customer customer = (Customer) session.getAttribute("customer");
        String renewalIdStr = request.getParameter("renewalId");
        String rawMethod    = request.getParameter("selectedPaymentMethod");
        String paymentMode  = getPaymentMode();
        boolean isDemoMode  = "DEMO".equalsIgnoreCase(paymentMode);

        if (renewalIdStr == null || renewalIdStr.trim().isEmpty()) {
            redirectWithError(response, session, ctx, null, "Invalid renewal application reference.");
            return;
        }

        int renewalId;
        try {
            renewalId = Integer.parseInt(renewalIdStr.trim());
        } catch (NumberFormatException e) {
            redirectWithError(response, session, ctx, null, "Invalid renewal ID format.");
            return;
        }
        if (renewalId <= 0) {
            redirectWithError(response, session, ctx, null, "Invalid renewal ID.");
            return;
        }

        try {
            PaymentDAO paymentDAO = new PaymentDAO();
            Renewal targetRenewal = paymentDAO.getPayableRenewal(customer.getCustomerId(), renewalId);

            if (targetRenewal == null) {
                redirectWithError(response, session, ctx, null,
                        "This renewal application is no longer pending payment.");
                return;
            }

            double rawAmount = targetRenewal.getPricePerYear();
            if (!Double.isFinite(rawAmount) || rawAmount <= 0.0) {
                redirectWithError(response, session, ctx, renewalId,
                        "Payable amount has not been finalised yet. Please contact EnsureDrive admin.");
                return;
            }
            double amount = BigDecimal.valueOf(rawAmount)
                    .setScale(2, RoundingMode.HALF_UP)
                    .doubleValue();

            String methodKey = (rawMethod == null) ? "" : rawMethod.trim().toLowerCase(Locale.US);
            String formattedMethod;

            if ("fpx".equals(methodKey)) {
                String bankKey = request.getParameter("fpxBank");
                String bankLabel = (bankKey != null)
                        ? FPX_BANKS.get(bankKey.trim().toLowerCase(Locale.US))
                        : null;
                if (bankLabel == null) {
                    redirectWithError(response, session, ctx, renewalId,
                            "Please select an FPX bank before proceeding.");
                    return;
                }
                formattedMethod = formatMethodWithMode("Online Banking (FPX) - " + bankLabel, isDemoMode);
            } else if ("card".equals(methodKey)) {
                String cardResult = validateAndFormatCard(request, isDemoMode);
                if (cardResult.startsWith("ERR:")) {
                    redirectWithError(response, session, ctx, renewalId, cardResult.substring(4));
                    return;
                }
                formattedMethod = cardResult;
            } else if ("atome".equals(methodKey)) {
                formattedMethod = formatMethodWithMode("Atome (BNPL - 3x)", isDemoMode);
            } else if ("spaylater".equals(methodKey)) {
                formattedMethod = formatMethodWithMode("SPayLater (BNPL)", isDemoMode);
            } else {
                redirectWithError(response, session, ctx, renewalId,
                        "Please select a valid payment method.");
                return;
            }

            if (isDemoMode) {
                String simulateOutcome = request.getParameter("simulateOutcome");
                if ("failed".equalsIgnoreCase(simulateOutcome)) {
                    redirectWithError(response, session, ctx, renewalId,
                            "Simulated payment failed (no charge was made). You can retry or switch the outcome to Success.");
                    return;
                }
            }

            String receiptRef = generateReceiptRef(renewalId, isDemoMode);
            boolean success = paymentDAO.processPayment(
                    renewalId, customer.getCustomerId(), amount, formattedMethod, receiptRef);

            if (!success) {
                redirectWithError(response, session, ctx, null,
                        "Payment could not be processed. This application may already be paid.");
                return;
            }

            String paidDateStr = LocalDate.now(MYT_ZONE).toString();
            String amountDisplay = String.format(Locale.US, "RM %,.2f", amount);
            String custName = (customer.getName() != null && !customer.getName().trim().isEmpty())
                    ? customer.getName().trim() : "Customer";
            String custEmail = (customer.getEmail() != null) ? customer.getEmail().trim() : "";
            String plateText = (targetRenewal.getPlateNumber() != null && !targetRenewal.getPlateNumber().trim().isEmpty())
                    ? targetRenewal.getPlateNumber().trim() : "—";
            String companyText = (targetRenewal.getInsuranceType() != null && !targetRenewal.getInsuranceType().trim().isEmpty())
                    ? targetRenewal.getInsuranceType().trim() : "—";
            String planText = (targetRenewal.getCoverageType() != null && !targetRenewal.getCoverageType().trim().isEmpty())
                    ? targetRenewal.getCoverageType().trim() : "Standard Plan";

            try {
                String baseUrl = EmailService.getBaseUrl(request);
                if (!custEmail.isEmpty()) {
                    EmailService.sendPaymentCompletedCustomer(
                            custEmail, custName, renewalId,
                            plateText, amountDisplay, receiptRef, formattedMethod, baseUrl);
                }
                EmailService.sendPaymentCompletedAdmin(
                        custName, renewalId,
                        plateText, amountDisplay, receiptRef, formattedMethod, baseUrl);
            } catch (Exception emailEx) {
                System.err.println("[PaymentServlet] Failed to queue payment emails: " + emailEx.getMessage());
            }

            Map<String, Object> receiptData = new HashMap<>();
            receiptData.put("renewalId", Integer.valueOf(renewalId));
            receiptData.put("customerId", Integer.valueOf(customer.getCustomerId()));
            receiptData.put("receiptRef", receiptRef);
            receiptData.put("receiptCompany", companyText);
            receiptData.put("receiptPlan", planText);
            receiptData.put("receiptAmount", Double.valueOf(amount));
            receiptData.put("receiptMethod", formattedMethod);
            receiptData.put("receiptPlate", plateText);
            receiptData.put("receiptDate", paidDateStr);
            receiptData.put("demoMode", Boolean.valueOf(isDemoMode));
            session.setAttribute("lastPaymentReceipt", receiptData);
            session.setAttribute("paymentReceiptActive", Boolean.TRUE);
            session.setAttribute("paymentReceiptRenewalId", Integer.valueOf(renewalId));
            session.removeAttribute("paymentRenewalId");
            session.removeAttribute("paymentInvalidReq");

            response.sendRedirect(ctx + "/customer/payment.jsp");

        } catch (SQLException e) {
            String errRef = "PAY-" + UUID.randomUUID().toString().replace("-", "")
                    .substring(0, 6).toUpperCase(Locale.US);
            String sqlState = (e.getSQLState() != null && !e.getSQLState().trim().isEmpty())
                    ? e.getSQLState().trim() : "SQL";
            String safeMsg = sanitizeErrorMessage(e.getMessage());

            System.err.println("[PaymentServlet] " + errRef
                    + " renewalId=" + renewalId
                    + " customerId=" + customer.getCustomerId()
                    + " mode=" + paymentMode
                    + " sqlState=" + sqlState
                    + " msg=" + safeMsg);
            e.printStackTrace();

            String userMsg = isDemoMode
                    ? "Payment error [" + errRef + " | " + sqlState + "]: " + safeMsg
                    : "A system error occurred while processing your payment (Ref: " + errRef + "). Please try again later.";
            redirectWithError(response, session, ctx, renewalId, userMsg);

        } catch (RuntimeException e) {
            String errRef = "PAY-" + UUID.randomUUID().toString().replace("-", "")
                    .substring(0, 6).toUpperCase(Locale.US);
            String safeMsg = sanitizeErrorMessage(e.getMessage());

            System.err.println("[PaymentServlet] " + errRef
                    + " renewalId=" + renewalId
                    + " customerId=" + customer.getCustomerId()
                    + " runtime=" + e.getClass().getSimpleName()
                    + " msg=" + safeMsg);
            e.printStackTrace();

            String userMsg = isDemoMode
                    ? "Payment error [" + errRef + " | " + e.getClass().getSimpleName() + "]: " + safeMsg
                    : "A system error occurred while processing your payment (Ref: " + errRef + "). Please try again later.";
            redirectWithError(response, session, ctx, renewalId, userMsg);
        }
    }
}