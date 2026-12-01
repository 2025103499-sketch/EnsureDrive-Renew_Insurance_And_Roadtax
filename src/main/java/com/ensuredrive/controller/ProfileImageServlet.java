package com.ensuredrive.controller;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Paths;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet("/ProfileImageServlet")
public class ProfileImageServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    public static File getPersistentProfileDir() {
        String userHome = System.getProperty("user.home");
        File dir = new File(userHome + File.separator + "EnsureDriveUploads" + File.separator + "profiles");
        if (!dir.exists()) {
            dir.mkdirs();
        }
        return dir;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String fileParam = request.getParameter("file");
        if (fileParam == null || fileParam.trim().isEmpty()) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        String safeFileName = Paths.get(fileParam.trim()).getFileName().toString();
        File targetFile = new File(getPersistentProfileDir(), safeFileName);

        if (!targetFile.exists() || !targetFile.isFile()) {
            String webappPath = getServletContext().getRealPath("/uploads/profiles");
            if (webappPath != null) {
                File fallbackFile = new File(webappPath, safeFileName);
                if (fallbackFile.exists() && fallbackFile.isFile()) {
                    targetFile = fallbackFile;
                }
            }
        }

        if (!targetFile.exists() || !targetFile.isFile()) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        String mimeType = getServletContext().getMimeType(targetFile.getName());
        if (mimeType == null) {
            mimeType = "image/jpeg";
        }

        response.setContentType(mimeType);
        response.setContentLengthLong(targetFile.length());
        response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
        Files.copy(targetFile.toPath(), response.getOutputStream());
    }
}