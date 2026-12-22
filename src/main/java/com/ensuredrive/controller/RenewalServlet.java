package com.ensuredrive.controller;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.time.LocalDate;
import java.util.Collection;
import java.util.HashSet;
import java.util.Set;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;

import com.ensuredrive.dao.RenewalDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.util.DBConnection;
import com.ensuredrive.util.EmailService;

@WebServlet("/RenewalServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024 * 2,
    maxFileSize = 1024 * 1024 * 15,
    maxRequestSize = 1024 * 1024 * 50
)
public class RenewalServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        if (session == null || session.getAttribute("customer") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
            return;
        }

        Customer customer = (Customer) session.getAttribute("customer");
        String vehicleIdStr = request.getParameter("vehicleId");
        String renewalType = request.getParameter("renewalType");

        if (vehicleIdStr == null || vehicleIdStr.trim().isEmpty()) {
            request.setAttribute("submitError", "Please select an eligible vehicle to proceed.");
            request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
            return;
        }

        try {
            int vehicleId = Integer.parseInt(vehicleIdStr.trim());
            boolean hasNewUploads = hasUploadedParts(request);

            String eligibilityError = validateVehicleRenewalEligibility(vehicleId, hasNewUploads);
            if (eligibilityError != null) {
                request.setAttribute("submitError", eligibilityError);
                request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
                return;
            }

            RenewalDAO renewalDAO = new RenewalDAO();
            if (renewalDAO.hasActiveApplication(vehicleId)) {
                request.setAttribute("submitError", "This vehicle already has an active renewal application currently in progress.");
                request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
                return;
            }

            boolean submitted = renewalDAO.submitRenewalApplication(customer.getCustomerId(), vehicleId, renewalType);
            if (submitted) {
                int renewalId = linkAndSaveAllDocumentsForRenewal(request, customer.getCustomerId(), vehicleId);

                // Send confirmation email to Customer & alert email to Admin asynchronously
                try {
                    if (renewalId > 0) {
                        String plateNumber = getPlateNumber(vehicleId);
                        String baseUrl = EmailService.getBaseUrl(request);
                        EmailService.sendApplicationSubmittedCustomer(
                                customer.getEmail(), customer.getName(), renewalId, plateNumber, baseUrl);
                        EmailService.sendApplicationSubmittedAdmin(
                                customer.getName(), customer.getEmail(), renewalId, plateNumber, baseUrl);
                    }
                } catch (Exception emailEx) {
                    System.err.println("[RenewalServlet] Failed to queue notification emails: " + emailEx.getMessage());
                }

                request.setAttribute("renewalSubmitted", true);
                request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
            } else {
                request.setAttribute("submitError", "Unable to submit your renewal application. Please try again.");
                request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
            }

        } catch (NumberFormatException e) {
            request.setAttribute("submitError", "Invalid vehicle selection.");
            request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("submitError", "Database error: " + e.getMessage());
            request.getRequestDispatcher("/customer/renewal.jsp").forward(request, response);
        }
    }

    private String getPlateNumber(int vehicleId) {
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT PLATE_NUMBER FROM VEHICLE WHERE VEHICLE_ID = ?")) {
            ps.setInt(1, vehicleId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next() && rs.getString("PLATE_NUMBER") != null) {
                    return rs.getString("PLATE_NUMBER").trim();
                }
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
        return "N/A";
    }

    private boolean hasUploadedParts(HttpServletRequest request) {
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith("multipart/")) {
            return false;
        }
        try {
            for (Part part : request.getParts()) {
                if ("renewalDocFile".equals(part.getName()) && part.getSize() > 0 &&
                    part.getSubmittedFileName() != null && !part.getSubmittedFileName().trim().isEmpty()) {
                    return true;
                }
            }
        } catch (Exception ignored) {}
        return false;
    }

    private String validateVehicleRenewalEligibility(int vehicleId, boolean hasNewUploads) throws SQLException {
        LocalDate today = LocalDate.now();
        int currentYear = today.getYear();
        LocalDate renewalWindowLimit = today.plusDays(60);

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement psVeh = conn.prepareStatement(
                    "SELECT VEHICLE_YEAR FROM VEHICLE WHERE VEHICLE_ID = ?")) {
                psVeh.setInt(1, vehicleId);
                try (ResultSet rs = psVeh.executeQuery()) {
                    if (rs.next()) {
                        int vehYear = rs.getInt("VEHICLE_YEAR");
                        if (vehYear >= currentYear) {
                            return "Current-year vehicle (" + vehYear + ") cannot be renewed yet because first-year coverage is still active.";
                        }
                    }
                }
            }

            try (PreparedStatement psIns = conn.prepareStatement(
                    "SELECT EXPIRY_DATE FROM INSURANCE WHERE VEHICLE_ID = ? ORDER BY INSURANCE_ID DESC")) {
                psIns.setInt(1, vehicleId);
                try (ResultSet rs = psIns.executeQuery()) {
                    if (rs.next()) {
                        Date exp = rs.getDate("EXPIRY_DATE");
                        if (exp != null && exp.toLocalDate().isAfter(renewalWindowLimit)) {
                            return "Your policy is still active until " + exp.toString() + ". Renewal is only allowed within 60 days before expiry.";
                        }
                    }
                }
            }

            if (!hasNewUploads) {
                try (PreparedStatement psDoc = conn.prepareStatement(
                        "SELECT COUNT(*) FROM DOCUMENT WHERE VEHICLE_ID = ? AND COALESCE(UPLOADED_BY, 'CUSTOMER') = 'CUSTOMER'")) {
                    psDoc.setInt(1, vehicleId);
                    try (ResultSet rs = psDoc.executeQuery()) {
                        if (rs.next() && rs.getInt(1) == 0) {
                            return "Please upload at least one supporting document (e.g., Vehicle Grant / Geran) before applying for renewal.";
                        }
                    }
                }
            }
        }
        return null;
    }

    private int linkAndSaveAllDocumentsForRenewal(HttpServletRequest request, int customerId, int vehicleId) {
        int latestRenewalId = 0;
        try (Connection conn = DBConnection.getConnection()) {
            ensureDocumentColumns(conn);

            try (PreparedStatement psMax = conn.prepareStatement(
                    "SELECT MAX(RENEWAL_ID) FROM RENEWAL WHERE CUSTOMER_ID = ? AND VEHICLE_ID = ?")) {
                psMax.setInt(1, customerId);
                psMax.setInt(2, vehicleId);
                try (ResultSet rs = psMax.executeQuery()) {
                    if (rs.next()) latestRenewalId = rs.getInt(1);
                }
            }
            if (latestRenewalId <= 0) return 0;

            // A. Link existing vehicle documents (including binary FILE_DATA if present)
            try (PreparedStatement psUpd = conn.prepareStatement(
                    "UPDATE DOCUMENT SET RENEWAL_ID = ? " +
                    "WHERE VEHICLE_ID = ? AND RENEWAL_ID IS NULL AND COALESCE(UPLOADED_BY, 'CUSTOMER') = 'CUSTOMER'")) {
                psUpd.setInt(1, latestRenewalId);
                psUpd.setInt(2, vehicleId);
                int updated = psUpd.executeUpdate();

                if (updated == 0) {
                    String copySql = "INSERT INTO DOCUMENT (RENEWAL_ID, VEHICLE_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, FILE_DATA, UPLOADED_BY) " +
                                     "SELECT DISTINCT ON (FILE_PATH) ?, VEHICLE_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, FILE_DATA, 'CUSTOMER' " +
                                     "FROM DOCUMENT WHERE VEHICLE_ID = ? AND COALESCE(UPLOADED_BY, 'CUSTOMER') = 'CUSTOMER'";
                    try (PreparedStatement psCopy = conn.prepareStatement(copySql)) {
                        psCopy.setInt(1, latestRenewalId);
                        psCopy.setInt(2, vehicleId);
                        psCopy.executeUpdate();
                    }
                }
            }

            // B. Save newly uploaded files into PostgreSQL FILE_DATA (BYTEA)
            String contentType = request.getContentType();
            if (contentType != null && contentType.toLowerCase().startsWith("multipart/")) {
                String[] docTypes = request.getParameterValues("renewalDocTypes");
                int fileIdx = 0;

                Collection<Part> parts = request.getParts();
                for (Part part : parts) {
                    if (!"renewalDocFile".equals(part.getName()) || part.getSize() <= 0) continue;

                    String submitted = part.getSubmittedFileName();
                    if (submitted == null || submitted.trim().isEmpty()) continue;

                    String resolvedType = (docTypes != null && fileIdx < docTypes.length && docTypes[fileIdx] != null && !docTypes[fileIdx].trim().isEmpty())
                            ? docTypes[fileIdx].trim()
                            : "Supporting Document";
                    fileIdx++;

                    String originalName = Paths.get(submitted).getFileName().toString();
                    String safeName = System.currentTimeMillis() + "_" + fileIdx + "_REN" + latestRenewalId + "_" +
                                      originalName.replaceAll("[^a-zA-Z0-9._-]", "_");
                    String readableSize = formatFileSize(part.getSize());

                    byte[] fileBytes;
                    try (InputStream in = part.getInputStream()) {
                        fileBytes = in.readAllBytes();
                    }

                    String insSql = "INSERT INTO DOCUMENT (RENEWAL_ID, VEHICLE_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, FILE_DATA, UPLOADED_BY) " +
                                    "VALUES (?, ?, ?, ?, ?, ?, ?, 'CUSTOMER')";
                    try (PreparedStatement psIns = conn.prepareStatement(insSql)) {
                        psIns.setInt(1, latestRenewalId);
                        psIns.setInt(2, vehicleId);
                        psIns.setString(3, resolvedType);
                        psIns.setString(4, originalName);
                        psIns.setString(5, safeName);
                        psIns.setString(6, readableSize);
                        psIns.setBytes(7, fileBytes);
                        psIns.executeUpdate();
                    }
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
        return latestRenewalId;
    }

    private String formatFileSize(long bytes) {
        if (bytes < 1024) return bytes + " B";
        int exp = (int) (Math.log(bytes) / Math.log(1024));
        char pre = "KMGTPE".charAt(exp - 1);
        return String.format("%.1f %sB", bytes / Math.pow(1024, exp), pre);
    }

    private void ensureDocumentColumns(Connection conn) {
        try {
            Set<String> cols = new HashSet<>();
            try (PreparedStatement ps = conn.prepareStatement(
                    "SELECT column_name FROM information_schema.columns WHERE table_schema = 'public' AND LOWER(table_name) = 'document'");
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) cols.add(rs.getString(1).toUpperCase());
            }
            if (!cols.contains("VEHICLE_ID")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS VEHICLE_ID INTEGER");
                } catch (SQLException ignored) {}
            }
            if (!cols.contains("UPLOADED_BY")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS UPLOADED_BY VARCHAR(20)");
                } catch (SQLException ignored) {}
            }
            if (!cols.contains("FILE_DATA")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ADD COLUMN IF NOT EXISTS FILE_DATA BYTEA");
                } catch (SQLException ignored) {}
            }
        } catch (SQLException ignored) {}
    }
}