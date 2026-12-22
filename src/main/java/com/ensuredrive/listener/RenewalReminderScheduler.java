package com.ensuredrive.listener;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

import jakarta.servlet.ServletContextEvent;
import jakarta.servlet.ServletContextListener;
import jakarta.servlet.annotation.WebListener;

import com.ensuredrive.util.DBConnection;
import com.ensuredrive.util.EmailService;

@WebListener
public class RenewalReminderScheduler implements ServletContextListener {

    private static final String TODAY_MYT_SQL = "(CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Kuala_Lumpur')::date";

    private ScheduledExecutorService scheduler;

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        scheduler = Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "ensuredrive-renewal-reminder");
            t.setDaemon(true);
            return t;
        });
        // First scan runs 1 minute after startup, then repeats every 12 hours
        scheduler.scheduleAtFixedRate(this::runReminderScanSafely, 1, 720, TimeUnit.MINUTES);
        System.out.println("[RenewalReminderScheduler] Scheduled expiry reminder service started.");
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        if (scheduler != null) {
            scheduler.shutdownNow();
            System.out.println("[RenewalReminderScheduler] Scheduled expiry reminder service stopped.");
        }
    }

    private void runReminderScanSafely() {
        try {
            if (!EmailService.isConfigured()) {
                System.out.println("[RenewalReminderScheduler] Skipped reminder scan: MAIL_USERNAME / MAIL_PASSWORD not configured.");
                return;
            }
            checkAndSendReminders();
        } catch (Exception e) {
            System.err.println("[RenewalReminderScheduler] Unexpected error during reminder scan: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private void checkAndSendReminders() throws SQLException {
        List<ReminderCandidate> candidates = new ArrayList<>();
        String baseUrl = EmailService.getConfiguredBaseUrl();

        // 1. Read candidates and close DB connection before making SMTP network calls
        try (Connection conn = DBConnection.getConnection()) {
            ensureLogTableExists(conn);

            Set<String> custCols = new HashSet<>();
            try (PreparedStatement psMeta = conn.prepareStatement(
                    "SELECT UPPER(column_name) FROM information_schema.columns " +
                    "WHERE table_schema = 'public' AND LOWER(table_name) = 'customer'");
                 ResultSet rsMeta = psMeta.executeQuery()) {
                while (rsMeta.next()) {
                    custCols.add(rsMeta.getString(1));
                }
            }

            String nameExpr = custCols.contains("NAME") ? "c.NAME" :
                              (custCols.contains("FULL_NAME") ? "c.FULL_NAME" : "'Customer'");

            String sql =
                    "SELECT i.INSURANCE_ID, i.EXPIRY_DATE, (i.EXPIRY_DATE - " + TODAY_MYT_SQL + ") AS DAYS_LEFT, " +
                    "       v.PLATE_NUMBER, v.BRAND, v.MODEL, " + nameExpr + " AS CUST_NAME, c.EMAIL " +
                    "FROM ( " +
                    "    SELECT DISTINCT ON (VEHICLE_ID) INSURANCE_ID, VEHICLE_ID, EXPIRY_DATE " +
                    "    FROM INSURANCE " +
                    "    WHERE EXPIRY_DATE IS NOT NULL " +
                    "    ORDER BY VEHICLE_ID, INSURANCE_ID DESC " +
                    ") i " +
                    "JOIN VEHICLE v ON i.VEHICLE_ID = v.VEHICLE_ID " +
                    "JOIN CUSTOMER c ON v.CUSTOMER_ID = c.CUSTOMER_ID " +
                    "WHERE i.EXPIRY_DATE >= " + TODAY_MYT_SQL + " " +
                    "  AND (i.EXPIRY_DATE - " + TODAY_MYT_SQL + ") <= 30 " +
                    "  AND c.EMAIL IS NOT NULL AND TRIM(c.EMAIL) <> '' " +
                    "  AND NOT EXISTS ( " +
                    "      SELECT 1 FROM RENEWAL r " +
                    "      WHERE r.VEHICLE_ID = v.VEHICLE_ID " +
                    "        AND UPPER(COALESCE(r.STATUS, 'PENDING')) NOT IN ('REJECTED', 'COMPLETED', 'RENEWAL COMPLETED') " +
                    "  )";

            try (PreparedStatement ps = conn.prepareStatement(sql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int daysLeft = rs.getInt("DAYS_LEFT");
                    int milestone = resolveMilestone(daysLeft);
                    if (milestone < 0) {
                        continue;
                    }
                    int insuranceId = rs.getInt("INSURANCE_ID");
                    Date expiryDate = rs.getDate("EXPIRY_DATE");

                    if (alreadySent(conn, insuranceId, expiryDate, milestone)) {
                        continue;
                    }

                    ReminderCandidate rc = new ReminderCandidate();
                    rc.insuranceId = insuranceId;
                    rc.expiryDate = expiryDate;
                    rc.daysLeft = daysLeft;
                    rc.milestone = milestone;
                    rc.plateNumber = rs.getString("PLATE_NUMBER");
                    String brand = rs.getString("BRAND") != null ? rs.getString("BRAND").trim() : "";
                    String model = rs.getString("MODEL") != null ? rs.getString("MODEL").trim() : "";
                    rc.brandModel = (brand + " " + model).trim();
                    rc.customerName = rs.getString("CUST_NAME");
                    rc.customerEmail = rs.getString("EMAIL");
                    candidates.add(rc);
                }
            }
        }

        // 2. Send emails outside DB connection scope, then record log per sent email
        for (ReminderCandidate rc : candidates) {
            boolean sent = EmailService.sendRenewalReminderSync(
                    rc.customerEmail,
                    rc.customerName,
                    rc.plateNumber,
                    rc.brandModel,
                    rc.expiryDate.toString(),
                    rc.daysLeft,
                    baseUrl
            );
            if (sent) {
                try (Connection logConn = DBConnection.getConnection()) {
                    recordSentLog(logConn, rc.insuranceId, rc.expiryDate, rc.milestone);
                } catch (SQLException e) {
                    System.err.println("[RenewalReminderScheduler] Failed to record sent log for INSURANCE_ID="
                            + rc.insuranceId + ": " + e.getMessage());
                }
            }
        }
    }

    private int resolveMilestone(int daysLeft) {
        if (daysLeft <= 0)  return 0;
        if (daysLeft <= 1)  return 1;
        if (daysLeft <= 3)  return 3;
        if (daysLeft <= 7)  return 7;
        if (daysLeft <= 14) return 14;
        if (daysLeft <= 30) return 30;
        return -1;
    }

    private void ensureLogTableExists(Connection conn) throws SQLException {
        String ddl =
                "CREATE TABLE IF NOT EXISTS EMAIL_REMINDER_LOG (" +
                "  LOG_ID SERIAL PRIMARY KEY, " +
                "  INSURANCE_ID INT NOT NULL, " +
                "  EXPIRY_DATE DATE NOT NULL, " +
                "  DAYS_BEFORE INT NOT NULL, " +
                "  SENT_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP, " +
                "  UNIQUE (INSURANCE_ID, EXPIRY_DATE, DAYS_BEFORE)" +
                ")";
        try (Statement stmt = conn.createStatement()) {
            stmt.execute(ddl);
        }
    }

    private boolean alreadySent(Connection conn, int insuranceId, Date expiryDate, int milestone) throws SQLException {
        String sql = "SELECT 1 FROM EMAIL_REMINDER_LOG WHERE INSURANCE_ID = ? AND EXPIRY_DATE = ? AND DAYS_BEFORE = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, insuranceId);
            ps.setDate(2, expiryDate);
            ps.setInt(3, milestone);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        }
    }

    private void recordSentLog(Connection conn, int insuranceId, Date expiryDate, int milestone) throws SQLException {
        String sql = "INSERT INTO EMAIL_REMINDER_LOG (INSURANCE_ID, EXPIRY_DATE, DAYS_BEFORE) " +
                     "VALUES (?, ?, ?) ON CONFLICT (INSURANCE_ID, EXPIRY_DATE, DAYS_BEFORE) DO NOTHING";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, insuranceId);
            ps.setDate(2, expiryDate);
            ps.setInt(3, milestone);
            ps.executeUpdate();
        }
    }

    private static class ReminderCandidate {
        int insuranceId;
        Date expiryDate;
        int daysLeft;
        int milestone;
        String plateNumber;
        String brandModel;
        String customerName;
        String customerEmail;
    }
}