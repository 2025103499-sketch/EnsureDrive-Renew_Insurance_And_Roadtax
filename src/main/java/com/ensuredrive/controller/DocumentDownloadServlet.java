package com.ensuredrive.controller;

import java.io.IOException;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.util.DBConnection;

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
        String disposition = "view".equalsIgnoreCase(mode) ? "inline" : "attachment";

        // 1. UTAMA: Cari dan baca fail terus daripada pangkalan data PostgreSQL (lajur FILE_DATA BYTEA)
        byte[] dbFileBytes = null;
        String downloadFileName = safeFileName;

        String sql = "SELECT FILE_NAME, FILE_DATA FROM DOCUMENT " +
                     "WHERE (FILE_PATH = ? OR FILE_NAME = ?) AND FILE_DATA IS NOT NULL " +
                     "ORDER BY DOCUMENT_ID DESC LIMIT 1";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, safeFileName);
            ps.setString(2, safeFileName);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    dbFileBytes = rs.getBytes("FILE_DATA");
                    String originalName = rs.getString("FILE_NAME");
                    if (originalName != null && !originalName.trim().isEmpty()) {
                        downloadFileName = originalName.trim().replaceAll("\"", "_");
                    }
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }

        if (dbFileBytes != null && dbFileBytes.length > 0) {
            String contentType = resolveContentType(downloadFileName);
            response.setContentType(contentType);
            response.setContentLength(dbFileBytes.length);
            response.setHeader("Content-Disposition", disposition + "; filename=\"" + downloadFileName + "\"");

            try (OutputStream out = response.getOutputStream()) {
                out.write(dbFileBytes);
                out.flush();
            }
            return;
        }

        // 2. SANDARAN (FALLBACK): Semak lokasi folder tempatan jika fail tidak disimpan dalam DB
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

        String contentType = resolveContentType(safeFileName);
        response.setContentType(contentType);
        response.setContentLengthLong(Files.size(targetFile));
        response.setHeader("Content-Disposition", disposition + "; filename=\"" + safeFileName + "\"");

        try (OutputStream out = response.getOutputStream()) {
            Files.copy(targetFile, out);
        }
    }

    private String resolveContentType(String fileName) {
        String contentType = getServletContext().getMimeType(fileName);
        if (contentType == null) {
            String low = fileName.toLowerCase();
            if (low.endsWith(".pdf")) contentType = "application/pdf";
            else if (low.endsWith(".png")) contentType = "image/png";
            else if (low.endsWith(".jpg") || low.endsWith(".jpeg")) contentType = "image/jpeg";
            else contentType = "application/octet-stream";
        }
        return contentType;
    }
}