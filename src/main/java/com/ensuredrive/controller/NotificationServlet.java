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
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.dao.NotificationDAO;
import com.ensuredrive.model.Customer;

@WebServlet("/NotificationServlet")
public class NotificationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        if (session == null || session.getAttribute("customer") == null) {
            if ("true".equalsIgnoreCase(request.getParameter("ajax"))) {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
            } else {
                response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
            }
            return;
        }

        Customer customer = (Customer) session.getAttribute("customer");
        String action = request.getParameter("action");
        String isAjax = request.getParameter("ajax");
        List<Integer> ids = parseIds(request.getParameter("ids"));

        NotificationDAO notifDAO = new NotificationDAO();

        try {
            if ("markRead".equalsIgnoreCase(action)) {
                notifDAO.markAsRead(ids, customer.getCustomerId());
                if ("true".equalsIgnoreCase(isAjax)) {
                    response.setStatus(HttpServletResponse.SC_OK);
                    return;
                }
            } else if ("delete".equalsIgnoreCase(action)) {
                notifDAO.deleteNotifications(ids, customer.getCustomerId());
            } else if ("proceedPayment".equalsIgnoreCase(action)) {
                if (!ids.isEmpty()) {
                    notifDAO.markAsRead(ids, customer.getCustomerId());
                }
                session.removeAttribute("paymentRenewalId");
                session.removeAttribute("paymentReceiptActive");
                session.removeAttribute("paymentReceiptRenewalId");
                session.removeAttribute("paymentInvalidReq");
                String renewalIdStr = request.getParameter("renewalId");
                if (renewalIdStr != null && !renewalIdStr.trim().isEmpty()) {
                    try {
                        int renewalId = Integer.parseInt(renewalIdStr.trim());
                        if (renewalId > 0) {
                            session.setAttribute("paymentRenewalId", Integer.valueOf(renewalId));
                        }
                    } catch (NumberFormatException ignored) {}
                }
                response.sendRedirect(request.getContextPath() + "/customer/payment.jsp");
                return;
            } else if ("trackRenewal".equalsIgnoreCase(action)) {
                if (!ids.isEmpty()) {
                    notifDAO.markAsRead(ids, customer.getCustomerId());
                }
                String renewalIdStr = request.getParameter("renewalId");
                if (renewalIdStr != null && !renewalIdStr.trim().isEmpty()) {
                    try {
                        int renewalId = Integer.parseInt(renewalIdStr.trim());
                        if (renewalId > 0) {
                            session.setAttribute("trackerHighlightId", Integer.valueOf(renewalId));
                        }
                    } catch (NumberFormatException ignored) {}
                }
                response.sendRedirect(request.getContextPath() + "/customer/tracker.jsp");
                return;
            }
        } catch (SQLException e) {
            e.printStackTrace();
            if ("true".equalsIgnoreCase(isAjax)) {
                response.setStatus(HttpServletResponse.SC_INTERNAL_SERVER_ERROR);
                return;
            }
        }

        response.sendRedirect(request.getContextPath() + "/customer/notifications.jsp");
    }

    private List<Integer> parseIds(String rawIds) {
        List<Integer> list = new ArrayList<>();
        if (rawIds == null || rawIds.trim().isEmpty()) return list;
        for (String part : rawIds.split(",")) {
            try {
                list.add(Integer.parseInt(part.trim()));
            } catch (NumberFormatException ignored) {}
        }
        return list;
    }
}