package com.ensuredrive.controller;

import java.io.IOException;
import java.io.InputStream;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Savepoint;
import java.sql.Statement;
import java.sql.Types;
import java.text.DecimalFormat;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeFormatterBuilder;
import java.time.format.ResolverStyle;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;

import com.ensuredrive.util.DBConnection;
import com.ensuredrive.util.EmailService;
import com.ensuredrive.util.InsuranceCalculator;

@WebServlet("/AdminApplicationServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024 * 2,
    maxFileSize = 1024 * 1024 * 15,
    maxRequestSize = 1024 * 1024 * 50
)
public class AdminApplicationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final long MAX_SINGLE_FILE_BYTES = 15L * 1024L * 1024L;
    private static final double MAX_QUOTE_AMOUNT = 9999999.99;
    private static final int MAX_NOTES_LENGTH = 1000;
    private static final int MAX_INTERNAL_NOTES_LENGTH = 2000;
    private static final Set<String> ALLOWED_EXTENSIONS = new HashSet<>(
            Arrays.asList("pdf", "jpg", "jpeg", "png", "webp", "doc", "docx")
    );

    private static final DateTimeFormatter[] STRICT_DATE_PARSERS = new DateTimeFormatter[] {
        new DateTimeFormatterBuilder().parseCaseInsensitive().appendPattern("uuuu-MM-dd")
                .toFormatter(Locale.ENGLISH).withResolverStyle(ResolverStyle.STRICT),
        new DateTimeFormatterBuilder().parseCaseInsensitive().appendPattern("dd-MMM-uuuu")
                .toFormatter(Locale.ENGLISH).withResolverStyle(ResolverStyle.STRICT),
        new DateTimeFormatterBuilder().parseCaseInsensitive().appendPattern("d-MMM-uuuu")
                .toFormatter(Locale.ENGLISH).withResolverStyle(ResolverStyle.STRICT),
        new DateTimeFormatterBuilder().parseCaseInsensitive().appendPattern("dd/MM/uuuu")
                .toFormatter(Locale.ENGLISH).withResolverStyle(ResolverStyle.STRICT),
        new DateTimeFormatterBuilder().parseCaseInsensitive().appendPattern("d/M/uuuu")
                .toFormatter(Locale.ENGLISH).withResolverStyle(ResolverStyle.STRICT)
    };

    private static volatile boolean schemaInitialized = false;
    private static final Object SCHEMA_LOCK = new Object();

    private static class UploadedDocData {
        String originalName;
        String storedFileName;
        String readableSize;
        byte[] fileBytes;

        UploadedDocData(String originalName, String storedFileName, String readableSize, byte[] fileBytes) {
            this.originalName = originalName;
            this.storedFileName = storedFileName;
            this.readableSize = readableSize;
            this.fileBytes = fileBytes;
        }
    }

    private static class UploadResult {
        List<UploadedDocData> files = new ArrayList<>();
        List<String> rejectedNames = new ArrayList<>();
    }

    private Map<String, String> getColumnTypes(Connection conn, String tableName) {
        Map<String, String> cols = new HashMap<>();
        String sql = "SELECT column_name, data_type FROM information_schema.columns " +
                     "WHERE table_schema = current_schema() AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    cols.put(rs.getString(1).toUpperCase(Locale.US),
                             rs.getString(2) != null ? rs.getString(2).toLowerCase(Locale.US) : "");
                }
            }
        } catch (SQLException ex) {
            System.err.println("[AdminApplicationServlet] Metadata read failed for " + tableName + ": " + ex.getMessage());
        }
        return cols;
    }

    private Set<String> getColumns(Connection conn, String tableName) {
        return getColumnTypes(conn, tableName).keySet();
    }

    private Date parseFlexibleDate(String dateStr) {
        if (dateStr == null || dateStr.trim().isEmpty()) return null;
        String clean = dateStr.trim();
        for (DateTimeFormatter fmt : STRICT_DATE_PARSERS) {
            try {
                return Date.valueOf(LocalDate.parse(clean, fmt));
            } catch (Exception ignored) {}
        }
        return null;
    }

    private double parseOptionalDouble(String raw, double fallback) {
        if (raw == null || raw.trim().isEmpty()) return fallback;
        try {
            double val = Double.parseDouble(raw.trim());
            return Double.isFinite(val) ? val : fallback;
        } catch (Exception ignored) {
            return fallback;
        }
    }

    private String sanitizeRedirect(String redirect, int renewalId) {
        String fallback = (renewalId > 0)
                ? "/admin/application-detail.jsp?id=" + renewalId
                : "/admin/applications.jsp";
        if (redirect == null) return fallback;
        String clean = redirect.trim();
        String low = clean.toLowerCase(Locale.US);
        if (clean.isEmpty() || !clean.startsWith("/admin/") || clean.startsWith("//")
                || clean.contains("\\") || clean.contains("\r") || clean.contains("\n")
                || clean.contains("://") || clean.contains("..")
                || low.contains("%2e") || low.contains("%5c")) {
            return fallback;
        }
        return clean;
    }

    private String truncateText(String val, int maxLen) {
        if (val == null) return "";
        String clean = val.trim();
        return (clean.length() > maxLen) ? clean.substring(0, maxLen).trim() : clean;
    }

    private String truncateFileName(String name, int maxLen) {
        if (name.length() <= maxLen) return name;
        int dot = name.lastIndexOf('.');
        if (dot > 0 && dot >= name.length() - 10) {
            String ext = name.substring(dot);
            int baseMax = Math.max(1, maxLen - ext.length());
            return name.substring(0, baseMax) + ext;
        }
        return name.substring(0, maxLen);
    }

    private String extractSafeFileName(String submitted) {
        if (submitted == null || submitted.indexOf('\0') >= 0) return "";
        String trimmed = submitted.trim();
        int slashIdx = Math.max(trimmed.lastIndexOf('/'), trimmed.lastIndexOf('\\'));
        String base = (slashIdx >= 0) ? trimmed.substring(slashIdx + 1).trim() : trimmed;
        base = base.replaceAll("[\\x00-\\x1F\\x7F]+", "").trim();
        if (base.isEmpty() || ".".equals(base) || "..".equals(base)) return "";
        return base;
    }

    private String extractExtension(String fileName) {
        if (fileName == null) return "";
        int dot = fileName.lastIndexOf('.');
        if (dot < 0 || dot == fileName.length() - 1) return "";
        return fileName.substring(dot + 1).toLowerCase(Locale.US);
    }

    private void setFlashError(HttpSession session, String msg) {
        session.setAttribute("adminFlashError", msg);
        session.setAttribute("flashError", msg);
    }

    private void setFlashSuccess(HttpSession session, String msg) {
        session.setAttribute("adminFlashSuccess", msg);
        session.setAttribute("flashSuccess", msg);
    }

    private void addColumnIfMissing(Connection conn, String ddl) {
        Savepoint sp = null;
        try {
            if (!conn.getAutoCommit()) {
                sp = conn.setSavepoint();
            }
            try (Statement st = conn.createStatement()) {
                st.executeUpdate(ddl);
            }
            if (sp != null) conn.releaseSavepoint(sp);
        } catch (SQLException ex) {
            System.err.println("[AdminApplicationServlet] Optional DDL skipped (" + ddl + "): " + ex.getMessage());
            if (sp != null) {
                try { conn.rollback(sp); } catch (SQLException ignored) {}
            }
        }
    }

    private void ensureSchemaColumnsOnce(Connection conn) {
        if (schemaInitialized) return;
        synchronized (SCHEMA_LOCK) {
            if (schemaInitialized) return;

            Set<String> renCols = getColumns(conn, "RENEWAL");
            if (renCols.isEmpty()) return;

            if (!renCols.contains("PICKUP_NOTES")) {
                addColumnIfMissing(conn, "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS PICKUP_NOTES VARCHAR(1000)");
            }
            if (!renCols.contains("ADMIN_NOTES")) {
                addColumnIfMissing(conn, "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS ADMIN_NOTES VARCHAR(1000)");
            }
            if (!renCols.contains("INTERNAL_NOTES")) {
                addColumnIfMissing(conn, "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS INTERNAL_NOTES TEXT");
            }

            Savepoint spLen = null;
            try {
                if (!conn.getAutoCommit()) spLen = conn.setSavepoint();
                try (PreparedStatement psLen = conn.prepareStatement(
                        "SELECT data_type, character_maximum_length FROM information_schema.columns " +
                        "WHERE table_schema = current_schema() AND LOWER(table_name) = 'renewal' AND LOWER(column_name) = 'status'");
                     ResultSet rsLen = psLen.executeQuery()) {
                    if (rsLen.next()) {
                        String dataType = rsLen.getString(1);
                        int maxLen = rsLen.getInt(2);
                        boolean hasMax = !rsLen.wasNull();
                        if (spLen != null) {
                            conn.releaseSavepoint(spLen);
                            spLen = null;
                        }
                        if (dataType != null && dataType.toLowerCase(Locale.US).contains("character")
                                && hasMax && maxLen < 50) {
                            addColumnIfMissing(conn, "ALTER TABLE RENEWAL ALTER COLUMN STATUS TYPE VARCHAR(50)");
                        }
                    } else if (spLen != null) {
                        conn.releaseSavepoint(spLen);
                        spLen = null;
                    }
                }
            } catch (SQLException ex) {
                System.err.println("[AdminApplicationServlet] Status column check failed: " + ex.getMessage());
                if (spLen != null) {
                    try { conn.rollback(spLen); } catch (SQLException ignored) {}
                }
            }

            Set<String> insCols = getColumns(conn, "INSURANCE");
            if (!insCols.isEmpty() && !insCols.contains("AGENCY_ID")) {
                addColumnIfMissing(conn, "ALTER TABLE INSURANCE ADD COLUMN IF NOT EXISTS AGENCY_ID INTEGER");
            }

            Set<String> docCols = getColumns(conn, "DOCUMENT");
            if (!docCols.isEmpty()) {
                if (!docCols.contains("VEHICLE_ID")) {
                    addColumnIfMissing(conn, "ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS VEHICLE_ID INTEGER");
                }
                if (!docCols.contains("UPLOADED_BY")) {
                    addColumnIfMissing(conn, "ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS UPLOADED_BY VARCHAR(20)");
                }
                if (!docCols.contains("FILE_DATA")) {
                    addColumnIfMissing(conn, "ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS FILE_DATA BYTEA");
                }
            }

            schemaInitialized = true;
        }
    }

    private int getWorkflowStage(String status) {
        if (status == null) return 1;
        String s = status.trim().toUpperCase(Locale.US);
        if (s.contains("REJECT")) return -1;
        if (s.contains("RENEWAL COMPLETED") || s.equals("COMPLETED")) return 4;
        if (s.contains("PAYMENT COMPLETED") || s.equals("PAID")) return 3;
        if (s.equals("APPROVED") || s.contains("PAYMENT REQUIRED")) return 2;
        return 1;
    }

    private void sendCustomerNotification(Connection conn, int customerId, int renewalId, int vehicleId,
                                          String title, String message, String type) {
        if (customerId <= 0) return;
        Map<String, String> colTypes = getColumnTypes(conn, "NOTIFICATION");
        Set<String> cols = colTypes.keySet();
        if (cols.isEmpty() || !cols.contains("CUSTOMER_ID")) return;

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        colNames.add("CUSTOMER_ID"); placeholders.add("?"); params.add(customerId);
        if (cols.contains("RENEWAL_ID") && renewalId > 0) {
            colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId);
        }
        if (cols.contains("VEHICLE_ID") && vehicleId > 0) {
            colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId);
        }
        if (cols.contains("TITLE")) {
            colNames.add("TITLE"); placeholders.add("?"); params.add(truncateText(title, 150));
        }
        if (cols.contains("MESSAGE")) {
            colNames.add("MESSAGE"); placeholders.add("?"); params.add(truncateText(message, 950));
        }
        if (cols.contains("NOTIF_TYPE")) {
            colNames.add("NOTIF_TYPE"); placeholders.add("?"); params.add(type);
        } else if (cols.contains("NOTIFICATION_TYPE")) {
            colNames.add("NOTIFICATION_TYPE"); placeholders.add("?"); params.add(type);
        }
        if (cols.contains("IS_READ")) {
            colNames.add("IS_READ"); placeholders.add("?");
            params.add(colTypes.get("IS_READ").contains("bool") ? Boolean.FALSE : Integer.valueOf(0));
        }
        if (cols.contains("IS_REMINDER")) {
            colNames.add("IS_REMINDER"); placeholders.add("?");
            params.add(colTypes.get("IS_REMINDER").contains("bool") ? Boolean.FALSE : Integer.valueOf(0));
        }
        if (cols.contains("STATUS")) {
            colNames.add("STATUS"); placeholders.add("?"); params.add("Unread");
        }

        String sql = "INSERT INTO NOTIFICATION (" + String.join(", ", colNames) + ") VALUES (" +
                     String.join(", ", placeholders) + ")";
        Savepoint sp = null;
        try {
            sp = conn.setSavepoint();
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else if (p instanceof Boolean) ps.setBoolean(i + 1, (Boolean) p);
                    else ps.setString(i + 1, p.toString());
                }
                ps.executeUpdate();
            }
            conn.releaseSavepoint(sp);
        } catch (SQLException ex) {
            System.err.println("[AdminApplicationServlet] Notification insert failed for REN-" + renewalId + ": " + ex.getMessage());
            if (sp != null) {
                try { conn.rollback(sp); } catch (SQLException ignored) {}
            }
        }
    }

    private void syncPaymentTableCompleted(Connection conn, int renewalId) {
        Set<String> payCols = getColumns(conn, "PAYMENT");
        if (payCols.isEmpty() || !payCols.contains("RENEWAL_ID")) return;

        List<String> whereParts = new ArrayList<>();
        whereParts.add("RENEWAL_ID = ?");
        String[] statusCols = {"STATUS", "PAYMENT_STATUS"};
        for (String sc : statusCols) {
            if (payCols.contains(sc)) {
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%fail%'");
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%cancel%'");
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%reject%'");
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%refund%'");
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%void%'");
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%unpaid%'");
                whereParts.add("LOWER(COALESCE(" + sc + ", '')) NOT LIKE '%pending%'");
            }
        }

        String[] candidates = {"Completed", "COMPLETED", "PAID"};
        for (String val : candidates) {
            Savepoint sp = null;
            try {
                sp = conn.setSavepoint();
                List<String> sets = new ArrayList<>();
                if (payCols.contains("PAYMENT_STATUS")) sets.add("PAYMENT_STATUS = ?");
                if (payCols.contains("STATUS")) sets.add("STATUS = ?");
                if (sets.isEmpty()) {
                    conn.releaseSavepoint(sp);
                    return;
                }

                String sql = "UPDATE PAYMENT SET " + String.join(", ", sets) +
                             " WHERE " + String.join(" AND ", whereParts);
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    int idx = 1;
                    if (payCols.contains("PAYMENT_STATUS")) ps.setString(idx++, val);
                    if (payCols.contains("STATUS")) ps.setString(idx++, val);
                    ps.setInt(idx, renewalId);
                    ps.executeUpdate();
                }
                conn.releaseSavepoint(sp);
                return;
            } catch (SQLException ex) {
                if (sp != null) {
                    try { conn.rollback(sp); } catch (SQLException ignored) {}
                }
                if (!"23514".equals(ex.getSQLState())) {
                    System.err.println("[AdminApplicationServlet] Payment status sync failed: " + ex.getMessage());
                    break;
                }
            }
        }
    }

    private String formatFileSize(long bytes) {
        if (bytes < 1024) return bytes + " B";
        int exp = (int) (Math.log(bytes) / Math.log(1024));
        exp = Math.min(exp, 6);
        char pre = "KMGTPE".charAt(exp - 1);
        return String.format(Locale.US, "%.1f %sB", bytes / Math.pow(1024, exp), pre);
    }

    private UploadResult readUploadedFiles(HttpServletRequest request, String partFieldName, int renewalId)
            throws IOException, ServletException {
        UploadResult result = new UploadResult();
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase(Locale.US).startsWith("multipart/")) {
            return result;
        }

        Collection<Part> parts = request.getParts();
        for (Part part : parts) {
            if (!partFieldName.equals(part.getName()) || part.getSize() <= 0) continue;
            String submitted = part.getSubmittedFileName();
            if (submitted == null || submitted.trim().isEmpty()) continue;

            String originalName = extractSafeFileName(submitted);
            if (originalName.isEmpty()) continue;

            String ext = extractExtension(originalName);
            if (!ALLOWED_EXTENSIONS.contains(ext) || part.getSize() > MAX_SINGLE_FILE_BYTES) {
                result.rejectedNames.add(originalName);
                continue;
            }

            String safeOrigName = truncateFileName(originalName, 200);
            String safeBase = safeOrigName.replaceAll("[^a-zA-Z0-9._-]", "_");
            String safeName = truncateFileName(
                    System.currentTimeMillis() + "_ADMIN_REN" + renewalId + "_" + safeBase, 240);
            String readableSize = formatFileSize(part.getSize());

            byte[] fileBytes;
            try (InputStream in = part.getInputStream()) {
                fileBytes = in.readAllBytes();
            }
            result.files.add(new UploadedDocData(safeOrigName, safeName, readableSize, fileBytes));
        }
        return result;
    }

    private boolean insertAdminDocumentRecord(Connection conn, int renewalId, int vehicleId,
                                              String docType, UploadedDocData doc) {
        Set<String> cols = getColumns(conn, "DOCUMENT");
        if (cols.isEmpty() || !cols.contains("RENEWAL_ID")) return false;

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId);

        if (cols.contains("VEHICLE_ID") && vehicleId > 0) {
            colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId);
        }
        if (cols.contains("DOCUMENT_TYPE")) {
            colNames.add("DOCUMENT_TYPE"); placeholders.add("?"); params.add(truncateText(docType, 100));
        } else if (cols.contains("DOC_TYPE")) {
            colNames.add("DOC_TYPE"); placeholders.add("?"); params.add(truncateText(docType, 100));
        }
        if (cols.contains("FILE_NAME")) {
            colNames.add("FILE_NAME"); placeholders.add("?"); params.add(doc.originalName);
        }
        if (cols.contains("FILE_PATH")) {
            colNames.add("FILE_PATH"); placeholders.add("?"); params.add(doc.storedFileName);
        } else if (cols.contains("FILE_URL")) {
            colNames.add("FILE_URL"); placeholders.add("?"); params.add(doc.storedFileName);
        }
        if (cols.contains("FILE_SIZE")) {
            colNames.add("FILE_SIZE"); placeholders.add("?"); params.add(doc.readableSize);
        }
        if (cols.contains("FILE_DATA")) {
            colNames.add("FILE_DATA"); placeholders.add("?"); params.add(doc.fileBytes);
        }
        if (cols.contains("UPLOADED_BY")) {
            colNames.add("UPLOADED_BY"); placeholders.add("?"); params.add("ADMIN");
        }

        String sql = "INSERT INTO DOCUMENT (" + String.join(", ", colNames) + ") VALUES (" +
                     String.join(", ", placeholders) + ")";
        Savepoint sp = null;
        try {
            sp = conn.setSavepoint();
            int inserted;
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else if (p instanceof byte[]) ps.setBytes(i + 1, (byte[]) p);
                    else ps.setString(i + 1, p.toString());
                }
                inserted = ps.executeUpdate();
            }
            conn.releaseSavepoint(sp);
            return inserted > 0;
        } catch (SQLException ex) {
            System.err.println("[AdminApplicationServlet] Document insert failed for " + doc.originalName + ": " + ex.getMessage());
            if (sp != null) {
                try { conn.rollback(sp); } catch (SQLException ignored) {}
            }
            return false;
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        String ctx = request.getContextPath();
        HttpSession session = request.getSession(false);
        if (session == null || (session.getAttribute("employee") == null && session.getAttribute("admin") == null)) {
            response.sendRedirect(ctx + "/login.jsp?tab=admin");
            return;
        }
        response.sendRedirect(ctx + "/admin/applications.jsp");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        String ctx = request.getContextPath();

        if (session == null || (session.getAttribute("employee") == null && session.getAttribute("admin") == null)) {
            response.sendRedirect(ctx + "/login.jsp?tab=admin");
            return;
        }

        String action;
        String rawRenewalId;
        String rawRedirect;
        try {
            action = request.getParameter("action");
            rawRenewalId = request.getParameter("renewalId");
            rawRedirect = request.getParameter("redirect");
        } catch (IllegalStateException sizeEx) {
            System.err.println("[AdminApplicationServlet] Multipart limit exceeded: " + sizeEx.getMessage());
            setFlashError(session, "Uploaded file exceeds the allowed size limit (max 15MB per file, 50MB total).");
            response.sendRedirect(ctx + "/admin/applications.jsp");
            return;
        }

        int renewalId = 0;
        try {
            if (rawRenewalId != null) {
                renewalId = Integer.parseInt(rawRenewalId.trim());
            }
        } catch (Exception ignored) {
            renewalId = 0;
        }

        if (renewalId <= 0) {
            setFlashError(session, "Invalid Renewal ID submitted.");
            response.sendRedirect(ctx + "/admin/applications.jsp");
            return;
        }

        String redirect = sanitizeRedirect(rawRedirect, renewalId);
        String formattedId = String.format(Locale.US, "REN-%03d", renewalId);
        DecimalFormat df = new DecimalFormat("#,##0.00");
        String baseUrl = EmailService.getBaseUrl(request);

        try (Connection conn = DBConnection.getConnection()) {
            ensureSchemaColumnsOnce(conn);
            conn.setAutoCommit(false);

            try {
                boolean found = false;
                int customerId = 0;
                int vehicleId = 0;
                Integer insuranceId = null;
                String plateNumber = "";
                int engineCapacity = 0;
                String currentStatus = "Pending Review";
                String existingPickupNotes = "";
                String customerName = "Customer";
                String customerEmail = "";

                Set<String> renCols = getColumns(conn, "RENEWAL");
                boolean hasPickupCol = renCols.contains("PICKUP_NOTES");
                boolean hasAdminNotesCol = renCols.contains("ADMIN_NOTES");
                boolean hasInternalNotesCol = renCols.contains("INTERNAL_NOTES");

                Set<String> vehCols = getColumns(conn, "VEHICLE");
                String ccExpr = vehCols.contains("ENGINE_CAPACITY")
                        ? "COALESCE(CAST(v.ENGINE_CAPACITY AS VARCHAR), '0')"
                        : "'0'";

                Set<String> custCols = getColumns(conn, "CUSTOMER");
                boolean hasCustJoin = !custCols.isEmpty() && custCols.contains("CUSTOMER_ID");
                String custNameExpr  = (hasCustJoin && custCols.contains("NAME")) ? "c.NAME"
                                     : ((hasCustJoin && custCols.contains("FULL_NAME")) ? "c.FULL_NAME" : "NULL");
                String custEmailExpr = (hasCustJoin && custCols.contains("EMAIL")) ? "c.EMAIL" : "NULL";
                String pickupSelExpr = hasPickupCol ? "r.PICKUP_NOTES" : "NULL";

                String infoSql = "SELECT r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, " +
                                 "COALESCE(r.STATUS, 'Pending Review') AS STATUS, " +
                                 pickupSelExpr + " AS PICKUP_NOTES, " +
                                 "v.PLATE_NUMBER, " + ccExpr + " AS ENGINE_CAPACITY, " +
                                 custNameExpr + " AS CUSTOMER_NAME, " +
                                 custEmailExpr + " AS CUSTOMER_EMAIL " +
                                 "FROM RENEWAL r " +
                                 "LEFT JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                                 (hasCustJoin ? "LEFT JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID " : "") +
                                 "WHERE r.RENEWAL_ID = ? FOR UPDATE OF r";
                try (PreparedStatement psInfo = conn.prepareStatement(infoSql)) {
                    psInfo.setInt(1, renewalId);
                    try (ResultSet rs = psInfo.executeQuery()) {
                        if (rs.next()) {
                            found = true;
                            customerId = rs.getInt("CUSTOMER_ID");
                            vehicleId = rs.getInt("VEHICLE_ID");
                            int insVal = rs.getInt("INSURANCE_ID");
                            if (!rs.wasNull() && insVal > 0) insuranceId = insVal;
                            currentStatus = rs.getString("STATUS") != null ? rs.getString("STATUS") : "Pending Review";
                            existingPickupNotes = rs.getString("PICKUP_NOTES") != null ? rs.getString("PICKUP_NOTES").trim() : "";
                            plateNumber = rs.getString("PLATE_NUMBER") != null ? rs.getString("PLATE_NUMBER") : "";
                            String rawCc = rs.getString("ENGINE_CAPACITY");
                            if (rawCc != null) {
                                String ccDigits = rawCc.replaceAll("[^0-9]", "");
                                if (!ccDigits.isEmpty()) {
                                    try {
                                        engineCapacity = Integer.parseInt(ccDigits);
                                    } catch (NumberFormatException ignored) {
                                        engineCapacity = 0;
                                    }
                                }
                            }
                            customerName = rs.getString("CUSTOMER_NAME") != null && !rs.getString("CUSTOMER_NAME").trim().isEmpty()
                                    ? rs.getString("CUSTOMER_NAME").trim() : "Customer";
                            customerEmail = rs.getString("CUSTOMER_EMAIL") != null
                                    ? rs.getString("CUSTOMER_EMAIL").trim() : "";
                        }
                    }
                }

                if (!found) {
                    conn.rollback();
                    setFlashError(session, "Application " + formattedId + " was not found.");
                    response.sendRedirect(ctx + "/admin/applications.jsp");
                    return;
                }

                int currentStage = getWorkflowStage(currentStatus);

                // ── STEP 1: APPROVE & SEND QUOTATION ──
                if ("approveQuotation".equals(action)) {
                    if (currentStage != 1) {
                        conn.rollback();
                        setFlashError(session, "Quotation can only be sent while application is awaiting review or confirmation.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    int agencyId = 0;
                    String rawAgencyId = request.getParameter("agencyId");
                    if (rawAgencyId != null) {
                        try { agencyId = Integer.parseInt(rawAgencyId.trim()); } catch (Exception ignored) {}
                    }

                    String insuranceType = request.getParameter("insuranceType");
                    String coverageType = request.getParameter("coverageType");
                    String policyPeriod = request.getParameter("policyPeriod");
                    String totalAmountStr = request.getParameter("totalAmount");
                    String quotationNote = request.getParameter("quotationNote");
                    String openWhatsApp = request.getParameter("openWhatsApp");

                    if (insuranceType == null || insuranceType.trim().isEmpty()) {
                        conn.rollback();
                        setFlashError(session, "Please select an Insurance Provider.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    String cleanInsType = truncateText(insuranceType, 100);
                    String cleanCovType = (coverageType != null && !coverageType.trim().isEmpty())
                            ? truncateText(coverageType, 100) : "First Party (Comprehensive)";
                    String cleanPeriod = (policyPeriod != null && !policyPeriod.trim().isEmpty())
                            ? truncateText(policyPeriod, 50) : "1 Year";
                    String cleanQuoteNote = truncateText(quotationNote, MAX_NOTES_LENGTH);

                    // ── PENGIRAAN AUTOMATIK MENGGUNAKAN InsuranceCalculator ──
                    double totalAmount = parseOptionalDouble(totalAmountStr, 0.0);
                    double basePriceParam = parseOptionalDouble(request.getParameter("basePrice"), 0.0);
                    double ncdParam = parseOptionalDouble(request.getParameter("ncdPercent"), 0.0);
                    double sstParam = parseOptionalDouble(request.getParameter("sstPercent"), 8.0);
                    double stampParam = parseOptionalDouble(request.getParameter("stampDuty"), 10.0);
                    double agencyFeePctParam = parseOptionalDouble(request.getParameter("agencyFeePercent"), 0.0);
                    double serviceChargeParam = parseOptionalDouble(request.getParameter("serviceCharge"), 0.0);
                    double roadTaxParam = parseOptionalDouble(request.getParameter("roadTaxAmount"), 0.0);

                    InsuranceCalculator.QuotationBreakdown autoCalc = null;
                    if (basePriceParam > 0.0) {
                        autoCalc = InsuranceCalculator.calculate(
                                basePriceParam, ncdParam, sstParam, stampParam,
                                agencyFeePctParam, serviceChargeParam, roadTaxParam
                        );
                    } else if (agencyId > 0 && engineCapacity > 0) {
                        try {
                            autoCalc = InsuranceCalculator.calculateFromDatabase(
                                    agencyId, cleanInsType, cleanCovType, engineCapacity, ncdParam, roadTaxParam
                            );
                        } catch (SQLException calcEx) {
                            System.err.println("[AdminApplicationServlet] Auto-calc from DB skipped: " + calcEx.getMessage());
                        }
                    }

                    if (autoCalc != null && autoCalc.grandTotal != null
                            && autoCalc.grandTotal.compareTo(BigDecimal.ZERO) > 0) {
                        totalAmount = autoCalc.grandTotal.doubleValue();
                        if (cleanQuoteNote.isEmpty()) {
                            cleanQuoteNote = truncateText(autoCalc.getAdminNotesSummary(null), MAX_NOTES_LENGTH);
                        }
                    }

                    if (!Double.isFinite(totalAmount) || totalAmount <= 0.0 || totalAmount > MAX_QUOTE_AMOUNT) {
                        conn.rollback();
                        setFlashError(session, "Please enter a valid Total Amount (between RM 0.01 and RM 9,999,999.99).");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    totalAmount = BigDecimal.valueOf(totalAmount).setScale(2, RoundingMode.HALF_UP).doubleValue();

                    Set<String> insCols = getColumns(conn, "INSURANCE");
                    if (insuranceId != null && insuranceId > 0) {
                        List<String> sets = new ArrayList<>();
                        List<Object> params = new ArrayList<>();
                        if (insCols.contains("AGENCY_ID") && agencyId > 0) { sets.add("AGENCY_ID = ?"); params.add(agencyId); }
                        if (insCols.contains("INSURANCE_TYPE")) { sets.add("INSURANCE_TYPE = ?"); params.add(cleanInsType); }
                        if (insCols.contains("COVERAGE_TYPE")) { sets.add("COVERAGE_TYPE = ?"); params.add(cleanCovType); }
                        if (insCols.contains("POLICY_PERIOD")) { sets.add("POLICY_PERIOD = ?"); params.add(cleanPeriod); }
                        if (insCols.contains("PRICE_PER_YEAR")) { sets.add("PRICE_PER_YEAR = ?"); params.add(totalAmount); }
                        if (insCols.contains("STATUS")) { sets.add("STATUS = ?"); params.add("Quoted"); }

                        if (!sets.isEmpty()) {
                            String updIns = "UPDATE INSURANCE SET " + String.join(", ", sets) + " WHERE INSURANCE_ID = ?";
                            params.add(insuranceId);
                            try (PreparedStatement psUpd = conn.prepareStatement(updIns)) {
                                for (int i = 0; i < params.size(); i++) {
                                    Object p = params.get(i);
                                    if (p instanceof Integer) psUpd.setInt(i + 1, (Integer) p);
                                    else if (p instanceof Double) psUpd.setDouble(i + 1, (Double) p);
                                    else psUpd.setString(i + 1, p.toString());
                                }
                                psUpd.executeUpdate();
                            }
                        }
                    } else {
                        List<String> colNames = new ArrayList<>();
                        List<String> placeholders = new ArrayList<>();
                        List<Object> params = new ArrayList<>();

                        if (insCols.contains("VEHICLE_ID") && vehicleId > 0) { colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId); }
                        if (insCols.contains("AGENCY_ID") && agencyId > 0) { colNames.add("AGENCY_ID"); placeholders.add("?"); params.add(agencyId); }
                        if (insCols.contains("INSURANCE_TYPE")) { colNames.add("INSURANCE_TYPE"); placeholders.add("?"); params.add(cleanInsType); }
                        if (insCols.contains("COVERAGE_TYPE")) { colNames.add("COVERAGE_TYPE"); placeholders.add("?"); params.add(cleanCovType); }
                        if (insCols.contains("POLICY_PERIOD")) { colNames.add("POLICY_PERIOD"); placeholders.add("?"); params.add(cleanPeriod); }
                        if (insCols.contains("PRICE_PER_YEAR")) { colNames.add("PRICE_PER_YEAR"); placeholders.add("?"); params.add(totalAmount); }
                        if (insCols.contains("STATUS")) { colNames.add("STATUS"); placeholders.add("?"); params.add("Quoted"); }

                        if (colNames.isEmpty()) {
                            conn.rollback();
                            setFlashError(session, "INSURANCE table metadata is unavailable. Unable to save quotation.");
                            response.sendRedirect(ctx + redirect);
                            return;
                        }

                        int newInsId = 0;
                        String insSql = "INSERT INTO INSURANCE (" + String.join(", ", colNames) + ") VALUES (" +
                                        String.join(", ", placeholders) + ")" +
                                        (insCols.contains("INSURANCE_ID") ? " RETURNING INSURANCE_ID" : "");
                        try (PreparedStatement psIns = conn.prepareStatement(insSql)) {
                            for (int i = 0; i < params.size(); i++) {
                                Object p = params.get(i);
                                if (p instanceof Integer) psIns.setInt(i + 1, (Integer) p);
                                else if (p instanceof Double) psIns.setDouble(i + 1, (Double) p);
                                else psIns.setString(i + 1, p.toString());
                            }
                            if (insCols.contains("INSURANCE_ID")) {
                                try (ResultSet rsGen = psIns.executeQuery()) {
                                    if (rsGen.next()) newInsId = rsGen.getInt(1);
                                }
                            } else {
                                psIns.executeUpdate();
                            }
                        }

                        if (newInsId > 0) {
                            try (PreparedStatement psLink = conn.prepareStatement(
                                    "UPDATE RENEWAL SET INSURANCE_ID = ? WHERE RENEWAL_ID = ?")) {
                                psLink.setInt(1, newInsId);
                                psLink.setInt(2, renewalId);
                                psLink.executeUpdate();
                            }
                        }
                    }

                    int renUpdated;
                    if (hasAdminNotesCol && !cleanQuoteNote.isEmpty()) {
                        try (PreparedStatement psRen = conn.prepareStatement(
                                "UPDATE RENEWAL SET STATUS = 'Payment Required', ADMIN_NOTES = ? WHERE RENEWAL_ID = ?")) {
                            psRen.setString(1, cleanQuoteNote);
                            psRen.setInt(2, renewalId);
                            renUpdated = psRen.executeUpdate();
                        }
                    } else {
                        try (PreparedStatement psRen = conn.prepareStatement(
                                "UPDATE RENEWAL SET STATUS = 'Payment Required' WHERE RENEWAL_ID = ?")) {
                            psRen.setInt(1, renewalId);
                            renUpdated = psRen.executeUpdate();
                        }
                    }

                    if (renUpdated == 0) {
                        conn.rollback();
                        setFlashError(session, "Failed to update status for " + formattedId + ".");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    String notifTitle = "Quotation Ready & Payment Required (" + formattedId + ")";
                    String notifMsg = "Your quotation for " + plateNumber + " (" + cleanInsType + " - " +
                                      cleanCovType + ", " + cleanPeriod + ") is RM " +
                                      df.format(totalAmount) + ". Please proceed to payment in your Renewal Tracker.";
                    if (!cleanQuoteNote.isEmpty()) notifMsg += " Note: " + cleanQuoteNote;
                    sendCustomerNotification(conn, customerId, renewalId, vehicleId, notifTitle, notifMsg, "payment");

                    conn.commit();

                    try {
                        if (!customerEmail.isEmpty()) {
                            String amountDisplay = "RM " + df.format(totalAmount);
                            EmailService.sendRenewalApprovedPaymentRequired(
                                    customerEmail, customerName, renewalId, plateNumber, amountDisplay, baseUrl);
                        }
                    } catch (Exception emailEx) {
                        System.err.println("[AdminApplicationServlet] Failed to queue approval email: " + emailEx.getMessage());
                    }

                    if ("true".equalsIgnoreCase(openWhatsApp)) {
                        session.setAttribute("triggerWhatsAppForRenewal", Integer.valueOf(renewalId));
                    }
                    setFlashSuccess(session, "Step 1 Completed: Quotation " + formattedId + " sent to customer.");

                // ── STEP 3: SETTLE & COMPLETE RENEWAL ──
                } else if ("settleRenewal".equals(action)) {
                    if (currentStage != 3 && currentStage != 4) {
                        conn.rollback();
                        setFlashError(session, "Cannot settle application (Current status: " + currentStatus +
                                "). Customer must complete payment first.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    String rawCompDate = request.getParameter("completionDate");
                    String rawInsDate  = request.getParameter("insuranceExpiry");
                    String rawRtDate   = request.getParameter("roadTaxExpiry");

                    Date compDate = parseFlexibleDate(rawCompDate);
                    Date insDate  = parseFlexibleDate(rawInsDate);
                    Date rtDate   = parseFlexibleDate(rawRtDate);

                    if ((rawCompDate != null && !rawCompDate.trim().isEmpty() && compDate == null)
                            || (rawInsDate != null && !rawInsDate.trim().isEmpty() && insDate == null)
                            || (rawRtDate != null && !rawRtDate.trim().isEmpty() && rtDate == null)) {
                        conn.rollback();
                        setFlashError(session, "Please enter valid dates (YYYY-MM-DD or DD/MM/YYYY).");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    if (compDate != null && insDate != null && insDate.before(compDate)) {
                        conn.rollback();
                        setFlashError(session, "Insurance expiry date cannot be earlier than the completion date.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    if (compDate != null && rtDate != null && rtDate.before(compDate)) {
                        conn.rollback();
                        setFlashError(session, "Road tax expiry date cannot be earlier than the completion date.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    UploadResult uploadRes;
                    try {
                        uploadRes = readUploadedFiles(request, "finalDocuments", renewalId);
                    } catch (IllegalStateException sizeEx) {
                        conn.rollback();
                        setFlashError(session, "Uploaded file exceeds the allowed size limit (max 15MB per file, 50MB total).");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    int savedDocCount = 0;
                    int failedDocCount = 0;
                    for (UploadedDocData f : uploadRes.files) {
                        if (insertAdminDocumentRecord(conn, renewalId, vehicleId, "Official Renewal Certificate", f)) {
                            savedDocCount++;
                        } else {
                            failedDocCount++;
                        }
                    }

                    List<String> vSets = new ArrayList<>();
                    List<Object> vParams = new ArrayList<>();

                    if (insDate != null) {
                        if (vehCols.contains("INSURANCE_EXPIRY")) { vSets.add("INSURANCE_EXPIRY = ?"); vParams.add(insDate); }
                        else if (vehCols.contains("INSURANCE_EXPIRY_DATE")) { vSets.add("INSURANCE_EXPIRY_DATE = ?"); vParams.add(insDate); }
                    }
                    if (rtDate != null) {
                        if (vehCols.contains("ROADTAX_EXPIRY")) { vSets.add("ROADTAX_EXPIRY = ?"); vParams.add(rtDate); }
                        else if (vehCols.contains("ROAD_TAX_EXPIRY")) { vSets.add("ROAD_TAX_EXPIRY = ?"); vParams.add(rtDate); }
                        else if (vehCols.contains("ROADTAX_EXPIRY_DATE")) { vSets.add("ROADTAX_EXPIRY_DATE = ?"); vParams.add(rtDate); }
                    }

                    if (!vSets.isEmpty() && vehicleId > 0) {
                        String updVeh = "UPDATE VEHICLE SET " + String.join(", ", vSets) + " WHERE VEHICLE_ID = ?";
                        vParams.add(vehicleId);
                        try (PreparedStatement psVeh = conn.prepareStatement(updVeh)) {
                            for (int i = 0; i < vParams.size(); i++) {
                                Object p = vParams.get(i);
                                if (p instanceof Date) psVeh.setDate(i + 1, (Date) p);
                                else if (p instanceof Integer) psVeh.setInt(i + 1, (Integer) p);
                            }
                            psVeh.executeUpdate();
                        }
                    }

                    if (insuranceId != null && insuranceId > 0) {
                        Set<String> insCols = getColumns(conn, "INSURANCE");
                        List<String> iSets = new ArrayList<>();
                        List<Object> iParams = new ArrayList<>();
                        if (insCols.contains("STATUS")) { iSets.add("STATUS = ?"); iParams.add("Active"); }
                        if (insCols.contains("START_DATE") && compDate != null) {
                            iSets.add("START_DATE = ?"); iParams.add(compDate);
                        }
                        if (insCols.contains("EXPIRY_DATE") && insDate != null) {
                            iSets.add("EXPIRY_DATE = ?"); iParams.add(insDate);
                        }
                        if (!iSets.isEmpty()) {
                            String updIns = "UPDATE INSURANCE SET " + String.join(", ", iSets) + " WHERE INSURANCE_ID = ?";
                            iParams.add(insuranceId);
                            try (PreparedStatement psIns = conn.prepareStatement(updIns)) {
                                for (int i = 0; i < iParams.size(); i++) {
                                    Object p = iParams.get(i);
                                    if (p instanceof Date) psIns.setDate(i + 1, (Date) p);
                                    else if (p instanceof Integer) psIns.setInt(i + 1, (Integer) p);
                                    else psIns.setString(i + 1, p.toString());
                                }
                                psIns.executeUpdate();
                            }
                        }
                    }

                    syncPaymentTableCompleted(conn, renewalId);

                    int rowsUpdated;
                    try (PreparedStatement psRen = conn.prepareStatement(
                            "UPDATE RENEWAL SET STATUS = 'Renewal Completed' WHERE RENEWAL_ID = ?")) {
                        psRen.setInt(1, renewalId);
                        rowsUpdated = psRen.executeUpdate();
                    }

                    if (rowsUpdated == 0) {
                        conn.rollback();
                        setFlashError(session, "Failed to update status for " + formattedId + ".");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    sendCustomerNotification(conn, customerId, renewalId, vehicleId,
                            "Renewal Completed & Settled (" + formattedId + ")",
                            "Great news! Your insurance & road tax renewal for " + plateNumber +
                            " is now completed. View or download your official documents in Track Status.",
                            "success");

                    conn.commit();

                    try {
                        if (!customerEmail.isEmpty()) {
                            EmailService.sendRenewalCompletedCustomer(
                                    customerEmail, customerName, renewalId, plateNumber, baseUrl);
                        }
                    } catch (Exception emailEx) {
                        System.err.println("[AdminApplicationServlet] Failed to queue completion email: " + emailEx.getMessage());
                    }

                    String msg = "Application " + formattedId + " marked as Renewal Completed!";
                    if (savedDocCount > 0) msg += " (" + savedDocCount + " document(s) saved.)";
                    if (!uploadRes.rejectedNames.isEmpty()) {
                        msg += " Skipped unsupported/oversized file(s): " + String.join(", ", uploadRes.rejectedNames) + ".";
                    }
                    if (failedDocCount > 0) {
                        msg += " Warning: " + failedDocCount + " file(s) failed to save.";
                    }
                    setFlashSuccess(session, msg);

                // ── UPLOAD ADDITIONAL DOCUMENTS / PICKUP INFO ──
                } else if ("uploadDocs".equals(action)) {
                    String docType = request.getParameter("docType");
                    String cleanDocType = (docType != null && !docType.trim().isEmpty())
                            ? truncateText(docType, 100) : "Official Renewal Document";
                    String rawPickupNotes = request.getParameter("pickupNotes");
                    String cleanPickupNotes = (rawPickupNotes != null)
                            ? truncateText(rawPickupNotes, MAX_NOTES_LENGTH) : null;

                    UploadResult uploadRes;
                    try {
                        uploadRes = readUploadedFiles(request, "documentFiles", renewalId);
                    } catch (IllegalStateException sizeEx) {
                        conn.rollback();
                        setFlashError(session, "Uploaded file exceeds the allowed size limit (max 15MB per file, 50MB total).");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    int savedDocCount = 0;
                    int failedDocCount = 0;
                    for (UploadedDocData f : uploadRes.files) {
                        if (insertAdminDocumentRecord(conn, renewalId, vehicleId, cleanDocType, f)) {
                            savedDocCount++;
                        } else {
                            failedDocCount++;
                        }
                    }

                    boolean pickupChanged = false;
                    if (hasPickupCol && cleanPickupNotes != null && !cleanPickupNotes.equals(existingPickupNotes)) {
                        try (PreparedStatement psPick = conn.prepareStatement(
                                "UPDATE RENEWAL SET PICKUP_NOTES = ? WHERE RENEWAL_ID = ?")) {
                            psPick.setString(1, cleanPickupNotes);
                            psPick.setInt(2, renewalId);
                            pickupChanged = psPick.executeUpdate() > 0;
                        }
                    }

                    if (savedDocCount == 0 && !pickupChanged) {
                        conn.rollback();
                        if (!uploadRes.rejectedNames.isEmpty()) {
                            setFlashError(session, "No files were saved. Unsupported or oversized file(s): " +
                                    String.join(", ", uploadRes.rejectedNames) + ".");
                        } else if (failedDocCount > 0) {
                            setFlashError(session, "Failed to save uploaded document(s) for " + formattedId + ".");
                        } else if (!hasPickupCol && cleanPickupNotes != null && !cleanPickupNotes.isEmpty()) {
                            setFlashError(session, "PICKUP_NOTES column is unavailable in the database.");
                        } else {
                            setFlashError(session, "No new file or pickup note change was submitted for " + formattedId + ".");
                        }
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    if (savedDocCount > 0 || (pickupChanged && cleanPickupNotes != null && !cleanPickupNotes.isEmpty())) {
                        String notifTitle = "Renewal Documents & Pickup Update (" + formattedId + ")";
                        String notifMsg = "Admin has updated your renewal documents" +
                                          (savedDocCount > 0 ? " (" + savedDocCount + " file attached)" : "") +
                                          (pickupChanged && cleanPickupNotes != null && !cleanPickupNotes.isEmpty()
                                              ? ". Premise Pickup Info: " + cleanPickupNotes
                                              : ". View & download in Track Status.");
                        sendCustomerNotification(conn, customerId, renewalId, vehicleId, notifTitle, notifMsg, "document");
                    }

                    conn.commit();

                    String msg = "Pickup info & documents updated for " + formattedId +
                                 (savedDocCount > 0 ? " (" + savedDocCount + " file(s) saved)." : ".");
                    if (!uploadRes.rejectedNames.isEmpty()) {
                        msg += " Skipped unsupported/oversized file(s): " + String.join(", ", uploadRes.rejectedNames) + ".";
                    }
                    if (failedDocCount > 0) {
                        msg += " Warning: " + failedDocCount + " file(s) failed to save.";
                    }
                    setFlashSuccess(session, msg);

                // ── SAVE CUSTOMER-VISIBLE STATUS NOTES (ADMIN_NOTES) ──
                } else if ("saveNotes".equals(action)) {
                    if (!hasAdminNotesCol) {
                        conn.rollback();
                        setFlashError(session, "Notes column is unavailable in the database.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    String rawAdminNotes = request.getParameter("adminNotes");
                    if (rawAdminNotes == null) {
                        conn.rollback();
                        setFlashError(session, "Invalid notes request submitted.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    String adminNotes = truncateText(rawAdminNotes, MAX_NOTES_LENGTH);
                    int updated;
                    try (PreparedStatement psNote = conn.prepareStatement(
                            "UPDATE RENEWAL SET ADMIN_NOTES = ? WHERE RENEWAL_ID = ?")) {
                        if (adminNotes.isEmpty()) {
                            psNote.setNull(1, Types.VARCHAR);
                        } else {
                            psNote.setString(1, adminNotes);
                        }
                        psNote.setInt(2, renewalId);
                        updated = psNote.executeUpdate();
                    }
                    if (updated == 0) {
                        conn.rollback();
                        setFlashError(session, "Application " + formattedId + " was not found. Notes were not saved.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    conn.commit();
                    setFlashSuccess(session, "Customer-visible status notes saved for " + formattedId + ".");

                // ── SAVE INTERNAL STAFF NOTES (INTERNAL_NOTES — Admin Only, Hidden from Customer) ──
                } else if ("saveInternalNotes".equals(action)) {
                    if (!hasInternalNotesCol) {
                        conn.rollback();
                        setFlashError(session, "Column INTERNAL_NOTES is missing in RENEWAL table. Please run the SQL migration first.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    String rawInternalNotes = request.getParameter("internalNotes");
                    if (rawInternalNotes == null) {
                        conn.rollback();
                        setFlashError(session, "Invalid internal notes request submitted.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    String internalNotes = truncateText(rawInternalNotes, MAX_INTERNAL_NOTES_LENGTH);
                    int updated;
                    try (PreparedStatement psInt = conn.prepareStatement(
                            "UPDATE RENEWAL SET INTERNAL_NOTES = ? WHERE RENEWAL_ID = ?")) {
                        if (internalNotes.isEmpty()) {
                            psInt.setNull(1, Types.VARCHAR);
                        } else {
                            psInt.setString(1, internalNotes);
                        }
                        psInt.setInt(2, renewalId);
                        updated = psInt.executeUpdate();
                    }
                    if (updated == 0) {
                        conn.rollback();
                        setFlashError(session, "Application " + formattedId + " was not found. Internal notes were not saved.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    conn.commit();
                    setFlashSuccess(session, "Internal staff notes saved for " + formattedId + " (hidden from customer).");

                // ── REJECT APPLICATION ──
                } else if ("reject".equals(action)) {
                    if (currentStage >= 3 || currentStage == -1) {
                        conn.rollback();
                        setFlashError(session, "Paid, completed, or already rejected applications cannot be rejected.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    String reason = request.getParameter("reason");
                    String cleanReason = (reason != null && !reason.trim().isEmpty())
                            ? truncateText(reason, MAX_NOTES_LENGTH) : "Application rejected by Admin.";
                    if (hasAdminNotesCol) {
                        try (PreparedStatement psRej = conn.prepareStatement(
                                "UPDATE RENEWAL SET STATUS = 'Rejected', ADMIN_NOTES = ? WHERE RENEWAL_ID = ?")) {
                            psRej.setString(1, cleanReason);
                            psRej.setInt(2, renewalId);
                            psRej.executeUpdate();
                        }
                    } else {
                        try (PreparedStatement psRej = conn.prepareStatement(
                                "UPDATE RENEWAL SET STATUS = 'Rejected' WHERE RENEWAL_ID = ?")) {
                            psRej.setInt(1, renewalId);
                            psRej.executeUpdate();
                        }
                    }

                    sendCustomerNotification(conn, customerId, renewalId, vehicleId,
                            "Application Rejected (" + formattedId + ")",
                            "Your renewal request for " + plateNumber + " was rejected. Reason: " + cleanReason,
                            "alert");
                    conn.commit();

                    try {
                        if (!customerEmail.isEmpty()) {
                            EmailService.sendRenewalRejected(
                                    customerEmail, customerName, renewalId, plateNumber, cleanReason, baseUrl);
                        }
                    } catch (Exception emailEx) {
                        System.err.println("[AdminApplicationServlet] Failed to queue rejection email: " + emailEx.getMessage());
                    }

                    setFlashSuccess(session, "Application " + formattedId + " has been rejected.");

                // ── DELETE APPLICATION (Terminal status sahaja: Completed / Rejected) ──
                } else if ("deleteApplication".equals(action)) {
                    if (currentStage != -1 && currentStage != 4) {
                        conn.rollback();
                        setFlashError(session, "Only Completed or Rejected applications can be deleted.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    String[] childTables = {"DOCUMENT", "PAYMENT", "NOTIFICATION"};
                    for (String tbl : childTables) {
                        Set<String> tCols = getColumns(conn, tbl);
                        if (tCols.isEmpty() || !tCols.contains("RENEWAL_ID")) continue;
                        try (PreparedStatement psDelChild = conn.prepareStatement(
                                "DELETE FROM " + tbl + " WHERE RENEWAL_ID = ?")) {
                            psDelChild.setInt(1, renewalId);
                            psDelChild.executeUpdate();
                        }
                    }

                    int deleted;
                    try (PreparedStatement psDel = conn.prepareStatement("DELETE FROM RENEWAL WHERE RENEWAL_ID = ?")) {
                        psDel.setInt(1, renewalId);
                        deleted = psDel.executeUpdate();
                    }
                    if (deleted == 0) {
                        conn.rollback();
                        setFlashError(session, "Application " + formattedId + " could not be deleted.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    conn.commit();
                    setFlashSuccess(session, "Application " + formattedId + " deleted.");
                    response.sendRedirect(ctx + "/admin/applications.jsp");
                    return;

                } else {
                    conn.rollback();
                    setFlashError(session, "Unsupported action requested.");
                }
            } catch (Exception txEx) {
                try { conn.rollback(); } catch (SQLException ignored) {}
                throw txEx;
            }

        } catch (Exception e) {
            e.printStackTrace();
            setFlashError(session, "Unable to process " + formattedId + ". Please check server logs and try again.");
        }

        response.sendRedirect(ctx + redirect);
    }
}