package com.ensuredrive.controller;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.HashMap;
import java.util.Map;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import jakarta.servlet.http.Part;

import com.ensuredrive.dao.CustomerDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.util.DBConnection;

@WebServlet("/ProfileServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024,
    maxFileSize = 1024 * 1024 * 10,
    maxRequestSize = 1024 * 1024 * 15
)
public class ProfileServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private void ensureProfileImageColumn(Connection conn) {
        String checkSql = "SELECT COUNT(*) FROM information_schema.columns WHERE table_schema = 'public' AND LOWER(table_name) = 'customer' AND LOWER(column_name) = 'profile_image'";
        try (PreparedStatement ps = conn.prepareStatement(checkSql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next() && rs.getInt(1) == 0) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE CUSTOMER ADD COLUMN IF NOT EXISTS PROFILE_IMAGE VARCHAR(500)");
                }
            }
        } catch (SQLException ignored) {}
    }

    private void saveProfileImageToDb(int customerId, String fileName) {
        try (Connection conn = DBConnection.getConnection()) {
            ensureProfileImageColumn(conn);
            try (PreparedStatement ps = conn.prepareStatement(
                    "UPDATE CUSTOMER SET PROFILE_IMAGE = ? WHERE CUSTOMER_ID = ?")) {
                if (fileName == null || fileName.trim().isEmpty()) {
                    ps.setNull(1, java.sql.Types.VARCHAR);
                } else {
                    ps.setString(1, fileName.trim());
                }
                ps.setInt(2, customerId);
                ps.executeUpdate();
            }
        } catch (SQLException ignored) {}
    }

    private String storeUploadedImage(HttpServletRequest request, String partName, int customerId)
            throws IOException, ServletException {
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase().startsWith("multipart/")) {
            return null;
        }

        Part filePart = null;
        try {
            filePart = request.getPart(partName);
        } catch (Exception ignored) {}

        if (filePart == null || filePart.getSize() <= 0) {
            return null;
        }

        String submitted = filePart.getSubmittedFileName();
        if (submitted == null || submitted.trim().isEmpty()) {
            return null;
        }

        String origName = Paths.get(submitted).getFileName().toString();
        String ext = ".jpg";
        int dotIdx = origName.lastIndexOf('.');
        if (dotIdx >= 0) {
            ext = origName.substring(dotIdx).toLowerCase();
        }
        if (!ext.equals(".jpg") && !ext.equals(".jpeg") && !ext.equals(".png")) {
            return null;
        }

        String savedFileName = "CUST_" + customerId + "_" + System.currentTimeMillis() + ext;
        File persistentDir = ProfileImageServlet.getPersistentProfileDir();
        File targetFile = new File(persistentDir, savedFileName);

        try (InputStream in = filePart.getInputStream()) {
            Files.copy(in, targetFile.toPath(), StandardCopyOption.REPLACE_EXISTING);
        }

        String webappPath = getServletContext().getRealPath("/uploads/profiles");
        if (webappPath != null) {
            File webDir = new File(webappPath);
            if (!webDir.exists()) webDir.mkdirs();
            try {
                Files.copy(targetFile.toPath(), new File(webDir, savedFileName).toPath(), StandardCopyOption.REPLACE_EXISTING);
            } catch (IOException ignored) {}
        }

        return savedFileName;
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);

        if (session == null || session.getAttribute("customer") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
            return;
        }

        Customer currentCustomer = (Customer) session.getAttribute("customer");
        String action = request.getParameter("action");
        CustomerDAO customerDAO = new CustomerDAO();

        try {
            if ("delete".equalsIgnoreCase(action)) {
                boolean deleted = customerDAO.deleteCustomer(currentCustomer.getCustomerId());
                if (deleted) {
                    session.invalidate();
                    request.setAttribute("success", "Your account has been permanently deleted.");
                    request.getRequestDispatcher("/login.jsp?tab=customer").forward(request, response);
                } else {
                    request.setAttribute("deleteError", "Unable to delete account. Please try again.");
                    request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);
                }
                return;
            }

            // Default action: update profile (Save Changes dalam Edit Mode)
            String name         = request.getParameter("name");
            String phone        = request.getParameter("phone");
            String email        = request.getParameter("email");
            String idNumber     = request.getParameter("idNumber");
            String ageStr       = request.getParameter("age");
            String address      = request.getParameter("address");
            String removePicFlg = request.getParameter("removePicFlag");

            Map<String, String> fieldErrors = new HashMap<>();

            if (isBlank(name)) {
                fieldErrors.put("name", "Full name is required.");
            }
            if (isBlank(phone)) {
                fieldErrors.put("phone", "Phone number is required.");
            } else if (!phone.replaceAll("\\s+", "").matches("^[0-9+\\-]{8,15}$")) {
                fieldErrors.put("phone", "Please enter a valid phone number.");
            }

            if (isBlank(email)) {
                fieldErrors.put("email", "Email address is required.");
            } else if (!email.trim().matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
                fieldErrors.put("email", "Please enter a valid email address.");
            } else if (customerDAO.emailExistsForOther(email, currentCustomer.getCustomerId())) {
                fieldErrors.put("email", "This email address is already in use. Please use a different email.");
            }

            if (isBlank(idNumber)) {
                fieldErrors.put("idNumber", "Identification number is required.");
            } else if (!idNumber.trim().matches("^\\d{6}-\\d{2}-\\d{4}$")) {
                fieldErrors.put("idNumber", "Please enter a valid identification number (YYMMDD-ST-NNNN).");
            } else if (customerDAO.icExistsForOther(idNumber, currentCustomer.getCustomerId())) {
                fieldErrors.put("idNumber", "This MyKad number is already registered to another account.");
            }

            Integer age = null;
            if (isBlank(ageStr)) {
                fieldErrors.put("age", "Age is required.");
            } else {
                try {
                    age = Integer.parseInt(ageStr.trim());
                    if (age < 18) {
                        fieldErrors.put("age", "Applicant must be at least 18 years old.");
                    }
                } catch (NumberFormatException e) {
                    fieldErrors.put("age", "Please enter a valid numeric age.");
                }
            }

            if (isBlank(address)) {
                fieldErrors.put("address", "Home address is required.");
            }

            if (!fieldErrors.isEmpty()) {
                request.setAttribute("editing", true);
                request.setAttribute("fieldErrors", fieldErrors);
                request.setAttribute("saveError", "Please fix the highlighted errors before saving.");
                request.setAttribute("draftName", name);
                request.setAttribute("draftPhone", phone);
                request.setAttribute("draftEmail", email);
                request.setAttribute("draftIdNum", idNumber);
                request.setAttribute("draftAge", ageStr);
                request.setAttribute("draftAddress", address);
                request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);
                return;
            }

            // Simpan gambar jika dimuat naik atau dipadam semasa Edit Mode
            String uploadedInEdit = storeUploadedImage(request, "profilePicEditFile", currentCustomer.getCustomerId());
            if (uploadedInEdit != null) {
                saveProfileImageToDb(currentCustomer.getCustomerId(), uploadedInEdit);
                session.setAttribute("customerProfilePicSession", uploadedInEdit);
            } else if ("true".equalsIgnoreCase(removePicFlg)) {
                saveProfileImageToDb(currentCustomer.getCustomerId(), null);
                session.setAttribute("customerProfilePicSession", "");
            }

            // Kemas kini objek Customer & PostgreSQL Database
            currentCustomer.setName(name.trim());
            currentCustomer.setPhoneNum(phone.trim());
            currentCustomer.setEmail(email.trim());
            currentCustomer.setIdentityCardNum(idNumber.trim());
            currentCustomer.setAge(age);
            currentCustomer.setAddress(address.trim());

            boolean updated = customerDAO.updateCustomer(currentCustomer);
            if (updated) {
                session.setAttribute("customer", currentCustomer);
                session.setAttribute("userName", currentCustomer.getName());
                session.setAttribute("userEmail", currentCustomer.getEmail());
                request.setAttribute("saveSuccess", "Profile updated successfully.");
            } else {
                request.setAttribute("saveError", "Failed to update profile. Please try again.");
            }

            request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("editing", true);
            request.setAttribute("saveError", "Database error: " + e.getMessage());
            request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);
        }
    }

    private boolean isBlank(String val) {
        return val == null || val.trim().isEmpty();
    }
}