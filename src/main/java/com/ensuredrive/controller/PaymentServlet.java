package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.SQLException;
import java.time.LocalDate;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.dao.PaymentDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.model.Renewal;

@WebServlet("/PaymentServlet")
public class PaymentServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        if (session == null || session.getAttribute("customer") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
            return;
        }

        Customer customer = (Customer) session.getAttribute("customer");
        String renewalIdStr = request.getParameter("renewalId");
        String rawMethod    = request.getParameter("selectedPaymentMethod");

        if (renewalIdStr == null || renewalIdStr.trim().isEmpty()) {
            request.setAttribute("paymentError", "Invalid renewal application reference.");
            request.getRequestDispatcher("/customer/payment.jsp").forward(request, response);
            return;
        }

        try {
            int renewalId = Integer.parseInt(renewalIdStr.trim());
            PaymentDAO paymentDAO = new PaymentDAO();
            Renewal targetRenewal = paymentDAO.getPayableRenewal(customer.getCustomerId(), renewalId);

            if (targetRenewal == null) {
                request.setAttribute("paymentError", "This renewal application is no longer pending payment.");
                request.getRequestDispatcher("/customer/payment.jsp").forward(request, response);
                return;
            }

            // Format nama kaedah pembayaran
            String formattedMethod = "Online Banking (FPX)";
            if ("card".equalsIgnoreCase(rawMethod)) {
                formattedMethod = "Debit / Credit Card";
            } else if ("atome".equalsIgnoreCase(rawMethod)) {
                formattedMethod = "Atome (BNPL)";
            } else if ("spaylater".equalsIgnoreCase(rawMethod)) {
                formattedMethod = "SPayLater (BNPL)";
            }

            double amount = targetRenewal.getPricePerYear();
            boolean success = paymentDAO.processPayment(renewalId, customer.getCustomerId(), amount, formattedMethod);

            if (success) {
                String formattedRenId = String.format("REN-%03d", renewalId);
                request.setAttribute("paymentPaid", true);
                request.setAttribute("receiptRef", "ENS-" + formattedRenId);
                request.setAttribute("receiptCompany", targetRenewal.getInsuranceType());
                request.setAttribute("receiptPlan", targetRenewal.getCoverageType());
                request.setAttribute("receiptAmount", amount);
                request.setAttribute("receiptMethod", formattedMethod);
                request.setAttribute("receiptPlate", targetRenewal.getPlateNumber());
                request.setAttribute("receiptDate", LocalDate.now().toString());
                request.getRequestDispatcher("/customer/payment.jsp").forward(request, response);
            } else {
                request.setAttribute("paymentError", "Payment could not be processed. Please try again.");
                request.getRequestDispatcher("/customer/payment.jsp").forward(request, response);
            }

        } catch (NumberFormatException e) {
            request.setAttribute("paymentError", "Invalid renewal ID format.");
            request.getRequestDispatcher("/customer/payment.jsp").forward(request, response);
        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("paymentError", "Database error: " + e.getMessage());
            request.getRequestDispatcher("/customer/payment.jsp").forward(request, response);
        }
    }
}