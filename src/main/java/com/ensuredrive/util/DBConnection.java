package com.ensuredrive.util;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {
    private static final String URL = "jdbc:oracle:thin:@//localhost:1521/freepdb1"; // atau @localhost:1521/orclpdb
    private static final String USER = "ENSUREDRIVE"; // tukar kepada username Oracle anda
    private static final String PASS = "oracle";    // tukar kepada password Oracle anda

   
    
    public static Connection getConnection() throws SQLException {
        try {
            Class.forName("oracle.jdbc.driver.OracleDriver");
            return DriverManager.getConnection(URL, USER, PASS);
            
        } catch (ClassNotFoundException e) {
            throw new SQLException("Oracle JDBC Driver tidak ditemui. Pastikan ojdbc.jar ada dalam WEB-INF/lib.", e);
        }
    }
    
}

