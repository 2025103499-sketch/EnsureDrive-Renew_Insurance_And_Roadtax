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

import com.ensuredrive.dao.AdminDAO;

@WebServlet("/AdminNotificationServlet")
public class AdminNotificationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        if (session == null || (session.getAttribute("employee") == null && session.getAttribute("admin") == null)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
            return;
        }

        String action = request.getParameter("action");
        String idsParam = request.getParameter("ids");
        List<Integer> ids = new ArrayList<>();

        if (idsParam != null && !idsParam.trim().isEmpty()) {
            String[] parts = idsParam.split(",");
            for (String p : parts) {
                try {
                    int val = Integer.parseInt(p.trim());
                    if (val > 0) ids.add(val);
                } catch (NumberFormatException ignored) {}
            }
        }

        AdminDAO adminDAO = new AdminDAO();
        try {
            if ("markRead".equalsIgnoreCase(action) && !ids.isEmpty()) {
                adminDAO.markAdminNotificationsRead(ids);
            } else if ("delete".equalsIgnoreCase(action) && !ids.isEmpty()) {
                adminDAO.deleteAdminNotifications(ids);
            }
        } catch (SQLException e) {
            e.printStackTrace();
            session.setAttribute("adminFlashError", "Database error: " + e.getMessage());
        }

        response.sendRedirect(request.getContextPath() + "/admin/notification.jsp");
    }
}