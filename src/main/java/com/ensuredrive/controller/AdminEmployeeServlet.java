package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.util.DBConnection;

@WebServlet("/AdminEmployeeServlet")
public class AdminEmployeeServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        // Diselaraskan dengan employees.jsp: semak session attribute "admin"
        if (session == null || session.getAttribute("admin") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
            return;
        }

        String action = request.getParameter("action");
        String redirectUrl = request.getContextPath() + "/admin/employees.jsp";

        try (Connection conn = DBConnection.getConnection()) {

            // ── 1. TAMBAH PEKERJA BAHARU (addEmployee) ──────────────────────────
            if ("addEmployee".equalsIgnoreCase(action) || "add".equalsIgnoreCase(action)) {
                String name     = request.getParameter("name");
                String email    = request.getParameter("email");
                String role     = request.getParameter("role");
                String password = request.getParameter("password");

                if (isBlank(name) || isBlank(email)) {
                    session.setAttribute("adminFlashError", "Full Name and Email Address are required.");
                    response.sendRedirect(redirectUrl);
                    return;
                }

                String cleanEmail = email.trim().toLowerCase();
                String cleanName  = name.trim();
                // Wajib huruf besar ('ADMIN' atau 'STAFF') ikut constraint employee_role_check
                String cleanRole  = !isBlank(role) ? role.trim().toUpperCase() : "STAFF";
                if (!"ADMIN".equals(cleanRole) && !"STAFF".equals(cleanRole)) {
                    cleanRole = "STAFF";
                }
                String cleanPass  = !isBlank(password) ? password.trim() : "EnsureDrive@123";

                // Semak jika e-mel sudah wujud dalam jadual employee
                String checkSql = "SELECT COUNT(*) FROM employee WHERE LOWER(email) = ?";
                try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                    psCheck.setString(1, cleanEmail);
                    try (ResultSet rs = psCheck.executeQuery()) {
                        if (rs.next() && rs.getInt(1) > 0) {
                            session.setAttribute("adminFlashError", "An employee account with email (" + cleanEmail + ") already exists.");
                            response.sendRedirect(redirectUrl);
                            return;
                        }
                    }
                }

                // Masukkan rekod menggunakan lajur sebenar jadual employee
                String insertSql = "INSERT INTO employee (employee_name, email, password, role) " +
                                   "VALUES (?, ?, ?, ?)";
                try (PreparedStatement psIns = conn.prepareStatement(insertSql)) {
                    psIns.setString(1, cleanName);
                    psIns.setString(2, cleanEmail);
                    psIns.setString(3, cleanPass);
                    psIns.setString(4, cleanRole);
                    psIns.executeUpdate();
                }

                session.setAttribute("adminFlashSuccess",
                    "Employee account created successfully for " + cleanName + " (Default password: " + cleanPass + ").");
                response.sendRedirect(redirectUrl);
                return;
            }

            // ── 2. KEMAS KINI PERANAN (updateRole) ──────────────────────────────
            if ("updateRole".equalsIgnoreCase(action)) {
                String adminIdStr = request.getParameter("adminId");
                String role       = request.getParameter("role");

                if (!isBlank(adminIdStr) && !isBlank(role)) {
                    String cleanRole = role.trim().toUpperCase();
                    if (!"ADMIN".equals(cleanRole) && !"STAFF".equals(cleanRole)) {
                        cleanRole = "STAFF";
                    }

                    String updateSql = "UPDATE employee SET role = ? WHERE employee_id = ?";
                    try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                        ps.setString(1, cleanRole);
                        ps.setInt(2, Integer.parseInt(adminIdStr.trim()));
                        ps.executeUpdate();
                    }
                    session.setAttribute("adminFlashSuccess", "Employee role updated to " + cleanRole + ".");
                }
                response.sendRedirect(redirectUrl);
                return;
            }

            // ── 3. TOGGLE STATUS (Jika lajur status ditambah kelak) ─────────────
            if ("toggleStatus".equalsIgnoreCase(action)) {
                session.setAttribute("adminFlashError",
                    "Status toggle requires a 'status' column in the employee table.");
                response.sendRedirect(redirectUrl);
                return;
            }

            response.sendRedirect(redirectUrl);

        } catch (SQLException e) {
            e.printStackTrace();
            session.setAttribute("adminFlashError", "Database error: " + e.getMessage());
            response.sendRedirect(redirectUrl);
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("adminFlashError", "Error processing request: " + e.getMessage());
            response.sendRedirect(redirectUrl);
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect(request.getContextPath() + "/admin/employees.jsp");
    }

    private boolean isBlank(String s) {
        return s == null || s.trim().isEmpty();
    }
}