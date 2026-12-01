package com.ensuredrive.util;

import java.net.URI;
import java.sql.Connection;
import java.sql.DriverManager;

public class DBConnection {
    public static Connection getConnection() throws Exception {
        String dbUrlEnv = System.getenv("DATABASE_URL");

        if (dbUrlEnv != null && !dbUrlEnv.isEmpty()) {
            URI dbUri = new URI(dbUrlEnv);
            String username = dbUri.getUserInfo().split(":")[0];
            String password = dbUri.getUserInfo().split(":")[1];
            String dbUrl = "jdbc:postgresql://" + dbUri.getHost() + ':' + dbUri.getPort() + dbUri.getPath() + "?sslmode=require";

            Class.forName("org.postgresql.Driver");
            return DriverManager.getConnection(dbUrl, username, password);
        } else {
            // Fallback untuk PostgreSQL tempatan (localhost) di komputer anda
            Class.forName("org.postgresql.Driver");
            return DriverManager.getConnection("jdbc:postgresql://localhost:5432/ensuredrive", "postgres", "password_anda");
        }
    }
}