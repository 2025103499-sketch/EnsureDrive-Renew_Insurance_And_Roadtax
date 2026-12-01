package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.SQLException;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.dao.AdminDAO;

@WebServlet("/AdminCustomerServlet")
public class AdminCustomerServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        if (session == null || session.getAttribute("admin") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
            return;
        }

        String action = request.getParameter("action");
        String idParam = request.getParameter("customerId");

        if (idParam == null || idParam.trim().isEmpty()) {
            response.sendRedirect(request.getContextPath() + "/admin/customer.jsp");
            return;
        }

        int customerId;
        try {
            customerId = Integer.parseInt(idParam.trim());
        } catch (NumberFormatException e) {
            response.sendRedirect(request.getContextPath() + "/admin/customer.jsp");
            return;
        }

        if ("updateProfile".equalsIgnoreCase(action)) {
            String name     = request.getParameter("name") != null ? request.getParameter("name").trim() : "";
            String phone    = request.getParameter("phone") != null ? request.getParameter("phone").trim() : "";
            String email    = request.getParameter("email") != null ? request.getParameter("email").trim() : "";
            String gender   = request.getParameter("gender") != null ? request.getParameter("gender").trim() : "Male";
            String idNumber = request.getParameter("idNumber") != null ? request.getParameter("idNumber").trim() : "";
            String address  = request.getParameter("address") != null ? request.getParameter("address").trim() : "";

            int age = 30;
            try {
                String ageStr = request.getParameter("age");
                if (ageStr != null && !ageStr.trim().isEmpty()) {
                    age = Integer.parseInt(ageStr.trim());
                }
            } catch (NumberFormatException ignored) {}

            if (name.isEmpty() || email.isEmpty()) {
                session.setAttribute("adminFlashError", "Full Name and Email are required.");
                response.sendRedirect(request.getContextPath() + "/admin/customer-detail.jsp?id=" + customerId);
                return;
            }

            try {
                AdminDAO adminDAO = new AdminDAO();
                boolean ok = adminDAO.updateCustomerProfile(customerId, name, phone, email, gender, age, idNumber, address);
                if (ok) {
                    session.setAttribute("adminFlashSuccess", "Customer record updated successfully.");
                } else {
                    session.setAttribute("adminFlashError", "Unable to update customer record.");
                }
            } catch (SQLException e) {
                e.printStackTrace();
                session.setAttribute("adminFlashError", "Database error: " + e.getMessage());
            }
        }

        response.sendRedirect(request.getContextPath() + "/admin/customer-detail.jsp?id=" + customerId);
    }
}