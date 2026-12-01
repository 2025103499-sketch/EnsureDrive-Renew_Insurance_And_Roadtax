package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import com.ensuredrive.dao.CustomerDAO;

@WebServlet("/ForgotPasswordServlet")
public class ForgotPasswordServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        String action = request.getParameter("action");
        String email  = request.getParameter("email");

        CustomerDAO customerDAO = new CustomerDAO();

        try {
            if ("verifyEmail".equals(action)) {
                if (email == null || email.trim().isEmpty()) {
                    request.setAttribute("step", "email");
                    request.setAttribute("emailError", "Please enter your email address.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                if (!customerDAO.emailExists(email)) {
                    request.setAttribute("step", "email");
                    request.setAttribute("email", email.trim());
                    request.setAttribute("emailError", "Email address not found. Please check your email or register a new account.");
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                request.setAttribute("step", "sent");
                request.setAttribute("email", email.trim());
                request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);

            } else if ("openReset".equals(action)) {
                request.setAttribute("step", "reset");
                request.setAttribute("email", email != null ? email.trim() : "");
                request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);

            } else if ("resetPassword".equals(action)) {
                String newPw     = request.getParameter("newPassword");
                String confirmPw = request.getParameter("confirmPassword");

                List<String> pwErrors = new ArrayList<>();
                if (newPw == null || newPw.length() < 8) {
                    pwErrors.add("At least 8 characters");
                }
                if (newPw == null || !newPw.matches(".*[A-Z].*")) {
                    pwErrors.add("At least one uppercase letter");
                }
                if (newPw == null || !newPw.matches(".*[0-9].*")) {
                    pwErrors.add("At least one number");
                }
                if (newPw == null || confirmPw == null || !newPw.equals(confirmPw)) {
                    pwErrors.add("Passwords do not match");
                }

                if (!pwErrors.isEmpty()) {
                    request.setAttribute("step", "reset");
                    request.setAttribute("email", email);
                    request.setAttribute("pwErrors", pwErrors);
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                    return;
                }

                boolean updated = customerDAO.updatePassword(email, newPw);
                if (updated) {
                    request.setAttribute("step", "done");
                    request.setAttribute("email", email);
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                } else {
                    pwErrors.add("Unable to reset password. Account email not found.");
                    request.setAttribute("step", "reset");
                    request.setAttribute("email", email);
                    request.setAttribute("pwErrors", pwErrors);
                    request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
                }
            }

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("step", "email");
            request.setAttribute("email", email);
            request.setAttribute("emailError", "Database error: " + e.getMessage());
            request.getRequestDispatcher("/forgot-password.jsp").forward(request, response);
        }
    }
}