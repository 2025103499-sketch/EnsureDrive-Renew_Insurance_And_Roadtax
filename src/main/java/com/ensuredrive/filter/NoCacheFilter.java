package com.ensuredrive.filter;

import java.io.IOException;
import jakarta.servlet.Filter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.ServletRequest;
import jakarta.servlet.ServletResponse;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebFilter(urlPatterns = {"/customer/*", "/admin/*"})
public class NoCacheFilter implements Filter {

    @Override
    public void doFilter(ServletRequest req, ServletResponse res, FilterChain chain)
            throws IOException, ServletException {

        HttpServletRequest request = (HttpServletRequest) req;
        HttpServletResponse response = (HttpServletResponse) res;

        // 1. Halang browser (Chrome/Safari/Edge) daripada simpan halaman dalam cache / bfcache
        response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate, private");
        response.setHeader("Pragma", "no-cache");
        response.setDateHeader("Expires", 0);

        // 2. Semak sama ada sesi masih aktif
        String uri = request.getRequestURI();
        String ctx = request.getContextPath();
        HttpSession session = request.getSession(false);

        boolean isCustomerPath = uri.startsWith(ctx + "/customer/");
        boolean isAdminPath = uri.startsWith(ctx + "/admin/");

        if (isCustomerPath) {
            if (session == null || session.getAttribute("customer") == null) {
                response.sendRedirect(ctx + "/login.jsp?tab=customer&error=session_expired");
                return;
            }
        } else if (isAdminPath) {
            if (session == null || (session.getAttribute("admin") == null && session.getAttribute("employee") == null)) {
                response.sendRedirect(ctx + "/login.jsp?tab=admin&error=session_expired");
                return;
            }
        }

        chain.doFilter(req, res);
    }
}