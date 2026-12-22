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
import java.util.HashSet;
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

    private static class ColumnMeta {
        final String dataType;
        final Integer maxLength;
        final boolean nullable;
        final boolean hasDefault;
        final boolean isIdentity;

        ColumnMeta(String dataType, Integer maxLength, boolean nullable, boolean hasDefault, boolean isIdentity) {
            this.dataType = (dataType != null) ? dataType.toLowerCase(Locale.US) : "";
            this.maxLength = maxLength;
            this.nullable = nullable;
            this.hasDefault = hasDefault;
            this.isIdentity = isIdentity;
        }
    }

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

    private boolean isTextType(ColumnMeta meta) {
        return meta != null && (meta.dataType.contains("char") || meta.dataType.contains("text"));
    }

    private boolean isFloatType(ColumnMeta meta) {
        return meta != null && (meta.dataType.contains("double") || meta.dataType.contains("real") || meta.dataType.contains("float"));
    }

    private Object paymentDateValueForMeta(ColumnMeta meta) {
        if (meta == null) {
            return todayMyt();
        }
        if (meta.dataType.contains("timestamp")) {
            return Timestamp.from(ZonedDateTime.now(MYT_ZONE).toInstant());
        }
        if (isTextType(meta)) {
            return fitToColumn(LocalDate.now(MYT_ZONE).toString(), meta, "2026-01-01");
        }
        return todayMyt();
    }

    private Object amountValueForMeta(BigDecimal amount, ColumnMeta meta) {
        if (isTextType(meta)) {
            return fitToColumn(amount.toPlainString(), meta, "0.00");
        }
        if (isFloatType(meta)) {
            return Double.valueOf(amount.doubleValue());
        }
        return amount;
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

    private String fitToColumn(String val, ColumnMeta meta, String fallback) {
        String clean = sanitizeSingleLine(val, 200, fallback);
        if (meta != null && meta.maxLength != null && meta.maxLength > 0 && clean.length() > meta.maxLength) {
            clean = clean.substring(0, meta.maxLength).trim();
            if (clean.isEmpty() && fallback != null && !fallback.isEmpty()) {
                clean = (fallback.length() > meta.maxLength) ? fallback.substring(0, meta.maxLength) : fallback;
            }
        }
        return clean;
    }

    // Ringkaskan label kaedah bayaran jika lajur PAYMENT_METHOD lebih pendek (contoh: VARCHAR(30))
    private String formatMethodForColumn(String method, ColumnMeta meta) {
        String clean = sanitizeSingleLine(method, 200, "Online Payment");
        if (meta == null || meta.maxLength == null || meta.maxLength <= 0 || clean.length() <= meta.maxLength) {
            return clean;
        }
        int maxLen = meta.maxLength;
        String shortened = clean
                .replace("Online Banking (FPX) - ", "FPX - ")
                .replace("Debit / Credit Card (", "Card (")
                .replace(" (BNPL - 3x)", "")
                .replace(" (BNPL)", "");
        if (shortened.length() <= maxLen) {
            return shortened;
        }
        String withoutDemo = shortened.replace(" [Demo]", "").trim();
        if (withoutDemo.length() <= maxLen) {
            return withoutDemo;
        }
        return withoutDemo.substring(0, maxLen).trim();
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
            } else if (p instanceof Long) {
                ps.setLong(i + 1, (Long) p);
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

    private Map<String, ColumnMeta> getColumnMeta(Connection conn, String tableName) {
        Map<String, ColumnMeta> cols = new HashMap<>();
        String sqlWithIdentity =
                "SELECT column_name, data_type, character_maximum_length, is_nullable, column_default, is_identity " +
                "FROM information_schema.columns " +
                "WHERE table_schema = current_schema() AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sqlWithIdentity)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String colName = rs.getString(1).toUpperCase(Locale.US);
                    String type = rs.getString(2);
                    int maxLenVal = rs.getInt(3);
                    Integer maxLen = rs.wasNull() ? null : Integer.valueOf(maxLenVal);
                    boolean nullable = "YES".equalsIgnoreCase(rs.getString(4));
                    boolean hasDefault = rs.getString(5) != null && !rs.getString(5).trim().isEmpty();
                    boolean isIdentity = "YES".equalsIgnoreCase(rs.getString(6));
                    cols.put(colName, new ColumnMeta(type, maxLen, nullable, hasDefault, isIdentity));
                }
            }
            return cols;
        } catch (SQLException e) {
            System.err.println("[PaymentDAO] Identity metadata query failed for " + tableName + ": " + e.getMessage());
        }

        // Fallback tanpa lajur is_identity jika versi DB lebih lama
        String sqlFallback =
                "SELECT column_name, data_type, character_maximum_length, is_nullable, column_default " +
                "FROM information_schema.columns " +
                "WHERE table_schema = current_schema() AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sqlFallback)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String colName = rs.getString(1).toUpperCase(Locale.US);
                    String type = rs.getString(2);
                    int maxLenVal = rs.getInt(3);
                    Integer maxLen = rs.wasNull() ? null : Integer.valueOf(maxLenVal);
                    boolean nullable = "YES".equalsIgnoreCase(rs.getString(4));
                    boolean hasDefault = rs.getString(5) != null && !rs.getString(5).trim().isEmpty();
                    cols.put(colName, new ColumnMeta(type, maxLen, nullable, hasDefault, false));
                }
            }
        } catch (SQLException e) {
            System.err.println("[PaymentDAO] Unable to read columns for " + tableName + ": " + e.getMessage());
        }
        return cols;
    }

    private Set<String> getTableColumns(Connection conn, String tableName) {
        return getColumnMeta(conn, tableName).keySet();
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

    private long nextPaymentId(Connection conn) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT COALESCE(MAX(PAYMENT_ID), 0) + 1 FROM PAYMENT");
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) {
                return rs.getLong(1);
            }
        }
        return 1L;
    }

    private BigDecimal resolveAuthoritativeAmount(boolean hasPriceCol, double dbPrice, double submittedAmount) {
        if (hasPriceCol) {
            if (!Double.isFinite(dbPrice) || dbPrice <= 0.0) {
                return BigDecimal.ZERO;
            }
            return roundMoney(dbPrice);
        }
        if (Double.isFinite(submittedAmount) && submittedAmount > 0.0) {
            return roundMoney(submittedAmount);
        }
        return BigDecimal.ZERO;
    }

    private void insertOrUpdatePaymentRecord(Connection conn, Map<String, ColumnMeta> metaMap,
                                             int renewalId, int customerId, int vehicleId,
                                             BigDecimal amount, String paymentMethod,
                                             String paymentRef, String paymentStatus) throws SQLException {
        Set<String> cols = metaMap.keySet();

        boolean exists = false;
        Long latestPaymentId = null;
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
                            Object rawPid = rs.getObject("PAYMENT_ID");
                            if (rawPid instanceof Number) {
                                latestPaymentId = Long.valueOf(((Number) rawPid).longValue());
                            }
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

        boolean tryInsert = !exists || (latestPaymentId != null && isFailedOrVoidStatus(latestStatus));

        ColumnMeta idMeta = metaMap.get("PAYMENT_ID");
        boolean needsManualId = idMeta != null
                && !idMeta.nullable
                && !idMeta.hasDefault
                && !idMeta.isIdentity;

        ColumnMeta stMeta = metaMap.containsKey("STATUS") ? metaMap.get("STATUS") : metaMap.get("PAYMENT_STATUS");
        String[] statusCandidates = "Completed".equalsIgnoreCase(paymentStatus)
                ? new String[]{"Completed", "COMPLETED", "Paid", "PAID", "Success", "SUCCESS", "Approved", "APPROVED"}
                : new String[]{paymentStatus};

        SQLException lastCompatError = null;
        boolean manualId = needsManualId;

        for (String statusVal : statusCandidates) {
            if (stMeta != null && stMeta.maxLength != null && stMeta.maxLength > 0 && statusVal.length() > stMeta.maxLength) {
                continue;
            }
            boolean doUpdate = !tryInsert;
            boolean triedManualIdRetry = manualId;

            while (true) {
                Savepoint sp = conn.setSavepoint();
                try {
                    executePaymentWrite(conn, metaMap, doUpdate, latestPaymentId, manualId,
                            renewalId, customerId, vehicleId, amount, paymentMethod, paymentRef, statusVal);
                    conn.releaseSavepoint(sp);
                    return;
                } catch (SQLException ex) {
                    try { conn.rollback(sp); } catch (SQLException ignored) {}
                    String state = ex.getSQLState();
                    String msgLow = ex.getMessage() != null ? ex.getMessage().toLowerCase(Locale.US) : "";

                    // Jika PAYMENT_ID tiada SERIAL/DEFAULT, jana ID seterusnya secara automatik dan cuba semula sekali
                    if ("23502".equals(state) && !doUpdate && !triedManualIdRetry
                            && metaMap.containsKey("PAYMENT_ID") && msgLow.contains("payment_id")) {
                        manualId = true;
                        triedManualIdRetry = true;
                        continue;
                    }

                    // Jika jadual ada kekangan UNIQUE(RENEWAL_ID), tukar kepada UPDATE baris sedia ada
                    if ("23505".equals(state) && !doUpdate && exists) {
                        doUpdate = true;
                        continue;
                    }

                    if ("23514".equals(state) || "22001".equals(state)) {
                        lastCompatError = ex;
                        break;
                    }
                    throw ex;
                }
            }
        }

        if (lastCompatError != null) {
            throw lastCompatError;
        }
        throw new SQLException("No compatible PAYMENT.STATUS value fits column definition.");
    }

    private void addInsertCol(List<String> colNames, List<String> placeholders, List<Object> params,
                              Set<String> added, String colName, Object value) {
        colNames.add(colName);
        placeholders.add("?");
        params.add(value);
        added.add(colName.toUpperCase(Locale.US));
    }

    private void executePaymentWrite(Connection conn, Map<String, ColumnMeta> metaMap,
                                     boolean doUpdate, Long latestPaymentId, boolean includeManualPaymentId,
                                     int renewalId, int customerId, int vehicleId,
                                     BigDecimal amount, String paymentMethod, String paymentRef,
                                     String statusVal) throws SQLException {
        Set<String> cols = metaMap.keySet();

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

        String methodCol = cols.contains("PAYMENT_METHOD") ? "PAYMENT_METHOD"
                         : (cols.contains("METHOD") ? "METHOD" : null);
        String amountCol = cols.contains("AMOUNT") ? "AMOUNT"
                         : (cols.contains("TOTAL_AMOUNT") ? "TOTAL_AMOUNT" : null);
        String dateCol   = cols.contains("PAYMENT_DATE") ? "PAYMENT_DATE"
                         : (cols.contains("PAID_DATE") ? "PAID_DATE" : null);
        String refCol    = cols.contains("PAYMENT_REF") ? "PAYMENT_REF"
                         : (cols.contains("REFERENCE_NO") ? "REFERENCE_NO"
                         : (cols.contains("TRANSACTION_ID") ? "TRANSACTION_ID" : null));

        String safeMethod = (methodCol != null)
                ? formatMethodForColumn(paymentMethod, metaMap.get(methodCol))
                : paymentMethod;

        if (doUpdate && cols.contains("RENEWAL_ID")) {
            List<String> setClauses = new ArrayList<>();
            List<Object> params = new ArrayList<>();

            if (cols.contains("CUSTOMER_ID")) {
                ColumnMeta cMeta = metaMap.get("CUSTOMER_ID");
                setClauses.add("CUSTOMER_ID = ?");
                params.add(isTextType(cMeta) ? String.valueOf(customerId) : Integer.valueOf(customerId));
            }
            if (amountCol != null) {
                setClauses.add(amountCol + " = ?");
                params.add(amountValueForMeta(amount, metaMap.get(amountCol)));
            }
            if (methodCol != null) {
                setClauses.add(methodCol + " = ?");
                params.add(safeMethod);
            }
            if (dateCol != null) {
                setClauses.add(dateCol + " = ?");
                params.add(paymentDateValueForMeta(metaMap.get(dateCol)));
            }
            if (cols.contains("STATUS")) {
                setClauses.add("STATUS = ?");
                params.add(fitToColumn(statusVal, metaMap.get("STATUS"), "Paid"));
            }
            if (cols.contains("PAYMENT_STATUS")) {
                setClauses.add("PAYMENT_STATUS = ?");
                params.add(fitToColumn(statusVal, metaMap.get("PAYMENT_STATUS"), "Paid"));
            }
            if (refCol != null) {
                ColumnMeta rMeta = metaMap.get(refCol);
                if (rMeta == null || isTextType(rMeta)) {
                    setClauses.add(refCol + " = ?");
                    params.add(fitToColumn(paymentRef, rMeta, "DEMO"));
                }
            }

            if (!setClauses.isEmpty()) {
                boolean byPaymentId = (latestPaymentId != null && cols.contains("PAYMENT_ID"));
                String whereClause = byPaymentId ? " WHERE PAYMENT_ID = ?" : " WHERE RENEWAL_ID = ?";
                params.add(byPaymentId ? latestPaymentId : Integer.valueOf(renewalId));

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
        Set<String> added = new HashSet<>();

        if (includeManualPaymentId && cols.contains("PAYMENT_ID")) {
            ColumnMeta idMeta = metaMap.get("PAYMENT_ID");
            if (isTextType(idMeta)) {
                addInsertCol(colNames, placeholders, params, added, "PAYMENT_ID",
                        fitToColumn(paymentRef, idMeta, "PAY" + System.currentTimeMillis()));
            } else {
                addInsertCol(colNames, placeholders, params, added, "PAYMENT_ID",
                        Long.valueOf(nextPaymentId(conn)));
            }
        }
        if (cols.contains("RENEWAL_ID")) {
            addInsertCol(colNames, placeholders, params, added, "RENEWAL_ID", Integer.valueOf(renewalId));
        }
        if (cols.contains("CUSTOMER_ID")) {
            ColumnMeta cMeta = metaMap.get("CUSTOMER_ID");
            addInsertCol(colNames, placeholders, params, added, "CUSTOMER_ID",
                    isTextType(cMeta) ? String.valueOf(customerId) : Integer.valueOf(customerId));
        }
        if (amountCol != null) {
            addInsertCol(colNames, placeholders, params, added, amountCol,
                    amountValueForMeta(amount, metaMap.get(amountCol)));
        }
        if (methodCol != null) {
            addInsertCol(colNames, placeholders, params, added, methodCol, safeMethod);
        }
        if (dateCol != null) {
            addInsertCol(colNames, placeholders, params, added, dateCol,
                    paymentDateValueForMeta(metaMap.get(dateCol)));
        }
        if (cols.contains("STATUS")) {
            addInsertCol(colNames, placeholders, params, added, "STATUS",
                    fitToColumn(statusVal, metaMap.get("STATUS"), "Paid"));
        }
        if (cols.contains("PAYMENT_STATUS")) {
            addInsertCol(colNames, placeholders, params, added, "PAYMENT_STATUS",
                    fitToColumn(statusVal, metaMap.get("PAYMENT_STATUS"), "Paid"));
        }
        if (refCol != null) {
            ColumnMeta rMeta = metaMap.get(refCol);
            if (rMeta == null || isTextType(rMeta)) {
                addInsertCol(colNames, placeholders, params, added, refCol,
                        fitToColumn(paymentRef, rMeta, "DEMO"));
            }
        }

        // Lengkapkan lajur standard NOT NULL tanpa nilai lalai (jika ada)
        for (Map.Entry<String, ColumnMeta> entry : metaMap.entrySet()) {
            String colName = entry.getKey();
            ColumnMeta meta = entry.getValue();
            if (added.contains(colName) || meta.nullable || meta.hasDefault || meta.isIdentity) {
                continue;
            }
            if ("VEHICLE_ID".equals(colName) && vehicleId > 0) {
                addInsertCol(colNames, placeholders, params, added, colName, Integer.valueOf(vehicleId));
            } else if ("CURRENCY".equals(colName) && isTextType(meta)) {
                addInsertCol(colNames, placeholders, params, added, colName, fitToColumn("MYR", meta, "MYR"));
            } else if (colName.endsWith("_AT") || colName.endsWith("_DATE") || colName.endsWith("_TIME")) {
                addInsertCol(colNames, placeholders, params, added, colName, paymentDateValueForMeta(meta));
            }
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
            if (customerId > 0) {
                Map<String, ColumnMeta> cMeta = getColumnMeta(notifConn, "NOTIFICATION");
                Set<String> cols = cMeta.keySet();
                if (!cols.isEmpty() && cols.contains("CUSTOMER_ID")) {
                    String title = truncateText("Payment Received (" + formattedId + ")", 150);
                    String message = truncateText(
                            "Your payment of " + amountText + " via " + method +
                            " (Ref: " + paymentRef + ") for " + formattedId +
                            " has been received. Admin is now processing your renewal & documents.", 950);

                    List<String> colNames = new ArrayList<>();
                    List<String> placeholders = new ArrayList<>();
                    List<Object> params = new ArrayList<>();
                    Set<String> added = new HashSet<>();

                    addInsertCol(colNames, placeholders, params, added, "CUSTOMER_ID", Integer.valueOf(customerId));
                    if (cols.contains("RENEWAL_ID")) addInsertCol(colNames, placeholders, params, added, "RENEWAL_ID", Integer.valueOf(renewalId));
                    if (cols.contains("VEHICLE_ID") && vehicleId > 0) addInsertCol(colNames, placeholders, params, added, "VEHICLE_ID", Integer.valueOf(vehicleId));
                    if (cols.contains("TITLE")) addInsertCol(colNames, placeholders, params, added, "TITLE", title);
                    if (cols.contains("MESSAGE")) addInsertCol(colNames, placeholders, params, added, "MESSAGE", message);
                    if (cols.contains("NOTIF_TYPE")) addInsertCol(colNames, placeholders, params, added, "NOTIF_TYPE", "payment");
                    else if (cols.contains("NOTIFICATION_TYPE")) addInsertCol(colNames, placeholders, params, added, "NOTIFICATION_TYPE", "payment");
                    if (cols.contains("IS_READ")) {
                        boolean isBool = cMeta.get("IS_READ").dataType.contains("bool");
                        addInsertCol(colNames, placeholders, params, added, "IS_READ", isBool ? Boolean.FALSE : Integer.valueOf(0));
                    }
                    if (cols.contains("IS_REMINDER")) {
                        boolean isBool = cMeta.get("IS_REMINDER").dataType.contains("bool");
                        addInsertCol(colNames, placeholders, params, added, "IS_REMINDER", isBool ? Boolean.FALSE : Integer.valueOf(0));
                    }
                    if (cols.contains("STATUS")) addInsertCol(colNames, placeholders, params, added, "STATUS", "Unread");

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

            Map<String, ColumnMeta> aMeta = getColumnMeta(notifConn, "ADMIN_NOTIFICATION");
            Set<String> aCols = aMeta.keySet();
            if (!aCols.isEmpty()) {
                List<String> colNames = new ArrayList<>();
                List<String> placeholders = new ArrayList<>();
                List<Object> params = new ArrayList<>();
                Set<String> added = new HashSet<>();

                String aTitle = truncateText("Customer Completed Payment (" + formattedId + ")", 150);
                String aMsg = truncateText(
                        "Payment of " + amountText + " via " + method +
                        " (Ref: " + paymentRef + ") received. Ready to upload documents & mark as settled.", 950);

                if (aCols.contains("RENEWAL_ID")) addInsertCol(colNames, placeholders, params, added, "RENEWAL_ID", Integer.valueOf(renewalId));
                if (aCols.contains("TITLE")) addInsertCol(colNames, placeholders, params, added, "TITLE", aTitle);
                if (aCols.contains("MESSAGE")) addInsertCol(colNames, placeholders, params, added, "MESSAGE", aMsg);
                if (aCols.contains("NOTIF_TYPE")) addInsertCol(colNames, placeholders, params, added, "NOTIF_TYPE", "success");
                else if (aCols.contains("NOTIFICATION_TYPE")) addInsertCol(colNames, placeholders, params, added, "NOTIFICATION_TYPE", "success");
                if (aCols.contains("IS_READ")) {
                    boolean isBool = aMeta.get("IS_READ").dataType.contains("bool");
                    addInsertCol(colNames, placeholders, params, added, "IS_READ", isBool ? Boolean.FALSE : Integer.valueOf(0));
                }
                if (aCols.contains("STATUS")) addInsertCol(colNames, placeholders, params, added, "STATUS", "Unread");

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

    // 2. Dapatkan rekod bayaran sah terkini bagi satu permohonan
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

    // 3. Overload asal dikekalkan untuk keserasian
    public boolean processPayment(int renewalId, int customerId, double amount, String paymentMethod)
            throws SQLException {
        return processPayment(renewalId, customerId, amount, paymentMethod, null);
    }

    // 4. Rekod pembayaran dengan adaptasi skema, savepoint fallback & log diagnostik peringkat tepat
    public boolean processPayment(int renewalId, int customerId, double amount,
                                  String paymentMethod, String paymentRef) throws SQLException {
        if (renewalId <= 0 || customerId <= 0) {
            return false;
        }

        String updateRenewalSql =
                "UPDATE RENEWAL SET STATUS = ? " +
                "WHERE RENEWAL_ID = ? AND CUSTOMER_ID = ? " +
                "AND UPPER(TRIM(COALESCE(STATUS, ''))) IN ('PAYMENT REQUIRED', 'APPROVED')";

        String cleanMethod = sanitizeSingleLine(paymentMethod, 100, "Online Payment");
        String cleanRef = sanitizeSingleLine(paymentRef, 100, generateDemoPaymentRef(renewalId));

        int vehicleId = 0;
        BigDecimal authoritativeAmount = BigDecimal.ZERO;
        String stage = "CONNECT";
        Connection conn = null;

        try {
            conn = DBConnection.getConnection();
            ensurePaymentSchemaOnce(conn);

            // Baca metadata dalam mod autoCommit=true supaya ralat metadata tidak membatalkan transaksi
            stage = "READ_METADATA";
            Set<String> insCols = getTableColumns(conn, "INSURANCE");
            Map<String, ColumnMeta> paymentMeta = getColumnMeta(conn, "PAYMENT");
            Map<String, ColumnMeta> renewalMeta = getColumnMeta(conn, "RENEWAL");

            boolean hasPriceCol = insCols.contains("PRICE_PER_YEAR") || insCols.contains("PRICE");
            String priceExpr = insCols.contains("PRICE_PER_YEAR") ? "COALESCE(i.PRICE_PER_YEAR, 0)"
                             : (insCols.contains("PRICE") ? "COALESCE(i.PRICE, 0)" : "0");
            String checkSqlNoLock =
                    "SELECT r.VEHICLE_ID, " + priceExpr + " AS PAYABLE_AMOUNT " +
                    "FROM RENEWAL r " +
                    "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                    "WHERE r.RENEWAL_ID = ? AND r.CUSTOMER_ID = ? " +
                    "AND UPPER(TRIM(COALESCE(r.STATUS, ''))) IN ('PAYMENT REQUIRED', 'APPROVED')";
            String checkSql = checkSqlNoLock + " FOR UPDATE OF r";

            conn.setAutoCommit(false);

            stage = "CHECK_RENEWAL";
            boolean rowFound = false;
            Savepoint spLock = conn.setSavepoint();
            try {
                try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                    psCheck.setInt(1, renewalId);
                    psCheck.setInt(2, customerId);
                    try (ResultSet rs = psCheck.executeQuery()) {
                        if (rs.next()) {
                            rowFound = true;
                            int vId = rs.getInt("VEHICLE_ID");
                            vehicleId = (!rs.wasNull() && vId > 0) ? vId : 0;
                            double dbPrice = rs.getDouble("PAYABLE_AMOUNT");
                            authoritativeAmount = resolveAuthoritativeAmount(hasPriceCol, dbPrice, amount);
                        }
                    }
                }
                conn.releaseSavepoint(spLock);
            } catch (SQLException lockEx) {
                try { conn.rollback(spLock); } catch (SQLException ignored) {}
                String lockState = lockEx.getSQLState();
                String lockMsg = lockEx.getMessage() != null ? lockEx.getMessage().toLowerCase(Locale.US) : "";
                if ("0A000".equals(lockState) || "42601".equals(lockState) || "42501".equals(lockState)
                        || "55P03".equals(lockState) || lockMsg.contains("for update")) {
                    System.err.println("[PaymentDAO] FOR UPDATE fallback (sqlState=" + lockState + "): " + lockEx.getMessage());
                    try (PreparedStatement psFallback = conn.prepareStatement(checkSqlNoLock)) {
                        psFallback.setInt(1, renewalId);
                        psFallback.setInt(2, customerId);
                        try (ResultSet rs = psFallback.executeQuery()) {
                            if (rs.next()) {
                                rowFound = true;
                                int vId = rs.getInt("VEHICLE_ID");
                                vehicleId = (!rs.wasNull() && vId > 0) ? vId : 0;
                                double dbPrice = rs.getDouble("PAYABLE_AMOUNT");
                                authoritativeAmount = resolveAuthoritativeAmount(hasPriceCol, dbPrice, amount);
                            }
                        }
                    }
                } else {
                    throw lockEx;
                }
            }

            if (!rowFound || authoritativeAmount.compareTo(BigDecimal.ZERO) <= 0) {
                conn.rollback();
                return false;
            }

            stage = "WRITE_PAYMENT";
            insertOrUpdatePaymentRecord(conn, paymentMeta, renewalId, customerId, vehicleId,
                    authoritativeAmount, cleanMethod, cleanRef, "Completed");

            stage = "UPDATE_RENEWAL";
            String[] renStatusCandidates = {"Payment Completed", "Paid", "PAID", "Completed", "COMPLETED"};
            ColumnMeta renStatusMeta = renewalMeta.get("STATUS");
            int updatedRows = 0;
            SQLException lastRenErr = null;
            for (String renStatus : renStatusCandidates) {
                if (renStatusMeta != null && renStatusMeta.maxLength != null && renStatusMeta.maxLength > 0
                        && renStatus.length() > renStatusMeta.maxLength) {
                    continue;
                }
                Savepoint spRen = conn.setSavepoint();
                try (PreparedStatement psRen = conn.prepareStatement(updateRenewalSql)) {
                    psRen.setString(1, renStatus);
                    psRen.setInt(2, renewalId);
                    psRen.setInt(3, customerId);
                    updatedRows = psRen.executeUpdate();
                    conn.releaseSavepoint(spRen);
                    if (!"Payment Completed".equals(renStatus)) {
                        System.err.println("[PaymentDAO] Fallback RENEWAL.STATUS used for REN-"
                                + renewalId + ": " + renStatus);
                    }
                    lastRenErr = null;
                    break;
                } catch (SQLException renEx) {
                    try { conn.rollback(spRen); } catch (SQLException ignored) {}
                    if ("23514".equals(renEx.getSQLState()) || "22001".equals(renEx.getSQLState())) {
                        lastRenErr = renEx;
                        continue;
                    }
                    throw renEx;
                }
            }
            if (lastRenErr != null) {
                throw lastRenErr;
            }

            if (updatedRows == 0) {
                conn.rollback();
                return false;
            }

            stage = "COMMIT";
            conn.commit();

        } catch (SQLException ex) {
            if (conn != null) {
                try { conn.rollback(); } catch (SQLException ignored) {}
            }
            String errMsg = (ex.getMessage() != null) ? ex.getMessage() : "Unknown SQL error";
            System.err.println("[PaymentDAO] FAILED stage=" + stage
                    + " renewalId=" + renewalId
                    + " customerId=" + customerId
                    + " sqlState=" + ex.getSQLState()
                    + " errorCode=" + ex.getErrorCode()
                    + " message=" + errMsg);
            throw new SQLException("[stage=" + stage + "] " + errMsg, ex.getSQLState(), ex.getErrorCode(), ex);
        } finally {
            if (conn != null) {
                try { conn.setAutoCommit(true); } catch (SQLException ignored) {}
                try { conn.close(); } catch (SQLException ignored) {}
            }
        }

        notifyCustomerAndAdminPaymentSuccess(customerId, renewalId, vehicleId,
                authoritativeAmount, cleanMethod, cleanRef);
        return true;
    }
}