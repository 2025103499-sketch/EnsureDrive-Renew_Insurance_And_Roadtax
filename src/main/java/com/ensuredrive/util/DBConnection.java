package com.ensuredrive.util;

import java.net.URI;
import java.net.URISyntaxException;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {

    // Kelayakan Heroku Postgres (EnsureDrive) untuk sambungan tempatan (Tomcat)
    private static final String HOST = "c5dcq5m80imki5.cluster-czrs8kj4isg7.us-east-1.rds.amazonaws.com";
    private static final String PORT = "5432";
    private static final String DATABASE = "dc5j0idbkq4s0g";
    private static final String USER = "u29ira7kgb494o";
    private static final String PASSWORD = "p263871fefdf24a120cf060a41c06c218d59886d8938e9f613336166431b9cb70";

    public static Connection getConnection() throws SQLException {
        try {
            Class.forName("org.postgresql.Driver");

            // 1. Jika dijalankan di pelayan awan Heroku (menggunakan Environment Variable DATABASE_URL)
            String databaseUrl = System.getenv("DATABASE_URL");
            if (databaseUrl != null && !databaseUrl.trim().isEmpty()) {
                URI dbUri = new URI(databaseUrl);
                String username = dbUri.getUserInfo().split(":")[0];
                String password = dbUri.getUserInfo().split(":")[1];
                String jdbcUrl = "jdbc:postgresql://" + dbUri.getHost() + ':' + dbUri.getPort()
                        + dbUri.getPath() + "?sslmode=require";
                return DriverManager.getConnection(jdbcUrl, username, password);
            }

            // 2. Jika dijalankan secara tempatan melalui Eclipse / Apache Tomcat
            String localJdbcUrl = "jdbc:postgresql://" + HOST + ":" + PORT + "/" + DATABASE + "?sslmode=require";
            return DriverManager.getConnection(localJdbcUrl, USER, PASSWORD);

        } catch (ClassNotFoundException e) {
            throw new SQLException("PostgreSQL JDBC Driver tidak dijumpai: " + e.getMessage(), e);
        } catch (URISyntaxException e) {
            throw new SQLException("Gagal memproses DATABASE_URL Heroku: " + e.getMessage(), e);
        }
    }
}