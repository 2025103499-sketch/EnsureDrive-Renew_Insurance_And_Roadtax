package com.ensuredrive.controller;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Types;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import com.ensuredrive.model.Renewal;
import com.ensuredrive.util.DBConnection;

@WebServlet("/api/renewals/*")
public class RenewalApiServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    // 1. GET: Receive Renewal Reminder (/api/renewals/reminders)
    //         & Review Renewal Application (/api/renewals atau /api/renewals/{id})
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String pathInfo = request.getPathInfo();

        try (Connection conn = DBConnection.getConnection()) {
            // USE CASE 1: Receive Renewal Reminder
            if (pathInfo != null && (pathInfo.equals("/reminders") || pathInfo.startsWith("/reminders/"))) {
                Integer filterCustomerId = null;
                if (pathInfo.startsWith("/reminders/") && pathInfo.length() > "/reminders/".length()) {
                    filterCustomerId = Integer.parseInt(pathInfo.substring("/reminders/".length()));
                }
                handleRenewalReminders(conn, filterCustomerId, response, out);
                return;
            }

            // USE CASE 2: Review Renewal Application (Semua permohonan)
            if (pathInfo == null || pathInfo.equals("/")) {
                String sql = "SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, r.PREVIOUS_RENEWAL_ID, "
                           + "r.RENEWAL_DATE, r.RENEWAL_TYPE, r.STATUS, "
                           + "v.PLATE_NUMBER, v.BRAND, v.MODEL, "
                           + "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.PRICE_PER_YEAR "
                           + "FROM RENEWAL r "
                           + "LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID "
                           + "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID "
                           + "ORDER BY r.RENEWAL_ID DESC";

                try (PreparedStatement ps = conn.prepareStatement(sql);
                     ResultSet rs = ps.executeQuery()) {
                    List<String> jsonList = new ArrayList<>();
                    while (rs.next()) {
                        jsonList.add(toJson(mapRow(rs), rs.getString("RENEWAL_TYPE")));
                    }
                    response.setStatus(HttpServletResponse.SC_OK);
                    out.print("[" + String.join(", ", jsonList) + "]");
                }
            } else {
                // USE CASE 2: Review Renewal Application (Satu permohonan mengikut renewalId)
                int renewalId = Integer.parseInt(pathInfo.substring(1));
                String json = getRenewalJsonById(conn, renewalId);
                if (json != null) {
                    response.setStatus(HttpServletResponse.SC_OK);
                    out.print(json);
                } else {
                    response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                    out.print("{\"error\": \"Renewal application not found\"}");
                }
            }
        } catch (NumberFormatException e) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Invalid ID format in URL\"}");
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
        }
    }

    // 2. POST: Submit New Renewal Application (/api/renewals) - membantu cipta data ujian jika perlu
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String body = readBody(request);
        String customerIdStr = extractJsonValue(body, "customerId");
        String vehicleIdStr = extractJsonValue(body, "vehicleId");
        String renewalType = extractJsonValue(body, "renewalType");
        String status = extractJsonValue(body, "status");

        if (customerIdStr == null || vehicleIdStr == null) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"customerId and vehicleId are required\"}");
            return;
        }

        int customerId = Integer.parseInt(customerIdStr);
        int vehicleId = Integer.parseInt(vehicleIdStr);
        String safeType = normalizeRenewalType(renewalType);
        String safeStatus = (status != null && !status.trim().isEmpty()) ? status.trim() : "Pending Review";

        try (Connection conn = DBConnection.getConnection()) {
            Integer latestInsuranceId = getLatestInsuranceId(conn, vehicleId);
            Integer previousRenewalId = getLastCompletedRenewalId(conn, vehicleId);

            String insertSql = "INSERT INTO RENEWAL (CUSTOMER_ID, VEHICLE_ID, INSURANCE_ID, PREVIOUS_RENEWAL_ID, RENEWAL_DATE, RENEWAL_TYPE, STATUS) "
                             + "VALUES (?, ?, ?, ?, ?, ?, ?)";

            try (PreparedStatement ps = conn.prepareStatement(insertSql, new String[]{"renewal_id"})) {
                ps.setInt(1, customerId);
                ps.setInt(2, vehicleId);

                if (latestInsuranceId != null) ps.setInt(3, latestInsuranceId);
                else ps.setNull(3, Types.INTEGER);

                if (previousRenewalId != null) ps.setInt(4, previousRenewalId);
                else ps.setNull(4, Types.INTEGER);

                ps.setDate(5, Date.valueOf(LocalDate.now()));
                ps.setString(6, safeType);
                ps.setString(7, safeStatus);

                int rows = ps.executeUpdate();
                if (rows > 0) {
                    int generatedId = 0;
                    try (ResultSet keys = ps.getGeneratedKeys()) {
                        if (keys.next()) {
                            generatedId = keys.getInt(1);
                        }
                    }
                    String createdJson = getRenewalJsonById(conn, generatedId);
                    response.setStatus(HttpServletResponse.SC_CREATED);
                    out.print(createdJson != null ? createdJson : "{\"renewalId\": " + generatedId + ", \"status\": \"" + escapeJson(safeStatus) + "\"}");
                }
            }
        } catch (SQLException e) {
            if ("23503".equals(e.getSQLState())) {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                out.print("{\"error\": \"Invalid customerId or vehicleId: record does not exist in database\"}");
            } else {
                response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
            }
        }
    }

    // 3. PUT: Update Renewal Application (/api/renewals/{id})
    @Override
    protected void doPut(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String pathInfo = request.getPathInfo();
        if (pathInfo == null || pathInfo.equals("/")) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Renewal ID is required in URL\"}");
            return;
        }

        try (Connection conn = DBConnection.getConnection()) {
            int renewalId = Integer.parseInt(pathInfo.substring(1));

            String checkSql = "SELECT RENEWAL_ID, CUSTOMER_ID, VEHICLE_ID, INSURANCE_ID, RENEWAL_TYPE, STATUS "
                            + "FROM RENEWAL WHERE RENEWAL_ID = ?";
            String currentType = "INSURANCE";
            String currentStatus = "Pending Review";
            int currentVehicleId = 0;
            Integer currentInsuranceId = null;

            try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                psCheck.setInt(1, renewalId);
                try (ResultSet rs = psCheck.executeQuery()) {
                    if (!rs.next()) {
                        response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                        out.print("{\"error\": \"Renewal application not found\"}");
                        return;
                    }
                    currentVehicleId = rs.getInt("VEHICLE_ID");
                    int insId = rs.getInt("INSURANCE_ID");
                    currentInsuranceId = rs.wasNull() ? null : insId;
                    if (rs.getString("RENEWAL_TYPE") != null) currentType = rs.getString("RENEWAL_TYPE");
                    if (rs.getString("STATUS") != null) currentStatus = rs.getString("STATUS");
                }
            }

            String body = readBody(request);
            String status = extractJsonValue(body, "status");
            String renewalType = extractJsonValue(body, "renewalType");
            String vehicleIdStr = extractJsonValue(body, "vehicleId");
            String insuranceIdStr = extractJsonValue(body, "insuranceId");

            String newStatus = (status != null && !status.trim().isEmpty()) ? status.trim() : currentStatus;
            String newType = (renewalType != null && !renewalType.trim().isEmpty()) ? normalizeRenewalType(renewalType) : currentType;
            int newVehicleId = (vehicleIdStr != null) ? Integer.parseInt(vehicleIdStr) : currentVehicleId;
            Integer newInsuranceId = (insuranceIdStr != null) ? Integer.parseInt(insuranceIdStr) : currentInsuranceId;

            String updateSql = "UPDATE RENEWAL SET VEHICLE_ID = ?, INSURANCE_ID = ?, RENEWAL_TYPE = ?, STATUS = ? WHERE RENEWAL_ID = ?";
            try (PreparedStatement psUpd = conn.prepareStatement(updateSql)) {
                psUpd.setInt(1, newVehicleId);
                if (newInsuranceId != null) psUpd.setInt(2, newInsuranceId);
                else psUpd.setNull(2, Types.INTEGER);
                psUpd.setString(3, newType);
                psUpd.setString(4, newStatus);
                psUpd.setInt(5, renewalId);
                psUpd.executeUpdate();
            }

            String updatedJson = getRenewalJsonById(conn, renewalId);
            response.setStatus(HttpServletResponse.SC_OK);
            out.print(updatedJson);
        } catch (NumberFormatException e) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Invalid number format\"}");
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
        }
    }

    // Helper: Jana senarai peringatan pembaharuan berdasarkan tarikh luput polisi insurans
    private void handleRenewalReminders(Connection conn, Integer customerId,
            HttpServletResponse response, PrintWriter out) throws SQLException {
        StringBuilder sql = new StringBuilder(
            "SELECT i.INSURANCE_ID, i.POLICY_NUM, i.EXPIRY_DATE, i.STATUS AS POLICY_STATUS, " +
            "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.PRICE_PER_YEAR, " +
            "v.VEHICLE_ID, v.PLATE_NUMBER, v.BRAND, v.MODEL, " +
            "c.CUSTOMER_ID, c.NAME AS CUSTOMER_NAME " +
            "FROM INSURANCE i " +
            "JOIN VEHICLE v ON i.VEHICLE_ID = v.VEHICLE_ID " +
            "JOIN CUSTOMER c ON v.CUSTOMER_ID = c.CUSTOMER_ID "
        );
        if (customerId != null) {
            sql.append("WHERE c.CUSTOMER_ID = ? ");
        }
        sql.append("ORDER BY i.EXPIRY_DATE ASC");

        try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
            if (customerId != null) {
                ps.setInt(1, customerId);
            }
            try (ResultSet rs = ps.executeQuery()) {
                List<String> reminders = new ArrayList<>();
                LocalDate today = LocalDate.now();

                while (rs.next()) {
                    Date expirySqlDate = rs.getDate("EXPIRY_DATE");
                    long daysRemaining = 0;
                    String reminderLevel = "Active";
                    String message = "Policy is active.";

                    if (expirySqlDate != null) {
                        daysRemaining = ChronoUnit.DAYS.between(today, expirySqlDate.toLocalDate());
                        if (daysRemaining < 0) {
                            reminderLevel = "Expired";
                            message = "Urgent: Insurance & Roadtax expired " + Math.abs(daysRemaining) + " days ago. Please renew immediately.";
                        } else if (daysRemaining <= 60) {
                            reminderLevel = "Expiring Soon";
                            message = "Reminder: Insurance & Roadtax will expire in " + daysRemaining + " days.";
                        } else {
                            reminderLevel = "Upcoming";
                            message = "Policy valid for another " + daysRemaining + " days.";
                        }
                    }

                    String item = "{"
                        + "\"insuranceId\": " + rs.getInt("INSURANCE_ID") + ", "
                        + "\"customerId\": " + rs.getInt("CUSTOMER_ID") + ", "
                        + "\"customerName\": \"" + escapeJson(rs.getString("CUSTOMER_NAME")) + "\", "
                        + "\"vehicleId\": " + rs.getInt("VEHICLE_ID") + ", "
                        + "\"plateNumber\": \"" + escapeJson(rs.getString("PLATE_NUMBER")) + "\", "
                        + "\"vehicle\": \"" + escapeJson(rs.getString("BRAND") + " " + rs.getString("MODEL")) + "\", "
                        + "\"policyNum\": \"" + escapeJson(rs.getString("POLICY_NUM")) + "\", "
                        + "\"expiryDate\": \"" + (expirySqlDate != null ? expirySqlDate.toString() : "") + "\", "
                        + "\"daysRemaining\": " + daysRemaining + ", "
                        + "\"reminderStatus\": \"" + reminderLevel + "\", "
                        + "\"reminderMessage\": \"" + escapeJson(message) + "\""
                        + "}";
                    reminders.add(item);
                }
                response.setStatus(HttpServletResponse.SC_OK);
                out.print("[" + String.join(", ", reminders) + "]");
            }
        }
    }

    private String getRenewalJsonById(Connection conn, int renewalId) throws SQLException {
        String sql = "SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, r.PREVIOUS_RENEWAL_ID, "
                   + "r.RENEWAL_DATE, r.RENEWAL_TYPE, r.STATUS, "
                   + "v.PLATE_NUMBER, v.BRAND, v.MODEL, "
                   + "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.PRICE_PER_YEAR "
                   + "FROM RENEWAL r "
                   + "LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID "
                   + "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID "
                   + "WHERE r.RENEWAL_ID = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, renewalId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return toJson(mapRow(rs), rs.getString("RENEWAL_TYPE"));
                }
            }
        }
        return null;
    }

    private Integer getLatestInsuranceId(Connection conn, int vehicleId) {
        String sql = "SELECT INSURANCE_ID FROM INSURANCE WHERE VEHICLE_ID = ? ORDER BY INSURANCE_ID DESC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int id = rs.getInt("INSURANCE_ID");
                    return rs.wasNull() ? null : id;
                }
            }
        } catch (SQLException ignored) {}
        return null;
    }

    private Integer getLastCompletedRenewalId(Connection conn, int vehicleId) {
        String sql = "SELECT RENEWAL_ID FROM RENEWAL WHERE VEHICLE_ID = ? "
                   + "AND UPPER(COALESCE(STATUS, '')) IN ('COMPLETED', 'RENEWAL COMPLETED') ORDER BY RENEWAL_ID DESC";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt("RENEWAL_ID");
                }
            }
        } catch (SQLException ignored) {}
        return null;
    }

    private String normalizeRenewalType(String renewalType) {
        if (renewalType != null && renewalType.trim().toUpperCase().contains("ROAD TAX")
                && !renewalType.trim().toUpperCase().contains("INSURANCE")) {
            return "ROAD TAX";
        }
        return "INSURANCE";
    }

    private Renewal mapRow(ResultSet rs) throws SQLException {
        Renewal r = new Renewal();
        r.setRenewalId(rs.getInt("RENEWAL_ID"));
        r.setCustomerId(rs.getInt("CUSTOMER_ID"));
        r.setVehicleId(rs.getInt("VEHICLE_ID"));

        int insId = rs.getInt("INSURANCE_ID");
        r.setInsuranceId(rs.wasNull() ? null : insId);

        int prevId = rs.getInt("PREVIOUS_RENEWAL_ID");
        r.setPreviousRenewalId(rs.wasNull() ? null : prevId);

        r.setRenewalDate(rs.getDate("RENEWAL_DATE"));
        r.setStatus(rs.getString("STATUS"));
        r.setPlateNumber(rs.getString("PLATE_NUMBER"));
        r.setBrand(rs.getString("BRAND"));
        r.setModel(rs.getString("MODEL"));
        r.setInsuranceType(rs.getString("INSURANCE_TYPE"));
        r.setCoverageType(rs.getString("COVERAGE_TYPE"));
        r.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));
        return r;
    }

    private String readBody(HttpServletRequest request) throws IOException {
        StringBuilder sb = new StringBuilder();
        try (BufferedReader reader = request.getReader()) {
            String line;
            while ((line = reader.readLine()) != null) {
                sb.append(line);
            }
        }
        return sb.toString();
    }

    private String extractJsonValue(String json, String key) {
        if (json == null) return null;
        String pattern = "\"" + key + "\"\\s*:\\s*(\"([^\"]*)\"|([^,}\\s]+))";
        Matcher m = Pattern.compile(pattern).matcher(json);
        if (m.find()) {
            if (m.group(2) != null) return m.group(2);
            String raw = m.group(3);
            return "null".equalsIgnoreCase(raw) ? null : raw;
        }
        return null;
    }

    private String toJson(Renewal r, String renewalType) {
        return "{"
            + "\"renewalId\": " + r.getRenewalId() + ", "
            + "\"customerId\": " + r.getCustomerId() + ", "
            + "\"vehicleId\": " + r.getVehicleId() + ", "
            + "\"insuranceId\": " + (r.getInsuranceId() != null ? r.getInsuranceId() : "null") + ", "
            + "\"previousRenewalId\": " + (r.getPreviousRenewalId() != null ? r.getPreviousRenewalId() : "null") + ", "
            + "\"renewalDate\": \"" + (r.getRenewalDate() != null ? r.getRenewalDate().toString() : "") + "\", "
            + "\"renewalType\": \"" + escapeJson(renewalType != null ? renewalType : "INSURANCE") + "\", "
            + "\"status\": \"" + escapeJson(r.getStatus()) + "\", "
            + "\"plateNumber\": \"" + escapeJson(r.getPlateNumber()) + "\", "
            + "\"brand\": \"" + escapeJson(r.getBrand()) + "\", "
            + "\"model\": \"" + escapeJson(r.getModel()) + "\", "
            + "\"insuranceType\": \"" + escapeJson(r.getInsuranceType()) + "\", "
            + "\"coverageType\": \"" + escapeJson(r.getCoverageType()) + "\", "
            + "\"pricePerYear\": " + r.getPricePerYear()
            + "}";
    }

    private String escapeJson(String s) {
        return (s == null) ? "" : s.replace("\\", "\\\\").replace("\"", "\\\"");
    }
}