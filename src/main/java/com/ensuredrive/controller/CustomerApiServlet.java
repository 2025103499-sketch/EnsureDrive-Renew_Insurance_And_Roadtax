package com.ensuredrive.controller;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import com.ensuredrive.model.Customer;
import com.ensuredrive.util.DBConnection;

@WebServlet("/api/customers/*")
public class CustomerApiServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    // ── 1. READ: GET /api/customers  ATAU  GET /api/customers/{id} ──────────
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        setupJsonResponse(response);
        PrintWriter out = response.getWriter();

        Integer id = extractIdFromPath(request.getPathInfo());
        try (Connection conn = DBConnection.getConnection()) {
            Set<String> cols = getCustomerColumns(conn);
            String icCol = resolveColumn(cols, "IDENTITY_CARD_NUM", "IC_NUMBER", "IC_NO");
            String phoneCol = resolveColumn(cols, "PHONE_NUM", "PHONE_NUMBER", "PHONE");
            String nameCol = resolveColumn(cols, "NAME", "FULL_NAME");

            if (id == null) {
                String sql = "SELECT * FROM customer ORDER BY customer_id ASC";
                List<Customer> list = new ArrayList<>();
                try (PreparedStatement ps = conn.prepareStatement(sql);
                     ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        list.add(mapRowToCustomer(rs, cols, nameCol, icCol, phoneCol));
                    }
                }
                response.setStatus(HttpServletResponse.SC_OK);
                out.print(toJsonArray(list));
            } else {
                String sql = "SELECT * FROM customer WHERE customer_id = ?";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setInt(1, id);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            Customer c = mapRowToCustomer(rs, cols, nameCol, icCol, phoneCol);
                            response.setStatus(HttpServletResponse.SC_OK);
                            out.print(toJsonObject(c));
                        } else {
                            response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                            out.print("{\"error\":\"Customer ID " + id + " not found\"}");
                        }
                    }
                }
            }
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\":\"" + escJson(e.getMessage()) + "\"}");
        }
    }

    // ── 2. CREATE: POST /api/customers ──────────────────────────────────────
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        setupJsonResponse(response);
        PrintWriter out = response.getWriter();

        String body = readRequestBody(request);
        String name = extractJsonString(body, "name");
        String ic = extractJsonString(body, "identityCardNum");
        Integer age = extractJsonInt(body, "age");
        String email = extractJsonString(body, "email");
        String phone = extractJsonString(body, "phoneNum");
        String password = extractJsonString(body, "password");
        String address = extractJsonString(body, "address");

        if (name == null || name.trim().isEmpty() || email == null || email.trim().isEmpty()) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\":\"Fields 'name' and 'email' are required\"}");
            return;
        }
        if (password == null || password.isEmpty()) password = "password123";

        try (Connection conn = DBConnection.getConnection()) {
            Set<String> cols = getCustomerColumns(conn);
            String nameCol = resolveColumn(cols, "NAME", "FULL_NAME");
            String icCol = resolveColumn(cols, "IDENTITY_CARD_NUM", "IC_NUMBER", "IC_NO");
            String phoneCol = resolveColumn(cols, "PHONE_NUM", "PHONE_NUMBER", "PHONE");

            int newId = getNextCustomerId(conn);
            List<String> colNames = new ArrayList<>();
            List<String> placeholders = new ArrayList<>();
            List<Object> params = new ArrayList<>();

            colNames.add("customer_id"); placeholders.add("?"); params.add(newId);
            if (nameCol != null) { colNames.add(nameCol.toLowerCase()); placeholders.add("?"); params.add(name.trim()); }
            if (icCol != null && ic != null) { colNames.add(icCol.toLowerCase()); placeholders.add("?"); params.add(ic.trim()); }
            if (cols.contains("AGE") && age != null) { colNames.add("age"); placeholders.add("?"); params.add(age); }
            if (cols.contains("EMAIL")) { colNames.add("email"); placeholders.add("?"); params.add(email.trim()); }
            if (phoneCol != null && phone != null) { colNames.add(phoneCol.toLowerCase()); placeholders.add("?"); params.add(phone.trim()); }
            if (cols.contains("PASSWORD")) { colNames.add("password"); placeholders.add("?"); params.add(password); }
            if (cols.contains("ADDRESS") && address != null) { colNames.add("address"); placeholders.add("?"); params.add(address.trim()); }

            String sql = "INSERT INTO customer (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else ps.setString(i + 1, p.toString());
                }
                ps.executeUpdate();
            }

            Customer created = new Customer();
            created.setCustomerId(newId);
            created.setName(name.trim());
            created.setIdentityCardNum(ic);
            created.setAge(age);
            created.setEmail(email.trim());
            created.setPhoneNum(phone);
            created.setAddress(address);

            response.setStatus(HttpServletResponse.SC_CREATED);
            out.print(toJsonObject(created));
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\":\"" + escJson(e.getMessage()) + "\"}");
        }
    }

    // ── 3. UPDATE: PUT /api/customers/{id} ──────────────────────────────────
    @Override
    protected void doPut(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        setupJsonResponse(response);
        PrintWriter out = response.getWriter();

        Integer id = extractIdFromPath(request.getPathInfo());
        if (id == null) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\":\"Customer ID is required in URL, e.g. /api/customers/1\"}");
            return;
        }

        String body = readRequestBody(request);
        String name = extractJsonString(body, "name");
        String ic = extractJsonString(body, "identityCardNum");
        Integer age = extractJsonInt(body, "age");
        String email = extractJsonString(body, "email");
        String phone = extractJsonString(body, "phoneNum");
        String address = extractJsonString(body, "address");

        try (Connection conn = DBConnection.getConnection()) {
            Set<String> cols = getCustomerColumns(conn);
            String nameCol = resolveColumn(cols, "NAME", "FULL_NAME");
            String icCol = resolveColumn(cols, "IDENTITY_CARD_NUM", "IC_NUMBER", "IC_NO");
            String phoneCol = resolveColumn(cols, "PHONE_NUM", "PHONE_NUMBER", "PHONE");

            List<String> sets = new ArrayList<>();
            List<Object> params = new ArrayList<>();

            if (nameCol != null && name != null) { sets.add(nameCol.toLowerCase() + " = ?"); params.add(name.trim()); }
            if (icCol != null && ic != null) { sets.add(icCol.toLowerCase() + " = ?"); params.add(ic.trim()); }
            if (cols.contains("AGE") && age != null) { sets.add("age = ?"); params.add(age); }
            if (cols.contains("EMAIL") && email != null) { sets.add("email = ?"); params.add(email.trim()); }
            if (phoneCol != null && phone != null) { sets.add(phoneCol.toLowerCase() + " = ?"); params.add(phone.trim()); }
            if (cols.contains("ADDRESS") && address != null) { sets.add("address = ?"); params.add(address.trim()); }

            if (sets.isEmpty()) {
                response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
                out.print("{\"error\":\"No valid fields provided to update\"}");
                return;
            }

            String sql = "UPDATE customer SET " + String.join(", ", sets) + " WHERE customer_id = ?";
            params.add(id);

            int updated = 0;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else ps.setString(i + 1, p.toString());
                }
                updated = ps.executeUpdate();
            }

            if (updated == 0) {
                response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                out.print("{\"error\":\"Customer ID " + id + " not found\"}");
                return;
            }

            try (PreparedStatement psGet = conn.prepareStatement("SELECT * FROM customer WHERE customer_id = ?")) {
                psGet.setInt(1, id);
                try (ResultSet rs = psGet.executeQuery()) {
                    if (rs.next()) {
                        Customer c = mapRowToCustomer(rs, cols, nameCol, icCol, phoneCol);
                        response.setStatus(HttpServletResponse.SC_OK);
                        out.print(toJsonObject(c));
                    }
                }
            }
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
            out.print("{\"error\":\"" + escJson(e.getMessage()) + "\"}");
        }
    }

    // ── 4. DELETE: DELETE /api/customers/{id} ───────────────────────────────
    @Override
    protected void doDelete(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        setupJsonResponse(response);
        PrintWriter out = response.getWriter();

        Integer id = extractIdFromPath(request.getPathInfo());
        if (id == null) {
            response.setStatus(HttpServletResponse.SC_BAD_REQUEST);
            out.print("{\"error\":\"Customer ID is required in URL, e.g. /api/customers/1\"}");
            return;
        }

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement("DELETE FROM customer WHERE customer_id = ?")) {
            ps.setInt(1, id);
            int deleted = ps.executeUpdate();
            if (deleted > 0) {
                response.setStatus(HttpServletResponse.SC_OK);
                out.print("{\"message\":\"Customer ID " + id + " deleted successfully\"}");
            } else {
                response.setStatus(HttpServletResponse.SC_NOT_FOUND);
                out.print("{\"error\":\"Customer ID " + id + " not found\"}");
            }
        } catch (SQLException e) {
            response.setStatus(HttpServletResponse.SC_CONFLICT);
            out.print("{\"error\":\"Cannot delete customer (may have linked vehicles/renewals): " + escJson(e.getMessage()) + "\"}");
        }
    }

    // ── Helper Methods (PostgreSQL Compatible) ──────────────────────────────
    private void setupJsonResponse(HttpServletResponse response) {
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
    }

    private Integer extractIdFromPath(String pathInfo) {
        if (pathInfo == null || pathInfo.equals("/") || pathInfo.trim().isEmpty()) return null;
        try {
            return Integer.parseInt(pathInfo.replace("/", "").trim());
        } catch (NumberFormatException e) {
            return null;
        }
    }

    private Set<String> getCustomerColumns(Connection conn) throws SQLException {
        Set<String> cols = new HashSet<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT column_name FROM information_schema.columns WHERE LOWER(table_name) = 'customer'");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) cols.add(rs.getString(1).toUpperCase());
        }
        return cols;
    }

    private String resolveColumn(Set<String> cols, String... candidates) {
        for (String c : candidates) {
            if (cols.contains(c)) return c;
        }
        return null;
    }

    private int getNextCustomerId(Connection conn) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement("SELECT COALESCE(MAX(customer_id), 0) + 1 FROM customer");
             ResultSet rs = ps.executeQuery()) {
            return rs.next() ? rs.getInt(1) : 1;
        }
    }

    private Customer mapRowToCustomer(ResultSet rs, Set<String> cols, String nameCol, String icCol, String phoneCol)
            throws SQLException {
        Customer c = new Customer();
        c.setCustomerId(rs.getInt("customer_id"));
        if (nameCol != null) c.setName(rs.getString(nameCol.toLowerCase()));
        if (icCol != null) c.setIdentityCardNum(rs.getString(icCol.toLowerCase()));
        if (cols.contains("AGE")) {
            int ageVal = rs.getInt("age");
            if (!rs.wasNull()) c.setAge(ageVal);
        }
        if (cols.contains("EMAIL")) c.setEmail(rs.getString("email"));
        if (phoneCol != null) c.setPhoneNum(rs.getString(phoneCol.toLowerCase()));
        if (cols.contains("ADDRESS")) c.setAddress(rs.getString("address"));
        return c;
    }

    private String readRequestBody(HttpServletRequest request) throws IOException {
        StringBuilder sb = new StringBuilder();
        try (BufferedReader reader = request.getReader()) {
            String line;
            while ((line = reader.readLine()) != null) sb.append(line);
        }
        return sb.toString();
    }

    private String extractJsonString(String json, String key) {
        Pattern p = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*\"([^\"]*)\"");
        Matcher m = p.matcher(json);
        return m.find() ? m.group(1) : null;
    }

    private Integer extractJsonInt(String json, String key) {
        Pattern p = Pattern.compile("\"" + Pattern.quote(key) + "\"\\s*:\\s*(\\d+)");
        Matcher m = p.matcher(json);
        return m.find() ? Integer.parseInt(m.group(1)) : null;
    }

    private String escJson(String s) {
        if (s == null) return "";
        return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", " ").replace("\r", "");
    }

    private String toJsonObject(Customer c) {
        return "{" +
            "\"customerId\":" + c.getCustomerId() + "," +
            "\"name\":\"" + escJson(c.getName()) + "\"," +
            "\"identityCardNum\":\"" + escJson(c.getIdentityCardNum()) + "\"," +
            "\"age\":" + (c.getAge() != null ? c.getAge() : "null") + "," +
            "\"email\":\"" + escJson(c.getEmail()) + "\"," +
            "\"phoneNum\":\"" + escJson(c.getPhoneNum()) + "\"," +
            "\"address\":\"" + escJson(c.getAddress()) + "\"" +
        "}";
    }

    private String toJsonArray(List<Customer> list) {
        StringBuilder sb = new StringBuilder("[");
        for (int i = 0; i < list.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(toJsonObject(list.get(i)));
        }
        sb.append("]");
        return sb.toString();
    }
}