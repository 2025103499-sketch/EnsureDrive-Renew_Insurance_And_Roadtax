package com.ensuredrive.controller;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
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

import com.ensuredrive.dao.VehicleDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.model.Insurance;
import com.ensuredrive.model.Vehicle;
import com.ensuredrive.util.DBConnection;

@WebServlet("/VehicleServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024 * 2,
    maxFileSize = 1024 * 1024 * 15,
    maxRequestSize = 1024 * 1024 * 50
)
public class VehicleServlet extends HttpServlet {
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
        String action = request.getParameter("action");
        VehicleDAO vehicleDAO = new VehicleDAO();

        try {
            // ── 1. ADD NEW VEHICLE & INSURANCE ──────────────────────────────────
            if ("add".equalsIgnoreCase(action)) {
                String plateNumber  = request.getParameter("plateNumber");
                String vehicleType  = request.getParameter("vehicleType");
                String brand        = request.getParameter("brand");
                String model        = request.getParameter("model");
                String yearStr      = request.getParameter("vehicleYear");
                String engineCap    = request.getParameter("engineCapacity");
                String provider     = request.getParameter("insuranceType");
                String expiryStr    = request.getParameter("expiryDate");
                String ncdStr       = request.getParameter("ncd");
                String coverageType = request.getParameter("coverageType");

                if (isBlank(plateNumber) || isBlank(brand) || isBlank(model) || isBlank(expiryStr)) {
                    request.setAttribute("addError", "Vehicle registration number, brand, model, and policy expiry date are required.");
                    request.getRequestDispatcher("/customer/add-vehicle.jsp").forward(request, response);
                    return;
                }

                if (vehicleDAO.plateExistsForCustomer(plateNumber, customer.getCustomerId())) {
                    request.setAttribute("addError", "This vehicle (" + plateNumber.trim().toUpperCase() + ") is already registered in your account.");
                    request.getRequestDispatcher("/customer/add-vehicle.jsp").forward(request, response);
                    return;
                }

                int parsedYear = !isBlank(yearStr) ? Integer.parseInt(yearStr.trim()) : LocalDate.now().getYear();
                String cleanCc = !isBlank(engineCap) ? engineCap.trim() : "1500";

                Vehicle v = new Vehicle();
                v.setCustomerId(customer.getCustomerId());
                v.setPlateNumber(plateNumber.trim().toUpperCase());
                v.setVehicleType(!isBlank(vehicleType) ? vehicleType : "Car");
                v.setBrand(brand.trim());
                v.setModel(model.trim());
                v.setVehicleYear(parsedYear);
                v.setEngineCapacity(cleanCc);

                Insurance ins = new Insurance();
                ins.setInsuranceType(!isBlank(provider) ? provider.trim() : "Allianz");
                ins.setExpiryDate(Date.valueOf(expiryStr.trim()));
                ins.setNcd(!isBlank(ncdStr) ? Double.parseDouble(ncdStr.trim()) : 0.0);
                ins.setCoverageType(!isBlank(coverageType) ? coverageType.trim() : "First Party");

                boolean saved = vehicleDAO.addVehicleAndInsurance(v, ins);
                if (saved) {
                    int newVehId = findVehicleIdByPlate(customer.getCustomerId(), v.getPlateNumber());
                    if (newVehId > 0) {
                        saveVehicleGrantFiles(request, newVehId);
                    }

                    request.setAttribute("addDone", true);
                    request.setAttribute("savedPlate", v.getPlateNumber());
                    request.getRequestDispatcher("/customer/add-vehicle.jsp").forward(request, response);
                } else {
                    request.setAttribute("addError", "Failed to save vehicle and insurance details. Please try again.");
                    request.getRequestDispatcher("/customer/add-vehicle.jsp").forward(request, response);
                }
                return;
            }

            // ── 2. DELETE VEHICLE ───────────────────────────────────────────────
            if ("delete".equalsIgnoreCase(action)) {
                int vehicleId = Integer.parseInt(request.getParameter("vehicleId"));

                // Semak sama ada kenderaan masih mempunyai permohonan renewal yang aktif atau sejarah renewal
                String blockReason = checkVehicleRenewalBlock(vehicleId);
                if (blockReason != null) {
                    session.setAttribute("vehError", blockReason);
                    response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
                    return;
                }

                boolean deleted = vehicleDAO.deleteVehicle(vehicleId, customer.getCustomerId());

                if (deleted) {
                    session.setAttribute("vehDeleteSuccess", "Vehicle and associated insurance information deleted successfully.");
                } else {
                    session.setAttribute("vehError", "Unable to delete vehicle record.");
                }
                response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
                return;
            }

            // ── 3. UPDATE VEHICLE & INSURANCE ───────────────────────────────────
            if ("update".equalsIgnoreCase(action)) {
                int vehicleId       = Integer.parseInt(request.getParameter("vehicleId"));
                String plateNumber  = request.getParameter("plateNumber");
                String vehicleType  = request.getParameter("vehicleType");
                String brand        = request.getParameter("brand");
                String model        = request.getParameter("model");
                String yearStr      = request.getParameter("vehicleYear");
                String engineCap    = request.getParameter("engineCapacity");
                String provider     = request.getParameter("insuranceType");
                String expiryStr    = request.getParameter("expiryDate");
                String ncdStr       = request.getParameter("ncd");
                String coverageType = request.getParameter("coverageType");

                if (isBlank(plateNumber) || isBlank(brand) || isBlank(model) || isBlank(yearStr) ||
                    isBlank(engineCap) || isBlank(provider) || isBlank(expiryStr) || isBlank(coverageType)) {
                    session.setAttribute("vehError", "All vehicle and insurance fields are required.");
                    response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
                    return;
                }

                if (vehicleDAO.plateExistsForOther(plateNumber, vehicleId, customer.getCustomerId())) {
                    session.setAttribute("vehError", "Registration number " + plateNumber.toUpperCase() + " is already registered under your account.");
                    response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
                    return;
                }

                Vehicle v = new Vehicle();
                v.setVehicleId(vehicleId);
                v.setCustomerId(customer.getCustomerId());
                v.setPlateNumber(plateNumber.trim().toUpperCase());
                v.setVehicleType(vehicleType);
                v.setBrand(brand.trim());
                v.setModel(model.trim());
                v.setVehicleYear(Integer.parseInt(yearStr.trim()));
                v.setEngineCapacity(engineCap.trim());

                Insurance ins = new Insurance();
                ins.setVehicleId(vehicleId);
                ins.setInsuranceType(provider.trim());
                ins.setExpiryDate(Date.valueOf(expiryStr.trim()));
                ins.setNcd(isBlank(ncdStr) ? 0.0 : Double.parseDouble(ncdStr.trim()));
                ins.setCoverageType(coverageType.trim());

                boolean updated = vehicleDAO.updateVehicleAndInsurance(v, ins);
                if (updated) {
                    saveVehicleGrantFiles(request, vehicleId);
                    session.setAttribute("vehEditSuccess", "Vehicle information updated successfully.");
                } else {
                    session.setAttribute("vehError", "Failed to update vehicle information.");
                }
                response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
            }

        } catch (NumberFormatException e) {
            if ("add".equalsIgnoreCase(action)) {
                request.setAttribute("addError", "Invalid numeric format for Year of Manufacture.");
                request.getRequestDispatcher("/customer/add-vehicle.jsp").forward(request, response);
            } else {
                session.setAttribute("vehError", "Invalid numeric format for Year or Engine Capacity.");
                response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
            }
        } catch (SQLException e) {
            e.printStackTrace();
            if ("add".equalsIgnoreCase(action)) {
                request.setAttribute("addError", "Database error: " + e.getMessage());
                request.getRequestDispatcher("/customer/add-vehicle.jsp").forward(request, response);
            } else {
                // Tukar ralat foreign key kepada mesej mesra jika masih berlaku
                String sqlState = e.getSQLState();
                if ("23503".equals(sqlState)) {
                    session.setAttribute("vehError", "Cannot delete this vehicle because it is linked to existing renewal records or documents.");
                } else {
                    session.setAttribute("vehError", "Database error: " + e.getMessage());
                }
                response.sendRedirect(request.getContextPath() + "/customer/vehicles.jsp");
            }
        }
    }

    /**
     * Memulangkan mesej ralat mesra jika kenderaan tidak boleh dipadam kerana
     * masih dalam proses renewal atau mempunyai rekod sejarah renewal/dokumen.
     * Memulangkan null jika kenderaan selamat untuk dipadam.
     */
    private String checkVehicleRenewalBlock(int vehicleId) throws SQLException {
        try (Connection conn = DBConnection.getConnection()) {
            // 1. Semak jika ada permohonan renewal yang masih aktif
            String activeSql = "SELECT COUNT(*) FROM RENEWAL WHERE VEHICLE_ID = ? " +
                               "AND UPPER(COALESCE(STATUS, '')) NOT IN ('RENEWAL COMPLETED', 'COMPLETED', 'REJECTED')";
            try (PreparedStatement ps = conn.prepareStatement(activeSql)) {
                ps.setInt(1, vehicleId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        return "Cannot delete this vehicle because it currently has an active renewal in progress.";
                    }
                }
            }

            // 2. Semak jika ada sejarah renewal lama (Completed / Rejected)
            String historySql = "SELECT COUNT(*) FROM RENEWAL WHERE VEHICLE_ID = ?";
            try (PreparedStatement ps = conn.prepareStatement(historySql)) {
                ps.setInt(1, vehicleId);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        return "Cannot delete this vehicle because it is linked to past renewal records or documents.";
                    }
                }
            }
        }
        return null;
    }

    private int findVehicleIdByPlate(int customerId, String plate) {
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement("SELECT MAX(VEHICLE_ID) FROM VEHICLE WHERE CUSTOMER_ID = ? AND PLATE_NUMBER = ?")) {
            ps.setInt(1, customerId);
            ps.setString(2, plate);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) return rs.getInt(1);
            }
        } catch (SQLException ignored) {}
        return 0;
    }

    private void saveVehicleGrantFiles(HttpServletRequest request, int vehicleId) {
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith("multipart/")) return;

        try (Connection conn = DBConnection.getConnection()) {
            Set<String> cols = new HashSet<>();
            boolean renewalIdNotNull = false;

            try (PreparedStatement psM = conn.prepareStatement(
                    "SELECT column_name, is_nullable FROM information_schema.columns WHERE table_schema = 'public' AND LOWER(table_name) = 'document'");
                 ResultSet rsM = psM.executeQuery()) {
                while (rsM.next()) {
                    String colName = rsM.getString(1).toUpperCase();
                    String nullable = rsM.getString(2);
                    cols.add(colName);
                    if ("RENEWAL_ID".equals(colName) && "NO".equalsIgnoreCase(nullable)) {
                        renewalIdNotNull = true;
                    }
                }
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
            // Pastikan RENEWAL_ID membenarkan NULL supaya dokumen kenderaan boleh disimpan sebelum permohonan renewal dibuat
            if (renewalIdNotNull) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE DOCUMENT ALTER COLUMN RENEWAL_ID DROP NOT NULL");
                } catch (SQLException ignored) {}
            }

            File uploadDir = Paths.get(System.getProperty("user.home"), "ensuredrive_uploads", "documents").toFile();
            if (!uploadDir.exists()) uploadDir.mkdirs();

            String[] docTypes = request.getParameterValues("docTypes");
            String fallbackDocType = request.getParameter("docType");
            int fileIdx = 0;

            Collection<Part> parts = request.getParts();
            for (Part part : parts) {
                if (!"geranFile".equals(part.getName()) || part.getSize() <= 0) continue;

                String submitted = part.getSubmittedFileName();
                if (submitted == null || submitted.trim().isEmpty()) continue;

                String resolvedDocType = "Vehicle Registration Card (VOC / Geran)";
                if (docTypes != null && fileIdx < docTypes.length && !isBlank(docTypes[fileIdx])) {
                    resolvedDocType = docTypes[fileIdx].trim();
                } else if (!isBlank(fallbackDocType)) {
                    resolvedDocType = fallbackDocType.trim();
                }
                fileIdx++;

                String originalName = Paths.get(submitted).getFileName().toString();
                String safeName = System.currentTimeMillis() + "_" + fileIdx + "_VEH" + vehicleId + "_" +
                                  originalName.replaceAll("[^a-zA-Z0-9._-]", "_");
                File targetFile = new File(uploadDir, safeName);

                try (InputStream in = part.getInputStream()) {
                    Files.copy(in, targetFile.toPath(), StandardCopyOption.REPLACE_EXISTING);
                }

                String sql = "INSERT INTO DOCUMENT (VEHICLE_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, UPLOADED_BY) " +
                             "VALUES (?, ?, ?, ?, 'CUSTOMER')";
                try (PreparedStatement psIns = conn.prepareStatement(sql)) {
                    psIns.setInt(1, vehicleId);
                    psIns.setString(2, resolvedDocType);
                    psIns.setString(3, originalName);
                    psIns.setString(4, safeName);
                    psIns.executeUpdate();
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    private boolean isBlank(String val) {
        return val == null || val.trim().isEmpty();
    }
}