<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.text.DecimalFormat, java.net.URLEncoder, java.nio.file.Paths, java.lang.reflect.Method, com.ensuredrive.util.DBConnection" %>
<%!
    public String getTrackerBadgeClass(String status) {
        if (status == null) return "bg-amber-50 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase();
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-50 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed")) return "bg-purple-50 text-purple-700 border-purple-200";
        if (s.contains("approved") || s.contains("payment required")) return "bg-blue-50 text-blue-700 border-blue-200";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-50 text-indigo-700 border-indigo-200";
        if (s.contains("rejected")) return "bg-red-50 text-red-700 border-red-200";
        return "bg-amber-50 text-amber-700 border-amber-200";
    }

    public String escTrackerHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public String escTrackerJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("'", "\\'")
                  .replace("\"", "\\\"")
                  .replace("\r", "")
                  .replace("\n", " ");
    }

    public int extractCustomerId(HttpSession session) {
        if (session == null) return 0;
        Object idObj = session.getAttribute("customerId");
        if (idObj instanceof Number) return ((Number) idObj).intValue();
        if (idObj instanceof String) {
            try { return Integer.parseInt(((String) idObj).trim()); } catch (Exception ignored) {}
        }

        Object custObj = session.getAttribute("customer");
        if (custObj == null) custObj = session.getAttribute("user");
        if (custObj instanceof Map) {
            Map m = (Map) custObj;
            Object v = m.get("customerId") != null ? m.get("customerId") : m.get("CUSTOMER_ID");
            if (v instanceof Number) return ((Number) v).intValue();
        } else if (custObj != null) {
            String[] getters = {"getCustomerId", "getId"};
            for (int i = 0; i != getters.length; i++) {
                try {
                    Method m = custObj.getClass().getMethod(getters[i], new Class[0]);
                    Object res = m.invoke(custObj, new Object[0]);
                    if (res instanceof Number) return ((Number) res).intValue();
                } catch (Exception ignored) {}
            }
        }
        return 0;
    }
%>
<%
    String ctx = request.getContextPath();
    int customerId = extractCustomerId(session);
    if (customerId <= 0) {
        response.sendRedirect(ctx + "/login.jsp");
        return;
    }

    String sidebarPage = "/includes/customer-sidebar.jsp";
    if (application.getResource(sidebarPage) == null) sidebarPage = null;
    boolean hasTopbar = (application.getResource("/includes/topbar.jsp") != null);

    String renewPage = ctx + "/customer/renewal.jsp";
    if (application.getResource("/customer/renewal.jsp") == null && application.getResource("/customer/renew.jsp") != null) {
        renewPage = ctx + "/customer/renew.jsp";
    }

    String flashSuccess = (String) session.getAttribute("customerFlashSuccess");
    String flashError   = (String) session.getAttribute("customerFlashError");
    session.removeAttribute("customerFlashSuccess");
    session.removeAttribute("customerFlashError");

    DecimalFormat df = new DecimalFormat("#,##0.00");
    List renewals = new ArrayList();
    String loadError = null;

    try (Connection conn = DBConnection.getConnection()) {
        Set vehCols = new HashSet();
        Set insCols = new HashSet();
        Set renCols = new HashSet();

        try (PreparedStatement psMeta = conn.prepareStatement(
                "SELECT TABLE_NAME, COLUMN_NAME FROM USER_TAB_COLUMNS WHERE TABLE_NAME IN ('VEHICLE', 'INSURANCE', 'RENEWAL')");
             ResultSet rsMeta = psMeta.executeQuery()) {
            while (rsMeta.next()) {
                String tbl = rsMeta.getString(1).toUpperCase();
                String col = rsMeta.getString(2).toUpperCase();
                if ("VEHICLE".equals(tbl)) vehCols.add(col);
                else if ("INSURANCE".equals(tbl)) insCols.add(col);
                else if ("RENEWAL".equals(tbl)) renCols.add(col);
            }
        }

        String insExpCol  = vehCols.contains("INSURANCE_EXPIRY") ? "v.INSURANCE_EXPIRY" :
                           (vehCols.contains("INSURANCE_EXPIRY_DATE") ? "v.INSURANCE_EXPIRY_DATE AS INSURANCE_EXPIRY" : "NULL AS INSURANCE_EXPIRY");
        String rtExpCol   = vehCols.contains("ROADTAX_EXPIRY") ? "v.ROADTAX_EXPIRY" :
                           (vehCols.contains("ROAD_TAX_EXPIRY") ? "v.ROAD_TAX_EXPIRY AS ROADTAX_EXPIRY" :
                           (vehCols.contains("ROADTAX_EXPIRY_DATE") ? "v.ROADTAX_EXPIRY_DATE AS ROADTAX_EXPIRY" : "NULL AS ROADTAX_EXPIRY"));
        String priceExpr  = insCols.contains("PRICE_PER_YEAR") ? "NVL(i.PRICE_PER_YEAR, 0)" :
                           (insCols.contains("PRICE") ? "NVL(i.PRICE, 0)" : "0");
        String periodExpr = insCols.contains("POLICY_PERIOD") ? "i.POLICY_PERIOD" : "NULL";
        String pickupCol  = renCols.contains("PICKUP_NOTES") ? "r.PICKUP_NOTES" : "NULL AS PICKUP_NOTES";
        String adminCol   = renCols.contains("ADMIN_NOTES") ? "r.ADMIN_NOTES" : "NULL AS ADMIN_NOTES";

        String sql = "SELECT r.RENEWAL_ID, r.VEHICLE_ID, r.RENEWAL_DATE, NVL(r.STATUS, 'Pending Review') AS STATUS, " +
                     pickupCol + ", " + adminCol + ", " +
                     "v.PLATE_NUMBER, v.BRAND, v.MODEL, " + insExpCol + ", " + rtExpCol + ", " +
                     "i.INSURANCE_TYPE, i.COVERAGE_TYPE, " + periodExpr + " AS POLICY_PERIOD, " + priceExpr + " AS PRICE_PER_YEAR " +
                     "FROM RENEWAL r " +
                     "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "WHERE r.CUSTOMER_ID = ? " +
                     "ORDER BY r.RENEWAL_ID DESC";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map item = new HashMap();
                    int renId = rs.getInt("RENEWAL_ID");
                    int vehId = rs.getInt("VEHICLE_ID");
                    item.put("renewalId", Integer.valueOf(renId));
                    item.put("vehicleId", Integer.valueOf(vehId));
                    item.put("formattedId", String.format("REN-%03d", Integer.valueOf(renId)));
                    item.put("renewalDate", rs.getDate("RENEWAL_DATE") != null ? rs.getDate("RENEWAL_DATE").toString() : "—");
                    item.put("status", rs.getString("STATUS") != null ? rs.getString("STATUS") : "Pending Review");
                    item.put("pickupNotes", rs.getString("PICKUP_NOTES") != null ? rs.getString("PICKUP_NOTES").trim() : "");
                    item.put("adminNotes", rs.getString("ADMIN_NOTES") != null ? rs.getString("ADMIN_NOTES").trim() : "");
                    item.put("plateNumber", rs.getString("PLATE_NUMBER") != null ? rs.getString("PLATE_NUMBER") : "—");
                    item.put("brand", rs.getString("BRAND") != null ? rs.getString("BRAND") : "");
                    item.put("model", rs.getString("MODEL") != null ? rs.getString("MODEL") : "");
                    item.put("insExpiry", rs.getDate("INSURANCE_EXPIRY") != null ? rs.getDate("INSURANCE_EXPIRY").toString() : "Updated");
                    item.put("rtExpiry", rs.getDate("ROADTAX_EXPIRY") != null ? rs.getDate("ROADTAX_EXPIRY").toString() : "Updated");
                    item.put("insuranceType", rs.getString("INSURANCE_TYPE") != null ? rs.getString("INSURANCE_TYPE") : "");
                    item.put("coverageType", rs.getString("COVERAGE_TYPE") != null ? rs.getString("COVERAGE_TYPE") : "");
                    item.put("policyPeriod", rs.getString("POLICY_PERIOD") != null ? rs.getString("POLICY_PERIOD") : "");
                    item.put("price", Double.valueOf(rs.getDouble("PRICE_PER_YEAR")));
                    item.put("adminDocs", new ArrayList());
                    item.put("customerDocs", new ArrayList());
                    renewals.add(item);
                }
            }
        }

        // Semak lajur jadual DOCUMENT
        Set docTblCols = new HashSet();
        try (PreparedStatement psM = conn.prepareStatement("SELECT COLUMN_NAME FROM USER_TAB_COLUMNS WHERE TABLE_NAME = 'DOCUMENT'");
             ResultSet rsM = psM.executeQuery()) {
            while (rsM.next()) docTblCols.add(rsM.getString(1).toUpperCase());
        }

        for (int i = 0; i != renewals.size(); i++) {
            Map item = (Map) renewals.get(i);
            int renId = ((Integer) item.get("renewalId")).intValue();
            int vehId = ((Integer) item.get("vehicleId")).intValue();
            List adminDocs = (List) item.get("adminDocs");
            List customerDocs = (List) item.get("customerDocs");
            Set seenFiles = new HashSet();

            // 1. Ambil dokumen dari DOCUMENT (kebiasaannya dimuat naik oleh Admin)
            try (PreparedStatement psDoc = conn.prepareStatement("SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? ORDER BY DOC_ID DESC")) {
                psDoc.setInt(1, renId);
                try (ResultSet rsD = psDoc.executeQuery()) {
                    ResultSetMetaData meta = rsD.getMetaData();
                    int colCount = meta.getColumnCount();
                    while (rsD.next()) {
                        Map d = new HashMap();
                        String uploader = "ADMIN";
                        for (int c = 1; c != colCount + 1; c++) {
                            String colName = meta.getColumnName(c).toUpperCase();
                            String val = rsD.getString(c);
                            if (colName.contains("TYPE")) d.put("docType", val);
                            else if (colName.contains("NAME")) d.put("fileName", val);
                            else if (colName.contains("PATH") || colName.contains("URL")) d.put("filePath", val);
                            else if ("UPLOADED_BY".equals(colName) && val != null && !val.trim().isEmpty()) uploader = val.trim().toUpperCase();
                        }
                        String fp = d.get("filePath") != null ? d.get("filePath").toString() : "";
                        if (!fp.isEmpty() && !seenFiles.contains(fp)) {
                            seenFiles.add(fp);
                            if (!d.containsKey("docType") || d.get("docType") == null) d.put("docType", "Official Renewal Document");
                            if (!d.containsKey("fileName") || d.get("fileName") == null) d.put("fileName", "Document.pdf");
                            if ("CUSTOMER".equals(uploader)) customerDocs.add(d);
                            else adminDocs.add(d);
                        }
                    }
                }
            } catch (SQLException ignored) {}

            // 2. Ambil dokumen dari DOCUMENT (merangkumi dokumen Renewal & Geran Kenderaan)
            if (!docTblCols.isEmpty()) {
                String docQuery = docTblCols.contains("VEHICLE_ID")
                        ? "SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? OR (VEHICLE_ID = ? AND RENEWAL_ID IS NULL) ORDER BY DOCUMENT_ID DESC"
                        : "SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? ORDER BY DOCUMENT_ID DESC";
                try (PreparedStatement psDoc2 = conn.prepareStatement(docQuery)) {
                    psDoc2.setInt(1, renId);
                    if (docTblCols.contains("VEHICLE_ID")) psDoc2.setInt(2, vehId);
                    try (ResultSet rsD2 = psDoc2.executeQuery()) {
                        ResultSetMetaData meta = rsD2.getMetaData();
                        int colCount = meta.getColumnCount();
                        while (rsD2.next()) {
                            Map d = new HashMap();
                            String uploader = "CUSTOMER";
                            for (int c = 1; c != colCount + 1; c++) {
                                String colName = meta.getColumnName(c).toUpperCase();
                                String val = rsD2.getString(c);
                                if (colName.contains("TYPE")) d.put("docType", val);
                                else if (colName.contains("NAME")) d.put("fileName", val);
                                else if (colName.contains("PATH") || colName.contains("URL")) d.put("filePath", val);
                                else if ("UPLOADED_BY".equals(colName) && val != null && !val.trim().isEmpty()) uploader = val.trim().toUpperCase();
                            }
                            String fp = d.get("filePath") != null ? d.get("filePath").toString() : "";
                            if (!fp.isEmpty() && !seenFiles.contains(fp)) {
                                seenFiles.add(fp);
                                if (!d.containsKey("docType") || d.get("docType") == null) d.put("docType", "Supporting Document");
                                if (!d.containsKey("fileName") || d.get("fileName") == null) d.put("fileName", "Document.pdf");
                                if ("ADMIN".equals(uploader)) adminDocs.add(d);
                                else customerDocs.add(d);
                            }
                        }
                    }
                } catch (SQLException ignored) {}
            }
        }
    } catch (Exception e) {
        loadError = "Unable to load renewal records: " + e.getMessage();
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Renewal Status Tracker - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>

    <style>
        html, body {
            font-family: 'Inter', sans-serif;
            margin: 0;
            padding: 0;
            background-color: #F5F6F8;
            color: #202124;
        }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Customer Sidebar -->
    <% if (sidebarPage != null) { %>
        <jsp:include page="<%= sidebarPage %>">
            <jsp:param name="activePage" value="tracker" />
        </jsp:include>
    <% } %>

    <!-- Main Content Area -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <% if (hasTopbar) { %>
            <jsp:include page="/includes/topbar.jsp" />
        <% } %>

        <div class="p-6 space-y-6">

            <!-- Page Header -->
            <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-4">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#202124] tracking-tight">Renewal Status Tracker</h1>
                    <p class="text-[#6B7280] text-sm mt-0.5">
                        Track your insurance &amp; road tax renewal progress, view pickup instructions, and preview or download official documents.
                    </p>
                </div>

                <a href="<%= renewPage %>"
                   class="inline-flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all shrink-0">
                    <i data-lucide="plus" class="w-4 h-4"></i>
                    <span>New Renewal Application</span>
                </a>
            </div>

            <!-- Flash / Error Alerts -->
            <% if (flashSuccess != null) { %>
                <div class="flex items-center gap-2.5 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-800 text-sm font-medium shadow-sm">
                    <i data-lucide="check-circle-2" class="w-4 h-4 text-emerald-600 shrink-0"></i>
                    <span><%= escTrackerHtml(flashSuccess) %></span>
                </div>
            <% } %>
            <% if (flashError != null) { %>
                <div class="flex items-center gap-2.5 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-800 text-sm font-medium shadow-sm">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-600 shrink-0"></i>
                    <span><%= escTrackerHtml(flashError) %></span>
                </div>
            <% } %>
            <% if (loadError != null) { %>
                <div class="flex items-center gap-2.5 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-800 text-sm font-medium shadow-sm">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-600 shrink-0"></i>
                    <span><%= escTrackerHtml(loadError) %></span>
                </div>
            <% } %>

            <!-- Empty State -->
            <% if (renewals.isEmpty()) { %>
                <div class="bg-white border border-[#E5E7EB] rounded-2xl p-12 text-center shadow-sm">
                    <div class="w-14 h-14 rounded-2xl bg-[#F5D001]/20 text-[#202124] flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="shield-alert" class="w-7 h-7"></i>
                    </div>
                    <h2 class="font-poppins text-lg font-bold text-[#202124]">No Renewal Applications Yet</h2>
                    <p class="text-xs text-[#6B7280] max-w-md mx-auto mt-1.5">
                        You haven't submitted any vehicle insurance or road tax renewal requests yet. Start a new application to track it here.
                    </p>
                    <a href="<%= renewPage %>"
                       class="inline-flex items-center gap-2 mt-5 px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all">
                        <i data-lucide="plus" class="w-4 h-4"></i> Submit First Renewal
                    </a>
                </div>
            <% } %>

            <!-- Renewal Cards List -->
            <%
                for (int i = 0; i != renewals.size(); i++) {
                    Map item = (Map) renewals.get(i);
                    int renId = ((Integer) item.get("renewalId")).intValue();
                    String fId = (String) item.get("formattedId");
                    String plate = (String) item.get("plateNumber");
                    String brand = (String) item.get("brand");
                    String model = (String) item.get("model");
                    String renDate = (String) item.get("renewalDate");
                    String status = (String) item.get("status");
                    String stUpper = status.trim().toUpperCase();
                    String insType = (String) item.get("insuranceType");
                    String covType = (String) item.get("coverageType");
                    String policyPeriod = (String) item.get("policyPeriod");
                    double price = ((Double) item.get("price")).doubleValue();
                    String pickupNotes = (String) item.get("pickupNotes");
                    String adminNotes = (String) item.get("adminNotes");
                    String insExpiry = (String) item.get("insExpiry");
                    String rtExpiry = (String) item.get("rtExpiry");
                    List adminDocs = (List) item.get("adminDocs");
                    List customerDocs = (List) item.get("customerDocs");

                    boolean isCompleted = stUpper.contains("COMPLETED") && !stUpper.equals("PAYMENT COMPLETED");
                    boolean isPaid = stUpper.equals("PAYMENT COMPLETED") || isCompleted;
                    boolean isPayable = stUpper.equals("APPROVED") || stUpper.contains("PAYMENT REQUIRED") || stUpper.contains("CONFIRMATION");
                    boolean isRejected = stUpper.contains("REJECT");
                    boolean hasQuote = isPayable || isPaid || price > 0;
            %>
                <div class="bg-white border border-[#E5E7EB] rounded-2xl shadow-sm overflow-hidden">

                    <!-- Card Top Header -->
                    <div class="p-6 border-b border-[#F3F4F6] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div>
                            <div class="flex flex-wrap items-center gap-2.5">
                                <span class="font-poppins text-lg font-bold text-[#202124]"><%= escTrackerHtml(fId) %></span>
                                <span class="font-mono font-bold text-xs bg-[#F3F4F6] text-[#202124] border border-[#E5E7EB] px-2.5 py-0.5 rounded-md">
                                    <%= escTrackerHtml(plate) %>
                                </span>
                                <span class="px-3 py-0.5 rounded-full text-xs font-bold border <%= getTrackerBadgeClass(status) %>">
                                    <%= escTrackerHtml(status) %>
                                </span>
                            </div>
                            <p class="text-xs text-[#6B7280] mt-1.5">
                                <%= escTrackerHtml(brand + " " + model) %> &bull; Submitted on <strong><%= escTrackerHtml(renDate) %></strong>
                            </p>
                        </div>

                        <div class="sm:text-right">
                            <span class="block text-[11px] font-semibold text-[#6B7280] uppercase">Quoted Total</span>
                            <span class="font-poppins text-xl font-bold text-[#202124]">
                                <%= price > 0 ? "RM " + df.format(price) : "Pending Quote" %>
                            </span>
                            <% if (!insType.isEmpty()) { %>
                                <span class="block text-xs text-[#6B7280] mt-0.5">
                                    <%= escTrackerHtml(insType) %>
                                    <%= !covType.isEmpty() ? " • " + escTrackerHtml(covType) : "" %>
                                    <%= !policyPeriod.isEmpty() ? " (" + escTrackerHtml(policyPeriod) + ")" : "" %>
                                </span>
                            <% } %>
                        </div>
                    </div>

                    <!-- 4-Step Progress Bar -->
                    <div class="px-6 py-4 bg-[#F9FAFB] border-b border-[#F3F4F6]">
                        <div class="grid grid-cols-2 md:grid-cols-4 gap-3 text-xs">
                            <div class="flex items-center gap-2.5 font-semibold text-[#202124]">
                                <span class="w-6 h-6 rounded-full bg-emerald-600 text-white flex items-center justify-center text-[11px] font-bold shrink-0">1</span>
                                <span>Submitted</span>
                            </div>

                            <div class="flex items-center gap-2.5 font-semibold <%= hasQuote ? "text-[#202124]" : "text-[#9CA3AF]" %>">
                                <span class="w-6 h-6 rounded-full <%= hasQuote ? "bg-emerald-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]" %> flex items-center justify-center text-[11px] font-bold shrink-0">2</span>
                                <span>Quotation Ready</span>
                            </div>

                            <div class="flex items-center gap-2.5 font-semibold <%= isPaid ? "text-[#202124]" : (isPayable ? "text-[#2878C7]" : "text-[#9CA3AF]") %>">
                                <span class="w-6 h-6 rounded-full <%= isPaid ? "bg-emerald-600 text-white" : (isPayable ? "bg-[#2878C7] text-white" : "bg-[#E5E7EB] text-[#6B7280]") %> flex items-center justify-center text-[11px] font-bold shrink-0">3</span>
                                <span>Payment Paid</span>
                            </div>

                            <div class="flex items-center gap-2.5 font-semibold <%= isCompleted ? "text-[#202124]" : "text-[#9CA3AF]" %>">
                                <span class="w-6 h-6 rounded-full <%= isCompleted ? "bg-emerald-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]" %> flex items-center justify-center text-[11px] font-bold shrink-0">4</span>
                                <span>Completed &amp; Docs</span>
                            </div>
                        </div>
                    </div>

                    <!-- Card Body: Status Banner, Pickup Info & Documents -->
                    <div class="p-6 space-y-4">

                        <!-- Dynamic Status Box -->
                        <% if (isCompleted) { %>
                            <div class="bg-emerald-50/80 border border-emerald-200 rounded-2xl p-4 flex flex-col md:flex-row md:items-center justify-between gap-4">
                                <div class="flex items-start gap-2.5">
                                    <span class="w-2.5 h-2.5 rounded-full bg-[#F5D001] mt-1.5 shrink-0"></span>
                                    <div>
                                        <div class="font-poppins font-bold text-sm text-emerald-950">Renewal Completed &amp; Settled</div>
                                        <p class="text-xs text-emerald-800 mt-0.5">
                                            Your vehicle insurance and road tax have been renewed. View or download your official documents below.
                                        </p>
                                    </div>
                                </div>
                                <div class="flex flex-wrap gap-2.5 shrink-0">
                                    <div class="bg-white border border-emerald-200 rounded-xl px-3.5 py-2">
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Insurance Valid Until</span>
                                        <span class="font-bold text-xs text-[#202124]"><%= escTrackerHtml(insExpiry) %></span>
                                    </div>
                                    <div class="bg-white border border-emerald-200 rounded-xl px-3.5 py-2">
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Road Tax Valid Until</span>
                                        <span class="font-bold text-xs text-[#202124]"><%= escTrackerHtml(rtExpiry) %></span>
                                    </div>
                                </div>
                            </div>
                        <% } else if (isPaid) { %>
                            <div class="bg-purple-50/80 border border-purple-200 rounded-2xl p-4 flex items-center gap-3">
                                <div class="w-10 h-10 rounded-xl bg-purple-600 text-white flex items-center justify-center shrink-0">
                                    <i data-lucide="clock" class="w-5 h-5"></i>
                                </div>
                                <div>
                                    <div class="font-poppins font-bold text-sm text-purple-950">Payment Received &bull; Processing Documents</div>
                                    <p class="text-xs text-purple-800 mt-0.5">
                                        Thank you! Our team is issuing your cover note and road tax receipt. Your documents will appear below once ready.
                                    </p>
                                </div>
                            </div>
                        <% } else if (isPayable) { %>
                            <div class="bg-blue-50/80 border border-blue-200 rounded-2xl p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                                <div class="flex items-start gap-2.5">
                                    <span class="w-2.5 h-2.5 rounded-full bg-[#F5D001] ring-4 ring-[#F5D001]/30 mt-1.5 shrink-0"></span>
                                    <div>
                                        <div class="font-poppins font-bold text-sm text-blue-950">Quotation Approved &bull; Payment Action Required</div>
                                        <p class="text-xs text-blue-800 mt-0.5">
                                            Quotation for <strong><%= escTrackerHtml(insType) %></strong> (<%= escTrackerHtml(covType) %> &bull; <%= escTrackerHtml(!policyPeriod.isEmpty() ? policyPeriod : "1 Year") %>) is ready. Complete payment of <strong>RM <%= df.format(price) %></strong> to proceed.
                                            <% if (!adminNotes.isEmpty()) { %>
                                                <br/><span class="italic text-blue-700">Note: <%= escTrackerHtml(adminNotes) %></span>
                                            <% } %>
                                        </p>
                                    </div>
                                </div>
                                <a href="<%= ctx %>/customer/payment.jsp?renewalId=<%= renId %>"
                                   class="inline-flex items-center justify-center gap-2 px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all shrink-0">
                                    <i data-lucide="credit-card" class="w-4 h-4"></i> Pay Now (RM <%= df.format(price) %>)
                                </a>
                            </div>
                        <% } else if (isRejected) { %>
                            <div class="bg-red-50/80 border border-red-200 rounded-2xl p-4">
                                <div class="font-poppins font-bold text-sm text-red-950">Application Rejected</div>
                                <p class="text-xs text-red-800 mt-0.5">
                                    <%= !adminNotes.isEmpty() ? escTrackerHtml(adminNotes) : "Please contact EnsureDrive support for further assistance." %>
                                </p>
                            </div>
                        <% } else { %>
                            <div class="bg-amber-50/80 border border-amber-200 rounded-2xl p-4 flex items-center gap-3">
                                <div class="w-10 h-10 rounded-xl bg-amber-500 text-white flex items-center justify-center shrink-0">
                                    <i data-lucide="hourglass" class="w-5 h-5"></i>
                                </div>
                                <div>
                                    <div class="font-poppins font-bold text-sm text-amber-950">Application Under Review</div>
                                    <p class="text-xs text-amber-800 mt-0.5">
                                        Our team is reviewing your vehicle details &amp; grant, and preparing your insurance &amp; road tax quotation.
                                    </p>
                                </div>
                            </div>
                        <% } %>

                        <!-- Premise Collection / Pickup Banner -->
                        <% if (!pickupNotes.isEmpty()) { %>
                            <div class="bg-[#FEF9C3]/70 border border-[#F5D001] rounded-2xl p-4 flex items-start gap-3">
                                <div class="w-8 h-8 rounded-lg bg-[#F5D001] text-[#202124] flex items-center justify-center shrink-0 mt-0.5">
                                    <i data-lucide="map-pin" class="w-4 h-4"></i>
                                </div>
                                <div>
                                    <div class="text-[11px] font-bold text-[#202124] uppercase tracking-wider">
                                        Premise Collection / Pickup Information
                                    </div>
                                    <p class="text-xs font-medium text-[#374151] mt-1"><%= escTrackerHtml(pickupNotes) %></p>
                                </div>
                            </div>
                        <% } %>

                        <!-- Official Renewal Documents Uploaded by Admin -->
                        <% if (!adminDocs.isEmpty()) { %>
                            <div class="pt-2 space-y-2.5">
                                <div class="flex items-center justify-between">
                                    <div class="text-[11px] font-bold text-emerald-700 uppercase tracking-wider flex items-center gap-1.5">
                                        <i data-lucide="shield-check" class="w-3.5 h-3.5"></i>
                                        Official Renewal Documents (From Admin)
                                    </div>
                                    <span class="text-[11px] text-[#6B7280]"><%= adminDocs.size() %> file(s)</span>
                                </div>
                                <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                    <%
                                        for (int dIdx = 0; dIdx != adminDocs.size(); dIdx++) {
                                            Map doc = (Map) adminDocs.get(dIdx);
                                            String dType = (String) doc.get("docType");
                                            String fName = (String) doc.get("fileName");
                                            String rawPath = (String) doc.get("filePath");
                                            String fileOnly = (rawPath != null && !rawPath.isEmpty() && !"#pickup-info".equals(rawPath))
                                                    ? Paths.get(rawPath).getFileName().toString() : "";
                                            String viewUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fileOnly, "UTF-8") + "&mode=view";
                                            String dlUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fileOnly, "UTF-8");
                                    %>
                                        <div class="flex items-center justify-between gap-3 bg-emerald-50/40 border border-emerald-200 rounded-xl px-4 py-3">
                                            <div class="flex items-center gap-3 min-w-0">
                                                <div class="w-9 h-9 rounded-lg bg-[#202124] text-[#F5D001] flex items-center justify-center shrink-0">
                                                    <i data-lucide="file-check" class="w-4 h-4"></i>
                                                </div>
                                                <div class="min-w-0">
                                                    <div class="font-bold text-xs text-[#202124] truncate"><%= escTrackerHtml(dType) %></div>
                                                    <div class="text-[11px] text-[#6B7280] truncate"><%= escTrackerHtml(fName) %></div>
                                                </div>
                                            </div>

                                            <% if (!fileOnly.isEmpty()) { %>
                                                <div class="flex items-center gap-1.5 shrink-0">
                                                    <button type="button"
                                                            onclick="openDocPreviewModal('<%= escTrackerJs(viewUrl) %>', '<%= escTrackerJs(dlUrl) %>', '<%= escTrackerJs(dType + " - " + fName) %>')"
                                                            class="inline-flex items-center gap-1 px-3 py-2 bg-[#202124] text-white font-bold rounded-xl text-xs hover:bg-black transition-all">
                                                        <i data-lucide="eye" class="w-3.5 h-3.5"></i> View
                                                    </button>
                                                    <a href="<%= dlUrl %>"
                                                       class="inline-flex items-center gap-1 px-3 py-2 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all">
                                                        <i data-lucide="download" class="w-3.5 h-3.5"></i> Download
                                                    </a>
                                                </div>
                                            <% } %>
                                        </div>
                                    <% } %>
                                </div>
                            </div>
                        <% } %>

                        <!-- Customer Uploaded Supporting Documents (e.g., Geran / VOC) -->
                        <% if (!customerDocs.isEmpty()) { %>
                            <div class="pt-2 space-y-2.5">
                                <div class="text-[11px] font-bold text-[#6B7280] uppercase tracking-wider flex items-center gap-1.5">
                                    <i data-lucide="folder" class="w-3.5 h-3.5"></i>
                                    Your Submitted Supporting Documents (Geran / VOC)
                                </div>
                                <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                    <%
                                        for (int dIdx = 0; dIdx != customerDocs.size(); dIdx++) {
                                            Map doc = (Map) customerDocs.get(dIdx);
                                            String dType = (String) doc.get("docType");
                                            String fName = (String) doc.get("fileName");
                                            String rawPath = (String) doc.get("filePath");
                                            String fileOnly = (rawPath != null && !rawPath.isEmpty())
                                                    ? Paths.get(rawPath).getFileName().toString() : "";
                                            String viewUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fileOnly, "UTF-8") + "&mode=view";
                                            String dlUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fileOnly, "UTF-8");
                                    %>
                                        <div class="flex items-center justify-between gap-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl px-4 py-3">
                                            <div class="flex items-center gap-3 min-w-0">
                                                <div class="w-9 h-9 rounded-lg bg-[#ECEDEF] text-[#202124] flex items-center justify-center shrink-0">
                                                    <i data-lucide="file-text" class="w-4 h-4"></i>
                                                </div>
                                                <div class="min-w-0">
                                                    <div class="font-bold text-xs text-[#202124] truncate"><%= escTrackerHtml(dType) %></div>
                                                    <div class="text-[11px] text-[#6B7280] truncate"><%= escTrackerHtml(fName) %></div>
                                                </div>
                                            </div>

                                            <% if (!fileOnly.isEmpty()) { %>
                                                <div class="flex items-center gap-1.5 shrink-0">
                                                    <button type="button"
                                                            onclick="openDocPreviewModal('<%= escTrackerJs(viewUrl) %>', '<%= escTrackerJs(dlUrl) %>', '<%= escTrackerJs(dType + " - " + fName) %>')"
                                                            class="inline-flex items-center gap-1 px-3 py-1.5 bg-white border border-[#D1D5DB] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#F3F4F6] transition-all">
                                                        <i data-lucide="eye" class="w-3.5 h-3.5"></i> View
                                                    </button>
                                                    <a href="<%= dlUrl %>"
                                                       class="inline-flex items-center gap-1 px-3 py-1.5 bg-[#ECEDEF] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#E0E0E0] transition-all">
                                                        <i data-lucide="download" class="w-3.5 h-3.5"></i>
                                                    </a>
                                                </div>
                                            <% } %>
                                        </div>
                                    <% } %>
                                </div>
                            </div>
                        <% } %>

                    </div>
                </div>
            <% } %>

        </div>
    </main>

    <!-- Document Preview Modal (PDF / Image) -->
    <div id="docPreviewModal"
         onclick="if(event.target === this) closeDocPreviewModal();"
         class="hidden fixed inset-0 z-[100] flex items-center justify-center bg-black/70 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl w-full max-w-4xl h-[85vh] flex flex-col shadow-2xl overflow-hidden">
            <div class="px-5 py-3.5 bg-[#202124] text-white flex items-center justify-between gap-3">
                <div class="flex items-center gap-2.5 min-w-0">
                    <i data-lucide="file-text" class="w-4 h-4 text-[#F5D001] shrink-0"></i>
                    <span id="docPreviewTitle" class="font-poppins font-bold text-sm truncate">Document Preview</span>
                </div>
                <div class="flex items-center gap-2 shrink-0">
                    <a id="docPreviewNewTabBtn" href="#" target="_blank" rel="noopener noreferrer"
                       class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-white/10 hover:bg-white/20 text-white rounded-lg text-xs font-semibold transition-colors">
                        <i data-lucide="external-link" class="w-3.5 h-3.5"></i> Open Tab
                    </a>
                    <a id="docPreviewDownloadBtn" href="#"
                       class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] rounded-lg text-xs font-bold transition-colors">
                        <i data-lucide="download" class="w-3.5 h-3.5"></i> Download
                    </a>
                    <button type="button" onclick="closeDocPreviewModal()"
                            class="p-1.5 rounded-lg text-white/70 hover:text-white hover:bg-white/10 transition-colors">
                        <i data-lucide="x" class="w-4 h-4"></i>
                    </button>
                </div>
            </div>
            <div class="flex-1 bg-[#F5F6F8] relative">
                <iframe id="docPreviewFrame" src="" class="w-full h-full border-0"></iframe>
            </div>
        </div>
    </div>

    <script>
        lucide.createIcons();

        function toggleDesktopSidebar() {
            const sb = document.getElementById('desktopSidebar');
            const labels = sb.querySelectorAll('.sidebar-label');
            const iconClose = document.getElementById('sbIconClose');
            const iconOpen = document.getElementById('sbIconOpen');
            if (sb.classList.contains('w-60')) {
                sb.classList.remove('w-60'); sb.classList.add('w-16');
                labels.forEach(el => el.classList.add('hidden'));
                iconClose.classList.add('hidden'); iconOpen.classList.remove('hidden');
            } else {
                sb.classList.remove('w-16'); sb.classList.add('w-60');
                labels.forEach(el => el.classList.remove('hidden'));
                iconClose.classList.remove('hidden'); iconOpen.classList.add('hidden');
            }
        }

        function openDocPreviewModal(viewUrl, dlUrl, title) {
            document.getElementById('docPreviewTitle').textContent = title || 'Document Preview';
            document.getElementById('docPreviewFrame').src = viewUrl;
            document.getElementById('docPreviewNewTabBtn').href = viewUrl;
            document.getElementById('docPreviewDownloadBtn').href = dlUrl;
            document.getElementById('docPreviewModal').classList.remove('hidden');
            lucide.createIcons();
        }

        function closeDocPreviewModal() {
            document.getElementById('docPreviewModal').classList.add('hidden');
            document.getElementById('docPreviewFrame').src = '';
        }

        document.addEventListener('keydown', function(e) {
            if (e.key === 'Escape') closeDocPreviewModal();
        });
    </script>
</body>
</html>