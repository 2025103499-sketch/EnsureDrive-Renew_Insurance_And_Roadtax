<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.math.BigDecimal, java.math.RoundingMode, java.sql.*, java.util.*, java.text.DecimalFormat, java.net.URLEncoder, java.lang.reflect.Method, java.time.*, java.time.format.DateTimeFormatter, com.ensuredrive.util.DBConnection" %>
<%!
    public static class DocItem {
        String docType = "Document";
        String fileName = "Document.pdf";
        String fileOnly = "";
    }

    public static class PaymentInfo {
        int paymentId;
        String ref = "";
        String method = "Online Payment";
        double amount;
        String dateText = "—";
        String status = "Completed";
        boolean isDemo;
    }

    public static class RenewalItem {
        int renewalId;
        int vehicleId;
        String formattedId = "";
        String renewalDate = "—";
        String status = "Pending Review";
        String pickupNotes = "";
        String adminNotes = "";
        String plateNumber = "—";
        String brand = "";
        String model = "";
        String insExpiry = "Updated";
        String rtExpiry = "Updated";
        String insuranceType = "";
        String coverageType = "";
        String policyPeriod = "";
        double price;
        List<DocItem> adminDocs = new ArrayList<DocItem>();
        List<DocItem> customerDocs = new ArrayList<DocItem>();
        PaymentInfo payment;
    }

    public String getTrackerBadgeClass(String status) {
        if (status == null) return "bg-amber-50 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase(Locale.US);
        if (s.contains("reject")) return "bg-red-50 text-red-700 border-red-200";
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-50 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed") || s.equals("paid")) return "bg-purple-50 text-purple-700 border-purple-200";
        if (s.equals("approved") || s.contains("payment required")) return "bg-blue-50 text-blue-700 border-blue-200";
        if (s.contains("verification") || s.contains("confirmation")) return "bg-indigo-50 text-indigo-700 border-indigo-200";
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

    public String extractFileName(String rawPath) {
        if (rawPath == null) return "";
        String trimmed = rawPath.trim();
        if (trimmed.isEmpty() || "#pickup-info".equalsIgnoreCase(trimmed)) return "";
        int slashIdx = Math.max(trimmed.lastIndexOf('/'), trimmed.lastIndexOf('\\'));
        String name = (slashIdx >= 0) ? trimmed.substring(slashIdx + 1).trim() : trimmed;
        if (name.isEmpty() || ".".equals(name) || "..".equals(name)) return "";
        return name;
    }

    public String formatDateOnly(Object rawObj, ZoneId zone, String fallback) {
        if (rawObj == null) return fallback;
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
            if (rawObj instanceof ZonedDateTime) {
                return ((ZonedDateTime) rawObj).withZoneSameInstant(zone).toLocalDate().format(dateFmt);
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
        return safeStr(rawObj.toString(), fallback);
    }

    public String formatPaymentDate(Object rawObj, ZoneId zone) {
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

    public void addDocUnique(RenewalItem item, Map<Integer, Set<String>> seenMap, DocItem doc, boolean isCustomerDoc) {
        if (item == null) return;
        Set<String> seen = seenMap.get(Integer.valueOf(item.renewalId));
        if (seen == null) {
            seen = new HashSet<String>();
            seenMap.put(Integer.valueOf(item.renewalId), seen);
        }
        String key = doc.fileOnly.toLowerCase(Locale.US);
        if (seen.contains(key)) return;
        seen.add(key);
        if (isCustomerDoc) item.customerDocs.add(doc);
        else item.adminDocs.add(doc);
    }

    public int extractCustomerId(HttpSession session) {
        if (session == null) return 0;
        Object idObj = session.getAttribute("customerId");
        if (idObj instanceof Number) return ((Number) idObj).intValue();
        if (idObj instanceof String) {
            try { return Integer.parseInt(((String) idObj).trim()); } catch (Exception ignored) {}
        }

        Object custObj = session.getAttribute("customer");
        if (custObj == null && session.getAttribute("admin") == null && session.getAttribute("employee") == null) {
            Object userObj = session.getAttribute("user");
            if (userObj != null) {
                String clsName = userObj.getClass().getSimpleName().toLowerCase(Locale.US);
                if (!clsName.contains("admin") && !clsName.contains("employee") && !clsName.contains("staff")) {
                    custObj = userObj;
                }
            }
        }

        if (custObj instanceof Map) {
            Map<?, ?> m = (Map<?, ?>) custObj;
            Object v = m.get("customerId") != null ? m.get("customerId") : m.get("CUSTOMER_ID");
            if (v instanceof Number) return ((Number) v).intValue();
            if (v instanceof String) {
                try { return Integer.parseInt(((String) v).trim()); } catch (Exception ignored) {}
            }
        } else if (custObj != null) {
            String[] getters = {"getCustomerId", "getId"};
            for (int i = 0; i < getters.length; i++) {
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
        response.sendRedirect(ctx + "/login.jsp?tab=customer");
        return;
    }

    // Jika dibuka melalui URL lama (?id=...), simpan dalam sesi dan redirect ke URL bersih tanpa ID
    String rawIdParam = request.getParameter("id");
    if (rawIdParam != null) {
        String trimmedId = rawIdParam.trim();
        if (trimmedId.matches("\\d+")) {
            try {
                int parsedId = Integer.parseInt(trimmedId);
                if (parsedId > 0) {
                    session.setAttribute("trackerHighlightId", Integer.valueOf(parsedId));
                }
            } catch (NumberFormatException ignored) {}
        }
        response.sendRedirect(ctx + "/customer/tracker.jsp");
        return;
    }

    // Ambil ID kad untuk auto-scroll & highlight (sekali guna supaya tidak melekat bila refresh)
    int highlightRenewalId = 0;
    Object hlAttr = session.getAttribute("trackerHighlightId");
    if (hlAttr instanceof Number) {
        int val = ((Number) hlAttr).intValue();
        if (val > 0) highlightRenewalId = val;
    } else if (hlAttr instanceof String) {
        try {
            int val = Integer.parseInt(((String) hlAttr).trim());
            if (val > 0) highlightRenewalId = val;
        } catch (NumberFormatException ignored) {}
    }
    session.removeAttribute("trackerHighlightId");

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

    ZoneId MYT = ZoneId.of("Asia/Kuala_Lumpur");
    DecimalFormat df = new DecimalFormat("#,##0.00");

    List<RenewalItem> renewals = new ArrayList<RenewalItem>();
    Map<Integer, RenewalItem> renewalById = new HashMap<Integer, RenewalItem>();
    Map<Integer, List<RenewalItem>> renewalsByVeh = new HashMap<Integer, List<RenewalItem>>();
    String customerName = "Customer";
    String customerEmail = "";
    String customerPhone = "";
    String loadError = null;

    try (Connection conn = DBConnection.getConnection()) {
        Set<String> vehCols  = new HashSet<String>();
        Set<String> insCols  = new HashSet<String>();
        Set<String> renCols  = new HashSet<String>();
        Set<String> payCols  = new HashSet<String>();
        Set<String> custCols = new HashSet<String>();
        Map<String, String> docColTypes = new LinkedHashMap<String, String>();

        String metaSql = "SELECT table_name, column_name, data_type FROM information_schema.columns " +
                         "WHERE table_schema = current_schema() " +
                         "AND LOWER(table_name) IN ('vehicle', 'insurance', 'renewal', 'document', 'payment', 'customer') " +
                         "ORDER BY ordinal_position";
        try (PreparedStatement psMeta = conn.prepareStatement(metaSql);
             ResultSet rsMeta = psMeta.executeQuery()) {
            while (rsMeta.next()) {
                String tbl = rsMeta.getString(1).toUpperCase(Locale.US);
                String col = rsMeta.getString(2).toUpperCase(Locale.US);
                String typ = rsMeta.getString(3) != null ? rsMeta.getString(3).toLowerCase(Locale.US) : "";
                if ("VEHICLE".equals(tbl)) vehCols.add(col);
                else if ("INSURANCE".equals(tbl)) insCols.add(col);
                else if ("RENEWAL".equals(tbl)) renCols.add(col);
                else if ("DOCUMENT".equals(tbl)) docColTypes.put(col, typ);
                else if ("PAYMENT".equals(tbl)) payCols.add(col);
                else if ("CUSTOMER".equals(tbl)) custCols.add(col);
            }
        }

        // Ambil maklumat pelanggan untuk paparan resit
        if (!custCols.isEmpty() && custCols.contains("CUSTOMER_ID")) {
            String nameCol  = custCols.contains("NAME") ? "NAME" : (custCols.contains("FULL_NAME") ? "FULL_NAME" : "NULL");
            String emailCol = custCols.contains("EMAIL") ? "EMAIL" : "NULL";
            String phoneCol = custCols.contains("PHONE_NUM") ? "PHONE_NUM"
                            : (custCols.contains("PHONE_NUMBER") ? "PHONE_NUMBER"
                            : (custCols.contains("PHONE") ? "PHONE"
                            : (custCols.contains("PHONE_NO") ? "PHONE_NO" : "NULL")));
            String custSql = "SELECT " + nameCol + " AS C_NAME, " + emailCol + " AS C_EMAIL, " + phoneCol + " AS C_PHONE " +
                             "FROM CUSTOMER WHERE CUSTOMER_ID = ?";
            try (PreparedStatement psC = conn.prepareStatement(custSql)) {
                psC.setInt(1, customerId);
                try (ResultSet rsC = psC.executeQuery()) {
                    if (rsC.next()) {
                        customerName  = safeStr(rsC.getString("C_NAME"), "Customer");
                        customerEmail = safeStr(rsC.getString("C_EMAIL"), "");
                        customerPhone = safeStr(rsC.getString("C_PHONE"), "");
                    }
                }
            } catch (SQLException ignored) {}
        }

        // Pilih lajur secara eksplisit (hanya ADMIN_NOTES yang boleh dilihat pelanggan; tiada SELECT r.*)
        if (!renCols.isEmpty() && renCols.contains("RENEWAL_ID") && renCols.contains("CUSTOMER_ID")) {
            boolean hasVeh = !vehCols.isEmpty() && renCols.contains("VEHICLE_ID") && vehCols.contains("VEHICLE_ID");
            boolean hasIns = !insCols.isEmpty() && renCols.contains("INSURANCE_ID") && insCols.contains("INSURANCE_ID");

            String vehIdExpr   = renCols.contains("VEHICLE_ID") ? "r.VEHICLE_ID" : "NULL";
            String renDateExpr = renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE"
                               : (renCols.contains("CREATED_AT") ? "r.CREATED_AT" : "NULL");
            String statusExpr  = renCols.contains("STATUS") ? "COALESCE(r.STATUS, 'Pending Review')" : "'Pending Review'";
            String pickupCol   = renCols.contains("PICKUP_NOTES") ? "r.PICKUP_NOTES" : "NULL";
            String adminCol    = renCols.contains("ADMIN_NOTES") ? "r.ADMIN_NOTES" : "NULL";

            String plateExpr   = (hasVeh && vehCols.contains("PLATE_NUMBER")) ? "v.PLATE_NUMBER" : "NULL";
            String brandExpr   = (hasVeh && vehCols.contains("BRAND")) ? "v.BRAND" : "NULL";
            String modelExpr   = (hasVeh && vehCols.contains("MODEL")) ? "v.MODEL" : "NULL";
            String insExpExpr  = (hasVeh && vehCols.contains("INSURANCE_EXPIRY")) ? "v.INSURANCE_EXPIRY"
                               : ((hasVeh && vehCols.contains("INSURANCE_EXPIRY_DATE")) ? "v.INSURANCE_EXPIRY_DATE" : "NULL");
            String rtExpExpr   = (hasVeh && vehCols.contains("ROADTAX_EXPIRY")) ? "v.ROADTAX_EXPIRY"
                               : ((hasVeh && vehCols.contains("ROAD_TAX_EXPIRY")) ? "v.ROAD_TAX_EXPIRY"
                               : ((hasVeh && vehCols.contains("ROADTAX_EXPIRY_DATE")) ? "v.ROADTAX_EXPIRY_DATE" : "NULL"));

            String insTypeExpr = (hasIns && insCols.contains("INSURANCE_TYPE")) ? "i.INSURANCE_TYPE" : "NULL";
            String covTypeExpr = (hasIns && insCols.contains("COVERAGE_TYPE")) ? "i.COVERAGE_TYPE" : "NULL";
            String periodExpr  = (hasIns && insCols.contains("POLICY_PERIOD")) ? "i.POLICY_PERIOD" : "NULL";
            String priceExpr   = (hasIns && insCols.contains("PRICE_PER_YEAR")) ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                               : ((hasIns && insCols.contains("PRICE")) ? "COALESCE(i.PRICE, 0)" : "0");

            StringBuilder sql = new StringBuilder();
            sql.append("SELECT r.RENEWAL_ID, ")
               .append(vehIdExpr).append(" AS VEHICLE_ID, ")
               .append(renDateExpr).append(" AS RENEWAL_DATE, ")
               .append(statusExpr).append(" AS STATUS, ")
               .append(pickupCol).append(" AS PICKUP_NOTES, ")
               .append(adminCol).append(" AS ADMIN_NOTES, ")
               .append(plateExpr).append(" AS PLATE_NUMBER, ")
               .append(brandExpr).append(" AS BRAND, ")
               .append(modelExpr).append(" AS MODEL, ")
               .append(insExpExpr).append(" AS INSURANCE_EXPIRY, ")
               .append(rtExpExpr).append(" AS ROADTAX_EXPIRY, ")
               .append(insTypeExpr).append(" AS INSURANCE_TYPE, ")
               .append(covTypeExpr).append(" AS COVERAGE_TYPE, ")
               .append(periodExpr).append(" AS POLICY_PERIOD, ")
               .append(priceExpr).append(" AS PRICE_PER_YEAR ")
               .append("FROM RENEWAL r ");
            if (hasVeh) sql.append("LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID ");
            if (hasIns) sql.append("LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID ");
            sql.append("WHERE r.CUSTOMER_ID = ? ORDER BY r.RENEWAL_ID DESC");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                ps.setInt(1, customerId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        RenewalItem item = new RenewalItem();
                        item.renewalId     = rs.getInt("RENEWAL_ID");
                        int vId            = rs.getInt("VEHICLE_ID");
                        item.vehicleId     = (!rs.wasNull() && vId > 0) ? vId : 0;
                        item.formattedId   = String.format(Locale.US, "REN-%03d", Integer.valueOf(item.renewalId));
                        item.renewalDate   = formatDateOnly(rs.getObject("RENEWAL_DATE"), MYT, "—");
                        item.status        = safeStr(rs.getString("STATUS"), "Pending Review");
                        item.pickupNotes   = safeStr(rs.getString("PICKUP_NOTES"), "");
                        item.adminNotes    = safeStr(rs.getString("ADMIN_NOTES"), "");
                        item.plateNumber   = safeStr(rs.getString("PLATE_NUMBER"), "—");
                        item.brand         = safeStr(rs.getString("BRAND"), "");
                        item.model         = safeStr(rs.getString("MODEL"), "");
                        item.insExpiry     = formatDateOnly(rs.getObject("INSURANCE_EXPIRY"), MYT, "Updated");
                        item.rtExpiry      = formatDateOnly(rs.getObject("ROADTAX_EXPIRY"), MYT, "Updated");
                        item.insuranceType = safeStr(rs.getString("INSURANCE_TYPE"), "");
                        item.coverageType  = safeStr(rs.getString("COVERAGE_TYPE"), "");
                        item.policyPeriod  = safeStr(rs.getString("POLICY_PERIOD"), "");
                        double rawPrice    = rs.getDouble("PRICE_PER_YEAR");
                        item.price         = (Double.isFinite(rawPrice) && rawPrice > 0.0)
                                ? BigDecimal.valueOf(rawPrice).setScale(2, RoundingMode.HALF_UP).doubleValue() : 0.0;

                        renewals.add(item);
                        renewalById.put(Integer.valueOf(item.renewalId), item);
                        if (item.vehicleId > 0) {
                            List<RenewalItem> vList = renewalsByVeh.get(Integer.valueOf(item.vehicleId));
                            if (vList == null) {
                                vList = new ArrayList<RenewalItem>();
                                renewalsByVeh.put(Integer.valueOf(item.vehicleId), vList);
                            }
                            vList.add(item);
                        }
                    }
                }
            }
        }

        // Ambil rekod bayaran terkini bagi setiap permohonan daripada jadual PAYMENT (1 query)
        if (!renewals.isEmpty() && !payCols.isEmpty() && payCols.contains("RENEWAL_ID")) {
            StringBuilder inClause = new StringBuilder();
            for (int i = 0; i < renewals.size(); i++) {
                if (i > 0) inClause.append(",");
                inClause.append("?");
            }

            String payIdExpr   = payCols.contains("PAYMENT_ID") ? "p.PAYMENT_ID" : "0";
            String amtExpr     = payCols.contains("AMOUNT") ? "COALESCE(p.AMOUNT, 0)"
                               : (payCols.contains("TOTAL_AMOUNT") ? "COALESCE(p.TOTAL_AMOUNT, 0)" : "0");
            String methExpr    = payCols.contains("PAYMENT_METHOD") ? "p.PAYMENT_METHOD"
                               : (payCols.contains("METHOD") ? "p.METHOD" : "NULL");
            String dateExpr    = payCols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE"
                               : (payCols.contains("PAID_DATE") ? "p.PAID_DATE" : "NULL");
            String statusExpr  = payCols.contains("STATUS") ? "p.STATUS"
                               : (payCols.contains("PAYMENT_STATUS") ? "p.PAYMENT_STATUS" : "'Completed'");
            String refExpr     = payCols.contains("PAYMENT_REF") ? "p.PAYMENT_REF"
                               : (payCols.contains("REFERENCE_NO") ? "p.REFERENCE_NO"
                               : (payCols.contains("TRANSACTION_ID") ? "p.TRANSACTION_ID" : "NULL"));

            String orderPrefix = payCols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE DESC NULLS LAST, "
                               : (payCols.contains("PAID_DATE") ? "p.PAID_DATE DESC NULLS LAST, " : "");
            String orderTie    = payCols.contains("PAYMENT_ID") ? "p.PAYMENT_ID DESC" : "p.RENEWAL_ID DESC";

            String paySql = "SELECT " + payIdExpr + " AS PAY_ID, p.RENEWAL_ID, " +
                            amtExpr + " AS PAY_AMT, " + methExpr + " AS PAY_METHOD, " +
                            dateExpr + " AS PAY_DATE, " + statusExpr + " AS PAY_STATUS, " +
                            refExpr + " AS PAY_REF " +
                            "FROM PAYMENT p " +
                            "WHERE p.RENEWAL_ID IN (" + inClause.toString() + ") " +
                            "ORDER BY " + orderPrefix + orderTie;

            try (PreparedStatement psPay = conn.prepareStatement(paySql)) {
                for (int i = 0; i < renewals.size(); i++) {
                    psPay.setInt(i + 1, renewals.get(i).renewalId);
                }
                try (ResultSet rsP = psPay.executeQuery()) {
                    while (rsP.next()) {
                        int rId = rsP.getInt("RENEWAL_ID");
                        RenewalItem target = renewalById.get(Integer.valueOf(rId));
                        if (target == null || target.payment != null) continue;

                        String pStatus = safeStr(rsP.getString("PAY_STATUS"), "Completed");
                        double pAmt = rsP.getDouble("PAY_AMT");
                        if (!isValidPaidStatus(pStatus) || !Double.isFinite(pAmt) || pAmt <= 0.0) continue;

                        PaymentInfo pInfo = new PaymentInfo();
                        pInfo.paymentId = rsP.getInt("PAY_ID");
                        String rawRef   = safeStr(rsP.getString("PAY_REF"), "");
                        pInfo.ref       = !rawRef.isEmpty() ? rawRef : target.formattedId;
                        pInfo.method    = safeStr(rsP.getString("PAY_METHOD"), "Online Payment");
                        pInfo.amount    = BigDecimal.valueOf(pAmt).setScale(2, RoundingMode.HALF_UP).doubleValue();
                        pInfo.dateText  = formatPaymentDate(rsP.getObject("PAY_DATE"), MYT);
                        pInfo.status    = pStatus;
                        pInfo.isDemo    = pInfo.ref.toUpperCase(Locale.US).startsWith("DEMO-")
                                       || pInfo.method.toUpperCase(Locale.US).contains("[DEMO]");

                        target.payment = pInfo;
                    }
                }
            } catch (SQLException ignored) {}
        }

        // 1 batched query sahaja untuk dokumen — kecualikan lajur BYTEA/BLOB/FILE_DATA supaya memori selamat
        Set<String> docCols = docColTypes.keySet();
        if (!renewals.isEmpty() && !docCols.isEmpty() && docCols.contains("RENEWAL_ID")) {
            List<String> safeSelect = new ArrayList<String>();
            for (Map.Entry<String, String> entry : docColTypes.entrySet()) {
                String cName = entry.getKey();
                String cType = entry.getValue();
                if (cType.contains("bytea") || cType.contains("blob")) continue;
                if ("FILE_DATA".equals(cName) || "FILE_BYTES".equals(cName)
                        || "CONTENT".equals(cName) || "DOCUMENT_DATA".equals(cName)) continue;
                safeSelect.add(cName);
            }

            if (!safeSelect.isEmpty()) {
                boolean hasVehicleIdCol = docCols.contains("VEHICLE_ID");
                List<Integer> vehIdList = new ArrayList<Integer>(renewalsByVeh.keySet());

                StringBuilder renIn = new StringBuilder();
                for (int i = 0; i < renewals.size(); i++) {
                    if (i > 0) renIn.append(",");
                    renIn.append("?");
                }

                StringBuilder whereClause = new StringBuilder();
                whereClause.append("RENEWAL_ID IN (").append(renIn.toString()).append(")");
                if (hasVehicleIdCol && !vehIdList.isEmpty()) {
                    StringBuilder vehIn = new StringBuilder();
                    for (int i = 0; i < vehIdList.size(); i++) {
                        if (i > 0) vehIn.append(",");
                        vehIn.append("?");
                    }
                    whereClause.append(" OR (VEHICLE_ID IN (").append(vehIn.toString()).append(") AND RENEWAL_ID IS NULL)");
                }

                String orderCol = docCols.contains("DOCUMENT_ID") ? "DOCUMENT_ID" : "RENEWAL_ID";
                String docSql = "SELECT " + String.join(", ", safeSelect) + " FROM DOCUMENT WHERE " +
                                whereClause.toString() + " ORDER BY " + orderCol + " DESC";

                Map<Integer, Set<String>> seenFilesByRen = new HashMap<Integer, Set<String>>();
                try (PreparedStatement psDoc = conn.prepareStatement(docSql)) {
                    int pIdx = 1;
                    for (int i = 0; i < renewals.size(); i++) {
                        psDoc.setInt(pIdx++, renewals.get(i).renewalId);
                    }
                    if (hasVehicleIdCol && !vehIdList.isEmpty()) {
                        for (int i = 0; i < vehIdList.size(); i++) {
                            psDoc.setInt(pIdx++, vehIdList.get(i).intValue());
                        }
                    }

                    try (ResultSet rsD = psDoc.executeQuery()) {
                        ResultSetMetaData meta = rsD.getMetaData();
                        int colCount = meta.getColumnCount();
                        while (rsD.next()) {
                            int dRenId = rsD.getInt("RENEWAL_ID");
                            boolean renIsNull = rsD.wasNull();
                            int dVehId = 0;
                            if (hasVehicleIdCol) {
                                int vVal = rsD.getInt("VEHICLE_ID");
                                if (!rsD.wasNull() && vVal > 0) dVehId = vVal;
                            }

                            String docType = null;
                            String fileName = null;
                            String filePath = null;
                            String uploader = "";

                            for (int c = 1; c <= colCount; c++) {
                                String colName = meta.getColumnName(c).toUpperCase(Locale.US);
                                String val = rsD.getString(c);
                                if (val == null || val.trim().isEmpty()) continue;
                                String trimmed = val.trim();

                                if ("DOC_TYPE".equals(colName) || "DOCUMENT_TYPE".equals(colName)) {
                                    docType = trimmed;
                                } else if ("FILE_NAME".equals(colName) || "ORIGINAL_NAME".equals(colName) || "DOCUMENT_NAME".equals(colName)) {
                                    fileName = trimmed;
                                } else if ("FILE_PATH".equals(colName) || "DOCUMENT_PATH".equals(colName) || "FILE_URL".equals(colName) || "DOCUMENT_URL".equals(colName)) {
                                    filePath = trimmed;
                                } else if ("UPLOADED_BY".equals(colName)) {
                                    uploader = trimmed.toUpperCase(Locale.US);
                                }
                            }

                            for (int c = 1; c <= colCount; c++) {
                                String colName = meta.getColumnName(c).toUpperCase(Locale.US);
                                String val = rsD.getString(c);
                                if (val == null || val.trim().isEmpty()) continue;
                                String trimmed = val.trim();

                                if (docType == null && colName.contains("TYPE") && !colName.contains("MIME") && !colName.contains("CONTENT")) {
                                    docType = trimmed;
                                } else if (fileName == null && colName.contains("NAME") && !colName.contains("USER") && !colName.contains("CUSTOMER")) {
                                    fileName = trimmed;
                                } else if (filePath == null && (colName.contains("PATH") || colName.contains("URL"))) {
                                    filePath = trimmed;
                                }
                            }

                            String fileOnly = extractFileName(filePath);
                            if (fileOnly.isEmpty()) continue;

                            boolean isCustomerDoc;
                            if (!uploader.isEmpty()) {
                                isCustomerDoc = uploader.contains("CUSTOMER") || uploader.contains("USER") || uploader.contains("OWNER");
                            } else {
                                String pathLow = fileOnly.toLowerCase(Locale.US);
                                String typeLow = (docType != null ? docType : "").toLowerCase(Locale.US);
                                if (pathLow.contains("_admin_") || typeLow.contains("official") || typeLow.contains("cover note")
                                        || typeLow.contains("policy") || typeLow.contains("road tax")
                                        || typeLow.contains("receipt") || typeLow.contains("pickup")) {
                                    isCustomerDoc = false;
                                } else {
                                    isCustomerDoc = true;
                                }
                            }

                            DocItem doc = new DocItem();
                            doc.docType  = (docType != null) ? docType : (isCustomerDoc ? "Supporting Document" : "Official Renewal Document");
                            doc.fileName = (fileName != null) ? fileName : fileOnly;
                            doc.fileOnly = fileOnly;

                            if (!renIsNull && dRenId > 0) {
                                addDocUnique(renewalById.get(Integer.valueOf(dRenId)), seenFilesByRen, doc, isCustomerDoc);
                            } else if (dVehId > 0) {
                                List<RenewalItem> matchingRens = renewalsByVeh.get(Integer.valueOf(dVehId));
                                if (matchingRens != null) {
                                    for (RenewalItem ri : matchingRens) {
                                        addDocUnique(ri, seenFilesByRen, doc, isCustomerDoc);
                                    }
                                }
                            }
                        }
                    }
                } catch (SQLException ignored) {}
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        loadError = "Unable to load renewal records at this time. Please try again later.";
    }

    // Sahkan highlight ID benar-benar milik pelanggan yang sedang log masuk
    String verifiedHighlightId = (highlightRenewalId > 0 && renewalById.containsKey(Integer.valueOf(highlightRenewalId)))
            ? String.valueOf(highlightRenewalId) : "";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Renewal Status Tracker - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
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

        @media print {
            body.printing-receipt #desktopSidebar,
            body.printing-receipt #mobileNavDrawer,
            body.printing-receipt main,
            body.printing-receipt #docPreviewModal,
            body.printing-receipt .no-print {
                display: none !important;
            }
            html, body.printing-receipt {
                overflow: visible !important;
                height: auto !important;
                display: block !important;
                background: #FFFFFF !important;
            }
            body.printing-receipt #receiptModal {
                position: static !important;
                display: block !important;
                background: #FFFFFF !important;
                padding: 0 !important;
                inset: auto !important;
            }
            body.printing-receipt #receiptCard {
                box-shadow: none !important;
                border: 1px solid #E5E7EB !important;
                max-width: 100% !important;
                border-radius: 0 !important;
            }
        }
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
                        Track your insurance &amp; road tax renewal progress, view payment receipts, pickup instructions, and official documents.
                    </p>
                </div>

                <a href="<%= escTrackerHtml(renewPage) %>"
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
                    <a href="<%= escTrackerHtml(renewPage) %>"
                       class="inline-flex items-center gap-2 mt-5 px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all">
                        <i data-lucide="plus" class="w-4 h-4"></i> Submit First Renewal
                    </a>
                </div>
            <% } %>

            <!-- Renewal Cards List -->
            <%
                for (int i = 0; i < renewals.size(); i++) {
                    RenewalItem item = renewals.get(i);
                    String stUpper = item.status.trim().toUpperCase(Locale.US);
                    boolean hasPayment = (item.payment != null);
                    boolean isRejected = stUpper.contains("REJECT");
                    boolean isCompleted = !isRejected && (stUpper.contains("RENEWAL COMPLETED") || stUpper.equals("COMPLETED"));
                    boolean isPaid = !isRejected && (isCompleted || stUpper.contains("PAYMENT COMPLETED") || stUpper.equals("PAID") || hasPayment);
                    boolean isVerification = !isPaid && !isRejected && (stUpper.contains("CONFIRMATION") || stUpper.contains("VERIFICATION"));
                    boolean isPayable = !isPaid && !isRejected && !isVerification
                            && (stUpper.equals("APPROVED") || stUpper.contains("PAYMENT REQUIRED"));
                    boolean hasQuote = !isRejected && (isPayable || isVerification || isPaid || item.price > 0);

                    double displayTotal = hasPayment ? item.payment.amount : item.price;
                    String vehicleFull = (item.brand + " " + item.model).trim();
            %>
                <div id="ren-<%= item.renewalId %>" class="bg-white border border-[#E5E7EB] rounded-2xl shadow-sm overflow-hidden scroll-mt-24 transition-all duration-300">

                    <!-- Card Top Header -->
                    <div class="p-6 border-b border-[#F3F4F6] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                        <div>
                            <div class="flex flex-wrap items-center gap-2.5">
                                <span class="font-poppins text-lg font-bold text-[#202124]"><%= escTrackerHtml(item.formattedId) %></span>
                                <span class="font-mono font-bold text-xs bg-[#F3F4F6] text-[#202124] border border-[#E5E7EB] px-2.5 py-0.5 rounded-md">
                                    <%= escTrackerHtml(item.plateNumber) %>
                                </span>
                                <span class="px-3 py-0.5 rounded-full text-xs font-bold border <%= getTrackerBadgeClass(item.status) %>">
                                    <%= escTrackerHtml(item.status) %>
                                </span>
                            </div>
                            <p class="text-xs text-[#6B7280] mt-1.5">
                                <%= escTrackerHtml(!vehicleFull.isEmpty() ? vehicleFull : "Vehicle") %> &bull; Submitted on <strong><%= escTrackerHtml(item.renewalDate) %></strong>
                            </p>
                        </div>

                        <div class="sm:text-right">
                            <span class="block text-[11px] font-semibold text-[#6B7280] uppercase">
                                <%= hasPayment ? "Amount Paid" : "Quoted Total" %>
                            </span>
                            <span class="font-poppins text-xl font-bold text-[#202124]">
                                <%= displayTotal > 0 ? "RM " + df.format(displayTotal) : "Pending Quote" %>
                            </span>
                            <% if (!item.insuranceType.isEmpty()) { %>
                                <span class="block text-xs text-[#6B7280] mt-0.5">
                                    <%= escTrackerHtml(item.insuranceType) %>
                                    <%= !item.coverageType.isEmpty() ? " • " + escTrackerHtml(item.coverageType) : "" %>
                                    <%= !item.policyPeriod.isEmpty() ? " (" + escTrackerHtml(item.policyPeriod) + ")" : "" %>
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

                            <div class="flex items-center gap-2.5 font-semibold <%= hasQuote ? "text-[#202124]" : (isRejected ? "text-red-700" : "text-[#9CA3AF]") %>">
                                <span class="w-6 h-6 rounded-full <%= hasQuote ? "bg-emerald-600 text-white" : (isRejected ? "bg-red-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %> flex items-center justify-center text-[11px] font-bold shrink-0">2</span>
                                <span><%= isRejected ? "Rejected" : "Quotation Ready" %></span>
                            </div>

                            <div class="flex items-center gap-2.5 font-semibold <%= isPaid ? "text-[#202124]" : (isPayable ? "text-[#2878C7]" : (isVerification ? "text-indigo-700" : "text-[#9CA3AF]")) %>">
                                <span class="w-6 h-6 rounded-full <%= isPaid ? "bg-emerald-600 text-white" : (isPayable ? "bg-[#2878C7] text-white" : (isVerification ? "bg-indigo-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]")) %> flex items-center justify-center text-[11px] font-bold shrink-0">3</span>
                                <span>Payment Paid</span>
                            </div>

                            <div class="flex items-center gap-2.5 font-semibold <%= isCompleted ? "text-[#202124]" : "text-[#9CA3AF]" %>">
                                <span class="w-6 h-6 rounded-full <%= isCompleted ? "bg-emerald-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]" %> flex items-center justify-center text-[11px] font-bold shrink-0">4</span>
                                <span>Completed &amp; Docs</span>
                            </div>
                        </div>
                    </div>

                    <!-- Card Body -->
                    <div class="p-6 space-y-4">

                        <!-- Dynamic Status Banner -->
                        <% if (isCompleted) { %>
                            <div class="bg-emerald-50/80 border border-emerald-200 rounded-2xl p-4 flex flex-col md:flex-row md:items-center justify-between gap-4">
                                <div class="flex items-start gap-2.5">
                                    <span class="w-2.5 h-2.5 rounded-full bg-[#F5D001] mt-1.5 shrink-0"></span>
                                    <div>
                                        <div class="font-poppins font-bold text-sm text-emerald-950">Renewal Completed &amp; Settled</div>
                                        <p class="text-xs text-emerald-800 mt-0.5">
                                            Your vehicle insurance and road tax have been renewed. View your receipt or download your official documents below.
                                            <% if (!item.adminNotes.isEmpty()) { %>
                                                <span class="block italic text-emerald-700 mt-1 whitespace-pre-line">Note: <%= escTrackerHtml(item.adminNotes) %></span>
                                            <% } %>
                                        </p>
                                    </div>
                                </div>
                                <div class="flex flex-wrap gap-2.5 shrink-0">
                                    <div class="bg-white border border-emerald-200 rounded-xl px-3.5 py-2">
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Insurance Valid Until</span>
                                        <span class="font-bold text-xs text-[#202124]"><%= escTrackerHtml(item.insExpiry) %></span>
                                    </div>
                                    <div class="bg-white border border-emerald-200 rounded-xl px-3.5 py-2">
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Road Tax Valid Until</span>
                                        <span class="font-bold text-xs text-[#202124]"><%= escTrackerHtml(item.rtExpiry) %></span>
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
                                        Thank you! Our team is issuing your cover note and road tax receipt. Your official documents will appear below once ready.
                                        <% if (!item.adminNotes.isEmpty()) { %>
                                            <span class="block italic text-purple-700 mt-1 whitespace-pre-line">Note: <%= escTrackerHtml(item.adminNotes) %></span>
                                        <% } %>
                                    </p>
                                </div>
                            </div>
                        <% } else if (isVerification) { %>
                            <div class="bg-indigo-50/80 border border-indigo-200 rounded-2xl p-4 flex items-center gap-3">
                                <div class="w-10 h-10 rounded-xl bg-indigo-600 text-white flex items-center justify-center shrink-0">
                                    <i data-lucide="shield-check" class="w-5 h-5"></i>
                                </div>
                                <div>
                                    <div class="font-poppins font-bold text-sm text-indigo-950">Under Verification / Confirmation</div>
                                    <p class="text-xs text-indigo-800 mt-0.5">
                                        Your application is currently being verified by our admin team. Payment will be enabled once final approval is ready.
                                        <% if (!item.adminNotes.isEmpty()) { %>
                                            <span class="block italic text-indigo-700 mt-1 whitespace-pre-line">Note: <%= escTrackerHtml(item.adminNotes) %></span>
                                        <% } %>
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
                                            <% if (item.price > 0) { %>
                                                Quotation for <strong><%= escTrackerHtml(!item.insuranceType.isEmpty() ? item.insuranceType : "Insurance & Road Tax") %></strong>
                                                (<%= escTrackerHtml(!item.coverageType.isEmpty() ? item.coverageType : "Standard") %> &bull; <%= escTrackerHtml(!item.policyPeriod.isEmpty() ? item.policyPeriod : "1 Year") %>)
                                                is ready. Complete payment of <strong>RM <%= df.format(item.price) %></strong> to proceed.
                                            <% } else { %>
                                                Your application is approved. Our team is finalizing the quotation amount before payment opens.
                                            <% } %>
                                            <% if (!item.adminNotes.isEmpty()) { %>
                                                <span class="block italic text-blue-700 mt-1 whitespace-pre-line">Note: <%= escTrackerHtml(item.adminNotes) %></span>
                                            <% } %>
                                        </p>
                                    </div>
                                </div>
                                <% if (item.price > 0) { %>
                                    <form action="<%= escTrackerHtml(ctx) %>/NotificationServlet" method="post" class="inline shrink-0 w-full sm:w-auto">
                                        <input type="hidden" name="action" value="proceedPayment" />
                                        <input type="hidden" name="renewalId" value="<%= item.renewalId %>" />
                                        <button type="submit"
                                                class="w-full sm:w-auto inline-flex items-center justify-center gap-2 px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all shrink-0">
                                            <i data-lucide="credit-card" class="w-4 h-4"></i> Pay Now (RM <%= df.format(item.price) %>)
                                        </button>
                                    </form>
                                <% } %>
                            </div>
                        <% } else if (isRejected) { %>
                            <div class="bg-red-50/80 border border-red-200 rounded-2xl p-4">
                                <div class="font-poppins font-bold text-sm text-red-950">Application Rejected</div>
                                <p class="text-xs text-red-800 mt-0.5 whitespace-pre-line"><%= !item.adminNotes.isEmpty() ? escTrackerHtml(item.adminNotes) : "Please contact EnsureDrive support for further assistance." %></p>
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
                                        <% if (!item.adminNotes.isEmpty()) { %>
                                            <span class="block italic text-amber-700 mt-1 whitespace-pre-line">Note: <%= escTrackerHtml(item.adminNotes) %></span>
                                        <% } %>
                                    </p>
                                </div>
                            </div>
                        <% } %>

                        <!-- Payment Record & Printable Receipt Summary -->
                        <% if (hasPayment) {
                               PaymentInfo pay = item.payment;
                        %>
                            <div class="bg-[#F9FAFB] border border-[#E5E7EB] rounded-2xl p-4 flex flex-col lg:flex-row lg:items-center justify-between gap-4">
                                <div class="grid grid-cols-2 sm:grid-cols-4 gap-4 text-xs flex-1">
                                    <div>
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Payment Ref</span>
                                        <div class="font-mono font-bold text-[#202124] mt-0.5 break-all">
                                            <%= escTrackerHtml(pay.ref) %>
                                            <% if (pay.isDemo) { %>
                                                <span class="inline-block ml-1 px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[9px] font-sans font-bold align-middle">DEMO</span>
                                            <% } %>
                                        </div>
                                    </div>
                                    <div>
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Method</span>
                                        <div class="font-semibold text-[#374151] mt-0.5 break-words"><%= escTrackerHtml(pay.method) %></div>
                                    </div>
                                    <div>
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Paid On</span>
                                        <div class="font-semibold text-[#374151] mt-0.5"><%= escTrackerHtml(pay.dateText) %></div>
                                    </div>
                                    <div>
                                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Total Paid</span>
                                        <div class="font-bold text-emerald-700 mt-0.5">
                                            RM <%= df.format(pay.amount) %>
                                            <span class="inline-block ml-1 px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-700 text-[10px] font-semibold">
                                                <%= escTrackerHtml(pay.status) %>
                                            </span>
                                        </div>
                                    </div>
                                </div>

                                <button type="button"
                                        onclick="openReceiptFromBtn(this)"
                                        data-ref="<%= escTrackerHtml(pay.ref) %>"
                                        data-method="<%= escTrackerHtml(pay.method) %>"
                                        data-date="<%= escTrackerHtml(pay.dateText) %>"
                                        data-amount="<%= escTrackerHtml(df.format(pay.amount)) %>"
                                        data-status="<%= escTrackerHtml(pay.status) %>"
                                        data-demo="<%= pay.isDemo ? "true" : "false" %>"
                                        data-ren-id="<%= escTrackerHtml(item.formattedId) %>"
                                        data-plate="<%= escTrackerHtml(item.plateNumber) %>"
                                        data-vehicle="<%= escTrackerHtml(!vehicleFull.isEmpty() ? vehicleFull : "—") %>"
                                        data-provider="<%= escTrackerHtml(!item.insuranceType.isEmpty() ? item.insuranceType : "—") %>"
                                        data-coverage="<%= escTrackerHtml(!item.coverageType.isEmpty() ? item.coverageType : "Insurance & Road Tax Renewal") %>"
                                        data-period="<%= escTrackerHtml(!item.policyPeriod.isEmpty() ? item.policyPeriod : "1 Year") %>"
                                        data-cust-name="<%= escTrackerHtml(customerName) %>"
                                        data-cust-contact="<%= escTrackerHtml(!customerEmail.isEmpty() ? customerEmail : (!customerPhone.isEmpty() ? customerPhone : "—")) %>"
                                        class="inline-flex items-center justify-center gap-1.5 px-4 py-2 bg-[#202124] hover:bg-black text-white font-bold rounded-xl text-xs transition-all shrink-0">
                                    <i data-lucide="receipt" class="w-3.5 h-3.5 text-[#F5D001]"></i> View Receipt
                                </button>
                            </div>
                        <% } %>

                        <!-- Premise Collection / Pickup Banner -->
                        <% if (!item.pickupNotes.isEmpty()) { %>
                            <div class="bg-[#FEF9C3]/70 border border-[#F5D001] rounded-2xl p-4 flex items-start gap-3">
                                <div class="w-8 h-8 rounded-lg bg-[#F5D001] text-[#202124] flex items-center justify-center shrink-0 mt-0.5">
                                    <i data-lucide="map-pin" class="w-4 h-4"></i>
                                </div>
                                <div>
                                    <div class="text-[11px] font-bold text-[#202124] uppercase tracking-wider">
                                        Premise Collection / Pickup Information
                                    </div>
                                    <p class="text-xs font-medium text-[#374151] mt-1 whitespace-pre-line"><%= escTrackerHtml(item.pickupNotes) %></p>
                                </div>
                            </div>
                        <% } %>

                        <!-- Official Renewal Documents Uploaded by Admin -->
                        <% if (!item.adminDocs.isEmpty()) { %>
                            <div class="pt-2 space-y-2.5">
                                <div class="flex items-center justify-between">
                                    <div class="text-[11px] font-bold text-emerald-700 uppercase tracking-wider flex items-center gap-1.5">
                                        <i data-lucide="shield-check" class="w-3.5 h-3.5"></i>
                                        Official Renewal Documents (From Admin)
                                    </div>
                                    <span class="text-[11px] text-[#6B7280]"><%= item.adminDocs.size() %> file(s)</span>
                                </div>
                                <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                    <%
                                        for (int dIdx = 0; dIdx < item.adminDocs.size(); dIdx++) {
                                            DocItem doc = item.adminDocs.get(dIdx);
                                            String encoded = URLEncoder.encode(doc.fileOnly, "UTF-8").replace("+", "%20");
                                            String viewUrl = ctx + "/DocumentDownloadServlet?file=" + encoded + "&mode=view";
                                            String dlUrl = ctx + "/DocumentDownloadServlet?file=" + encoded;
                                    %>
                                        <div class="flex items-center justify-between gap-3 bg-emerald-50/40 border border-emerald-200 rounded-xl px-4 py-3">
                                            <div class="flex items-center gap-3 min-w-0">
                                                <div class="w-9 h-9 rounded-lg bg-[#202124] text-[#F5D001] flex items-center justify-center shrink-0">
                                                    <i data-lucide="file-check" class="w-4 h-4"></i>
                                                </div>
                                                <div class="min-w-0">
                                                    <div class="font-bold text-xs text-[#202124] truncate"><%= escTrackerHtml(doc.docType) %></div>
                                                    <div class="text-[11px] text-[#6B7280] truncate"><%= escTrackerHtml(doc.fileName) %></div>
                                                </div>
                                            </div>

                                            <div class="flex items-center gap-1.5 shrink-0">
                                                <button type="button"
                                                        onclick="openDocPreviewFromBtn(this)"
                                                        data-view-url="<%= escTrackerHtml(viewUrl) %>"
                                                        data-dl-url="<%= escTrackerHtml(dlUrl) %>"
                                                        data-title="<%= escTrackerHtml(doc.docType + " - " + doc.fileName) %>"
                                                        data-file-name="<%= escTrackerHtml(doc.fileOnly) %>"
                                                        class="inline-flex items-center gap-1 px-3 py-2 bg-[#202124] text-white font-bold rounded-xl text-xs hover:bg-black transition-all">
                                                    <i data-lucide="eye" class="w-3.5 h-3.5"></i> View
                                                </button>
                                                <a href="<%= escTrackerHtml(dlUrl) %>"
                                                   class="inline-flex items-center gap-1 px-3 py-2 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm transition-all">
                                                    <i data-lucide="download" class="w-3.5 h-3.5"></i> Download
                                                </a>
                                            </div>
                                        </div>
                                    <% } %>
                                </div>
                            </div>
                        <% } %>

                        <!-- Customer Uploaded Supporting Documents (e.g., Geran / VOC) -->
                        <% if (!item.customerDocs.isEmpty()) { %>
                            <div class="pt-2 space-y-2.5">
                                <div class="text-[11px] font-bold text-[#6B7280] uppercase tracking-wider flex items-center gap-1.5">
                                    <i data-lucide="folder" class="w-3.5 h-3.5"></i>
                                    Your Submitted Supporting Documents (Geran / VOC)
                                </div>
                                <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                    <%
                                        for (int dIdx = 0; dIdx < item.customerDocs.size(); dIdx++) {
                                            DocItem doc = item.customerDocs.get(dIdx);
                                            String encoded = URLEncoder.encode(doc.fileOnly, "UTF-8").replace("+", "%20");
                                            String viewUrl = ctx + "/DocumentDownloadServlet?file=" + encoded + "&mode=view";
                                            String dlUrl = ctx + "/DocumentDownloadServlet?file=" + encoded;
                                    %>
                                        <div class="flex items-center justify-between gap-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl px-4 py-3">
                                            <div class="flex items-center gap-3 min-w-0">
                                                <div class="w-9 h-9 rounded-lg bg-[#ECEDEF] text-[#202124] flex items-center justify-center shrink-0">
                                                    <i data-lucide="file-text" class="w-4 h-4"></i>
                                                </div>
                                                <div class="min-w-0">
                                                    <div class="font-bold text-xs text-[#202124] truncate"><%= escTrackerHtml(doc.docType) %></div>
                                                    <div class="text-[11px] text-[#6B7280] truncate"><%= escTrackerHtml(doc.fileName) %></div>
                                                </div>
                                            </div>

                                            <div class="flex items-center gap-1.5 shrink-0">
                                                <button type="button"
                                                        onclick="openDocPreviewFromBtn(this)"
                                                        data-view-url="<%= escTrackerHtml(viewUrl) %>"
                                                        data-dl-url="<%= escTrackerHtml(dlUrl) %>"
                                                        data-title="<%= escTrackerHtml(doc.docType + " - " + doc.fileName) %>"
                                                        data-file-name="<%= escTrackerHtml(doc.fileOnly) %>"
                                                        class="inline-flex items-center gap-1 px-3 py-1.5 bg-white border border-[#D1D5DB] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#F3F4F6] transition-all">
                                                    <i data-lucide="eye" class="w-3.5 h-3.5"></i> View
                                                </button>
                                                <a href="<%= escTrackerHtml(dlUrl) %>"
                                                   class="inline-flex items-center gap-1 px-3 py-1.5 bg-[#ECEDEF] text-[#202124] font-semibold rounded-xl text-xs hover:bg-[#E0E0E0] transition-all">
                                                    <i data-lucide="download" class="w-3.5 h-3.5"></i>
                                                </a>
                                            </div>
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
            <div class="flex-1 bg-[#F5F6F8] relative overflow-auto flex items-center justify-center">
                <iframe id="docPreviewFrame" src="" class="w-full h-full border-0"></iframe>
                <img id="docPreviewImg" src="" alt="Document Preview" class="hidden max-w-full max-h-full object-contain p-4" />
                <div id="docPreviewUnsupported" class="hidden text-center p-8 max-w-sm">
                    <div class="w-12 h-12 rounded-2xl bg-[#ECEDEF] text-[#202124] flex items-center justify-center mx-auto mb-3">
                        <i data-lucide="file-down" class="w-6 h-6"></i>
                    </div>
                    <h4 class="font-poppins font-bold text-sm text-[#202124]">Preview Not Available</h4>
                    <p class="text-xs text-[#6B7280] mt-1 mb-4">
                        This file format cannot be previewed inside the browser. Click below to download it.
                    </p>
                    <a id="docPreviewUnsupportedDlBtn" href="#"
                       class="inline-flex items-center gap-1.5 px-4 py-2 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-xs shadow-sm transition-colors">
                        <i data-lucide="download" class="w-3.5 h-3.5"></i> Download File
                    </a>
                </div>
            </div>
        </div>
    </div>

    <!-- Printable Payment Receipt Modal -->
    <div id="receiptModal"
         onclick="if(event.target === this) closeReceiptModal();"
         class="hidden fixed inset-0 z-[105] flex items-center justify-center bg-black/70 backdrop-blur-sm p-4">
        <div id="receiptCard" class="bg-white rounded-2xl w-full max-w-lg max-h-[90vh] overflow-y-auto shadow-2xl border border-[#E5E7EB]">
            <div class="px-6 py-5 bg-[#202124] text-white flex items-start justify-between gap-3">
                <div>
                    <div class="flex items-center gap-2">
                        <span class="font-poppins text-lg font-extrabold tracking-tight text-[#F5D001]">EnsureDrive</span>
                        <span id="rcpDemoBadge" class="hidden px-2 py-0.5 rounded bg-amber-400 text-[#202124] text-[10px] font-bold">DEMO RECEIPT</span>
                    </div>
                    <p class="text-xs text-white/70 mt-0.5">Official Payment Receipt</p>
                </div>
                <button type="button" onclick="closeReceiptModal()"
                        class="no-print p-1.5 rounded-lg text-white/70 hover:text-white hover:bg-white/10 transition-colors">
                    <i data-lucide="x" class="w-4 h-4"></i>
                </button>
            </div>

            <div class="p-6 space-y-5 text-xs">
                <div class="flex items-center justify-between gap-3 pb-4 border-b border-dashed border-[#D1D5DB]">
                    <div class="min-w-0">
                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Reference No.</span>
                        <span id="rcpRef" class="font-mono font-bold text-sm text-[#202124] break-all">—</span>
                    </div>
                    <div class="text-right shrink-0">
                        <span id="rcpStatus" class="inline-block px-2.5 py-1 rounded-full bg-emerald-100 text-emerald-700 font-bold text-[11px]">Completed</span>
                        <div id="rcpDate" class="text-[11px] text-[#6B7280] mt-1">—</div>
                    </div>
                </div>

                <div class="grid grid-cols-2 gap-4">
                    <div>
                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Billed To</span>
                        <div id="rcpCustName" class="font-semibold text-[#202124] mt-0.5">—</div>
                        <div id="rcpCustContact" class="text-[#6B7280] break-all">—</div>
                    </div>
                    <div class="text-right">
                        <span class="block text-[10px] font-bold text-[#6B7280] uppercase tracking-wider">Renewal ID</span>
                        <div id="rcpRenId" class="font-mono font-bold text-[#202124] mt-0.5">—</div>
                        <div id="rcpPlate" class="font-mono font-semibold text-[#374151]">—</div>
                    </div>
                </div>

                <div class="bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl p-4 space-y-2.5">
                    <div class="flex items-start justify-between gap-3">
                        <span class="text-[#6B7280]">Vehicle</span>
                        <span id="rcpVehicle" class="font-semibold text-[#202124] text-right">—</span>
                    </div>
                    <div class="flex items-start justify-between gap-3">
                        <span class="text-[#6B7280]">Provider</span>
                        <span id="rcpProvider" class="font-semibold text-[#202124] text-right">—</span>
                    </div>
                    <div class="flex items-start justify-between gap-3">
                        <span class="text-[#6B7280]">Plan / Period</span>
                        <span id="rcpPlan" class="font-semibold text-[#202124] text-right">—</span>
                    </div>
                    <div class="flex items-start justify-between gap-3">
                        <span class="text-[#6B7280]">Payment Method</span>
                        <span id="rcpMethod" class="font-semibold text-[#202124] text-right break-words max-w-[60%]">—</span>
                    </div>
                    <div class="pt-3 mt-2 border-t border-[#E5E7EB] flex items-center justify-between gap-3">
                        <span class="font-poppins font-bold text-sm text-[#202124]">Total Paid</span>
                        <span id="rcpAmount" class="font-poppins font-extrabold text-lg text-emerald-700">RM 0.00</span>
                    </div>
                </div>

                <p id="rcpDemoNote" class="hidden text-[11px] text-amber-800 bg-amber-50 border border-amber-200 rounded-xl px-3 py-2">
                    This transaction was recorded in <strong>Demo Payment Mode</strong> for system demonstration purposes. No real funds were charged.
                </p>

                <p class="text-[11px] text-[#6B7280] text-center">
                    This is a computer-generated receipt from EnsureDrive. Thank you for renewing with us.
                </p>

                <div class="no-print flex items-center justify-end gap-2 pt-2">
                    <button type="button" onclick="closeReceiptModal()"
                            class="px-4 py-2 bg-[#F3F4F6] hover:bg-[#E5E7EB] text-[#202124] font-semibold rounded-xl text-xs transition-all">
                        Close
                    </button>
                    <button type="button" onclick="printReceiptOnly()"
                            class="inline-flex items-center gap-1.5 px-4 py-2 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-xs shadow-sm transition-all">
                        <i data-lucide="printer" class="w-3.5 h-3.5"></i> Print Receipt
                    </button>
                </div>
            </div>
        </div>
    </div>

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

        function openDocPreviewFromBtn(btn) {
            const viewUrl = btn.getAttribute('data-view-url') || '';
            const dlUrl = btn.getAttribute('data-dl-url') || '';
            const title = btn.getAttribute('data-title') || 'Document Preview';
            const fileName = btn.getAttribute('data-file-name') || '';

            const frame = document.getElementById('docPreviewFrame');
            const img = document.getElementById('docPreviewImg');
            const unsupported = document.getElementById('docPreviewUnsupported');
            const unsupportedDl = document.getElementById('docPreviewUnsupportedDlBtn');
            const isImage = /\.(png|jpe?g|gif|webp)$/i.test(fileName);
            const isPdf = /\.pdf$/i.test(fileName);

            document.getElementById('docPreviewTitle').textContent = title;
            document.getElementById('docPreviewNewTabBtn').href = viewUrl;
            document.getElementById('docPreviewDownloadBtn').href = dlUrl;
            if (unsupportedDl) unsupportedDl.href = dlUrl;

            frame.classList.add('hidden');
            frame.src = '';
            img.classList.add('hidden');
            img.src = '';
            if (unsupported) unsupported.classList.add('hidden');

            if (isImage) {
                img.src = viewUrl;
                img.classList.remove('hidden');
            } else if (isPdf) {
                frame.src = viewUrl;
                frame.classList.remove('hidden');
            } else if (unsupported) {
                unsupported.classList.remove('hidden');
            }

            document.getElementById('docPreviewModal').classList.remove('hidden');
        }

        function closeDocPreviewModal() {
            document.getElementById('docPreviewModal').classList.add('hidden');
            document.getElementById('docPreviewFrame').src = '';
            document.getElementById('docPreviewImg').src = '';
            const unsupported = document.getElementById('docPreviewUnsupported');
            if (unsupported) unsupported.classList.add('hidden');
        }

        function openReceiptFromBtn(btn) {
            const isDemo = btn.getAttribute('data-demo') === 'true';
            document.getElementById('rcpRef').textContent         = btn.getAttribute('data-ref') || '—';
            document.getElementById('rcpStatus').textContent      = btn.getAttribute('data-status') || 'Completed';
            document.getElementById('rcpDate').textContent        = btn.getAttribute('data-date') || '—';
            document.getElementById('rcpCustName').textContent    = btn.getAttribute('data-cust-name') || 'Customer';
            document.getElementById('rcpCustContact').textContent = btn.getAttribute('data-cust-contact') || '—';
            document.getElementById('rcpRenId').textContent       = btn.getAttribute('data-ren-id') || '—';
            document.getElementById('rcpPlate').textContent       = btn.getAttribute('data-plate') || '—';
            document.getElementById('rcpVehicle').textContent     = btn.getAttribute('data-vehicle') || '—';
            document.getElementById('rcpProvider').textContent    = btn.getAttribute('data-provider') || '—';
            document.getElementById('rcpPlan').textContent        = (btn.getAttribute('data-coverage') || '—') + ' (' + (btn.getAttribute('data-period') || '1 Year') + ')';
            document.getElementById('rcpMethod').textContent      = btn.getAttribute('data-method') || '—';
            document.getElementById('rcpAmount').textContent      = 'RM ' + (btn.getAttribute('data-amount') || '0.00');

            const demoBadge = document.getElementById('rcpDemoBadge');
            const demoNote = document.getElementById('rcpDemoNote');
            if (isDemo) {
                demoBadge.classList.remove('hidden');
                demoNote.classList.remove('hidden');
            } else {
                demoBadge.classList.add('hidden');
                demoNote.classList.add('hidden');
            }

            document.getElementById('receiptModal').classList.remove('hidden');
        }

        function closeReceiptModal() {
            document.getElementById('receiptModal').classList.add('hidden');
            document.body.classList.remove('printing-receipt');
        }

        function printReceiptOnly() {
            document.body.classList.add('printing-receipt');
            window.print();
        }

        window.addEventListener('afterprint', function() {
            document.body.classList.remove('printing-receipt');
        });

        document.addEventListener('keydown', function(e) {
            if (e.key !== 'Escape') return;
            const receiptModal = document.getElementById('receiptModal');
            if (receiptModal && !receiptModal.classList.contains('hidden')) {
                closeReceiptModal();
                return;
            }
            const docModal = document.getElementById('docPreviewModal');
            if (docModal && !docModal.classList.contains('hidden')) {
                closeDocPreviewModal();
            }
        });

        // Auto-scroll dan highlight kuning menggunakan sesi pelayan (tiada ?id= di URL)
        const HIGHLIGHT_RENEWAL_ID = '<%= verifiedHighlightId %>';
        window.addEventListener('DOMContentLoaded', function() {
            if (HIGHLIGHT_RENEWAL_ID && /^\d+$/.test(HIGHLIGHT_RENEWAL_ID)) {
                const card = document.getElementById('ren-' + HIGHLIGHT_RENEWAL_ID);
                if (card) {
                    card.scrollIntoView({ behavior: 'smooth', block: 'center' });
                    card.classList.remove('border-[#E5E7EB]');
                    card.classList.add('ring-2', 'ring-[#F5D001]', 'border-[#F5D001]');
                }
            }
        });
    </script>
</body>
</html>