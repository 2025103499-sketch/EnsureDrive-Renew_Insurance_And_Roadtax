package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import com.ensuredrive.model.Customer;
import com.ensuredrive.util.DBConnection;

public class CustomerDAO {

    public boolean emailExists(String email) throws SQLException {
        if (email == null || email.trim().isEmpty()) {
            return false;
        }
        String sql = "SELECT 1 FROM CUSTOMER WHERE LOWER(EMAIL) = LOWER(?)";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, email.trim());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    public boolean icExists(String icNum) throws SQLException {
        if (icNum == null || icNum.trim().isEmpty()) {
            return false;
        }
        String sql = "SELECT 1 FROM CUSTOMER WHERE UPPER(TRIM(IDENTITY_CARD_NUM)) = UPPER(TRIM(?))";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, icNum.trim());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    public Customer findByEmail(String email) throws SQLException {
        if (email == null || email.trim().isEmpty()) {
            return null;
        }
        String sql = "SELECT CUSTOMER_ID, NAME, IDENTITY_CARD_NUM, AGE, EMAIL, PHONE_NUM, PASSWORD, ADDRESS " +
                     "FROM CUSTOMER WHERE LOWER(EMAIL) = LOWER(?)";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, email.trim());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapCustomer(rs);
                }
            }
        }
        return null;
    }

    public boolean registerCustomer(Customer customer) throws SQLException {
        String sql = "INSERT INTO CUSTOMER (NAME, IDENTITY_CARD_NUM, AGE, EMAIL, PHONE_NUM, PASSWORD, ADDRESS) " +
                     "VALUES (?, ?, ?, ?, ?, ?, ?)";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, customer.getName().trim());
            ps.setString(2, customer.getIdentityCardNum().trim());
            if (customer.getAge() != null) {
                ps.setInt(3, customer.getAge());
            } else {
                ps.setNull(3, Types.INTEGER);
            }
            ps.setString(4, customer.getEmail().trim());
            ps.setString(5, customer.getPhoneNum().trim());
            ps.setString(6, customer.getPassword());
            ps.setString(7, customer.getAddress().trim());

            return ps.executeUpdate() > 0;
        }
    }

    public boolean updatePassword(String email, String newPassword) throws SQLException {
        String sql = "UPDATE CUSTOMER SET PASSWORD = ? WHERE LOWER(EMAIL) = LOWER(?)";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, newPassword);
            ps.setString(2, email.trim());
            return ps.executeUpdate() > 0;
        }
    }

    public Customer authenticate(String email, String password) throws SQLException {
        if (email == null || password == null) {
            return null;
        }
        String sql = "SELECT CUSTOMER_ID, NAME, IDENTITY_CARD_NUM, AGE, EMAIL, PHONE_NUM, PASSWORD, ADDRESS " +
                     "FROM CUSTOMER WHERE LOWER(EMAIL) = LOWER(?) AND PASSWORD = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, email.trim());
            ps.setString(2, password);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapCustomer(rs);
                }
            }
        }
        return null;
    }

    public boolean emailExistsForOther(String email, int customerId) throws SQLException {
        try (Connection conn = DBConnection.getConnection()) {
            return emailExistsForOther(conn, email, customerId);
        }
    }

    public boolean emailExistsForOther(Connection conn, String email, int customerId) throws SQLException {
        String sql = "SELECT 1 FROM CUSTOMER WHERE LOWER(EMAIL) = LOWER(?) AND CUSTOMER_ID <> ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, email.trim());
            ps.setInt(2, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    public boolean icExistsForOther(String icNum, int customerId) throws SQLException {
        try (Connection conn = DBConnection.getConnection()) {
            return icExistsForOther(conn, icNum, customerId);
        }
    }

    public boolean icExistsForOther(Connection conn, String icNum, int customerId) throws SQLException {
        String sql = "SELECT 1 FROM CUSTOMER WHERE UPPER(TRIM(IDENTITY_CARD_NUM)) = UPPER(TRIM(?)) AND CUSTOMER_ID <> ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, icNum.trim());
            ps.setInt(2, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    public boolean updateCustomer(Customer customer) throws SQLException {
        try (Connection conn = DBConnection.getConnection()) {
            return updateCustomer(conn, customer);
        }
    }

    public boolean updateCustomer(Connection conn, Customer customer) throws SQLException {
        return updateCustomerWithProfileImage(conn, customer, false, null, null, false);
    }

    public boolean updateCustomerWithProfileImage(Connection conn, Customer customer,
                                                  boolean updateProfileImage, String profileImageName,
                                                  byte[] profileImageData, boolean hasDataColumn) throws SQLException {
        StringBuilder sql = new StringBuilder();
        sql.append("UPDATE CUSTOMER SET NAME = ?, IDENTITY_CARD_NUM = ?, AGE = ?, EMAIL = ?, PHONE_NUM = ?, ADDRESS = ?");
        if (updateProfileImage) {
            sql.append(", PROFILE_IMAGE = ?");
            if (hasDataColumn) {
                sql.append(", PROFILE_IMAGE_DATA = ?");
            }
        }
        sql.append(" WHERE CUSTOMER_ID = ?");

        try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            int idx = 1;
            ps.setString(idx++, customer.getName().trim());
            ps.setString(idx++, customer.getIdentityCardNum().trim());
            if (customer.getAge() != null) {
                ps.setInt(idx++, customer.getAge());
            } else {
                ps.setNull(idx++, Types.INTEGER);
            }
            ps.setString(idx++, customer.getEmail().trim());
            ps.setString(idx++, customer.getPhoneNum().trim());
            ps.setString(idx++, customer.getAddress().trim());

            if (updateProfileImage) {
                if (profileImageName == null || profileImageName.trim().isEmpty()) {
                    ps.setNull(idx++, Types.VARCHAR);
                } else {
                    ps.setString(idx++, profileImageName.trim());
                }
                if (hasDataColumn) {
                    if (profileImageData == null || profileImageData.length == 0) {
                        ps.setNull(idx++, Types.BINARY);
                    } else {
                        ps.setBytes(idx++, profileImageData);
                    }
                }
            }

            ps.setInt(idx, customer.getCustomerId());
            return ps.executeUpdate() > 0;
        }
    }

    public boolean deleteCustomer(int customerId) throws SQLException {
        String delPayments   = "DELETE FROM PAYMENT WHERE RENEWAL_ID IN (SELECT RENEWAL_ID FROM RENEWAL WHERE CUSTOMER_ID = ?)";
        String clearSelfRef  = "UPDATE RENEWAL SET PREVIOUS_RENEWAL_ID = NULL WHERE CUSTOMER_ID = ?";
        String delRenewals   = "DELETE FROM RENEWAL WHERE CUSTOMER_ID = ?";
        String delInsurances = "DELETE FROM INSURANCE WHERE VEHICLE_ID IN (SELECT VEHICLE_ID FROM VEHICLE WHERE CUSTOMER_ID = ?)";
        String delVehicles   = "DELETE FROM VEHICLE WHERE CUSTOMER_ID = ?";
        String delCustomer   = "DELETE FROM CUSTOMER WHERE CUSTOMER_ID = ?";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            try (PreparedStatement ps1 = conn.prepareStatement(delPayments);
                 PreparedStatement ps2 = conn.prepareStatement(clearSelfRef);
                 PreparedStatement ps3 = conn.prepareStatement(delRenewals);
                 PreparedStatement ps4 = conn.prepareStatement(delInsurances);
                 PreparedStatement ps5 = conn.prepareStatement(delVehicles);
                 PreparedStatement ps6 = conn.prepareStatement(delCustomer)) {

                ps1.setInt(1, customerId);
                ps1.executeUpdate();

                ps2.setInt(1, customerId);
                ps2.executeUpdate();

                ps3.setInt(1, customerId);
                ps3.executeUpdate();

                ps4.setInt(1, customerId);
                ps4.executeUpdate();

                ps5.setInt(1, customerId);
                ps5.executeUpdate();

                ps6.setInt(1, customerId);
                int rows = ps6.executeUpdate();

                conn.commit();
                return rows > 0;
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

    private Customer mapCustomer(ResultSet rs) throws SQLException {
        Customer c = new Customer();
        c.setCustomerId(rs.getInt("CUSTOMER_ID"));
        c.setName(rs.getString("NAME"));
        c.setIdentityCardNum(rs.getString("IDENTITY_CARD_NUM"));
        int age = rs.getInt("AGE");
        c.setAge(rs.wasNull() ? null : age);
        c.setEmail(rs.getString("EMAIL"));
        c.setPhoneNum(rs.getString("PHONE_NUM"));
        c.setPassword(rs.getString("PASSWORD"));
        c.setAddress(rs.getString("ADDRESS"));
        return c;
    }
}