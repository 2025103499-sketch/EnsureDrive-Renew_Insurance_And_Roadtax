package com.ensuredrive.util;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

import jakarta.servlet.ServletContextEvent;
import jakarta.servlet.ServletContextListener;
import jakarta.servlet.annotation.WebListener;

@WebListener
public class RenewalReminderScheduler implements ServletContextListener {

    private static final ZoneId MYT_ZONE = ZoneId.of("Asia/Kuala_Lumpur");
    private static final int[] REMINDER_DAYS = {60, 30, 14, 7, 3, 1, 0};
    private ScheduledExecutorService scheduler;

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        scheduler = Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "ensuredrive-renewal-reminder");
            t.setDaemon(true);
            return t;
        });

        // Jalan 1 minit selepas server start, kemudian ulang setiap 24 jam
        scheduler.scheduleAtFixedRate(this::checkAndSendReminders, 1, 24 * 60, TimeUnit.MINUTES);
        System.out.println("[RenewalReminderScheduler] Scheduler started.");
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        if (scheduler != null) {
            scheduler.shutdownNow();
        }
    }

    public void checkAndSendReminders() {
        if (!EmailService.isConfigured()) {
            System.err.println("[RenewalReminderScheduler] Skipped: SMTP not configured.");
            return;
        }

        LocalDate today = LocalDate.now(MYT_ZONE);
        String baseUrl = EmailService.getConfiguredBaseUrl();

        String sql = "SELECT i.INSURANCE_ID, i.EXPIRY_DATE, " +
                     "v.VEHICLE_ID, v.PLATE_NUMBER, v.BRAND, v.MODEL, " +
                     "c.CUSTOMER_ID, c.NAME AS CUSTOMER_NAME, c.EMAIL AS CUSTOMER_EMAIL " +
                     "FROM INSURANCE i " +
                     "JOIN VEHICLE v ON i.VEHICLE_ID = v.VEHICLE_ID " +
                     "JOIN CUSTOMER c ON v.CUSTOMER_ID = c.CUSTOMER_ID " +
                     "WHERE i.EXPIRY_DATE IS NOT NULL " +
                     "AND c.EMAIL IS NOT NULL AND TRIM(c.EMAIL) <> '' " +
                     "AND UPPER(COALESCE(i.STATUS, 'ACTIVE')) IN ('ACTIVE', 'EXPIRED')";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                Date expirySqlDate = rs.getDate("EXPIRY_DATE");
                if (expirySqlDate == null) continue;

                long daysLeft = ChronoUnit.DAYS.between(today, expirySqlDate.toLocalDate());
                if (!shouldRemind(daysLeft)) continue;

                int customerId = rs.getInt("CUSTOMER_ID");
                int vehicleId = rs.getInt("VEHICLE_ID");
                String customerName = rs.getString("CUSTOMER_NAME");
                String customerEmail = rs.getString("CUSTOMER_EMAIL");
                String plateNumber = rs.getString("PLATE_NUMBER");
                String brandModel = safeJoin(rs.getString("BRAND"), rs.getString("MODEL"));
                String expiryStr = expirySqlDate.toString();

                // Elak hantar peringatan berganda pada hari yang sama
                if (alreadyRemindedToday(conn, customerId, vehicleId, plateNumber, daysLeft)) {
                    continue;
                }

                boolean emailSent = EmailService.sendRenewalReminderSync(
                        customerEmail, customerName, plateNumber, brandModel, expiryStr, daysLeft, baseUrl
                );

                if (emailSent) {
                    insertReminderNotification(conn, customerId, vehicleId, plateNumber, expiryStr, daysLeft);
                }
            }
        } catch (Exception e) {
            System.err.println("[RenewalReminderScheduler] Error checking reminders: " + e.getMessage());
            e.printStackTrace();
        }
    }

    private boolean shouldRemind(long daysLeft) {
        // Hantar juga jika sudah tamat tempoh (daysLeft <= 0)
        if (daysLeft <= 0) return true;
        for (int d : REMINDER_DAYS) {
            if (daysLeft == d) return true;
        }
        return false;
    }

    private boolean alreadyRemindedToday(Connection conn, int customerId, int vehicleId,
                                         String plateNumber, long daysLeft) {
        String label = (daysLeft <= 0) ? "today" : ("in " + daysLeft + " day");
        String sql = "SELECT 1 FROM NOTIFICATION " +
                     "WHERE CUSTOMER_ID = ? AND VEHICLE_ID = ? " +
                     "AND IS_REMINDER = 1 " +
                     "AND DATE(CREATED_AT) = CURRENT_DATE " +
                     "AND MESSAGE LIKE ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            ps.setInt(2, vehicleId);
            ps.setString(3, "%" + plateNumber + "%" + label + "%");
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next();
            }
        } catch (SQLException ignored) {
            return false;
        }
    }

    private void insertReminderNotification(Connection conn, int customerId, int vehicleId,
                                            String plateNumber, String expiryStr, long daysLeft) {
        String timeLabel = (daysLeft <= 0) ? "today" : (daysLeft == 1 ? "in 1 day" : "in " + daysLeft + " days");
        String title = "Renewal Reminder: " + plateNumber + " expires " + timeLabel;
        String message = "Your insurance & road tax for " + plateNumber + " expires on " + expiryStr +
                         " (" + timeLabel + "). Submit your renewal early to avoid coverage lapses.";

        String sql = "INSERT INTO NOTIFICATION (CUSTOMER_ID, VEHICLE_ID, TITLE, MESSAGE, NOTIF_TYPE, IS_READ, IS_REMINDER) " +
                     "VALUES (?, ?, ?, ?, 'reminder', 0, 1)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            ps.setInt(2, vehicleId);
            ps.setString(3, title);
            ps.setString(4, message);
            ps.executeUpdate();
        } catch (SQLException e) {
            System.err.println("[RenewalReminderScheduler] Failed to insert notification: " + e.getMessage());
        }
    }

    private String safeJoin(String a, String b) {
        String p1 = (a != null) ? a.trim() : "";
        String p2 = (b != null) ? b.trim() : "";
        return (p1 + " " + p2).trim();
    }
}