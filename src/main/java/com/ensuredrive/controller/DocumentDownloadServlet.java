package com.ensuredrive.controller;

import java.io.IOException;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

@WebServlet("/DocumentDownloadServlet")
public class DocumentDownloadServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null || (session.getAttribute("customer") == null
                && session.getAttribute("admin") == null
                && session.getAttribute("employee") == null)) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String fileParam = request.getParameter("file");
        if (fileParam == null || fileParam.trim().isEmpty()) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Missing file parameter.");
            return;
        }

        String safeFileName = Paths.get(fileParam.trim()).getFileName().toString();
        String mode = request.getParameter("mode"); // "view" untuk pratonton, selain itu muat turun

        // Semak semua lokasi folder simpanan yang sah
        Path[] candidates = new Path[] {
            Paths.get(System.getProperty("user.home"), "ensuredrive_uploads", "documents", safeFileName),
            Paths.get(System.getProperty("user.home"), "ensuredrive_uploads", "renewals", safeFileName),
            Paths.get(System.getProperty("java.io.tmpdir"), "ensuredrive_uploads", safeFileName)
        };

        Path targetFile = null;
        for (Path p : candidates) {
            if (Files.exists(p) && Files.isRegularFile(p)) {
                targetFile = p;
                break;
            }
        }

        if (targetFile == null) {
            String[] webDirs = {"/uploads/documents", "/uploads/renewals"};
            for (String wd : webDirs) {
                String realWebPath = getServletContext().getRealPath(wd);
                if (realWebPath != null) {
                    Path p = Paths.get(realWebPath, safeFileName);
                    if (Files.exists(p) && Files.isRegularFile(p)) {
                        targetFile = p;
                        break;
                    }
                }
            }
        }

        if (targetFile == null) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND, "Requested document was not found on server.");
            return;
        }

        String contentType = getServletContext().getMimeType(safeFileName);
        if (contentType == null) {
            String low = safeFileName.toLowerCase();
            if (low.endsWith(".pdf")) contentType = "application/pdf";
            else if (low.endsWith(".png")) contentType = "image/png";
            else if (low.endsWith(".jpg") || low.endsWith(".jpeg")) contentType = "image/jpeg";
            else contentType = "application/octet-stream";
        }

        String disposition = "view".equalsIgnoreCase(mode) ? "inline" : "attachment";
        response.setContentType(contentType);
        response.setContentLengthLong(Files.size(targetFile));
        response.setHeader("Content-Disposition", disposition + "; filename=\"" + safeFileName + "\"");

        try (OutputStream out = response.getOutputStream()) {
            Files.copy(targetFile, out);
        }
    }
}