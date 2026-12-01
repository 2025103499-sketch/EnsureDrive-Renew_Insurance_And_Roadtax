package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Types;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import com.ensuredrive.model.Renewal;
import com.ensuredrive.util.DBConnection;

public class RenewalDAO {

    private void ensureRenewalSchema(Connection conn) {
        String[] alterStatements = {
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS STATUS VARCHAR(50) DEFAULT 'Pending Review'",
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS PREVIOUS_RENEWAL_ID INTEGER",
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS RENEWAL_TYPE VARCHAR(50) DEFAULT 'INSURANCE'",
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS PICKUP_NOTES VARCHAR(500)"
        };
        for (String sql : alterStatements) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate(sql);
            } catch (SQLException ignored) {
                // Abaikan jika lajur sudah wujud
            }
        }
    }

    private void notifyAdminNewApplication(Connection conn, int customerId, int vehicleId, int renewalId) {
        String custName = "Customer";
        String plate = "Vehicle";
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT c.NAME, v.PLATE_NUMBER FROM CUSTOMER c, VEHICLE v WHERE c.CUSTOMER_ID = ? AND v.VEHICLE_ID = ?")) {
            ps.setInt(1, customerId);
            ps.setInt(2, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    if (rs.getString("NAME") != null) custName = rs.getString("NAME");
                    if (rs.getString("PLATE_NUMBER") != null) plate = rs.getString("PLATE_NUMBER");
                }
            }
        } catch (SQLException ignored) {}

        String formattedId = String.format("REN-%03d", renewalId);
        String sql = "INSERT INTO ADMIN_NOTIFICATION (TITLE, MESSAGE, NOTIF_TYPE, IS_READ) VALUES (?, ?, 'warning', 0)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, "New Renewal Application Submitted (" + formattedId + ")");
            ps.setString(2, custName + " submitted a renewal request for " + plate + ". Review details to issue quotation.");
            ps.executeUpdate();
        } catch (SQLException ignored) {}
    }

    // 1. Semak sama ada kenderaan sudah mempunyai permohonan aktif
    public boolean hasActiveApplication(int vehicleId) throws SQLException {
        String sql = "SELECT 1 FROM RENEWAL WHERE VEHICLE_ID = ? " +
                     "AND UPPER(COALESCE(STATUS, 'PENDING REVIEW')) IN (" +
                     "'PENDING REVIEW', 'PENDING', 'WAITING FOR ADMIN VERIFICATION', " +
                     "'WAITING FOR CUSTOMER CONFIRMATION', 'APPROVED', 'PAYMENT REQUIRED', 'PAYMENT COMPLETED')";
        try (Connection conn = DBConnection.getConnection()) {
            ensureRenewalSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, vehicleId);
                try (ResultSet rs = ps.executeQuery()) {
                    return rs.next();
                }
            }
        }
    }

    // 2. Dapatkan ID insurans terkini bagi kenderaan tersebut (jika ada)
    private Integer getLatestInsuranceId(Connection conn, int vehicleId) {
        String sqlIns = "SELECT INSURANCE_ID FROM INSURANCE WHERE VEHICLE_ID = ? ORDER BY INSURANCE_ID DESC";
        try (PreparedStatement ps = conn.prepareStatement(sqlIns)) {
            ps.setInt(1, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int id = rs.getInt("INSURANCE_ID");
                    return rs.wasNull() ? null : id;
                }
            }
        } catch (SQLException ignored) {
            String sqlVeh = "SELECT INSURANCE_ID FROM VEHICLE WHERE VEHICLE_ID = ?";
            try (PreparedStatement psVeh = conn.prepareStatement(sqlVeh)) {
                psVeh.setInt(1, vehicleId);
                try (ResultSet rsVeh = psVeh.executeQuery()) {
                    if (rsVeh.next()) {
                        int id = rsVeh.getInt("INSURANCE_ID");
                        return rsVeh.wasNull() ? null : id;
                    }
                }
            } catch (SQLException ignored2) {}
        }
        return null;
    }

    // 3. Dapatkan RENEWAL_ID terdahulu yang telah selesai bagi kenderaan tersebut
    private Integer getLastCompletedRenewalId(Connection conn, int vehicleId) {
        String sql = "SELECT RENEWAL_ID FROM RENEWAL WHERE VEHICLE_ID = ? " +
                     "AND UPPER(COALESCE(STATUS, '')) IN ('COMPLETED', 'RENEWAL COMPLETED') ORDER BY RENEWAL_ID DESC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt("RENEWAL_ID");
                }
            }
        } catch (SQLException ignored) {}
        return null;
    }

    // 4a. Overload 2 parameter untuk keserasian halaman sedia ada
    public boolean submitRenewalApplication(int customerId, int vehicleId) throws SQLException {
        return submitRenewalApplication(customerId, vehicleId, "INSURANCE");
    }

    // 4b. Hantar permohonan pembaharuan bersama nilai sah CK_RENEWAL_TYPE ('INSURANCE' atau 'ROAD TAX')
    public boolean submitRenewalApplication(int customerId, int vehicleId, String renewalType) throws SQLException {
        String safeType = "INSURANCE";
        if (renewalType != null && renewalType.trim().toUpperCase().contains("ROAD TAX")
                && !renewalType.trim().toUpperCase().contains("INSURANCE")) {
            safeType = "ROAD TAX";
        }

        String insertSql = "INSERT INTO RENEWAL (CUSTOMER_ID, VEHICLE_ID, INSURANCE_ID, PREVIOUS_RENEWAL_ID, RENEWAL_DATE, RENEWAL_TYPE, STATUS) " +
                           "VALUES (?, ?, ?, ?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection()) {
            ensureRenewalSchema(conn);

            Integer latestInsuranceId = getLatestInsuranceId(conn, vehicleId);
            Integer previousRenewalId = getLastCompletedRenewalId(conn, vehicleId);

            try (PreparedStatement ps = conn.prepareStatement(insertSql, new String[]{"renewal_id"})) {
                ps.setInt(1, customerId);
                ps.setInt(2, vehicleId);

                if (latestInsuranceId != null) {
                    ps.setInt(3, latestInsuranceId);
                } else {
                    ps.setNull(3, Types.INTEGER);
                }

                if (previousRenewalId != null) {
                    ps.setInt(4, previousRenewalId);
                } else {
                    ps.setNull(4, Types.INTEGER);
                }

                ps.setDate(5, Date.valueOf(LocalDate.now()));
                ps.setString(6, safeType);
                ps.setString(7, "Pending Review");

                int affected = ps.executeUpdate();
                if (affected > 0) {
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (keys.next()) {
                            notifyAdminNewApplication(conn, customerId, vehicleId, keys.getInt(1));
                        }
                    } catch (SQLException ignored) {}
                    return true;
                }
                return false;
            }
        }
    }

    // 5. Dapatkan senarai permohonan pembaharuan milik pelanggan
    public List<Renewal> getRenewalsByCustomerId(int customerId) throws SQLException {
        List<Renewal> list = new ArrayList<>();
        String sql = "SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, r.PREVIOUS_RENEWAL_ID, " +
                     "r.RENEWAL_DATE, r.STATUS, v.PLATE_NUMBER, v.BRAND, v.MODEL, " +
                     "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.PRICE_PER_YEAR " +
                     "FROM RENEWAL r " +
                     "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "WHERE r.CUSTOMER_ID = ? " +
                     "ORDER BY r.RENEWAL_ID DESC";

        try (Connection conn = DBConnection.getConnection()) {
            ensureRenewalSchema(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, customerId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        Renewal r = new Renewal();
                        r.setRenewalId(rs.getInt("RENEWAL_ID"));
                        r.setCustomerId(rs.getInt("CUSTOMER_ID"));
                        r.setVehicleId(rs.getInt("VEHICLE_ID"));

                        int insId = rs.getInt("INSURANCE_ID");
                        r.setInsuranceId(rs.wasNull() ? null : insId);

                        int prevId = rs.getInt("PREVIOUS_RENEWAL_ID");
                        r.setPreviousRenewalId(rs.wasNull() ? null : prevId);

                        r.setRenewalDate(rs.getDate("RENEWAL_DATE"));
                        r.setStatus(rs.getString("STATUS"));
                        r.setPlateNumber(rs.getString("PLATE_NUMBER"));
                        r.setBrand(rs.getString("BRAND"));
                        r.setModel(rs.getString("MODEL"));
                        r.setInsuranceType(rs.getString("INSURANCE_TYPE"));
                        r.setCoverageType(rs.getString("COVERAGE_TYPE"));
                        r.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));
                        list.add(r);
                    }
                }
            }
        }
        return list;
    }
}