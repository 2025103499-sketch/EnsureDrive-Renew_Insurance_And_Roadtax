<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.text.DecimalFormat, java.time.*, java.time.format.DateTimeFormatter" %>
<%@ page import="com.ensuredrive.util.DBConnection" %>
<%!
    public static class DashApp {
        int renewalId;
        String formattedId = "";
        String customerName = "Customer";
        String customerPhone = "";
        String plateNumber = "—";
        String brand = "";
        String model = "";
        String vehicleYear = "";
        String submittedDate = "—";
        String status = "Pending Review";
        String insuranceType = "";
        double pricePerYear;
        int stage = 1;
    }

    public static class MonthStat {
        String key;
        String label;
        double revenue;
        double profit;
        int transactions;
        Set<String> customerKeys = new HashSet<String>();

        public MonthStat(String key, String label) {
            this.key = key;
            this.label = label;
        }
    }

    public String getAdminStatusBadgeClass(String status) {
        if (status == null) return "bg-amber-100 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase(Locale.US);
        if (s.contains("reject")) return "bg-red-100 text-red-700 border-red-200";
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed") || s.equals("paid")) return "bg-purple-100 text-purple-700 border-purple-200";
        if (s.equals("approved") || s.contains("payment required")) return "bg-blue-100 text-blue-700 border-blue-200";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-100 text-indigo-700 border-indigo-200";
        return "bg-amber-100 text-amber-700 border-amber-200";
    }

    public int getDashboardStage(String status) {
        if (status == null) return 1;
        String s = status.trim().toUpperCase(Locale.US);
        if (s.contains("REJECT")) return -1;
        if (s.contains("RENEWAL COMPLETED") || s.equals("COMPLETED")) return 4;
        if (s.contains("PAYMENT COMPLETED") || s.equals("PAID")) return 3;
        if (s.equals("APPROVED") || s.contains("PAYMENT REQUIRED")) return 2;
        return 1;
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

    public double round2(double val) {
        if (Double.isNaN(val) || Double.isInfinite(val)) return 0.0;
        return Math.round(val * 100.0) / 100.0;
    }

    public String safeStr(String val, String fallback) {
        if (val == null || val.trim().isEmpty()) return fallback;
        return val.trim();
    }

    public String escHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public String escJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("\"", "\\\"")
                  .replace("'", "\\'")
                  .replace("\r", "")
                  .replace("\n", " ")
                  .replace("</", "<\\/");
    }

    public String formatWaPhone(String phone) {
        if (phone == null) return "";
        String digits = phone.replaceAll("[^0-9]", "");
        if (digits.isEmpty()) return "";
        if (digits.startsWith("0")) {
            return "6" + digits;
        }
        if (digits.startsWith("1") && digits.length() >= 9 && digits.length() <= 10) {
            return "60" + digits;
        }
        return digits;
    }

    public LocalDate extractLocalDate(Object rawObj, ZoneId zone) {
        if (rawObj == null) return null;
        try {
            if (rawObj instanceof java.sql.Date) return ((java.sql.Date) rawObj).toLocalDate();
            if (rawObj instanceof java.sql.Timestamp) {
                return ((java.sql.Timestamp) rawObj).toInstant().atZone(zone).toLocalDate();
            }
            if (rawObj instanceof LocalDate) return (LocalDate) rawObj;
            if (rawObj instanceof LocalDateTime) return ((LocalDateTime) rawObj).toLocalDate();
            String txt = rawObj.toString().trim();
            if (txt.length() >= 10) return LocalDate.parse(txt.substring(0, 10));
        } catch (Exception ignored) {}
        return null;
    }
%>
<%
    String ctx = request.getContextPath();
    Object adminObj = session.getAttribute("employee") != null
            ? session.getAttribute("employee")
            : session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(ctx + "/login.jsp?tab=admin");
        return;
    }

    String flashSuccess = (String) session.getAttribute("adminFlashSuccess");
    String flashError   = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashSuccess");
    session.removeAttribute("adminFlashError");
    session.removeAttribute("flashSuccess");
    session.removeAttribute("flashError");

    String detailBaseUrl = (application.getResource("/admin/application-detail.jsp") != null)
            ? ctx + "/admin/application-detail.jsp?id="
            : ctx + "/admin/applications.jsp?id=";

    ZoneId MYT = ZoneId.of("Asia/Kuala_Lumpur");
    YearMonth currentYm = YearMonth.now(MYT);
    DateTimeFormatter shortMonthFmt = DateTimeFormatter.ofPattern("MMM yy", Locale.ENGLISH);
    DecimalFormat df = new DecimalFormat("#,##0.00");
    DecimalFormat intDf = new DecimalFormat("#,##0");

    int totalCustomers = 0;
    int totalPaidTxns = 0;
    double totalRevenueAllTime = 0.0;
    Set<String> allRenewedCustomerKeys = new HashSet<String>();
    List<DashApp> allApps = new ArrayList<DashApp>();
    List<DashApp> activeApps = new ArrayList<DashApp>();

    int pendingCount = 0;
    int approvedCount = 0;
    int paymentCompletedCount = 0;
    int renewalCompletedCount = 0;
    int rejectedCount = 0;

    TreeSet<String> allMonthKeys = new TreeSet<String>();
    Set<String> monthsWithData = new HashSet<String>();
    for (int i = 5; i >= 0; i--) {
        allMonthKeys.add(currentYm.minusMonths(i).toString());
    }
    Map<String, MonthStat> monthMap = new LinkedHashMap<String, MonthStat>();
    for (String mk : allMonthKeys) {
        monthMap.put(mk, new MonthStat(mk, YearMonth.parse(mk).format(shortMonthFmt)));
    }

    String loadError = null;

    try (Connection conn = DBConnection.getConnection()) {
        Set<String> custCols = new HashSet<String>();
        Set<String> renCols  = new HashSet<String>();
        Set<String> vehCols  = new HashSet<String>();
        Set<String> insCols  = new HashSet<String>();
        Set<String> payCols  = new HashSet<String>();

        String metaSql = "SELECT table_name, column_name FROM information_schema.columns " +
                         "WHERE table_schema = current_schema() " +
                         "AND LOWER(table_name) IN ('customer', 'renewal', 'vehicle', 'insurance', 'payment')";
        try (PreparedStatement psMeta = conn.prepareStatement(metaSql);
             ResultSet rsMeta = psMeta.executeQuery()) {
            while (rsMeta.next()) {
                String tbl = rsMeta.getString(1).toUpperCase(Locale.US);
                String col = rsMeta.getString(2).toUpperCase(Locale.US);
                if ("CUSTOMER".equals(tbl)) custCols.add(col);
                else if ("RENEWAL".equals(tbl)) renCols.add(col);
                else if ("VEHICLE".equals(tbl)) vehCols.add(col);
                else if ("INSURANCE".equals(tbl)) insCols.add(col);
                else if ("PAYMENT".equals(tbl)) payCols.add(col);
            }
        }

        // 1. Jumlah pelanggan berdaftar
        if (!custCols.isEmpty()) {
            try (PreparedStatement psC = conn.prepareStatement("SELECT COUNT(*) FROM CUSTOMER");
                 ResultSet rsC = psC.executeQuery()) {
                if (rsC.next()) totalCustomers = rsC.getInt(1);
            }
        }

        // 2. Senarai permohonan renewal terus daripada DB
        if (!renCols.isEmpty() && renCols.contains("RENEWAL_ID")) {
            boolean hasCust = !custCols.isEmpty() && renCols.contains("CUSTOMER_ID") && custCols.contains("CUSTOMER_ID");
            boolean hasVeh  = !vehCols.isEmpty() && renCols.contains("VEHICLE_ID") && vehCols.contains("VEHICLE_ID");
            boolean hasIns  = !insCols.isEmpty() && renCols.contains("INSURANCE_ID") && insCols.contains("INSURANCE_ID");

            String custNameExpr  = (hasCust && custCols.contains("NAME")) ? "c.NAME"
                                 : ((hasCust && custCols.contains("FULL_NAME")) ? "c.FULL_NAME" : "NULL");
            String custPhoneExpr = (hasCust && custCols.contains("PHONE")) ? "c.PHONE"
                                 : ((hasCust && custCols.contains("PHONE_NUMBER")) ? "c.PHONE_NUMBER" : "NULL");

            String plateExpr = (hasVeh && vehCols.contains("PLATE_NUMBER")) ? "v.PLATE_NUMBER" : "NULL";
            String brandExpr = (hasVeh && vehCols.contains("BRAND")) ? "v.BRAND" : "NULL";
            String modelExpr = (hasVeh && vehCols.contains("MODEL")) ? "v.MODEL" : "NULL";
            String yearExpr  = (hasVeh && vehCols.contains("YEAR")) ? "v.YEAR"
                             : ((hasVeh && vehCols.contains("MANUFACTURE_YEAR")) ? "v.MANUFACTURE_YEAR"
                             : ((hasVeh && vehCols.contains("MODEL_YEAR")) ? "v.MODEL_YEAR" : "NULL"));

            String dateExpr  = renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE"
                             : (renCols.contains("CREATED_AT") ? "r.CREATED_AT" : "NULL");
            String statExpr  = renCols.contains("STATUS") ? "COALESCE(r.STATUS, 'Pending Review')" : "'Pending Review'";

            String insTypeExpr = (hasIns && insCols.contains("INSURANCE_TYPE")) ? "i.INSURANCE_TYPE" : "NULL";
            String priceExpr   = (hasIns && insCols.contains("PRICE_PER_YEAR")) ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                               : ((hasIns && insCols.contains("PRICE")) ? "COALESCE(i.PRICE, 0)" : "0");

            StringBuilder appSql = new StringBuilder();
            appSql.append("SELECT r.RENEWAL_ID, ")
                  .append(dateExpr).append(" AS REN_DATE, ")
                  .append(statExpr).append(" AS REN_STATUS, ")
                  .append(custNameExpr).append(" AS CUST_NAME, ")
                  .append(custPhoneExpr).append(" AS CUST_PHONE, ")
                  .append(plateExpr).append(" AS PLATE_NO, ")
                  .append(brandExpr).append(" AS VEH_BRAND, ")
                  .append(modelExpr).append(" AS VEH_MODEL, ")
                  .append(yearExpr).append(" AS VEH_YEAR, ")
                  .append(insTypeExpr).append(" AS INS_TYPE, ")
                  .append(priceExpr).append(" AS PRICE_AMT ")
                  .append("FROM RENEWAL r ");
            if (hasCust) appSql.append("LEFT JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID ");
            if (hasVeh)  appSql.append("LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID ");
            if (hasIns)  appSql.append("LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID ");
            appSql.append("ORDER BY r.RENEWAL_ID DESC");

            try (PreparedStatement psA = conn.prepareStatement(appSql.toString());
                 ResultSet rsA = psA.executeQuery()) {
                while (rsA.next()) {
                    DashApp app = new DashApp();
                    app.renewalId = rsA.getInt("RENEWAL_ID");
                    app.formattedId = String.format(Locale.US, "REN-%03d", Integer.valueOf(app.renewalId));
                    app.status = safeStr(rsA.getString("REN_STATUS"), "Pending Review");
                    app.stage = getDashboardStage(app.status);
                    app.customerName = safeStr(rsA.getString("CUST_NAME"), "Customer");
                    app.customerPhone = safeStr(rsA.getString("CUST_PHONE"), "");
                    app.plateNumber = safeStr(rsA.getString("PLATE_NO"), "—");
                    app.brand = safeStr(rsA.getString("VEH_BRAND"), "");
                    app.model = safeStr(rsA.getString("VEH_MODEL"), "");
                    Object yrObj = rsA.getObject("VEH_YEAR");
                    app.vehicleYear = (yrObj != null && !yrObj.toString().trim().isEmpty() && !"0".equals(yrObj.toString().trim()))
                            ? yrObj.toString().trim() : "";
                    LocalDate subDate = extractLocalDate(rsA.getObject("REN_DATE"), MYT);
                    app.submittedDate = (subDate != null) ? subDate.toString() : "—";
                    app.insuranceType = safeStr(rsA.getString("INS_TYPE"), "");
                    app.pricePerYear = round2(rsA.getDouble("PRICE_AMT"));

                    allApps.add(app);
                    if (app.stage == 1) pendingCount++;
                    else if (app.stage == 2) approvedCount++;
                    else if (app.stage == 3) paymentCompletedCount++;
                    else if (app.stage == 4) renewalCompletedCount++;
                    else if (app.stage == -1) rejectedCount++;

                    if (app.stage >= 1 && app.stage <= 3) {
                        activeApps.add(app);
                    }
                }
            }
        }

        // 3. Hasil, untung bersih (10%) & pelanggan unik renew terus daripada jadual PAYMENT (selari finance.jsp)
        if (!payCols.isEmpty()) {
            boolean hasRenJoin = !renCols.isEmpty() && payCols.contains("RENEWAL_ID") && renCols.contains("RENEWAL_ID");
            boolean payHasCust = payCols.contains("CUSTOMER_ID");
            boolean renHasCust = hasRenJoin && renCols.contains("CUSTOMER_ID");

            String custIdExpr = (payHasCust && renHasCust) ? "COALESCE(p.CUSTOMER_ID, r.CUSTOMER_ID, 0)"
                              : (payHasCust ? "COALESCE(p.CUSTOMER_ID, 0)"
                              : (renHasCust ? "COALESCE(r.CUSTOMER_ID, 0)" : "0"));
            String amtExpr    = payCols.contains("AMOUNT") ? "COALESCE(p.AMOUNT, 0)"
                              : (payCols.contains("TOTAL_AMOUNT") ? "COALESCE(p.TOTAL_AMOUNT, 0)" : "0");
            String dateExpr   = payCols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE"
                              : (payCols.contains("PAID_DATE") ? "p.PAID_DATE"
                              : (hasRenJoin && renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE" : "NULL"));
            String statExpr   = payCols.contains("STATUS") ? "p.STATUS"
                              : (payCols.contains("PAYMENT_STATUS") ? "p.PAYMENT_STATUS" : "'Completed'");
            String payIdExpr  = payCols.contains("PAYMENT_ID") ? "p.PAYMENT_ID" : "0";

            String paySql = "SELECT " + payIdExpr + " AS PAY_ID, " +
                            custIdExpr + " AS CUST_ID, " +
                            amtExpr + " AS PAY_AMT, " +
                            dateExpr + " AS PAY_DATE, " +
                            statExpr + " AS PAY_STATUS " +
                            "FROM PAYMENT p " +
                            (hasRenJoin ? "LEFT JOIN RENEWAL r ON p.RENEWAL_ID = r.RENEWAL_ID" : "");

            try (PreparedStatement psP = conn.prepareStatement(paySql);
                 ResultSet rsP = psP.executeQuery()) {
                while (rsP.next()) {
                    String pStatus = safeStr(rsP.getString("PAY_STATUS"), "Completed");
                    double amt = round2(rsP.getDouble("PAY_AMT"));
                    if (!isValidPaidStatus(pStatus) || amt <= 0) continue;

                    double comm = round2(amt * 0.10);
                    LocalDate pDate = extractLocalDate(rsP.getObject("PAY_DATE"), MYT);
                    YearMonth ym = (pDate != null) ? YearMonth.from(pDate) : currentYm;
                    String mk = ym.toString();

                    int cId = rsP.getInt("CUST_ID");
                    String cKey = (cId > 0) ? "ID:" + cId : "PAY:" + rsP.getInt("PAY_ID");

                    totalPaidTxns++;
                    totalRevenueAllTime = round2(totalRevenueAllTime + amt);
                    allRenewedCustomerKeys.add(cKey);
                    allMonthKeys.add(mk);
                    monthsWithData.add(mk);

                    MonthStat ms = monthMap.get(mk);
                    if (ms == null) {
                        ms = new MonthStat(mk, ym.format(shortMonthFmt));
                        monthMap.put(mk, ms);
                    }
                    ms.revenue = round2(ms.revenue + amt);
                    ms.profit = round2(ms.profit + comm);
                    ms.transactions++;
                    ms.customerKeys.add(cKey);
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        loadError = "Unable to load dashboard data from database. Please check server logs.";
    }

    // Pilih 6 bulan untuk carta (6 bulan terkini; jika kosong tetapi ada rekod lama, ambil 6 bulan terakhir dalam DB)
    List<String> chartKeys = new ArrayList<String>();
    boolean hasDataInRecent6 = false;
    for (int i = 5; i >= 0; i--) {
        String mk = currentYm.minusMonths(i).toString();
        chartKeys.add(mk);
        if (monthsWithData.contains(mk)) hasDataInRecent6 = true;
    }
    if (!hasDataInRecent6 && !monthsWithData.isEmpty()) {
        List<String> ascAll = new ArrayList<String>(allMonthKeys);
        int start = Math.max(0, ascAll.size() - 6);
        chartKeys = ascAll.subList(start, ascAll.size());
    }

    int totalAppsCount = allApps.size();
    String[] statusLabels = {"Pending / Review", "Awaiting Payment", "Payment Completed", "Renewal Completed", "Rejected"};
    int[] statusValues    = {pendingCount, approvedCount, paymentCompletedCount, renewalCompletedCount, rejectedCount};
    String[] statusColors = {"#F59E0B", "#2878C7", "#8B5CF6", "#10B981", "#EF4444"};
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Admin Dashboard - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>

    <style>
        html, body {
            font-family: 'Inter', sans-serif;
            margin: 0;
            padding: 0;
            background-color: #F5F6F8;
            color: #333333;
        }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="dashboard" />
    </jsp:include>

    <main class="flex-1 overflow-y-auto min-w-0">
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Header -->
            <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Admin Dashboard</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Live renewal applications overview &mdash; EnsureDrive Management</p>
                </div>
                <a href="<%= escHtml(ctx) %>/admin/finance.jsp"
                   class="inline-flex items-center gap-2 px-4 py-2.5 bg-[#202124] text-white font-semibold text-xs rounded-xl hover:bg-black transition-all shrink-0">
                    <i data-lucide="bar-chart-3" class="w-4 h-4 text-[#F5D001]"></i>
                    <span>Finance &amp; Audit (RM <%= df.format(totalRevenueAllTime) %>)</span>
                </a>
            </div>

            <!-- Flash & Error Messages -->
            <% if (flashSuccess != null) { %>
                <div class="flex items-center gap-2 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-700 text-sm font-semibold">
                    <i data-lucide="check-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= escHtml(flashSuccess) %></span>
                </div>
            <% } %>
            <% if (flashError != null) { %>
                <div class="flex items-center gap-2 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-700 text-sm font-semibold">
                    <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= escHtml(flashError) %></span>
                </div>
            <% } %>
            <% if (loadError != null) { %>
                <div class="flex items-center gap-2 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-700 text-sm font-semibold">
                    <i data-lucide="alert-triangle" class="w-4 h-4 shrink-0"></i>
                    <span><%= escHtml(loadError) %></span>
                </div>
            <% } %>

            <!-- 5 KPI Stat Cards -->
            <div class="grid grid-cols-2 lg:grid-cols-5 gap-4">
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-blue-100 text-blue-700">
                        <i data-lucide="users" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= intDf.format(totalCustomers) %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Total Customers</div>
                    <div class="text-xs text-[#6B7280] mt-0.5"><%= intDf.format(allRenewedCustomerKeys.size()) %> renewed (paid)</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-amber-100 text-amber-700">
                        <i data-lucide="clock" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= intDf.format(pendingCount) %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Pending Applications</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Awaiting review / quote</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-indigo-100 text-indigo-700">
                        <i data-lucide="credit-card" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= intDf.format(approvedCount) %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Awaiting Payment</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Quoted &amp; approved</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-purple-100 text-purple-700">
                        <i data-lucide="check-circle" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= intDf.format(paymentCompletedCount) %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Payment Completed</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Verify &amp; settle</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5 col-span-2 lg:col-span-1">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-emerald-100 text-emerald-700">
                        <i data-lucide="thumbs-up" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= intDf.format(renewalCompletedCount) %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Renewal Completed</div>
                    <div class="text-xs text-[#6B7280] mt-0.5"><%= intDf.format(totalPaidTxns) %> paid renewal(s)</div>
                </div>
            </div>

            <!-- Analytics Charts Row -->
            <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
                <!-- Left Chart: 6-Month Revenue & Net Profit (10%) from real PAYMENT rows -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm lg:col-span-2 p-5">
                    <div class="flex items-center justify-between gap-2 mb-4 flex-wrap">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                            <i data-lucide="bar-chart-3" class="w-3.5 h-3.5"></i> Monthly Revenue &amp; Net Profit (10%)
                        </h3>
                        <span class="text-[11px] text-[#6B7280] font-medium">
                            Synced with Finance &bull; <%= intDf.format(allRenewedCustomerKeys.size()) %> customer(s) renewed
                        </span>
                    </div>
                    <div class="h-[220px] w-full">
                        <canvas id="revenueProfitChart"></canvas>
                    </div>
                </div>

                <!-- Right Chart: Live Application Status Breakdown -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                            <i data-lucide="pie-chart" class="w-3.5 h-3.5"></i> Application Status
                        </h3>
                        <span class="text-[11px] text-[#6B7280] font-medium"><%= intDf.format(totalAppsCount) %> total</span>
                    </div>
                    <% if (totalAppsCount == 0) { %>
                        <div class="h-[220px] flex flex-col items-center justify-center text-center text-[#6B7280] text-xs">
                            <i data-lucide="inbox" class="w-8 h-8 mb-2 text-[#D1D5DB]"></i>
                            <span>No applications submitted yet.</span>
                        </div>
                    <% } else { %>
                        <div class="h-[150px] w-full flex items-center justify-center">
                            <canvas id="statusPieChart"></canvas>
                        </div>
                        <div class="space-y-2 mt-3">
                            <% for (int i = 0; i < statusLabels.length; i++) {
                                   double pct = (totalAppsCount > 0) ? ((double) statusValues[i] / totalAppsCount) * 100.0 : 0.0;
                            %>
                                <div class="flex items-center justify-between text-xs">
                                    <div class="flex items-center gap-2">
                                        <div class="w-2.5 h-2.5 rounded-full" style="background-color: <%= statusColors[i] %>;"></div>
                                        <span class="text-[#6B7280]"><%= escHtml(statusLabels[i]) %></span>
                                    </div>
                                    <span class="font-bold text-[#333333]">
                                        <%= intDf.format(statusValues[i]) %>
                                        <span class="text-[#9CA3AF] font-normal">(<%= String.format(Locale.US, "%.0f", pct) %>%)</span>
                                    </span>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>
            </div>

            <!-- Active Applications Section -->
            <div>
                <div class="flex items-center justify-between mb-4 flex-wrap gap-2">
                    <h2 class="font-poppins text-lg font-bold text-[#333333]">Active Applications</h2>
                    <span class="text-xs text-[#6B7280]"><%= intDf.format(activeApps.size()) %> application(s) requiring action</span>
                </div>

                <% if (activeApps.isEmpty()) { %>
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm text-center py-12 text-[#6B7280]">
                        <i data-lucide="check-circle" class="w-9 h-9 mx-auto mb-3 text-emerald-400"></i>
                        <p class="font-semibold text-[#333333]">No active applications. All caught up!</p>
                    </div>
                <% } else { %>
                    <div class="grid grid-cols-1 lg:grid-cols-2 xl:grid-cols-3 gap-4">
                        <% for (DashApp app : activeApps) {
                               String badgeCls = getAdminStatusBadgeClass(app.status);
                               String waPhone = formatWaPhone(app.customerPhone);
                               String manageUrl = detailBaseUrl + app.renewalId;
                               String vehName = (app.brand + " " + app.model).trim();
                               if (!app.vehicleYear.isEmpty()) vehName += " (" + app.vehicleYear + ")";
                        %>
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5 flex flex-col justify-between space-y-4 hover:border-[#F5D001] transition-all">
                                <div>
                                    <div class="flex items-center justify-between gap-2 mb-3">
                                        <span class="font-mono text-xs font-bold text-[#333333] bg-[#F5F6F8] px-2.5 py-1 rounded-lg">
                                            <%= escHtml(app.formattedId) %>
                                        </span>
                                        <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold border <%= badgeCls %>">
                                            <%= escHtml(app.status) %>
                                        </span>
                                    </div>

                                    <div class="space-y-1.5">
                                        <div class="flex items-center gap-2 text-sm font-bold text-[#333333]">
                                            <i data-lucide="user" class="w-3.5 h-3.5 text-[#6B7280] shrink-0"></i>
                                            <span class="truncate"><%= escHtml(app.customerName) %></span>
                                        </div>
                                        <div class="flex items-center gap-2 text-xs text-[#6B7280]">
                                            <i data-lucide="car" class="w-3.5 h-3.5 shrink-0"></i>
                                            <span class="font-semibold text-[#333333]"><%= escHtml(app.plateNumber) %></span>
                                            <% if (!vehName.isEmpty()) { %>
                                                <span class="truncate">&middot; <%= escHtml(vehName) %></span>
                                            <% } %>
                                        </div>
                                        <div class="flex items-center gap-2 text-xs text-[#6B7280]">
                                            <i data-lucide="calendar" class="w-3.5 h-3.5 shrink-0"></i>
                                            <span>Submitted: <%= escHtml(app.submittedDate) %></span>
                                        </div>
                                        <% if (app.pricePerYear > 0) { %>
                                            <div class="flex items-center gap-2 text-xs font-semibold text-[#2878C7]">
                                                <i data-lucide="shield" class="w-3.5 h-3.5 shrink-0"></i>
                                                <span>
                                                    <%= escHtml(!app.insuranceType.isEmpty() ? app.insuranceType : "Policy") %> &middot; RM <%= df.format(app.pricePerYear) %>
                                                </span>
                                            </div>
                                        <% } %>
                                    </div>
                                </div>

                                <div class="pt-3 border-t border-[rgba(32,33,36,0.08)] flex items-center gap-2 flex-wrap">
                                    <a href="<%= escHtml(manageUrl) %>"
                                       class="flex-1 inline-flex items-center justify-center gap-1.5 px-3 py-2 bg-[#202124] text-white font-semibold text-xs rounded-xl hover:bg-black transition-colors">
                                        <i data-lucide="eye" class="w-3.5 h-3.5"></i> Manage
                                    </a>

                                    <% if (!waPhone.isEmpty()) { %>
                                        <a href="https://wa.me/<%= escHtml(waPhone) %>" target="_blank" rel="noopener noreferrer"
                                           class="inline-flex items-center justify-center gap-1 px-3 py-2 bg-emerald-100 text-emerald-700 font-semibold text-xs rounded-xl hover:bg-emerald-200 transition-colors"
                                           title="Contact via WhatsApp">
                                            <i data-lucide="message-circle" class="w-3.5 h-3.5"></i> WhatsApp
                                        </a>
                                    <% } %>

                                    <% if (app.stage == 1) { %>
                                        <a href="<%= escHtml(manageUrl) %>"
                                           class="px-3 py-2 bg-[#F5D001] text-[#202124] font-bold text-xs rounded-xl hover:bg-[#E0BD00] transition-colors">
                                            Review &amp; Quote
                                        </a>
                                    <% } else if (app.stage == 3) { %>
                                        <form action="<%= escHtml(ctx) %>/AdminApplicationServlet" method="post" class="inline"
                                              onsubmit="return confirm('Mark <%= escJs(app.formattedId) %> as Renewal Completed? Tip: Use Manage if you still need to upload official certificates or update expiry dates.');">
                                            <input type="hidden" name="action" value="settleRenewal" />
                                            <input type="hidden" name="renewalId" value="<%= app.renewalId %>" />
                                            <input type="hidden" name="redirect" value="/admin/dashboard.jsp" />
                                            <button type="submit"
                                                    class="px-3 py-2 bg-emerald-600 text-white font-bold text-xs rounded-xl hover:bg-emerald-700 transition-colors">
                                                Verify &amp; Complete
                                            </button>
                                        </form>
                                    <% } %>
                                </div>
                            </div>
                        <% } %>
                    </div>
                <% } %>
            </div>

        </div>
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
            const el = document.getElementById('mobileNavDrawer');
            if (el) el.classList.remove('hidden');
        }
        function closeMobileNav() {
            const el = document.getElementById('mobileNavDrawer');
            if (el) el.classList.add('hidden');
        }

        const MONTHLY_STATS = [
            <%
                for (int i = 0; i < chartKeys.size(); i++) {
                    String ck = chartKeys.get(i);
                    MonthStat ms = monthMap.get(ck);
                    String lbl = (ms != null) ? ms.label : YearMonth.parse(ck).format(shortMonthFmt);
                    double rev = (ms != null) ? ms.revenue : 0.0;
                    double prof = (ms != null) ? ms.profit : 0.0;
                    int custCnt = (ms != null) ? ms.customerKeys.size() : 0;
                    int txnCnt = (ms != null) ? ms.transactions : 0;
            %>
                {
                    label: "<%= escJs(lbl) %>",
                    revenue: <%= rev %>,
                    profit: <%= prof %>,
                    customersCount: <%= custCnt %>,
                    transactions: <%= txnCnt %>
                }<%= (i < chartKeys.size() - 1) ? "," : "" %>
            <% } %>
        ];

        const revCanvas = document.getElementById('revenueProfitChart');
        if (revCanvas) {
            const ctxRev = revCanvas.getContext('2d');
            const gradRev = ctxRev.createLinearGradient(0, 0, 0, 220);
            gradRev.addColorStop(0, 'rgba(245, 208, 1, 0.35)');
            gradRev.addColorStop(1, 'rgba(245, 208, 1, 0.0)');

            const gradProf = ctxRev.createLinearGradient(0, 0, 0, 220);
            gradProf.addColorStop(0, 'rgba(32, 33, 36, 0.25)');
            gradProf.addColorStop(1, 'rgba(32, 33, 36, 0.0)');

            new Chart(ctxRev, {
                type: 'line',
                data: {
                    labels: MONTHLY_STATS.map(function(m) { return m.label; }),
                    datasets: [
                        {
                            label: 'Gross Revenue (RM)',
                            data: MONTHLY_STATS.map(function(m) { return m.revenue; }),
                            borderColor: '#F5D001',
                            backgroundColor: gradRev,
                            borderWidth: 2.5,
                            fill: true,
                            tension: 0.35,
                            pointRadius: 3.5
                        },
                        {
                            label: 'Net Profit 10% (RM)',
                            data: MONTHLY_STATS.map(function(m) { return m.profit; }),
                            borderColor: '#202124',
                            backgroundColor: gradProf,
                            borderWidth: 2,
                            fill: true,
                            tension: 0.35,
                            pointRadius: 3.5
                        }
                    ]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    plugins: {
                        legend: {
                            display: true,
                            labels: { boxWidth: 10, font: { size: 11, family: 'Inter' } }
                        },
                        tooltip: {
                            backgroundColor: '#FFFFFF',
                            titleColor: '#333333',
                            bodyColor: '#333333',
                            borderColor: 'rgba(32,33,36,0.12)',
                            borderWidth: 1,
                            cornerRadius: 12,
                            padding: 10,
                            callbacks: {
                                label: function(context) {
                                    const val = Number(context.parsed.y || 0).toLocaleString('en-MY', {
                                        minimumFractionDigits: 2,
                                        maximumFractionDigits: 2
                                    });
                                    return context.dataset.label + ': RM ' + val;
                                },
                                afterBody: function(items) {
                                    if (!items || !items.length) return [];
                                    const st = MONTHLY_STATS[items[0].dataIndex];
                                    return ['', 'Customers renewed: ' + st.customersCount + ' (' + st.transactions + ' renewal(s))'];
                                }
                            }
                        }
                    },
                    scales: {
                        x: {
                            grid: { display: false },
                            ticks: { color: '#6B7280', font: { size: 11 } }
                        },
                        y: {
                            beginAtZero: true,
                            grid: { color: 'rgba(32, 33, 36, 0.06)' },
                            ticks: { color: '#6B7280', font: { size: 11 } }
                        }
                    }
                }
            });
        }

        const pieCanvas = document.getElementById('statusPieChart');
        if (pieCanvas) {
            new Chart(pieCanvas, {
                type: 'doughnut',
                data: {
                    labels: ["Pending / Review", "Awaiting Payment", "Payment Completed", "Renewal Completed", "Rejected"],
                    datasets: [{
                        data: [<%= pendingCount %>, <%= approvedCount %>, <%= paymentCompletedCount %>, <%= renewalCompletedCount %>, <%= rejectedCount %>],
                        backgroundColor: ["#F59E0B", "#2878C7", "#8B5CF6", "#10B981", "#EF4444"],
                        borderWidth: 2,
                        borderColor: '#FFFFFF'
                    }]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    cutout: '62%',
                    plugins: {
                        legend: { display: false }
                    }
                }
            });
        }
    </script>
</body>
</html>