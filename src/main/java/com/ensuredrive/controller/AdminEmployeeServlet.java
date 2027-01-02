package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;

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

        // Pastikan hanya admin/staf yang sudah log masuk boleh akses
        if (session == null || session.getAttribute("employee") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
            return;
        }

        String action = request.getParameter("action");
        String redirectUrl = request.getContextPath() + "/admin/employees.jsp";

        try (Connection conn = DBConnection.getConnection()) {

            // ── 1. TAMBAH PEKERJA BAHARU (CREATE) ───────────────────────────────
            if (action == null || "add".equalsIgnoreCase(action) || "create".equalsIgnoreCase(action)) {
                String name     = request.getParameter("name");
                String email    = request.getParameter("email");
                String phone    = request.getParameter("phone");
                String role     = request.getParameter("role");
                String password = request.getParameter("password");

                // Sokong variasi nama parameter jika berbeza di dalam borang JSP
                if (isBlank(name))  name  = request.getParameter("fullName");
                if (isBlank(phone)) phone = request.getParameter("phoneNumber");

                if (isBlank(name) || isBlank(email)) {
                    session.setAttribute("empError", "Full Name and Email Address are required.");
                    response.sendRedirect(redirectUrl);
                    return;
                }

                String cleanEmail = email.trim().toLowerCase();
                String cleanName  = name.trim();
                String cleanPhone = !isBlank(phone) ? phone.trim() : "";
                String cleanRole  = !isBlank(role) ? role.trim() : "Staff";

                // Jika borang tidak ada medan password, gunakan kata laluan sementara
                String cleanPass  = !isBlank(password) ? password.trim() : "EnsureDrive@123";

                // Semak jika e-mel sudah berdaftar
                String checkSql = "SELECT COUNT(*) FROM EMPLOYEE WHERE LOWER(EMAIL) = ?";
                try (PreparedStatement psCheck = conn.prepareStatement(checkSql)) {
                    psCheck.setString(1, cleanEmail);
                    try (ResultSet rs = psCheck.executeQuery()) {
                        if (rs.next() && rs.getInt(1) > 0) {
                            session.setAttribute("empError", "An employee account with email (" + cleanEmail + ") already exists.");
                            response.sendRedirect(redirectUrl);
                            return;
                        }
                    }
                }

                // Masukkan rekod pekerja baharu ke jadual EMPLOYEE
                String insertSql = "INSERT INTO EMPLOYEE (NAME, EMAIL, PHONE, PASSWORD, ROLE, STATUS) " +
                                   "VALUES (?, ?, ?, ?, ?, 'Active')";
                try (PreparedStatement psIns = conn.prepareStatement(insertSql)) {
                    psIns.setString(1, cleanName);
                    psIns.setString(2, cleanEmail);
                    psIns.setString(3, cleanPhone);
                    psIns.setString(4, cleanPass);
                    psIns.setString(5, cleanRole);
                    psIns.executeUpdate();
                }

                session.setAttribute("empSuccess", "Employee account created successfully for " + cleanName + ". Default password: " + cleanPass);
                response.sendRedirect(redirectUrl);
                return;
            }

            // ── 2. AKTIF / NYAHAKTIF AKAUN (TOGGLE STATUS) ──────────────────────
            if ("toggleStatus".equalsIgnoreCase(action) || "deactivate".equalsIgnoreCase(action) || "activate".equalsIgnoreCase(action)) {
                String empIdStr = request.getParameter("employeeId");
                String newStatus = "deactivate".equalsIgnoreCase(action) ? "Inactive" : "Active";

                if (!isBlank(request.getParameter("status"))) {
                    newStatus = request.getParameter("status").trim();
                }

                if (!isBlank(empIdStr)) {
                    String updateSql = "UPDATE EMPLOYEE SET STATUS = ? WHERE EMPLOYEE_ID = ?";
                    try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                        ps.setString(1, newStatus);
                        ps.setInt(2, Integer.parseInt(empIdStr.trim()));
                        ps.executeUpdate();
                    }
                    session.setAttribute("empSuccess", "Employee account status updated to " + newStatus + ".");
                }
                response.sendRedirect(redirectUrl);
                return;
            }

            // ── 3. KEMAS KINI MAKLUMAT PEKERJA (UPDATE) ─────────────────────────
            if ("update".equalsIgnoreCase(action)) {
                int empId    = Integer.parseInt(request.getParameter("employeeId"));
                String name  = request.getParameter("name");
                String phone = request.getParameter("phone");
                String role  = request.getParameter("role");

                if (isBlank(name))  name  = request.getParameter("fullName");
                if (isBlank(phone)) phone = request.getParameter("phoneNumber");

                String updateSql = "UPDATE EMPLOYEE SET NAME = ?, PHONE = ?, ROLE = ? WHERE EMPLOYEE_ID = ?";
                try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                    ps.setString(1, name.trim());
                    ps.setString(2, !isBlank(phone) ? phone.trim() : "");
                    ps.setString(3, !isBlank(role) ? role.trim() : "Staff");
                    ps.setInt(4, empId);
                    ps.executeUpdate();
                }
                session.setAttribute("empSuccess", "Employee information updated successfully.");
                response.sendRedirect(redirectUrl);
                return;
            }

            // Jika action tidak dikenali
            response.sendRedirect(redirectUrl);

        } catch (SQLException e) {
            e.printStackTrace();
            session.setAttribute("empError", "Database error: " + e.getMessage());
            response.sendRedirect(redirectUrl);
        } catch (Exception e) {
            e.printStackTrace();
            session.setAttribute("empError", "Error processing request: " + e.getMessage());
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