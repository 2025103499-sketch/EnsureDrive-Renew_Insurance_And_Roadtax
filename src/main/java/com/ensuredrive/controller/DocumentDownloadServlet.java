package com.ensuredrive.controller;

import java.io.IOException;
import java.io.OutputStream;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.model.Customer;
import com.ensuredrive.util.DBConnection;

@WebServlet("/DocumentDownloadServlet")
public class DocumentDownloadServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private String sanitizeBaseName(String raw) {
        if (raw == null) return "";
        String cleaned = raw.trim();
        if (cleaned.isEmpty() || cleaned.indexOf('\0') >= 0) return "";
        int slashIdx = Math.max(cleaned.lastIndexOf('/'), cleaned.lastIndexOf('\\'));
        String base = (slashIdx >= 0) ? cleaned.substring(slashIdx + 1).trim() : cleaned;
        if (base.isEmpty() || ".".equals(base) || "..".equals(base) || "#pickup-info".equalsIgnoreCase(base)) {
            return "";
        }
        for (int i = 0; i < base.length(); i++) {
            if (base.charAt(i) < 32) return "";
        }
        return base;
    }

    private Map<String, String> getColumnTypes(Connection conn, String tableName) {
        Map<String, String> cols = new HashMap<>();
        String sql = "SELECT column_name, data_type FROM information_schema.columns " +
                     "WHERE table_schema = current_schema() AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    String type = rs.getString(2);
                    cols.put(rs.getString(1).toUpperCase(Locale.US),
                             type != null ? type.toLowerCase(Locale.US) : "");
                }
            }
        } catch (SQLException e) {
            System.err.println("[DocumentDownloadServlet] Unable to read metadata for " + tableName + ": " + e.getMessage());
        }
        return cols;
    }

    private String firstExisting(Set<String> cols, String... candidates) {
        for (String c : candidates) {
            if (cols.contains(c)) return c;
        }
        return null;
    }

    private void bindParams(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object p = params.get(i);
            if (p instanceof Integer) {
                ps.setInt(i + 1, (Integer) p);
            } else {
                ps.setString(i + 1, p != null ? p.toString() : "");
            }
        }
    }

    private boolean isInlineSafe(String fileName) {
        String low = fileName.toLowerCase(Locale.US);
        return low.endsWith(".pdf")
                || low.endsWith(".png")
                || low.endsWith(".jpg")
                || low.endsWith(".jpeg")
                || low.endsWith(".webp")
                || low.endsWith(".gif");
    }

    private boolean isActiveWebFile(String fileName) {
        String low = fileName.toLowerCase(Locale.US);
        return low.endsWith(".html")
                || low.endsWith(".htm")
                || low.endsWith(".xhtml")
                || low.endsWith(".svg")
                || low.endsWith(".xml")
                || low.endsWith(".js")
                || low.endsWith(".mjs")
                || low.endsWith(".css")
                || low.endsWith(".jsp");
    }

    private String resolveContentType(String fileName) {
        if (isActiveWebFile(fileName)) {
            return "application/octet-stream";
        }
        String low = fileName.toLowerCase(Locale.US);
        if (low.endsWith(".pdf")) return "application/pdf";
        if (low.endsWith(".png")) return "image/png";
        if (low.endsWith(".jpg") || low.endsWith(".jpeg")) return "image/jpeg";
        if (low.endsWith(".webp")) return "image/webp";
        if (low.endsWith(".gif")) return "image/gif";
        if (low.endsWith(".doc")) return "application/msword";
        if (low.endsWith(".docx")) return "application/vnd.openxmlformats-officedocument.wordprocessingml.document";

        String detected = getServletContext().getMimeType(fileName);
        return (detected != null && !detected.trim().isEmpty()) ? detected : "application/octet-stream";
    }

    private String buildContentDisposition(String disposition, String rawName) {
        String cleaned = (rawName == null ? "document" : rawName.trim());
        cleaned = cleaned.replaceAll("[\\r\\n\\t\\x00-\\x1F\\x7F\"\\\\;/]+", "_").trim();
        if (cleaned.isEmpty() || ".".equals(cleaned) || "..".equals(cleaned)) {
            cleaned = "document";
        }

        StringBuilder asciiBuilder = new StringBuilder(cleaned.length());
        for (int i = 0; i < cleaned.length(); i++) {
            char ch = cleaned.charAt(i);
            asciiBuilder.append((ch >= 32 && ch <= 126) ? ch : '_');
        }
        String asciiFallback = asciiBuilder.toString();
        String utf8Encoded = URLEncoder.encode(cleaned, StandardCharsets.UTF_8).replace("+", "%20");
        return disposition + "; filename=\"" + asciiFallback + "\"; filename*=UTF-8''" + utf8Encoded;
    }

    private void applySecurityHeaders(HttpServletResponse response) {
        response.setHeader("X-Content-Type-Options", "nosniff");
        response.setHeader("Cache-Control", "private, no-store, max-age=0");
        response.setHeader("Pragma", "no-cache");
    }

    private Path findSafeFileOnDisk(String baseName) {
        if (baseName == null || baseName.isEmpty()) return null;

        List<Path> baseDirs = new ArrayList<>();
        baseDirs.add(Paths.get(System.getProperty("user.home"), "ensuredrive_uploads", "documents"));
        baseDirs.add(Paths.get(System.getProperty("user.home"), "ensuredrive_uploads", "renewals"));
        baseDirs.add(Paths.get(System.getProperty("java.io.tmpdir"), "ensuredrive_uploads"));

        String[] webDirs = {"/uploads/documents", "/uploads/renewals"};
        for (String wd : webDirs) {
            String realWebPath = getServletContext().getRealPath(wd);
            if (realWebPath != null && !realWebPath.trim().isEmpty()) {
                baseDirs.add(Paths.get(realWebPath));
            }
        }

        for (Path baseDir : baseDirs) {
            try {
                if (!Files.exists(baseDir) || !Files.isDirectory(baseDir)) continue;
                Path realBase = baseDir.toRealPath();
                Path candidate = baseDir.resolve(baseName).normalize();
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

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        HttpSession session = request.getSession(false);
        if (session == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        boolean isStaff = (session.getAttribute("admin") != null || session.getAttribute("employee") != null);
        Customer customer = (!isStaff && session.getAttribute("customer") instanceof Customer)
                ? (Customer) session.getAttribute("customer")
                : null;

        if (!isStaff && customer == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp");
            return;
        }

        String safeFileName = sanitizeBaseName(request.getParameter("file"));
        if (safeFileName.isEmpty()) {
            response.sendError(HttpServletResponse.SC_BAD_REQUEST, "Invalid or missing file parameter.");
            return;
        }

        String mode = request.getParameter("mode");
        boolean wantsView = "view".equalsIgnoreCase(mode);

        boolean dbRecordFound = false;
        byte[] dbFileBytes = null;
        String downloadFileName = safeFileName;
        String dbStoredPathBase = "";

        // 1. Cari rekod dalam DOCUMENT dengan penguatkuasaan pemilikan (pelanggan hanya boleh akses fail sendiri)
        try (Connection conn = DBConnection.getConnection()) {
            Map<String, String> docTypes = getColumnTypes(conn, "DOCUMENT");
            Set<String> docCols = docTypes.keySet();
            Set<String> renCols = getColumnTypes(conn, "RENEWAL").keySet();
            Set<String> vehCols = getColumnTypes(conn, "VEHICLE").keySet();

            if (!docCols.isEmpty()) {
                String pathCol = firstExisting(docCols, "FILE_PATH", "DOCUMENT_PATH", "FILE_URL", "DOCUMENT_URL");
                String nameCol = firstExisting(docCols, "FILE_NAME", "ORIGINAL_NAME", "DOCUMENT_NAME");
                boolean hasFileData = docCols.contains("FILE_DATA") && docTypes.get("FILE_DATA").contains("bytea");

                if (pathCol == null && nameCol == null) {
                    if (!isStaff) {
                        response.sendError(HttpServletResponse.SC_NOT_FOUND, "Requested document was not found.");
                        return;
                    }
                } else {
                    boolean hasDocCustId = docCols.contains("CUSTOMER_ID");
                    boolean hasDocRenId  = docCols.contains("RENEWAL_ID") && renCols.contains("RENEWAL_ID");
                    boolean hasDocVehId  = docCols.contains("VEHICLE_ID") && vehCols.contains("VEHICLE_ID");
                    boolean hasRenCustId = hasDocRenId && renCols.contains("CUSTOMER_ID");
                    boolean hasVehCustId = hasDocVehId && vehCols.contains("CUSTOMER_ID");

                    List<String> ownerClauses = new ArrayList<>();
                    if (!isStaff) {
                        if (hasDocCustId) ownerClauses.add("d.CUSTOMER_ID = ?");
                        if (hasRenCustId) ownerClauses.add("r.CUSTOMER_ID = ?");
                        if (hasVehCustId) ownerClauses.add("v.CUSTOMER_ID = ?");
                        if (ownerClauses.isEmpty()) {
                            response.sendError(HttpServletResponse.SC_FORBIDDEN, "Access denied.");
                            return;
                        }
                    }

                    String selectName = (nameCol != null) ? "d." + nameCol : "NULL";
                    String selectPath = (pathCol != null) ? "d." + pathCol : "NULL";
                    String selectData = hasFileData ? "d.FILE_DATA" : "NULL";

                    StringBuilder sql = new StringBuilder();
                    sql.append("SELECT ").append(selectName).append(" AS DOC_NAME, ")
                       .append(selectPath).append(" AS DOC_PATH, ")
                       .append(selectData).append(" AS DOC_BYTES ")
                       .append("FROM DOCUMENT d ");
                    if (!isStaff && hasRenCustId) {
                        sql.append("LEFT JOIN RENEWAL r ON d.RENEWAL_ID = r.RENEWAL_ID ");
                    }
                    if (!isStaff && hasVehCustId) {
                        sql.append("LEFT JOIN VEHICLE v ON d.VEHICLE_ID = v.VEHICLE_ID ");
                    }

                    List<String> matchClauses = new ArrayList<>();
                    List<Object> params = new ArrayList<>();
                    String slashName = "/" + safeFileName;
                    String pathMatchExpr = null;

                    if (pathCol != null) {
                        String normPath = "REPLACE(COALESCE(d." + pathCol + ", ''), CHR(92), '/')";
                        pathMatchExpr = "(LOWER(COALESCE(d." + pathCol + ", '')) = LOWER(?) OR LOWER(RIGHT(" + normPath + ", ?)) = LOWER(?))";
                        matchClauses.add(pathMatchExpr);
                        params.add(safeFileName);
                        params.add(Integer.valueOf(slashName.length()));
                        params.add(slashName);
                    }
                    if (nameCol != null) {
                        matchClauses.add("LOWER(COALESCE(d." + nameCol + ", '')) = LOWER(?)");
                        params.add(safeFileName);
                    }

                    sql.append("WHERE (").append(String.join(" OR ", matchClauses)).append(") ");

                    if (!isStaff) {
                        sql.append("AND (").append(String.join(" OR ", ownerClauses)).append(") ");
                        for (int i = 0; i < ownerClauses.size(); i++) {
                            params.add(Integer.valueOf(customer.getCustomerId()));
                        }
                    }

                    List<String> orderTerms = new ArrayList<>();
                    if (pathMatchExpr != null) {
                        orderTerms.add("CASE WHEN " + pathMatchExpr + " THEN 0 ELSE 1 END");
                        params.add(safeFileName);
                        params.add(Integer.valueOf(slashName.length()));
                        params.add(slashName);
                    }
                    if (hasFileData) {
                        orderTerms.add("CASE WHEN d.FILE_DATA IS NOT NULL THEN 0 ELSE 1 END");
                    }
                    if (docCols.contains("DOCUMENT_ID")) {
                        orderTerms.add("d.DOCUMENT_ID DESC");
                    }
                    if (!orderTerms.isEmpty()) {
                        sql.append("ORDER BY ").append(String.join(", ", orderTerms)).append(" ");
                    }
                    sql.append("LIMIT 1");

                    try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                        bindParams(ps, params);
                        try (ResultSet rs = ps.executeQuery()) {
                            if (rs.next()) {
                                dbRecordFound = true;
                                String origName = rs.getString("DOC_NAME");
                                String storedPath = rs.getString("DOC_PATH");
                                if (hasFileData) {
                                    dbFileBytes = rs.getBytes("DOC_BYTES");
                                }
                                if (origName != null && !origName.trim().isEmpty()) {
                                    downloadFileName = origName.trim();
                                }
                                dbStoredPathBase = sanitizeBaseName(storedPath);
                            }
                        }
                    }
                }
            }
        } catch (SQLException e) {
            System.err.println("[DocumentDownloadServlet] Database error: " + e.getMessage());
            response.sendError(HttpServletResponse.SC_INTERNAL_SERVER_ERROR, "Unable to retrieve document.");
            return;
        }

        // Fail-closed: pelanggan tidak dibenarkan mengakses fail di luar rekod miliknya
        if (!isStaff && !dbRecordFound) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND, "Requested document was not found.");
            return;
        }

        if (dbFileBytes != null && dbFileBytes.length > 0) {
            String effectiveName = (!downloadFileName.isEmpty()) ? downloadFileName : safeFileName;
            String disposition = (wantsView && isInlineSafe(effectiveName)) ? "inline" : "attachment";
            applySecurityHeaders(response);
            response.setContentType(resolveContentType(effectiveName));
            response.setContentLength(dbFileBytes.length);
            response.setHeader("Content-Disposition", buildContentDisposition(disposition, effectiveName));

            try (OutputStream out = response.getOutputStream()) {
                out.write(dbFileBytes);
                out.flush();
            }
            return;
        }

        // 2. Sandaran (Fallback) cakera tempatan — hanya jika disahkan pemilik (pelanggan) atau kakitangan
        Path targetFile = findSafeFileOnDisk(dbStoredPathBase);
        if (targetFile == null && !safeFileName.equals(dbStoredPathBase)) {
            targetFile = findSafeFileOnDisk(safeFileName);
        }

        if (targetFile == null) {
            response.sendError(HttpServletResponse.SC_NOT_FOUND, "Requested document was not found on server.");
            return;
        }

        String effectiveName = (!downloadFileName.isEmpty()) ? downloadFileName : targetFile.getFileName().toString();
        String disposition = (wantsView && isInlineSafe(effectiveName)) ? "inline" : "attachment";
        applySecurityHeaders(response);
        response.setContentType(resolveContentType(effectiveName));
        response.setContentLengthLong(Files.size(targetFile));
        response.setHeader("Content-Disposition", buildContentDisposition(disposition, effectiveName));

        try (OutputStream out = response.getOutputStream()) {
            Files.copy(targetFile, out);
        }
    }
}