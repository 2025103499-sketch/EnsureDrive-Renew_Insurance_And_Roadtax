package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import com.ensuredrive.model.Insurance;
import com.ensuredrive.util.DBConnection;

public class InsuranceDAO {

    public List<Insurance> getInsurancesByCustomerId(int customerId) throws SQLException {
        List<Insurance> list = new ArrayList<>();
        String sql = "SELECT i.INSURANCE_ID, i.VEHICLE_ID, i.POLICY_NUM, i.START_DATE, i.EXPIRY_DATE, " +
                     "i.STATUS, i.INSURANCE_TYPE, i.POLICY_PERIOD, i.NCD, i.COVERAGE_TYPE, i.PRICE_PER_YEAR " +
                     "FROM INSURANCE i " +
                     "JOIN VEHICLE v ON i.VEHICLE_ID = v.VEHICLE_ID " +
                     "WHERE v.CUSTOMER_ID = ? " +
                     "ORDER BY i.EXPIRY_DATE ASC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Insurance ins = new Insurance();
                    ins.setInsuranceId(rs.getInt("INSURANCE_ID"));
                    ins.setVehicleId(rs.getInt("VEHICLE_ID"));
                    ins.setPolicyNum(rs.getString("POLICY_NUM"));
                    ins.setStartDate(rs.getDate("START_DATE"));
                    ins.setExpiryDate(rs.getDate("EXPIRY_DATE"));
                    ins.setStatus(rs.getString("STATUS"));
                    ins.setInsuranceType(rs.getString("INSURANCE_TYPE"));
                    ins.setPolicyPeriod(rs.getString("POLICY_PERIOD"));
                    ins.setNcd(rs.getDouble("NCD"));
                    ins.setCoverageType(rs.getString("COVERAGE_TYPE"));
                    ins.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));
                    list.add(ins);
                }
            }
        }
        return list;
    }

    public Map<Integer, Insurance> getLatestInsuranceMapByCustomer(int customerId) throws SQLException {
        Map<Integer, Insurance> map = new HashMap<>();
        for (Insurance ins : getInsurancesByCustomerId(customerId)) {
            map.put(ins.getVehicleId(), ins);
        }
        return map;
    }
}