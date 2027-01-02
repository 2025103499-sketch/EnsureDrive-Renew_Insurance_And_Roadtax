<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.math.BigDecimal, java.math.RoundingMode, java.sql.*, java.util.*, java.text.DecimalFormat, java.time.*, java.time.format.DateTimeFormatter" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.util.DBConnection" %>
<%!
    public String escHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public String safeStr(String val, String fallback) {
        if (val == null || val.trim().isEmpty()) return fallback;
        return val.trim();
    }

    public boolean isValidPaidStatus(String status) {
        if (status == null || status.trim().isEmpty()) return true;
        String s = status.trim().toLowerCase(Locale.US);
        if (s.contains("fail") || s.contains("cancel") || s.contains("reject")
                || s.contains("refund") || s.contains("void") || s.contains("unpaid")
                || s.contains("pending")) {
            return false;
        }
        return true;
    }

    public boolean isDemoMarker(String ref, String method) {
        if (ref != null && ref.trim().toUpperCase(Locale.US).startsWith("DEMO-")) return true;
        if (method != null && method.trim().toUpperCase(Locale.US).contains("[DEMO]")) return true;
        return false;
    }

    public String formatReceiptDate(Object rawObj, ZoneId zone) {
        if (rawObj == null) return "—";
        DateTimeFormatter dateTimeFmt = DateTimeFormatter.ofPattern("dd MMM yyyy, hh:mm a", Locale.ENGLISH);
        DateTimeFormatter dateFmt = DateTimeFormatter.ofPattern("dd MMM yyyy", Locale.ENGLISH);
        try {
            if (rawObj instanceof java.sql.Timestamp) {
                return ((java.sql.Timestamp) rawObj).toInstant().atZone(zone).format(dateTimeFmt);
            }
            if (rawObj instanceof java.sql.Date) {
                return ((java.sql.Date) rawObj).toLocalDate().format(dateFmt);
            }
            if (rawObj instanceof OffsetDateTime) {
                return ((OffsetDateTime) rawObj).atZoneSameInstant(zone).format(dateTimeFmt);
            }
            if (rawObj instanceof ZonedDateTime) {
                return ((ZonedDateTime) rawObj).withZoneSameInstant(zone).format(dateTimeFmt);
            }
            if (rawObj instanceof LocalDateTime) {
                return ((LocalDateTime) rawObj).format(dateTimeFmt);
            }
            if (rawObj instanceof LocalDate) {
                return ((LocalDate) rawObj).format(dateFmt);
            }
            String txt = rawObj.toString().trim();
            if (txt.length() >= 10) {
                return LocalDate.parse(txt.substring(0, 10)).format(dateFmt);
            }
        } catch (Exception ignored) {}
        return safeStr(rawObj.toString(), "—");
    }

    public Set<String> getTableCols(Connection conn, String tableName) {
        Set<String> cols = new HashSet<String>();
        String sql = "SELECT column_name FROM information_schema.columns " +
                     "WHERE table_schema = current_schema() AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    cols.add(rs.getString(1).toUpperCase(Locale.US));
                }
            }
        } catch (SQLException ignored) {}
        return cols;
    }
%>
<%
    String ctx = request.getContextPath();
    if (session == null || !(session.getAttribute("customer") instanceof Customer)) {
        response.sendRedirect(ctx + "/login.jsp?tab=customer");
        return;
    }
    Customer customer = (Customer) session.getAttribute("customer");

    // Jika dibuka melalui URL lama (?renewalId=... atau ?paid=1&renewalId=...), simpan dalam sesi dan redirect bersih
    String reqPaidParam = request.getParameter("paid");
    String reqIdParam = request.getParameter("renewalId");
    if (reqPaidParam != null || reqIdParam != null) {
        if (reqIdParam != null && !reqIdParam.trim().isEmpty()) {
            try {
                int parsedId = Integer.parseInt(reqIdParam.trim());
                if (parsedId > 0) {
                    if ("1".equals(reqPaidParam)) {
                        session.setAttribute("paymentReceiptActive", Boolean.TRUE);
                        session.setAttribute("paymentReceiptRenewalId", Integer.valueOf(parsedId));
                        session.removeAttribute("paymentRenewalId");
                        session.removeAttribute("paymentInvalidReq");
                    } else {
                        session.setAttribute("paymentRenewalId", Integer.valueOf(parsedId));
                        session.removeAttribute("paymentReceiptActive");
                        session.removeAttribute("paymentReceiptRenewalId");
                        session.removeAttribute("paymentInvalidReq");
                    }
                } else {
                    session.setAttribute("paymentFlashError", "Invalid renewal application reference.");
                    session.setAttribute("paymentInvalidReq", Boolean.TRUE);
                    session.removeAttribute("paymentRenewalId");
                    session.removeAttribute("paymentReceiptActive");
                    session.removeAttribute("paymentReceiptRenewalId");
                }
            } catch (NumberFormatException ignored) {
                session.setAttribute("paymentFlashError", "Invalid renewal application reference.");
                session.setAttribute("paymentInvalidReq", Boolean.TRUE);
                session.removeAttribute("paymentRenewalId");
                session.removeAttribute("paymentReceiptActive");
                session.removeAttribute("paymentReceiptRenewalId");
            }
        } else if ("1".equals(reqPaidParam)) {
            session.setAttribute("paymentReceiptActive", Boolean.TRUE);
            session.removeAttribute("paymentInvalidReq");
        }
        response.sendRedirect(ctx + "/customer/payment.jsp");
        return;
    }

    String paymentModeEnv = System.getenv("PAYMENT_MODE");
    if (paymentModeEnv == null || paymentModeEnv.trim().isEmpty()) {
        paymentModeEnv = System.getProperty("PAYMENT_MODE", "DEMO");
    }
    boolean isDemoMode = "DEMO".equalsIgnoreCase(paymentModeEnv.trim());

    ZoneId MYT = ZoneId.of("Asia/Kuala_Lumpur");
    YearMonth currentYmMyt = YearMonth.now(MYT);
    int currentYmInt = currentYmMyt.getYear() * 100 + currentYmMyt.getMonthValue();
    DecimalFormat df = new DecimalFormat("#,##0.00");

    // Baca mesej ralat daripada PRG redirect (flash) atau request attribute
    String paymentError = (String) session.getAttribute("paymentFlashError");
    if (paymentError != null) {
        session.removeAttribute("paymentFlashError");
    } else {
        paymentError = (String) request.getAttribute("paymentError");
    }

    boolean invalidReqParam = Boolean.TRUE.equals(session.getAttribute("paymentInvalidReq"));
    session.removeAttribute("paymentInvalidReq");
    if (invalidReqParam && (paymentError == null || paymentError.isEmpty())) {
        paymentError = "Invalid renewal application reference.";
    }

    // Baca flag resit sekali guna supaya halaman Payment tidak melekat pada resit lama bila dibuka semula
    boolean showReceiptFromSession = Boolean.TRUE.equals(session.getAttribute("paymentReceiptActive"));
    session.removeAttribute("paymentReceiptActive");
    Object receiptIdAttr = session.getAttribute("paymentReceiptRenewalId");
    session.removeAttribute("paymentReceiptRenewalId");

    Integer requestedRenewalId = null;
    if (showReceiptFromSession) {
        if (receiptIdAttr instanceof Number && ((Number) receiptIdAttr).intValue() > 0) {
            requestedRenewalId = Integer.valueOf(((Number) receiptIdAttr).intValue());
        } else if (receiptIdAttr instanceof String) {
            try {
                int parsedId = Integer.parseInt(((String) receiptIdAttr).trim());
                if (parsedId > 0) requestedRenewalId = Integer.valueOf(parsedId);
            } catch (NumberFormatException ignored) {}
        }
    } else {
        Object payIdAttr = session.getAttribute("paymentRenewalId");
        if (payIdAttr instanceof Number && ((Number) payIdAttr).intValue() > 0) {
            requestedRenewalId = Integer.valueOf(((Number) payIdAttr).intValue());
        } else if (payIdAttr instanceof String) {
            try {
                int parsedId = Integer.parseInt(((String) payIdAttr).trim());
                if (parsedId > 0) requestedRenewalId = Integer.valueOf(parsedId);
            } catch (NumberFormatException ignored) {}
        }
    }

    boolean isPaid = Boolean.TRUE.equals(request.getAttribute("paymentPaid"));
    String receiptRef     = (String) request.getAttribute("receiptRef");
    String receiptCompany = (String) request.getAttribute("receiptCompany");
    String receiptPlan    = (String) request.getAttribute("receiptPlan");
    Double receiptAmount  = (Double) request.getAttribute("receiptAmount");
    String receiptMethod  = (String) request.getAttribute("receiptMethod");
    String receiptPlate   = (String) request.getAttribute("receiptPlate");
    String receiptDate    = (String) request.getAttribute("receiptDate");
    boolean receiptIsDemo = isPaid && (isDemoMode || isDemoMarker(receiptRef, receiptMethod));

    // Semak paparan resit selepas PRG redirect (daripada HttpSession tanpa query string)
    if (!isPaid && !invalidReqParam && showReceiptFromSession) {
        Object rObj = session.getAttribute("lastPaymentReceipt");
        if (rObj instanceof Map<?, ?>) {
            Map<?, ?> rMap = (Map<?, ?>) rObj;
            Object rRenId = rMap.get("renewalId");
            Object rCustId = rMap.get("customerId");
            boolean custMatches = (rCustId instanceof Integer)
                    && ((Integer) rCustId).intValue() == customer.getCustomerId();
            boolean renMatches = (requestedRenewalId == null)
                    || (rRenId instanceof Integer && ((Integer) rRenId).intValue() == requestedRenewalId.intValue());
            if (rRenId instanceof Integer && custMatches && renMatches) {
                if (requestedRenewalId == null) {
                    requestedRenewalId = (Integer) rRenId;
                }
                isPaid         = true;
                receiptRef     = rMap.get("receiptRef") != null ? rMap.get("receiptRef").toString() : null;
                receiptCompany = rMap.get("receiptCompany") != null ? rMap.get("receiptCompany").toString() : null;
                receiptPlan    = rMap.get("receiptPlan") != null ? rMap.get("receiptPlan").toString() : null;
                receiptAmount  = (rMap.get("receiptAmount") instanceof Double) ? (Double) rMap.get("receiptAmount") : null;
                receiptMethod  = rMap.get("receiptMethod") != null ? rMap.get("receiptMethod").toString() : null;
                receiptPlate   = rMap.get("receiptPlate") != null ? rMap.get("receiptPlate").toString() : null;
                String rawDate = rMap.get("receiptDate") != null ? rMap.get("receiptDate").toString() : null;
                receiptDate    = (rawDate != null) ? formatReceiptDate(rawDate, MYT) : null;
                receiptIsDemo  = Boolean.TRUE.equals(rMap.get("demoMode")) || isDemoMarker(receiptRef, receiptMethod);
            }
        }

        // Fallback baca daripada jadual PAYMENT jika session receipt telah tamat
        if (!isPaid && requestedRenewalId != null) {
            try {
                PaymentDAO pDao = new PaymentDAO();
                Payment p = pDao.getPaymentByRenewalId(requestedRenewalId.intValue(), customer.getCustomerId());
                if (p != null && Double.isFinite(p.getAmount()) && p.getAmount() > 0.0
                        && isValidPaidStatus(p.getStatus())) {
                    isPaid        = true;
                    receiptRef    = p.getPaymentRef();
                    receiptAmount = Double.valueOf(p.getAmount());
                    receiptMethod = p.getPaymentMethod();
                    receiptDate   = p.getPaymentDate() != null ? formatReceiptDate(p.getPaymentDate(), MYT) : null;
                    receiptIsDemo = isDemoMarker(receiptRef, receiptMethod);

                    // Lengkapkan maklumat kenderaan, syarikat, pelan & timestamp bayaran
                    try (Connection conn = DBConnection.getConnection()) {
                        Set<String> vehCols = getTableCols(conn, "VEHICLE");
                        Set<String> insCols = getTableCols(conn, "INSURANCE");
                        Set<String> payCols = getTableCols(conn, "PAYMENT");

                        String plateExpr  = vehCols.contains("PLATE_NUMBER") ? "v.PLATE_NUMBER" : "NULL";
                        String insExpr    = insCols.contains("INSURANCE_TYPE") ? "i.INSURANCE_TYPE" : "NULL";
                        String covExpr    = insCols.contains("COVERAGE_TYPE") ? "i.COVERAGE_TYPE" : "NULL";
                        String perExpr    = insCols.contains("POLICY_PERIOD") ? "i.POLICY_PERIOD" : "NULL";
                        String pDateExpr  = payCols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE"
                                          : (payCols.contains("PAID_DATE") ? "p.PAID_DATE" : "NULL");
                        String pOrderExpr = payCols.contains("PAYMENT_ID") ? "p.PAYMENT_ID DESC" : "r.RENEWAL_ID DESC";

                        String enrichSql = "SELECT " + plateExpr + " AS PLATE_NUMBER, " +
                                           insExpr + " AS INSURANCE_TYPE, " +
                                           covExpr + " AS COVERAGE_TYPE, " +
                                           perExpr + " AS POLICY_PERIOD, " +
                                           pDateExpr + " AS EXACT_PDATE " +
                                           "FROM RENEWAL r " +
                                           "LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                                           "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                                           "LEFT JOIN PAYMENT p ON p.RENEWAL_ID = r.RENEWAL_ID " +
                                           "WHERE r.RENEWAL_ID = ? AND r.CUSTOMER_ID = ? " +
                                           "ORDER BY " + pOrderExpr + " LIMIT 1";
                        try (PreparedStatement psE = conn.prepareStatement(enrichSql)) {
                            psE.setInt(1, requestedRenewalId.intValue());
                            psE.setInt(2, customer.getCustomerId());
                            try (ResultSet rsE = psE.executeQuery()) {
                                if (rsE.next()) {
                                    String pl = safeStr(rsE.getString("PLATE_NUMBER"), "");
                                    String ic = safeStr(rsE.getString("INSURANCE_TYPE"), "");
                                    String cv = safeStr(rsE.getString("COVERAGE_TYPE"), "");
                                    String pr = safeStr(rsE.getString("POLICY_PERIOD"), "");
                                    Object exactDt = rsE.getObject("EXACT_PDATE");

                                    if (!pl.isEmpty()) receiptPlate = pl;
                                    if (!ic.isEmpty()) receiptCompany = ic;
                                    if (!cv.isEmpty()) {
                                        receiptPlan = cv + (!pr.isEmpty() ? " (" + pr + ")" : "");
                                    }
                                    if (exactDt != null) {
                                        receiptDate = formatReceiptDate(exactDt, MYT);
                                    }
                                }
                            }
                        }
                    } catch (SQLException ignored) {}
                }
            } catch (Exception e) {
                e.printStackTrace();
                paymentError = "Unable to load payment receipt right now.";
            }
        }
    }

    Renewal payApp = null;
    if (!isPaid && !invalidReqParam) {
        try {
            PaymentDAO paymentDAO = new PaymentDAO();
            payApp = paymentDAO.getPayableRenewal(customer.getCustomerId(), requestedRenewalId);
            if (payApp == null && requestedRenewalId != null) {
                session.removeAttribute("paymentRenewalId");
            }
        } catch (Exception e) {
            e.printStackTrace();
            if (paymentError == null || paymentError.isEmpty()) {
                paymentError = "Unable to load payable renewal details right now. Please try again later.";
            }
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Payment - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>

    <style>
        html, body {
            font-family: 'Inter', sans-serif;
            margin: 0;
            padding: 0;
            background-color: #F5F6F8;
            color: #333333;
        }
        .font-poppins { font-family: 'Poppins', sans-serif; }
        @media print {
            html, body, main {
                height: auto !important;
                overflow: visible !important;
                display: block !important;
                background: #FFFFFF !important;
            }
            body * { visibility: hidden; }
            #receiptPrintArea, #receiptPrintArea * { visibility: visible; }
            #receiptPrintArea {
                position: absolute;
                left: 0;
                top: 0;
                width: 100%;
                max-width: 100%;
                box-shadow: none !important;
                border: 1px solid #E5E7EB !important;
            }
            .no-print { display: none !important; }
        }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Cancel Payment Confirmation Modal -->
    <div id="cancelConfirmModal"
         onclick="if(event.target === this) closeCancelModal();"
         class="hidden fixed inset-0 z-50 bg-black/40 backdrop-blur-sm flex items-center justify-center p-4 no-print">
        <div class="bg-white rounded-2xl shadow-xl p-6 w-full max-w-sm">
            <h3 class="font-poppins text-lg font-bold text-[#333333] mb-2">Cancel Payment?</h3>
            <p class="text-sm text-[#6B7280] mb-5">
                Are you sure you want to cancel the payment? Your renewal application will remain in the system.
            </p>
            <div class="flex gap-3">
                <button type="button" onclick="closeCancelModal()"
                        class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-semibold rounded-xl text-sm hover:bg-[#E0BD00]">
                    Continue Payment
                </button>
                <a href="<%= escHtml(ctx) %>/customer/dashboard.jsp"
                   class="flex-1 text-center py-2.5 border border-[rgba(32,33,36,0.2)] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#F5F6F8]">
                    Leave Page
                </a>
            </div>
        </div>
    </div>

    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="payment" />
    </jsp:include>

    <main class="flex-1 overflow-y-auto min-w-0">
        <jsp:include page="/includes/topbar.jsp" />

        <% if (isPaid) { %>
            <!-- STATE 1: PAYMENT SUCCESSFUL -->
            <div class="p-6 flex items-center justify-center min-h-[28rem]">
                <div id="receiptPrintArea" class="text-center max-w-sm w-full bg-white border border-[#E0E0E0] rounded-2xl p-6 sm:p-8 shadow-sm">
                    <div class="w-20 h-20 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="check-circle" class="w-9 h-9 text-emerald-600"></i>
                    </div>
                    <h2 class="font-poppins text-2xl font-bold text-[#333333] mb-1">Payment Successful!</h2>
                    <% if (receiptIsDemo) { %>
                        <span class="inline-block mb-3 px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-amber-100 text-amber-800 border border-amber-200">
                            Simulated / Demo Transaction
                        </span>
                    <% } %>
                    <p class="text-[#6B7280] text-sm mb-6">
                        Admin has been notified to verify and complete your renewal.
                    </p>

                    <div class="bg-[#F5F6F8] rounded-2xl p-5 text-left mb-6 space-y-2.5">
                        <div class="flex justify-between gap-2 text-sm">
                            <span class="text-[#6B7280] shrink-0">Reference</span>
                            <span class="font-mono font-bold text-[#333333] text-right break-all"><%= escHtml(receiptRef != null && !receiptRef.isEmpty() ? receiptRef : "—") %></span>
                        </div>
                        <% if (receiptPlate != null && !receiptPlate.isEmpty()) { %>
                            <div class="flex justify-between gap-2 text-sm">
                                <span class="text-[#6B7280]">Vehicle</span>
                                <span class="font-bold text-[#333333] text-right"><%= escHtml(receiptPlate) %></span>
                            </div>
                        <% } %>
                        <% if (receiptCompany != null && !receiptCompany.isEmpty() && !"—".equals(receiptCompany)) { %>
                            <div class="flex justify-between gap-2 text-sm">
                                <span class="text-[#6B7280]">Company</span>
                                <span class="font-bold text-[#333333] text-right"><%= escHtml(receiptCompany) %></span>
                            </div>
                        <% } %>
                        <% if (receiptPlan != null && !receiptPlan.isEmpty()) { %>
                            <div class="flex justify-between gap-2 text-sm">
                                <span class="text-[#6B7280]">Plan</span>
                                <span class="font-bold text-[#333333] text-right max-w-[60%]"><%= escHtml(receiptPlan) %></span>
                            </div>
                        <% } %>
                        <div class="flex justify-between gap-2 text-sm">
                            <span class="text-[#6B7280] shrink-0">Method</span>
                            <span class="font-semibold text-[#333333] text-right max-w-[62%]"><%= escHtml(receiptMethod != null && !receiptMethod.isEmpty() ? receiptMethod : "—") %></span>
                        </div>
                        <div class="flex justify-between gap-2 text-sm">
                            <span class="text-[#6B7280]">Date</span>
                            <span class="font-semibold text-[#333333] text-right"><%= escHtml(receiptDate != null && !receiptDate.isEmpty() ? receiptDate : "—") %></span>
                        </div>
                        <div class="flex justify-between text-sm pt-2 border-t border-[#E0E0E0]">
                            <span class="text-[#6B7280]">Total</span>
                            <span class="font-bold text-[#2878C7]">
                                <%= (receiptAmount != null && Double.isFinite(receiptAmount.doubleValue())) ? "RM " + df.format(receiptAmount) : "—" %>
                            </span>
                        </div>
                        <div class="flex justify-between items-center text-sm">
                            <span class="text-[#6B7280]">Status</span>
                            <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold border bg-emerald-100 text-emerald-700 border-emerald-200">
                                Payment Completed
                            </span>
                        </div>
                    </div>

                    <div class="no-print space-y-2.5">
                        <button type="button" onclick="window.print()"
                                class="w-full flex items-center justify-center gap-2 px-5 py-2.5 bg-[#202124] text-white font-semibold rounded-xl text-sm hover:bg-black transition-colors">
                            <i data-lucide="download" class="w-4 h-4"></i> Print / Save PDF Receipt
                        </button>
                        <div class="grid grid-cols-2 gap-2">
                            <% if (requestedRenewalId != null && requestedRenewalId.intValue() > 0) { %>
                                <form action="<%= escHtml(ctx) %>/NotificationServlet" method="post" class="m-0">
                                    <input type="hidden" name="action" value="trackRenewal" />
                                    <input type="hidden" name="renewalId" value="<%= requestedRenewalId %>" />
                                    <button type="submit"
                                            class="w-full text-center py-2.5 bg-[#F5D001] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#E0BD00] transition-colors">
                                        Track Application
                                    </button>
                                </form>
                            <% } else { %>
                                <a href="<%= escHtml(ctx) %>/customer/tracker.jsp"
                                   class="text-center py-2.5 bg-[#F5D001] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#E0BD00] transition-colors">
                                    Track Application
                                </a>
                            <% } %>
                            <a href="<%= escHtml(ctx) %>/customer/dashboard.jsp"
                               class="text-center py-2.5 border border-[#D1D5DB] text-[#333333] font-semibold rounded-xl text-xs hover:bg-[#F5F6F8] transition-colors">
                                Dashboard
                            </a>
                        </div>
                    </div>
                </div>
            </div>

        <% } else if (payApp == null) { %>
            <!-- STATE 2: NO PAYMENT REQUIRED -->
            <div class="p-6 flex items-center justify-center min-h-[28rem]">
                <div class="text-center max-w-sm w-full bg-white border border-[#E0E0E0] rounded-2xl p-8 shadow-sm">
                    <% if (paymentError != null && !paymentError.isEmpty()) { %>
                        <div class="mb-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2 text-left">
                            <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                            <p class="text-xs text-red-700 break-words min-w-0"><%= escHtml(paymentError) %></p>
                        </div>
                    <% } %>
                    <div class="w-16 h-16 bg-[#ECEDEF] rounded-full flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="credit-card" class="w-7 h-7 text-[#6B7280]"></i>
                    </div>
                    <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">No Payment Required</h2>
                    <p class="text-[#6B7280] text-sm leading-relaxed mb-6">
                        The Payment page is only accessible after the administrator approves your renewal application. You will receive a notification with a <strong class="text-[#333333]">"Proceed to Payment"</strong> button &mdash; click it to arrive here.
                    </p>
                    <div class="grid grid-cols-2 gap-2">
                        <a href="<%= escHtml(ctx) %>/customer/tracker.jsp"
                           class="text-center py-2.5 bg-[#F5D001] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#E0BD00] transition-colors">
                            View Tracker
                        </a>
                        <a href="<%= escHtml(ctx) %>/customer/dashboard.jsp"
                           class="text-center py-2.5 border border-[#D1D5DB] text-[#333333] font-semibold rounded-xl text-xs hover:bg-[#F5F6F8] transition-colors">
                            Dashboard
                        </a>
                    </div>
                </div>
            </div>

        <% } else {
            String formattedRenId = String.format(Locale.US, "REN-%03d", payApp.getRenewalId());
            double rawTotal = payApp.getPricePerYear();
            boolean amountValid = Double.isFinite(rawTotal) && rawTotal > 0.0;
            BigDecimal totalBd = amountValid
                    ? BigDecimal.valueOf(rawTotal).setScale(2, RoundingMode.HALF_UP)
                    : BigDecimal.ZERO;
            double totalPremium = totalBd.doubleValue();
            long totalCents = totalBd.movePointRight(2).longValue();
            long baseCents  = totalCents / 3;
            long firstCents = totalCents - (baseCents * 2);
            double atomeFirst = firstCents / 100.0;
            double atomeNext  = baseCents / 100.0;
        %>
            <!-- STATE 3: CHECKOUT & SIMULATED PAYMENT GATEWAY -->
            <div class="p-6 space-y-6">

                <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2">
                    <div>
                        <h1 class="font-poppins text-2xl font-bold text-[#333333]">Payment</h1>
                        <p class="text-[#6B7280] text-sm mt-1">Complete renewal payment for <%= escHtml(formattedRenId) %></p>
                    </div>
                    <% if (isDemoMode) { %>
                        <span class="self-start sm:self-auto inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full text-xs font-bold bg-amber-100 text-amber-800 border border-amber-300">
                            <i data-lucide="flask-conical" class="w-3.5 h-3.5"></i>
                            Demo / Simulation Mode &mdash; No real charge
                        </span>
                    <% } %>
                </div>

                <form id="paymentCheckoutForm" action="<%= escHtml(ctx) %>/PaymentServlet" method="post"
                      novalidate onsubmit="return handleCheckoutSubmit(event)">
                    <input type="hidden" name="renewalId" value="<%= payApp.getRenewalId() %>" />
                    <input type="hidden" id="selectedPaymentMethod" name="selectedPaymentMethod" value="fpx" />

                    <div class="grid grid-cols-1 lg:grid-cols-5 gap-6">

                        <!-- Left Column: Payment Methods & BNPL -->
                        <div class="lg:col-span-3 space-y-4">

                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm mb-4">Payment Method</h3>
                                <div class="space-y-3">

                                    <!-- FPX -->
                                    <div id="methodCard_fpx" class="rounded-xl border-2 border-[#F5D001] bg-[#F5D001]/5 transition-all overflow-hidden">
                                        <label class="flex items-center gap-4 p-4 cursor-pointer">
                                            <input type="radio" name="methodRadio" id="radio_fpx" value="fpx" checked
                                                   onchange="selectStandardMethod('fpx')" class="accent-[#F5D001]" />
                                            <span class="text-xl">&#127974;</span>
                                            <div>
                                                <div class="font-semibold text-sm text-[#333333]">Online Banking (FPX)</div>
                                                <div class="text-xs text-[#6B7280]">Maybank2u, CIMB Clicks, Public Bank, RHB &amp; more</div>
                                            </div>
                                        </label>
                                        <div id="fpxDetailsBox" class="px-4 pb-4 pt-1 border-t border-[#F5D001]/30">
                                            <label for="fpxBank" class="block text-xs font-semibold text-[#374151] mb-1.5">Select Bank</label>
                                            <select id="fpxBank" name="fpxBank"
                                                    class="w-full px-3.5 py-2.5 bg-white border border-[#D1D5DB] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                                <option value="maybank">Maybank2u</option>
                                                <option value="cimb">CIMB Clicks</option>
                                                <option value="pbb">Public Bank</option>
                                                <option value="rhb">RHB Now</option>
                                                <option value="hlb">Hong Leong</option>
                                                <option value="bimb">Bank Islam</option>
                                                <option value="ambank">AmBank</option>
                                                <option value="bkrm">Bank Rakyat</option>
                                            </select>
                                        </div>
                                    </div>

                                    <!-- Debit / Credit Card -->
                                    <div id="methodCard_card" class="rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white transition-all overflow-hidden">
                                        <label class="flex items-center gap-4 p-4 cursor-pointer">
                                            <input type="radio" name="methodRadio" id="radio_card" value="card"
                                                   onchange="selectStandardMethod('card')" class="accent-[#F5D001]" />
                                            <span class="text-xl">&#128179;</span>
                                            <div>
                                                <div class="font-semibold text-sm text-[#333333]">Debit / Credit Card</div>
                                                <div class="text-xs text-[#6B7280]">Visa, Mastercard, PayWave</div>
                                            </div>
                                        </label>
                                        <div id="cardDetailsBox" class="hidden px-4 pb-4 pt-3 border-t border-[#E5E7EB] space-y-3 bg-[#FAFAFB]">
                                            <% if (isDemoMode) { %>
                                                <p class="text-[11px] text-amber-800 bg-amber-50 border border-amber-200 rounded-lg px-3 py-2">
                                                    Demo mode: Leave all fields blank for 1-click test card (<span class="font-mono font-bold">**** 4242</span>), or enter any test digits. Card numbers and CVV are never stored.
                                                </p>
                                            <% } %>
                                            <div>
                                                <label for="cardName" class="block text-xs font-semibold text-[#374151] mb-1">Cardholder Name</label>
                                                <input type="text" id="cardName" name="cardName" autocomplete="off"
                                                       placeholder="e.g. Ahmad Bin Ali"
                                                       class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div>
                                                <label for="cardNumber" class="block text-xs font-semibold text-[#374151] mb-1">Card Number</label>
                                                <input type="text" id="cardNumber" name="cardNumber" inputmode="numeric" maxlength="23" autocomplete="off"
                                                       placeholder="4111 1111 1111 4242" oninput="formatCardNumber(this)"
                                                       class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-sm font-mono focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div class="grid grid-cols-2 gap-3">
                                                <div>
                                                    <label for="cardExpiry" class="block text-xs font-semibold text-[#374151] mb-1">Expiry (MM/YY)</label>
                                                    <input type="text" id="cardExpiry" name="cardExpiry" inputmode="numeric" maxlength="5" autocomplete="off"
                                                           placeholder="12/28" oninput="formatCardExpiry(this)"
                                                           class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-sm font-mono focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                                </div>
                                                <div>
                                                    <label for="cardCvv" class="block text-xs font-semibold text-[#374151] mb-1">CVV</label>
                                                    <input type="password" id="cardCvv" name="cardCvv" inputmode="numeric" maxlength="4" autocomplete="off"
                                                           placeholder="123" oninput="this.value=this.value.replace(/[^0-9]/g,'').slice(0,4)"
                                                           class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-sm font-mono focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                                </div>
                                            </div>
                                        </div>
                                    </div>

                                </div>
                            </div>

                            <!-- BNPL -->
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm mb-4">Buy Now, Pay Later (BNPL)</h3>
                                <div class="grid grid-cols-2 gap-3">
                                    <button type="button" id="bnplBtn_atome" onclick="toggleBnpl('atome')"
                                            class="p-4 rounded-xl border-2 text-left transition-all bg-pink-50 border-pink-200">
                                        <div class="text-xl mb-1">&#127800;</div>
                                        <div class="font-bold text-sm text-[#333333]">Atome</div>
                                        <div class="text-xs text-[#6B7280]">3 interest-free instalments</div>
                                        <div id="bnplCheck_atome" class="hidden mt-1 text-xs text-emerald-600 font-bold">&#10003; Selected</div>
                                    </button>

                                    <button type="button" id="bnplBtn_spaylater" onclick="toggleBnpl('spaylater')"
                                            class="p-4 rounded-xl border-2 text-left transition-all bg-orange-50 border-orange-200">
                                        <div class="text-xl mb-1">&#128722;</div>
                                        <div class="font-bold text-sm text-[#333333]">SPayLater</div>
                                        <div class="text-xs text-[#6B7280]">Shopee Pay Later</div>
                                        <div id="bnplCheck_spaylater" class="hidden mt-1 text-xs text-emerald-600 font-bold">&#10003; Selected</div>
                                    </button>
                                </div>

                                <div id="atomeInstalmentInfo" class="hidden mt-3 bg-pink-50 border border-pink-200 rounded-xl p-3 text-xs text-pink-700">
                                    <% if (firstCents == baseCents) { %>
                                        3 instalments of <strong>RM <%= df.format(atomeFirst) %></strong> &mdash; First payment today.
                                    <% } else { %>
                                        <strong>RM <%= df.format(atomeFirst) %></strong> today, followed by 2 monthly instalments of <strong>RM <%= df.format(atomeNext) %></strong>.
                                    <% } %>
                                </div>
                            </div>

                            <% if (isDemoMode) { %>
                                <div class="bg-amber-50 border border-amber-200 rounded-2xl p-4">
                                    <div class="text-xs font-bold text-amber-900 mb-2 flex items-center gap-1.5">
                                        <i data-lucide="sliders-horizontal" class="w-3.5 h-3.5"></i>
                                        Simulate Gateway Result (Testing Only)
                                    </div>
                                    <div class="flex flex-wrap gap-4 text-xs text-amber-900">
                                        <label class="inline-flex items-center gap-2 cursor-pointer">
                                            <input type="radio" name="simulateOutcome" value="success" checked class="accent-emerald-600" />
                                            <span class="font-semibold">Approve (Payment Success)</span>
                                        </label>
                                        <label class="inline-flex items-center gap-2 cursor-pointer">
                                            <input type="radio" name="simulateOutcome" value="failed" class="accent-red-600" />
                                            <span class="font-semibold">Decline (Payment Failed)</span>
                                        </label>
                                    </div>
                                </div>
                            <% } %>

                        </div>

                        <!-- Right Column: Sticky Order Summary -->
                        <div class="lg:col-span-2">
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5 sticky top-6">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm mb-3">Order Summary</h3>
                                <div class="text-xs text-[#6B7280] mb-4 pb-3 border-b border-[rgba(32,33,36,0.08)]">
                                    <%= escHtml(formattedRenId) %> &mdash; <%= escHtml(payApp.getPlateNumber()) %>
                                    (<%= escHtml((safeStr(payApp.getBrand(), "") + " " + safeStr(payApp.getModel(), "")).trim()) %>)
                                </div>

                                <div class="space-y-3 text-sm">
                                    <div class="bg-[#F5F6F8] rounded-xl p-3 space-y-2">
                                        <div class="flex justify-between gap-2">
                                            <span class="text-[#6B7280]">Insurance Company</span>
                                            <span class="font-bold text-[#333333] text-right"><%= escHtml(payApp.getInsuranceType()) %></span>
                                        </div>
                                        <div class="flex justify-between gap-2">
                                            <span class="text-[#6B7280]">Insurance Plan</span>
                                            <span class="font-semibold text-[#333333] text-right max-w-[55%]"><%= escHtml(payApp.getCoverageType()) %></span>
                                        </div>
                                    </div>
                                    <div class="flex justify-between font-bold text-lg pt-2 border-t border-[rgba(32,33,36,0.08)]">
                                        <span>Total</span>
                                        <span class="text-[#2878C7]">RM <%= df.format(totalPremium) %></span>
                                    </div>
                                </div>

                                <% if (!amountValid) { %>
                                    <div class="mt-4 p-3 bg-amber-50 border border-amber-200 rounded-xl flex items-start gap-2">
                                        <i data-lucide="alert-triangle" class="w-4 h-4 text-amber-600 shrink-0 mt-0.5"></i>
                                        <p class="text-xs text-amber-800">Payable amount has not been set yet. Please contact the administrator before proceeding.</p>
                                    </div>
                                <% } %>

                                <% if (paymentError != null && !paymentError.isEmpty()) { %>
                                    <div class="mt-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2">
                                        <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                                        <p class="text-xs text-red-700 break-words min-w-0"><%= escHtml(paymentError) %></p>
                                    </div>
                                <% } %>

                                <div id="clientValidationError" class="hidden mt-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2">
                                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                                    <p id="clientValidationText" class="text-xs text-red-700 break-words min-w-0"></p>
                                </div>

                                <button type="submit" id="paySubmitBtn"
                                        <%= !amountValid ? "disabled" : "" %>
                                        class="w-full mt-5 py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-all shadow-md hover:shadow-lg disabled:cursor-not-allowed disabled:opacity-50 flex items-center justify-center gap-2">
                                    <i id="paySpinnerIcon" data-lucide="loader-2" class="hidden w-4 h-4 animate-spin"></i>
                                    <span id="payBtnText">Pay with FPX</span>
                                </button>

                                <button type="button" onclick="openCancelModal()"
                                        class="w-full mt-2 py-2.5 border border-[rgba(32,33,36,0.2)] text-[#6B7280] font-medium rounded-xl text-sm hover:bg-[#F5F6F8] transition-all">
                                    Cancel Payment
                                </button>

                                <div class="mt-3 flex items-center justify-center gap-2 text-xs text-[#6B7280]">
                                    <i data-lucide="shield" class="w-3 h-3 text-emerald-500"></i>
                                    <%= isDemoMode ? "Demo Checkout (No real payment deducted)" : "Secured by SSL encryption" %>
                                </div>
                            </div>
                        </div>

                    </div>
                </form>

            </div>
            <script>
                window.PAYMENT_AMOUNT_VALID = <%= amountValid ? "true" : "false" %>;
                window.CURRENT_MYT_YM = <%= currentYmInt %>;
                window.IS_DEMO_MODE = <%= isDemoMode ? "true" : "false" %>;
            </script>
        <% } %>
    </main>

    <script>
        lucide.createIcons();

        function toggleDesktopSidebar() {
            const sb = document.getElementById('desktopSidebar');
            if (!sb) return;
            const labels = sb.querySelectorAll('.sidebar-label');
            const iconClose = document.getElementById('sbIconClose');
            const iconOpen = document.getElementById('sbIconOpen');
            if (sb.classList.contains('w-60')) {
                sb.classList.remove('w-60'); sb.classList.add('w-16');
                labels.forEach(function(el) { el.classList.add('hidden'); });
                if (iconClose) iconClose.classList.add('hidden');
                if (iconOpen) iconOpen.classList.remove('hidden');
            } else {
                sb.classList.remove('w-16'); sb.classList.add('w-60');
                labels.forEach(function(el) { el.classList.remove('hidden'); });
                if (iconClose) iconClose.classList.remove('hidden');
                if (iconOpen) iconOpen.classList.add('hidden');
            }
        }
        function openMobileNav() {
            const drawer = document.getElementById('mobileNavDrawer');
            if (drawer) drawer.classList.remove('hidden');
        }
        function closeMobileNav() {
            const drawer = document.getElementById('mobileNavDrawer');
            if (drawer) drawer.classList.add('hidden');
        }

        let activeStandard = "fpx";
        let activeBnpl = null;
        let isSubmitting = false;

        function getPayButtonLabel() {
            const hidden = document.getElementById('selectedPaymentMethod');
            const method = hidden ? hidden.value : 'fpx';
            if (method === 'card') return "Pay with Card";
            if (method === 'atome') return "Pay with Atome";
            if (method === 'spaylater') return "Pay with SPayLater";
            return "Pay with FPX";
        }

        function hideClientError() {
            const box = document.getElementById('clientValidationError');
            if (box) box.classList.add('hidden');
        }

        function showClientError(msg, focusId) {
            const box = document.getElementById('clientValidationError');
            const txt = document.getElementById('clientValidationText');
            if (box && txt) {
                txt.textContent = msg;
                box.classList.remove('hidden');
            }
            if (focusId) {
                const el = document.getElementById(focusId);
                if (el) el.focus();
            }
        }

        function resetBnplButtons() {
            const atomeBtn = document.getElementById('bnplBtn_atome');
            const spayBtn  = document.getElementById('bnplBtn_spaylater');
            if (atomeBtn) atomeBtn.className = "p-4 rounded-xl border-2 text-left transition-all bg-pink-50 border-pink-200";
            if (spayBtn) spayBtn.className   = "p-4 rounded-xl border-2 text-left transition-all bg-orange-50 border-orange-200";
            const atomeChk = document.getElementById('bnplCheck_atome');
            const spayChk  = document.getElementById('bnplCheck_spaylater');
            const atomeInf = document.getElementById('atomeInstalmentInfo');
            if (atomeChk) atomeChk.classList.add('hidden');
            if (spayChk) spayChk.classList.add('hidden');
            if (atomeInf) atomeInf.classList.add('hidden');
        }

        function selectStandardMethod(method) {
            activeStandard = method;
            activeBnpl = null;
            hideClientError();

            const hidden = document.getElementById('selectedPaymentMethod');
            if (hidden) hidden.value = method;

            const cardFpx   = document.getElementById('methodCard_fpx');
            const cardCard  = document.getElementById('methodCard_card');
            const fpxBox    = document.getElementById('fpxDetailsBox');
            const cardBox   = document.getElementById('cardDetailsBox');
            const radioFpx  = document.getElementById('radio_fpx');
            const radioCard = document.getElementById('radio_card');
            const btnText   = document.getElementById('payBtnText');

            if (method === 'fpx') {
                if (radioFpx) radioFpx.checked = true;
                if (radioCard) radioCard.checked = false;
                if (cardFpx) cardFpx.className   = "rounded-xl border-2 border-[#F5D001] bg-[#F5D001]/5 transition-all overflow-hidden";
                if (cardCard) cardCard.className = "rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white transition-all overflow-hidden";
                if (fpxBox) fpxBox.classList.remove('hidden');
                if (cardBox) cardBox.classList.add('hidden');
            } else {
                if (radioCard) radioCard.checked = true;
                if (radioFpx) radioFpx.checked = false;
                if (cardCard) cardCard.className = "rounded-xl border-2 border-[#F5D001] bg-[#F5D001]/5 transition-all overflow-hidden";
                if (cardFpx) cardFpx.className   = "rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white transition-all overflow-hidden";
                if (cardBox) cardBox.classList.remove('hidden');
                if (fpxBox) fpxBox.classList.add('hidden');
            }
            if (btnText) btnText.textContent = getPayButtonLabel();

            resetBnplButtons();
        }

        function toggleBnpl(bnplId) {
            hideClientError();
            if (activeBnpl === bnplId) {
                selectStandardMethod(activeStandard);
                return;
            }

            activeBnpl = bnplId;
            document.getElementById('selectedPaymentMethod').value = bnplId;

            const radioFpx  = document.getElementById('radio_fpx');
            const radioCard = document.getElementById('radio_card');
            if (radioFpx) radioFpx.checked = false;
            if (radioCard) radioCard.checked = false;

            const cardFpx  = document.getElementById('methodCard_fpx');
            const cardCard = document.getElementById('methodCard_card');
            if (cardFpx) cardFpx.className   = "rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white transition-all overflow-hidden";
            if (cardCard) cardCard.className = "rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white transition-all overflow-hidden";

            const fpxBox  = document.getElementById('fpxDetailsBox');
            const cardBox = document.getElementById('cardDetailsBox');
            if (fpxBox) fpxBox.classList.add('hidden');
            if (cardBox) cardBox.classList.add('hidden');

            resetBnplButtons();

            if (bnplId === 'atome') {
                document.getElementById('bnplBtn_atome').className = "p-4 rounded-xl border-2 text-left transition-all border-pink-400 bg-pink-50";
                document.getElementById('bnplCheck_atome').classList.remove('hidden');
                document.getElementById('atomeInstalmentInfo').classList.remove('hidden');
            } else {
                document.getElementById('bnplBtn_spaylater').className = "p-4 rounded-xl border-2 text-left transition-all border-orange-400 bg-orange-50";
                document.getElementById('bnplCheck_spaylater').classList.remove('hidden');
            }
            document.getElementById('payBtnText').textContent = getPayButtonLabel();
        }

        function formatCardNumber(input) {
            const digits = input.value.replace(/[^0-9]/g, '').slice(0, 19);
            input.value = digits.replace(/(.{4})/g, '$1 ').trim();
        }

        function formatCardExpiry(input) {
            const digits = input.value.replace(/[^0-9]/g, '').slice(0, 4);
            input.value = digits.length >= 3 ? digits.slice(0, 2) + '/' + digits.slice(2) : digits;
        }

        function handleCheckoutSubmit(e) {
            if (e) e.preventDefault();
            if (isSubmitting || window.PAYMENT_AMOUNT_VALID === false) {
                return false;
            }

            hideClientError();
            const form = document.getElementById('paymentCheckoutForm');
            const methodEl = document.getElementById('selectedPaymentMethod');
            const method = methodEl ? methodEl.value : 'fpx';

            if (method === 'card') {
                const name = (document.getElementById('cardName').value || '').trim();
                const rawNum = (document.getElementById('cardNumber').value || '').trim();
                const numDigits = rawNum.replace(/[^0-9]/g, '');
                const exp = (document.getElementById('cardExpiry').value || '').trim();
                const cvv = (document.getElementById('cardCvv').value || '').trim();
                const skipEmptyDemoCard = (window.IS_DEMO_MODE === true && name === '' && rawNum === '' && exp === '' && cvv === '');

                if (!skipEmptyDemoCard) {
                    if (name.length < 2) {
                        showClientError('Please enter the cardholder name.', 'cardName');
                        return false;
                    }
                    if (!/^[0-9\s-]+$/.test(rawNum)) {
                        showClientError('Card number may only contain digits, spaces, or hyphens.', 'cardNumber');
                        return false;
                    }
                    if (numDigits.length < 13 || numDigits.length > 19) {
                        showClientError('Please enter a valid card number (13 to 19 digits).', 'cardNumber');
                        return false;
                    }
                    if (!/^(0[1-9]|1[0-2])\/\d{2}$/.test(exp)) {
                        showClientError('Please enter card expiry in MM/YY format.', 'cardExpiry');
                        return false;
                    }
                    const expMonth = parseInt(exp.substring(0, 2), 10);
                    const expYear  = 2000 + parseInt(exp.substring(3, 5), 10);
                    const expYm    = expYear * 100 + expMonth;
                    if (window.CURRENT_MYT_YM && expYm < window.CURRENT_MYT_YM) {
                        showClientError('The card expiry date has already passed.', 'cardExpiry');
                        return false;
                    }
                    if (!/^\d{3,4}$/.test(cvv)) {
                        showClientError('Please enter a valid 3 or 4 digit CVV.', 'cardCvv');
                        return false;
                    }
                }
            }

            isSubmitting = true;
            const btn     = document.getElementById('paySubmitBtn');
            const spinner = document.getElementById('paySpinnerIcon');
            const btnText = document.getElementById('payBtnText');

            if (btn) {
                btn.disabled = true;
                btn.setAttribute('aria-busy', 'true');
            }
            if (spinner) spinner.classList.remove('hidden');
            if (btnText) btnText.textContent = "Processing Payment\u2026";

            window.setTimeout(function() {
                if (form) form.submit();
            }, 150);
            return false;
        }

        function openCancelModal() {
            const modal = document.getElementById('cancelConfirmModal');
            if (modal) modal.classList.remove('hidden');
        }

        function closeCancelModal() {
            const modal = document.getElementById('cancelConfirmModal');
            if (modal) modal.classList.add('hidden');
        }

        document.addEventListener('keydown', function(e) {
            if (e.key === 'Escape') closeCancelModal();
        });

        window.addEventListener('pageshow', function(e) {
            if (e.persisted) {
                isSubmitting = false;
                const btn = document.getElementById('paySubmitBtn');
                const spinner = document.getElementById('paySpinnerIcon');
                const btnText = document.getElementById('payBtnText');
                if (btn) {
                    btn.disabled = (window.PAYMENT_AMOUNT_VALID === false);
                    btn.removeAttribute('aria-busy');
                }
                if (spinner) spinner.classList.add('hidden');
                if (btnText) btnText.textContent = getPayButtonLabel();
            }
        });
    </script>
</body>
</html>