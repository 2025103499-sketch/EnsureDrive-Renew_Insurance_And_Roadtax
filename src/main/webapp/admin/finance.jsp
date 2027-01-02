<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.text.DecimalFormat, java.time.*, java.time.format.DateTimeFormatter" %>
<%@ page import="com.ensuredrive.util.DBConnection" %>
<%!
    public static class TxnRecord {
        int renewalId;
        String formattedRenId;
        String ref;
        int customerId;
        String customerKey;
        String customer;
        String email;
        String phone;
        String plate;
        String vehicle;
        String type;
        String provider;
        String method;
        double amount;
        double commission;
        double payout;
        String date;
        String monthKey;
        String status;
        String renewalStatus;
        boolean isDemo;
    }

    public static class CustomerSummary {
        int customerId;
        String name;
        String email;
        String phone;
        int renewals;
        double totalSpent;
        Set<String> plates = new LinkedHashSet<String>();
        String platesText = "—";
        double sharePct;
        String lastDate = "—";
        String lastMethod = "Online Payment";
        boolean hasDemo;
    }

    public static class PeriodBucket {
        String key;
        String label;
        double revenue;
        double payouts;
        double profit;
        int transactions;
        int customersCount;
        double avgPerCustomer;
        List<TxnRecord> audit = new ArrayList<TxnRecord>();
        Map<String, CustomerSummary> custAgg = new HashMap<String, CustomerSummary>();
        List<CustomerSummary> customers = new ArrayList<CustomerSummary>();

        public PeriodBucket(String key, String label) {
            this.key = key;
            this.label = label;
        }
    }

    public String escapeJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("\"", "\\\"")
                  .replace("'", "\\'")
                  .replace("\r", "")
                  .replace("\n", " ")
                  .replace("</", "<\\/");
    }

    public String escapeHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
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

    public LocalDate extractLocalDate(Object rawObj, ZoneId zone) {
        if (rawObj == null) return null;
        try {
            if (rawObj instanceof java.sql.Date) {
                return ((java.sql.Date) rawObj).toLocalDate();
            }
            if (rawObj instanceof java.sql.Timestamp) {
                return ((java.sql.Timestamp) rawObj).toInstant().atZone(zone).toLocalDate();
            }
            if (rawObj instanceof LocalDate) {
                return (LocalDate) rawObj;
            }
            if (rawObj instanceof LocalDateTime) {
                return ((LocalDateTime) rawObj).toLocalDate();
            }
            String txt = rawObj.toString().trim();
            if (txt.length() >= 10) {
                return LocalDate.parse(txt.substring(0, 10));
            }
        } catch (Exception ignored) {}
        return null;
    }

    public void addTxnToBucket(PeriodBucket bucket, TxnRecord txn) {
        bucket.revenue = round2(bucket.revenue + txn.amount);
        bucket.profit = round2(bucket.profit + txn.commission);
        bucket.payouts = round2(bucket.payouts + txn.payout);
        bucket.transactions += 1;
        bucket.audit.add(txn);

        CustomerSummary cEntry = bucket.custAgg.get(txn.customerKey);
        if (cEntry == null) {
            cEntry = new CustomerSummary();
            cEntry.customerId = txn.customerId;
            cEntry.name = txn.customer;
            cEntry.email = txn.email;
            cEntry.phone = txn.phone;
            cEntry.lastDate = txn.date;
            cEntry.lastMethod = txn.method;
            bucket.custAgg.put(txn.customerKey, cEntry);
        }

        cEntry.renewals += 1;
        cEntry.totalSpent = round2(cEntry.totalSpent + txn.amount);
        if (txn.isDemo) {
            cEntry.hasDemo = true;
        }
        if (txn.plate != null && !txn.plate.isEmpty() && !"—".equals(txn.plate)) {
            cEntry.plates.add(txn.plate);
        }

        String existingDate = safeStr(cEntry.lastDate, "");
        String curDate = safeStr(txn.date, "");
        if (!curDate.isEmpty() && !"—".equals(curDate)
                && (existingDate.isEmpty() || "—".equals(existingDate) || curDate.compareTo(existingDate) >= 0)) {
            cEntry.lastDate = curDate;
            cEntry.lastMethod = txn.method;
        }
    }

    public void finalizeBucket(PeriodBucket bucket) {
        List<CustomerSummary> custList = new ArrayList<CustomerSummary>(bucket.custAgg.values());

        Collections.sort(custList, new Comparator<CustomerSummary>() {
            public int compare(CustomerSummary a, CustomerSummary b) {
                int cmp = Double.compare(b.totalSpent, a.totalSpent);
                if (cmp != 0) return cmp;
                return safeStr(a.name, "").compareToIgnoreCase(safeStr(b.name, ""));
            }
        });

        for (int i = 0; i < custList.size(); i++) {
            CustomerSummary c = custList.get(i);
            c.platesText = c.plates.isEmpty() ? "—" : String.join(", ", c.plates);
            c.sharePct = (bucket.revenue > 0) ? round2((c.totalSpent / bucket.revenue) * 100.0) : 0.0;
        }

        bucket.customers = custList;
        bucket.customersCount = custList.size();
        bucket.avgPerCustomer = (bucket.customersCount > 0) ? round2(bucket.revenue / bucket.customersCount) : 0.0;
    }
%>
<%
    String ctx = request.getContextPath();
    Object adminObj = session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(ctx + "/login.jsp?tab=admin");
        return;
    }

    ZoneId MYT = ZoneId.of("Asia/Kuala_Lumpur");
    YearMonth currentYm = YearMonth.now(MYT);
    DateTimeFormatter monthLabelFmt = DateTimeFormatter.ofPattern("MMM yyyy", Locale.ENGLISH);
    DateTimeFormatter shortMonthFmt = DateTimeFormatter.ofPattern("MMM yy", Locale.ENGLISH);

    DecimalFormat moneyDf = new DecimalFormat("#,##0.00");
    DecimalFormat intDf   = new DecimalFormat("#,##0");
    DecimalFormat pctDf   = new DecimalFormat("0.0");

    String loadError = null;
    int totalRegisteredCustomers = 0;
    int totalApplicantsCount = 0;
    List<TxnRecord> allTxns = new ArrayList<TxnRecord>();
    TreeSet<String> allMonthKeys = new TreeSet<String>();
    Set<String> monthsWithData = new HashSet<String>();

    // Sentiasa wujudkan 6 bulan terkini mengikut tarikh Malaysia
    for (int i = 5; i >= 0; i--) {
        allMonthKeys.add(currentYm.minusMonths(i).toString());
    }

    try (Connection conn = DBConnection.getConnection()) {
        Set<String> payCols  = new HashSet<String>();
        Set<String> renCols  = new HashSet<String>();
        Set<String> custCols = new HashSet<String>();
        Set<String> vehCols  = new HashSet<String>();
        Set<String> insCols  = new HashSet<String>();

        String metaSql = "SELECT table_name, column_name FROM information_schema.columns " +
                         "WHERE table_schema = current_schema() " +
                         "AND LOWER(table_name) IN ('payment', 'renewal', 'customer', 'vehicle', 'insurance')";
        try (PreparedStatement psMeta = conn.prepareStatement(metaSql);
             ResultSet rsMeta = psMeta.executeQuery()) {
            while (rsMeta.next()) {
                String tbl = rsMeta.getString(1).toUpperCase(Locale.US);
                String col = rsMeta.getString(2).toUpperCase(Locale.US);
                if ("PAYMENT".equals(tbl)) payCols.add(col);
                else if ("RENEWAL".equals(tbl)) renCols.add(col);
                else if ("CUSTOMER".equals(tbl)) custCols.add(col);
                else if ("VEHICLE".equals(tbl)) vehCols.add(col);
                else if ("INSURANCE".equals(tbl)) insCols.add(col);
            }
        }

        // Jumlah pelanggan berdaftar
        if (!custCols.isEmpty()) {
            try (PreparedStatement psC = conn.prepareStatement("SELECT COUNT(*) FROM CUSTOMER");
                 ResultSet rsC = psC.executeQuery()) {
                if (rsC.next()) totalRegisteredCustomers = rsC.getInt(1);
            } catch (SQLException ignored) {}
        }

        // Jumlah pelanggan unik yang pernah menghantar permohonan renewal
        if (!renCols.isEmpty() && renCols.contains("CUSTOMER_ID")) {
            try (PreparedStatement psA = conn.prepareStatement("SELECT COUNT(DISTINCT CUSTOMER_ID) FROM RENEWAL WHERE CUSTOMER_ID IS NOT NULL");
                 ResultSet rsA = psA.executeQuery()) {
                if (rsA.next()) totalApplicantsCount = rsA.getInt(1);
            } catch (SQLException ignored) {}
        }

        if (payCols.isEmpty()) {
            loadError = "PAYMENT table was not found in the current database schema.";
        } else {
            boolean hasRenJoin  = !renCols.isEmpty() && payCols.contains("RENEWAL_ID") && renCols.contains("RENEWAL_ID");
            boolean payHasCust  = payCols.contains("CUSTOMER_ID");
            boolean renHasCust  = hasRenJoin && renCols.contains("CUSTOMER_ID");
            boolean hasCustJoin = !custCols.isEmpty() && custCols.contains("CUSTOMER_ID") && (payHasCust || renHasCust);
            boolean hasVehJoin  = hasRenJoin && !vehCols.isEmpty() && renCols.contains("VEHICLE_ID") && vehCols.contains("VEHICLE_ID");
            boolean hasInsJoin  = hasRenJoin && !insCols.isEmpty() && renCols.contains("INSURANCE_ID") && insCols.contains("INSURANCE_ID");

            String payIdExpr   = payCols.contains("PAYMENT_ID") ? "p.PAYMENT_ID" : "0";
            String renIdExpr   = payCols.contains("RENEWAL_ID") ? "COALESCE(p.RENEWAL_ID, 0)" : "0";
            String custIdExpr  = (payHasCust && renHasCust) ? "COALESCE(p.CUSTOMER_ID, r.CUSTOMER_ID, 0)"
                               : (payHasCust ? "COALESCE(p.CUSTOMER_ID, 0)"
                               : (renHasCust ? "COALESCE(r.CUSTOMER_ID, 0)" : "0"));
            String custJoinKey = (payHasCust && renHasCust) ? "COALESCE(p.CUSTOMER_ID, r.CUSTOMER_ID)"
                               : (payHasCust ? "p.CUSTOMER_ID" : "r.CUSTOMER_ID");

            String amtExpr     = payCols.contains("AMOUNT") ? "COALESCE(p.AMOUNT, 0)"
                               : (payCols.contains("TOTAL_AMOUNT") ? "COALESCE(p.TOTAL_AMOUNT, 0)"
                               : (hasInsJoin && insCols.contains("PRICE_PER_YEAR") ? "COALESCE(i.PRICE_PER_YEAR, 0)" : "0"));
            String methExpr    = payCols.contains("PAYMENT_METHOD") ? "p.PAYMENT_METHOD"
                               : (payCols.contains("METHOD") ? "p.METHOD" : "NULL");
            String dateExpr    = payCols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE"
                               : (payCols.contains("PAID_DATE") ? "p.PAID_DATE"
                               : (hasRenJoin && renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE" : "NULL"));
            String statusExpr  = payCols.contains("STATUS") ? "p.STATUS"
                               : (payCols.contains("PAYMENT_STATUS") ? "p.PAYMENT_STATUS" : "'Completed'");
            String refExpr     = payCols.contains("PAYMENT_REF") ? "p.PAYMENT_REF"
                               : (payCols.contains("REFERENCE_NO") ? "p.REFERENCE_NO"
                               : (payCols.contains("TRANSACTION_ID") ? "p.TRANSACTION_ID" : "NULL"));

            String custNameExpr  = (hasCustJoin && custCols.contains("NAME")) ? "c.NAME"
                                 : ((hasCustJoin && custCols.contains("FULL_NAME")) ? "c.FULL_NAME" : "NULL");
            String custEmailExpr = (hasCustJoin && custCols.contains("EMAIL")) ? "c.EMAIL" : "NULL";
            String custPhoneExpr = (hasCustJoin && custCols.contains("PHONE")) ? "c.PHONE"
                                 : ((hasCustJoin && custCols.contains("PHONE_NUMBER")) ? "c.PHONE_NUMBER" : "NULL");

            String plateExpr   = (hasVehJoin && vehCols.contains("PLATE_NUMBER")) ? "v.PLATE_NUMBER" : "NULL";
            String brandExpr   = (hasVehJoin && vehCols.contains("BRAND")) ? "v.BRAND" : "NULL";
            String modelExpr   = (hasVehJoin && vehCols.contains("MODEL")) ? "v.MODEL" : "NULL";

            String insTypeExpr = (hasInsJoin && insCols.contains("INSURANCE_TYPE")) ? "i.INSURANCE_TYPE" : "NULL";
            String covTypeExpr = (hasInsJoin && insCols.contains("COVERAGE_TYPE")) ? "i.COVERAGE_TYPE" : "NULL";
            String periodExpr  = (hasInsJoin && insCols.contains("POLICY_PERIOD")) ? "i.POLICY_PERIOD" : "NULL";
            String renStatExpr = (hasRenJoin && renCols.contains("STATUS")) ? "r.STATUS" : "NULL";

            String orderDate   = payCols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE DESC NULLS LAST"
                               : (payCols.contains("PAID_DATE") ? "p.PAID_DATE DESC NULLS LAST"
                               : (hasRenJoin && renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE DESC NULLS LAST" : "1 DESC"));
            String orderTie    = payCols.contains("PAYMENT_ID") ? "p.PAYMENT_ID DESC"
                               : (payCols.contains("RENEWAL_ID") ? "p.RENEWAL_ID DESC" : "1 DESC");

            StringBuilder sql = new StringBuilder();
            sql.append("SELECT ")
               .append(payIdExpr).append(" AS PAY_ID, ")
               .append(renIdExpr).append(" AS REN_ID, ")
               .append(custIdExpr).append(" AS CUST_ID, ")
               .append(amtExpr).append(" AS PAY_AMT, ")
               .append(methExpr).append(" AS PAY_METHOD, ")
               .append(dateExpr).append(" AS PAY_DATE, ")
               .append(statusExpr).append(" AS PAY_STATUS, ")
               .append(refExpr).append(" AS PAY_REF, ")
               .append(custNameExpr).append(" AS CUST_NAME, ")
               .append(custEmailExpr).append(" AS CUST_EMAIL, ")
               .append(custPhoneExpr).append(" AS CUST_PHONE, ")
               .append(plateExpr).append(" AS PLATE_NO, ")
               .append(brandExpr).append(" AS VEH_BRAND, ")
               .append(modelExpr).append(" AS VEH_MODEL, ")
               .append(insTypeExpr).append(" AS INS_TYPE, ")
               .append(covTypeExpr).append(" AS COV_TYPE, ")
               .append(periodExpr).append(" AS POLICY_PERIOD, ")
               .append(renStatExpr).append(" AS REN_STATUS ")
               .append("FROM PAYMENT p ");

            if (hasRenJoin)  sql.append("LEFT JOIN RENEWAL r ON p.RENEWAL_ID = r.RENEWAL_ID ");
            if (hasCustJoin) sql.append("LEFT JOIN CUSTOMER c ON ").append(custJoinKey).append(" = c.CUSTOMER_ID ");
            if (hasVehJoin)  sql.append("LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID ");
            if (hasInsJoin)  sql.append("LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID ");

            sql.append("ORDER BY ").append(orderDate).append(", ").append(orderTie);

            try (PreparedStatement ps = conn.prepareStatement(sql.toString());
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String payStatus = safeStr(rs.getString("PAY_STATUS"), "Completed");
                    if (!isValidPaidStatus(payStatus)) {
                        continue;
                    }

                    double amount = round2(rs.getDouble("PAY_AMT"));
                    if (amount <= 0) {
                        continue;
                    }

                    int renId = rs.getInt("REN_ID");
                    int custId = rs.getInt("CUST_ID");
                    String formattedRenId = renId > 0
                            ? String.format(Locale.US, "REN-%03d", Integer.valueOf(renId))
                            : "PAY-" + rs.getInt("PAY_ID");
                    String rawRef = safeStr(rs.getString("PAY_REF"), "");
                    String displayRef = !rawRef.isEmpty() ? rawRef : formattedRenId;
                    String method = safeStr(rs.getString("PAY_METHOD"), "Online Payment");

                    boolean isDemo = displayRef.toUpperCase(Locale.US).startsWith("DEMO-")
                                  || method.toUpperCase(Locale.US).contains("[DEMO]");

                    LocalDate paidDate = extractLocalDate(rs.getObject("PAY_DATE"), MYT);
                    YearMonth ym = (paidDate != null) ? YearMonth.from(paidDate) : currentYm;
                    String monthKey = ym.toString();
                    String dateText = (paidDate != null) ? paidDate.toString() : "—";

                    String custName = safeStr(rs.getString("CUST_NAME"), custId > 0 ? "Customer #" + custId : "Unknown Customer");
                    String custEmail = safeStr(rs.getString("CUST_EMAIL"), "");
                    String custPhone = safeStr(rs.getString("CUST_PHONE"), "");
                    String custKey = custId > 0 ? "ID:" + custId : "NAME:" + custName.toLowerCase(Locale.US);

                    String plate = safeStr(rs.getString("PLATE_NO"), "—");
                    String brand = safeStr(rs.getString("VEH_BRAND"), "");
                    String model = safeStr(rs.getString("VEH_MODEL"), "");
                    String vehName = (brand + " " + model).trim();

                    String insType = safeStr(rs.getString("INS_TYPE"), "—");
                    String covType = safeStr(rs.getString("COV_TYPE"), "Insurance & Road Tax Renewal");
                    String period  = safeStr(rs.getString("POLICY_PERIOD"), "");
                    String planDisplay = covType + (!period.isEmpty() ? " (" + period + ")" : "");
                    String renStatus = safeStr(rs.getString("REN_STATUS"), "");

                    double commission = round2(amount * 0.10);
                    double payout = round2(amount - commission);

                    TxnRecord txn = new TxnRecord();
                    txn.renewalId = renId;
                    txn.formattedRenId = formattedRenId;
                    txn.ref = displayRef;
                    txn.customerId = custId;
                    txn.customerKey = custKey;
                    txn.customer = custName;
                    txn.email = custEmail;
                    txn.phone = custPhone;
                    txn.plate = plate;
                    txn.vehicle = vehName;
                    txn.type = planDisplay;
                    txn.provider = insType;
                    txn.method = method;
                    txn.amount = amount;
                    txn.commission = commission;
                    txn.payout = payout;
                    txn.date = dateText;
                    txn.monthKey = monthKey;
                    txn.status = payStatus;
                    txn.renewalStatus = renStatus;
                    txn.isDemo = isDemo;

                    allTxns.add(txn);
                    allMonthKeys.add(monthKey);
                    monthsWithData.add(monthKey);
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        loadError = "Unable to load finance records from database. Please check server logs.";
    }

    // Sediakan bucket ALL dan bucket setiap bulan (kronologi menaik untuk carta)
    PeriodBucket allBucket = new PeriodBucket("ALL", "All Months");
    Map<String, PeriodBucket> monthBuckets = new LinkedHashMap<String, PeriodBucket>();
    for (String mk : allMonthKeys) {
        YearMonth ym = YearMonth.parse(mk);
        monthBuckets.put(mk, new PeriodBucket(mk, ym.format(monthLabelFmt)));
    }

    for (int i = 0; i < allTxns.size(); i++) {
        TxnRecord txn = allTxns.get(i);
        addTxnToBucket(allBucket, txn);
        PeriodBucket mb = monthBuckets.get(txn.monthKey);
        if (mb != null) {
            addTxnToBucket(mb, txn);
        }
    }

    finalizeBucket(allBucket);
    for (PeriodBucket mb : monthBuckets.values()) {
        finalizeBucket(mb);
    }

    // Gabung semua bucket dalam satu map pilihan (ALL + bulan terkini dahulu untuk dropdown)
    Map<String, PeriodBucket> dropdownBuckets = new LinkedHashMap<String, PeriodBucket>();
    dropdownBuckets.put("ALL", allBucket);
    List<String> descMonthKeys = new ArrayList<String>(allMonthKeys);
    Collections.reverse(descMonthKeys);
    for (String mk : descMonthKeys) {
        dropdownBuckets.put(mk, monthBuckets.get(mk));
    }

    // Tentukan tempoh lalai
    String currentKey = currentYm.toString();
    String paramMonth = request.getParameter("month");
    String defaultKey;
    if (paramMonth != null && dropdownBuckets.containsKey(paramMonth.trim())) {
        defaultKey = paramMonth.trim();
    } else if (monthsWithData.contains(currentKey)) {
        defaultKey = currentKey;
    } else if (!monthsWithData.isEmpty()) {
        String latestWithData = null;
        for (String mk : descMonthKeys) {
            if (monthsWithData.contains(mk)) {
                latestWithData = mk;
                break;
            }
        }
        defaultKey = (latestWithData != null) ? latestWithData : currentKey;
    } else {
        defaultKey = currentKey;
    }

    // Pilih 6 bulan untuk carta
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

    PeriodBucket initBucket = dropdownBuckets.get(defaultKey);
    double initMargin = (initBucket.revenue > 0) ? (initBucket.profit / initBucket.revenue) * 100.0 : 0.0;
    double initCustSharePct = (totalRegisteredCustomers > 0)
            ? ((double) initBucket.customersCount / totalRegisteredCustomers) * 100.0 : 0.0;
    double allTimeConvPct = (totalRegisteredCustomers > 0)
            ? ((double) allBucket.customersCount / totalRegisteredCustomers) * 100.0 : 0.0;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Finance &amp; Audit - EnsureDrive</title>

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

        @media print {
            #desktopSidebar, #mobileNavDrawer, header, .no-print {
                display: none !important;
            }
            html, body, main {
                overflow: visible !important;
                height: auto !important;
                display: block !important;
                background: #FFFFFF !important;
            }
            .shadow-sm { box-shadow: none !important; }
            .overflow-x-auto { overflow: visible !important; }
        }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="finance" />
    </jsp:include>

    <main class="flex-1 overflow-y-auto min-w-0">
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Header & Period Filter -->
            <div class="flex items-center justify-between flex-wrap gap-4">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Finance &amp; Audit</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Live database P&amp;L, customer renewal insights &amp; payment audit trail</p>
                </div>
                <div class="flex items-center gap-2.5 flex-wrap no-print">
                    <select id="selectedMonthSelect" onchange="handlePeriodChange(this.value)"
                            class="px-4 py-2.5 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm font-semibold focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                        <% for (Map.Entry<String, PeriodBucket> entry : dropdownBuckets.entrySet()) {
                               String key = entry.getKey();
                               PeriodBucket b = entry.getValue();
                               String optText = b.label;
                               if (b.transactions > 0 && !"ALL".equals(key)) optText += " (" + b.transactions + ")";
                        %>
                            <option value="<%= escapeHtml(key) %>" <%= defaultKey.equals(key) ? "selected" : "" %>>
                                <%= escapeHtml(optText) %>
                            </option>
                        <% } %>
                    </select>
                    <button type="button" onclick="window.print()"
                            class="flex items-center gap-2 px-4 py-2.5 bg-white border border-[rgba(32,33,36,0.12)] text-[#333333] font-semibold text-sm rounded-xl hover:bg-[#F5F6F8] transition-all">
                        <i data-lucide="printer" class="w-[15px] h-[15px]"></i> Print
                    </button>
                    <button type="button" onclick="downloadReport()"
                            class="flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-all">
                        <i data-lucide="download" class="w-[15px] h-[15px]"></i> Export CSV
                    </button>
                </div>
            </div>

            <% if (loadError != null) { %>
                <div class="p-4 bg-red-50 border border-red-200 rounded-2xl flex items-center gap-3">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0"></i>
                    <p class="text-sm text-red-700"><%= escapeHtml(loadError) %></p>
                </div>
            <% } %>

            <!-- Dynamic Report Alert Banner -->
            <div id="reportErrorBanner" class="hidden p-4 bg-amber-50 border border-amber-200 rounded-2xl flex items-center gap-3 no-print">
                <i data-lucide="alert-triangle" class="w-4 h-4 text-amber-600 shrink-0"></i>
                <p id="reportErrorText" class="text-sm text-amber-800"></p>
            </div>

            <!-- All-Time Customer Renewal Snapshot Banner -->
            <div class="bg-[#202124] text-white rounded-2xl p-4 sm:p-5 flex flex-col lg:flex-row lg:items-center lg:justify-between gap-4 shadow-sm">
                <div class="flex items-start gap-3">
                    <div class="w-10 h-10 rounded-xl bg-[#F5D001] text-[#202124] flex items-center justify-center shrink-0">
                        <i data-lucide="users" class="w-5 h-5"></i>
                    </div>
                    <div>
                        <div class="text-[11px] font-bold uppercase tracking-wider text-[#F5D001]">All-Time Database Snapshot</div>
                        <div class="text-sm text-white/90 mt-0.5">
                            <strong class="text-white"><%= intDf.format(allBucket.customersCount) %></strong> unique customer(s) completed renewals
                            <% if (totalRegisteredCustomers > 0) { %>
                                out of <strong class="text-white"><%= intDf.format(totalRegisteredCustomers) %></strong> registered
                                (<span class="text-[#F5D001] font-semibold"><%= pctDf.format(allTimeConvPct) %>%</span> renewal rate)
                            <% } %>
                            <% if (totalApplicantsCount > allBucket.customersCount) { %>
                                &bull; <span class="text-white/75"><%= intDf.format(totalApplicantsCount) %> submitted applications</span>
                            <% } %>
                        </div>
                    </div>
                </div>
                <div class="flex flex-wrap gap-3 sm:gap-5 border-t lg:border-t-0 lg:border-l border-white/15 pt-3 lg:pt-0 lg:pl-5 text-xs">
                    <div>
                        <span class="block text-white/60 uppercase text-[10px] font-semibold">Total Paid Renewals</span>
                        <span class="font-poppins text-base font-bold text-white"><%= intDf.format(allBucket.transactions) %></span>
                    </div>
                    <div>
                        <span class="block text-white/60 uppercase text-[10px] font-semibold">Total Collected</span>
                        <span class="font-poppins text-base font-bold text-[#F5D001]">RM <%= moneyDf.format(allBucket.revenue) %></span>
                    </div>
                </div>
            </div>

            <!-- 5 KPI Stat Cards -->
            <div class="grid grid-cols-2 lg:grid-cols-5 gap-4">
                <!-- Customers Renewed (Main Focus) -->
                <div class="bg-white border-2 border-[#F5D001] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Customers Renewed</span>
                        <div class="w-8 h-8 rounded-xl bg-[#F5D001]/25 text-[#202124] flex items-center justify-center">
                            <i data-lucide="user-check" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statCustomersValue" class="font-poppins text-2xl font-bold text-[#202124]">
                        <%= intDf.format(initBucket.customersCount) %>
                    </div>
                    <div id="statCustomersSub" class="text-xs text-[#6B7280] font-medium mt-1">
                        <% if (totalRegisteredCustomers > 0) { %>
                            <%= pctDf.format(initCustSharePct) %>% of <%= intDf.format(totalRegisteredCustomers) %> registered
                        <% } else { %>
                            Avg RM <%= moneyDf.format(initBucket.avgPerCustomer) %> / customer
                        <% } %>
                    </div>
                </div>

                <!-- Gross Revenue -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Gross Revenue</span>
                        <div class="w-8 h-8 rounded-xl bg-emerald-100 text-emerald-700 flex items-center justify-center">
                            <i data-lucide="trending-up" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statRevenueValue" class="font-poppins text-xl sm:text-2xl font-bold text-[#333333]">
                        RM <%= moneyDf.format(initBucket.revenue) %>
                    </div>
                    <div id="statRevenueSub" class="text-xs text-emerald-600 font-medium mt-1">
                        <%= escapeHtml(initBucket.label) %>
                    </div>
                </div>

                <!-- Total Payouts -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Payouts (90%)</span>
                        <div class="w-8 h-8 rounded-xl bg-red-100 text-red-600 flex items-center justify-center">
                            <i data-lucide="package" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statPayoutsValue" class="font-poppins text-xl sm:text-2xl font-bold text-[#333333]">
                        RM <%= moneyDf.format(initBucket.payouts) %>
                    </div>
                    <div class="text-xs text-[#6B7280] mt-1">Insurer &amp; JPJ (est.)</div>
                </div>

                <!-- Net Profit -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Net Profit (10%)</span>
                        <div class="w-8 h-8 rounded-xl bg-amber-100 text-amber-700 flex items-center justify-center">
                            <i data-lucide="dollar-sign" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statProfitValue" class="font-poppins text-xl sm:text-2xl font-bold text-[#333333]">
                        RM <%= moneyDf.format(initBucket.profit) %>
                    </div>
                    <div id="statProfitSub" class="text-xs text-emerald-600 font-medium mt-1">
                        <%= pctDf.format(initMargin) %>% margin
                    </div>
                </div>

                <!-- Completed Renewals / Transactions -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5 col-span-2 lg:col-span-1">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Paid Renewals</span>
                        <div class="w-8 h-8 rounded-xl bg-blue-100 text-blue-700 flex items-center justify-center">
                            <i data-lucide="activity" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statTxnValue" class="font-poppins text-2xl font-bold text-[#333333]">
                        <%= intDf.format(initBucket.transactions) %>
                    </div>
                    <div id="statTxnSub" class="text-xs text-[#6B7280] mt-1">
                        Avg RM <%= moneyDf.format(initBucket.avgPerCustomer) %> / customer
                    </div>
                </div>
            </div>

            <!-- Charts Row: 6-Month P&L + Customer Renewal Trend -->
            <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
                <div class="lg:col-span-2 bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-4">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                            <i data-lucide="bar-chart-3" class="w-3.5 h-3.5"></i> 6-Month P&amp;L Overview
                        </h3>
                        <span class="text-[11px] text-[#6B7280] font-medium">Real DB payments</span>
                    </div>
                    <div class="w-full h-[240px]">
                        <canvas id="pnlBarChart"></canvas>
                    </div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-4">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                            <i data-lucide="users" class="w-3.5 h-3.5"></i> Customers Renewed
                        </h3>
                        <span class="text-[11px] text-[#6B7280] font-medium">Monthly trend</span>
                    </div>
                    <div class="w-full h-[240px]">
                        <canvas id="customerTrendChart"></canvas>
                    </div>
                </div>
            </div>

            <!-- Customer Renewal Breakdown Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                <div class="flex items-center justify-between mb-4 flex-wrap gap-2">
                    <div>
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                            <i data-lucide="user-check" class="w-3.5 h-3.5"></i>
                            <span>Customer Renewal Breakdown &mdash; <span id="customerPeriodHeading"><%= escapeHtml(initBucket.label) %></span></span>
                        </h3>
                        <p class="text-xs text-[#6B7280] mt-0.5">Unique customers who completed renewal payment, ranked by total contribution</p>
                    </div>
                    <span id="customerCountBadge" class="px-3 py-1 rounded-full text-xs font-bold bg-[#F5D001]/25 text-[#202124]">
                        <%= intDf.format(initBucket.customersCount) %> customer(s)
                    </span>
                </div>

                <div id="customerEmptyState" class="<%= initBucket.customers.isEmpty() ? "" : "hidden" %> text-center py-8">
                    <div class="w-12 h-12 bg-[#ECEDEF] rounded-full flex items-center justify-center mx-auto mb-2.5">
                        <i data-lucide="users" class="w-5 h-5 text-[#6B7280]"></i>
                    </div>
                    <p class="text-[#6B7280] text-sm">No customers renewed during this period.</p>
                </div>

                <div id="customerTableWrapper" class="<%= initBucket.customers.isEmpty() ? "hidden" : "" %> overflow-x-auto">
                    <table class="w-full text-sm">
                        <thead>
                            <tr class="border-b border-[rgba(32,33,36,0.08)]">
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4">Customer</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Contact</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Vehicles</th>
                                <th class="text-center pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Renewals</th>
                                <th class="text-right pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Total Paid</th>
                                <th class="text-right pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Share</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider whitespace-nowrap">Last Payment</th>
                            </tr>
                        </thead>
                        <tbody id="customerTableBody" class="divide-y divide-[rgba(32,33,36,0.05)]">
                            <% for (CustomerSummary c : initBucket.customers) {
                                   String cEmail = safeStr(c.email, "");
                                   String cPhone = safeStr(c.phone, "");
                                   String contactText = !cEmail.isEmpty() ? cEmail : (!cPhone.isEmpty() ? cPhone : "—");
                            %>
                                <tr class="hover:bg-[#F5F6F8]/60">
                                    <td class="py-3 pr-4 font-semibold text-[#202124]">
                                        <%= escapeHtml(c.name) %>
                                        <% if (c.hasDemo) { %>
                                            <span class="ml-1.5 px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[10px] font-bold">DEMO</span>
                                        <% } %>
                                    </td>
                                    <td class="py-3 pr-4 text-xs text-[#6B7280]">
                                        <%= escapeHtml(contactText) %>
                                        <% if (!cEmail.isEmpty() && !cPhone.isEmpty()) { %>
                                            <div class="text-[11px] text-[#9CA3AF]"><%= escapeHtml(cPhone) %></div>
                                        <% } %>
                                    </td>
                                    <td class="py-3 pr-4 font-mono text-xs text-[#333333]"><%= escapeHtml(c.platesText) %></td>
                                    <td class="py-3 pr-4 text-center">
                                        <span class="px-2.5 py-0.5 rounded-full bg-blue-50 text-blue-700 border border-blue-200 text-xs font-bold">
                                            <%= c.renewals %>
                                        </span>
                                    </td>
                                    <td class="py-3 pr-4 text-right font-bold text-emerald-700 whitespace-nowrap">RM <%= moneyDf.format(c.totalSpent) %></td>
                                    <td class="py-3 pr-4 text-right whitespace-nowrap">
                                        <div class="inline-flex items-center gap-2">
                                            <div class="w-14 h-1.5 bg-[#E5E7EB] rounded-full overflow-hidden hidden sm:block">
                                                <div class="h-full bg-[#F5D001]" style="width: <%= Math.min(100.0, c.sharePct) %>%;"></div>
                                            </div>
                                            <span class="text-xs font-semibold text-[#333333]"><%= pctDf.format(c.sharePct) %>%</span>
                                        </div>
                                    </td>
                                    <td class="py-3 text-xs text-[#6B7280]">
                                        <div><%= escapeHtml(c.lastDate) %></div>
                                        <div class="text-[11px] text-[#9CA3AF] max-w-[180px] truncate"><%= escapeHtml(c.lastMethod) %></div>
                                    </td>
                                </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>

            <!-- Audit Trail Table Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                <div class="flex items-center justify-between mb-4 flex-wrap gap-3">
                    <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                        <i data-lucide="file-text" class="w-3.5 h-3.5"></i>
                        <span>Payment Audit Trail &mdash; <span id="auditMonthHeading"><%= escapeHtml(initBucket.label) %></span></span>
                    </h3>
                    <div class="flex items-center gap-2 flex-wrap no-print">
                        <div class="relative">
                            <i data-lucide="search" class="w-3.5 h-3.5 text-[#6B7280] absolute left-3 top-1/2 -translate-y-1/2"></i>
                            <input type="text" id="auditSearchInput" oninput="renderAuditTable()"
                                   placeholder="Search customer, plate, ref..."
                                   class="pl-8 pr-3 py-1.5 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-lg text-xs focus:outline-none focus:ring-2 focus:ring-[#2878C7] w-56" />
                        </div>
                        <button type="button" onclick="downloadReport()"
                                class="flex items-center gap-1.5 text-xs font-semibold text-[#333333] bg-[#F5D001]/25 hover:bg-[#F5D001]/45 px-3 py-1.5 rounded-lg transition-all">
                            <i data-lucide="download" class="w-3 h-3"></i> Export CSV
                        </button>
                    </div>
                </div>

                <div id="auditEmptyState" class="<%= initBucket.audit.isEmpty() ? "" : "hidden" %> text-center py-10">
                    <div class="w-14 h-14 bg-[#ECEDEF] rounded-full flex items-center justify-center mx-auto mb-3">
                        <i data-lucide="file-text" class="w-6 h-6 text-[#6B7280]"></i>
                    </div>
                    <p id="auditEmptyText" class="text-[#6B7280] text-sm">No payment records found for the selected period.</p>
                </div>

                <div id="auditTableWrapper" class="<%= initBucket.audit.isEmpty() ? "hidden" : "" %> overflow-x-auto">
                    <table class="w-full text-sm">
                        <thead>
                            <tr class="border-b border-[rgba(32,33,36,0.08)]">
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Reference</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Customer</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Vehicle &amp; Plan</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Provider</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Method</th>
                                <th class="text-right pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Amount</th>
                                <th class="text-right pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Commission (10%)</th>
                                <th class="text-right pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Payout (90%)</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Date</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider whitespace-nowrap">Status</th>
                            </tr>
                        </thead>
                        <tbody id="auditTableBody" class="divide-y divide-[rgba(32,33,36,0.05)]">
                            <%
                                double totalAmt  = 0;
                                double totalComm = 0;
                                double totalPay  = 0;
                                for (TxnRecord t : initBucket.audit) {
                                    totalAmt  += t.amount;
                                    totalComm += t.commission;
                                    totalPay  += t.payout;
                            %>
                                <tr class="hover:bg-[#F5F6F8]/60">
                                    <td class="py-3 pr-4 font-mono text-xs text-[#333333] whitespace-nowrap">
                                        <% if (t.renewalId > 0) { %>
                                            <a href="<%= ctx %>/admin/application-detail.jsp?id=<%= t.renewalId %>" class="hover:text-[#2878C7] hover:underline font-semibold">
                                                <%= escapeHtml(t.ref) %>
                                            </a>
                                        <% } else { %>
                                            <%= escapeHtml(t.ref) %>
                                        <% } %>
                                        <% if (t.isDemo) { %>
                                            <div class="mt-0.5"><span class="inline-block px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[10px] font-sans font-bold">DEMO</span></div>
                                        <% } %>
                                    </td>
                                    <td class="py-3 pr-4">
                                        <div class="font-semibold text-[#202124]"><%= escapeHtml(t.customer) %></div>
                                        <% if (!safeStr(t.email, "").isEmpty()) { %>
                                            <div class="text-[11px] text-[#6B7280]"><%= escapeHtml(t.email) %></div>
                                        <% } %>
                                    </td>
                                    <td class="py-3 pr-4 text-xs text-[#6B7280]">
                                        <div class="font-mono font-bold text-[#333333]"><%= escapeHtml(t.plate) %></div>
                                        <div class="max-w-[180px] truncate"><%= escapeHtml(t.type) %></div>
                                    </td>
                                    <td class="py-3 pr-4 text-xs text-[#6B7280] whitespace-nowrap"><%= escapeHtml(t.provider) %></td>
                                    <td class="py-3 pr-4 text-xs text-[#374151] max-w-[190px]"><%= escapeHtml(t.method) %></td>
                                    <td class="py-3 pr-4 text-right font-semibold text-emerald-700 whitespace-nowrap">RM <%= moneyDf.format(t.amount) %></td>
                                    <td class="py-3 pr-4 text-right text-[#2878C7] font-semibold whitespace-nowrap">RM <%= moneyDf.format(t.commission) %></td>
                                    <td class="py-3 pr-4 text-right font-bold text-[#333333] whitespace-nowrap">RM <%= moneyDf.format(t.payout) %></td>
                                    <td class="py-3 pr-4 text-xs text-[#6B7280] whitespace-nowrap"><%= escapeHtml(t.date) %></td>
                                    <td class="py-3 whitespace-nowrap">
                                        <span class="px-2 py-0.5 bg-emerald-100 text-emerald-700 text-xs font-semibold rounded-full border border-emerald-200">
                                            <%= escapeHtml(t.status) %>
                                        </span>
                                    </td>
                                </tr>
                            <% } %>
                            <tr class="bg-[#F5D001]/15 font-bold">
                                <td colspan="5" class="py-3 pr-4">Period Total (<%= initBucket.audit.size() %> transaction(s))</td>
                                <td class="py-3 pr-4 text-right text-emerald-700 whitespace-nowrap">RM <%= moneyDf.format(totalAmt) %></td>
                                <td class="py-3 pr-4 text-right text-[#2878C7] whitespace-nowrap">RM <%= moneyDf.format(totalComm) %></td>
                                <td class="py-3 pr-4 text-right whitespace-nowrap">RM <%= moneyDf.format(totalPay) %></td>
                                <td colspan="2"></td>
                            </tr>
                        </tbody>
                    </table>
                </div>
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
                labels.forEach(el => el.classList.add('hidden'));
                if (iconClose) iconClose.classList.add('hidden');
                if (iconOpen) iconOpen.classList.remove('hidden');
            } else {
                sb.classList.remove('w-16'); sb.classList.add('w-60');
                labels.forEach(el => el.classList.remove('hidden'));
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

        const CTX = "<%= escapeJs(ctx) %>";
        const TOTAL_REGISTERED_CUSTOMERS = <%= totalRegisteredCustomers %>;

        const CHART_SERIES = [
            <%
                for (int i = 0; i < chartKeys.size(); i++) {
                    String ck = chartKeys.get(i);
                    YearMonth cYm = YearMonth.parse(ck);
                    PeriodBucket cb = monthBuckets.get(ck);
                    double cRev  = cb != null ? cb.revenue : 0.0;
                    double cPay  = cb != null ? cb.payouts : 0.0;
                    double cProf = cb != null ? cb.profit : 0.0;
                    int cCust    = cb != null ? cb.customersCount : 0;
                    int cTxn     = cb != null ? cb.transactions : 0;
            %>
                {
                    key: "<%= escapeJs(ck) %>",
                    label: "<%= escapeJs(cYm.format(shortMonthFmt)) %>",
                    revenue: <%= cRev %>,
                    payouts: <%= cPay %>,
                    profit: <%= cProf %>,
                    customersCount: <%= cCust %>,
                    transactions: <%= cTxn %>
                }<%= (i < chartKeys.size() - 1) ? "," : "" %>
            <% } %>
        ];

        const FINANCE_DATA = {
            <%
                int bIdx = 0;
                for (Map.Entry<String, PeriodBucket> entry : dropdownBuckets.entrySet()) {
                    PeriodBucket b = entry.getValue();
            %>
                "<%= escapeJs(entry.getKey()) %>": {
                    key: "<%= escapeJs(b.key) %>",
                    label: "<%= escapeJs(b.label) %>",
                    revenue: <%= b.revenue %>,
                    payouts: <%= b.payouts %>,
                    profit: <%= b.profit %>,
                    transactions: <%= b.transactions %>,
                    customersCount: <%= b.customersCount %>,
                    avgPerCustomer: <%= b.avgPerCustomer %>,
                    customers: [
                        <% for (int ci = 0; ci < b.customers.size(); ci++) {
                               CustomerSummary c = b.customers.get(ci);
                        %>
                            {
                                name: "<%= escapeJs(c.name) %>",
                                email: "<%= escapeJs(c.email) %>",
                                phone: "<%= escapeJs(c.phone) %>",
                                platesText: "<%= escapeJs(c.platesText) %>",
                                renewals: <%= c.renewals %>,
                                totalSpent: <%= c.totalSpent %>,
                                sharePct: <%= c.sharePct %>,
                                lastDate: "<%= escapeJs(c.lastDate) %>",
                                lastMethod: "<%= escapeJs(c.lastMethod) %>",
                                hasDemo: <%= c.hasDemo %>
                            }<%= (ci < b.customers.size() - 1) ? "," : "" %>
                        <% } %>
                    ],
                    audit: [
                        <% for (int ti = 0; ti < b.audit.size(); ti++) {
                               TxnRecord t = b.audit.get(ti);
                        %>
                            {
                                renewalId: <%= t.renewalId %>,
                                ref: "<%= escapeJs(t.ref) %>",
                                customer: "<%= escapeJs(t.customer) %>",
                                email: "<%= escapeJs(t.email) %>",
                                plate: "<%= escapeJs(t.plate) %>",
                                type: "<%= escapeJs(t.type) %>",
                                provider: "<%= escapeJs(t.provider) %>",
                                method: "<%= escapeJs(t.method) %>",
                                amount: <%= t.amount %>,
                                commission: <%= t.commission %>,
                                payout: <%= t.payout %>,
                                date: "<%= escapeJs(t.date) %>",
                                status: "<%= escapeJs(t.status) %>",
                                isDemo: <%= t.isDemo %>
                            }<%= (ti < b.audit.size() - 1) ? "," : "" %>
                        <% } %>
                    ]
                }<%= (bIdx < dropdownBuckets.size() - 1) ? "," : "" %>
            <%
                    bIdx++;
                }
            %>
        };

        let selectedPeriodKey = "<%= escapeJs(defaultKey) %>";
        let reportErrorTimer = null;

        function formatMoney(num) {
            return Number(num || 0).toLocaleString("en-MY", {
                minimumFractionDigits: 2,
                maximumFractionDigits: 2
            });
        }

        function formatInt(num) {
            return Number(num || 0).toLocaleString("en-MY", { maximumFractionDigits: 0 });
        }

        function escapeHtmlClient(str) {
            return String(str === null || str === undefined ? "" : str)
                .replace(/&/g, "&amp;")
                .replace(/</g, "&lt;")
                .replace(/>/g, "&gt;")
                .replace(/"/g, "&quot;")
                .replace(/'/g, "&#39;");
        }

        function showReportError(msg) {
            const banner = document.getElementById("reportErrorBanner");
            const textEl = document.getElementById("reportErrorText");
            if (!banner || !textEl) return;
            textEl.textContent = msg;
            banner.classList.remove("hidden");
            if (reportErrorTimer) clearTimeout(reportErrorTimer);
            reportErrorTimer = setTimeout(hideReportError, 4500);
        }

        function hideReportError() {
            const banner = document.getElementById("reportErrorBanner");
            if (banner) banner.classList.add("hidden");
        }

        function handlePeriodChange(key) {
            if (!FINANCE_DATA[key]) return;
            selectedPeriodKey = key;
            hideReportError();

            const data = FINANCE_DATA[key];
            const margin = data.revenue > 0 ? ((data.profit / data.revenue) * 100).toFixed(1) : "0.0";
            const custRate = TOTAL_REGISTERED_CUSTOMERS > 0
                ? ((data.customersCount / TOTAL_REGISTERED_CUSTOMERS) * 100).toFixed(1) + "% of " + formatInt(TOTAL_REGISTERED_CUSTOMERS) + " registered"
                : "Avg RM " + formatMoney(data.avgPerCustomer) + " / customer";

            document.getElementById("statCustomersValue").textContent = formatInt(data.customersCount);
            document.getElementById("statCustomersSub").textContent   = custRate;
            document.getElementById("statRevenueValue").textContent   = "RM " + formatMoney(data.revenue);
            document.getElementById("statRevenueSub").textContent     = data.label;
            document.getElementById("statPayoutsValue").textContent   = "RM " + formatMoney(data.payouts);
            document.getElementById("statProfitValue").textContent    = "RM " + formatMoney(data.profit);
            document.getElementById("statProfitSub").textContent      = margin + "% margin";
            document.getElementById("statTxnValue").textContent       = formatInt(data.transactions);
            document.getElementById("statTxnSub").textContent         = "Avg RM " + formatMoney(data.avgPerCustomer) + " / customer";

            document.getElementById("customerPeriodHeading").textContent = data.label;
            document.getElementById("customerCountBadge").textContent    = formatInt(data.customersCount) + " customer(s)";
            document.getElementById("auditMonthHeading").textContent     = data.label;

            renderCustomerTable(data.customers || []);
            renderAuditTable();
        }

        function renderCustomerTable(customers) {
            const emptyEl = document.getElementById("customerEmptyState");
            const wrapEl  = document.getElementById("customerTableWrapper");
            const tbodyEl = document.getElementById("customerTableBody");
            if (!emptyEl || !wrapEl || !tbodyEl) return;

            if (!customers || customers.length === 0) {
                wrapEl.classList.add("hidden");
                emptyEl.classList.remove("hidden");
                tbodyEl.innerHTML = "";
                return;
            }

            emptyEl.classList.add("hidden");
            wrapEl.classList.remove("hidden");

            let html = "";
            customers.forEach(function(c) {
                const contact = c.email || c.phone || "—";
                const phoneSub = (c.email && c.phone)
                    ? '<div class="text-[11px] text-[#9CA3AF]">' + escapeHtmlClient(c.phone) + '</div>'
                    : '';
                const demoBadge = c.hasDemo
                    ? ' <span class="ml-1.5 px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[10px] font-bold">DEMO</span>'
                    : '';
                const shareWidth = Math.min(100, Number(c.sharePct || 0));

                html +=
                    '<tr class="hover:bg-[#F5F6F8]/60">' +
                        '<td class="py-3 pr-4 font-semibold text-[#202124]">' + escapeHtmlClient(c.name) + demoBadge + '</td>' +
                        '<td class="py-3 pr-4 text-xs text-[#6B7280]">' + escapeHtmlClient(contact) + phoneSub + '</td>' +
                        '<td class="py-3 pr-4 font-mono text-xs text-[#333333]">' + escapeHtmlClient(c.platesText) + '</td>' +
                        '<td class="py-3 pr-4 text-center">' +
                            '<span class="px-2.5 py-0.5 rounded-full bg-blue-50 text-blue-700 border border-blue-200 text-xs font-bold">' +
                                formatInt(c.renewals) +
                            '</span>' +
                        '</td>' +
                        '<td class="py-3 pr-4 text-right font-bold text-emerald-700 whitespace-nowrap">RM ' + formatMoney(c.totalSpent) + '</td>' +
                        '<td class="py-3 pr-4 text-right whitespace-nowrap">' +
                            '<div class="inline-flex items-center gap-2">' +
                                '<div class="w-14 h-1.5 bg-[#E5E7EB] rounded-full overflow-hidden hidden sm:block">' +
                                    '<div class="h-full bg-[#F5D001]" style="width:' + shareWidth + '%;"></div>' +
                                '</div>' +
                                '<span class="text-xs font-semibold text-[#333333]">' + Number(c.sharePct || 0).toFixed(1) + '%</span>' +
                            '</div>' +
                        '</td>' +
                        '<td class="py-3 text-xs text-[#6B7280]">' +
                            '<div>' + escapeHtmlClient(c.lastDate) + '</div>' +
                            '<div class="text-[11px] text-[#9CA3AF] max-w-[180px] truncate">' + escapeHtmlClient(c.lastMethod) + '</div>' +
                        '</td>' +
                    '</tr>';
            });

            tbodyEl.innerHTML = html;
        }

        function renderAuditTable() {
            const data = FINANCE_DATA[selectedPeriodKey];
            const searchEl = document.getElementById("auditSearchInput");
            const query = searchEl ? searchEl.value.trim().toLowerCase() : "";

            const emptyEl = document.getElementById("auditEmptyState");
            const emptyTxt = document.getElementById("auditEmptyText");
            const wrapEl = document.getElementById("auditTableWrapper");
            const tbodyEl = document.getElementById("auditTableBody");
            if (!data || !emptyEl || !wrapEl || !tbodyEl) return;

            const filtered = (data.audit || []).filter(function(t) {
                if (!query) return true;
                const haystack = [t.ref, t.customer, t.email, t.plate, t.provider, t.method, t.status].join(" ").toLowerCase();
                return haystack.indexOf(query) !== -1;
            });

            if (filtered.length === 0) {
                wrapEl.classList.add("hidden");
                emptyEl.classList.remove("hidden");
                if (emptyTxt) {
                    emptyTxt.textContent = query
                        ? 'No payment records match "' + query + '".'
                        : 'No payment records found for the selected period.';
                }
                tbodyEl.innerHTML = "";
                return;
            }

            emptyEl.classList.add("hidden");
            wrapEl.classList.remove("hidden");

            let sumAmt = 0;
            let sumComm = 0;
            let sumPay = 0;
            let rowsHtml = "";

            filtered.forEach(function(t) {
                sumAmt  += Number(t.amount || 0);
                sumComm += Number(t.commission || 0);
                sumPay  += Number(t.payout || 0);

                const refHtml = t.renewalId > 0
                    ? '<a href="' + CTX + '/admin/application-detail.jsp?id=' + t.renewalId + '" class="hover:text-[#2878C7] hover:underline font-semibold">' + escapeHtmlClient(t.ref) + '</a>'
                    : escapeHtmlClient(t.ref);
                const demoBadge = t.isDemo
                    ? '<div class="mt-0.5"><span class="inline-block px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[10px] font-sans font-bold">DEMO</span></div>'
                    : '';
                const emailSub = t.email
                    ? '<div class="text-[11px] text-[#6B7280]">' + escapeHtmlClient(t.email) + '</div>'
                    : '';

                rowsHtml +=
                    '<tr class="hover:bg-[#F5F6F8]/60">' +
                        '<td class="py-3 pr-4 font-mono text-xs text-[#333333] whitespace-nowrap">' + refHtml + demoBadge + '</td>' +
                        '<td class="py-3 pr-4"><div class="font-semibold text-[#202124]">' + escapeHtmlClient(t.customer) + '</div>' + emailSub + '</td>' +
                        '<td class="py-3 pr-4 text-xs text-[#6B7280]"><div class="font-mono font-bold text-[#333333]">' + escapeHtmlClient(t.plate) + '</div><div class="max-w-[180px] truncate">' + escapeHtmlClient(t.type) + '</div></td>' +
                        '<td class="py-3 pr-4 text-xs text-[#6B7280] whitespace-nowrap">' + escapeHtmlClient(t.provider) + '</td>' +
                        '<td class="py-3 pr-4 text-xs text-[#374151] max-w-[190px]">' + escapeHtmlClient(t.method) + '</td>' +
                        '<td class="py-3 pr-4 text-right font-semibold text-emerald-700 whitespace-nowrap">RM ' + formatMoney(t.amount) + '</td>' +
                        '<td class="py-3 pr-4 text-right text-[#2878C7] font-semibold whitespace-nowrap">RM ' + formatMoney(t.commission) + '</td>' +
                        '<td class="py-3 pr-4 text-right font-bold text-[#333333] whitespace-nowrap">RM ' + formatMoney(t.payout) + '</td>' +
                        '<td class="py-3 pr-4 text-xs text-[#6B7280] whitespace-nowrap">' + escapeHtmlClient(t.date) + '</td>' +
                        '<td class="py-3 whitespace-nowrap"><span class="px-2 py-0.5 bg-emerald-100 text-emerald-700 text-xs font-semibold rounded-full border border-emerald-200">' + escapeHtmlClient(t.status) + '</span></td>' +
                    '</tr>';
            });

            rowsHtml +=
                '<tr class="bg-[#F5D001]/15 font-bold">' +
                    '<td colspan="5" class="py-3 pr-4">Period Total (' + filtered.length + ' transaction(s))</td>' +
                    '<td class="py-3 pr-4 text-right text-emerald-700 whitespace-nowrap">RM ' + formatMoney(sumAmt) + '</td>' +
                    '<td class="py-3 pr-4 text-right text-[#2878C7] whitespace-nowrap">RM ' + formatMoney(sumComm) + '</td>' +
                    '<td class="py-3 pr-4 text-right whitespace-nowrap">RM ' + formatMoney(sumPay) + '</td>' +
                    '<td colspan="2"></td>' +
                '</tr>';

            tbodyEl.innerHTML = rowsHtml;
        }

        function csvCell(val) {
            let s = String(val === null || val === undefined ? "" : val);
            if (/^[=+\-@\t\r]/.test(s)) {
                s = "'" + s;
            }
            return '"' + s.replace(/"/g, '""') + '"';
        }

        function downloadReport() {
            const data = FINANCE_DATA[selectedPeriodKey];
            if (!data || !data.audit || data.audit.length === 0) {
                showReportError("No payment records available to export for " + (data ? data.label : selectedPeriodKey) + ".");
                return;
            }
            hideReportError();

            const rows = [
                ["EnsureDrive Finance & Customer Renewal Report"],
                ["Period", data.label, "Generated", new Date().toLocaleDateString("en-MY")],
                [""],
                ["Customers Renewed (Unique)", data.customersCount],
                ["Total Registered Customers", TOTAL_REGISTERED_CUSTOMERS],
                ["Paid Renewals (Transactions)", data.transactions],
                ["Gross Revenue (RM)", Number(data.revenue).toFixed(2)],
                ["Total Payouts 90% est. (RM)", Number(data.payouts).toFixed(2)],
                ["Net Profit / Commission 10% (RM)", Number(data.profit).toFixed(2)],
                [""],
                ["CUSTOMER RENEWAL SUMMARY"],
                ["Customer", "Email", "Phone", "Vehicles", "Renewals Count", "Total Paid (RM)", "Share (%)", "Last Payment Date", "Last Payment Method"]
            ];

            (data.customers || []).forEach(function(c) {
                rows.push([
                    c.name, c.email, c.phone, c.platesText, c.renewals,
                    Number(c.totalSpent).toFixed(2), Number(c.sharePct).toFixed(1),
                    c.lastDate, c.lastMethod
                ]);
            });

            rows.push([""]);
            rows.push(["PAYMENT AUDIT TRAIL"]);
            rows.push(["Reference", "Customer", "Plate", "Plan", "Provider", "Method", "Amount (RM)", "Commission 10% (RM)", "Payout 90% (RM)", "Date", "Status", "Demo Mode"]);

            data.audit.forEach(function(t) {
                rows.push([
                    t.ref, t.customer, t.plate, t.type, t.provider, t.method,
                    Number(t.amount).toFixed(2), Number(t.commission).toFixed(2), Number(t.payout).toFixed(2),
                    t.date, t.status, t.isDemo ? "YES" : "NO"
                ]);
            });

            const csvContent = "\uFEFF" + rows.map(function(row) {
                return row.map(csvCell).join(",");
            }).join("\r\n");

            const blob = new Blob([csvContent], { type: "text/csv;charset=utf-8;" });
            const url = URL.createObjectURL(blob);
            const a = document.createElement("a");
            a.href = url;
            a.download = "EnsureDrive_Finance_" + selectedPeriodKey + ".csv";
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);
            URL.revokeObjectURL(url);
        }

        document.addEventListener("DOMContentLoaded", function() {
            // Carta 1: 6-Month P&L
            const pnlCanvas = document.getElementById("pnlBarChart");
            if (pnlCanvas) {
                new Chart(pnlCanvas, {
                    type: "bar",
                    data: {
                        labels: CHART_SERIES.map(function(m) { return m.label; }),
                        datasets: [
                            {
                                label: "Revenue (RM)",
                                data: CHART_SERIES.map(function(m) { return m.revenue; }),
                                backgroundColor: "#F5D001",
                                borderRadius: 4,
                                barPercentage: 0.78,
                                categoryPercentage: 0.72
                            },
                            {
                                label: "Payouts (RM)",
                                data: CHART_SERIES.map(function(m) { return m.payouts; }),
                                backgroundColor: "#2878C7",
                                borderRadius: 4,
                                barPercentage: 0.78,
                                categoryPercentage: 0.72
                            },
                            {
                                label: "Profit (RM)",
                                data: CHART_SERIES.map(function(m) { return m.profit; }),
                                backgroundColor: "#202124",
                                borderRadius: 4,
                                barPercentage: 0.78,
                                categoryPercentage: 0.72
                            }
                        ]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: {
                            legend: {
                                position: "bottom",
                                labels: {
                                    usePointStyle: true,
                                    boxWidth: 8,
                                    font: { family: "'Inter', sans-serif", size: 11 }
                                }
                            },
                            tooltip: {
                                backgroundColor: "#FFFFFF",
                                titleColor: "#333333",
                                bodyColor: "#333333",
                                borderColor: "rgba(32,33,36,0.12)",
                                borderWidth: 1,
                                cornerRadius: 12,
                                padding: 10
                            }
                        },
                        scales: {
                            x: { grid: { display: false }, border: { display: false }, ticks: { color: "#6B7280", font: { size: 11 } } },
                            y: { beginAtZero: true, border: { display: false }, grid: { color: "rgba(32,33,36,0.06)" }, ticks: { color: "#6B7280", font: { size: 11 } } }
                        }
                    }
                });
            }

            // Carta 2: Trend Bilangan Pelanggan Renew & Transaksi
            const custCanvas = document.getElementById("customerTrendChart");
            if (custCanvas) {
                new Chart(custCanvas, {
                    type: "bar",
                    data: {
                        labels: CHART_SERIES.map(function(m) { return m.label; }),
                        datasets: [
                            {
                                label: "Unique Customers",
                                data: CHART_SERIES.map(function(m) { return m.customersCount; }),
                                backgroundColor: "#202124",
                                borderRadius: 5,
                                barPercentage: 0.65
                            },
                            {
                                label: "Renewals",
                                data: CHART_SERIES.map(function(m) { return m.transactions; }),
                                backgroundColor: "#F5D001",
                                borderRadius: 5,
                                barPercentage: 0.65
                            }
                        ]
                    },
                    options: {
                        responsive: true,
                        maintainAspectRatio: false,
                        plugins: {
                            legend: {
                                position: "bottom",
                                labels: {
                                    usePointStyle: true,
                                    boxWidth: 8,
                                    font: { family: "'Inter', sans-serif", size: 11 }
                                }
                            },
                            tooltip: {
                                backgroundColor: "#FFFFFF",
                                titleColor: "#333333",
                                bodyColor: "#333333",
                                borderColor: "rgba(32,33,36,0.12)",
                                borderWidth: 1,
                                cornerRadius: 12,
                                padding: 10
                            }
                        },
                        scales: {
                            x: { grid: { display: false }, border: { display: false }, ticks: { color: "#6B7280", font: { size: 11 } } },
                            y: {
                                beginAtZero: true,
                                border: { display: false },
                                grid: { color: "rgba(32,33,36,0.06)" },
                                ticks: { color: "#6B7280", font: { size: 11 }, stepSize: 1, precision: 0 }
                            }
                        }
                    }
                });
            }
        });
    </script>
</body>
</html>