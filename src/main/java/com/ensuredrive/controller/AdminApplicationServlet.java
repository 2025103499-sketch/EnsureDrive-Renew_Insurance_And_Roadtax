package com.ensuredrive.controller;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Savepoint;
import java.sql.Statement;
import java.text.DecimalFormat;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Collection;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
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

@WebServlet("/AdminApplicationServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024 * 2,
    maxFileSize = 1024 * 1024 * 15,
    maxRequestSize = 1024 * 1024 * 50
)
public class AdminApplicationServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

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

    private Set<String> getColumns(Connection conn, String tableName) {
        Set<String> cols = new HashSet<>();
        String sql = "SELECT column_name FROM information_schema.columns WHERE table_schema = 'public' AND LOWER(table_name) = LOWER(?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, tableName);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    cols.add(rs.getString(1).toUpperCase());
                }
            }
        } catch (SQLException ignored) {}
        return cols;
    }

    private Date parseFlexibleDate(String dateStr) {
        if (dateStr == null || dateStr.trim().isEmpty()) return null;
        String clean = dateStr.trim();
        try {
            return Date.valueOf(clean);
        } catch (IllegalArgumentException e) {
            try {
                DateTimeFormatter fmt = DateTimeFormatter.ofPattern("dd-MMM-yyyy", Locale.ENGLISH);
                return Date.valueOf(LocalDate.parse(clean, fmt));
            } catch (Exception ex) {
                return null;
            }
        }
    }

    private void setFlashError(HttpSession session, String msg) {
        session.setAttribute("adminFlashError", msg);
        session.setAttribute("flashError", msg);
    }

    private void setFlashSuccess(HttpSession session, String msg) {
        session.setAttribute("adminFlashSuccess", msg);
        session.setAttribute("flashSuccess", msg);
    }

    private void ensureSchemaColumns(Connection conn) {
        Set<String> renCols = getColumns(conn, "RENEWAL");
        if (!renCols.isEmpty()) {
            if (!renCols.contains("PICKUP_NOTES")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS PICKUP_NOTES VARCHAR(1000)");
                } catch (SQLException ignored) {}
            }
            if (!renCols.contains("ADMIN_NOTES")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS ADMIN_NOTES VARCHAR(1000)");
                } catch (SQLException ignored) {}
            }
        }

        try (Statement stFix = conn.createStatement()) {
            stFix.executeUpdate("ALTER TABLE RENEWAL ALTER COLUMN STATUS TYPE VARCHAR(50)");
        } catch (SQLException ignored) {}

        try (PreparedStatement psCk = conn.prepareStatement(
                "SELECT conname FROM pg_constraint WHERE conrelid = 'renewal'::regclass AND contype = 'c' AND pg_get_constraintdef(oid) ILIKE '%status%'");
             ResultSet rsCk = psCk.executeQuery()) {
            while (rsCk.next()) {
                String conName = rsCk.getString(1);
                try (Statement stDrop = conn.createStatement()) {
                    stDrop.executeUpdate("ALTER TABLE RENEWAL DROP CONSTRAINT IF EXISTS \"" + conName + "\"");
                } catch (SQLException ignored) {}
            }
        } catch (SQLException ignored) {}

        try (PreparedStatement psTrg = conn.prepareStatement(
                "SELECT tgname, tgrelid::regclass::text FROM pg_trigger " +
                "WHERE NOT tgisinternal AND tgrelid::regclass::text IN ('renewal', 'payment')");
             ResultSet rsTrg = psTrg.executeQuery()) {
            while (rsTrg.next()) {
                String tgName = rsTrg.getString(1);
                String tblName = rsTrg.getString(2);
                try (Statement stDropTrg = conn.createStatement()) {
                    stDropTrg.executeUpdate("DROP TRIGGER IF EXISTS \"" + tgName + "\" ON " + tblName);
                } catch (SQLException ignored) {}
            }
        } catch (SQLException ignored) {}

        Set<String> insCols = getColumns(conn, "INSURANCE");
        if (!insCols.isEmpty() && !insCols.contains("AGENCY_ID")) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate("ALTER TABLE INSURANCE ADD COLUMN IF NOT EXISTS AGENCY_ID INTEGER");
            } catch (SQLException ignored) {}
        }

        Set<String> docCols = getColumns(conn, "DOCUMENT");
        if (!docCols.isEmpty()) {
            if (!docCols.contains("VEHICLE_ID")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS VEHICLE_ID INTEGER");
                } catch (SQLException ignored) {}
            }
            if (!docCols.contains("UPLOADED_BY")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS UPLOADED_BY VARCHAR(20)");
                } catch (SQLException ignored) {}
            }
            if (!docCols.contains("FILE_DATA")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS FILE_DATA BYTEA");
                } catch (SQLException ignored) {}
            }
        }
    }

    private int getWorkflowStage(String status) {
        if (status == null) return 1;
        String s = status.trim().toUpperCase();
        if (s.contains("REJECT")) return -1;
        if (s.contains("RENEWAL COMPLETED") || s.equals("COMPLETED")) return 4;
        if (s.equals("PAYMENT COMPLETED") || s.equals("PAID")) return 3;
        if (s.equals("APPROVED") || s.contains("PAYMENT REQUIRED") || s.contains("CONFIRMATION")) return 2;
        return 1;
    }

    private void sendCustomerNotification(Connection conn, int customerId, int renewalId, int vehicleId,
                                          String title, String message, String type) {
        if (customerId <= 0) return;
        Set<String> cols = getColumns(conn, "NOTIFICATION");
        if (cols.isEmpty() || !cols.contains("CUSTOMER_ID")) return;

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        colNames.add("CUSTOMER_ID"); placeholders.add("?"); params.add(customerId);
        if (cols.contains("RENEWAL_ID") && renewalId > 0) { colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId); }
        if (cols.contains("VEHICLE_ID") && vehicleId > 0) { colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId); }
        if (cols.contains("TITLE")) { colNames.add("TITLE"); placeholders.add("?"); params.add(title); }
        if (cols.contains("MESSAGE")) { colNames.add("MESSAGE"); placeholders.add("?"); params.add(message); }
        if (cols.contains("NOTIF_TYPE")) { colNames.add("NOTIF_TYPE"); placeholders.add("?"); params.add(type); }
        else if (cols.contains("NOTIFICATION_TYPE")) { colNames.add("NOTIFICATION_TYPE"); placeholders.add("?"); params.add(type); }
        if (cols.contains("IS_READ")) { colNames.add("IS_READ"); placeholders.add("?"); params.add(0); }
        if (cols.contains("IS_REMINDER")) { colNames.add("IS_REMINDER"); placeholders.add("?"); params.add(0); }
        if (cols.contains("STATUS")) { colNames.add("STATUS"); placeholders.add("?"); params.add("Unread"); }

        String sql = "INSERT INTO NOTIFICATION (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
        Savepoint sp = null;
        try {
            sp = conn.setSavepoint();
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else ps.setString(i + 1, p.toString());
                }
                ps.executeUpdate();
            }
            conn.releaseSavepoint(sp);
        } catch (SQLException ignored) {
            if (sp != null) {
                try { conn.rollback(sp); } catch (SQLException ignored2) {}
            }
        }
    }

    private void syncPaymentTableCompleted(Connection conn, int renewalId) {
        Set<String> payCols = getColumns(conn, "PAYMENT");
        if (payCols.isEmpty() || !payCols.contains("RENEWAL_ID")) return;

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

                String sql = "UPDATE PAYMENT SET " + String.join(", ", sets) + " WHERE RENEWAL_ID = ?";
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
                if (!"23514".equals(ex.getSQLState())) break;
            }
        }
    }

    private String formatFileSize(long bytes) {
        if (bytes < 1024) return bytes + " B";
        int exp = (int) (Math.log(bytes) / Math.log(1024));
        char pre = "KMGTPE".charAt(exp - 1);
        return String.format("%.1f %sB", bytes / Math.pow(1024, exp), pre);
    }

    private List<UploadedDocData> readUploadedFiles(HttpServletRequest request, String partFieldName, int renewalId)
            throws IOException, ServletException {
        List<UploadedDocData> savedFiles = new ArrayList<>();
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith("multipart/")) {
            return savedFiles;
        }

        Collection<Part> parts = request.getParts();
        for (Part part : parts) {
            if (!partFieldName.equals(part.getName()) || part.getSize() <= 0) continue;
            String submitted = part.getSubmittedFileName();
            if (submitted == null || submitted.trim().isEmpty()) continue;

            String originalName = Paths.get(submitted).getFileName().toString();
            String safeName = System.currentTimeMillis() + "_ADMIN_REN" + renewalId + "_" + originalName.replaceAll("[^a-zA-Z0-9._-]", "_");
            String readableSize = formatFileSize(part.getSize());

            byte[] fileBytes;
            try (InputStream in = part.getInputStream()) {
                fileBytes = in.readAllBytes();
            }
            savedFiles.add(new UploadedDocData(originalName, safeName, readableSize, fileBytes));
        }
        return savedFiles;
    }

    private void insertAdminDocumentRecord(Connection conn, int renewalId, int vehicleId, String docType, UploadedDocData doc) {
        Set<String> cols = getColumns(conn, "DOCUMENT");
        if (cols.isEmpty() || !cols.contains("RENEWAL_ID")) return;

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        colNames.add("RENEWAL_ID"); placeholders.add("?"); params.add(renewalId);

        if (cols.contains("VEHICLE_ID") && vehicleId > 0) {
            colNames.add("VEHICLE_ID"); placeholders.add("?"); params.add(vehicleId);
        }
        if (cols.contains("DOCUMENT_TYPE")) {
            colNames.add("DOCUMENT_TYPE"); placeholders.add("?"); params.add(docType);
        } else if (cols.contains("DOC_TYPE")) {
            colNames.add("DOC_TYPE"); placeholders.add("?"); params.add(docType);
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

        String sql = "INSERT INTO DOCUMENT (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
        Savepoint sp = null;
        try {
            sp = conn.setSavepoint();
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 0; i < params.size(); i++) {
                    Object p = params.get(i);
                    if (p instanceof Integer) ps.setInt(i + 1, (Integer) p);
                    else if (p instanceof byte[]) ps.setBytes(i + 1, (byte[]) p);
                    else ps.setString(i + 1, p.toString());
                }
                ps.executeUpdate();
            }
            conn.releaseSavepoint(sp);
        } catch (SQLException ignored) {
            if (sp != null) {
                try { conn.rollback(sp); } catch (SQLException ignored2) {}
            }
        }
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

        String action = request.getParameter("action");
        String redirect = request.getParameter("redirect");
        int renewalId = 0;
        try {
            renewalId = Integer.parseInt(request.getParameter("renewalId").trim());
        } catch (Exception e) {
            setFlashError(session, "Invalid Renewal ID submitted.");
            response.sendRedirect(ctx + "/admin/applications.jsp");
            return;
        }

        if (redirect == null || redirect.trim().isEmpty()) {
            redirect = "/admin/application-detail.jsp?id=" + renewalId;
        }
        String formattedId = String.format("REN-%03d", renewalId);
        DecimalFormat df = new DecimalFormat("#,##0.00");

        try (Connection conn = DBConnection.getConnection()) {
            ensureSchemaColumns(conn);
            conn.setAutoCommit(false);

            try {
                int customerId = 0;
                int vehicleId = 0;
                Integer insuranceId = null;
                String plateNumber = "";
                String currentStatus = "Pending Review";

                String infoSql = "SELECT r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, COALESCE(r.STATUS, 'Pending Review') AS STATUS, v.PLATE_NUMBER " +
                                 "FROM RENEWAL r JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID WHERE r.RENEWAL_ID = ?";
                try (PreparedStatement psInfo = conn.prepareStatement(infoSql)) {
                    psInfo.setInt(1, renewalId);
                    try (ResultSet rs = psInfo.executeQuery()) {
                        if (rs.next()) {
                            customerId = rs.getInt("CUSTOMER_ID");
                            vehicleId = rs.getInt("VEHICLE_ID");
                            int insVal = rs.getInt("INSURANCE_ID");
                            if (!rs.wasNull() && insVal > 0) insuranceId = insVal;
                            currentStatus = rs.getString("STATUS") != null ? rs.getString("STATUS") : "Pending Review";
                            plateNumber = rs.getString("PLATE_NUMBER") != null ? rs.getString("PLATE_NUMBER") : "";
                        }
                    }
                }

                int currentStage = getWorkflowStage(currentStatus);

                // ── LANGKAH 1: APPROVE & SEND QUOTATION ──
                if ("approveQuotation".equals(action)) {
                    if (currentStage != 1) {
                        conn.rollback();
                        setFlashError(session, "Quotation can only be sent while status is 'Pending Review'.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    int agencyId = 0;
                    try { agencyId = Integer.parseInt(request.getParameter("agencyId").trim()); } catch (Exception ignored) {}

                    String insuranceType = request.getParameter("insuranceType");
                    String coverageType = request.getParameter("coverageType");
                    String policyPeriod = request.getParameter("policyPeriod");
                    String totalAmountStr = request.getParameter("totalAmount");
                    String quotationNote = request.getParameter("quotationNote");
                    String openWhatsApp = request.getParameter("openWhatsApp");

                    double totalAmount = 0.0;
                    try { totalAmount = Double.parseDouble(totalAmountStr.trim()); } catch (Exception e) { totalAmount = 0.0; }

                    if (insuranceType == null || insuranceType.trim().isEmpty() || totalAmount <= 0) {
                        conn.rollback();
                        setFlashError(session, "Please select an Insurance Provider and enter a valid Total Amount.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    if (coverageType == null || coverageType.trim().isEmpty()) coverageType = "First Party (Comprehensive)";
                    if (policyPeriod == null || policyPeriod.trim().isEmpty()) policyPeriod = "1 Year";

                    Set<String> insCols = getColumns(conn, "INSURANCE");
                    if (insuranceId != null && insuranceId > 0) {
                        List<String> sets = new ArrayList<>();
                        List<Object> params = new ArrayList<>();
                        if (insCols.contains("AGENCY_ID") && agencyId > 0) { sets.add("AGENCY_ID = ?"); params.add(agencyId); }
                        if (insCols.contains("INSURANCE_TYPE")) { sets.add("INSURANCE_TYPE = ?"); params.add(insuranceType.trim()); }
                        if (insCols.contains("COVERAGE_TYPE")) { sets.add("COVERAGE_TYPE = ?"); params.add(coverageType.trim()); }
                        if (insCols.contains("POLICY_PERIOD")) { sets.add("POLICY_PERIOD = ?"); params.add(policyPeriod.trim()); }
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
                        if (insCols.contains("INSURANCE_TYPE")) { colNames.add("INSURANCE_TYPE"); placeholders.add("?"); params.add(insuranceType.trim()); }
                        if (insCols.contains("COVERAGE_TYPE")) { colNames.add("COVERAGE_TYPE"); placeholders.add("?"); params.add(coverageType.trim()); }
                        if (insCols.contains("POLICY_PERIOD")) { colNames.add("POLICY_PERIOD"); placeholders.add("?"); params.add(policyPeriod.trim()); }
                        if (insCols.contains("PRICE_PER_YEAR")) { colNames.add("PRICE_PER_YEAR"); placeholders.add("?"); params.add(totalAmount); }
                        if (insCols.contains("STATUS")) { colNames.add("STATUS"); placeholders.add("?"); params.add("Quoted"); }

                        String insSql = "INSERT INTO INSURANCE (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
                        try (PreparedStatement psIns = conn.prepareStatement(insSql)) {
                            for (int i = 0; i < params.size(); i++) {
                                Object p = params.get(i);
                                if (p instanceof Integer) psIns.setInt(i + 1, (Integer) p);
                                else if (p instanceof Double) psIns.setDouble(i + 1, (Double) p);
                                else psIns.setString(i + 1, p.toString());
                            }
                            psIns.executeUpdate();
                        }

                        int newInsId = 0;
                        try (PreparedStatement psMax = conn.prepareStatement("SELECT MAX(INSURANCE_ID) FROM INSURANCE");
                             ResultSet rsMax = psMax.executeQuery()) {
                            if (rsMax.next()) newInsId = rsMax.getInt(1);
                        }
                        if (newInsId > 0) {
                            try (PreparedStatement psLink = conn.prepareStatement("UPDATE RENEWAL SET INSURANCE_ID = ? WHERE RENEWAL_ID = ?")) {
                                psLink.setInt(1, newInsId);
                                psLink.setInt(2, renewalId);
                                psLink.executeUpdate();
                            }
                        }
                    }

                    if (quotationNote != null && !quotationNote.trim().isEmpty()) {
                        try (PreparedStatement psRen = conn.prepareStatement(
                                "UPDATE RENEWAL SET STATUS = 'Payment Required', ADMIN_NOTES = ? WHERE RENEWAL_ID = ?")) {
                            psRen.setString(1, quotationNote.trim());
                            psRen.setInt(2, renewalId);
                            psRen.executeUpdate();
                        }
                    } else {
                        try (PreparedStatement psRen = conn.prepareStatement(
                                "UPDATE RENEWAL SET STATUS = 'Payment Required' WHERE RENEWAL_ID = ?")) {
                            psRen.setInt(1, renewalId);
                            psRen.executeUpdate();
                        }
                    }

                    String notifTitle = "Quotation Ready & Payment Required (" + formattedId + ")";
                    String notifMsg = "Your quotation for " + plateNumber + " (" + insuranceType.trim() + " - " +
                                      coverageType.trim() + ", " + policyPeriod.trim() + ") is RM " +
                                      df.format(totalAmount) + ". Please proceed to payment in your Renewal Tracker.";
                    if (quotationNote != null && !quotationNote.trim().isEmpty()) notifMsg += " Note: " + quotationNote.trim();
                    sendCustomerNotification(conn, customerId, renewalId, vehicleId, notifTitle, notifMsg, "payment");

                    conn.commit();
                    if ("true".equalsIgnoreCase(openWhatsApp)) session.setAttribute("triggerWhatsAppForRenewal", renewalId);
                    setFlashSuccess(session, "Step 1 Completed: Quotation " + formattedId + " sent to customer.");

                // ── LANGKAH 3: SETTLE & COMPLETE RENEWAL ──
                } else if ("settleRenewal".equals(action)) {
                    if (currentStage != 3 && currentStage != 4) {
                        conn.rollback();
                        setFlashError(session, "Cannot settle application (Current status: " + currentStatus + "). Customer must complete payment first.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    Date compDate = parseFlexibleDate(request.getParameter("completionDate"));
                    Date insDate = parseFlexibleDate(request.getParameter("insuranceExpiry"));
                    Date rtDate = parseFlexibleDate(request.getParameter("roadTaxExpiry"));

                    List<UploadedDocData> finalFiles = readUploadedFiles(request, "finalDocuments", renewalId);
                    for (UploadedDocData f : finalFiles) {
                        insertAdminDocumentRecord(conn, renewalId, vehicleId, "Official Renewal Certificate", f);
                    }

                    Set<String> vehCols = getColumns(conn, "VEHICLE");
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

                    int rowsUpdated = 0;
                    try (PreparedStatement psRen = conn.prepareStatement(
                            "UPDATE RENEWAL SET STATUS = 'Renewal Completed' WHERE RENEWAL_ID = ?")) {
                        psRen.setInt(1, renewalId);
                        rowsUpdated = psRen.executeUpdate();
                    }

                    if (rowsUpdated == 0) {
                        conn.rollback();
                        setFlashError(session, "Failed to update status for " + formattedId + " (0 rows updated).");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }

                    sendCustomerNotification(conn, customerId, renewalId, vehicleId,
                            "Renewal Completed & Settled (" + formattedId + ")",
                            "Great news! Your insurance & road tax renewal for " + plateNumber +
                            " is now completed. View or download your official documents in Track Status.",
                            "success");

                    conn.commit();

                    String verifiedStatus = "";
                    try (PreparedStatement psVer = conn.prepareStatement("SELECT STATUS FROM RENEWAL WHERE RENEWAL_ID = ?")) {
                        psVer.setInt(1, renewalId);
                        try (ResultSet rsVer = psVer.executeQuery()) {
                            if (rsVer.next()) verifiedStatus = rsVer.getString(1);
                        }
                    }
                    setFlashSuccess(session, "Application " + formattedId + " marked as " + verifiedStatus + "!");

                // ── UPLOAD DOKUMEN TAMBAHAN / MAKLUMAT PICKUP ──
                } else if ("uploadDocs".equals(action)) {
                    String docType = request.getParameter("docType");
                    if (docType == null || docType.trim().isEmpty()) docType = "Official Renewal Document";
                    String pickupNotes = request.getParameter("pickupNotes");

                    List<UploadedDocData> savedFiles = readUploadedFiles(request, "documentFiles", renewalId);
                    for (UploadedDocData f : savedFiles) {
                        insertAdminDocumentRecord(conn, renewalId, vehicleId, docType.trim(), f);
                    }

                    if (pickupNotes != null) {
                        try (PreparedStatement psPick = conn.prepareStatement(
                                "UPDATE RENEWAL SET PICKUP_NOTES = ? WHERE RENEWAL_ID = ?")) {
                            psPick.setString(1, pickupNotes.trim());
                            psPick.setInt(2, renewalId);
                            psPick.executeUpdate();
                        }
                    }

                    String notifTitle = "Renewal Documents & Pickup Update (" + formattedId + ")";
                    String notifMsg = "Admin has updated your renewal documents" +
                                      (!savedFiles.isEmpty() ? " (" + savedFiles.size() + " file attached)" : "") +
                                      (pickupNotes != null && !pickupNotes.trim().isEmpty()
                                          ? ". Premise Pickup Info: " + pickupNotes.trim()
                                          : ". View & download in Track Status.");
                    sendCustomerNotification(conn, customerId, renewalId, vehicleId, notifTitle, notifMsg, "document");

                    conn.commit();
                    setFlashSuccess(session, "Pickup info & additional documents updated for " + formattedId + " and customer notified.");

                // ── SIMPAN NOTA DALAMAN ──
                } else if ("saveNotes".equals(action)) {
                    String adminNotes = request.getParameter("adminNotes");
                    try (PreparedStatement psNote = conn.prepareStatement(
                            "UPDATE RENEWAL SET ADMIN_NOTES = ? WHERE RENEWAL_ID = ?")) {
                        psNote.setString(1, adminNotes != null ? adminNotes.trim() : "");
                        psNote.setInt(2, renewalId);
                        psNote.executeUpdate();
                    }
                    conn.commit();
                    setFlashSuccess(session, "Internal notes saved for " + formattedId + ".");

                // ── TOLAK PERMOHONAN ──
                } else if ("reject".equals(action)) {
                    if (currentStage >= 3 || currentStage == -1) {
                        conn.rollback();
                        setFlashError(session, "Paid or completed applications cannot be rejected.");
                        response.sendRedirect(ctx + redirect);
                        return;
                    }
                    String reason = request.getParameter("reason");
                    String cleanReason = (reason != null && !reason.trim().isEmpty())
                            ? reason.trim() : "Application rejected by Admin.";
                    try (PreparedStatement psRej = conn.prepareStatement(
                            "UPDATE RENEWAL SET STATUS = 'Rejected', ADMIN_NOTES = ? WHERE RENEWAL_ID = ?")) {
                        psRej.setString(1, cleanReason);
                        psRej.setInt(2, renewalId);
                        psRej.executeUpdate();
                    }
                    sendCustomerNotification(conn, customerId, renewalId, vehicleId,
                            "Application Rejected (" + formattedId + ")",
                            "Your renewal request for " + plateNumber + " was rejected. Reason: " + cleanReason,
                            "alert");
                    conn.commit();
                    setFlashSuccess(session, "Application " + formattedId + " has been rejected.");

                // ── PADAM PERMOHONAN ──
                } else if ("deleteApplication".equals(action)) {
                    String[] childTables = {"DOCUMENT", "PAYMENT", "NOTIFICATION"};
                    for (String tbl : childTables) {
                        Savepoint spDel = null;
                        try {
                            spDel = conn.setSavepoint();
                            try (PreparedStatement psDelChild = conn.prepareStatement(
                                    "DELETE FROM " + tbl + " WHERE RENEWAL_ID = ?")) {
                                psDelChild.setInt(1, renewalId);
                                psDelChild.executeUpdate();
                            }
                            conn.releaseSavepoint(spDel);
                        } catch (SQLException ignored) {
                            if (spDel != null) {
                                try { conn.rollback(spDel); } catch (SQLException ignored2) {}
                            }
                        }
                    }
                    try (PreparedStatement psDel = conn.prepareStatement("DELETE FROM RENEWAL WHERE RENEWAL_ID = ?")) {
                        psDel.setInt(1, renewalId);
                        psDel.executeUpdate();
                    }
                    conn.commit();
                    setFlashSuccess(session, "Application " + formattedId + " deleted.");
                    response.sendRedirect(ctx + "/admin/applications.jsp");
                    return;

                } else {
                    conn.rollback();
                    setFlashError(session, "Invalid action: " + action);
                }
            } catch (Exception txEx) {
                try { conn.rollback(); } catch (SQLException ignored) {}
                throw txEx;
            }

        } catch (Exception e) {
            setFlashError(session, "Error processing " + formattedId + ": " + e.getMessage());
        }

        response.sendRedirect(ctx + redirect);
    }
}