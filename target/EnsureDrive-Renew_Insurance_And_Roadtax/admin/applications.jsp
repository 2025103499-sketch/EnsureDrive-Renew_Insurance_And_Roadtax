<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.text.DecimalFormat, java.net.URLEncoder, java.nio.file.Paths, com.ensuredrive.util.DBConnection" %>
<%!
    public String getStatusBadgeClass(String status) {
        if (status == null) return "bg-amber-50 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase();
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-50 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed")) return "bg-purple-50 text-purple-700 border-purple-200";
        if (s.contains("approved") || s.contains("payment required")) return "bg-blue-50 text-blue-700 border-blue-200";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-50 text-indigo-700 border-indigo-200";
        if (s.contains("rejected")) return "bg-red-50 text-red-700 border-red-200";
        return "bg-amber-50 text-amber-700 border-amber-200";
    }

    public String getStatusDotClass(String status) {
        if (status == null) return "bg-amber-500";
        String s = status.trim().toLowerCase();
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-500";
        if (s.contains("payment completed")) return "bg-purple-500";
        if (s.contains("approved") || s.contains("payment required")) return "bg-blue-500";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-500";
        if (s.contains("rejected")) return "bg-red-500";
        return "bg-amber-500";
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

    String flashSuccess = (String) session.getAttribute("adminFlashSuccess");
    String flashError   = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashSuccess");
    session.removeAttribute("adminFlashError");

    String statusFilter = request.getParameter("status");
    if (statusFilter == null || statusFilter.trim().isEmpty()) statusFilter = "ALL";
    String searchQuery = request.getParameter("q");
    if (searchQuery == null) searchQuery = "";

    DecimalFormat df = new DecimalFormat("#,##0.00");
    List applications = new ArrayList();
    int totalCount = 0, pendingCount = 0, awaitingPayCount = 0, paidActionCount = 0, completedCount = 0;

    try (Connection conn = DBConnection.getConnection()) {
        Set custCols = new HashSet();
        Set vehCols  = new HashSet();
        Set insCols  = new HashSet();
        Set renCols  = new HashSet();
        Set docCols  = new HashSet();

        try (PreparedStatement psMeta = conn.prepareStatement(
                "SELECT TABLE_NAME, COLUMN_NAME FROM USER_TAB_COLUMNS WHERE TABLE_NAME IN ('CUSTOMER', 'VEHICLE', 'INSURANCE', 'RENEWAL', 'DOCUMENT')");
             ResultSet rsMeta = psMeta.executeQuery()) {
            while (rsMeta.next()) {
                String tbl = rsMeta.getString(1).toUpperCase();
                String col = rsMeta.getString(2).toUpperCase();
                if ("CUSTOMER".equals(tbl)) custCols.add(col);
                else if ("VEHICLE".equals(tbl)) vehCols.add(col);
                else if ("INSURANCE".equals(tbl)) insCols.add(col);
                else if ("RENEWAL".equals(tbl)) renCols.add(col);
                else if ("DOCUMENT".equals(tbl)) docCols.add(col);
            }
        }

        String nameExpr  = custCols.contains("NAME") ? "c.NAME" : (custCols.contains("FULL_NAME") ? "c.FULL_NAME" : "'Customer'");
        String phoneExpr = custCols.contains("PHONE_NUMBER") ? "c.PHONE_NUMBER" :
                          (custCols.contains("PHONE") ? "c.PHONE" :
                          (custCols.contains("PHONE_NO") ? "c.PHONE_NO" : "NULL"));
        String emailExpr = custCols.contains("EMAIL") ? "c.EMAIL" : "NULL";
        String vTypeExpr = vehCols.contains("VEHICLE_TYPE") ? "v.VEHICLE_TYPE" : "'Car'";
        String priceExpr = insCols.contains("PRICE_PER_YEAR") ? "NVL(i.PRICE_PER_YEAR, 0)" :
                          (insCols.contains("PRICE") ? "NVL(i.PRICE, 0)" : "0");
        String pickupCol = renCols.contains("PICKUP_NOTES") ? "r.PICKUP_NOTES" : "NULL AS PICKUP_NOTES";

        String sql = "SELECT r.RENEWAL_ID, r.VEHICLE_ID, r.RENEWAL_DATE, NVL(r.STATUS, 'Pending Review') AS STATUS, " + pickupCol + ", " +
                     "c.CUSTOMER_ID, " + nameExpr + " AS CUSTOMER_NAME, " + phoneExpr + " AS CUSTOMER_PHONE, " + emailExpr + " AS CUSTOMER_EMAIL, " +
                     "v.PLATE_NUMBER, v.BRAND, v.MODEL, " + vTypeExpr + " AS VEHICLE_TYPE, " +
                     "i.INSURANCE_TYPE, i.COVERAGE_TYPE, " + priceExpr + " AS PRICE_PER_YEAR " +
                     "FROM RENEWAL r " +
                     "JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID " +
                     "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "ORDER BY r.RENEWAL_ID DESC";

        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String st = rs.getString("STATUS");
                String stUpper = st != null ? st.trim().toUpperCase() : "PENDING REVIEW";

                totalCount++;
                if (stUpper.contains("PENDING") || stUpper.contains("VERIFICATION")) pendingCount++;
                else if (stUpper.equals("APPROVED") || stUpper.contains("PAYMENT REQUIRED") || stUpper.contains("CONFIRMATION")) awaitingPayCount++;
                else if (stUpper.equals("PAYMENT COMPLETED")) paidActionCount++;
                else if (stUpper.contains("COMPLETED")) completedCount++;

                Map row = new HashMap();
                int renId = rs.getInt("RENEWAL_ID");
                int vehId = rs.getInt("VEHICLE_ID");
                row.put("renewalId", Integer.valueOf(renId));
                row.put("vehicleId", Integer.valueOf(vehId));
                row.put("formattedId", String.format("REN-%03d", Integer.valueOf(renId)));
                row.put("renewalDate", rs.getDate("RENEWAL_DATE") != null ? rs.getDate("RENEWAL_DATE").toString() : "—");
                row.put("status", st != null ? st : "Pending Review");
                row.put("statusUpper", stUpper);
                row.put("pickupNotes", rs.getString("PICKUP_NOTES") != null ? rs.getString("PICKUP_NOTES").trim() : "");
                row.put("customerName", rs.getString("CUSTOMER_NAME") != null ? rs.getString("CUSTOMER_NAME") : "Customer");
                row.put("customerPhone", rs.getString("CUSTOMER_PHONE") != null ? rs.getString("CUSTOMER_PHONE") : "");
                row.put("customerEmail", rs.getString("CUSTOMER_EMAIL") != null ? rs.getString("CUSTOMER_EMAIL") : "");
                row.put("plateNumber", rs.getString("PLATE_NUMBER") != null ? rs.getString("PLATE_NUMBER") : "—");
                row.put("brand", rs.getString("BRAND") != null ? rs.getString("BRAND") : "");
                row.put("model", rs.getString("MODEL") != null ? rs.getString("MODEL") : "");
                row.put("vehicleType", rs.getString("VEHICLE_TYPE") != null ? rs.getString("VEHICLE_TYPE") : "Car");
                row.put("insuranceType", rs.getString("INSURANCE_TYPE") != null ? rs.getString("INSURANCE_TYPE") : "");
                row.put("coverageType", rs.getString("COVERAGE_TYPE") != null ? rs.getString("COVERAGE_TYPE") : "Comprehensive");
                row.put("price", Double.valueOf(rs.getDouble("PRICE_PER_YEAR")));
                row.put("custDocs", new ArrayList());
                row.put("adminDocs", new ArrayList());
                applications.add(row);
            }
        }

        // Ambil dokumen daripada jadual DOCUMENT sahaja
        if (!docCols.isEmpty()) {
            for (int i = 0; i != applications.size(); i++) {
                Map row = (Map) applications.get(i);
                int renId = ((Integer) row.get("renewalId")).intValue();
                int vehId = ((Integer) row.get("vehicleId")).intValue();
                List custDocs = (List) row.get("custDocs");
                List adminDocs = (List) row.get("adminDocs");
                Set seen = new HashSet();

                String q2 = docCols.contains("VEHICLE_ID")
                        ? "SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? OR (VEHICLE_ID = ? AND RENEWAL_ID IS NULL) ORDER BY DOCUMENT_ID DESC"
                        : "SELECT * FROM DOCUMENT WHERE RENEWAL_ID = ? ORDER BY DOCUMENT_ID DESC";
                try (PreparedStatement ps2 = conn.prepareStatement(q2)) {
                    ps2.setInt(1, renId);
                    if (docCols.contains("VEHICLE_ID")) ps2.setInt(2, vehId);
                    try (ResultSet rs2 = ps2.executeQuery()) {
                        ResultSetMetaData m2 = rs2.getMetaData();
                        int cc = m2.getColumnCount();
                        while (rs2.next()) {
                            Map d = new HashMap();
                            String up = "CUSTOMER";
                            for (int c = 1; c != cc + 1; c++) {
                                String cn = m2.getColumnName(c).toUpperCase();
                                String v = rs2.getString(c);
                                if (cn.contains("TYPE")) d.put("docType", v);
                                else if (cn.contains("NAME")) d.put("fileName", v);
                                else if (cn.contains("PATH") || cn.contains("URL")) d.put("filePath", v);
                                else if ("UPLOADED_BY".equals(cn) && v != null && !v.trim().isEmpty()) up = v.trim().toUpperCase();
                            }
                            String fp = d.get("filePath") != null ? d.get("filePath").toString() : "";
                            if (!fp.isEmpty() && !seen.contains(fp)) {
                                seen.add(fp);
                                if (d.get("docType") == null) d.put("docType", "Supporting Document");
                                if (d.get("fileName") == null) d.put("fileName", "Document.pdf");
                                if ("ADMIN".equals(up)) adminDocs.add(d);
                                else custDocs.add(d);
                            }
                        }
                    }
                } catch (SQLException ignored) {}
            }
        }
    } catch (Exception e) {
        flashError = "Error loading applications: " + e.getMessage();
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Application Management - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <style>
        html, body { font-family: 'Inter', sans-serif; margin: 0; padding: 0; background-color: #F5F6F8; color: #202124; }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Pickup & Additional Document Upload Modal (Application Management) -->
    <div id="quickDocModal" class="hidden fixed inset-0 z-50 flex items-center justify-center p-4">
        <div class="absolute inset-0 bg-black/50 backdrop-blur-sm" onclick="closeQuickDocModal()"></div>
        <div class="relative z-10 bg-white rounded-2xl shadow-2xl border border-[#E5E7EB] w-full max-w-2xl max-h-[90vh] flex flex-col overflow-hidden">
            <div class="flex items-center justify-between px-6 py-4 bg-[#F9FAFB] border-b border-[#E5E7EB] shrink-0">
                <div class="flex items-center gap-2.5">
                    <div class="w-9 h-9 rounded-xl bg-[#F5D001]/20 text-[#202124] flex items-center justify-center">
                        <i data-lucide="folder-open" class="w-4 h-4"></i>
                    </div>
                    <div>
                        <h3 class="font-poppins font-bold text-sm text-[#202124]">Pickup Info &amp; Additional Document Upload</h3>
                        <p id="quickDocSubtitle" class="text-xs text-[#6B7280]">REN-001</p>
                    </div>
                </div>
                <button type="button" onclick="closeQuickDocModal()" class="p-1.5 text-[#6B7280] hover:text-[#202124] hover:bg-[#ECEDEF] rounded-lg transition-colors">
                    <i data-lucide="x" class="w-4 h-4"></i>
                </button>
            </div>

            <div class="p-6 overflow-y-auto space-y-5">
                <!-- Upload Form Placed Prominently at Top for Pickup / Forgotten Settle Docs -->
                <form action="<%= ctx %>/AdminApplicationServlet" method="post" enctype="multipart/form-data"
                      class="p-4 bg-[#FEF9C3]/40 border border-[#F5D001] rounded-2xl space-y-3.5">
                    <input type="hidden" name="action" value="uploadDocs" />
                    <input type="hidden" name="renewalId" id="quickDocRenewalId" value="" />
                    <input type="hidden" name="redirect" value="/admin/applications.jsp" />

                    <div class="text-xs font-bold text-[#202124] uppercase tracking-wider flex items-center gap-1.5">
                        <i data-lucide="upload-cloud" class="w-4 h-4"></i>
                        Upload Pickup Info / Additional Document (Forgotten During Settle)
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div>
                            <label class="block text-xs font-semibold text-[#374151] mb-1">Additional Document Type</label>
                            <select name="docType" class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-xs focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                <option value="Road Tax Slip / Receipt">Road Tax Slip / Receipt</option>
                                <option value="Insurance Cover Note / Policy">Insurance Cover Note / Policy</option>
                                <option value="Official Payment Receipt">Official Payment Receipt</option>
                                <option value="Pickup Slip / Authorization">Pickup Slip / Authorization</option>
                            </select>
                        </div>

                        <div>
                            <label class="block text-xs font-semibold text-[#374151] mb-1">Attach File(s) (PDF, JPG, PNG)</label>
                            <input type="file" name="documentFiles" multiple accept=".pdf,.jpg,.jpeg,.png"
                                   class="w-full text-xs border border-[#D1D5DB] rounded-xl p-1.5 bg-white file:mr-2.5 file:py-1 file:px-2.5 file:rounded-lg file:border-0 file:text-xs file:font-semibold file:bg-[#202124] file:text-white hover:file:bg-black" />
                        </div>
                    </div>

                    <div>
                        <label class="block text-xs font-semibold text-[#374151] mb-1">Premise Pickup / Collection Information</label>
                        <textarea name="pickupNotes" id="quickDocPickupNotes" rows="2"
                                  placeholder="e.g. Physical Road Tax &amp; Grant ready for pickup at EnsureDrive HQ Counter 2 (9 AM - 5 PM)"
                                  class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-xs resize-none focus:outline-none focus:ring-2 focus:ring-[#2878C7]"></textarea>
                    </div>

                    <div class="flex justify-end gap-2">
                        <button type="submit"
                                class="px-4 py-2 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-colors">
                            Save Pickup &amp; Send Document
                        </button>
                    </div>
                </form>

                <!-- Admin Uploaded Official Documents -->
                <div>
                    <div class="text-xs font-bold text-emerald-700 uppercase tracking-wider mb-2 flex items-center gap-1.5">
                        <i data-lucide="shield-check" class="w-3.5 h-3.5"></i>
                        Issued Official Documents (Visible to Customer)
                    </div>
                    <div id="modalAdminDocsList" class="space-y-2"></div>
                </div>

                <!-- Customer Registered Vehicle Grant -->
                <div>
                    <div class="text-xs font-bold text-[#2878C7] uppercase tracking-wider mb-2 flex items-center gap-1.5">
                        <i data-lucide="user-check" class="w-3.5 h-3.5"></i>
                        Customer Registered Vehicle Grant (Geran / VOC)
                    </div>
                    <div id="modalCustDocsList" class="space-y-2"></div>
                </div>
            </div>
        </div>
    </div>

    <!-- Fullscreen Document Preview Modal -->
    <div id="adminDocPreviewModal"
         onclick="if(event.target === this) closeAdminDocPreview();"
         class="hidden fixed inset-0 z-[100] flex items-center justify-center bg-black/75 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl w-full max-w-4xl h-[85vh] flex flex-col shadow-2xl overflow-hidden">
            <div class="px-5 py-3.5 bg-[#202124] text-white flex items-center justify-between gap-3">
                <div class="flex items-center gap-2.5 min-w-0">
                    <i data-lucide="file-text" class="w-4 h-4 text-[#F5D001] shrink-0"></i>
                    <span id="adminPreviewTitle" class="font-poppins font-bold text-sm truncate">Document Preview</span>
                </div>
                <div class="flex items-center gap-2 shrink-0">
                    <a id="adminPreviewTabBtn" href="#" target="_blank" rel="noopener noreferrer"
                       class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-white/10 hover:bg-white/20 text-white rounded-lg text-xs font-semibold">
                        <i data-lucide="external-link" class="w-3.5 h-3.5"></i> Open Tab
                    </a>
                    <a id="adminPreviewDlBtn" href="#"
                       class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] rounded-lg text-xs font-bold">
                        <i data-lucide="download" class="w-3.5 h-3.5"></i> Download
                    </a>
                    <button type="button" onclick="closeAdminDocPreview()"
                            class="p-1.5 rounded-lg text-white/70 hover:text-white hover:bg-white/10">
                        <i data-lucide="x" class="w-4 h-4"></i>
                    </button>
                </div>
            </div>
            <div class="flex-1 bg-[#F5F6F8]">
                <iframe id="adminPreviewFrame" src="" class="w-full h-full border-0"></iframe>
            </div>
        </div>
    </div>

    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="applications" />
    </jsp:include>

    <main class="flex-1 overflow-y-auto min-w-0">
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">
            <div>
                <h1 class="font-poppins text-2xl font-bold text-[#202124] tracking-tight">Application Management</h1>
                <p class="text-[#6B7280] text-sm mt-0.5">
                    Process applications step-by-step and manage pickup instructions or additional renewal documents
                </p>
            </div>

            <% if (flashSuccess != null) { %>
                <div class="flex items-center gap-2.5 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-800 text-sm font-medium shadow-sm">
                    <i data-lucide="check-circle-2" class="w-4 h-4 text-emerald-600 shrink-0"></i>
                    <span><%= escHtml(flashSuccess) %></span>
                </div>
            <% } %>
            <% if (flashError != null) { %>
                <div class="flex items-center gap-2.5 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-800 text-sm font-medium shadow-sm">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-600 shrink-0"></i>
                    <span><%= escHtml(flashError) %></span>
                </div>
            <% } %>

            <!-- KPI Cards -->
            <div class="grid grid-cols-2 lg:grid-cols-5 gap-4">
                <a href="?status=ALL" class="bg-white border <%= "ALL".equalsIgnoreCase(statusFilter) ? "border-[#202124] ring-1 ring-[#202124]" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-[#6B7280] uppercase">Total</span>
                    <div class="font-poppins text-2xl font-bold text-[#202124] mt-1"><%= totalCount %></div>
                </a>
                <a href="?status=PENDING" class="bg-white border <%= "PENDING".equalsIgnoreCase(statusFilter) ? "border-amber-500 ring-1 ring-amber-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-amber-700 uppercase">Step 1: Pending</span>
                    <div class="font-poppins text-2xl font-bold text-amber-700 mt-1"><%= pendingCount %></div>
                </a>
                <a href="?status=AWAITING" class="bg-white border <%= "AWAITING".equalsIgnoreCase(statusFilter) ? "border-blue-500 ring-1 ring-blue-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-blue-700 uppercase">Step 2: Unpaid</span>
                    <div class="font-poppins text-2xl font-bold text-blue-700 mt-1"><%= awaitingPayCount %></div>
                </a>
                <a href="?status=PAID" class="bg-white border <%= "PAID".equalsIgnoreCase(statusFilter) ? "border-purple-500 ring-1 ring-purple-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-purple-700 uppercase">Step 3: Paid</span>
                    <div class="font-poppins text-2xl font-bold text-purple-700 mt-1"><%= paidActionCount %></div>
                </a>
                <a href="?status=COMPLETED" class="bg-white border <%= "COMPLETED".equalsIgnoreCase(statusFilter) ? "border-emerald-500 ring-1 ring-emerald-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-emerald-700 uppercase">Completed</span>
                    <div class="font-poppins text-2xl font-bold text-emerald-700 mt-1"><%= completedCount %></div>
                </a>
            </div>

            <!-- Table Container -->
            <div class="bg-white border border-[#E5E7EB] rounded-2xl shadow-sm overflow-hidden">
                <div class="p-4 bg-[#F9FAFB] border-b border-[#E5E7EB] flex flex-col lg:flex-row lg:items-center justify-between gap-3">
                    <div class="flex flex-wrap items-center gap-1.5">
                        <a href="?status=ALL" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "ALL".equalsIgnoreCase(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">All (<%= totalCount %>)</a>
                        <a href="?status=PENDING" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "PENDING".equalsIgnoreCase(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Pending (<%= pendingCount %>)</a>
                        <a href="?status=AWAITING" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "AWAITING".equalsIgnoreCase(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Awaiting Payment (<%= awaitingPayCount %>)</a>
                        <a href="?status=PAID" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "PAID".equalsIgnoreCase(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Paid (<%= paidActionCount %>)</a>
                        <a href="?status=COMPLETED" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "COMPLETED".equalsIgnoreCase(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Completed (<%= completedCount %>)</a>
                    </div>

                    <form method="get" class="flex items-center gap-2">
                        <input type="hidden" name="status" value="<%= escHtml(statusFilter) %>" />
                        <input type="text" name="q" value="<%= escHtml(searchQuery) %>" placeholder="Search REN ID, plate, name..."
                               class="w-60 px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-xs" />
                        <button type="submit" class="px-4 py-2 bg-[#202124] text-white font-semibold rounded-xl text-xs">Search</button>
                    </form>
                </div>

                <div class="overflow-x-auto">
                    <table class="w-full text-sm">
                        <thead>
                            <tr class="bg-[#F9FAFB]/60 border-b border-[#E5E7EB]">
                                <th class="text-left py-3.5 px-5 text-[11px] font-bold text-[#6B7280] uppercase">Application</th>
                                <th class="text-left py-3.5 px-4 text-[11px] font-bold text-[#6B7280] uppercase">Customer</th>
                                <th class="text-left py-3.5 px-4 text-[11px] font-bold text-[#6B7280] uppercase">Vehicle</th>
                                <th class="text-left py-3.5 px-4 text-[11px] font-bold text-[#6B7280] uppercase">Total</th>
                                <th class="text-left py-3.5 px-4 text-[11px] font-bold text-[#6B7280] uppercase">Status</th>
                                <th class="text-right py-3.5 px-5 text-[11px] font-bold text-[#6B7280] uppercase">Actions &amp; Pickup Docs</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-[#F3F4F6]">
                            <%
                                int displayed = 0;
                                for (int i = 0; i != applications.size(); i++) {
                                    Map app = (Map) applications.get(i);
                                    String stUpper = (String) app.get("statusUpper");
                                    String fId = (String) app.get("formattedId");
                                    String cName = (String) app.get("customerName");
                                    String plate = (String) app.get("plateNumber");

                                    if ("PENDING".equalsIgnoreCase(statusFilter) && !(stUpper.contains("PENDING") || stUpper.contains("VERIFICATION"))) continue;
                                    if ("AWAITING".equalsIgnoreCase(statusFilter) && !(stUpper.equals("APPROVED") || stUpper.contains("PAYMENT REQUIRED") || stUpper.contains("CONFIRMATION"))) continue;
                                    if ("PAID".equalsIgnoreCase(statusFilter) && !stUpper.equals("PAYMENT COMPLETED")) continue;
                                    if ("COMPLETED".equalsIgnoreCase(statusFilter) && !stUpper.contains("COMPLETED")) continue;

                                    if (!searchQuery.trim().isEmpty()) {
                                        String qLow = searchQuery.trim().toLowerCase();
                                        if (!(fId.toLowerCase().contains(qLow) || cName.toLowerCase().contains(qLow) || plate.toLowerCase().contains(qLow))) continue;
                                    }
                                    displayed++;

                                    int renId = ((Integer) app.get("renewalId")).intValue();
                                    String statusLabel = (String) app.get("status");
                                    double price = ((Double) app.get("price")).doubleValue();
                                    String pickupNotes = (String) app.get("pickupNotes");
                                    List custDocs = (List) app.get("custDocs");
                                    List adminDocs = (List) app.get("adminDocs");
                                    int totalDocsCount = custDocs.size() + adminDocs.size();
                                    boolean isTerminal = (stUpper.contains("COMPLETED") && !stUpper.equals("PAYMENT COMPLETED")) || stUpper.contains("REJECT");
                            %>
                                <tr class="hover:bg-[#F9FAFB] transition-colors">
                                    <td class="py-4 px-5">
                                        <a href="<%= ctx %>/admin/application-detail.jsp?id=<%= renId %>" class="font-mono font-bold text-xs text-[#202124] hover:text-[#2878C7] hover:underline">
                                            <%= escHtml(fId) %>
                                        </a>
                                        <div class="text-[11px] text-[#6B7280] mt-0.5"><%= escHtml((String) app.get("renewalDate")) %></div>
                                    </td>
                                    <td class="py-4 px-4">
                                        <div class="font-semibold text-[#202124] text-xs"><%= escHtml(cName) %></div>
                                        <div class="text-[11px] text-[#6B7280] mt-0.5"><%= escHtml(!((String) app.get("customerPhone")).isEmpty() ? (String) app.get("customerPhone") : (String) app.get("customerEmail")) %></div>
                                    </td>
                                    <td class="py-4 px-4">
                                        <span class="inline-block font-mono font-bold text-xs bg-[#F3F4F6] text-[#202124] border border-[#E5E7EB] px-2.5 py-0.5 rounded-md">
                                            <%= escHtml(plate) %>
                                        </span>
                                        <div class="text-[11px] text-[#6B7280] mt-1"><%= escHtml(app.get("brand") + " " + app.get("model")) %></div>
                                    </td>
                                    <td class="py-4 px-4 font-bold text-xs text-[#2878C7] whitespace-nowrap">
                                        <%= price > 0 ? "RM " + df.format(price) : "—" %>
                                    </td>
                                    <td class="py-4 px-4 whitespace-nowrap">
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-semibold border <%= getStatusBadgeClass(statusLabel) %>">
                                            <span class="w-1.5 h-1.5 rounded-full <%= getStatusDotClass(statusLabel) %>"></span>
                                            <%= escHtml(statusLabel) %>
                                        </span>
                                        <% if (!pickupNotes.isEmpty()) { %>
                                            <div class="text-[10px] text-emerald-700 font-semibold mt-1">Pickup Info Set</div>
                                        <% } %>
                                    </td>
                                    <td class="py-4 px-5 text-right whitespace-nowrap">
                                        <!-- Hidden Store for Pickup & Docs Modal -->
                                        <div id="docData_<%= renId %>" class="hidden">
                                            <div class="cust-docs-data">
                                                <% if (custDocs.isEmpty()) { %>
                                                    <div class="p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl text-xs text-[#6B7280]">No vehicle grant uploaded by customer.</div>
                                                <% } else {
                                                    for (int cIdx = 0; cIdx != custDocs.size(); cIdx++) {
                                                        Map d = (Map) custDocs.get(cIdx);
                                                        String fOnly = Paths.get((String) d.get("filePath")).getFileName().toString();
                                                        String vUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8") + "&mode=view";
                                                        String dUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8");
                                                %>
                                                    <div class="flex items-center justify-between gap-2 p-3 bg-blue-50/50 border border-blue-200 rounded-xl">
                                                        <div class="min-w-0">
                                                            <div class="font-bold text-xs text-[#202124] truncate"><%= escHtml((String) d.get("docType")) %></div>
                                                            <div class="text-[11px] text-[#6B7280] truncate"><%= escHtml((String) d.get("fileName")) %></div>
                                                        </div>
                                                        <div class="flex items-center gap-1.5 shrink-0">
                                                            <button type="button" onclick="openAdminDocPreview('<%= escJs(vUrl) %>', '<%= escJs(dUrl) %>', '<%= escJs((String) d.get("fileName")) %>')"
                                                                    class="px-2.5 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs">View</button>
                                                            <a href="<%= dUrl %>" class="px-2.5 py-1.5 bg-white border border-[#D1D5DB] text-[#202124] font-semibold rounded-lg text-xs">Download</a>
                                                        </div>
                                                    </div>
                                                <%  }
                                                } %>
                                            </div>
                                            <div class="admin-docs-data">
                                                <% if (adminDocs.isEmpty()) { %>
                                                    <div class="p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl text-xs text-[#6B7280]">No official documents uploaded yet.</div>
                                                <% } else {
                                                    for (int aIdx = 0; aIdx != adminDocs.size(); aIdx++) {
                                                        Map d = (Map) adminDocs.get(aIdx);
                                                        String fOnly = Paths.get((String) d.get("filePath")).getFileName().toString();
                                                        String vUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8") + "&mode=view";
                                                        String dUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8");
                                                %>
                                                    <div class="flex items-center justify-between gap-2 p-3 bg-emerald-50/50 border border-emerald-200 rounded-xl">
                                                        <div class="min-w-0">
                                                            <div class="font-bold text-xs text-[#202124] truncate"><%= escHtml((String) d.get("docType")) %></div>
                                                            <div class="text-[11px] text-[#6B7280] truncate"><%= escHtml((String) d.get("fileName")) %></div>
                                                        </div>
                                                        <div class="flex items-center gap-1.5 shrink-0">
                                                            <button type="button" onclick="openAdminDocPreview('<%= escJs(vUrl) %>', '<%= escJs(dUrl) %>', '<%= escJs((String) d.get("fileName")) %>')"
                                                                    class="px-2.5 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs">View</button>
                                                            <a href="<%= dUrl %>" class="px-2.5 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-lg text-xs">Download</a>
                                                        </div>
                                                    </div>
                                                <%  }
                                                } %>
                                            </div>
                                            <textarea class="pickup-notes-data"><%= escHtml(pickupNotes) %></textarea>
                                        </div>

                                        <div class="inline-flex items-center gap-1.5">
                                            <a href="<%= ctx %>/admin/application-detail.jsp?id=<%= renId %>"
                                               class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm">
                                                <i data-lucide="arrow-up-right" class="w-3.5 h-3.5"></i>
                                                <%= stUpper.equals("PAYMENT COMPLETED") ? "Step 3: Settle" : "Process Steps" %>
                                            </a>

                                            <button type="button"
                                                    onclick="openQuickDocModal(<%= renId %>, '<%= escJs(fId + " • " + plate) %>')"
                                                    class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#202124] text-white font-semibold rounded-xl text-xs hover:bg-black"
                                                    title="Upload Pickup Info or Forgotten Settle Docs">
                                                <i data-lucide="upload" class="w-3.5 h-3.5 text-[#F5D001]"></i>
                                                <span>Pickup / Docs (<%= totalDocsCount %>)</span>
                                            </button>

                                            <% if (isTerminal) { %>
                                                <form action="<%= ctx %>/AdminApplicationServlet" method="post" class="inline"
                                                      onsubmit="return confirm('Delete application <%= escJs(fId) %> permanently?');">
                                                    <input type="hidden" name="action" value="deleteApplication" />
                                                    <input type="hidden" name="renewalId" value="<%= renId %>" />
                                                    <input type="hidden" name="redirect" value="/admin/applications.jsp" />
                                                    <button type="submit" class="p-1.5 bg-red-50 text-red-600 border border-red-200 rounded-xl hover:bg-red-100">
                                                        <i data-lucide="trash-2" class="w-3.5 h-3.5"></i>
                                                    </button>
                                                </form>
                                            <% } %>
                                        </div>
                                    </td>
                                </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </main>

    <script>
        lucide.createIcons();

        function openQuickDocModal(renId, label) {
            document.getElementById('quickDocRenewalId').value = renId;
            document.getElementById('quickDocSubtitle').textContent = label;
            var store = document.getElementById('docData_' + renId);
            if (store) {
                document.getElementById('modalCustDocsList').innerHTML = store.querySelector('.cust-docs-data').innerHTML;
                document.getElementById('modalAdminDocsList').innerHTML = store.querySelector('.admin-docs-data').innerHTML;
                document.getElementById('quickDocPickupNotes').value = store.querySelector('.pickup-notes-data').value || '';
            }
            document.getElementById('quickDocModal').classList.remove('hidden');
            lucide.createIcons();
        }

        function closeQuickDocModal() {
            document.getElementById('quickDocModal').classList.add('hidden');
        }

        function openAdminDocPreview(viewUrl, dlUrl, title) {
            document.getElementById('adminPreviewTitle').textContent = title || 'Document Preview';
            document.getElementById('adminPreviewFrame').src = viewUrl;
            document.getElementById('adminPreviewTabBtn').href = viewUrl;
            document.getElementById('adminPreviewDlBtn').href = dlUrl;
            document.getElementById('adminDocPreviewModal').classList.remove('hidden');
        }

        function closeAdminDocPreview() {
            document.getElementById('adminDocPreviewModal').classList.add('hidden');
            document.getElementById('adminPreviewFrame').src = '';
        }
    </script>
</body>
</html>