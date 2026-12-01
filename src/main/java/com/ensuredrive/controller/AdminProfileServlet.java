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

import com.ensuredrive.model.Employee;
import com.ensuredrive.util.DBConnection;

@WebServlet("/AdminProfileServlet")
@MultipartConfig(
    fileSizeThreshold = 1024 * 1024,
    maxFileSize = 1024 * 1024 * 10,
    maxRequestSize = 1024 * 1024 * 15
)
public class AdminProfileServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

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

    private void ensureProfileImageColumn(Connection conn, String tableName) {
        Set<String> cols = getColumns(conn, tableName);
        if (!cols.isEmpty() && !cols.contains("PROFILE_IMAGE")) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate("ALTER TABLE " + tableName + " ADD COLUMN IF NOT EXISTS PROFILE_IMAGE VARCHAR(500)");
            } catch (SQLException ignored) {}
        }
    }

    private void updateAdminImageInDb(int empId, String email, String fileName) {
        try (Connection conn = DBConnection.getConnection()) {
            ensureProfileImageColumn(conn, "EMPLOYEE");
            Set<String> empCols = getColumns(conn, "EMPLOYEE");
            if (!empCols.isEmpty()) {
                String sql = empId > 0
                        ? "UPDATE EMPLOYEE SET PROFILE_IMAGE = ? WHERE EMPLOYEE_ID = ?"
                        : "UPDATE EMPLOYEE SET PROFILE_IMAGE = ? WHERE UPPER(EMAIL) = UPPER(?)";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    if (fileName == null) ps.setNull(1, java.sql.Types.VARCHAR);
                    else ps.setString(1, fileName);
                    if (empId > 0) ps.setInt(2, empId);
                    else ps.setString(2, email);
                    ps.executeUpdate();
                }
            }

            ensureProfileImageColumn(conn, "ADMIN");
            Set<String> admCols = getColumns(conn, "ADMIN");
            if (!admCols.isEmpty()) {
                String sql = empId > 0
                        ? "UPDATE ADMIN SET PROFILE_IMAGE = ? WHERE ADMIN_ID = ?"
                        : "UPDATE ADMIN SET PROFILE_IMAGE = ? WHERE UPPER(EMAIL) = UPPER(?)";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    if (fileName == null) ps.setNull(1, java.sql.Types.VARCHAR);
                    else ps.setString(1, fileName);
                    if (empId > 0) ps.setInt(2, empId);
                    else ps.setString(2, email);
                    ps.executeUpdate();
                }
            }
        } catch (SQLException ignored) {}
    }

    private String storeUploadedImage(HttpServletRequest request, String partName, int empId)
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
        if (dotIdx >= 0) ext = origName.substring(dotIdx).toLowerCase();

        if (!ext.equals(".jpg") && !ext.equals(".jpeg") && !ext.equals(".png")) {
            return null;
        }

        String savedFileName = "ADM_" + empId + "_" + System.currentTimeMillis() + ext;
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
        String ctx = request.getContextPath();

        Object adminObj = (session != null)
                ? (session.getAttribute("employee") != null ? session.getAttribute("employee") : session.getAttribute("admin"))
                : null;
        if (adminObj == null) {
            response.sendRedirect(ctx + "/login.jsp?tab=admin");
            return;
        }

        Employee adminUser = (Employee) adminObj;
        String action = request.getParameter("action");

        try {
            if ("updateProfile".equalsIgnoreCase(action)) {
                String name         = request.getParameter("name") != null ? request.getParameter("name").trim() : "";
                String phone        = request.getParameter("phone") != null ? request.getParameter("phone").trim() : "";
                String email        = request.getParameter("email") != null ? request.getParameter("email").trim() : "";
                String removePicFlg = request.getParameter("removePicFlag");

                if (name.isEmpty() || email.isEmpty()) {
                    session.setAttribute("adminProfileError", "Name and email are required.");
                    response.sendRedirect(ctx + "/admin/profile.jsp");
                    return;
                }

                // Simpan atau padam gambar jika diubah semasa Edit Mode
                String uploadedFile = storeUploadedImage(request, "profilePicEditFile", adminUser.getEmployeeId());
                if (uploadedFile != null) {
                    updateAdminImageInDb(adminUser.getEmployeeId(), email, uploadedFile);
                    session.setAttribute("adminProfilePicSession", uploadedFile);
                } else if ("true".equalsIgnoreCase(removePicFlg)) {
                    updateAdminImageInDb(adminUser.getEmployeeId(), email, null);
                    session.setAttribute("adminProfilePicSession", "");
                }

                try (Connection conn = DBConnection.getConnection()) {
                    Set<String> empCols = getColumns(conn, "EMPLOYEE");
                    if (!empCols.isEmpty()) {
                        String nameCol = empCols.contains("EMPLOYEE_NAME") ? "EMPLOYEE_NAME" : "NAME";
                        String phoneCol = empCols.contains("PHONE_NUM") ? "PHONE_NUM" :
                                         (empCols.contains("PHONE_NUMBER") ? "PHONE_NUMBER" :
                                         (empCols.contains("PHONE") ? "PHONE" : null));

                        String sql = (phoneCol != null)
                                ? "UPDATE EMPLOYEE SET " + nameCol + " = ?, EMAIL = ?, " + phoneCol + " = ? WHERE EMPLOYEE_ID = ?"
                                : "UPDATE EMPLOYEE SET " + nameCol + " = ?, EMAIL = ? WHERE EMPLOYEE_ID = ?";
                        try (PreparedStatement ps = conn.prepareStatement(sql)) {
                            ps.setString(1, name);
                            ps.setString(2, email);
                            if (phoneCol != null) {
                                ps.setString(3, phone);
                                ps.setInt(4, adminUser.getEmployeeId());
                            } else {
                                ps.setInt(3, adminUser.getEmployeeId());
                            }
                            ps.executeUpdate();
                        }
                    }
                }

                adminUser.setEmployeeName(name);
                adminUser.setEmail(email);
                session.setAttribute("employee", adminUser);
                session.setAttribute("adminPhoneSession", phone);
                session.setAttribute("adminProfileSaved", Boolean.TRUE);
                response.sendRedirect(ctx + "/admin/profile.jsp");
                return;
            }

        } catch (Exception e) {
            session.setAttribute("adminProfileError", "Error updating admin profile: " + e.getMessage());
        }

        response.sendRedirect(ctx + "/admin/profile.jsp");
    }
}