package com.ensuredrive.controller;

import java.io.File;
import java.io.IOException;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.model.Customer;
import com.ensuredrive.util.DBConnection;

@WebServlet("/ProfileImageServlet")
public class ProfileImageServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static volatile Boolean hasImageDataCol = null;

    public static void setHasImageDataCol(boolean exists) {
        hasImageDataCol = Boolean.valueOf(exists);
    }

    public static File getPersistentProfileDir() {
        String userHome = System.getProperty("user.home");
        File dir = new File(userHome + File.separator + "EnsureDriveUploads" + File.separator + "profiles");
        if (!dir.exists()) {
            dir.mkdirs();
        }
        return dir;
    }

    private boolean checkHasImageDataColumn(Connection conn) {
        Boolean cached = hasImageDataCol;
        if (cached != null) return cached.booleanValue();

        String sql = "SELECT 1 FROM information_schema.columns " +
                     "WHERE table_schema = current_schema() " +
                     "AND LOWER(table_name) = 'customer' AND LOWER(column_name) = 'profile_image_data'";
        try (PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            boolean exists = rs.next();
            hasImageDataCol = Boolean.valueOf(exists);
            return exists;
        } catch (SQLException e) {
            System.err.println("[ProfileImageServlet] Metadata check failed: " + e.getMessage());
            return false;
        }
    }

    private boolean isEtagMatch(String ifNoneMatchHeader, String etag) {
        if (ifNoneMatchHeader == null || ifNoneMatchHeader.trim().isEmpty()) return false;
        String[] tokens = ifNoneMatchHeader.split(",");
        for (String tok : tokens) {
            String trimmed = tok.trim();
            if ("*".equals(trimmed) || etag.equals(trimmed) || ("W/" + etag).equals(trimmed)) {
                return true;
            }
        }
        return false;
    }

    private String resolveContentType(String fileName) {
        String low = fileName.toLowerCase(Locale.US);
        if (low.endsWith(".png")) return "image/png";
        if (low.endsWith(".jpg") || low.endsWith(".jpeg")) return "image/jpeg";
        String detected = getServletContext().getMimeType(fileName);
        return (detected != null && detected.startsWith("image/")) ? detected : "image/jpeg";
    }

    private Path findSafeFileOnDisk(String safeFileName) {
        List<Path> baseDirs = new ArrayList<>();
        baseDirs.add(getPersistentProfileDir().toPath());
        String webappPath = getServletContext().getRealPath("/uploads/profiles");
        if (webappPath != null && !webappPath.trim().isEmpty()) {
            baseDirs.add(new File(webappPath).toPath());
        }

        for (Path baseDir : baseDirs) {
            try {
                if (!Files.exists(baseDir) || !Files.isDirectory(baseDir)) continue;
                Path realBase = baseDir.toRealPath();
                Path candidate = baseDir.resolve(safeFileName).normalize();
                if (!Files.exists(candidate) || !Files.isRegularFile(candidate) || Files.isSymbolicLink(candidate)) {
                    continue;
                }
                Path realTarget = candidate.toRealPath();
                if (realTarget.startsWith(realBase)) {
                    return realTarget;
                }
            } catch (IOException ignored) {}
        }
        return null;
    }

    private void applyCacheHeaders(HttpServletResponse response, String etag, boolean isImmutable) {
        response.setHeader("X-Content-Type-Options", "nosniff");
        response.setHeader("ETag", etag);
        if (isImmutable) {
            // Nama fail mengandungi timestamp unik — selamat di-cache lama oleh pelayar
            response.setHeader("Cache-Control", "private, max-age=604800, immutable");
        } else {
            response.setHeader("Cache-Control", "private, max-age=3600");
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendError(HttpServletResponse.SC_UNAUTHORIZED);
            return;
        }

        boolean isStaff = (session.getAttribute("admin") != null || session.getAttribute("employee") != null);
        Customer customer = (!isStaff && session.getAttribute("customer") instanceof Customer)
                ? (Customer) session.getAttribute("customer")
                : null;

        if (!isStaff && customer == null) {
            response.sendError(HttpServletResponse.SC_UNAUTHORIZED);
            return;
        }

        String fileParam = request.getParameter("file");
        if (fileParam == null || fileParam.trim().isEmpty()) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        String safeFileName = fileParam.trim();
        if (safeFileName.contains("..") || !safeFileName.matches("(?i)^[a-zA-Z0-9._-]+\\.(jpg|jpeg|png)$")) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST);
            return;
        }

        boolean isTimestampedCustFile = safeFileName.matches("(?i)^CUST_\\d+_\\d+\\.(jpg|jpeg|png)$");
        if (!isStaff && isTimestampedCustFile) {
            int firstUs = safeFileName.indexOf('_');
            int secondUs = safeFileName.indexOf('_', firstUs + 1);
            String ownerId = safeFileName.substring(firstUs + 1, secondUs);
            if (!String.valueOf(customer.getCustomerId()).equals(ownerId)) {
                response.sendError(HttpServletResponse.SC_FORBIDDEN);
                return;
            }
        }

        String etag = "\"" + safeFileName + "\"";
        // Terus balas 304 Not Modified tanpa menyentuh pangkalan data jika pelayar sudah mempunyai cache
        if (isTimestampedCustFile && isEtagMatch(request.getHeader("If-None-Match"), etag)) {
            applyCacheHeaders(response, etag, true);
            response.setStatus(HttpServletResponse.SC_NOT_MODIFIED);
            return;
        }

        byte[] dbBytes = null;
        boolean ownerMatchedInDb = isStaff || isTimestampedCustFile;

        try (Connection conn = DBConnection.getConnection()) {
            boolean hasDataCol = checkHasImageDataColumn(conn);
            if (hasDataCol || !ownerMatchedInDb) {
                String dataExpr = hasDataCol ? "PROFILE_IMAGE_DATA" : "NULL";
                String sql = isStaff
                        ? "SELECT " + dataExpr + " AS IMG_BYTES FROM CUSTOMER WHERE PROFILE_IMAGE = ? LIMIT 1"
                        : "SELECT " + dataExpr + " AS IMG_BYTES FROM CUSTOMER WHERE CUSTOMER_ID = ? AND PROFILE_IMAGE = ? LIMIT 1";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    if (isStaff) {
                        ps.setString(1, safeFileName);
                    } else {
                        ps.setInt(1, customer.getCustomerId());
                        ps.setString(2, safeFileName);
                    }
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next()) {
                            ownerMatchedInDb = true;
                            if (hasDataCol) {
                                dbBytes = rs.getBytes("IMG_BYTES");
                            }
                        }
                    }
                }
            }
        } catch (SQLException e) {
            System.err.println("[ProfileImageServlet] DB read failed for " + safeFileName + ": " + e.getMessage());
        }

        if (!ownerMatchedInDb) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        // 1. Utamakan bytes dari PostgreSQL (kekal selamat pada Heroku dyno restart)
        if (dbBytes != null && dbBytes.length > 0) {
            applyCacheHeaders(response, etag, isTimestampedCustFile);
            response.setContentType(resolveContentType(safeFileName));
            response.setContentLength(dbBytes.length);
            try (OutputStream out = response.getOutputStream()) {
                out.write(dbBytes);
            }
            return;
        }

        // 2. Sandaran (fallback) untuk fail lama pada cakera tempatan
        Path targetFile = findSafeFileOnDisk(safeFileName);
        if (targetFile == null) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND);
            return;
        }

        applyCacheHeaders(response, etag, isTimestampedCustFile);
        response.setContentType(resolveContentType(safeFileName));
        response.setContentLengthLong(Files.size(targetFile));
        try (OutputStream out = response.getOutputStream()) {
            Files.copy(targetFile, out);
        }
    }
}