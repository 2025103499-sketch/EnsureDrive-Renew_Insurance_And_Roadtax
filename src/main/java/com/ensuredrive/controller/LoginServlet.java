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

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String role = request.getParameter("role");
        if (role == null || role.trim().isEmpty()) {
            role = request.getParameter("tab");
        }
        if (role == null || role.trim().isEmpty()) {
            role = "customer";
        }

        String email = request.getParameter("email");
        String password = request.getParameter("password");

        if (email == null || email.trim().isEmpty() || password == null || password.isEmpty()) {
            request.setAttribute("tab", role);
            request.setAttribute("email", email);
            request.setAttribute("error", "Please enter your email address and password.");
            request.getRequestDispatcher("/login.jsp").forward(request, response);
            return;
        }

        try {
            // Bersihkan sesi lama supaya sesi Customer & Admin tidak bercampur
            HttpSession oldSession = request.getSession(false);
            if (oldSession != null) {
                oldSession.invalidate();
            }
            HttpSession session = request.getSession(true);

            if ("admin".equalsIgnoreCase(role.trim())) {
                EmployeeDAO empDAO = new EmployeeDAO();
                Employee emp = empDAO.authenticate(email, password);

                if (emp != null) {
                    session.setAttribute("admin", emp);
                    session.setAttribute("employee", emp);
                    session.setAttribute("userRole", emp.getRole()); // "ADMIN" atau "STAFF"
                    session.setAttribute("userName", emp.getEmployeeName());
                    session.setAttribute("userEmail", emp.getEmail());
                    response.sendRedirect(request.getContextPath() + "/admin/dashboard.jsp");
                } else {
                    request.setAttribute("tab", "admin");
                    request.setAttribute("email", email);
                    request.setAttribute("error", "Invalid administrator credentials. Please check your email and password.");
                    request.getRequestDispatcher("/login.jsp").forward(request, response);
                }

            } else {
                CustomerDAO custDAO = new CustomerDAO();
                if (!custDAO.emailExists(email)) {
                    request.setAttribute("tab", "customer");
                    request.setAttribute("email", email);
                    request.setAttribute("error", "Account not found. Please register an account before logging in.");
                    request.getRequestDispatcher("/login.jsp").forward(request, response);
                    return;
                }

                Customer customer = custDAO.authenticate(email, password);
                if (customer != null) {
                    session.setAttribute("customer", customer);
                    session.setAttribute("userRole", "CUSTOMER");
                    session.setAttribute("userName", customer.getName());
                    session.setAttribute("userEmail", customer.getEmail());
                    response.sendRedirect(request.getContextPath() + "/customer/dashboard.jsp");
                } else {
                    request.setAttribute("tab", "customer");
                    request.setAttribute("email", email);
                    request.setAttribute("error", "Invalid email or password. Please try again.");
                    request.getRequestDispatcher("/login.jsp").forward(request, response);
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("tab", role);
            request.setAttribute("email", email);
            request.setAttribute("error", "Database connection error: " + e.getMessage());
            request.getRequestDispatcher("/login.jsp").forward(request, response);
        }
    }
}