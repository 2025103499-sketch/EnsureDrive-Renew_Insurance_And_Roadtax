package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.List;
import com.ensuredrive.model.Notification;
import com.ensuredrive.util.DBConnection;

public class NotificationDAO {

    // 1. Dapatkan semua notifikasi milik pelanggan
    public List<Notification> getCustomerNotifications(int customerId) throws SQLException {
        List<Notification> list = new ArrayList<>();
        String sql = "SELECT n.NOTIFICATION_ID, n.CUSTOMER_ID, n.RENEWAL_ID, n.VEHICLE_ID, " +
                     "n.TITLE, n.MESSAGE, n.NOTIF_TYPE, n.IS_READ, n.IS_REMINDER, n.CREATED_AT, " +
                     "v.PLATE_NUMBER, r.STATUS AS RENEWAL_STATUS " +
                     "FROM NOTIFICATION n " +
                     "LEFT JOIN RENEWAL r ON n.RENEWAL_ID = r.RENEWAL_ID " +
                     "LEFT JOIN VEHICLE v ON COALESCE(n.VEHICLE_ID, r.VEHICLE_ID) = v.VEHICLE_ID " +
                     "WHERE n.CUSTOMER_ID = ? " +
                     "ORDER BY n.NOTIFICATION_ID DESC";

        SimpleDateFormat sdf = new SimpleDateFormat("dd MMM yyyy, hh:mm a");

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Notification n = new Notification();
                    n.setNotificationId(rs.getInt("NOTIFICATION_ID"));
                    n.setCustomerId(rs.getInt("CUSTOMER_ID"));

                    int renId = rs.getInt("RENEWAL_ID");
                    n.setRenewalId(rs.wasNull() ? null : renId);

                    int vehId = rs.getInt("VEHICLE_ID");
                    n.setVehicleId(rs.wasNull() ? null : vehId);

                    n.setTitle(rs.getString("TITLE") != null ? rs.getString("TITLE") : "System Notification");
                    n.setMessage(rs.getString("MESSAGE") != null ? rs.getString("MESSAGE") : "");

                    String rawType = rs.getString("NOTIF_TYPE");
                    if (rawType != null && (rawType.equals("warning") || rawType.equals("success") || rawType.equals("error") || rawType.equals("info"))) {
                        n.setType(rawType);
                    } else {
                        n.setType("info");
                    }

                    n.setRead(rs.getInt("IS_READ") == 1);
                    n.setReminder(rs.getInt("IS_REMINDER") == 1);

                    Timestamp ts = rs.getTimestamp("CREATED_AT");
                    n.setTime(ts != null ? sdf.format(ts) : "Just now");

                    n.setVehicleRegNumber(rs.getString("PLATE_NUMBER"));

                    String renStatus = rs.getString("RENEWAL_STATUS");
                    boolean requiresPay = (renStatus != null &&
                            ("Payment Required".equalsIgnoreCase(renStatus) || "Approved".equalsIgnoreCase(renStatus)));
                    n.setHasPaymentLink(requiresPay && n.getRenewalId() != null);

                    list.add(n);
                }
            }
        }
        return list;
    }

    // 2. Tandakan satu atau beberapa notifikasi sebagai telah dibaca (IS_READ = 1)
    public boolean markAsRead(List<Integer> notificationIds, int customerId) throws SQLException {
        if (notificationIds == null || notificationIds.isEmpty()) return false;

        StringBuilder sql = new StringBuilder("UPDATE NOTIFICATION SET IS_READ = 1 WHERE CUSTOMER_ID = ? AND NOTIFICATION_ID IN (");
        for (int i = 0; i < notificationIds.size(); i++) {
            sql.append(i > 0 ? ", ?" : "?");
        }
        sql.append(")");

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            ps.setInt(1, customerId);
            for (int i = 0; i < notificationIds.size(); i++) {
                ps.setInt(i + 2, notificationIds.get(i));
            }
            return ps.executeUpdate() > 0;
        }
    }

    // 3. Padam satu atau beberapa notifikasi milik pelanggan
    public boolean deleteNotifications(List<Integer> notificationIds, int customerId) throws SQLException {
        if (notificationIds == null || notificationIds.isEmpty()) return false;

        StringBuilder sql = new StringBuilder("DELETE FROM NOTIFICATION WHERE CUSTOMER_ID = ? AND NOTIFICATION_ID IN (");
        for (int i = 0; i < notificationIds.size(); i++) {
            sql.append(i > 0 ? ", ?" : "?");
        }
        sql.append(")");

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            ps.setInt(1, customerId);
            for (int i = 0; i < notificationIds.size(); i++) {
                ps.setInt(i + 2, notificationIds.get(i));
            }
            return ps.executeUpdate() > 0;
        }
    }
}