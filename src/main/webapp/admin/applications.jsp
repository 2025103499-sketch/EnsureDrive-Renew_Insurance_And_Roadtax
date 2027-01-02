<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.text.DecimalFormat, java.net.URLEncoder, java.time.*, java.time.format.DateTimeFormatter, com.ensuredrive.util.DBConnection" %>
<%!
    public static class AppDoc {
        String docType = "Supporting Document";
        String fileName = "Document.pdf";
        String fileOnly = "";
    }

    public static class AppRow {
        int renewalId;
        int vehicleId;
        String formattedId = "";
        String renewalDate = "—";
        String status = "Pending Review";
        int stage = 1;
        String pickupNotes = "";
        String customerName = "Customer";
        String customerPhone = "";
        String customerEmail = "";
        String plateNumber = "—";
        String brand = "";
        String model = "";
        String vehicleType = "Car";
        String insuranceType = "";
        String coverageType = "Comprehensive";
        double price;
        String paymentRef = "";
        boolean isDemoPayment;
        List<AppDoc> custDocs = new ArrayList<AppDoc>();
        List<AppDoc> adminDocs = new ArrayList<AppDoc>();
    }

    public int getWorkflowStage(String status) {
        if (status == null) return 1;
        String s = status.trim().toUpperCase(Locale.US);
        if (s.contains("REJECT")) return -1;
        if (s.contains("RENEWAL COMPLETED") || s.equals("COMPLETED")) return 4;
        if (s.contains("PAYMENT COMPLETED") || s.equals("PAID")) return 3;
        if (s.equals("APPROVED") || s.contains("PAYMENT REQUIRED")) return 2;
        return 1;
    }

    public String getStatusBadgeClass(String status) {
        if (status == null) return "bg-amber-50 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase(Locale.US);
        if (s.contains("reject")) return "bg-red-50 text-red-700 border-red-200";
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-50 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed") || s.equals("paid")) return "bg-purple-50 text-purple-700 border-purple-200";
        if (s.equals("approved") || s.contains("payment required")) return "bg-blue-50 text-blue-700 border-blue-200";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-50 text-indigo-700 border-indigo-200";
        return "bg-amber-50 text-amber-700 border-amber-200";
    }

    public String getStatusDotClass(String status) {
        if (status == null) return "bg-amber-500";
        String s = status.trim().toLowerCase(Locale.US);
        if (s.contains("reject")) return "bg-red-500";
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-500";
        if (s.contains("payment completed") || s.equals("paid")) return "bg-purple-500";
        if (s.equals("approved") || s.contains("payment required")) return "bg-blue-500";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-500";
        return "bg-amber-500";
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

    public String extractFileName(String path) {
        if (path == null) return "";
        String trimmed = path.trim();
        if (trimmed.isEmpty() || "#pickup-info".equalsIgnoreCase(trimmed)) return "";
        int idx = Math.max(trimmed.lastIndexOf('/'), trimmed.lastIndexOf('\\'));
        String name = (idx >= 0) ? trimmed.substring(idx + 1).trim() : trimmed;
        if (name.isEmpty() || ".".equals(name) || "..".equals(name)) return "";
        return name;
    }

    public String formatSubmissionDate(Object rawObj, ZoneId zone) {
        if (rawObj == null) return "—";
        DateTimeFormatter dateFmt = DateTimeFormatter.ofPattern("yyyy-MM-dd", Locale.ENGLISH);
        try {
            if (rawObj instanceof java.sql.Date) {
                return ((java.sql.Date) rawObj).toLocalDate().format(dateFmt);
            }
            if (rawObj instanceof java.sql.Timestamp) {
                return ((java.sql.Timestamp) rawObj).toInstant().atZone(zone).toLocalDate().format(dateFmt);
            }
            if (rawObj instanceof OffsetDateTime) {
                return ((OffsetDateTime) rawObj).atZoneSameInstant(zone).toLocalDate().format(dateFmt);
            }
            if (rawObj instanceof LocalDateTime) {
                return ((LocalDateTime) rawObj).toLocalDate().format(dateFmt);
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

    public void addDocUnique(List<AppDoc> target, Set<String> seenKeys, AppDoc doc) {
        String key = doc.fileOnly.toLowerCase(Locale.US);
        if (!seenKeys.contains(key)) {
            seenKeys.add(key);
            target.add(doc);
        }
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
    session.removeAttribute("flashSuccess");
    session.removeAttribute("flashError");

    String rawStatusFilter = request.getParameter("status");
    String statusFilter = (rawStatusFilter != null) ? rawStatusFilter.trim().toUpperCase(Locale.US) : "ALL";
    if (!"ALL".equals(statusFilter) && !"PENDING".equals(statusFilter) && !"AWAITING".equals(statusFilter)
            && !"PAID".equals(statusFilter) && !"COMPLETED".equals(statusFilter) && !"REJECTED".equals(statusFilter)) {
        statusFilter = "ALL";
    }

    String searchQuery = request.getParameter("q");
    if (searchQuery == null) searchQuery = "";
    String encodedQuery = !searchQuery.trim().isEmpty()
            ? "&q=" + URLEncoder.encode(searchQuery.trim(), "UTF-8") : "";
    String currentRedirect = "ALL".equals(statusFilter)
            ? "/admin/applications.jsp"
            : "/admin/applications.jsp?status=" + statusFilter;

    ZoneId MYT = ZoneId.of("Asia/Kuala_Lumpur");
    DecimalFormat df = new DecimalFormat("#,##0.00");

    List<AppRow> applications = new ArrayList<AppRow>();
    int totalCount = 0, pendingCount = 0, awaitingPayCount = 0, paidActionCount = 0, completedCount = 0, rejectedCount = 0;

    try (Connection conn = DBConnection.getConnection()) {
        Set<String> custCols = new HashSet<String>();
        Set<String> vehCols  = new HashSet<String>();
        Set<String> insCols  = new HashSet<String>();
        Set<String> renCols  = new HashSet<String>();
        Set<String> payCols  = new HashSet<String>();
        Map<String, String> docColTypes = new LinkedHashMap<String, String>();

        String metaSql = "SELECT table_name, column_name, data_type FROM information_schema.columns " +
                         "WHERE table_schema = current_schema() " +
                         "AND LOWER(table_name) IN ('customer', 'vehicle', 'insurance', 'renewal', 'document', 'payment') " +
                         "ORDER BY ordinal_position";
        try (PreparedStatement psMeta = conn.prepareStatement(metaSql);
             ResultSet rsMeta = psMeta.executeQuery()) {
            while (rsMeta.next()) {
                String tbl = rsMeta.getString(1).toUpperCase(Locale.US);
                String col = rsMeta.getString(2).toUpperCase(Locale.US);
                String typ = rsMeta.getString(3) != null ? rsMeta.getString(3).toLowerCase(Locale.US) : "";
                if ("CUSTOMER".equals(tbl)) custCols.add(col);
                else if ("VEHICLE".equals(tbl)) vehCols.add(col);
                else if ("INSURANCE".equals(tbl)) insCols.add(col);
                else if ("RENEWAL".equals(tbl)) renCols.add(col);
                else if ("PAYMENT".equals(tbl)) payCols.add(col);
                else if ("DOCUMENT".equals(tbl)) docColTypes.put(col, typ);
            }
        }

        if (!renCols.isEmpty() && renCols.contains("RENEWAL_ID")) {
            boolean hasCust = !custCols.isEmpty() && renCols.contains("CUSTOMER_ID") && custCols.contains("CUSTOMER_ID");
            boolean hasVeh  = !vehCols.isEmpty() && renCols.contains("VEHICLE_ID") && vehCols.contains("VEHICLE_ID");
            boolean hasIns  = !insCols.isEmpty() && renCols.contains("INSURANCE_ID") && insCols.contains("INSURANCE_ID");

            String vehIdExpr = renCols.contains("VEHICLE_ID") ? "COALESCE(r.VEHICLE_ID, 0)" : "0";
            String dateExpr  = renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE"
                             : (renCols.contains("CREATED_AT") ? "r.CREATED_AT" : "NULL");
            String statExpr  = renCols.contains("STATUS") ? "COALESCE(r.STATUS, 'Pending Review')" : "'Pending Review'";
            String pickupCol = renCols.contains("PICKUP_NOTES") ? "r.PICKUP_NOTES" : "NULL";

            String nameExpr  = (hasCust && custCols.contains("NAME")) ? "c.NAME"
                             : ((hasCust && custCols.contains("FULL_NAME")) ? "c.FULL_NAME" : "'Customer'");
            String phoneExpr = (hasCust && custCols.contains("PHONE_NUM")) ? "c.PHONE_NUM"
                             : ((hasCust && custCols.contains("PHONE_NUMBER")) ? "c.PHONE_NUMBER"
                             : ((hasCust && custCols.contains("PHONE")) ? "c.PHONE"
                             : ((hasCust && custCols.contains("PHONE_NO")) ? "c.PHONE_NO" : "NULL")));
            String emailExpr = (hasCust && custCols.contains("EMAIL")) ? "c.EMAIL" : "NULL";

            String plateExpr = (hasVeh && vehCols.contains("PLATE_NUMBER")) ? "v.PLATE_NUMBER" : "NULL";
            String brandExpr = (hasVeh && vehCols.contains("BRAND")) ? "v.BRAND" : "NULL";
            String modelExpr = (hasVeh && vehCols.contains("MODEL")) ? "v.MODEL" : "NULL";
            String vTypeExpr = (hasVeh && vehCols.contains("VEHICLE_TYPE")) ? "v.VEHICLE_TYPE" : "'Car'";

            String insTypeExpr = (hasIns && insCols.contains("INSURANCE_TYPE")) ? "i.INSURANCE_TYPE" : "NULL";
            String covTypeExpr = (hasIns && insCols.contains("COVERAGE_TYPE")) ? "i.COVERAGE_TYPE" : "NULL";
            String priceExpr   = (hasIns && insCols.contains("PRICE_PER_YEAR")) ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                               : ((hasIns && insCols.contains("PRICE")) ? "COALESCE(i.PRICE, 0)" : "0");

            StringBuilder sql = new StringBuilder();
            sql.append("SELECT r.RENEWAL_ID, ")
               .append(vehIdExpr).append(" AS VEHICLE_ID, ")
               .append(dateExpr).append(" AS RENEWAL_DATE, ")
               .append(statExpr).append(" AS STATUS, ")
               .append(pickupCol).append(" AS PICKUP_NOTES, ")
               .append(nameExpr).append(" AS CUSTOMER_NAME, ")
               .append(phoneExpr).append(" AS CUSTOMER_PHONE, ")
               .append(emailExpr).append(" AS CUSTOMER_EMAIL, ")
               .append(plateExpr).append(" AS PLATE_NUMBER, ")
               .append(brandExpr).append(" AS BRAND, ")
               .append(modelExpr).append(" AS MODEL, ")
               .append(vTypeExpr).append(" AS VEHICLE_TYPE, ")
               .append(insTypeExpr).append(" AS INSURANCE_TYPE, ")
               .append(covTypeExpr).append(" AS COVERAGE_TYPE, ")
               .append(priceExpr).append(" AS PRICE_PER_YEAR ")
               .append("FROM RENEWAL r ");
            if (hasCust) sql.append("LEFT JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID ");
            if (hasVeh)  sql.append("LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID ");
            if (hasIns)  sql.append("LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID ");
            sql.append("ORDER BY r.RENEWAL_ID DESC");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString());
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    AppRow row = new AppRow();
                    row.renewalId = rs.getInt("RENEWAL_ID");
                    row.vehicleId = rs.getInt("VEHICLE_ID");
                    row.formattedId = String.format(Locale.US, "REN-%03d", Integer.valueOf(row.renewalId));
                    row.renewalDate = formatSubmissionDate(rs.getObject("RENEWAL_DATE"), MYT);
                    row.status = safeStr(rs.getString("STATUS"), "Pending Review");
                    row.stage = getWorkflowStage(row.status);
                    row.pickupNotes = safeStr(rs.getString("PICKUP_NOTES"), "");
                    row.customerName = safeStr(rs.getString("CUSTOMER_NAME"), "Customer");
                    row.customerPhone = safeStr(rs.getString("CUSTOMER_PHONE"), "");
                    row.customerEmail = safeStr(rs.getString("CUSTOMER_EMAIL"), "");
                    row.plateNumber = safeStr(rs.getString("PLATE_NUMBER"), "—");
                    row.brand = safeStr(rs.getString("BRAND"), "");
                    row.model = safeStr(rs.getString("MODEL"), "");
                    row.vehicleType = safeStr(rs.getString("VEHICLE_TYPE"), "Car");
                    row.insuranceType = safeStr(rs.getString("INSURANCE_TYPE"), "");
                    row.coverageType = safeStr(rs.getString("COVERAGE_TYPE"), "Comprehensive");
                    row.price = rs.getDouble("PRICE_PER_YEAR");

                    totalCount++;
                    if (row.stage == 1) pendingCount++;
                    else if (row.stage == 2) awaitingPayCount++;
                    else if (row.stage == 3) paidActionCount++;
                    else if (row.stage == 4) completedCount++;
                    else if (row.stage == -1) rejectedCount++;

                    applications.add(row);
                }
            }
        }

        // 1 query untuk rujukan bayaran & penanda DEMO (mengelakkan N+1)
        Map<Integer, String> payRefByRen = new HashMap<Integer, String>();
        Set<Integer> demoPayRenIds = new HashSet<Integer>();
        if (!payCols.isEmpty() && payCols.contains("RENEWAL_ID")) {
            String amtExpr  = payCols.contains("AMOUNT") ? "COALESCE(AMOUNT, 0)"
                            : (payCols.contains("TOTAL_AMOUNT") ? "COALESCE(TOTAL_AMOUNT, 0)" : "0");
            String statExpr = payCols.contains("STATUS") ? "STATUS"
                            : (payCols.contains("PAYMENT_STATUS") ? "PAYMENT_STATUS" : "'Completed'");
            String refExpr  = payCols.contains("PAYMENT_REF") ? "PAYMENT_REF"
                            : (payCols.contains("REFERENCE_NO") ? "REFERENCE_NO"
                            : (payCols.contains("TRANSACTION_ID") ? "TRANSACTION_ID" : "NULL"));
            String methExpr = payCols.contains("PAYMENT_METHOD") ? "PAYMENT_METHOD"
                            : (payCols.contains("METHOD") ? "METHOD" : "NULL");
            String ordPrefix = payCols.contains("PAYMENT_DATE") ? "PAYMENT_DATE DESC NULLS LAST, "
                             : (payCols.contains("PAID_DATE") ? "PAID_DATE DESC NULLS LAST, " : "");
            String ordTie    = payCols.contains("PAYMENT_ID") ? "PAYMENT_ID DESC" : "RENEWAL_ID DESC";

            String paySql = "SELECT RENEWAL_ID, " + amtExpr + " AS P_AMT, " + statExpr + " AS P_STAT, " +
                            refExpr + " AS P_REF, " + methExpr + " AS P_METH FROM PAYMENT ORDER BY " + ordPrefix + ordTie;
            try (PreparedStatement psP = conn.prepareStatement(paySql);
                 ResultSet rsP = psP.executeQuery()) {
                while (rsP.next()) {
                    int rId = rsP.getInt("RENEWAL_ID");
                    if (rsP.wasNull() || rId <= 0 || payRefByRen.containsKey(rId)) continue;
                    String pStat = safeStr(rsP.getString("P_STAT"), "Completed");
                    double pAmt = rsP.getDouble("P_AMT");
                    if (!isValidPaidStatus(pStat) || pAmt <= 0) continue;

                    String pRef = safeStr(rsP.getString("P_REF"), "");
                    String pMeth = safeStr(rsP.getString("P_METH"), "");
                    payRefByRen.put(rId, pRef);
                    if (pRef.toUpperCase(Locale.US).startsWith("DEMO-")
                            || pMeth.toUpperCase(Locale.US).contains("[DEMO]")) {
                        demoPayRenIds.add(rId);
                    }
                }
            } catch (SQLException ignored) {}
        }

        // 1 query sahaja untuk semua dokumen — lajur BYTEA/FILE_DATA dikecualikan supaya memori selamat
        Map<Integer, List<AppDoc>> custDocsByRen  = new HashMap<Integer, List<AppDoc>>();
        Map<Integer, List<AppDoc>> adminDocsByRen = new HashMap<Integer, List<AppDoc>>();
        Map<Integer, List<AppDoc>> custDocsByVeh  = new HashMap<Integer, List<AppDoc>>();
        Map<Integer, List<AppDoc>> adminDocsByVeh = new HashMap<Integer, List<AppDoc>>();

        Set<String> docCols = docColTypes.keySet();
        if (!docCols.isEmpty() && docCols.contains("RENEWAL_ID")) {
            List<String> safeSelect = new ArrayList<String>();
            for (Map.Entry<String, String> entry : docColTypes.entrySet()) {
                String cName = entry.getKey();
                String cType = entry.getValue();
                if (cType.contains("bytea") || cType.contains("blob")) continue;
                if ("FILE_DATA".equals(cName) || "FILE_BYTES".equals(cName) || "CONTENT".equals(cName) || "DOCUMENT_DATA".equals(cName)) continue;
                safeSelect.add(cName);
            }

            if (!safeSelect.isEmpty()) {
                String docOrderCol = docCols.contains("DOCUMENT_ID") ? "DOCUMENT_ID" : "RENEWAL_ID";
                String docSql = "SELECT " + String.join(", ", safeSelect) + " FROM DOCUMENT ORDER BY " + docOrderCol + " DESC";

                try (PreparedStatement psDoc = conn.prepareStatement(docSql);
                     ResultSet rsDoc = psDoc.executeQuery()) {
                    ResultSetMetaData meta = rsDoc.getMetaData();
                    int cc = meta.getColumnCount();
                    boolean hasVehCol = docCols.contains("VEHICLE_ID");

                    while (rsDoc.next()) {
                        int dRenId = rsDoc.getInt("RENEWAL_ID");
                        boolean renIsNull = rsDoc.wasNull();
                        int dVehId = 0;
                        if (hasVehCol) {
                            dVehId = rsDoc.getInt("VEHICLE_ID");
                            if (rsDoc.wasNull()) dVehId = 0;
                        }

                        String docTypeVal = null;
                        String fileNameVal = null;
                        String filePathVal = null;
                        String uploader = "CUSTOMER";

                        for (int c = 1; c <= cc; c++) {
                            String cn = meta.getColumnName(c).toUpperCase(Locale.US);
                            String v = rsDoc.getString(c);
                            if (v == null || v.trim().isEmpty()) continue;
                            String trimmed = v.trim();

                            if ("DOCUMENT_TYPE".equals(cn) || "DOC_TYPE".equals(cn)) docTypeVal = trimmed;
                            else if ("FILE_NAME".equals(cn) || "ORIGINAL_NAME".equals(cn) || "DOCUMENT_NAME".equals(cn)) fileNameVal = trimmed;
                            else if ("FILE_PATH".equals(cn) || "DOCUMENT_PATH".equals(cn) || "FILE_URL".equals(cn) || "DOCUMENT_URL".equals(cn)) filePathVal = trimmed;
                            else if ("UPLOADED_BY".equals(cn)) uploader = trimmed.toUpperCase(Locale.US);
                        }

                        for (int c = 1; c <= cc; c++) {
                            String cn = meta.getColumnName(c).toUpperCase(Locale.US);
                            String v = rsDoc.getString(c);
                            if (v == null || v.trim().isEmpty()) continue;
                            String trimmed = v.trim();

                            if (docTypeVal == null && cn.contains("TYPE") && !cn.contains("MIME") && !cn.contains("CONTENT")) {
                                docTypeVal = trimmed;
                            } else if (fileNameVal == null && cn.contains("NAME") && !cn.contains("USER") && !cn.contains("CUSTOMER")) {
                                fileNameVal = trimmed;
                            } else if (filePathVal == null && (cn.contains("PATH") || cn.contains("URL"))) {
                                filePathVal = trimmed;
                            }
                        }

                        String fileOnly = extractFileName(filePathVal);
                        if (fileOnly.isEmpty()) continue;

                        AppDoc doc = new AppDoc();
                        doc.docType = (docTypeVal != null) ? docTypeVal : ("ADMIN".equals(uploader) ? "Official Renewal Document" : "Supporting Document");
                        doc.fileName = (fileNameVal != null) ? fileNameVal : fileOnly;
                        doc.fileOnly = fileOnly;

                        if (!renIsNull && dRenId > 0) {
                            Map<Integer, List<AppDoc>> bucket = "ADMIN".equals(uploader) ? adminDocsByRen : custDocsByRen;
                            List<AppDoc> list = bucket.get(dRenId);
                            if (list == null) { list = new ArrayList<AppDoc>(); bucket.put(dRenId, list); }
                            list.add(doc);
                        } else if (dVehId > 0) {
                            Map<Integer, List<AppDoc>> bucket = "ADMIN".equals(uploader) ? adminDocsByVeh : custDocsByVeh;
                            List<AppDoc> list = bucket.get(dVehId);
                            if (list == null) { list = new ArrayList<AppDoc>(); bucket.put(dVehId, list); }
                            list.add(doc);
                        }
                    }
                } catch (SQLException ignored) {}
            }
        }

        // Padankan bayaran & dokumen kepada setiap baris permohonan
        for (AppRow row : applications) {
            if (payRefByRen.containsKey(row.renewalId)) {
                row.paymentRef = payRefByRen.get(row.renewalId);
                row.isDemoPayment = demoPayRenIds.contains(row.renewalId);
            }

            Set<String> seenCust = new HashSet<String>();
            Set<String> seenAdmin = new HashSet<String>();

            List<AppDoc> renCust = custDocsByRen.get(row.renewalId);
            if (renCust != null) {
                for (AppDoc d : renCust) addDocUnique(row.custDocs, seenCust, d);
            }
            if (row.vehicleId > 0) {
                List<AppDoc> vehCust = custDocsByVeh.get(row.vehicleId);
                if (vehCust != null) {
                    for (AppDoc d : vehCust) addDocUnique(row.custDocs, seenCust, d);
                }
            }

            List<AppDoc> renAdmin = adminDocsByRen.get(row.renewalId);
            if (renAdmin != null) {
                for (AppDoc d : renAdmin) addDocUnique(row.adminDocs, seenAdmin, d);
            }
            if (row.vehicleId > 0) {
                List<AppDoc> vehAdmin = adminDocsByVeh.get(row.vehicleId);
                if (vehAdmin != null) {
                    for (AppDoc d : vehAdmin) addDocUnique(row.adminDocs, seenAdmin, d);
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        flashError = "Unable to load applications from database. Please check server logs.";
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
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <style>
        html, body { font-family: 'Inter', sans-serif; margin: 0; padding: 0; background-color: #F5F6F8; color: #202124; }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Pickup & Additional Document Upload Modal -->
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
                <form action="<%= escHtml(ctx) %>/AdminApplicationServlet" method="post" enctype="multipart/form-data"
                      class="p-4 bg-[#FEF9C3]/40 border border-[#F5D001] rounded-2xl space-y-3.5">
                    <input type="hidden" name="action" value="uploadDocs" />
                    <input type="hidden" name="renewalId" id="quickDocRenewalId" value="" />
                    <input type="hidden" name="redirect" value="<%= escHtml(currentRedirect) %>" />

                    <div class="text-xs font-bold text-[#202124] uppercase tracking-wider flex items-center gap-1.5">
                        <i data-lucide="upload-cloud" class="w-4 h-4"></i>
                        Upload Pickup Info / Additional Document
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
                            <label class="block text-xs font-semibold text-[#374151] mb-1">Attach File(s) (PDF, JPG, PNG, WEBP, DOC/DOCX &bull; Max 15MB)</label>
                            <input type="file" id="quickDocFiles" name="documentFiles" multiple accept=".pdf,.jpg,.jpeg,.png,.webp,.doc,.docx"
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

                <div>
                    <div class="text-xs font-bold text-emerald-700 uppercase tracking-wider mb-2 flex items-center gap-1.5">
                        <i data-lucide="shield-check" class="w-3.5 h-3.5"></i>
                        Issued Official Documents (Visible to Customer)
                    </div>
                    <div id="modalAdminDocsList" class="space-y-2"></div>
                </div>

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

    <!-- Fullscreen Document Preview Modal (PDF / Image) -->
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
            <div class="flex-1 bg-[#F5F6F8] relative overflow-auto flex items-center justify-center">
                <iframe id="adminPreviewFrame" src="" class="w-full h-full border-0"></iframe>
                <img id="adminPreviewImg" src="" alt="Document Preview" class="hidden max-w-full max-h-full object-contain p-4" />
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
                <a href="?status=ALL<%= escHtml(encodedQuery) %>" class="bg-white border <%= "ALL".equals(statusFilter) ? "border-[#202124] ring-1 ring-[#202124]" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-[#6B7280] uppercase">Total</span>
                    <div class="font-poppins text-2xl font-bold text-[#202124] mt-1"><%= totalCount %></div>
                </a>
                <a href="?status=PENDING<%= escHtml(encodedQuery) %>" class="bg-white border <%= "PENDING".equals(statusFilter) ? "border-amber-500 ring-1 ring-amber-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-amber-700 uppercase">Step 1: Pending</span>
                    <div class="font-poppins text-2xl font-bold text-amber-700 mt-1"><%= pendingCount %></div>
                </a>
                <a href="?status=AWAITING<%= escHtml(encodedQuery) %>" class="bg-white border <%= "AWAITING".equals(statusFilter) ? "border-blue-500 ring-1 ring-blue-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-blue-700 uppercase">Step 2: Unpaid</span>
                    <div class="font-poppins text-2xl font-bold text-blue-700 mt-1"><%= awaitingPayCount %></div>
                </a>
                <a href="?status=PAID<%= escHtml(encodedQuery) %>" class="bg-white border <%= "PAID".equals(statusFilter) ? "border-purple-500 ring-1 ring-purple-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-purple-700 uppercase">Step 3: Paid</span>
                    <div class="font-poppins text-2xl font-bold text-purple-700 mt-1"><%= paidActionCount %></div>
                </a>
                <a href="?status=COMPLETED<%= escHtml(encodedQuery) %>" class="bg-white border <%= "COMPLETED".equals(statusFilter) ? "border-emerald-500 ring-1 ring-emerald-500" : "border-[#E5E7EB]" %> rounded-2xl p-4 shadow-sm">
                    <span class="text-[11px] font-bold text-emerald-700 uppercase">Completed</span>
                    <div class="font-poppins text-2xl font-bold text-emerald-700 mt-1"><%= completedCount %></div>
                </a>
            </div>

            <!-- Table Container -->
            <div class="bg-white border border-[#E5E7EB] rounded-2xl shadow-sm overflow-hidden">
                <div class="p-4 bg-[#F9FAFB] border-b border-[#E5E7EB] flex flex-col lg:flex-row lg:items-center justify-between gap-3">
                    <div class="flex flex-wrap items-center gap-1.5">
                        <a href="?status=ALL<%= escHtml(encodedQuery) %>" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "ALL".equals(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">All (<%= totalCount %>)</a>
                        <a href="?status=PENDING<%= escHtml(encodedQuery) %>" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "PENDING".equals(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Pending (<%= pendingCount %>)</a>
                        <a href="?status=AWAITING<%= escHtml(encodedQuery) %>" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "AWAITING".equals(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Awaiting Payment (<%= awaitingPayCount %>)</a>
                        <a href="?status=PAID<%= escHtml(encodedQuery) %>" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "PAID".equals(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Paid (<%= paidActionCount %>)</a>
                        <a href="?status=COMPLETED<%= escHtml(encodedQuery) %>" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "COMPLETED".equals(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Completed (<%= completedCount %>)</a>
                        <a href="?status=REJECTED<%= escHtml(encodedQuery) %>" class="px-3.5 py-1.5 rounded-xl text-xs font-bold <%= "REJECTED".equals(statusFilter) ? "bg-[#F5D001] text-[#202124]" : "bg-white text-[#6B7280] border border-[#E5E7EB]" %>">Rejected (<%= rejectedCount %>)</a>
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
                                String qLow = searchQuery.trim().toLowerCase(Locale.US);

                                for (AppRow app : applications) {
                                    if ("PENDING".equals(statusFilter) && app.stage != 1) continue;
                                    if ("AWAITING".equals(statusFilter) && app.stage != 2) continue;
                                    if ("PAID".equals(statusFilter) && app.stage != 3) continue;
                                    if ("COMPLETED".equals(statusFilter) && app.stage != 4) continue;
                                    if ("REJECTED".equals(statusFilter) && app.stage != -1) continue;

                                    if (!qLow.isEmpty()) {
                                        String haystack = (app.formattedId + " " + app.customerName + " " + app.customerEmail + " " +
                                                           app.plateNumber + " " + app.brand + " " + app.model + " " + app.paymentRef).toLowerCase(Locale.US);
                                        if (!haystack.contains(qLow)) continue;
                                    }
                                    displayed++;

                                    int totalDocsCount = app.custDocs.size() + app.adminDocs.size();
                                    boolean isTerminal = (app.stage == 4 || app.stage == -1);
                                    String actionLabel = (app.stage == 3) ? "Step 3: Settle"
                                                       : (app.stage == 1 ? "Review & Quote" : "View Details");
                                    String contactText = !app.customerPhone.isEmpty() ? app.customerPhone : (!app.customerEmail.isEmpty() ? app.customerEmail : "—");
                            %>
                                <tr class="hover:bg-[#F9FAFB] transition-colors">
                                    <td class="py-4 px-5">
                                        <a href="<%= escHtml(ctx) %>/admin/application-detail.jsp?id=<%= app.renewalId %>" class="font-mono font-bold text-xs text-[#202124] hover:text-[#2878C7] hover:underline">
                                            <%= escHtml(app.formattedId) %>
                                        </a>
                                        <div class="text-[11px] text-[#6B7280] mt-0.5"><%= escHtml(app.renewalDate) %></div>
                                    </td>
                                    <td class="py-4 px-4">
                                        <div class="font-semibold text-[#202124] text-xs"><%= escHtml(app.customerName) %></div>
                                        <div class="text-[11px] text-[#6B7280] mt-0.5"><%= escHtml(contactText) %></div>
                                    </td>
                                    <td class="py-4 px-4">
                                        <span class="inline-block font-mono font-bold text-xs bg-[#F3F4F6] text-[#202124] border border-[#E5E7EB] px-2.5 py-0.5 rounded-md">
                                            <%= escHtml(app.plateNumber) %>
                                        </span>
                                        <div class="text-[11px] text-[#6B7280] mt-1"><%= escHtml((app.brand + " " + app.model).trim()) %></div>
                                    </td>
                                    <td class="py-4 px-4 font-bold text-xs text-[#2878C7] whitespace-nowrap">
                                        <%= app.price > 0 ? "RM " + df.format(app.price) : "—" %>
                                    </td>
                                    <td class="py-4 px-4 whitespace-nowrap">
                                        <span class="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[11px] font-semibold border <%= getStatusBadgeClass(app.status) %>">
                                            <span class="w-1.5 h-1.5 rounded-full <%= getStatusDotClass(app.status) %>"></span>
                                            <%= escHtml(app.status) %>
                                        </span>
                                        <div class="flex items-center gap-1.5 mt-1">
                                            <% if (!app.pickupNotes.isEmpty()) { %>
                                                <span class="text-[10px] text-emerald-700 font-semibold">Pickup Info Set</span>
                                            <% } %>
                                            <% if (app.isDemoPayment) { %>
                                                <span class="px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[9px] font-bold">DEMO</span>
                                            <% } %>
                                        </div>
                                    </td>
                                    <td class="py-4 px-5 text-right whitespace-nowrap">
                                        <div id="docData_<%= app.renewalId %>" class="hidden">
                                            <div class="cust-docs-data">
                                                <% if (app.custDocs.isEmpty()) { %>
                                                    <div class="p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl text-xs text-[#6B7280]">No vehicle grant uploaded by customer.</div>
                                                <% } else {
                                                    for (AppDoc d : app.custDocs) {
                                                        String encoded = URLEncoder.encode(d.fileOnly, "UTF-8").replace("+", "%20");
                                                        String vUrl = ctx + "/DocumentDownloadServlet?file=" + encoded + "&mode=view";
                                                        String dUrl = ctx + "/DocumentDownloadServlet?file=" + encoded;
                                                %>
                                                    <div class="flex items-center justify-between gap-2 p-3 bg-blue-50/50 border border-blue-200 rounded-xl">
                                                        <div class="min-w-0 text-left">
                                                            <div class="font-bold text-xs text-[#202124] truncate"><%= escHtml(d.docType) %></div>
                                                            <div class="text-[11px] text-[#6B7280] truncate"><%= escHtml(d.fileName) %></div>
                                                        </div>
                                                        <div class="flex items-center gap-1.5 shrink-0">
                                                            <button type="button"
                                                                    onclick="openAdminDocPreviewFromBtn(this)"
                                                                    data-view-url="<%= escHtml(vUrl) %>"
                                                                    data-dl-url="<%= escHtml(dUrl) %>"
                                                                    data-title="<%= escHtml(d.docType + " - " + d.fileName) %>"
                                                                    data-file-name="<%= escHtml(d.fileOnly) %>"
                                                                    class="px-2.5 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs">View</button>
                                                            <a href="<%= escHtml(dUrl) %>" class="px-2.5 py-1.5 bg-white border border-[#D1D5DB] text-[#202124] font-semibold rounded-lg text-xs">Download</a>
                                                        </div>
                                                    </div>
                                                <%  }
                                                } %>
                                            </div>
                                            <div class="admin-docs-data">
                                                <% if (app.adminDocs.isEmpty()) { %>
                                                    <div class="p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl text-xs text-[#6B7280]">No official documents uploaded yet.</div>
                                                <% } else {
                                                    for (AppDoc d : app.adminDocs) {
                                                        String encoded = URLEncoder.encode(d.fileOnly, "UTF-8").replace("+", "%20");
                                                        String vUrl = ctx + "/DocumentDownloadServlet?file=" + encoded + "&mode=view";
                                                        String dUrl = ctx + "/DocumentDownloadServlet?file=" + encoded;
                                                %>
                                                    <div class="flex items-center justify-between gap-2 p-3 bg-emerald-50/50 border border-emerald-200 rounded-xl">
                                                        <div class="min-w-0 text-left">
                                                            <div class="font-bold text-xs text-[#202124] truncate"><%= escHtml(d.docType) %></div>
                                                            <div class="text-[11px] text-[#6B7280] truncate"><%= escHtml(d.fileName) %></div>
                                                        </div>
                                                        <div class="flex items-center gap-1.5 shrink-0">
                                                            <button type="button"
                                                                    onclick="openAdminDocPreviewFromBtn(this)"
                                                                    data-view-url="<%= escHtml(vUrl) %>"
                                                                    data-dl-url="<%= escHtml(dUrl) %>"
                                                                    data-title="<%= escHtml(d.docType + " - " + d.fileName) %>"
                                                                    data-file-name="<%= escHtml(d.fileOnly) %>"
                                                                    class="px-2.5 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs">View</button>
                                                            <a href="<%= escHtml(dUrl) %>" class="px-2.5 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-lg text-xs">Download</a>
                                                        </div>
                                                    </div>
                                                <%  }
                                                } %>
                                            </div>
                                            <textarea class="pickup-notes-data"><%= escHtml(app.pickupNotes) %></textarea>
                                        </div>

                                        <div class="inline-flex items-center gap-1.5">
                                            <a href="<%= escHtml(ctx) %>/admin/application-detail.jsp?id=<%= app.renewalId %>"
                                               class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm">
                                                <i data-lucide="arrow-up-right" class="w-3.5 h-3.5"></i>
                                                <%= escHtml(actionLabel) %>
                                            </a>

                                            <button type="button"
                                                    onclick="openQuickDocModalFromBtn(this)"
                                                    data-ren-id="<%= app.renewalId %>"
                                                    data-label="<%= escHtml(app.formattedId + " • " + app.plateNumber) %>"
                                                    class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-[#202124] text-white font-semibold rounded-xl text-xs hover:bg-black"
                                                    title="Upload Pickup Info or Additional Docs">
                                                <i data-lucide="upload" class="w-3.5 h-3.5 text-[#F5D001]"></i>
                                                <span>Pickup / Docs (<%= totalDocsCount %>)</span>
                                            </button>

                                            <% if (isTerminal) { %>
                                                <form action="<%= escHtml(ctx) %>/AdminApplicationServlet" method="post" class="inline"
                                                      data-fid="<%= escHtml(app.formattedId) %>"
                                                      onsubmit="return confirm('Delete application ' + this.getAttribute('data-fid') + ' permanently?');">
                                                    <input type="hidden" name="action" value="deleteApplication" />
                                                    <input type="hidden" name="renewalId" value="<%= app.renewalId %>" />
                                                    <input type="hidden" name="redirect" value="<%= escHtml(currentRedirect) %>" />
                                                    <button type="submit" class="p-1.5 bg-red-50 text-red-600 border border-red-200 rounded-xl hover:bg-red-100" title="Delete Application">
                                                        <i data-lucide="trash-2" class="w-3.5 h-3.5"></i>
                                                    </button>
                                                </form>
                                            <% } %>
                                        </div>
                                    </td>
                                </tr>
                            <% } %>
                            <% if (displayed == 0) { %>
                                <tr>
                                    <td colspan="6" class="py-12 px-5 text-center text-xs text-[#6B7280]">
                                        No applications match the selected filter or search.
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

        function openQuickDocModalFromBtn(btn) {
            const renId = btn.getAttribute('data-ren-id') || '';
            const label = btn.getAttribute('data-label') || '';
            document.getElementById('quickDocRenewalId').value = renId;
            document.getElementById('quickDocSubtitle').textContent = label;
            const fileInput = document.getElementById('quickDocFiles');
            if (fileInput) fileInput.value = '';

            const store = document.getElementById('docData_' + renId);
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

        function openAdminDocPreviewFromBtn(btn) {
            const viewUrl = btn.getAttribute('data-view-url') || '';
            const dlUrl = btn.getAttribute('data-dl-url') || '';
            const title = btn.getAttribute('data-title') || 'Document Preview';
            const fileName = btn.getAttribute('data-file-name') || '';

            const frame = document.getElementById('adminPreviewFrame');
            const img = document.getElementById('adminPreviewImg');
            const isImage = /\.(png|jpe?g|gif|webp)$/i.test(fileName);

            document.getElementById('adminPreviewTitle').textContent = title;
            document.getElementById('adminPreviewTabBtn').href = viewUrl;
            document.getElementById('adminPreviewDlBtn').href = dlUrl;

            if (isImage) {
                frame.classList.add('hidden');
                frame.src = '';
                img.src = viewUrl;
                img.classList.remove('hidden');
            } else {
                img.classList.add('hidden');
                img.src = '';
                frame.src = viewUrl;
                frame.classList.remove('hidden');
            }
            document.getElementById('adminDocPreviewModal').classList.remove('hidden');
        }

        function closeAdminDocPreview() {
            document.getElementById('adminDocPreviewModal').classList.add('hidden');
            document.getElementById('adminPreviewFrame').src = '';
            document.getElementById('adminPreviewImg').src = '';
        }

        document.addEventListener('keydown', function(e) {
            if (e.key !== 'Escape') return;
            const previewModal = document.getElementById('adminDocPreviewModal');
            if (previewModal && !previewModal.classList.contains('hidden')) {
                closeAdminDocPreview();
                return;
            }
            const quickModal = document.getElementById('quickDocModal');
            if (quickModal && !quickModal.classList.contains('hidden')) {
                closeQuickDocModal();
            }
        });
    </script>
</body>
</html>