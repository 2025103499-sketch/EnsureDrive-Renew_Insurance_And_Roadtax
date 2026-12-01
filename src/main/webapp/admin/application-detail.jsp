<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.text.DecimalFormat, java.net.URLEncoder, java.nio.file.Paths, com.ensuredrive.util.DBConnection" %>
<%!
    public String escDetailHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public String escDetailJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("'", "\\'")
                  .replace("\"", "\\\"")
                  .replace("\r", "")
                  .replace("\n", " ");
    }
%>
<%
    String ctx = request.getContextPath();
    if (session == null || (session.getAttribute("employee") == null && session.getAttribute("admin") == null)) {
        response.sendRedirect(ctx + "/login.jsp?tab=admin");
        return;
    }

    int renewalId = 0;
    try {
        renewalId = Integer.parseInt(request.getParameter("id").trim());
    } catch (Exception e) {
        response.sendRedirect(ctx + "/admin/applications.jsp");
        return;
    }

    String flashSuccess = (String) session.getAttribute("adminFlashSuccess");
    String flashError   = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashSuccess");
    session.removeAttribute("adminFlashError");

    String formattedId = String.format("REN-%03d", Integer.valueOf(renewalId));
    DecimalFormat df = new DecimalFormat("#,##0.00");

    String status = "Pending Review";
    String renewalDate = "—";
    String adminNotes = "";
    String customerName = "Customer";
    String customerPhone = "";
    String customerEmail = "";
    String plateNumber = "—";
    String brand = "";
    String model = "";
    String vehicleType = "Car";
    String engineCap = "";
    int vehicleId = 0;
    int vehicleYear = 0;
    String insType = "";
    String covType = "First Party (Comprehensive)";
    String policyPeriod = "1 Year";
    double quotedPrice = 0.0;
    double ncd = 0.0;

    List customerDocs = new ArrayList();
    List adminDocs = new ArrayList();

    try (Connection conn = DBConnection.getConnection()) {
        Set custCols = new HashSet();
        Set vehCols = new HashSet();
        Set insCols = new HashSet();
        Set renCols = new HashSet();
        Set docCols = new HashSet();

        try (PreparedStatement psM = conn.prepareStatement(
                "SELECT UPPER(table_name), UPPER(column_name) FROM information_schema.columns " +
                "WHERE table_schema = 'public' AND LOWER(table_name) IN ('customer','vehicle','insurance','renewal','document')");
             ResultSet rsM = psM.executeQuery()) {
            while (rsM.next()) {
                String t = rsM.getString(1).toUpperCase();
                String c = rsM.getString(2).toUpperCase();
                if ("CUSTOMER".equals(t)) custCols.add(c);
                else if ("VEHICLE".equals(t)) vehCols.add(c);
                else if ("INSURANCE".equals(t)) insCols.add(c);
                else if ("RENEWAL".equals(t)) renCols.add(c);
                else if ("DOCUMENT".equals(t)) docCols.add(c);
            }
        }

        String nameExpr = custCols.contains("NAME") ? "c.NAME" : (custCols.contains("FULL_NAME") ? "c.FULL_NAME" : "'Customer'");
        String phoneExpr = custCols.contains("PHONE_NUM") ? "c.PHONE_NUM" :
                          (custCols.contains("PHONE_NUMBER") ? "c.PHONE_NUMBER" :
                          (custCols.contains("PHONE") ? "c.PHONE" : "NULL"));
        String emailExpr = custCols.contains("EMAIL") ? "c.EMAIL" : "NULL";
        String adminCol = renCols.contains("ADMIN_NOTES") ? "r.ADMIN_NOTES" : "NULL AS ADMIN_NOTES";
        String priceExpr = insCols.contains("PRICE_PER_YEAR") ? "COALESCE(i.PRICE_PER_YEAR, 0)" : "0";
        String periodExpr = insCols.contains("POLICY_PERIOD") ? "i.POLICY_PERIOD" : "'1 Year'";
        String ncdExpr = insCols.contains("NCD") ? "COALESCE(i.NCD, 0)" : "0";

        String sql = "SELECT r.RENEWAL_ID, r.VEHICLE_ID, r.RENEWAL_DATE, COALESCE(r.STATUS, 'Pending Review') AS STATUS, " + adminCol + ", " +
                     nameExpr + " AS CUSTOMER_NAME, " + phoneExpr + " AS CUSTOMER_PHONE, " + emailExpr + " AS CUSTOMER_EMAIL, " +
                     "v.PLATE_NUMBER, v.BRAND, v.MODEL, v.VEHICLE_TYPE, v.VEHICLE_YEAR, v.ENGINE_CAPACITY, " +
                     "i.INSURANCE_TYPE, i.COVERAGE_TYPE, " + periodExpr + " AS POLICY_PERIOD, " + priceExpr + " AS PRICE_PER_YEAR, " + ncdExpr + " AS NCD " +
                     "FROM RENEWAL r " +
                     "JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID " +
                     "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "WHERE r.RENEWAL_ID = ?";

        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, renewalId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    vehicleId = rs.getInt("VEHICLE_ID");
                    status = rs.getString("STATUS") != null ? rs.getString("STATUS") : "Pending Review";
                    renewalDate = rs.getDate("RENEWAL_DATE") != null ? rs.getDate("RENEWAL_DATE").toString() : "—";
                    adminNotes = rs.getString("ADMIN_NOTES") != null ? rs.getString("ADMIN_NOTES") : "";
                    customerName = rs.getString("CUSTOMER_NAME") != null ? rs.getString("CUSTOMER_NAME") : "Customer";
                    customerPhone = rs.getString("CUSTOMER_PHONE") != null ? rs.getString("CUSTOMER_PHONE") : "";
                    customerEmail = rs.getString("CUSTOMER_EMAIL") != null ? rs.getString("CUSTOMER_EMAIL") : "";
                    plateNumber = rs.getString("PLATE_NUMBER") != null ? rs.getString("PLATE_NUMBER") : "—";
                    brand = rs.getString("BRAND") != null ? rs.getString("BRAND") : "";
                    model = rs.getString("MODEL") != null ? rs.getString("MODEL") : "";
                    vehicleType = rs.getString("VEHICLE_TYPE") != null ? rs.getString("VEHICLE_TYPE") : "Car";
                    vehicleYear = rs.getInt("VEHICLE_YEAR");
                    engineCap = rs.getString("ENGINE_CAPACITY") != null ? rs.getString("ENGINE_CAPACITY") : "";
                    insType = rs.getString("INSURANCE_TYPE") != null ? rs.getString("INSURANCE_TYPE") : "";
                    if (rs.getString("COVERAGE_TYPE") != null) covType = rs.getString("COVERAGE_TYPE");
                    if (rs.getString("POLICY_PERIOD") != null) policyPeriod = rs.getString("POLICY_PERIOD");
                    quotedPrice = rs.getDouble("PRICE_PER_YEAR");
                    ncd = rs.getDouble("NCD");
                } else {
                    response.sendRedirect(ctx + "/admin/applications.jsp");
                    return;
                }
            }
        }

        // Ambil dokumen daripada jadual DOCUMENT sahaja
        if (!docCols.isEmpty()) {
            String docSql = docCols.contains("VEHICLE_ID")
                    ? "SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? OR (VEHICLE_ID = ? AND RENEWAL_ID IS NULL) ORDER BY DOCUMENT_ID DESC"
                    : "SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? ORDER BY DOCUMENT_ID DESC";
            try (PreparedStatement psDoc = conn.prepareStatement(docSql)) {
                psDoc.setInt(1, renewalId);
                if (docCols.contains("VEHICLE_ID")) psDoc.setInt(2, vehicleId);
                try (ResultSet rsD = psDoc.executeQuery()) {
                    Set seen = new HashSet();
                    while (rsD.next()) {
                        String fp = rsD.getString("FILE_PATH");
                        if (fp == null || fp.trim().isEmpty() || seen.contains(fp)) continue;
                        seen.add(fp);

                        Map d = new HashMap();
                        d.put("docType", rsD.getString("DOCUMENT_TYPE") != null ? rsD.getString("DOCUMENT_TYPE") : "Document");
                        d.put("fileName", rsD.getString("FILE_NAME") != null ? rsD.getString("FILE_NAME") : "Document.pdf");
                        d.put("filePath", fp);
                        String up = docCols.contains("UPLOADED_BY") && rsD.getString("UPLOADED_BY") != null
                                ? rsD.getString("UPLOADED_BY").trim().toUpperCase() : "CUSTOMER";
                        if ("ADMIN".equals(up)) adminDocs.add(d);
                        else customerDocs.add(d);
                    }
                }
            }
        }
    } catch (Exception e) {
        flashError = "Error loading application: " + e.getMessage();
    }

    String stUpper = status.trim().toUpperCase();
    boolean isRejected = stUpper.contains("REJECT");
    int stage = 1;
    if (isRejected) stage = -1;
    else if (stUpper.contains("RENEWAL COMPLETED") || stUpper.equals("COMPLETED")) stage = 4;
    else if (stUpper.equals("PAYMENT COMPLETED")) stage = 3;
    else if (stUpper.equals("APPROVED") || stUpper.contains("PAYMENT REQUIRED") || stUpper.contains("CONFIRMATION")) stage = 2;

    String defaultInsExp = java.time.LocalDate.now().plusYears(1).toString();
    String defaultToday = java.time.LocalDate.now().toString();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title><%= escDetailHtml(formattedId) %> - Application Workflow - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <style>
        body { font-family: 'Inter', sans-serif; background-color: #F5F6F8; color: #202124; }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="applications" />
    </jsp:include>

    <main class="flex-1 overflow-y-auto min-w-0">
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 max-w-5xl mx-auto space-y-6">

            <!-- Top Navigation & Header -->
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                <div>
                    <a href="<%= ctx %>/admin/applications.jsp"
                       class="inline-flex items-center gap-1.5 text-xs font-semibold text-[#6B7280] hover:text-[#202124] mb-2">
                        <i data-lucide="arrow-left" class="w-3.5 h-3.5"></i> Back to Application Management
                    </a>
                    <div class="flex flex-wrap items-center gap-3">
                        <h1 class="font-poppins text-2xl font-bold text-[#202124]"><%= escDetailHtml(formattedId) %></h1>
                        <span class="font-mono font-bold text-xs bg-[#202124] text-[#F5D001] px-3 py-1 rounded-lg">
                            <%= escDetailHtml(plateNumber) %>
                        </span>
                        <span class="px-3 py-1 rounded-full text-xs font-bold bg-white border border-[#E5E7EB] text-[#202124]">
                            Status: <%= escDetailHtml(status) %>
                        </span>
                    </div>
                </div>

                <% if (stage == 4) { %>
                    <a href="<%= ctx %>/admin/applications.jsp"
                       class="inline-flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm">
                        <i data-lucide="folder-plus" class="w-4 h-4"></i>
                        <span>Upload Pickup / Extra Docs in Management</span>
                    </a>
                <% } %>
            </div>

            <!-- Flash Messages -->
            <% if (flashSuccess != null) { %>
                <div class="flex items-center gap-2.5 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-800 text-sm font-medium">
                    <i data-lucide="check-circle-2" class="w-4 h-4 text-emerald-600 shrink-0"></i>
                    <span><%= escDetailHtml(flashSuccess) %></span>
                </div>
            <% } %>
            <% if (flashError != null) { %>
                <div class="flex items-center gap-2.5 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-800 text-sm font-medium">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-600 shrink-0"></i>
                    <span><%= escDetailHtml(flashError) %></span>
                </div>
            <% } %>

            <!-- Sequential Step Indicator -->
            <div class="bg-white border border-[#E5E7EB] rounded-2xl p-4 shadow-sm">
                <div class="grid grid-cols-1 md:grid-cols-3 gap-3 text-xs">
                    <div class="flex items-center gap-3 p-3 rounded-xl <%= stage == 1 ? "bg-[#F5D001]/20 border border-[#F5D001]" : (stage > 1 ? "bg-emerald-50 border border-emerald-200" : "bg-[#F9FAFB] border border-[#E5E7EB]") %>">
                        <span class="w-7 h-7 rounded-full flex items-center justify-center font-bold <%= stage > 1 ? "bg-emerald-600 text-white" : "bg-[#202124] text-[#F5D001]" %>">1</span>
                        <div>
                            <div class="font-bold text-[#202124]">Step 1: Review &amp; Quotation</div>
                            <div class="text-[11px] text-[#6B7280]"><%= stage == 1 ? "Active Step" : (stage > 1 ? "Completed" : "Closed") %></div>
                        </div>
                    </div>

                    <div class="flex items-center gap-3 p-3 rounded-xl <%= stage == 2 ? "bg-blue-50 border border-blue-300" : (stage > 2 ? "bg-emerald-50 border border-emerald-200" : "bg-[#F9FAFB] border border-[#E5E7EB] opacity-60") %>">
                        <span class="w-7 h-7 rounded-full flex items-center justify-center font-bold <%= stage > 2 ? "bg-emerald-600 text-white" : (stage == 2 ? "bg-blue-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %>">2</span>
                        <div>
                            <div class="font-bold text-[#202124]">Step 2: Customer Payment</div>
                            <div class="text-[11px] text-[#6B7280]"><%= stage == 2 ? "Waiting Customer Payment" : (stage > 2 ? "Paid by Customer" : "Locked (Finish Step 1)") %></div>
                        </div>
                    </div>

                    <div class="flex items-center gap-3 p-3 rounded-xl <%= stage == 3 ? "bg-purple-50 border border-purple-300" : (stage == 4 ? "bg-emerald-50 border border-emerald-200" : "bg-[#F9FAFB] border border-[#E5E7EB] opacity-60") %>">
                        <span class="w-7 h-7 rounded-full flex items-center justify-center font-bold <%= stage == 4 ? "bg-emerald-600 text-white" : (stage == 3 ? "bg-purple-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %>">3</span>
                        <div>
                            <div class="font-bold text-[#202124]">Step 3: Settle &amp; Issue Policy</div>
                            <div class="text-[11px] text-[#6B7280]"><%= stage == 3 ? "Ready to Settle" : (stage == 4 ? "Settled & Completed" : "Locked (Requires Payment)") %></div>
                        </div>
                    </div>
                </div>
            </div>

            <!-- Customer & Vehicle Summary + Registered Vehicle Grant -->
            <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
                <div class="bg-white border border-[#E5E7EB] rounded-2xl p-5 shadow-sm space-y-3">
                    <h3 class="font-poppins font-bold text-sm text-[#202124] flex items-center gap-2">
                        <i data-lucide="user" class="w-4 h-4 text-[#2878C7]"></i> Customer &amp; Vehicle Details
                    </h3>
                    <div class="grid grid-cols-2 gap-3 text-xs pt-1">
                        <div>
                            <span class="text-[#6B7280] block">Customer Name</span>
                            <span class="font-bold text-[#202124]"><%= escDetailHtml(customerName) %></span>
                        </div>
                        <div>
                            <span class="text-[#6B7280] block">Phone / Email</span>
                            <span class="font-semibold text-[#202124]"><%= escDetailHtml(!customerPhone.isEmpty() ? customerPhone : customerEmail) %></span>
                        </div>
                        <div>
                            <span class="text-[#6B7280] block">Vehicle Model</span>
                            <span class="font-bold text-[#202124]"><%= escDetailHtml(brand + " " + model) %> (<%= vehicleYear %>)</span>
                        </div>
                        <div>
                            <span class="text-[#6B7280] block">Type &bull; Engine &bull; NCD</span>
                            <span class="font-semibold text-[#202124]"><%= escDetailHtml(vehicleType) %> &bull; <%= escDetailHtml(engineCap) %>cc &bull; <%= String.format("%.0f", ncd) %>%</span>
                        </div>
                    </div>
                </div>

                <!-- Customer's Registered Vehicle Grant (Geran / VOC) -->
                <div class="bg-white border border-[#E5E7EB] rounded-2xl p-5 shadow-sm space-y-3">
                    <h3 class="font-poppins font-bold text-sm text-[#202124] flex items-center gap-2">
                        <i data-lucide="file-check" class="w-4 h-4 text-emerald-600"></i> Registered Vehicle Grant (Customer)
                    </h3>
                    <% if (customerDocs.isEmpty()) { %>
                        <div class="p-4 bg-amber-50 border border-amber-200 rounded-xl text-xs text-amber-800">
                            No vehicle grant was uploaded during vehicle registration.
                        </div>
                    <% } else { %>
                        <div class="space-y-2">
                            <% for (int i = 0; i != customerDocs.size(); i++) {
                                Map d = (Map) customerDocs.get(i);
                                String fOnly = Paths.get((String) d.get("filePath")).getFileName().toString();
                                String vUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8") + "&mode=view";
                                String dUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8");
                            %>
                                <div class="flex items-center justify-between gap-2 p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl">
                                    <div class="min-w-0">
                                        <div class="font-bold text-xs text-[#202124] truncate"><%= escDetailHtml((String) d.get("docType")) %></div>
                                        <div class="text-[11px] text-[#6B7280] truncate"><%= escDetailHtml((String) d.get("fileName")) %></div>
                                    </div>
                                    <div class="flex items-center gap-1.5 shrink-0">
                                        <button type="button" onclick="openPreview('<%= escDetailJs(vUrl) %>', '<%= escDetailJs(dUrl) %>', '<%= escDetailJs((String) d.get("fileName")) %>')"
                                                class="px-3 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs hover:bg-black">
                                            View
                                        </button>
                                        <a href="<%= dUrl %>" class="px-3 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-lg text-xs hover:bg-[#E0BD00]">
                                            Download
                                        </a>
                                    </div>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>
            </div>

            <!-- STEP 1 CARD: REVIEW & SEND QUOTATION -->
            <div class="bg-white border <%= stage == 1 ? "border-[#F5D001] ring-2 ring-[#F5D001]/30" : "border-[#E5E7EB]" %> rounded-2xl p-6 shadow-sm">
                <div class="flex items-center justify-between mb-4">
                    <div class="flex items-center gap-2.5">
                        <span class="w-7 h-7 rounded-full <%= stage > 1 ? "bg-emerald-600 text-white" : "bg-[#202124] text-[#F5D001]" %> flex items-center justify-center font-bold text-xs">1</span>
                        <h2 class="font-poppins font-bold text-base text-[#202124]">Step 1: Verify &amp; Send Insurance Quotation</h2>
                    </div>
                    <% if (stage > 1) { %>
                        <span class="px-3 py-1 rounded-full text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">
                            Completed (RM <%= df.format(quotedPrice) %>)
                        </span>
                    <% } else if (stage == -1) { %>
                        <span class="px-3 py-1 rounded-full text-xs font-bold bg-red-50 text-red-700 border border-red-200">Rejected</span>
                    <% } %>
                </div>

                <% if (stage == 1) { %>
                    <form action="<%= ctx %>/AdminApplicationServlet" method="post" class="space-y-4">
                        <input type="hidden" name="action" value="approveQuotation" />
                        <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                        <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />

                        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Insurance Provider *</label>
                                <select name="insuranceType" required class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs">
                                    <option value="Allianz" <%= "Allianz".equalsIgnoreCase(insType) ? "selected" : "" %>>Allianz General</option>
                                    <option value="Etiqa" <%= "Etiqa".equalsIgnoreCase(insType) ? "selected" : "" %>>Etiqa Takaful</option>
                                    <option value="Zurich" <%= "Zurich".equalsIgnoreCase(insType) ? "selected" : "" %>>Zurich Takaful</option>
                                    <option value="Takaful Malaysia" <%= "Takaful Malaysia".equalsIgnoreCase(insType) ? "selected" : "" %>>Takaful Malaysia</option>
                                    <option value="Kurnia" <%= "Kurnia".equalsIgnoreCase(insType) ? "selected" : "" %>>Kurnia Insurans</option>
                                </select>
                            </div>
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Coverage Type *</label>
                                <select name="coverageType" class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs">
                                    <option value="First Party (Comprehensive)" <%= covType.contains("First") ? "selected" : "" %>>First Party (Comprehensive)</option>
                                    <option value="Third Party, Fire & Theft">Third Party, Fire &amp; Theft</option>
                                    <option value="Third Party Only" <%= covType.contains("Third Party Only") ? "selected" : "" %>>Third Party Only</option>
                                </select>
                            </div>
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Policy Period</label>
                                <select name="policyPeriod" class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs">
                                    <option value="1 Year" selected>1 Year</option>
                                    <option value="6 Months">6 Months</option>
                                </select>
                            </div>
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Total Quotation (RM) *</label>
                                <input type="number" step="0.01" min="1" name="totalAmount" required placeholder="e.g. 850.00"
                                       class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs font-bold" />
                            </div>
                        </div>

                        <div>
                            <label class="block text-xs font-semibold text-[#374151] mb-1">Quotation Breakdown / Note to Customer</label>
                            <input type="text" name="quotationNote" placeholder="e.g. Includes RM 90.00 Road Tax + Windscreen Coverage"
                                   class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                        </div>

                        <div class="flex flex-wrap items-center justify-between gap-3 pt-2">
                            <button type="submit"
                                    class="px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm">
                                Approve &amp; Send Quotation to Customer
                            </button>
                        </div>
                    </form>

                    <!-- Reject Form (Hanya pada Step 1) -->
                    <form action="<%= ctx %>/AdminApplicationServlet" method="post" class="mt-4 pt-4 border-t border-[#F3F4F6] flex flex-col sm:flex-row gap-2">
                        <input type="hidden" name="action" value="reject" />
                        <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                        <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />
                        <input type="text" name="reason" placeholder="Rejection reason (if invalid grant/details)..."
                               class="flex-1 px-3.5 py-2 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                        <button type="submit" onclick="return confirm('Reject this application?');"
                                class="px-4 py-2 bg-red-50 text-red-700 border border-red-200 font-bold rounded-xl text-xs hover:bg-red-100">
                            Reject Application
                        </button>
                    </form>
                <% } else { %>
                    <div class="p-4 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl text-xs text-[#6B7280] flex items-center justify-between">
                        <span>
                            Quoted Plan: <strong class="text-[#202124]"><%= escDetailHtml(insType) %></strong> (<%= escDetailHtml(covType) %>) &bull;
                            Total: <strong class="text-[#202124]">RM <%= df.format(quotedPrice) %></strong>
                        </span>
                        <span class="inline-flex items-center gap-1 text-emerald-700 font-semibold">
                            <i data-lucide="lock" class="w-3.5 h-3.5"></i> Step Locked
                        </span>
                    </div>
                <% } %>
            </div>

            <!-- STEP 2 CARD: CUSTOMER PAYMENT -->
            <div class="bg-white border <%= stage == 2 ? "border-blue-400 ring-2 ring-blue-100" : "border-[#E5E7EB]" %> rounded-2xl p-6 shadow-sm <%= stage < 2 ? "opacity-60" : "" %>">
                <div class="flex items-center justify-between">
                    <div class="flex items-center gap-2.5">
                        <span class="w-7 h-7 rounded-full <%= stage > 2 ? "bg-emerald-600 text-white" : (stage == 2 ? "bg-blue-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %> flex items-center justify-center font-bold text-xs">2</span>
                        <div>
                            <h2 class="font-poppins font-bold text-base text-[#202124]">Step 2: Customer Payment Verification</h2>
                            <p class="text-xs text-[#6B7280] mt-0.5">
                                <% if (stage < 2) { %>
                                    Locked — Complete Step 1 (Send Quotation) first.
                                <% } else if (stage == 2) { %>
                                    Awaiting customer payment of <strong>RM <%= df.format(quotedPrice) %></strong> in their Renewal Tracker. Step 3 will unlock automatically once paid.
                                <% } else { %>
                                    Customer has completed payment of <strong>RM <%= df.format(quotedPrice) %></strong>.
                                <% } %>
                            </p>
                        </div>
                    </div>
                    <% if (stage < 2) { %>
                        <span class="inline-flex items-center gap-1 text-xs font-bold text-[#6B7280]"><i data-lucide="lock" class="w-3.5 h-3.5"></i> Locked</span>
                    <% } else if (stage == 2) { %>
                        <span class="px-3 py-1 rounded-full text-xs font-bold bg-blue-50 text-blue-700 border border-blue-200">Pending Payment</span>
                    <% } else { %>
                        <span class="px-3 py-1 rounded-full text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">Paid</span>
                    <% } %>
                </div>
            </div>

            <!-- STEP 3 CARD: SETTLE & COMPLETE RENEWAL (Hanya terbuka apabila stage == 3) -->
            <div class="bg-white border <%= stage == 3 ? "border-purple-400 ring-2 ring-purple-100" : "border-[#E5E7EB]" %> rounded-2xl p-6 shadow-sm <%= stage < 3 ? "opacity-60" : "" %>">
                <div class="flex items-center justify-between mb-4">
                    <div class="flex items-center gap-2.5">
                        <span class="w-7 h-7 rounded-full <%= stage == 4 ? "bg-emerald-600 text-white" : (stage == 3 ? "bg-purple-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %> flex items-center justify-center font-bold text-xs">3</span>
                        <h2 class="font-poppins font-bold text-base text-[#202124]">Step 3: Settle &amp; Complete Renewal</h2>
                    </div>
                    <% if (stage < 3) { %>
                        <span class="inline-flex items-center gap-1 text-xs font-bold text-[#6B7280]">
                            <i data-lucide="lock" class="w-3.5 h-3.5"></i> Locked Until Customer Pays
                        </span>
                    <% } else if (stage == 4) { %>
                        <span class="px-3 py-1 rounded-full text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">
                            Renewal Completed
                        </span>
                    <% } %>
                </div>

                <% if (stage == 3) { %>
                    <form action="<%= ctx %>/AdminApplicationServlet" method="post" enctype="multipart/form-data" class="space-y-4">
                        <input type="hidden" name="action" value="settleRenewal" />
                        <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                        <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />

                        <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Completion Date *</label>
                                <input type="date" name="completionDate" value="<%= defaultToday %>" required
                                       class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                            </div>
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">New Insurance Expiry *</label>
                                <input type="date" name="insuranceExpiry" value="<%= defaultInsExp %>" required
                                       class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                            </div>
                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">New Road Tax Expiry *</label>
                                <input type="date" name="roadTaxExpiry" value="<%= defaultInsExp %>" required
                                       class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                            </div>
                        </div>

                        <div>
                            <label class="block text-xs font-semibold text-[#374151] mb-1">Upload Official Cover Note &amp; Road Tax Receipt (PDF, JPG, PNG)</label>
                            <input type="file" name="finalDocuments" multiple accept=".pdf,.jpg,.jpeg,.png"
                                   class="w-full text-xs border border-[#D1D5DB] rounded-xl p-2.5 bg-[#F9FAFB] file:mr-3 file:py-1.5 file:px-3 file:rounded-lg file:border-0 file:text-xs file:font-semibold file:bg-[#202124] file:text-white" />
                        </div>

                        <button type="submit"
                                class="px-6 py-2.5 bg-emerald-600 text-white font-bold rounded-xl text-xs hover:bg-emerald-700 shadow-sm">
                            Complete &amp; Settle Renewal
                        </button>
                    </form>
                <% } else if (stage == 4) { %>
                    <div class="p-4 bg-emerald-50/70 border border-emerald-200 rounded-xl text-xs text-emerald-900 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                        <span>
                            This application is settled. If you forgot to upload any document or need to add premise pickup instructions, use the <strong>Docs</strong> button in <strong>Application Management</strong>.
                        </span>
                        <a href="<%= ctx %>/admin/applications.jsp"
                           class="inline-flex items-center gap-1.5 px-3.5 py-2 bg-[#202124] text-white font-bold rounded-xl text-xs shrink-0 hover:bg-black">
                            Go to Application Management
                        </a>
                    </div>
                <% } else { %>
                    <p class="text-xs text-[#6B7280]">
                        This step is strictly locked until the customer completes payment in Step 2.
                    </p>
                <% } %>
            </div>

        </div>
    </main>

    <!-- Document Preview Modal -->
    <div id="previewModal" onclick="if(event.target === this) closePreview();"
         class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/75 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl w-full max-w-4xl h-[85vh] flex flex-col shadow-2xl overflow-hidden">
            <div class="px-5 py-3.5 bg-[#202124] text-white flex items-center justify-between">
                <span id="previewTitle" class="font-poppins font-bold text-sm truncate">Document Preview</span>
                <div class="flex items-center gap-2">
                    <a id="previewDlBtn" href="#" class="px-3 py-1.5 bg-[#F5D001] text-[#202124] rounded-lg text-xs font-bold">Download</a>
                    <button type="button" onclick="closePreview()" class="p-1.5 text-white/70 hover:text-white"><i data-lucide="x" class="w-4 h-4"></i></button>
                </div>
            </div>
            <iframe id="previewFrame" src="" class="w-full flex-1 border-0 bg-[#F5F6F8]"></iframe>
        </div>
    </div>

    <script>
        lucide.createIcons();
        function openPreview(vUrl, dUrl, title) {
            document.getElementById('previewTitle').textContent = title;
            document.getElementById('previewFrame').src = vUrl;
            document.getElementById('previewDlBtn').href = dUrl;
            document.getElementById('previewModal').classList.remove('hidden');
        }
        function closePreview() {
            document.getElementById('previewModal').classList.add('hidden');
            document.getElementById('previewFrame').src = '';
        }
    </script>
</body>
</html>