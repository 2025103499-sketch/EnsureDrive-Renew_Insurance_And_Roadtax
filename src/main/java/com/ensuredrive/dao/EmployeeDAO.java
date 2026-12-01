package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import com.ensuredrive.model.Admin;
import com.ensuredrive.model.Employee;
import com.ensuredrive.model.Staff;
import com.ensuredrive.util.DBConnection;

public class EmployeeDAO {

    public Employee authenticate(String email, String password) throws SQLException {
        String sql = "SELECT EMPLOYEE_ID, EMPLOYEE_NAME, EMAIL, PASSWORD, ROLE, MANAGER_ID " +
                     "FROM EMPLOYEE WHERE LOWER(EMAIL) = LOWER(?) AND PASSWORD = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, email.trim());
            ps.setString(2, password);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    String role = rs.getString("ROLE");
                    Employee emp = "ADMIN".equalsIgnoreCase(role) ? new Admin() : new Staff();
                    emp.setEmployeeId(rs.getInt("EMPLOYEE_ID"));
                    emp.setEmployeeName(rs.getString("EMPLOYEE_NAME"));
                    emp.setEmail(rs.getString("EMAIL"));
                    emp.setPassword(rs.getString("PASSWORD"));
                    emp.setRole(role);
                    int mgrId = rs.getInt("MANAGER_ID");
                    emp.setManagerId(rs.wasNull() ? null : mgrId);
                    return emp;
                }
            }
        }
        return null;
    }
}