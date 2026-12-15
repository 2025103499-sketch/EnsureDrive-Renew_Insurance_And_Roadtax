package com.ensuredrive.controller;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import com.ensuredrive.model.Vehicle;
import com.ensuredrive.util.DBConnection;

@WebServlet("/api/vehicles/*")
public class VehicleApiServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    // 1. VIEW VEHICLE INFORMATION (GET /api/vehicles atau GET /api/vehicles/{id})
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String pathInfo = request.getPathInfo();

        try (Connection conn = DBConnection.getConnection()) {
            if (pathInfo == null || pathInfo.equals("/")) {
                String sql = "SELECT VEHICLE_ID, CUSTOMER_ID, PLATE_NUMBER, VEHICLE_TYPE, MODEL, BRAND, VEHICLE_YEAR, ENGINE_CAPACITY "
                           + "FROM VEHICLE ORDER BY VEHICLE_ID ASC";
                try (PreparedStatement ps = conn.prepareStatement(sql);
                     ResultSet rs = ps.executeQuery()) {
                    List<String> jsonList = new ArrayList<>();
                    while (rs.next()) {
                        jsonList.add(toJson(mapRow(rs)));
                    }
                    response.setStatus(HttpServletResponse.SC_OK);
                    out.print("[" + String.join(", ", jsonList) + "]");
                }
            } else {
                int vehicleId = Integer.parseInt(pathInfo.substring(1));
                Vehicle v = getVehicleById(conn, vehicleId);
                if (v != null) {
                    response.setStatus(HttpServletResponse.SC_OK);
                    out.print(toJson(v));
                } else {
                    response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                    out.print("{\"error\": \"Vehicle not found\"}");
                }
            }
        } catch (NumberFormatException e) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Invalid vehicle ID format\"}");
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
        }
    }

    // 2. ADD VEHICLE (POST /api/vehicles)
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String body = readBody(request);
        String customerIdStr = extractJsonValue(body, "customerId");
        String plateNumber = extractJsonValue(body, "plateNumber");
        String vehicleType = extractJsonValue(body, "vehicleType");
        String model = extractJsonValue(body, "model");
        String brand = extractJsonValue(body, "brand");
        String vehicleYearStr = extractJsonValue(body, "vehicleYear");
        String engineCapacity = extractJsonValue(body, "engineCapacity");

        if (customerIdStr == null || plateNumber == null || plateNumber.trim().isEmpty()) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"customerId and plateNumber are required\"}");
            return;
        }

        int customerId = Integer.parseInt(customerIdStr);
        int vehicleYear = (vehicleYearStr != null) ? Integer.parseInt(vehicleYearStr) : 0;
        String formattedPlate = plateNumber.trim().toUpperCase();

        String sql = "INSERT INTO VEHICLE (CUSTOMER_ID, PLATE_NUMBER, VEHICLE_TYPE, MODEL, BRAND, VEHICLE_YEAR, ENGINE_CAPACITY) "
                   + "VALUES (?, ?, ?, ?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql, new String[]{"vehicle_id"})) {

            ps.setInt(1, customerId);
            ps.setString(2, formattedPlate);
            ps.setString(3, vehicleType);
            ps.setString(4, model != null ? model.trim() : null);
            ps.setString(5, brand != null ? brand.trim() : null);
            ps.setInt(6, vehicleYear);
            ps.setString(7, engineCapacity != null ? engineCapacity.trim() : null);

            int rows = ps.executeUpdate();
            if (rows > 0) {
                int generatedId = 0;
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    if (keys.next()) {
                        generatedId = keys.getInt(1);
                    }
                }
                Vehicle v = new Vehicle();
                v.setVehicleId(generatedId);
                v.setCustomerId(customerId);
                v.setPlateNumber(formattedPlate);
                v.setVehicleType(vehicleType);
                v.setModel(model != null ? model.trim() : null);
                v.setBrand(brand != null ? brand.trim() : null);
                v.setVehicleYear(vehicleYear);
                v.setEngineCapacity(engineCapacity != null ? engineCapacity.trim() : null);

                response.setStatus(HttpServletResponse.SC_CREATED);
                out.print(toJson(v));
            }
        } catch (SQLException e) {
            if ("23503".equals(e.getSQLState())) {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                out.print("{\"error\": \"Invalid customerId: customer does not exist in database\"}");
            } else {
                response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
            }
        }
    }

    // 3. UPDATE VEHICLE INFORMATION (PUT /api/vehicles/{id})
    @Override
    protected void doPut(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String pathInfo = request.getPathInfo();
        if (pathInfo == null || pathInfo.equals("/")) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Vehicle ID is required in URL\"}");
            return;
        }

        try (Connection conn = DBConnection.getConnection()) {
            int vehicleId = Integer.parseInt(pathInfo.substring(1));
            Vehicle existing = getVehicleById(conn, vehicleId);

            if (existing == null) {
                response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                out.print("{\"error\": \"Vehicle not found\"}");
                return;
            }

            String body = readBody(request);
            String customerIdStr = extractJsonValue(body, "customerId");
            String plateNumber = extractJsonValue(body, "plateNumber");
            String vehicleType = extractJsonValue(body, "vehicleType");
            String model = extractJsonValue(body, "model");
            String brand = extractJsonValue(body, "brand");
            String vehicleYearStr = extractJsonValue(body, "vehicleYear");
            String engineCapacity = extractJsonValue(body, "engineCapacity");

            if (customerIdStr != null) existing.setCustomerId(Integer.parseInt(customerIdStr));
            if (plateNumber != null) existing.setPlateNumber(plateNumber.trim().toUpperCase());
            if (vehicleType != null) existing.setVehicleType(vehicleType);
            if (model != null) existing.setModel(model.trim());
            if (brand != null) existing.setBrand(brand.trim());
            if (vehicleYearStr != null) existing.setVehicleYear(Integer.parseInt(vehicleYearStr));
            if (engineCapacity != null) existing.setEngineCapacity(engineCapacity.trim());

            String sql = "UPDATE VEHICLE SET CUSTOMER_ID=?, PLATE_NUMBER=?, VEHICLE_TYPE=?, MODEL=?, BRAND=?, VEHICLE_YEAR=?, ENGINE_CAPACITY=? "
                       + "WHERE VEHICLE_ID=?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, existing.getCustomerId());
                ps.setString(2, existing.getPlateNumber());
                ps.setString(3, existing.getVehicleType());
                ps.setString(4, existing.getModel());
                ps.setString(5, existing.getBrand());
                ps.setInt(6, existing.getVehicleYear());
                ps.setString(7, existing.getEngineCapacity());
                ps.setInt(8, vehicleId);
                ps.executeUpdate();
            }

            response.setStatus(HttpServletResponse.SC_OK);
            out.print(toJson(existing));
        } catch (NumberFormatException e) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Invalid number format\"}");
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
        }
    }

    // 4. DELETE VEHICLE INFORMATION (DELETE /api/vehicles/{id})
    @Override
    protected void doDelete(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        PrintWriter out = response.getWriter();

        String pathInfo = request.getPathInfo();
        if (pathInfo == null || pathInfo.equals("/")) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Vehicle ID is required in URL\"}");
            return;
        }

        Connection conn = null;
        try {
            int vehicleId = Integer.parseInt(pathInfo.substring(1));
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String delPayments  = "DELETE FROM PAYMENT WHERE RENEWAL_ID IN (SELECT RENEWAL_ID FROM RENEWAL WHERE VEHICLE_ID = ?)";
            String clearSelfRef = "UPDATE RENEWAL SET PREVIOUS_RENEWAL_ID = NULL WHERE VEHICLE_ID = ?";
            String delRenewals  = "DELETE FROM RENEWAL WHERE VEHICLE_ID = ?";
            String delInsurance = "DELETE FROM INSURANCE WHERE VEHICLE_ID = ?";
            String delVehicle   = "DELETE FROM VEHICLE WHERE VEHICLE_ID = ?";

            try (PreparedStatement ps1 = conn.prepareStatement(delPayments);
                 PreparedStatement ps2 = conn.prepareStatement(clearSelfRef);
                 PreparedStatement ps3 = conn.prepareStatement(delRenewals);
                 PreparedStatement ps4 = conn.prepareStatement(delInsurance);
                 PreparedStatement ps5 = conn.prepareStatement(delVehicle)) {

                ps1.setInt(1, vehicleId);
                ps1.executeUpdate();

                ps2.setInt(1, vehicleId);
                ps2.executeUpdate();

                ps3.setInt(1, vehicleId);
                ps3.executeUpdate();

                ps4.setInt(1, vehicleId);
                ps4.executeUpdate();

                ps5.setInt(1, vehicleId);
                int rows = ps5.executeUpdate();

                conn.commit();

                if (rows > 0) {
                    response.setStatus(HttpServletResponse.SC_OK);
                    out.print("{\"message\": \"Vehicle deleted successfully\", \"vehicleId\": " + vehicleId + "}");
                } else {
                    response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                    out.print("{\"error\": \"Vehicle not found\"}");
                }
            } catch (SQLException ex) {
                conn.rollback();
                throw ex;
            }
        } catch (NumberFormatException e) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\": \"Invalid vehicle ID format\"}");
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\": \"" + escapeJson(e.getMessage()) + "\"}");
        } finally {
            if (conn != null) {
                try {
                    conn.setAutoCommit(true);
                    conn.close();
                } catch (SQLException ignored) {}
            }
        }
    }

    private Vehicle getVehicleById(Connection conn, int id) throws SQLException {
        String sql = "SELECT VEHICLE_ID, CUSTOMER_ID, PLATE_NUMBER, VEHICLE_TYPE, MODEL, BRAND, VEHICLE_YEAR, ENGINE_CAPACITY "
                   + "FROM VEHICLE WHERE VEHICLE_ID = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return mapRow(rs);
                }
            }
        }
        return null;
    }

    private Vehicle mapRow(ResultSet rs) throws SQLException {
        Vehicle v = new Vehicle();
        v.setVehicleId(rs.getInt("VEHICLE_ID"));
        v.setCustomerId(rs.getInt("CUSTOMER_ID"));
        v.setPlateNumber(rs.getString("PLATE_NUMBER"));
        v.setVehicleType(rs.getString("VEHICLE_TYPE"));
        v.setModel(rs.getString("MODEL"));
        v.setBrand(rs.getString("BRAND"));
        v.setVehicleYear(rs.getInt("VEHICLE_YEAR"));
        v.setEngineCapacity(rs.getString("ENGINE_CAPACITY"));
        return v;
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

    private String toJson(Vehicle v) {
        return "{"
            + "\"vehicleId\": " + v.getVehicleId() + ", "
            + "\"customerId\": " + v.getCustomerId() + ", "
            + "\"plateNumber\": \"" + escapeJson(v.getPlateNumber()) + "\", "
            + "\"vehicleType\": \"" + escapeJson(v.getVehicleType()) + "\", "
            + "\"model\": \"" + escapeJson(v.getModel()) + "\", "
            + "\"brand\": \"" + escapeJson(v.getBrand()) + "\", "
            + "\"vehicleYear\": " + v.getVehicleYear() + ", "
            + "\"engineCapacity\": \"" + escapeJson(v.getEngineCapacity()) + "\""
            + "}";
    }

    private String escapeJson(String s) {
        return (s == null) ? "" : s.replace("\\", "\\\\").replace("\"", "\\\"");
    }
}