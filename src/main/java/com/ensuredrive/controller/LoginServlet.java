package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.SQLException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.dao.CustomerDAO;
import com.ensuredrive.dao.EmployeeDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.model.Employee;

@WebServlet("/LoginServlet")
public class LoginServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private HttpSession resetSession(HttpServletRequest request) {
        // Bersihkan sesi lama supaya sesi Customer & Admin tidak bercampur
        HttpSession oldSession = request.getSession(false);
        if (oldSession != null) {
            oldSession.invalidate();
        }
        return request.getSession(true);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String role = request.getParameter("role");
        if (role == null || role.trim().isEmpty()) {
            role = request.getParameter("tab");
        }
        String normalizedRole = "admin".equalsIgnoreCase(role != null ? role.trim() : "")
                ? "admin"
                : "customer";

        String email = request.getParameter("email");
        String password = request.getParameter("password");

        if (email == null || email.trim().isEmpty() || password == null || password.isEmpty()) {
            request.setAttribute("tab", normalizedRole);
            request.setAttribute("email", email);
            request.setAttribute("error", "Please enter your email address and password.");
            request.getRequestDispatcher("/login.jsp").forward(request, response);
            return;
        }

        String cleanEmail = email.trim();

        try {
            EmployeeDAO empDAO = new EmployeeDAO();

            if ("admin".equals(normalizedRole)) {
                Employee emp = empDAO.authenticate(cleanEmail, password);

                if (emp != null) {
                    HttpSession session = resetSession(request);
                    session.setAttribute("admin", emp);
                    session.setAttribute("employee", emp);
                    session.setAttribute("userRole", emp.getRole()); // "ADMIN" atau "STAFF"
                    session.setAttribute("userName", emp.getEmployeeName());
                    session.setAttribute("userEmail", emp.getEmail());
                    response.sendRedirect(request.getContextPath() + "/admin/dashboard.jsp");
                } else {
                    request.setAttribute("tab", "admin");
                    request.setAttribute("email", cleanEmail);
                    request.setAttribute("error", "Invalid administrator credentials. Please check your email and password.");
                    request.getRequestDispatcher("/login.jsp").forward(request, response);
                }
                return;
            }

            // Auto-detect: jika admin log masuk melalui halaman login biasa, terus halakan ke dashboard admin
            Employee emp = empDAO.authenticate(cleanEmail, password);
            if (emp != null) {
                HttpSession session = resetSession(request);
                session.setAttribute("admin", emp);
                session.setAttribute("employee", emp);
                session.setAttribute("userRole", emp.getRole());
                session.setAttribute("userName", emp.getEmployeeName());
                session.setAttribute("userEmail", emp.getEmail());
                response.sendRedirect(request.getContextPath() + "/admin/dashboard.jsp");
                return;
            }

            CustomerDAO custDAO = new CustomerDAO();
            if (!custDAO.emailExists(cleanEmail)) {
                request.setAttribute("tab", "customer");
                request.setAttribute("email", cleanEmail);
                request.setAttribute("error", "Account not found. Please register an account before logging in.");
                request.getRequestDispatcher("/login.jsp").forward(request, response);
                return;
            }

            Customer customer = custDAO.authenticate(cleanEmail, password);
            if (customer != null) {
                HttpSession session = resetSession(request);
                session.setAttribute("customer", customer);
                session.setAttribute("userRole", "CUSTOMER");
                session.setAttribute("userName", customer.getName());
                session.setAttribute("userEmail", customer.getEmail());
                response.sendRedirect(request.getContextPath() + "/customer/dashboard.jsp");
            } else {
                request.setAttribute("tab", "customer");
                request.setAttribute("email", cleanEmail);
                request.setAttribute("error", "Invalid email or password. Please try again.");
                request.getRequestDispatcher("/login.jsp").forward(request, response);
            }

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("tab", normalizedRole);
            request.setAttribute("email", cleanEmail);
            request.setAttribute("error", "Database connection error: " + e.getMessage());
            request.getRequestDispatcher("/login.jsp").forward(request, response);
        }
    }
}