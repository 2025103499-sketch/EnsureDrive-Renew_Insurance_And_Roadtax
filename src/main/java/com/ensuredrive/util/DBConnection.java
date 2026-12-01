package com.ensuredrive.util;

import java.net.URI;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {

    public static Connection getConnection() throws SQLException {
        try {
            Class.forName("org.postgresql.Driver");
            String dbUrlEnv = System.getenv("DATABASE_URL");

            if (dbUrlEnv != null && !dbUrlEnv.trim().isEmpty()) {
                URI dbUri = new URI(dbUrlEnv.trim());
                String[] userInfo = dbUri.getUserInfo().split(":", 2);
                String username = userInfo[0];
                String password = userInfo.length > 1 ? userInfo[1] : "";

                int port = dbUri.getPort() > 0 ? dbUri.getPort() : 5432;
                String jdbcUrl = "jdbc:postgresql://" + dbUri.getHost() + ":" + port + dbUri.getPath() + "?sslmode=require";

                return DriverManager.getConnection(jdbcUrl, username, password);
            }

            // Tetapan sandaran (fallback) jika dijalankan di localhost
            return DriverManager.getConnection(
                "jdbc:postgresql://localhost:5432/ensuredrive",
                "postgres",
                "postgres"
            );
        } catch (Exception e) {
            throw new SQLException("Gagal memproses DATABASE_URL Heroku: " + e.getMessage(), e);
        }
    }
}