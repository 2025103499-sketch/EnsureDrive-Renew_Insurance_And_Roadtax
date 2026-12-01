package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import com.ensuredrive.model.Renewal;
import com.ensuredrive.util.DBConnection;

public class PaymentDAO {

    private Set<String> getTableColumns(Connection conn, String tableName) {
        Set<String> cols = new HashSet<>();
        String sql = "SELECT column_name FROM information_schema.columns WHERE table_schema = 'public' AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    cols.add(rs.getString(1).toUpperCase());
                }
            }
        } catch (SQLException ignored) {}
        return cols;
    }

    private void ensurePaymentSchema(Connection conn) {
        Set<String> cols = getTableColumns(conn, "PAYMENT");
        if (!cols.isEmpty() && !cols.contains("STATUS")) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate("ALTER TABLE PAYMENT ADD COLUMN IF NOT EXISTS STATUS VARCHAR(50) DEFAULT 'Completed'");
            } catch (SQLException ignored) {}
        }
    }

    private void insertPaymentRecord(Connection conn, int renewalId, int customerId,
                                     double amount, String paymentMethod) throws SQLException {
        ensurePaymentSchema(conn);
        Set<String> cols = getTableColumns(conn, "PAYMENT");

        boolean exists = false;
        if (cols.isEmpty() || cols.contains("RENEWAL_ID")) {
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

        if (cols.isEmpty()) {
            if (exists) {
                String updFallback = "UPDATE PAYMENT SET AMOUNT = ?, PAYMENT_METHOD = ?, PAYMENT_DATE = ?, STATUS = ? WHERE RENEWAL_ID = ?";
                try (PreparedStatement ps = conn.prepareStatement(updFallback)) {
                    ps.setDouble(1, amount);
                    ps.setString(2, paymentMethod);
                    ps.setDate(3, Date.valueOf(LocalDate.now()));
                    ps.setString(4, "Completed");
                    ps.setInt(5, renewalId);
                    ps.executeUpdate();
                }
            } else {
                String insFallback = "INSERT INTO PAYMENT (RENEWAL_ID, AMOUNT, PAYMENT_METHOD, PAYMENT_DATE, STATUS) VALUES (?, ?, ?, ?, ?)";
                try (PreparedStatement ps = conn.prepareStatement(insFallback)) {
                    ps.setInt(1, renewalId);
                    ps.setDouble(2, amount);
                    ps.setString(3, paymentMethod);
                    ps.setDate(4, Date.valueOf(LocalDate.now()));
                    ps.setString(5, "Completed");
                    ps.executeUpdate();
                }
            }
            return;
        }

        if (exists) {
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
                params.add(Date.valueOf(LocalDate.now()));
            } else if (cols.contains("PAID_DATE")) {
                setClauses.add("PAID_DATE = ?");
                params.add(Date.valueOf(LocalDate.now()));
            }
            if (cols.contains("STATUS")) {
                setClauses.add("STATUS = ?");
                params.add("Completed");
            } else if (cols.contains("PAYMENT_STATUS")) {
                setClauses.add("PAYMENT_STATUS = ?");
                params.add("Completed");
            }

            if (!setClauses.isEmpty() && cols.contains("RENEWAL_ID")) {
                String updSql = "UPDATE PAYMENT SET " + String.join(", ", setClauses) + " WHERE RENEWAL_ID = ?";
                params.add(renewalId);
                try (PreparedStatement ps = conn.prepareStatement(updSql)) {
                    for (int i = 0; i < params.size(); i++) {
                        Object p = params.get(i);
                        if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                        else if (p instanceof Double) ps.setDouble(i + 1, (Double) p);
                        else if (p instanceof Date) ps.setDate(i + 1, (Date) p);
                        else ps.setString(i + 1, p.toString());
                    }
                    ps.executeUpdate();
                }
            }
            return;
        }

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        if (cols.contains("RENEWAL_ID")) {
            colNames.add("RENEWAL_ID");
            placeholders.add("?");
            params.add(renewalId);
        }
        if (cols.contains("CUSTOMER_ID")) {
            colNames.add("CUSTOMER_ID");
            placeholders.add("?");
            params.add(customerId);
        }
        if (cols.contains("AMOUNT")) {
            colNames.add("AMOUNT");
            placeholders.add("?");
            params.add(amount);
        } else if (cols.contains("TOTAL_AMOUNT")) {
            colNames.add("TOTAL_AMOUNT");
            placeholders.add("?");
            params.add(amount);
        }
        if (cols.contains("PAYMENT_METHOD")) {
            colNames.add("PAYMENT_METHOD");
            placeholders.add("?");
            params.add(paymentMethod);
        } else if (cols.contains("METHOD")) {
            colNames.add("METHOD");
            placeholders.add("?");
            params.add(paymentMethod);
        }
        if (cols.contains("PAYMENT_DATE")) {
            colNames.add("PAYMENT_DATE");
            placeholders.add("?");
            params.add(Date.valueOf(LocalDate.now()));
        } else if (cols.contains("PAID_DATE")) {
            colNames.add("PAID_DATE");
            placeholders.add("?");
            params.add(Date.valueOf(LocalDate.now()));
        }
        if (cols.contains("STATUS")) {
            colNames.add("STATUS");
            placeholders.add("?");
            params.add("Completed");
        } else if (cols.contains("PAYMENT_STATUS")) {
            colNames.add("PAYMENT_STATUS");
            placeholders.add("?");
            params.add("Completed");
        }

        String sql = "INSERT INTO PAYMENT (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            for (int i = 0; i < params.size(); i++) {
                Object p = params.get(i);
                if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                else if (p instanceof Double) ps.setDouble(i + 1, (Double) p);
                else if (p instanceof Date) ps.setDate(i + 1, (Date) p);
                else ps.setString(i + 1, p.toString());
            }
            ps.executeUpdate();
        }
    }

    private void notifyCustomerAndAdminPaymentSuccess(Connection conn, int customerId, int renewalId,
                                                      int vehicleId, double amount, String method) {
        String formattedId = String.format("REN-%03d", renewalId);

        // 1. Notifikasi kepada Customer
        Set<String> cols = getTableColumns(conn, "NOTIFICATION");
        if (!cols.isEmpty() && cols.contains("CUSTOMER_ID")) {
            String title = "Payment Received (" + formattedId + ")";
            String message = "Your payment of RM " + String.format("%.2f", amount) +
                             " via " + method + " for " + formattedId +
                             " has been received. Admin is now processing your renewal & documents.";

            List<String> colNames = new ArrayList<>();
            List<String> placeholders = new ArrayList<>();
            List<Object> params = new ArrayList<>();

            colNames.add("CUSTOMER_ID");
            placeholders.add("?");
            params.add(customerId);

            if (cols.contains("RENEWAL_ID")) { colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId); }
            if (cols.contains("VEHICLE_ID") && vehicleId > 0) { colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId); }
            if (cols.contains("TITLE")) { colNames.add("TITLE"); placeholders.add("?"); params.add(title); }
            if (cols.contains("MESSAGE")) { colNames.add("MESSAGE"); placeholders.add("?"); params.add(message); }
            if (cols.contains("NOTIF_TYPE")) { colNames.add("NOTIF_TYPE"); placeholders.add("?"); params.add("payment"); }
            else if (cols.contains("NOTIFICATION_TYPE")) { colNames.add("NOTIFICATION_TYPE"); placeholders.add("?"); params.add("payment"); }
            if (cols.contains("IS_READ")) { colNames.add("IS_READ"); placeholders.add("?"); params.add(0); }
            if (cols.contains("IS_REMINDER")) { colNames.add("IS_REMINDER"); placeholders.add("?"); params.add(0); }
            if (cols.contains("STATUS")) { colNames.add("STATUS"); placeholders.add("?"); params.add("Unread"); }

            String sql = "INSERT INTO NOTIFICATION (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else ps.setString(i + 1, p.toString());
                }
                ps.executeUpdate();
            } catch (SQLException ignored) {}
        }

        // 2. Notifikasi kepada Admin supaya terus sahkan bayaran & muat naik dokumen
        try (PreparedStatement psAdmin = conn.prepareStatement(
                "INSERT INTO ADMIN_NOTIFICATION (TITLE, MESSAGE, NOTIF_TYPE, IS_READ) VALUES (?, ?, 'success', 0)")) {
            psAdmin.setString(1, "Customer Completed Payment (" + formattedId + ")");
            psAdmin.setString(2, "Payment of RM " + String.format("%.2f", amount) + " via " + method +
                               " received. Ready to upload documents & mark as settled.");
            psAdmin.executeUpdate();
        } catch (SQLException ignored) {}
    }

    // 1. Dapatkan permohonan pembaharuan milik pelanggan yang sedia untuk dibayar ('Payment Required' atau 'Approved')
    public Renewal getPayableRenewal(int customerId, Integer requestedRenewalId) throws SQLException {
        StringBuilder sql = new StringBuilder(
                "SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, r.RENEWAL_DATE, r.STATUS, " +
                "v.PLATE_NUMBER, v.BRAND, v.MODEL, " +
                "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.POLICY_PERIOD, i.PRICE_PER_YEAR " +
                "FROM RENEWAL r " +
                "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                "WHERE r.CUSTOMER_ID = ? " +
                "AND UPPER(r.STATUS) IN ('PAYMENT REQUIRED', 'APPROVED') ");

        if (requestedRenewalId != null) {
            sql.append("AND r.RENEWAL_ID = ? ");
        }
        sql.append("ORDER BY r.RENEWAL_ID DESC");

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            ps.setInt(1, customerId);
            if (requestedRenewalId != null) {
                ps.setInt(2, requestedRenewalId);
            }

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    Renewal r = new Renewal();
                    r.setRenewalId(rs.getInt("RENEWAL_ID"));
                    r.setCustomerId(rs.getInt("CUSTOMER_ID"));
                    r.setVehicleId(rs.getInt("VEHICLE_ID"));

                    int insId = rs.getInt("INSURANCE_ID");
                    r.setInsuranceId(rs.wasNull() ? null : insId);

                    r.setRenewalDate(rs.getDate("RENEWAL_DATE"));
                    r.setStatus(rs.getString("STATUS"));
                    r.setPlateNumber(rs.getString("PLATE_NUMBER"));
                    r.setBrand(rs.getString("BRAND"));
                    r.setModel(rs.getString("MODEL"));

                    String insType = rs.getString("INSURANCE_TYPE");
                    String covType = rs.getString("COVERAGE_TYPE");
                    String period = rs.getString("POLICY_PERIOD");

                    r.setInsuranceType(insType != null && !insType.isEmpty() ? insType : "Allianz");
                    String planDisplay = (covType != null && !covType.isEmpty() ? covType : "First Party")
                            + (period != null && !period.isEmpty() ? " (" + period + ")" : "");
                    r.setCoverageType(planDisplay);
                    r.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));
                    return r;
                }
            }
        }
        return null;
    }

    // 2. Rekod pembayaran ke dalam jadual PAYMENT dan kemas kini status RENEWAL kepada 'Payment Completed'
    public boolean processPayment(int renewalId, int customerId, double amount, String paymentMethod)
            throws SQLException {
        String checkSql = "SELECT VEHICLE_ID FROM RENEWAL WHERE RENEWAL_ID = ? AND CUSTOMER_ID = ? " +
                          "AND UPPER(STATUS) IN ('PAYMENT REQUIRED', 'APPROVED')";

        String updateRenewalSql = "UPDATE RENEWAL SET STATUS = 'Payment Completed' " +
                                  "WHERE RENEWAL_ID = ? AND CUSTOMER_ID = ?";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int vehicleId = 0;
            try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                psCheck.setInt(1, renewalId);
                psCheck.setInt(2, customerId);
                try (ResultSet rs = psCheck.executeQuery()) {
                    if (!rs.next()) {
                        conn.rollback();
                        return false;
                    }
                    vehicleId = rs.getInt("VEHICLE_ID");
                }
            }

            insertPaymentRecord(conn, renewalId, customerId, amount, paymentMethod);

            try (PreparedStatement psRen = conn.prepareStatement(updateRenewalSql)) {
                psRen.setInt(1, renewalId);
                psRen.setInt(2, customerId);
                psRen.executeUpdate();
            }

            notifyCustomerAndAdminPaymentSuccess(conn, customerId, renewalId, vehicleId, amount, paymentMethod);

            conn.commit();
            return true;

        } catch (SQLException ex) {
            if (conn != null) conn.rollback();
            throw ex;
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }
}