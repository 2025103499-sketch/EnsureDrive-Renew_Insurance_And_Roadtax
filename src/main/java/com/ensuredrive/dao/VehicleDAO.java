package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import com.ensuredrive.model.Insurance;
import com.ensuredrive.model.Vehicle;
import com.ensuredrive.util.DBConnection;

public class VehicleDAO {

    // 1. Dapatkan semua kenderaan milik pelanggan
    public List<Vehicle> getVehiclesByCustomerId(int customerId) throws SQLException {
        List<Vehicle> list = new ArrayList<>();
        String sql = "SELECT VEHICLE_ID, CUSTOMER_ID, PLATE_NUMBER, VEHICLE_TYPE, MODEL, BRAND, VEHICLE_YEAR, ENGINE_CAPACITY " +
                     "FROM VEHICLE WHERE CUSTOMER_ID = ? ORDER BY VEHICLE_ID DESC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Vehicle v = new Vehicle();
                    v.setVehicleId(rs.getInt("VEHICLE_ID"));
                    v.setCustomerId(rs.getInt("CUSTOMER_ID"));
                    v.setPlateNumber(rs.getString("PLATE_NUMBER"));
                    v.setVehicleType(rs.getString("VEHICLE_TYPE"));
                    v.setModel(rs.getString("MODEL"));
                    v.setBrand(rs.getString("BRAND"));
                    v.setVehicleYear(rs.getInt("VEHICLE_YEAR"));
                    v.setEngineCapacity(rs.getString("ENGINE_CAPACITY"));
                    list.add(v);
                }
            }
        }
        return list;
    }

    // 2. Semak jika nombor plat sudah wujud dalam akaun pelanggan (semasa Add Vehicle)
    public boolean plateExistsForCustomer(String plateNumber, int customerId) throws SQLException {
        String sql = "SELECT 1 FROM VEHICLE WHERE UPPER(REPLACE(PLATE_NUMBER, ' ', '')) = UPPER(REPLACE(?, ' ', '')) " +
                     "AND CUSTOMER_ID = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, plateNumber.trim());
            ps.setInt(2, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // 3. Semak pertindihan nombor plat pada kenderaan lain (semasa Edit Vehicle)
    public boolean plateExistsForOther(String plateNumber, int vehicleId, int customerId) throws SQLException {
        String sql = "SELECT 1 FROM VEHICLE WHERE UPPER(REPLACE(PLATE_NUMBER, ' ', '')) = UPPER(REPLACE(?, ' ', '')) " +
                     "AND VEHICLE_ID <> ? AND CUSTOMER_ID = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, plateNumber.trim());
            ps.setInt(2, vehicleId);
            ps.setInt(3, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    // 4. Tambah kenderaan baharu & rekod insurans terdahulu secara transaksi
    public boolean addVehicleAndInsurance(Vehicle v, Insurance ins) throws SQLException {
        String insertVehicleSql = "INSERT INTO VEHICLE (CUSTOMER_ID, PLATE_NUMBER, VEHICLE_TYPE, MODEL, BRAND, VEHICLE_YEAR, ENGINE_CAPACITY) " +
                                  "VALUES (?, ?, ?, ?, ?, ?, ?)";

        String insertInsSql = "INSERT INTO INSURANCE (VEHICLE_ID, POLICY_NUM, START_DATE, EXPIRY_DATE, STATUS, INSURANCE_TYPE, POLICY_PERIOD, NCD, COVERAGE_TYPE, PRICE_PER_YEAR) " +
                              "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int generatedVehicleId = -1;

            // Langkah A: Masukkan rekod ke dalam jadual VEHICLE dan dapatkan vehicle_id yang dijana PostgreSQL
            try (PreparedStatement psVeh = conn.prepareStatement(insertVehicleSql, new String[]{"vehicle_id"})) {
                psVeh.setInt(1, v.getCustomerId());
                psVeh.setString(2, v.getPlateNumber().trim().toUpperCase());
                psVeh.setString(3, v.getVehicleType());
                psVeh.setString(4, v.getModel().trim());
                psVeh.setString(5, v.getBrand().trim());
                psVeh.setInt(6, v.getVehicleYear());
                psVeh.setString(7, v.getEngineCapacity().trim());

                int affected = psVeh.executeUpdate();
                if (affected == 0) {
                    conn.rollback();
                    return false;
                }

                try (ResultSet gk = psVeh.getGeneratedKeys()) {
                    if (gk.next()) {
                        generatedVehicleId = gk.getInt(1);
                    } else {
                        conn.rollback();
                        return false;
                    }
                }
            }

            // Langkah B: Masukkan rekod polisi insurans ke dalam jadual INSURANCE
            String policyStatus = "Active";
            if (ins.getExpiryDate() != null && ins.getExpiryDate().toLocalDate().isBefore(LocalDate.now())) {
                policyStatus = "Expired";
            }

            String cleanPlate = v.getPlateNumber().replaceAll("\\s+", "").toUpperCase();
            String generatedPolicy = "POL-" + cleanPlate + "-" + LocalDate.now().getYear();
            Date startDate = (ins.getExpiryDate() != null)
                    ? Date.valueOf(ins.getExpiryDate().toLocalDate().minusYears(1))
                    : Date.valueOf(LocalDate.now());

            try (PreparedStatement psIns = conn.prepareStatement(insertInsSql)) {
                psIns.setInt(1, generatedVehicleId);
                psIns.setString(2, generatedPolicy);
                psIns.setDate(3, startDate);
                psIns.setDate(4, ins.getExpiryDate());
                psIns.setString(5, policyStatus);
                psIns.setString(6, ins.getInsuranceType());
                psIns.setString(7, "1 Year");
                psIns.setDouble(8, ins.getNcd());
                psIns.setString(9, ins.getCoverageType());
                psIns.setDouble(10, 0.00);
                psIns.executeUpdate();
            }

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

    // 5. Kemas kini maklumat kenderaan & polisi insurans secara transaksi
    public boolean updateVehicleAndInsurance(Vehicle v, Insurance ins) throws SQLException {
        String updateVehicleSql = "UPDATE VEHICLE SET PLATE_NUMBER = ?, VEHICLE_TYPE = ?, BRAND = ?, " +
                                  "MODEL = ?, VEHICLE_YEAR = ?, ENGINE_CAPACITY = ? " +
                                  "WHERE VEHICLE_ID = ? AND CUSTOMER_ID = ?";

        String checkInsSql = "SELECT INSURANCE_ID FROM INSURANCE WHERE VEHICLE_ID = ? ORDER BY INSURANCE_ID DESC";

        String updateInsSql = "UPDATE INSURANCE SET INSURANCE_TYPE = ?, EXPIRY_DATE = ?, NCD = ?, COVERAGE_TYPE = ?, STATUS = ? " +
                              "WHERE INSURANCE_ID = ?";

        String insertInsSql = "INSERT INTO INSURANCE (VEHICLE_ID, POLICY_NUM, START_DATE, EXPIRY_DATE, STATUS, INSURANCE_TYPE, POLICY_PERIOD, NCD, COVERAGE_TYPE, PRICE_PER_YEAR) " +
                              "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            try (PreparedStatement psVeh = conn.prepareStatement(updateVehicleSql)) {
                psVeh.setString(1, v.getPlateNumber().trim().toUpperCase());
                psVeh.setString(2, v.getVehicleType());
                psVeh.setString(3, v.getBrand().trim());
                psVeh.setString(4, v.getModel().trim());
                psVeh.setInt(5, v.getVehicleYear());
                psVeh.setString(6, v.getEngineCapacity().trim());
                psVeh.setInt(7, v.getVehicleId());
                psVeh.setInt(8, v.getCustomerId());

                int updatedRows = psVeh.executeUpdate();
                if (updatedRows == 0) {
                    conn.rollback();
                    return false;
                }
            }

            Integer existingInsId = null;
            try (PreparedStatement psCheck = conn.prepareStatement(checkInsSql)) {
                psCheck.setInt(1, v.getVehicleId());
                try (ResultSet rs = psCheck.executeQuery()) {
                    if (rs.next()) {
                        existingInsId = rs.getInt("INSURANCE_ID");
                    }
                }
            }

            String policyStatus = "Active";
            if (ins.getExpiryDate() != null && ins.getExpiryDate().toLocalDate().isBefore(LocalDate.now())) {
                policyStatus = "Expired";
            }

            if (existingInsId != null) {
                try (PreparedStatement psUpdIns = conn.prepareStatement(updateInsSql)) {
                    psUpdIns.setString(1, ins.getInsuranceType());
                    psUpdIns.setDate(2, ins.getExpiryDate());
                    psUpdIns.setDouble(3, ins.getNcd());
                    psUpdIns.setString(4, ins.getCoverageType());
                    psUpdIns.setString(5, policyStatus);
                    psUpdIns.setInt(6, existingInsId);
                    psUpdIns.executeUpdate();
                }
            } else {
                try (PreparedStatement psIns = conn.prepareStatement(insertInsSql)) {
                    String cleanPlate = v.getPlateNumber().replaceAll("\\s+", "").toUpperCase();
                    String generatedPolicy = "POL-" + cleanPlate + "-" + LocalDate.now().getYear();
                    Date startDate = ins.getExpiryDate() != null
                            ? Date.valueOf(ins.getExpiryDate().toLocalDate().minusYears(1))
                            : Date.valueOf(LocalDate.now());

                    psIns.setInt(1, v.getVehicleId());
                    psIns.setString(2, generatedPolicy);
                    psIns.setDate(3, startDate);
                    psIns.setDate(4, ins.getExpiryDate());
                    psIns.setString(5, policyStatus);
                    psIns.setString(6, ins.getInsuranceType());
                    psIns.setString(7, "1 Year");
                    psIns.setDouble(8, ins.getNcd());
                    psIns.setString(9, ins.getCoverageType());
                    psIns.setDouble(10, 0.00);
                    psIns.executeUpdate();
                }
            }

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

    // 6. Padam kenderaan & rekod insurans/pembaharuan berkaitan secara transaksi
    public boolean deleteVehicle(int vehicleId, int customerId) throws SQLException {
        String delPayments  = "DELETE FROM PAYMENT WHERE RENEWAL_ID IN (SELECT RENEWAL_ID FROM RENEWAL WHERE VEHICLE_ID = ?)";
        String clearSelfRef = "UPDATE RENEWAL SET PREVIOUS_RENEWAL_ID = NULL WHERE VEHICLE_ID = ?";
        String delRenewals  = "DELETE FROM RENEWAL WHERE VEHICLE_ID = ?";
        String delInsurance = "DELETE FROM INSURANCE WHERE VEHICLE_ID = ?";
        String delVehicle   = "DELETE FROM VEHICLE WHERE VEHICLE_ID = ? AND CUSTOMER_ID = ?";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            try (PreparedStatement ps1 = conn.prepareStatement(delPayments);
                 PreparedStatement ps2 = conn.prepareStatement(clearSelfRef);
                 PreparedStatement ps3 = conn.prepareStatement(delRenewals);
                 PreparedStatement ps4 = conn.prepareStatement(delInsurance);
                 PreparedStatement ps5 = conn.prepareStatement(delVehicle)) {

                ps1.setInt(1, vehicleId);
                ps1.executeUpdate();

                ps2.setInt(1, vehicleId);
                ps2.executeUpdate();

                ps3.setInt(1, vehicleId);
                ps3.executeUpdate();

                ps4.setInt(1, vehicleId);
                ps4.executeUpdate();

                ps5.setInt(1, vehicleId);
                ps5.setInt(2, customerId);
                int deleted = ps5.executeUpdate();

                conn.commit();
                return deleted > 0;
            } catch (SQLException ex) {
                conn.rollback();
                throw ex;
            }
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }
}