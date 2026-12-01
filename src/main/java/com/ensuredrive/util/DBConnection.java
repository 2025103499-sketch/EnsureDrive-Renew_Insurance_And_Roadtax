package com.ensuredrive.util;

import java.net.URI;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class DBConnection {

    public static Connection getConnection() throws SQLException {
        try {
            Class.forName("org.postgresql.Driver");
        } catch (ClassNotFoundException e) {
            throw new SQLException("PostgreSQL JDBC Driver tidak ditemui dalam pom.xml", e);
        }

        String dbUrlEnv = System.getenv("DATABASE_URL");

        if (dbUrlEnv != null && !dbUrlEnv.isEmpty()) {
            try {
                URI dbUri = new URI(dbUrlEnv);
                String[] userInfo = dbUri.getUserInfo().split(":");
                String username = userInfo[0];
                String password = userInfo[1];
                int port = (dbUri.getPort() != -1) ? dbUri.getPort() : 5432;
                String dbUrl = "jdbc:postgresql://" + dbUri.getHost() + ":" + port + dbUri.getPath() + "?sslmode=require";

                return DriverManager.getConnection(dbUrl, username, password);
            } catch (Exception e) {
                throw new SQLException("Gagal memproses DATABASE_URL Heroku: " + e.getMessage(), e);
            }
        } else {
            // Sambungan terus menggunakan Heroku Postgres Credential
            String host = "c5dcq5m80imki5.cluster-czrs8kj4isg7.us-east-1.rds.amazonaws.com";
            String port = "5432";
            String database = "dc5j0idbkq4s0g";
            String username = "u29ira7kgb494o";
            String password = "p263871fefdf24a120cf060a41c06c218d59886d8938e9f613336166431b9cb70";

            String dbUrl = "jdbc:postgresql://" + host + ":" + port + "/" + database + "?sslmode=require";
            return DriverManager.getConnection(dbUrl, username, password);
        }
    }
}