<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.math.BigDecimal, java.math.RoundingMode, java.sql.*, java.util.*, java.text.DecimalFormat, java.net.URLEncoder, java.time.*, java.time.format.DateTimeFormatter, com.ensuredrive.util.DBConnection" %>
<%!
    public static class AgencyItem {
        int id;
        String name = "";
        double feePct;
        double svcChg;
    }

    public static class DetailDoc {
        String docType = "Document";
        String fileName = "Document.pdf";
        String fileOnly = "";
    }

    public static class PaymentSummary {
        String ref = "";
        String method = "Online Payment";
        double amount;
        String dateText = "—";
        String status = "Completed";
        boolean isDemo;
    }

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
                  .replace("\n", " ")
                  .replace("</", "<\\/");
    }

    public String safeStr(String val, String fallback) {
        if (val == null || val.trim().isEmpty()) return fallback;
        return val.trim();
    }

    public double roundMoney(double val) {
        if (!Double.isFinite(val) || val <= 0.0) return 0.0;
        return BigDecimal.valueOf(val).setScale(2, RoundingMode.HALF_UP).doubleValue();
    }

    public String formatNcdDisplay(double ncd) {
        if (!Double.isFinite(ncd) || ncd <= 0.0) return "0";
        return BigDecimal.valueOf(Math.min(100.0, ncd))
                         .setScale(2, RoundingMode.HALF_UP)
                         .stripTrailingZeros()
                         .toPlainString();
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

    public int getWorkflowStage(String status) {
        if (status == null) return 1;
        String s = status.trim().toUpperCase(Locale.US);
        if (s.contains("REJECT")) return -1;
        if (s.contains("RENEWAL COMPLETED") || s.equals("COMPLETED")) return 4;
        if (s.contains("PAYMENT COMPLETED") || s.equals("PAID")) return 3;
        if (s.equals("APPROVED") || s.contains("PAYMENT REQUIRED")) return 2;
        return 1;
    }

    public String formatWaPhone(String phone) {
        if (phone == null) return "";
        String digits = phone.replaceAll("[^0-9]", "");
        if (digits.isEmpty()) return "";
        if (digits.startsWith("00")) digits = digits.substring(2);
        if (digits.startsWith("0")) return "6" + digits;
        if (digits.startsWith("1") && digits.length() >= 9 && digits.length() <= 10) return "60" + digits;
        return digits;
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
%>
<%
    String ctx = request.getContextPath();
    if (session == null || (session.getAttribute("employee") == null && session.getAttribute("admin") == null)) {
        response.sendRedirect(ctx + "/login.jsp?tab=admin");
        return;
    }

    int renewalId = 0;
    String rawId = request.getParameter("id");
    if (rawId != null) {
        String cleanId = rawId.trim();
        if (cleanId.matches("\\d+")) {
            try { renewalId = Integer.parseInt(cleanId); } catch (Exception ignored) { renewalId = 0; }
        }
    }
    if (renewalId <= 0) {
        response.sendRedirect(ctx + "/admin/applications.jsp");
        return;
    }

    String sidebarPage = "/includes/admin-sidebar.jsp";
    if (application.getResource(sidebarPage) == null) sidebarPage = null;
    boolean hasTopbar = (application.getResource("/includes/topbar.jsp") != null);

    String flashSuccess = (String) session.getAttribute("adminFlashSuccess");
    String flashError   = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashSuccess");
    session.removeAttribute("adminFlashError");
    session.removeAttribute("flashSuccess");
    session.removeAttribute("flashError");

    ZoneId MYT = ZoneId.of("Asia/Kuala_Lumpur");
    LocalDate todayMyt = LocalDate.now(MYT);
    String defaultToday = todayMyt.toString();
    String defaultInsExp = todayMyt.plusYears(1).toString();

    String formattedId = String.format(Locale.US, "REN-%03d", Integer.valueOf(renewalId));
    DecimalFormat df = new DecimalFormat("#,##0.00");

    String status = "Pending Review";
    String renewalDate = "—";
    String adminNotes = "";
    String internalNotes = "";
    boolean hasInternalNotesCol = false;
    String pickupNotes = "";
    String customerName = "Customer";
    String customerPhone = "";
    String customerEmail = "";
    String plateNumber = "—";
    String brand = "";
    String model = "";
    String vehicleType = "Car";
    String engineCap = "";
    String insExpiry = "—";
    String rtExpiry = "—";
    int vehicleId = 0;
    String vehicleYearText = "";
    int selectedAgencyId = 0;
    String insType = "";
    String covType = "First Party (Comprehensive)";
    String policyPeriod = "1 Year";
    double quotedPrice = 0.0;
    double ncd = 0.0;
    boolean loadFailed = false;

    PaymentSummary paymentInfo = null;
    List<DetailDoc> customerDocs = new ArrayList<DetailDoc>();
    List<DetailDoc> adminDocs = new ArrayList<DetailDoc>();
    List<AgencyItem> agencies = new ArrayList<AgencyItem>();

    try (Connection conn = DBConnection.getConnection()) {
        Set<String> custCols = new HashSet<String>();
        Set<String> vehCols  = new HashSet<String>();
        Set<String> insCols  = new HashSet<String>();
        Set<String> renCols  = new HashSet<String>();
        Set<String> agCols   = new HashSet<String>();
        Set<String> payCols  = new HashSet<String>();
        Map<String, String> docColTypes = new LinkedHashMap<String, String>();

        String metaSql = "SELECT table_name, column_name, data_type FROM information_schema.columns " +
                         "WHERE table_schema = current_schema() " +
                         "AND LOWER(table_name) IN ('customer','vehicle','insurance','renewal','document','agency','payment') " +
                         "ORDER BY ordinal_position";
        try (PreparedStatement psM = conn.prepareStatement(metaSql);
             ResultSet rsM = psM.executeQuery()) {
            while (rsM.next()) {
                String t = rsM.getString(1).toUpperCase(Locale.US);
                String c = rsM.getString(2).toUpperCase(Locale.US);
                String dt = rsM.getString(3) != null ? rsM.getString(3).toLowerCase(Locale.US) : "";
                if ("CUSTOMER".equals(t)) custCols.add(c);
                else if ("VEHICLE".equals(t)) vehCols.add(c);
                else if ("INSURANCE".equals(t)) insCols.add(c);
                else if ("RENEWAL".equals(t)) renCols.add(c);
                else if ("DOCUMENT".equals(t)) docColTypes.put(c, dt);
                else if ("AGENCY".equals(t)) agCols.add(c);
                else if ("PAYMENT".equals(t)) payCols.add(c);
            }
        }

        // 1. Senarai agensi daripada jadual AGENCY
        if (!agCols.isEmpty() && agCols.contains("AGENCY_ID") && agCols.contains("AGENCY_NAME")) {
            String feePctExpr = agCols.contains("AGENCY_FEE_PERCENT") ? "COALESCE(AGENCY_FEE_PERCENT, 0)" : "0";
            String svcChgExpr = agCols.contains("SERVICE_CHARGE") ? "COALESCE(SERVICE_CHARGE, 0)" : "0";
            String agSql = "SELECT AGENCY_ID, AGENCY_NAME, " + feePctExpr + " AS FEE_PCT, " + svcChgExpr + " AS SVC_CHG " +
                           "FROM AGENCY ORDER BY AGENCY_ID ASC";
            try (PreparedStatement psAg = conn.prepareStatement(agSql);
                 ResultSet rsAg = psAg.executeQuery()) {
                Set<String> seenAgNames = new HashSet<String>();
                while (rsAg.next()) {
                    String agName = safeStr(rsAg.getString("AGENCY_NAME"), "");
                    String agKey = agName.toLowerCase(Locale.US);
                    if (agName.isEmpty() || seenAgNames.contains(agKey)) continue;
                    seenAgNames.add(agKey);

                    AgencyItem ag = new AgencyItem();
                    ag.id = rsAg.getInt("AGENCY_ID");
                    ag.name = agName;
                    double rawPct = rsAg.getDouble("FEE_PCT");
                    double rawSvc = rsAg.getDouble("SVC_CHG");
                    ag.feePct = (Double.isFinite(rawPct) && rawPct > 0.0) ? rawPct : 0.0;
                    ag.svcChg = roundMoney(rawSvc);
                    agencies.add(ag);
                }
            }
        }

        // 2. Maklumat utama permohonan, pelanggan, kenderaan & insurans
        if (renCols.isEmpty() || !renCols.contains("RENEWAL_ID")) {
            loadFailed = true;
            flashError = "Renewal records table is unavailable. Please check database configuration.";
        } else {
            boolean hasCust = !custCols.isEmpty() && renCols.contains("CUSTOMER_ID") && custCols.contains("CUSTOMER_ID");
            boolean hasVeh  = !vehCols.isEmpty() && renCols.contains("VEHICLE_ID") && vehCols.contains("VEHICLE_ID");
            boolean hasIns  = !insCols.isEmpty() && renCols.contains("INSURANCE_ID") && insCols.contains("INSURANCE_ID");
            hasInternalNotesCol = renCols.contains("INTERNAL_NOTES");

            String vehIdExpr   = renCols.contains("VEHICLE_ID") ? "r.VEHICLE_ID" : "0";
            String statusExpr  = renCols.contains("STATUS") ? "COALESCE(r.STATUS, 'Pending Review')" : "'Pending Review'";
            String renDateExpr = renCols.contains("RENEWAL_DATE") ? "r.RENEWAL_DATE"
                               : (renCols.contains("CREATED_AT") ? "r.CREATED_AT" : "NULL");
            String adminCol    = renCols.contains("ADMIN_NOTES") ? "r.ADMIN_NOTES" : "NULL";
            String internalCol = hasInternalNotesCol ? "r.INTERNAL_NOTES" : "NULL";
            String pickupCol   = renCols.contains("PICKUP_NOTES") ? "r.PICKUP_NOTES" : "NULL";

            String nameExpr  = (hasCust && custCols.contains("NAME")) ? "c.NAME"
                             : ((hasCust && custCols.contains("FULL_NAME")) ? "c.FULL_NAME" : "'Customer'");
            String phoneExpr = (hasCust && custCols.contains("PHONE_NUM")) ? "c.PHONE_NUM"
                             : ((hasCust && custCols.contains("PHONE_NUMBER")) ? "c.PHONE_NUMBER"
                             : ((hasCust && custCols.contains("PHONE")) ? "c.PHONE"
                             : ((hasCust && custCols.contains("PHONE_NO")) ? "c.PHONE_NO" : "NULL")));
            String emailExpr = (hasCust && custCols.contains("EMAIL")) ? "c.EMAIL" : "NULL";

            String plateExpr  = (hasVeh && vehCols.contains("PLATE_NUMBER")) ? "v.PLATE_NUMBER" : "NULL";
            String brandExpr  = (hasVeh && vehCols.contains("BRAND")) ? "v.BRAND" : "NULL";
            String modelExpr  = (hasVeh && vehCols.contains("MODEL")) ? "v.MODEL" : "NULL";
            String vTypeExpr  = (hasVeh && vehCols.contains("VEHICLE_TYPE")) ? "v.VEHICLE_TYPE" : "NULL";
            String vYearExpr  = (hasVeh && vehCols.contains("VEHICLE_YEAR")) ? "v.VEHICLE_YEAR"
                              : ((hasVeh && vehCols.contains("YEAR")) ? "v.YEAR"
                              : ((hasVeh && vehCols.contains("MANUFACTURE_YEAR")) ? "v.MANUFACTURE_YEAR"
                              : ((hasVeh && vehCols.contains("MODEL_YEAR")) ? "v.MODEL_YEAR" : "NULL")));
            String engExpr    = (hasVeh && vehCols.contains("ENGINE_CAPACITY")) ? "v.ENGINE_CAPACITY"
                              : ((hasVeh && vehCols.contains("ENGINE_CC")) ? "v.ENGINE_CC" : "NULL");
            String insExpExpr = (hasVeh && vehCols.contains("INSURANCE_EXPIRY")) ? "v.INSURANCE_EXPIRY"
                              : ((hasVeh && vehCols.contains("INSURANCE_EXPIRY_DATE")) ? "v.INSURANCE_EXPIRY_DATE" : "NULL");
            String rtExpExpr  = (hasVeh && vehCols.contains("ROADTAX_EXPIRY")) ? "v.ROADTAX_EXPIRY"
                              : ((hasVeh && vehCols.contains("ROAD_TAX_EXPIRY")) ? "v.ROAD_TAX_EXPIRY"
                              : ((hasVeh && vehCols.contains("ROADTAX_EXPIRY_DATE")) ? "v.ROADTAX_EXPIRY_DATE" : "NULL"));

            String insTypeExpr = (hasIns && insCols.contains("INSURANCE_TYPE")) ? "i.INSURANCE_TYPE" : "NULL";
            String covTypeExpr = (hasIns && insCols.contains("COVERAGE_TYPE")) ? "i.COVERAGE_TYPE" : "NULL";
            String periodExpr  = (hasIns && insCols.contains("POLICY_PERIOD")) ? "i.POLICY_PERIOD" : "'1 Year'";
            String priceExpr   = (hasIns && insCols.contains("PRICE_PER_YEAR")) ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                               : ((hasIns && insCols.contains("PRICE")) ? "COALESCE(i.PRICE, 0)" : "0");
            String ncdExpr     = (hasIns && insCols.contains("NCD")) ? "COALESCE(i.NCD, 0)" : "0";
            String agIdExpr    = (hasIns && insCols.contains("AGENCY_ID")) ? "COALESCE(i.AGENCY_ID, 0)" : "0";

            StringBuilder sql = new StringBuilder();
            sql.append("SELECT r.RENEWAL_ID, ")
               .append(vehIdExpr).append(" AS VEHICLE_ID, ")
               .append(renDateExpr).append(" AS REN_DATE, ")
               .append(statusExpr).append(" AS STATUS, ")
               .append(adminCol).append(" AS ADMIN_NOTES, ")
               .append(internalCol).append(" AS INTERNAL_NOTES, ")
               .append(pickupCol).append(" AS PICKUP_NOTES, ")
               .append(nameExpr).append(" AS CUSTOMER_NAME, ")
               .append(phoneExpr).append(" AS CUSTOMER_PHONE, ")
               .append(emailExpr).append(" AS CUSTOMER_EMAIL, ")
               .append(plateExpr).append(" AS PLATE_NUMBER, ")
               .append(brandExpr).append(" AS BRAND, ")
               .append(modelExpr).append(" AS MODEL, ")
               .append(vTypeExpr).append(" AS VEHICLE_TYPE, ")
               .append(vYearExpr).append(" AS VEHICLE_YEAR, ")
               .append(engExpr).append(" AS ENGINE_CAPACITY, ")
               .append(insExpExpr).append(" AS INS_EXPIRY, ")
               .append(rtExpExpr).append(" AS RT_EXPIRY, ")
               .append(insTypeExpr).append(" AS INSURANCE_TYPE, ")
               .append(covTypeExpr).append(" AS COVERAGE_TYPE, ")
               .append(periodExpr).append(" AS POLICY_PERIOD, ")
               .append(priceExpr).append(" AS PRICE_PER_YEAR, ")
               .append(ncdExpr).append(" AS NCD, ")
               .append(agIdExpr).append(" AS AGENCY_ID ")
               .append("FROM RENEWAL r ");
            if (hasCust) sql.append("LEFT JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID ");
            if (hasVeh)  sql.append("LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID ");
            if (hasIns)  sql.append("LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID ");
            sql.append("WHERE r.RENEWAL_ID = ?");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                ps.setInt(1, renewalId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        int vId          = rs.getInt("VEHICLE_ID");
                        vehicleId        = (!rs.wasNull() && vId > 0) ? vId : 0;
                        status           = safeStr(rs.getString("STATUS"), "Pending Review");
                        renewalDate      = formatPaymentDate(rs.getObject("REN_DATE"), MYT);
                        adminNotes       = safeStr(rs.getString("ADMIN_NOTES"), "");
                        internalNotes    = safeStr(rs.getString("INTERNAL_NOTES"), "");
                        pickupNotes      = safeStr(rs.getString("PICKUP_NOTES"), "");
                        customerName     = safeStr(rs.getString("CUSTOMER_NAME"), "Customer");
                        customerPhone    = safeStr(rs.getString("CUSTOMER_PHONE"), "");
                        customerEmail    = safeStr(rs.getString("CUSTOMER_EMAIL"), "");
                        plateNumber      = safeStr(rs.getString("PLATE_NUMBER"), "—");
                        brand            = safeStr(rs.getString("BRAND"), "");
                        model            = safeStr(rs.getString("MODEL"), "");
                        vehicleType      = safeStr(rs.getString("VEHICLE_TYPE"), "Car");
                        Object yrObj     = rs.getObject("VEHICLE_YEAR");
                        if (yrObj != null && !"0".equals(yrObj.toString().trim())) vehicleYearText = yrObj.toString().trim();
                        engineCap        = safeStr(rs.getString("ENGINE_CAPACITY"), "");
                        insExpiry        = formatDateOnly(rs.getObject("INS_EXPIRY"), MYT, "—");
                        rtExpiry         = formatDateOnly(rs.getObject("RT_EXPIRY"), MYT, "—");
                        insType          = safeStr(rs.getString("INSURANCE_TYPE"), "");
                        covType          = safeStr(rs.getString("COVERAGE_TYPE"), "First Party (Comprehensive)");
                        policyPeriod     = safeStr(rs.getString("POLICY_PERIOD"), "1 Year");
                        quotedPrice      = roundMoney(rs.getDouble("PRICE_PER_YEAR"));
                        double rawNcd    = rs.getDouble("NCD");
                        ncd              = Double.isFinite(rawNcd) ? Math.max(0.0, Math.min(100.0, rawNcd)) : 0.0;
                        selectedAgencyId = rs.getInt("AGENCY_ID");
                    } else {
                        response.sendRedirect(ctx + "/admin/applications.jsp");
                        return;
                    }
                }
            }

            // 3. Rekod bayaran terkini daripada jadual PAYMENT (jika ada)
            if (!payCols.isEmpty() && payCols.contains("RENEWAL_ID")) {
                String amtExpr   = payCols.contains("AMOUNT") ? "COALESCE(AMOUNT, 0)"
                                 : (payCols.contains("TOTAL_AMOUNT") ? "COALESCE(TOTAL_AMOUNT, 0)" : "0");
                String methExpr  = payCols.contains("PAYMENT_METHOD") ? "PAYMENT_METHOD"
                                 : (payCols.contains("METHOD") ? "METHOD" : "NULL");
                String dateExpr  = payCols.contains("PAYMENT_DATE") ? "PAYMENT_DATE"
                                 : (payCols.contains("PAID_DATE") ? "PAID_DATE" : "NULL");
                String statExpr  = payCols.contains("STATUS") ? "STATUS"
                                 : (payCols.contains("PAYMENT_STATUS") ? "PAYMENT_STATUS" : "'Completed'");
                String refExpr   = payCols.contains("PAYMENT_REF") ? "PAYMENT_REF"
                                 : (payCols.contains("REFERENCE_NO") ? "REFERENCE_NO"
                                 : (payCols.contains("TRANSACTION_ID") ? "TRANSACTION_ID" : "NULL"));
                String ordPrefix = payCols.contains("PAYMENT_DATE") ? "PAYMENT_DATE DESC NULLS LAST, "
                                 : (payCols.contains("PAID_DATE") ? "PAID_DATE DESC NULLS LAST, " : "");
                String ordTie    = payCols.contains("PAYMENT_ID") ? "PAYMENT_ID DESC" : "RENEWAL_ID DESC";

                String paySql = "SELECT " + amtExpr + " AS P_AMT, " + methExpr + " AS P_METH, " +
                                dateExpr + " AS P_DATE, " + statExpr + " AS P_STAT, " + refExpr + " AS P_REF " +
                                "FROM PAYMENT WHERE RENEWAL_ID = ? ORDER BY " + ordPrefix + ordTie;
                try (PreparedStatement psP = conn.prepareStatement(paySql)) {
                    psP.setInt(1, renewalId);
                    try (ResultSet rsP = psP.executeQuery()) {
                        while (rsP.next()) {
                            String pStatus = safeStr(rsP.getString("P_STAT"), "Completed");
                            double pAmt = rsP.getDouble("P_AMT");
                            if (!isValidPaidStatus(pStatus) || !Double.isFinite(pAmt) || pAmt <= 0.0) continue;

                            PaymentSummary p = new PaymentSummary();
                            String rawRef = safeStr(rsP.getString("P_REF"), "");
                            p.ref = !rawRef.isEmpty() ? rawRef : formattedId;
                            p.method = safeStr(rsP.getString("P_METH"), "Online Payment");
                            p.amount = roundMoney(pAmt);
                            p.dateText = formatPaymentDate(rsP.getObject("P_DATE"), MYT);
                            p.status = pStatus;
                            p.isDemo = p.ref.toUpperCase(Locale.US).startsWith("DEMO-")
                                    || p.method.toUpperCase(Locale.US).contains("[DEMO]");
                            paymentInfo = p;
                            break;
                        }
                    }
                } catch (SQLException ignored) {}
            }

            // 4. Dokumen daripada jadual DOCUMENT — kecualikan lajur BYTEA/BLOB/FILE_DATA supaya memori selamat
            Set<String> docCols = docColTypes.keySet();
            if (!docCols.isEmpty() && docCols.contains("RENEWAL_ID")) {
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
                    boolean hasVehicleCol = docCols.contains("VEHICLE_ID") && vehicleId > 0;
                    String orderCol = docCols.contains("DOCUMENT_ID") ? "DOCUMENT_ID" : "RENEWAL_ID";
                    String docSql = "SELECT " + String.join(", ", safeSelect) + " FROM DOCUMENT WHERE " +
                                    (hasVehicleCol ? "RENEWAL_ID = ? OR (VEHICLE_ID = ? AND RENEWAL_ID IS NULL)" : "RENEWAL_ID = ?") +
                                    " ORDER BY " + orderCol + " DESC";
                    try (PreparedStatement psDoc = conn.prepareStatement(docSql)) {
                        psDoc.setInt(1, renewalId);
                        if (hasVehicleCol) psDoc.setInt(2, vehicleId);
                        try (ResultSet rsD = psDoc.executeQuery()) {
                            ResultSetMetaData meta = rsD.getMetaData();
                            int colCount = meta.getColumnCount();
                            Set<String> seen = new HashSet<String>();
                            while (rsD.next()) {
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
                                String dedupKey = fileOnly.toLowerCase(Locale.US);
                                if (seen.contains(dedupKey)) continue;
                                seen.add(dedupKey);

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

                                DetailDoc d = new DetailDoc();
                                d.docType = (docType != null) ? docType : (isCustomerDoc ? "Supporting Document" : "Official Renewal Document");
                                d.fileName = (fileName != null) ? fileName : fileOnly;
                                d.fileOnly = fileOnly;

                                if (isCustomerDoc) customerDocs.add(d);
                                else adminDocs.add(d);
                            }
                        }
                    } catch (SQLException ignored) {}
                }
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
        loadFailed = true;
        flashError = "Unable to load application details from database. Please check server logs.";
    }

    int stage = getWorkflowStage(status);
    String waPhone = formatWaPhone(customerPhone);
    double displayPaidAmt = (paymentInfo != null) ? paymentInfo.amount : quotedPrice;
    String insLower = insType.toLowerCase(Locale.US);
    String covLower = covType.toLowerCase(Locale.US);
    String ncdDisplay = formatNcdDisplay(ncd);
    String vehicleDisplay = (brand + " " + model).trim() + (!vehicleYearText.isEmpty() ? " (" + vehicleYearText + ")" : "");
    String contactDisplay = !customerPhone.isEmpty() ? customerPhone : (!customerEmail.isEmpty() ? customerEmail : "—");

    boolean knownProvider = insLower.isEmpty()
            || insLower.contains("allianz")
            || insLower.contains("etiqa")
            || insLower.contains("zurich")
            || insLower.contains("takaful malaysia")
            || insLower.contains("kurnia");

    boolean hasMatchedAgency = false;
    for (AgencyItem ag : agencies) {
        if (selectedAgencyId > 0 && selectedAgencyId == ag.id) {
            hasMatchedAgency = true;
            break;
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title><%= escDetailHtml(formattedId) %> - Application Workflow - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>
    <style>
        body { font-family: 'Inter', sans-serif; background-color: #F5F6F8; color: #202124; }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <% if (sidebarPage != null) { %>
        <jsp:include page="<%= sidebarPage %>">
            <jsp:param name="activePage" value="applications" />
        </jsp:include>
    <% } %>

    <main class="flex-1 overflow-y-auto min-w-0">
        <% if (hasTopbar) { %>
            <jsp:include page="/includes/topbar.jsp" />
        <% } %>

        <div class="p-6 max-w-5xl mx-auto space-y-6">

            <!-- Top Navigation & Header -->
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                <div>
                    <a href="<%= escDetailHtml(ctx) %>/admin/applications.jsp"
                       class="inline-flex items-center gap-1.5 text-xs font-semibold text-[#6B7280] hover:text-[#202124] mb-2">
                        <i data-lucide="arrow-left" class="w-3.5 h-3.5"></i> Back to Application Management
                    </a>
                    <div class="flex flex-wrap items-center gap-3">
                        <h1 class="font-poppins text-2xl font-bold text-[#202124]"><%= escDetailHtml(formattedId) %></h1>
                        <% if (!loadFailed) { %>
                            <span class="font-mono font-bold text-xs bg-[#202124] text-[#F5D001] px-3 py-1 rounded-lg">
                                <%= escDetailHtml(plateNumber) %>
                            </span>
                            <span class="px-3 py-1 rounded-full text-xs font-bold bg-white border border-[#E5E7EB] text-[#202124]">
                                Status: <%= escDetailHtml(status) %>
                            </span>
                        <% } %>
                    </div>
                </div>

                <% if (!loadFailed && !waPhone.isEmpty()) { %>
                    <a href="https://wa.me/<%= escDetailHtml(waPhone) %>" target="_blank" rel="noopener noreferrer"
                       class="inline-flex items-center justify-center gap-1.5 px-4 py-2.5 bg-emerald-100 hover:bg-emerald-200 text-emerald-800 font-bold text-xs rounded-xl transition-colors shrink-0">
                        <i data-lucide="message-circle" class="w-4 h-4"></i> Contact via WhatsApp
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

            <% if (loadFailed) { %>
                <div class="bg-white border border-[#E5E7EB] rounded-2xl p-10 text-center shadow-sm">
                    <div class="w-12 h-12 rounded-2xl bg-red-50 text-red-600 flex items-center justify-center mx-auto mb-3">
                        <i data-lucide="database-zap" class="w-6 h-6"></i>
                    </div>
                    <h2 class="font-poppins text-base font-bold text-[#202124]">Application Data Unavailable</h2>
                    <p class="text-xs text-[#6B7280] mt-1">
                        Actions are temporarily disabled until the database connection is restored.
                    </p>
                    <a href="<%= escDetailHtml(ctx) %>/admin/applications.jsp"
                       class="inline-flex items-center gap-1.5 mt-4 px-4 py-2 bg-[#202124] text-white font-bold rounded-xl text-xs hover:bg-black">
                        <i data-lucide="arrow-left" class="w-3.5 h-3.5"></i> Return to Applications
                    </a>
                </div>
            <% } else { %>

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
                                <span class="font-semibold text-[#202124] break-all"><%= escDetailHtml(contactDisplay) %></span>
                                <% if (!customerPhone.isEmpty() && !customerEmail.isEmpty()) { %>
                                    <span class="block text-[11px] text-[#6B7280] break-all"><%= escDetailHtml(customerEmail) %></span>
                                <% } %>
                            </div>
                            <div>
                                <span class="text-[#6B7280] block">Vehicle Model</span>
                                <span class="font-bold text-[#202124]"><%= escDetailHtml(!vehicleDisplay.isEmpty() ? vehicleDisplay : "—") %></span>
                            </div>
                            <div>
                                <span class="text-[#6B7280] block">Type &bull; Engine &bull; NCD</span>
                                <span class="font-semibold text-[#202124]">
                                    <%= escDetailHtml(vehicleType) %> &bull;
                                    <%= escDetailHtml(!engineCap.isEmpty() ? engineCap : "—") %> &bull;
                                    <%= escDetailHtml(ncdDisplay) %>%
                                </span>
                            </div>
                            <div>
                                <span class="text-[#6B7280] block">Submitted On</span>
                                <span class="font-semibold text-[#202124]"><%= escDetailHtml(renewalDate) %></span>
                            </div>
                            <div>
                                <span class="text-[#6B7280] block">Current Expiry (Ins / RT)</span>
                                <span class="font-semibold text-[#202124]"><%= escDetailHtml(insExpiry) %> / <%= escDetailHtml(rtExpiry) %></span>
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
                                <% for (DetailDoc d : customerDocs) {
                                       String encoded = URLEncoder.encode(d.fileOnly, "UTF-8").replace("+", "%20");
                                       String vUrl = ctx + "/DocumentDownloadServlet?file=" + encoded + "&mode=view";
                                       String dUrl = ctx + "/DocumentDownloadServlet?file=" + encoded;
                                %>
                                    <div class="flex items-center justify-between gap-2 p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl">
                                        <div class="min-w-0">
                                            <div class="font-bold text-xs text-[#202124] truncate"><%= escDetailHtml(d.docType) %></div>
                                            <div class="text-[11px] text-[#6B7280] truncate"><%= escDetailHtml(d.fileName) %></div>
                                        </div>
                                        <div class="flex items-center gap-1.5 shrink-0">
                                            <button type="button"
                                                    onclick="openPreviewFromBtn(this)"
                                                    data-view-url="<%= escDetailHtml(vUrl) %>"
                                                    data-dl-url="<%= escDetailHtml(dUrl) %>"
                                                    data-title="<%= escDetailHtml(d.docType + " - " + d.fileName) %>"
                                                    data-file-name="<%= escDetailHtml(d.fileOnly) %>"
                                                    class="px-3 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs hover:bg-black">
                                                View
                                            </button>
                                            <a href="<%= escDetailHtml(dUrl) %>" class="px-3 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-lg text-xs hover:bg-[#E0BD00]">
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
                    <div class="flex items-center justify-between mb-4 flex-wrap gap-2">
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
                        <form action="<%= escDetailHtml(ctx) %>/AdminApplicationServlet" method="post" class="space-y-4 js-single-submit">
                            <input type="hidden" name="action" value="approveQuotation" />
                            <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                            <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />

                            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">Partner Agency *</label>
                                    <select id="agencySelect" name="agencyId" onchange="autoCalculateQuote()"
                                            class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs font-medium">
                                        <% if (agencies.isEmpty()) { %>
                                            <option value="0" data-feepct="0" data-svc="0">Direct / Default Agency (RM 0.00)</option>
                                        <% } else { %>
                                            <% for (int a = 0; a < agencies.size(); a++) {
                                                   AgencyItem ag = agencies.get(a);
                                                   boolean isSel = hasMatchedAgency ? (selectedAgencyId == ag.id) : (a == 0);
                                            %>
                                                <option value="<%= ag.id %>" data-feepct="<%= ag.feePct %>" data-svc="<%= ag.svcChg %>" <%= isSel ? "selected" : "" %>>
                                                    <%= escDetailHtml(ag.name) %>
                                                </option>
                                            <% } %>
                                        <% } %>
                                    </select>
                                </div>

                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">Insurance Provider *</label>
                                    <select id="insuranceTypeSelect" name="insuranceType" onchange="autoCalculateQuote()" required
                                            class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs">
                                        <% if (!knownProvider) { %>
                                            <option value="<%= escDetailHtml(insType) %>" data-mult="1.00" selected><%= escDetailHtml(insType) %></option>
                                        <% } %>
                                        <option value="Allianz" data-mult="1.05" <%= insLower.contains("allianz") ? "selected" : "" %>>Allianz General</option>
                                        <option value="Etiqa" data-mult="1.00" <%= insLower.contains("etiqa") ? "selected" : "" %>>Etiqa Takaful</option>
                                        <option value="Zurich" data-mult="1.02" <%= insLower.contains("zurich") ? "selected" : "" %>>Zurich Takaful</option>
                                        <option value="Takaful Malaysia" data-mult="0.98" <%= insLower.contains("takaful malaysia") ? "selected" : "" %>>Takaful Malaysia</option>
                                        <option value="Kurnia" data-mult="0.96" <%= insLower.contains("kurnia") ? "selected" : "" %>>Kurnia Insurans</option>
                                    </select>
                                </div>

                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">Coverage Type *</label>
                                    <select id="coverageTypeSelect" name="coverageType" onchange="autoCalculateQuote()"
                                            class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs">
                                        <option value="First Party (Comprehensive)" <%= covLower.contains("first") || covLower.contains("comprehensive") ? "selected" : "" %>>First Party (Comprehensive)</option>
                                        <option value="Third Party, Fire & Theft" <%= covLower.contains("fire") ? "selected" : "" %>>Third Party, Fire &amp; Theft</option>
                                        <option value="Third Party Only" <%= (covLower.contains("third") && !covLower.contains("fire")) ? "selected" : "" %>>Third Party Only</option>
                                    </select>
                                </div>

                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">Policy Period</label>
                                    <select id="policyPeriodSelect" name="policyPeriod" onchange="autoCalculateQuote()"
                                            class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs">
                                        <option value="1 Year" <%= !policyPeriod.toLowerCase(Locale.US).contains("6") ? "selected" : "" %>>1 Year</option>
                                        <option value="6 Months" <%= policyPeriod.toLowerCase(Locale.US).contains("6") ? "selected" : "" %>>6 Months</option>
                                    </select>
                                </div>
                            </div>

                            <div class="p-4 bg-[#F9FAFB] border border-[#E5E7EB] rounded-2xl space-y-3">
                                <div class="flex items-center justify-between flex-wrap gap-2">
                                    <span class="text-xs font-bold text-[#202124] flex items-center gap-1.5">
                                        <i data-lucide="calculator" class="w-4 h-4 text-[#2878C7]"></i>
                                        Auto-Calculated Insurance &amp; Agency Breakdown
                                    </span>
                                    <span class="text-[11px] text-[#6B7280]">
                                        Engine: <strong><%= escDetailHtml(engineCap.isEmpty() ? "1500cc (default)" : engineCap) %></strong> &bull;
                                        NCD: <strong><%= escDetailHtml(ncdDisplay) %>%</strong>
                                    </span>
                                </div>

                                <div class="grid grid-cols-1 md:grid-cols-4 gap-4">
                                    <div>
                                        <label class="block text-[11px] font-semibold text-[#6B7280] mb-1">Auto Base Insurance (RM)</label>
                                        <input type="number" step="0.01" id="autoBaseInsurance" readonly
                                               class="w-full px-3.5 py-2 bg-white border border-[#E5E7EB] rounded-xl text-xs font-semibold text-[#374151]" />
                                        <span class="text-[10px] text-[#6B7280]">After NCD + 8% SST + RM10 Stamp</span>
                                    </div>

                                    <div>
                                        <label class="block text-[11px] font-semibold text-[#6B7280] mb-1">Agency Commission / Fee (RM)</label>
                                        <input type="number" step="0.01" id="autoAgencyFee" readonly
                                               class="w-full px-3.5 py-2 bg-white border border-[#E5E7EB] rounded-xl text-xs font-semibold text-[#374151]" />
                                        <span id="agencyRateHint" class="text-[10px] text-[#6B7280]">From Agency table</span>
                                    </div>

                                    <div>
                                        <label class="block text-[11px] font-semibold text-[#6B7280] mb-1">Additional Charges / Road Tax (RM)</label>
                                        <input type="number" step="0.01" min="0" max="9999999.99" id="extraChargeInput" value="0.00" oninput="recalcGrandTotal()"
                                               class="w-full px-3.5 py-2 bg-white border border-[#D1D5DB] rounded-xl text-xs font-bold text-[#202124]" />
                                        <span class="text-[10px] text-[#6B7280]">Road tax, windscreen, runner fee</span>
                                    </div>

                                    <div>
                                        <label class="block text-[11px] font-bold text-[#202124] mb-1">Total Quotation (RM) *</label>
                                        <input type="number" step="0.01" min="0.01" max="9999999.99" id="totalAmountInput" name="totalAmount" required
                                               class="w-full px-3.5 py-2 bg-[#F5D001]/20 border border-[#F5D001] rounded-xl text-xs font-extrabold text-[#202124]" />
                                        <span class="text-[10px] text-emerald-700 font-medium">Auto-summed (editable)</span>
                                    </div>
                                </div>
                            </div>

                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Quotation Breakdown / Note to Customer</label>
                                <input type="text" id="quotationNoteInput" name="quotationNote" maxlength="1000"
                                       placeholder="Auto-generated breakdown will appear here..."
                                       class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                            </div>

                            <div class="flex flex-wrap items-center justify-between gap-3 pt-2">
                                <button type="submit"
                                        class="px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-xs hover:bg-[#E0BD00] shadow-sm disabled:opacity-60">
                                    Approve &amp; Send Quotation to Customer
                                </button>
                            </div>
                        </form>

                        <!-- Reject Form -->
                        <form action="<%= escDetailHtml(ctx) %>/AdminApplicationServlet" method="post" class="mt-4 pt-4 border-t border-[#F3F4F6] flex flex-col sm:flex-row gap-2 js-single-submit">
                            <input type="hidden" name="action" value="reject" />
                            <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                            <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />
                            <input type="text" name="reason" maxlength="1000" placeholder="Rejection reason (if invalid grant/details)..."
                                   class="flex-1 px-3.5 py-2 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                            <button type="submit" onclick="return confirm('Reject this application?');"
                                    class="px-4 py-2 bg-red-50 text-red-700 border border-red-200 font-bold rounded-xl text-xs hover:bg-red-100 disabled:opacity-60">
                                Reject Application
                            </button>
                        </form>
                    <% } else { %>
                        <div class="p-4 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl text-xs text-[#6B7280] flex flex-col sm:flex-row sm:items-center justify-between gap-2">
                            <span>
                                Quoted Plan: <strong class="text-[#202124]"><%= escDetailHtml(!insType.isEmpty() ? insType : "—") %></strong>
                                (<%= escDetailHtml(covType) %> &bull; <%= escDetailHtml(policyPeriod) %>) &bull;
                                Total: <strong class="text-[#202124]">RM <%= df.format(quotedPrice) %></strong>
                            </span>
                            <span class="inline-flex items-center gap-1 <%= stage == -1 ? "text-red-700" : "text-emerald-700" %> font-semibold shrink-0">
                                <i data-lucide="lock" class="w-3.5 h-3.5"></i> <%= stage == -1 ? "Application Closed" : "Step Locked" %>
                            </span>
                        </div>
                    <% } %>
                </div>

                <!-- STEP 2 CARD: CUSTOMER PAYMENT -->
                <div class="bg-white border <%= stage == 2 ? "border-blue-400 ring-2 ring-blue-100" : "border-[#E5E7EB]" %> rounded-2xl p-6 shadow-sm <%= stage < 2 ? "opacity-60" : "" %>">
                    <div class="flex items-center justify-between flex-wrap gap-3">
                        <div class="flex items-center gap-2.5">
                            <span class="w-7 h-7 rounded-full <%= stage > 2 ? "bg-emerald-600 text-white" : (stage == 2 ? "bg-blue-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %> flex items-center justify-center font-bold text-xs">2</span>
                            <div>
                                <h2 class="font-poppins font-bold text-base text-[#202124]">Step 2: Customer Payment Verification</h2>
                                <p class="text-xs text-[#6B7280] mt-0.5">
                                    <% if (stage == -1) { %>
                                        Application was rejected before payment.
                                    <% } else if (stage < 2) { %>
                                        Locked — Complete Step 1 (Send Quotation) first.
                                    <% } else if (stage == 2) { %>
                                        Awaiting customer payment of <strong>RM <%= df.format(quotedPrice) %></strong> in their Renewal Tracker. Step 3 unlocks automatically once paid.
                                    <% } else { %>
                                        Customer has completed payment of <strong>RM <%= df.format(displayPaidAmt) %></strong>.
                                    <% } %>
                                </p>
                            </div>
                        </div>
                        <% if (stage < 2) { %>
                            <span class="inline-flex items-center gap-1 text-xs font-bold text-[#6B7280]"><i data-lucide="lock" class="w-3.5 h-3.5"></i> <%= stage == -1 ? "Closed" : "Locked" %></span>
                        <% } else if (stage == 2) { %>
                            <span class="px-3 py-1 rounded-full text-xs font-bold bg-blue-50 text-blue-700 border border-blue-200">Pending Payment</span>
                        <% } else { %>
                            <span class="px-3 py-1 rounded-full text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">Paid</span>
                        <% } %>
                    </div>

                    <% if (paymentInfo != null) { %>
                        <div class="mt-4 pt-4 border-t border-[#F3F4F6] grid grid-cols-2 sm:grid-cols-4 gap-4 text-xs">
                            <div>
                                <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Payment Ref</span>
                                <span class="font-mono font-bold text-[#202124] break-all"><%= escDetailHtml(paymentInfo.ref) %></span>
                                <% if (paymentInfo.isDemo) { %>
                                    <span class="inline-block ml-1 px-1.5 py-0.5 rounded bg-amber-100 text-amber-800 text-[9px] font-bold">DEMO</span>
                                <% } %>
                            </div>
                            <div>
                                <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Method</span>
                                <span class="font-semibold text-[#374151] break-words"><%= escDetailHtml(paymentInfo.method) %></span>
                            </div>
                            <div>
                                <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Paid On</span>
                                <span class="font-semibold text-[#374151]"><%= escDetailHtml(paymentInfo.dateText) %></span>
                            </div>
                            <div>
                                <span class="block text-[10px] font-bold text-[#6B7280] uppercase">Amount &amp; Status</span>
                                <span class="font-bold text-emerald-700">RM <%= df.format(paymentInfo.amount) %></span>
                                <span class="inline-block ml-1 px-2 py-0.5 rounded-full bg-emerald-100 text-emerald-700 text-[10px] font-semibold"><%= escDetailHtml(paymentInfo.status) %></span>
                            </div>
                        </div>
                    <% } %>
                </div>

                <!-- STEP 3 CARD: SETTLE & COMPLETE RENEWAL -->
                <div class="bg-white border <%= stage == 3 ? "border-purple-400 ring-2 ring-purple-100" : "border-[#E5E7EB]" %> rounded-2xl p-6 shadow-sm <%= stage < 3 ? "opacity-60" : "" %>">
                    <div class="flex items-center justify-between mb-4 flex-wrap gap-2">
                        <div class="flex items-center gap-2.5">
                            <span class="w-7 h-7 rounded-full <%= stage == 4 ? "bg-emerald-600 text-white" : (stage == 3 ? "bg-purple-600 text-white" : "bg-[#E5E7EB] text-[#6B7280]") %> flex items-center justify-center font-bold text-xs">3</span>
                            <h2 class="font-poppins font-bold text-base text-[#202124]">Step 3: Settle &amp; Complete Renewal</h2>
                        </div>
                        <% if (stage < 3) { %>
                            <span class="inline-flex items-center gap-1 text-xs font-bold text-[#6B7280]">
                                <i data-lucide="lock" class="w-3.5 h-3.5"></i> <%= stage == -1 ? "Closed" : "Locked Until Customer Pays" %>
                            </span>
                        <% } else if (stage == 4) { %>
                            <span class="px-3 py-1 rounded-full text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">
                                Renewal Completed
                            </span>
                        <% } %>
                    </div>

                    <% if (stage == 3) { %>
                        <form action="<%= escDetailHtml(ctx) %>/AdminApplicationServlet" method="post" enctype="multipart/form-data" class="space-y-4 js-single-submit">
                            <input type="hidden" name="action" value="settleRenewal" />
                            <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                            <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />

                            <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">Completion Date *</label>
                                    <input type="date" id="completionDateInput" name="completionDate" value="<%= defaultToday %>" onchange="syncSettleDateMins()" required
                                           class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                                </div>
                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">New Insurance Expiry *</label>
                                    <input type="date" id="insuranceExpiryInput" name="insuranceExpiry" value="<%= defaultInsExp %>" min="<%= defaultToday %>" required
                                           class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                                </div>
                                <div>
                                    <label class="block text-xs font-semibold text-[#374151] mb-1">New Road Tax Expiry *</label>
                                    <input type="date" id="roadTaxExpiryInput" name="roadTaxExpiry" value="<%= defaultInsExp %>" min="<%= defaultToday %>" required
                                           class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl text-xs" />
                                </div>
                            </div>

                            <div>
                                <label class="block text-xs font-semibold text-[#374151] mb-1">Upload Official Cover Note &amp; Road Tax Receipt (PDF, JPG, PNG, WEBP, DOC/DOCX &bull; Max 15MB each, 50MB total)</label>
                                <input type="file" name="finalDocuments" multiple accept=".pdf,.jpg,.jpeg,.png,.webp,.doc,.docx" onchange="validateSelectedFiles(this)"
                                       class="w-full text-xs border border-[#D1D5DB] rounded-xl p-2.5 bg-[#F9FAFB] file:mr-3 file:py-1.5 file:px-3 file:rounded-lg file:border-0 file:text-xs file:font-semibold file:bg-[#202124] file:text-white" />
                            </div>

                            <button type="submit"
                                    class="px-6 py-2.5 bg-emerald-600 text-white font-bold rounded-xl text-xs hover:bg-emerald-700 shadow-sm disabled:opacity-60">
                                Complete &amp; Settle Renewal
                            </button>
                        </form>
                    <% } else if (stage == 4) { %>
                        <div class="p-4 bg-emerald-50/70 border border-emerald-200 rounded-xl text-xs text-emerald-900 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                            <span>
                                This application is settled. New expiry dates:
                                <strong>Insurance <%= escDetailHtml(insExpiry) %></strong> &bull;
                                <strong>Road Tax <%= escDetailHtml(rtExpiry) %></strong>.
                                You can attach extra documents or pickup notes below.
                            </span>
                            <a href="<%= escDetailHtml(ctx) %>/admin/finance.jsp"
                               class="inline-flex items-center gap-1.5 px-3.5 py-2 bg-[#202124] text-white font-bold rounded-xl text-xs shrink-0 hover:bg-black">
                                View in Finance
                            </a>
                        </div>
                    <% } else { %>
                        <p class="text-xs text-[#6B7280]">
                            <%= stage == -1 ? "This application is closed." : "This step is strictly locked until the customer completes payment in Step 2." %>
                        </p>
                    <% } %>

                    <!-- Dokumen Rasmi yang Dimuat Naik Admin -->
                    <% if (!adminDocs.isEmpty()) { %>
                        <div class="mt-5 pt-4 border-t border-[#E5E7EB] space-y-2.5">
                            <h3 class="font-poppins font-bold text-xs uppercase tracking-wider text-[#6B7280] flex items-center gap-1.5">
                                <i data-lucide="file-text" class="w-3.5 h-3.5 text-emerald-600"></i> Official Documents Uploaded by Admin
                            </h3>
                            <div class="space-y-2">
                                <% for (DetailDoc ad : adminDocs) {
                                       String encoded = URLEncoder.encode(ad.fileOnly, "UTF-8").replace("+", "%20");
                                       String avUrl = ctx + "/DocumentDownloadServlet?file=" + encoded + "&mode=view";
                                       String adUrl = ctx + "/DocumentDownloadServlet?file=" + encoded;
                                %>
                                    <div class="flex items-center justify-between gap-2 p-3 bg-[#F9FAFB] border border-[#E5E7EB] rounded-xl">
                                        <div class="min-w-0">
                                            <div class="font-bold text-xs text-[#202124] truncate"><%= escDetailHtml(ad.docType) %></div>
                                            <div class="text-[11px] text-[#6B7280] truncate"><%= escDetailHtml(ad.fileName) %></div>
                                        </div>
                                        <div class="flex items-center gap-1.5 shrink-0">
                                            <button type="button"
                                                    onclick="openPreviewFromBtn(this)"
                                                    data-view-url="<%= escDetailHtml(avUrl) %>"
                                                    data-dl-url="<%= escDetailHtml(adUrl) %>"
                                                    data-title="<%= escDetailHtml(ad.docType + " - " + ad.fileName) %>"
                                                    data-file-name="<%= escDetailHtml(ad.fileOnly) %>"
                                                    class="px-3 py-1.5 bg-[#202124] text-white font-bold rounded-lg text-xs hover:bg-black">
                                                View
                                            </button>
                                            <a href="<%= escDetailHtml(adUrl) %>" class="px-3 py-1.5 bg-[#F5D001] text-[#202124] font-bold rounded-lg text-xs hover:bg-[#E0BD00]">
                                                Download
                                            </a>
                                        </div>
                                    </div>
                                <% } %>
                            </div>
                        </div>
                    <% } %>
                </div>

                <!-- Additional Documents / Pickup Info, Customer-Visible Status Notes & Internal Staff Notes -->
                <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
                    <% if (stage >= 3) { %>
                        <div class="bg-white border border-[#E5E7EB] rounded-2xl p-5 shadow-sm space-y-3">
                            <h3 class="font-poppins font-bold text-sm text-[#202124] flex items-center gap-2">
                                <i data-lucide="map-pin" class="w-4 h-4 text-[#F5D001]"></i> Additional Documents &amp; Pickup Info
                            </h3>
                            <form action="<%= escDetailHtml(ctx) %>/AdminApplicationServlet" method="post" enctype="multipart/form-data" class="space-y-3 text-xs js-single-submit">
                                <input type="hidden" name="action" value="uploadDocs" />
                                <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                                <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />
                                <div>
                                    <label class="block font-semibold text-[#374151] mb-1">Document Label</label>
                                    <input type="text" name="docType" maxlength="100" value="Official Renewal Document"
                                           class="w-full px-3.5 py-2 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl" />
                                </div>
                                <div>
                                    <label class="block font-semibold text-[#374151] mb-1">Attach File(s) (Optional &bull; Max 15MB each)</label>
                                    <input type="file" name="documentFiles" multiple accept=".pdf,.jpg,.jpeg,.png,.webp,.doc,.docx" onchange="validateSelectedFiles(this)"
                                           class="w-full border border-[#D1D5DB] rounded-xl p-2 bg-[#F9FAFB] file:mr-2 file:py-1 file:px-2.5 file:rounded-lg file:border-0 file:text-[11px] file:font-semibold file:bg-[#202124] file:text-white" />
                                </div>
                                <div>
                                    <label class="block font-semibold text-[#374151] mb-1">Premise Collection / Pickup Instructions</label>
                                    <textarea name="pickupNotes" rows="2" maxlength="1000" placeholder="e.g., Collect physical road tax sticker at HQ counter, Mon-Fri 9am-5pm."
                                              class="w-full px-3.5 py-2 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl"><%= escDetailHtml(pickupNotes) %></textarea>
                                </div>
                                <button type="submit"
                                        class="px-4 py-2 bg-[#202124] text-white font-bold rounded-xl text-xs hover:bg-black disabled:opacity-60">
                                    Save Update &amp; Notify Customer
                                </button>
                            </form>
                        </div>
                    <% } %>

                    <!-- Customer-Visible Status Notes (ADMIN_NOTES) -->
                    <div class="bg-white border border-[#E5E7EB] rounded-2xl p-5 shadow-sm space-y-3">
                        <div class="flex items-center justify-between gap-2 flex-wrap">
                            <h3 class="font-poppins font-bold text-sm text-[#202124] flex items-center gap-2">
                                <i data-lucide="sticky-note" class="w-4 h-4 text-[#6B7280]"></i> Customer-Visible Status Notes
                            </h3>
                            <span class="px-2 py-0.5 rounded-full bg-amber-50 border border-amber-200 text-amber-800 text-[10px] font-bold">
                                Shown to Customer in Tracker
                            </span>
                        </div>
                        <form action="<%= escDetailHtml(ctx) %>/AdminApplicationServlet" method="post" class="space-y-3 text-xs js-single-submit">
                            <input type="hidden" name="action" value="saveNotes" />
                            <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                            <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />
                            <textarea id="adminNotesInput" name="adminNotes" rows="4" maxlength="1000"
                                      placeholder="Add quotation notes, follow-up updates, or rejection reason (do not put confidential internal remarks here)..."
                                      class="w-full px-3.5 py-2.5 bg-[#F9FAFB] border border-[#D1D5DB] rounded-xl"><%= escDetailHtml(adminNotes) %></textarea>
                            <div class="flex items-center justify-between gap-2 flex-wrap">
                                <button type="submit"
                                        class="px-4 py-2 bg-[#F3F4F6] hover:bg-[#E5E7EB] text-[#202124] font-bold rounded-xl text-xs transition-colors disabled:opacity-60">
                                    Save Notes
                                </button>
                                <span class="text-[11px] text-[#6B7280]"><span id="adminNotesCount"><%= adminNotes.length() %></span> / 1000</span>
                            </div>
                        </form>
                    </div>

                    <!-- Internal Staff Notes (INTERNAL_NOTES — Admin Only, Hidden from Customer) -->
                    <div class="bg-slate-50 border border-slate-300 rounded-2xl p-5 shadow-sm space-y-3 <%= stage >= 3 ? "lg:col-span-2" : "" %>">
                        <div class="flex items-center justify-between gap-2 flex-wrap">
                            <h3 class="font-poppins font-bold text-sm text-slate-900 flex items-center gap-2">
                                <i data-lucide="lock" class="w-4 h-4 text-slate-600"></i> Internal Staff Notes
                            </h3>
                            <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full bg-slate-800 text-white text-[10px] font-bold">
                                <i data-lucide="eye-off" class="w-3 h-3"></i> Admin Only &bull; Hidden from Customer
                            </span>
                        </div>

                        <% if (!hasInternalNotesCol) { %>
                            <div class="p-3 bg-amber-50 border border-amber-200 rounded-xl text-[11px] text-amber-900 flex items-start gap-2">
                                <i data-lucide="alert-triangle" class="w-4 h-4 text-amber-600 shrink-0 mt-0.5"></i>
                                <div>
                                    Column <code class="font-mono font-bold">INTERNAL_NOTES</code> is missing in the <code class="font-mono font-bold">RENEWAL</code> table.
                                    Run this SQL migration first, then refresh this page:
                                    <code class="block mt-1 px-2 py-1 bg-white border border-amber-200 rounded font-mono text-[10px] text-slate-800 break-all">ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS INTERNAL_NOTES TEXT;</code>
                                </div>
                            </div>
                        <% } %>

                        <form action="<%= escDetailHtml(ctx) %>/AdminApplicationServlet" method="post" class="space-y-3 text-xs js-single-submit">
                            <input type="hidden" name="action" value="saveInternalNotes" />
                            <input type="hidden" name="renewalId" value="<%= renewalId %>" />
                            <input type="hidden" name="redirect" value="/admin/application-detail.jsp?id=<%= renewalId %>" />
                            <textarea id="internalNotesInput" name="internalNotes" rows="4" maxlength="2000"
                                      <%= hasInternalNotesCol ? "" : "disabled" %>
                                      placeholder="Confidential staff remarks, agency call logs, verification findings, or follow-up checklist (never shown to customer)..."
                                      class="w-full px-3.5 py-2.5 bg-white border border-slate-300 rounded-xl text-slate-900 disabled:bg-slate-100 disabled:text-slate-500"><%= escDetailHtml(internalNotes) %></textarea>
                            <div class="flex items-center justify-between gap-2 flex-wrap">
                                <button type="submit" <%= hasInternalNotesCol ? "" : "disabled" %>
                                        class="px-4 py-2 bg-slate-800 hover:bg-slate-900 text-white font-bold rounded-xl text-xs transition-colors disabled:opacity-50">
                                    Save Internal Notes
                                </button>
                                <span class="text-[11px] text-slate-500">
                                    Not sent via email/notification &bull; <span id="internalNotesCount"><%= internalNotes.length() %></span> / 2000
                                </span>
                            </div>
                        </form>
                    </div>
                </div>

            <% } %>
        </div>
    </main>

    <!-- Document Preview Modal (PDF / Image) -->
    <div id="previewModal" onclick="if(event.target === this) closePreview();"
         class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/75 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl w-full max-w-4xl h-[85vh] flex flex-col shadow-2xl overflow-hidden">
            <div class="px-5 py-3.5 bg-[#202124] text-white flex items-center justify-between gap-3">
                <span id="previewTitle" class="font-poppins font-bold text-sm truncate">Document Preview</span>
                <div class="flex items-center gap-2 shrink-0">
                    <a id="previewNewTabBtn" href="#" target="_blank" rel="noopener noreferrer"
                       class="px-3 py-1.5 bg-white/10 hover:bg-white/20 text-white rounded-lg text-xs font-semibold">Open Tab</a>
                    <a id="previewDlBtn" href="#"
                       class="px-3 py-1.5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] rounded-lg text-xs font-bold">Download</a>
                    <button type="button" onclick="closePreview()" class="p-1.5 text-white/70 hover:text-white">
                        <i data-lucide="x" class="w-4 h-4"></i>
                    </button>
                </div>
            </div>
            <div class="flex-1 bg-[#F5F6F8] relative overflow-auto flex items-center justify-center">
                <iframe id="previewFrame" src="" class="w-full h-full border-0"></iframe>
                <img id="previewImg" src="" alt="Document Preview" class="hidden max-w-full max-h-full object-contain p-4" />
                <div id="previewUnsupported" class="hidden text-center p-8 max-w-sm">
                    <div class="w-12 h-12 rounded-2xl bg-[#ECEDEF] text-[#202124] flex items-center justify-center mx-auto mb-3">
                        <i data-lucide="file-down" class="w-6 h-6"></i>
                    </div>
                    <h4 class="font-poppins font-bold text-sm text-[#202124]">Preview Not Available</h4>
                    <p class="text-xs text-[#6B7280] mt-1 mb-4">
                        This file format cannot be previewed inside the browser. Click below to download it.
                    </p>
                    <a id="previewUnsupportedDlBtn" href="#"
                       class="inline-flex items-center gap-1.5 px-4 py-2 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-xs shadow-sm transition-colors">
                        <i data-lucide="download" class="w-3.5 h-3.5"></i> Download File
                    </a>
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
            const drawer = document.getElementById('mobileNavDrawer');
            if (drawer) drawer.classList.remove('hidden');
        }
        function closeMobileNav() {
            const drawer = document.getElementById('mobileNavDrawer');
            if (drawer) drawer.classList.add('hidden');
        }

        const VEH_TYPE = "<%= escDetailJs(vehicleType) %>";
        const rawCap = "<%= escDetailJs(engineCap) %>".replace(/,/g, '');
        const capMatch = rawCap.match(/\d+(?:\.\d+)?/);
        const parsedCap = capMatch ? parseFloat(capMatch[0]) : 1500;
        const ENGINE_CC = (parsedCap > 0)
            ? ((parsedCap < 20) ? Math.round(parsedCap * 1000) : Math.round(parsedCap))
            : 1500;
        const NCD_PCT = Math.max(0, Math.min(100, parseFloat("<%= ncd %>") || 0));
        let noteManuallyEdited = false;

        function autoCalculateQuote() {
            const agSel = document.getElementById('agencySelect');
            const insSel = document.getElementById('insuranceTypeSelect');
            const covSel = document.getElementById('coverageTypeSelect');
            const perSel = document.getElementById('policyPeriodSelect');
            if (!agSel || !insSel || !covSel || !perSel) return;

            let grossTariff = 680.00;
            if (VEH_TYPE.toLowerCase().includes('motor')) {
                grossTariff = ENGINE_CC <= 150 ? 140.00 : (ENGINE_CC <= 250 ? 220.00 : 380.00);
            } else {
                if (ENGINE_CC <= 1000) grossTariff = 520.00;
                else if (ENGINE_CC <= 1400) grossTariff = 650.00;
                else if (ENGINE_CC <= 1650) grossTariff = 780.00;
                else if (ENGINE_CC <= 2200) grossTariff = 1050.00;
                else grossTariff = 1450.00;
            }

            const covVal = covSel.value;
            if (covVal.includes('Third Party Only')) {
                grossTariff = grossTariff * 0.35;
            } else if (covVal.includes('Fire & Theft')) {
                grossTariff = grossTariff * 0.70;
            }

            const providerMult = parseFloat(insSel.options[insSel.selectedIndex].dataset.mult) || 1.0;
            const periodMult = perSel.value === '6 Months' ? 0.55 : 1.0;
            grossTariff = grossTariff * providerMult * periodMult;

            const afterNcd = grossTariff * (1 - (NCD_PCT / 100.0));
            const baseInsuranceTotal = (afterNcd * 1.08) + 10.00;

            const agOpt = agSel.options[agSel.selectedIndex];
            const feePct = Math.max(0, parseFloat(agOpt.dataset.feepct) || 0);
            const svcChg = Math.max(0, parseFloat(agOpt.dataset.svc) || 0);
            const agencyFeeTotal = (baseInsuranceTotal * (feePct / 100.0)) + svcChg;

            document.getElementById('autoBaseInsurance').value = (Math.round(baseInsuranceTotal * 100) / 100).toFixed(2);
            document.getElementById('autoAgencyFee').value = (Math.round(agencyFeeTotal * 100) / 100).toFixed(2);
            document.getElementById('agencyRateHint').textContent =
                feePct.toFixed(2) + "% + RM " + svcChg.toFixed(2) + " (" + agOpt.text.trim() + ")";

            recalcGrandTotal();
        }

        function recalcGrandTotal() {
            const baseEl = document.getElementById('autoBaseInsurance');
            const feeEl  = document.getElementById('autoAgencyFee');
            const extEl  = document.getElementById('extraChargeInput');
            const totEl  = document.getElementById('totalAmountInput');
            if (!baseEl || !feeEl || !extEl || !totEl) return;

            const baseCents  = Math.round(Math.max(0, parseFloat(baseEl.value) || 0) * 100);
            const feeCents   = Math.round(Math.max(0, parseFloat(feeEl.value) || 0) * 100);
            const extraCents = Math.round(Math.max(0, parseFloat(extEl.value) || 0) * 100);
            const totalCents = baseCents + feeCents + extraCents;

            totEl.value = (totalCents / 100).toFixed(2);

            const agSel = document.getElementById('agencySelect');
            const agName = (agSel && agSel.options.length > 0) ? agSel.options[agSel.selectedIndex].text.trim() : "Agency";
            const noteEl = document.getElementById('quotationNoteInput');
            if (noteEl && !noteManuallyEdited) {
                noteEl.value = "Insurance Base (incl. 8% SST & Stamp): RM " + (baseCents / 100).toFixed(2) +
                               " | " + agName + " Fee: RM " + (feeCents / 100).toFixed(2) +
                               " | Additional/Road Tax: RM " + (extraCents / 100).toFixed(2);
            }
        }

        function syncSettleDateMins() {
            const compEl = document.getElementById('completionDateInput');
            const insEl  = document.getElementById('insuranceExpiryInput');
            const rtEl   = document.getElementById('roadTaxExpiryInput');
            if (!compEl || !compEl.value) return;
            if (insEl) insEl.min = compEl.value;
            if (rtEl) rtEl.min = compEl.value;
        }

        function validateSelectedFiles(input) {
            if (!input || !input.files || input.files.length === 0) return;
            const maxSingle = 15 * 1024 * 1024;
            const maxTotal = 50 * 1024 * 1024;
            const allowedExt = /\.(pdf|jpe?g|png|webp|docx?)$/i;
            let totalBytes = 0;

            for (let i = 0; i < input.files.length; i++) {
                const f = input.files[i];
                totalBytes += f.size;
                if (!allowedExt.test(f.name)) {
                    alert("Unsupported file format: " + f.name + "\nAllowed: PDF, JPG, PNG, WEBP, DOC, DOCX.");
                    input.value = '';
                    return;
                }
                if (f.size > maxSingle) {
                    alert("File exceeds 15MB limit: " + f.name);
                    input.value = '';
                    return;
                }
            }
            if (totalBytes > maxTotal) {
                alert("Total selected files exceed the 50MB upload limit.");
                input.value = '';
            }
        }

        function bindCharCounter(inputId, countId) {
            const inputEl = document.getElementById(inputId);
            const countEl = document.getElementById(countId);
            if (!inputEl || !countEl) return;
            const update = function() {
                countEl.textContent = String(inputEl.value.length);
            };
            inputEl.addEventListener('input', update);
            update();
        }

        function openPreviewFromBtn(btn) {
            const vUrl = btn.getAttribute('data-view-url') || '';
            const dUrl = btn.getAttribute('data-dl-url') || '';
            const title = btn.getAttribute('data-title') || 'Document Preview';
            const fileName = btn.getAttribute('data-file-name') || '';

            const frame = document.getElementById('previewFrame');
            const img = document.getElementById('previewImg');
            const unsupported = document.getElementById('previewUnsupported');
            const unsupportedDl = document.getElementById('previewUnsupportedDlBtn');
            const isImage = /\.(png|jpe?g|gif|webp)$/i.test(fileName);
            const isPdf = /\.pdf$/i.test(fileName);

            document.getElementById('previewTitle').textContent = title;
            document.getElementById('previewNewTabBtn').href = vUrl;
            document.getElementById('previewDlBtn').href = dUrl;
            if (unsupportedDl) unsupportedDl.href = dUrl;

            frame.classList.add('hidden');
            frame.src = '';
            img.classList.add('hidden');
            img.src = '';
            if (unsupported) unsupported.classList.add('hidden');

            if (isImage) {
                img.src = vUrl;
                img.classList.remove('hidden');
            } else if (isPdf) {
                frame.src = vUrl;
                frame.classList.remove('hidden');
            } else if (unsupported) {
                unsupported.classList.remove('hidden');
            }
            document.getElementById('previewModal').classList.remove('hidden');
        }

        function closePreview() {
            document.getElementById('previewModal').classList.add('hidden');
            document.getElementById('previewFrame').src = '';
            document.getElementById('previewImg').src = '';
            const unsupported = document.getElementById('previewUnsupported');
            if (unsupported) unsupported.classList.add('hidden');
        }

        document.addEventListener('keydown', function(e) {
            if (e.key === 'Escape') {
                const modal = document.getElementById('previewModal');
                if (modal && !modal.classList.contains('hidden')) closePreview();
            }
        });

        document.addEventListener('DOMContentLoaded', function() {
            const noteEl = document.getElementById('quotationNoteInput');
            if (noteEl) {
                noteEl.addEventListener('input', function() {
                    noteManuallyEdited = noteEl.value.trim().length > 0;
                });
            }
            if (document.getElementById('agencySelect')) {
                autoCalculateQuote();
            }
            syncSettleDateMins();
            bindCharCounter('adminNotesInput', 'adminNotesCount');
            bindCharCounter('internalNotesInput', 'internalNotesCount');

            document.querySelectorAll('form.js-single-submit').forEach(function(form) {
                form.addEventListener('submit', function() {
                    const btns = form.querySelectorAll('button[type="submit"]');
                    btns.forEach(function(b) {
                        b.disabled = true;
                        if (!b.dataset.origText) b.dataset.origText = b.textContent;
                        b.textContent = 'Processing...';
                    });
                });
            });
        });
    </script>
</body>
</html>