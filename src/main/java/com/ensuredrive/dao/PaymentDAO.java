package com.ensuredrive.dao;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Savepoint;
import java.sql.Statement;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;

import com.ensuredrive.model.Payment;
import com.ensuredrive.model.Renewal;
import com.ensuredrive.util.DBConnection;

public class PaymentDAO {

    private static final ZoneId MYT_ZONE = ZoneId.of("Asia/Kuala_Lumpur");
    private static volatile boolean schemaChecked = false;
    private static final Object SCHEMA_LOCK = new Object();

    private Date todayMyt() {
        return Date.valueOf(LocalDate.now(MYT_ZONE));
    }

    private Date toSqlDate(Object rawObj) {
        if (rawObj == null) return null;
        try {
            if (rawObj instanceof Date) return (Date) rawObj;
            if (rawObj instanceof Timestamp) {
                return Date.valueOf(((Timestamp) rawObj).toInstant().atZone(MYT_ZONE).toLocalDate());
            }
            if (rawObj instanceof OffsetDateTime) {
                return Date.valueOf(((OffsetDateTime) rawObj).atZoneSameInstant(MYT_ZONE).toLocalDate());
            }
            if (rawObj instanceof ZonedDateTime) {
                return Date.valueOf(((ZonedDateTime) rawObj).withZoneSameInstant(MYT_ZONE).toLocalDate());
            }
            if (rawObj instanceof LocalDateTime) {
                return Date.valueOf(((LocalDateTime) rawObj).toLocalDate());
            }
            if (rawObj instanceof LocalDate) {
                return Date.valueOf((LocalDate) rawObj);
            }
            String txt = rawObj.toString().trim();
            if (txt.length() >= 10) {
                return Date.valueOf(LocalDate.parse(txt.substring(0, 10)));
            }
        } catch (Exception ignored) {}
        return null;
    }

    private Object currentPaymentDateValue(Map<String, String> colTypes, String colName) {
        String type = colTypes.getOrDefault(colName, "");
        if (type.contains("timestamp")) {
            return Timestamp.from(ZonedDateTime.now(MYT_ZONE).toInstant());
        }
        return todayMyt();
    }

    private BigDecimal roundMoney(double val) {
        return BigDecimal.valueOf(val).setScale(2, RoundingMode.HALF_UP);
    }

    private String sanitizeSingleLine(String val, int maxLen, String fallback) {
        if (val == null) return fallback;
        String clean = val.replaceAll("[\\x00-\\x1F\\x7F]+", " ").trim();
        if (clean.isEmpty()) return fallback;
        return (clean.length() > maxLen) ? clean.substring(0, maxLen).trim() : clean;
    }

    private String truncateText(String val, int maxLen) {
        if (val == null) return "";
        String clean = val.trim();
        return (clean.length() > maxLen) ? clean.substring(0, maxLen).trim() : clean;
    }

    private boolean isValidPaidStatus(String status) {
        if (status == null || status.trim().isEmpty()) return true;
        String s = status.trim().toLowerCase(Locale.US);
        if (s.contains("fail") || s.contains("cancel") || s.contains("reject")
                || s.contains("refund") || s.contains("void") || s.contains("unpaid")
                || s.contains("pending")) {
            return false;
        }
        return true;
    }

    private boolean isFailedOrVoidStatus(String status) {
        if (status == null || status.trim().isEmpty()) return false;
        String s = status.trim().toLowerCase(Locale.US);
        return s.contains("fail") || s.contains("cancel") || s.contains("reject")
                || s.contains("refund") || s.contains("void");
    }

    private String generateDemoPaymentRef(int renewalId) {
        String token = UUID.randomUUID().toString().substring(0, 8).toUpperCase(Locale.US);
        return String.format(Locale.US, "DEMO-REN-%03d-%s", renewalId, token);
    }

    private void bindParams(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object p = params.get(i);
            if (p == null) {
                ps.setObject(i + 1, null);
            } else if (p instanceof Integer) {
                ps.setInt(i + 1, (Integer) p);
            } else if (p instanceof BigDecimal) {
                ps.setBigDecimal(i + 1, (BigDecimal) p);
            } else if (p instanceof Double) {
                ps.setDouble(i + 1, (Double) p);
            } else if (p instanceof Boolean) {
                ps.setBoolean(i + 1, (Boolean) p);
            } else if (p instanceof Timestamp) {
                ps.setTimestamp(i + 1, (Timestamp) p);
            } else if (p instanceof Date) {
                ps.setDate(i + 1, (Date) p);
            } else {
                ps.setString(i + 1, p.toString());
            }
        }
    }

    private Map<String, String> getColumnTypes(Connection conn, String tableName) {
        Map<String, String> cols = new HashMap<>();
        String sql = "SELECT column_name, data_type FROM information_schema.columns " +
                     "WHERE table_schema = current_schema() AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String type = rs.getString(2);
                    cols.put(rs.getString(1).toUpperCase(Locale.US),
                             type != null ? type.toLowerCase(Locale.US) : "");
                }
            }
        } catch (SQLException e) {
            System.err.println("[PaymentDAO] Unable to read columns for " + tableName + ": " + e.getMessage());
        }
        return cols;
    }

    private Set<String> getTableColumns(Connection conn, String tableName) {
        return getColumnTypes(conn, tableName).keySet();
    }

    // Dijalankan sekali sahaja dalam mod autoCommit=true supaya DDL tidak merosakkan transaksi PostgreSQL
    private void ensurePaymentSchemaOnce(Connection conn) {
        if (schemaChecked) return;
        try {
            if (!conn.getAutoCommit()) return;
        } catch (SQLException e) {
            return;
        }

        synchronized (SCHEMA_LOCK) {
            if (schemaChecked) return;

            Set<String> cols = getTableColumns(conn, "PAYMENT");
            if (cols.isEmpty()) return;

            if (!cols.contains("STATUS") && !cols.contains("PAYMENT_STATUS")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE PAYMENT ADD COLUMN IF NOT EXISTS STATUS VARCHAR(50) DEFAULT 'Completed'");
                } catch (SQLException e) {
                    System.err.println("[PaymentDAO] Unable to add STATUS column: " + e.getMessage());
                }
            }

            if (!cols.contains("PAYMENT_REF") && !cols.contains("REFERENCE_NO") && !cols.contains("TRANSACTION_ID")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE PAYMENT ADD COLUMN IF NOT EXISTS PAYMENT_REF VARCHAR(100)");
                } catch (SQLException e) {
                    System.err.println("[PaymentDAO] Unable to add PAYMENT_REF column: " + e.getMessage());
                }
            }

            schemaChecked = true;
        }
    }

    private void insertOrUpdatePaymentRecord(Connection conn, int renewalId, int customerId,
                                             BigDecimal amount, String paymentMethod,
                                             String paymentRef, String paymentStatus) throws SQLException {
        Map<String, String> colTypes = getColumnTypes(conn, "PAYMENT");
        Set<String> cols = colTypes.keySet();

        boolean exists = false;
        Integer latestPaymentId = null;
        String latestStatus = null;

        if (cols.contains("RENEWAL_ID")) {
            if (cols.contains("PAYMENT_ID")) {
                String statusSel = cols.contains("STATUS") ? "STATUS"
                                 : (cols.contains("PAYMENT_STATUS") ? "PAYMENT_STATUS" : "NULL");
                String sql = "SELECT PAYMENT_ID, " + statusSel + " AS P_STAT " +
                             "FROM PAYMENT WHERE RENEWAL_ID = ? ORDER BY PAYMENT_ID DESC LIMIT 1";
                try (PreparedStatement psCheck = conn.prepareStatement(sql)) {
                    psCheck.setInt(1, renewalId);
                    try (ResultSet rs = psCheck.executeQuery()) {
                        if (rs.next()) {
                            exists = true;
                            latestPaymentId = rs.getInt("PAYMENT_ID");
                            latestStatus = rs.getString("P_STAT");
                        }
                    }
                }
            } else {
                try (PreparedStatement psCheck = conn.prepareStatement(
                        "SELECT COUNT(*) FROM PAYMENT WHERE RENEWAL_ID = ?")) {
                    psCheck.setInt(1, renewalId);
                    try (ResultSet rs = psCheck.executeQuery()) {
                        if (rs.next() && rs.getInt(1) > 0) {
                            exists = true;
                        }
                    }
                }
            }
        }

        // Kekalkan sejarah jika baris terakhir adalah Failed/Cancelled/Rejected/Refunded/Void
        boolean tryInsert = !exists || (latestPaymentId != null && isFailedOrVoidStatus(latestStatus));

        String[] statusCandidates = "Completed".equalsIgnoreCase(paymentStatus)
                ? new String[]{"Completed", "COMPLETED", "Paid", "PAID"}
                : new String[]{paymentStatus};

        SQLException lastCheckError = null;
        for (String statusVal : statusCandidates) {
            boolean doUpdate = !tryInsert;
            Savepoint sp = conn.setSavepoint();
            try {
                executePaymentWrite(conn, colTypes, cols, doUpdate, latestPaymentId,
                        renewalId, customerId, amount, paymentMethod, paymentRef, statusVal);
                conn.releaseSavepoint(sp);
                return;
            } catch (SQLException ex) {
                try { conn.rollback(sp); } catch (SQLException ignored) {}

                // Jika jadual ada kekangan UNIQUE(RENEWAL_ID), tukar kepada UPDATE baris sedia ada
                if ("23505".equals(ex.getSQLState()) && !doUpdate && exists) {
                    Savepoint spFallback = conn.setSavepoint();
                    try {
                        executePaymentWrite(conn, colTypes, cols, true, latestPaymentId,
                                renewalId, customerId, amount, paymentMethod, paymentRef, statusVal);
                        conn.releaseSavepoint(spFallback);
                        return;
                    } catch (SQLException exUpd) {
                        try { conn.rollback(spFallback); } catch (SQLException ignored) {}
                        if ("23514".equals(exUpd.getSQLState())) {
                            lastCheckError = exUpd;
                            continue;
                        }
                        throw exUpd;
                    }
                }

                if ("23514".equals(ex.getSQLState())) {
                    lastCheckError = ex;
                    continue;
                }
                throw ex;
            }
        }
        if (lastCheckError != null) {
            throw lastCheckError;
        }
    }

    private void executePaymentWrite(Connection conn, Map<String, String> colTypes, Set<String> cols,
                                     boolean doUpdate, Integer latestPaymentId,
                                     int renewalId, int customerId, BigDecimal amount,
                                     String paymentMethod, String paymentRef,
                                     String statusVal) throws SQLException {
        if (cols.isEmpty()) {
            Date paidDate = todayMyt();
            if (doUpdate) {
                String updFallback = "UPDATE PAYMENT SET AMOUNT = ?, PAYMENT_METHOD = ?, PAYMENT_DATE = ?, STATUS = ? WHERE RENEWAL_ID = ?";
                try (PreparedStatement ps = conn.prepareStatement(updFallback)) {
                    ps.setBigDecimal(1, amount);
                    ps.setString(2, paymentMethod);
                    ps.setDate(3, paidDate);
                    ps.setString(4, statusVal);
                    ps.setInt(5, renewalId);
                    ps.executeUpdate();
                }
            } else {
                String insFallback = "INSERT INTO PAYMENT (RENEWAL_ID, AMOUNT, PAYMENT_METHOD, PAYMENT_DATE, STATUS) VALUES (?, ?, ?, ?, ?)";
                try (PreparedStatement ps = conn.prepareStatement(insFallback)) {
                    ps.setInt(1, renewalId);
                    ps.setBigDecimal(2, amount);
                    ps.setString(3, paymentMethod);
                    ps.setDate(4, paidDate);
                    ps.setString(5, statusVal);
                    ps.executeUpdate();
                }
            }
            return;
        }

        if (doUpdate && cols.contains("RENEWAL_ID")) {
            List<String> setClauses = new ArrayList<>();
            List<Object> params = new ArrayList<>();

            if (cols.contains("CUSTOMER_ID")) {
                setClauses.add("CUSTOMER_ID = ?");
                params.add(customerId);
            }
            if (cols.contains("AMOUNT")) {
                setClauses.add("AMOUNT = ?");
                params.add(amount);
            } else if (cols.contains("TOTAL_AMOUNT")) {
                setClauses.add("TOTAL_AMOUNT = ?");
                params.add(amount);
            }
            if (cols.contains("PAYMENT_METHOD")) {
                setClauses.add("PAYMENT_METHOD = ?");
                params.add(paymentMethod);
            } else if (cols.contains("METHOD")) {
                setClauses.add("METHOD = ?");
                params.add(paymentMethod);
            }
            if (cols.contains("PAYMENT_DATE")) {
                setClauses.add("PAYMENT_DATE = ?");
                params.add(currentPaymentDateValue(colTypes, "PAYMENT_DATE"));
            } else if (cols.contains("PAID_DATE")) {
                setClauses.add("PAID_DATE = ?");
                params.add(currentPaymentDateValue(colTypes, "PAID_DATE"));
            }
            if (cols.contains("STATUS")) {
                setClauses.add("STATUS = ?");
                params.add(statusVal);
            }
            if (cols.contains("PAYMENT_STATUS")) {
                setClauses.add("PAYMENT_STATUS = ?");
                params.add(statusVal);
            }
            if (cols.contains("PAYMENT_REF")) {
                setClauses.add("PAYMENT_REF = ?");
                params.add(paymentRef);
            } else if (cols.contains("REFERENCE_NO")) {
                setClauses.add("REFERENCE_NO = ?");
                params.add(paymentRef);
            } else if (cols.contains("TRANSACTION_ID")) {
                setClauses.add("TRANSACTION_ID = ?");
                params.add(paymentRef);
            }

            if (!setClauses.isEmpty()) {
                boolean byPaymentId = (latestPaymentId != null && cols.contains("PAYMENT_ID"));
                String whereClause = byPaymentId ? " WHERE PAYMENT_ID = ?" : " WHERE RENEWAL_ID = ?";
                params.add(byPaymentId ? latestPaymentId : renewalId);

                String updSql = "UPDATE PAYMENT SET " + String.join(", ", setClauses) + whereClause;
                try (PreparedStatement ps = conn.prepareStatement(updSql)) {
                    bindParams(ps, params);
                    ps.executeUpdate();
                }
            }
            return;
        }

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        if (cols.contains("RENEWAL_ID")) {
            colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId);
        }
        if (cols.contains("CUSTOMER_ID")) {
            colNames.add("CUSTOMER_ID"); placeholders.add("?"); params.add(customerId);
        }
        if (cols.contains("AMOUNT")) {
            colNames.add("AMOUNT"); placeholders.add("?"); params.add(amount);
        } else if (cols.contains("TOTAL_AMOUNT")) {
            colNames.add("TOTAL_AMOUNT"); placeholders.add("?"); params.add(amount);
        }
        if (cols.contains("PAYMENT_METHOD")) {
            colNames.add("PAYMENT_METHOD"); placeholders.add("?"); params.add(paymentMethod);
        } else if (cols.contains("METHOD")) {
            colNames.add("METHOD"); placeholders.add("?"); params.add(paymentMethod);
        }
        if (cols.contains("PAYMENT_DATE")) {
            colNames.add("PAYMENT_DATE"); placeholders.add("?"); params.add(currentPaymentDateValue(colTypes, "PAYMENT_DATE"));
        } else if (cols.contains("PAID_DATE")) {
            colNames.add("PAID_DATE"); placeholders.add("?"); params.add(currentPaymentDateValue(colTypes, "PAID_DATE"));
        }
        if (cols.contains("STATUS")) {
            colNames.add("STATUS"); placeholders.add("?"); params.add(statusVal);
        }
        if (cols.contains("PAYMENT_STATUS")) {
            colNames.add("PAYMENT_STATUS"); placeholders.add("?"); params.add(statusVal);
        }
        if (cols.contains("PAYMENT_REF")) {
            colNames.add("PAYMENT_REF"); placeholders.add("?"); params.add(paymentRef);
        } else if (cols.contains("REFERENCE_NO")) {
            colNames.add("REFERENCE_NO"); placeholders.add("?"); params.add(paymentRef);
        } else if (cols.contains("TRANSACTION_ID")) {
            colNames.add("TRANSACTION_ID"); placeholders.add("?"); params.add(paymentRef);
        }

        if (colNames.isEmpty()) {
            throw new SQLException("PAYMENT table does not contain compatible columns.");
        }

        String sql = "INSERT INTO PAYMENT (" + String.join(", ", colNames) + ") VALUES (" +
                     String.join(", ", placeholders) + ")";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            bindParams(ps, params);
            ps.executeUpdate();
        }
    }

    // Dijalankan pada sambungan baharu selepas commit supaya ralat notifikasi tidak membatalkan bayaran
    private void notifyCustomerAndAdminPaymentSuccess(int customerId, int renewalId,
                                                      int vehicleId, BigDecimal amount,
                                                      String method, String paymentRef) {
        String formattedId = String.format(Locale.US, "REN-%03d", renewalId);
        String amountText = String.format(Locale.US, "RM %.2f", amount);

        try (Connection notifConn = DBConnection.getConnection()) {
            // 1. Notifikasi kepada Customer
            if (customerId > 0) {
                Map<String, String> cTypes = getColumnTypes(notifConn, "NOTIFICATION");
                Set<String> cols = cTypes.keySet();
                if (!cols.isEmpty() && cols.contains("CUSTOMER_ID")) {
                    String title = truncateText("Payment Received (" + formattedId + ")", 150);
                    String message = truncateText(
                            "Your payment of " + amountText + " via " + method +
                            " (Ref: " + paymentRef + ") for " + formattedId +
                            " has been received. Admin is now processing your renewal & documents.", 950);

                    List<String> colNames = new ArrayList<>();
                    List<String> placeholders = new ArrayList<>();
                    List<Object> params = new ArrayList<>();

                    colNames.add("CUSTOMER_ID"); placeholders.add("?"); params.add(customerId);
                    if (cols.contains("RENEWAL_ID")) { colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId); }
                    if (cols.contains("VEHICLE_ID") && vehicleId > 0) { colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId); }
                    if (cols.contains("TITLE")) { colNames.add("TITLE"); placeholders.add("?"); params.add(title); }
                    if (cols.contains("MESSAGE")) { colNames.add("MESSAGE"); placeholders.add("?"); params.add(message); }
                    if (cols.contains("NOTIF_TYPE")) { colNames.add("NOTIF_TYPE"); placeholders.add("?"); params.add("payment"); }
                    else if (cols.contains("NOTIFICATION_TYPE")) { colNames.add("NOTIFICATION_TYPE"); placeholders.add("?"); params.add("payment"); }
                    if (cols.contains("IS_READ")) {
                        colNames.add("IS_READ"); placeholders.add("?");
                        params.add(cTypes.get("IS_READ").contains("bool") ? Boolean.FALSE : Integer.valueOf(0));
                    }
                    if (cols.contains("IS_REMINDER")) {
                        colNames.add("IS_REMINDER"); placeholders.add("?");
                        params.add(cTypes.get("IS_REMINDER").contains("bool") ? Boolean.FALSE : Integer.valueOf(0));
                    }
                    if (cols.contains("STATUS")) { colNames.add("STATUS"); placeholders.add("?"); params.add("Unread"); }

                    String sql = "INSERT INTO NOTIFICATION (" + String.join(", ", colNames) + ") VALUES (" +
                                 String.join(", ", placeholders) + ")";
                    try (PreparedStatement ps = notifConn.prepareStatement(sql)) {
                        bindParams(ps, params);
                        ps.executeUpdate();
                    } catch (SQLException e) {
                        System.err.println("[PaymentDAO] Failed to insert customer notification: " + e.getMessage());
                    }
                }
            }

            // 2. Notifikasi kepada Admin
            Map<String, String> aTypes = getColumnTypes(notifConn, "ADMIN_NOTIFICATION");
            Set<String> aCols = aTypes.keySet();
            if (!aCols.isEmpty()) {
                List<String> colNames = new ArrayList<>();
                List<String> placeholders = new ArrayList<>();
                List<Object> params = new ArrayList<>();

                String aTitle = truncateText("Customer Completed Payment (" + formattedId + ")", 150);
                String aMsg = truncateText(
                        "Payment of " + amountText + " via " + method +
                        " (Ref: " + paymentRef + ") received. Ready to upload documents & mark as settled.", 950);

                if (aCols.contains("RENEWAL_ID")) { colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId); }
                if (aCols.contains("TITLE")) { colNames.add("TITLE"); placeholders.add("?"); params.add(aTitle); }
                if (aCols.contains("MESSAGE")) { colNames.add("MESSAGE"); placeholders.add("?"); params.add(aMsg); }
                if (aCols.contains("NOTIF_TYPE")) { colNames.add("NOTIF_TYPE"); placeholders.add("?"); params.add("success"); }
                else if (aCols.contains("NOTIFICATION_TYPE")) { colNames.add("NOTIFICATION_TYPE"); placeholders.add("?"); params.add("success"); }
                if (aCols.contains("IS_READ")) {
                    colNames.add("IS_READ"); placeholders.add("?");
                    params.add(aTypes.get("IS_READ").contains("bool") ? Boolean.FALSE : Integer.valueOf(0));
                }
                if (aCols.contains("STATUS")) { colNames.add("STATUS"); placeholders.add("?"); params.add("Unread"); }

                if (!colNames.isEmpty()) {
                    String aSql = "INSERT INTO ADMIN_NOTIFICATION (" + String.join(", ", colNames) + ") VALUES (" +
                                  String.join(", ", placeholders) + ")";
                    try (PreparedStatement psAdmin = notifConn.prepareStatement(aSql)) {
                        bindParams(psAdmin, params);
                        psAdmin.executeUpdate();
                    } catch (SQLException e) {
                        System.err.println("[PaymentDAO] Failed to insert admin notification: " + e.getMessage());
                    }
                }
            }
        } catch (SQLException e) {
            System.err.println("[PaymentDAO] Unable to open connection for payment notifications: " + e.getMessage());
        }
    }

    // 1. Dapatkan permohonan pembaharuan milik pelanggan yang sedia untuk dibayar ('Payment Required' atau 'Approved')
    public Renewal getPayableRenewal(int customerId, Integer requestedRenewalId) throws SQLException {
        if (customerId <= 0 || (requestedRenewalId != null && requestedRenewalId <= 0)) {
            return null;
        }
        try (Connection conn = DBConnection.getConnection()) {
            Set<String> insCols = getTableColumns(conn, "INSURANCE");
            String insTypeExpr = insCols.contains("INSURANCE_TYPE") ? "i.INSURANCE_TYPE" : "NULL";
            String covTypeExpr = insCols.contains("COVERAGE_TYPE") ? "i.COVERAGE_TYPE" : "NULL";
            String periodExpr  = insCols.contains("POLICY_PERIOD") ? "i.POLICY_PERIOD" : "NULL";
            String priceExpr   = insCols.contains("PRICE_PER_YEAR") ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                               : (insCols.contains("PRICE") ? "COALESCE(i.PRICE, 0)" : "0");

            StringBuilder sql = new StringBuilder(
                    "SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, r.RENEWAL_DATE, r.STATUS, " +
                    "COALESCE(v.PLATE_NUMBER, '—') AS PLATE_NUMBER, v.BRAND, v.MODEL, " +
                    insTypeExpr + " AS INSURANCE_TYPE, " +
                    covTypeExpr + " AS COVERAGE_TYPE, " +
                    periodExpr + " AS POLICY_PERIOD, " +
                    priceExpr + " AS PRICE_PER_YEAR " +
                    "FROM RENEWAL r " +
                    "LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                    "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                    "WHERE r.CUSTOMER_ID = ? " +
                    "AND UPPER(TRIM(COALESCE(r.STATUS, ''))) IN ('PAYMENT REQUIRED', 'APPROVED') ");

            if (requestedRenewalId != null) {
                sql.append("AND r.RENEWAL_ID = ? ");
            }
            sql.append("ORDER BY r.RENEWAL_ID DESC LIMIT 1");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                ps.setInt(1, customerId);
                if (requestedRenewalId != null) {
                    ps.setInt(2, requestedRenewalId);
                }

                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        Renewal r = new Renewal();
                        r.setRenewalId(rs.getInt("RENEWAL_ID"));
                        r.setCustomerId(rs.getInt("CUSTOMER_ID"));
                        int vId = rs.getInt("VEHICLE_ID");
                        r.setVehicleId((!rs.wasNull() && vId > 0) ? vId : 0);

                        int insId = rs.getInt("INSURANCE_ID");
                        r.setInsuranceId(rs.wasNull() ? null : insId);

                        r.setRenewalDate(toSqlDate(rs.getObject("RENEWAL_DATE")));
                        r.setStatus(rs.getString("STATUS"));
                        r.setPlateNumber(rs.getString("PLATE_NUMBER"));
                        r.setBrand(rs.getString("BRAND") != null ? rs.getString("BRAND") : "");
                        r.setModel(rs.getString("MODEL") != null ? rs.getString("MODEL") : "");

                        String insType = rs.getString("INSURANCE_TYPE");
                        String covType = rs.getString("COVERAGE_TYPE");
                        String period = rs.getString("POLICY_PERIOD");

                        r.setInsuranceType(insType != null && !insType.trim().isEmpty() ? insType.trim() : "—");
                        String basePlan = (covType != null && !covType.trim().isEmpty()) ? covType.trim() : "Standard Plan";
                        String planDisplay = basePlan + ((period != null && !period.trim().isEmpty()) ? " (" + period.trim() + ")" : "");
                        r.setCoverageType(planDisplay);

                        double rawPrice = rs.getDouble("PRICE_PER_YEAR");
                        r.setPricePerYear((Double.isFinite(rawPrice) && rawPrice > 0.0)
                                ? roundMoney(rawPrice).doubleValue() : 0.0);
                        return r;
                    }
                }
            }
        }
        return null;
    }

    // 2. Dapatkan rekod bayaran sah terkini bagi satu permohonan (selari dengan tracker.jsp & application-detail.jsp)
    public Payment getPaymentByRenewalId(int renewalId, int customerId) throws SQLException {
        if (renewalId <= 0 || customerId <= 0) {
            return null;
        }
        try (Connection conn = DBConnection.getConnection()) {
            Set<String> cols = getTableColumns(conn, "PAYMENT");
            if (cols.isEmpty() || !cols.contains("RENEWAL_ID")) {
                return null;
            }

            String idExpr     = cols.contains("PAYMENT_ID") ? "p.PAYMENT_ID" : "0";
            String custExpr   = cols.contains("CUSTOMER_ID") ? "p.CUSTOMER_ID" : "r.CUSTOMER_ID";
            String amtExpr    = cols.contains("AMOUNT") ? "COALESCE(p.AMOUNT, 0)"
                              : (cols.contains("TOTAL_AMOUNT") ? "COALESCE(p.TOTAL_AMOUNT, 0)" : "0");
            String methExpr   = cols.contains("PAYMENT_METHOD") ? "p.PAYMENT_METHOD"
                              : (cols.contains("METHOD") ? "p.METHOD" : "NULL");
            String dateExpr   = cols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE"
                              : (cols.contains("PAID_DATE") ? "p.PAID_DATE" : "NULL");
            String statusExpr = cols.contains("STATUS") ? "p.STATUS"
                              : (cols.contains("PAYMENT_STATUS") ? "p.PAYMENT_STATUS" : "'Completed'");
            String refExpr    = cols.contains("PAYMENT_REF") ? "p.PAYMENT_REF"
                              : (cols.contains("REFERENCE_NO") ? "p.REFERENCE_NO"
                              : (cols.contains("TRANSACTION_ID") ? "p.TRANSACTION_ID" : "NULL"));
            String ordPrefix  = cols.contains("PAYMENT_DATE") ? "p.PAYMENT_DATE DESC NULLS LAST, "
                              : (cols.contains("PAID_DATE") ? "p.PAID_DATE DESC NULLS LAST, " : "");
            String orderTie   = cols.contains("PAYMENT_ID") ? "p.PAYMENT_ID DESC" : "p.RENEWAL_ID DESC";

            String sql = "SELECT " + idExpr + " AS PID, p.RENEWAL_ID AS RID, " + custExpr + " AS CID, " +
                         amtExpr + " AS AMT, " + methExpr + " AS PMETH, " + dateExpr + " AS PDATE, " +
                         statusExpr + " AS PSTAT, " + refExpr + " AS PREF " +
                         "FROM PAYMENT p " +
                         "JOIN RENEWAL r ON p.RENEWAL_ID = r.RENEWAL_ID " +
                         "WHERE p.RENEWAL_ID = ? AND r.CUSTOMER_ID = ? " +
                         "ORDER BY " + ordPrefix + orderTie;

            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, renewalId);
                ps.setInt(2, customerId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        String pStatus = sanitizeSingleLine(rs.getString("PSTAT"), 50, "Completed");
                        double amt = rs.getDouble("AMT");
                        if (!isValidPaidStatus(pStatus) || !Double.isFinite(amt) || amt <= 0.0) {
                            continue;
                        }

                        Payment p = new Payment();
                        p.setPaymentId(rs.getInt("PID"));
                        p.setRenewalId(rs.getInt("RID"));
                        p.setCustomerId(rs.getInt("CID"));
                        p.setAmount(roundMoney(amt).doubleValue());
                        p.setPaymentMethod(sanitizeSingleLine(rs.getString("PMETH"), 100, "Online Payment"));
                        p.setPaymentDate(toSqlDate(rs.getObject("PDATE")));
                        p.setStatus(pStatus);
                        String rawRef = rs.getString("PREF");
                        p.setPaymentRef(rawRef != null && !rawRef.trim().isEmpty() ? rawRef.trim() : null);
                        return p;
                    }
                }
            }
        }
        return null;
    }

    // 3. Overload asal dikekalkan untuk keserasian penuh dengan PaymentServlet sedia ada
    public boolean processPayment(int renewalId, int customerId, double amount, String paymentMethod)
            throws SQLException {
        return processPayment(renewalId, customerId, amount, paymentMethod, null);
    }

    // 4. Rekod pembayaran (rujukan resit + kunci baris + pengesahan amaun sebelah pelayan)
    public boolean processPayment(int renewalId, int customerId, double amount,
                                  String paymentMethod, String paymentRef) throws SQLException {
        if (renewalId <= 0 || customerId <= 0) {
            return false;
        }

        String updateRenewalSql =
                "UPDATE RENEWAL SET STATUS = 'Payment Completed' " +
                "WHERE RENEWAL_ID = ? AND CUSTOMER_ID = ? " +
                "AND UPPER(TRIM(COALESCE(STATUS, ''))) IN ('PAYMENT REQUIRED', 'APPROVED')";

        String cleanMethod = sanitizeSingleLine(paymentMethod, 100, "Online Payment");
        String cleanRef = sanitizeSingleLine(paymentRef, 100, generateDemoPaymentRef(renewalId));

        int vehicleId = 0;
        BigDecimal authoritativeAmount = BigDecimal.ZERO;
        Connection conn = null;

        try {
            conn = DBConnection.getConnection();
            ensurePaymentSchemaOnce(conn);

            Set<String> insCols = getTableColumns(conn, "INSURANCE");
            boolean hasPriceCol = insCols.contains("PRICE_PER_YEAR") || insCols.contains("PRICE");
            String priceExpr = insCols.contains("PRICE_PER_YEAR") ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                             : (insCols.contains("PRICE") ? "COALESCE(i.PRICE, 0)" : "0");
            String checkSql =
                    "SELECT r.VEHICLE_ID, " + priceExpr + " AS PAYABLE_AMOUNT " +
                    "FROM RENEWAL r " +
                    "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                    "WHERE r.RENEWAL_ID = ? AND r.CUSTOMER_ID = ? " +
                    "AND UPPER(TRIM(COALESCE(r.STATUS, ''))) IN ('PAYMENT REQUIRED', 'APPROVED') " +
                    "FOR UPDATE OF r";

            conn.setAutoCommit(false);

            try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                psCheck.setInt(1, renewalId);
                psCheck.setInt(2, customerId);
                try (ResultSet rs = psCheck.executeQuery()) {
                    if (!rs.next()) {
                        conn.rollback();
                        return false;
                    }
                    int vId = rs.getInt("VEHICLE_ID");
                    vehicleId = (!rs.wasNull() && vId > 0) ? vId : 0;
                    double dbPrice = rs.getDouble("PAYABLE_AMOUNT");

                    if (hasPriceCol) {
                        if (!Double.isFinite(dbPrice) || dbPrice <= 0.0) {
                            conn.rollback();
                            return false;
                        }
                        authoritativeAmount = roundMoney(dbPrice);
                    } else if (Double.isFinite(amount) && amount > 0.0) {
                        authoritativeAmount = roundMoney(amount);
                    } else {
                        conn.rollback();
                        return false;
                    }
                }
            }

            if (authoritativeAmount.compareTo(BigDecimal.ZERO) <= 0) {
                conn.rollback();
                return false;
            }

            insertOrUpdatePaymentRecord(conn, renewalId, customerId, authoritativeAmount,
                    cleanMethod, cleanRef, "Completed");

            int updatedRows;
            try (PreparedStatement psRen = conn.prepareStatement(updateRenewalSql)) {
                psRen.setInt(1, renewalId);
                psRen.setInt(2, customerId);
                updatedRows = psRen.executeUpdate();
            }

            if (updatedRows == 0) {
                conn.rollback();
                return false;
            }

            conn.commit();

        } catch (SQLException ex) {
            if (conn != null) {
                try { conn.rollback(); } catch (SQLException ignored) {}
            }
            throw ex;
        } finally {
            if (conn != null) {
                try { conn.setAutoCommit(true); } catch (SQLException ignored) {}
                try { conn.close(); } catch (SQLException ignored) {}
            }
        }

        // Hantar notifikasi dalaman selepas commit berjaya
        notifyCustomerAndAdminPaymentSuccess(customerId, renewalId, vehicleId,
                authoritativeAmount, cleanMethod, cleanRef);
        return true;
    }
}