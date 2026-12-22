package com.ensuredrive.controller;

import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.HashMap;
import java.util.HashSet;
import java.util.Iterator;
import java.util.Locale;
import java.util.Map;
import java.util.Set;

import javax.imageio.IIOImage;
import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.ImageWriteParam;
import javax.imageio.ImageWriter;
import javax.imageio.stream.ImageInputStream;
import javax.imageio.stream.ImageOutputStream;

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
    fileSizeThreshold = 512 * 1024,
    maxFileSize = 10 * 1024 * 1024,
    maxRequestSize = 12 * 1024 * 1024
)
public class ProfileServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;
    private static final long MAX_RAW_IMAGE_BYTES = 10L * 1024L * 1024L;
    private static final int SKIP_REENCODE_BYTES = 200 * 1024;
    private static final int MAX_IMAGE_DIM = 512;
    private static final long MAX_SAFE_PIXELS = 25_000_000L;
    private static final float JPEG_QUALITY = 0.82f;

    private static volatile boolean schemaChecked = false;
    private static volatile boolean hasProfileImgCol = false;
    private static volatile boolean hasProfileImgDataCol = false;
    private static final Object SCHEMA_LOCK = new Object();

    private static class ProcessedImage {
        String fileName;
        byte[] bytes;
        String errorMessage;

        static ProcessedImage ok(String fileName, byte[] bytes) {
            ProcessedImage res = new ProcessedImage();
            res.fileName = fileName;
            res.bytes = bytes;
            return res;
        }

        static ProcessedImage error(String message) {
            ProcessedImage res = new ProcessedImage();
            res.errorMessage = message;
            return res;
        }
    }

    private void ensureProfileImageColumnsOnce(Connection conn) {
        if (schemaChecked) return;
        synchronized (SCHEMA_LOCK) {
            if (schemaChecked) return;

            Set<String> cols = new HashSet<>();
            String checkSql = "SELECT column_name FROM information_schema.columns " +
                              "WHERE table_schema = current_schema() " +
                              "AND LOWER(table_name) = 'customer' " +
                              "AND LOWER(column_name) IN ('profile_image', 'profile_image_data')";
            try (PreparedStatement ps = conn.prepareStatement(checkSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    cols.add(rs.getString(1).toUpperCase(Locale.US));
                }
            } catch (SQLException e) {
                System.err.println("[ProfileServlet] Metadata read failed: " + e.getMessage());
                return;
            }

            if (!cols.contains("PROFILE_IMAGE")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE CUSTOMER ADD COLUMN IF NOT EXISTS PROFILE_IMAGE VARCHAR(500)");
                    cols.add("PROFILE_IMAGE");
                } catch (SQLException e) {
                    System.err.println("[ProfileServlet] Could not add PROFILE_IMAGE column: " + e.getMessage());
                }
            }

            if (!cols.contains("PROFILE_IMAGE_DATA")) {
                try (Statement st = conn.createStatement()) {
                    st.executeUpdate("ALTER TABLE CUSTOMER ADD COLUMN IF NOT EXISTS PROFILE_IMAGE_DATA BYTEA");
                    cols.add("PROFILE_IMAGE_DATA");
                } catch (SQLException e) {
                    System.err.println("[ProfileServlet] Could not add PROFILE_IMAGE_DATA column: " + e.getMessage());
                }
            }

            hasProfileImgCol = cols.contains("PROFILE_IMAGE");
            hasProfileImgDataCol = cols.contains("PROFILE_IMAGE_DATA");
            ProfileImageServlet.setHasImageDataCol(hasProfileImgDataCol);
            schemaChecked = true;
        }
    }

    private ProcessedImage readAndOptimizeImage(HttpServletRequest request, String partName, int customerId)
            throws IOException, ServletException {
        String contentType = request.getContentType();
        if (contentType == null || !contentType.toLowerCase(Locale.US).startsWith("multipart/")) {
            return null;
        }

        Part filePart = request.getPart(partName);
        if (filePart == null || filePart.getSize() <= 0) {
            return null;
        }

        String submitted = filePart.getSubmittedFileName();
        if (submitted == null || submitted.trim().isEmpty()) {
            return null;
        }

        if (filePart.getSize() > MAX_RAW_IMAGE_BYTES) {
            return ProcessedImage.error("Profile picture exceeds the 10MB limit.");
        }

        String origName = Paths.get(submitted).getFileName().toString();
        int dotIdx = origName.lastIndexOf('.');
        String ext = (dotIdx >= 0) ? origName.substring(dotIdx).toLowerCase(Locale.US) : "";
        if (!ext.equals(".jpg") && !ext.equals(".jpeg") && !ext.equals(".png")) {
            return ProcessedImage.error("Only JPG, JPEG, and PNG images are supported.");
        }

        byte[] rawBytes;
        try (var in = filePart.getInputStream()) {
            rawBytes = in.readAllBytes();
        }
        if (rawBytes.length == 0) {
            return null;
        }

        // Semak dimensi dan format sebenar melalui header imej tanpa menyahkod semua piksel terlebih dahulu
        int width;
        int height;
        String formatName;
        try (ImageInputStream iis = ImageIO.createImageInputStream(new ByteArrayInputStream(rawBytes))) {
            if (iis == null) {
                return ProcessedImage.error("Invalid image file. Please upload a valid JPG or PNG.");
            }
            Iterator<ImageReader> readers = ImageIO.getImageReaders(iis);
            if (!readers.hasNext()) {
                return ProcessedImage.error("Unsupported or corrupted image file. Please upload a valid JPG or PNG.");
            }
            ImageReader reader = readers.next();
            try {
                reader.setInput(iis, true, true);
                width = reader.getWidth(0);
                height = reader.getHeight(0);
                formatName = reader.getFormatName() != null
                        ? reader.getFormatName().toLowerCase(Locale.US) : "";
            } finally {
                reader.dispose();
            }
        } catch (IOException ex) {
            return ProcessedImage.error("Unable to read image file. Please try another JPG or PNG.");
        }

        boolean isPng = formatName.equals("png");
        boolean isJpeg = formatName.equals("jpeg") || formatName.equals("jpg");
        if ((!isPng && !isJpeg) || width <= 0 || height <= 0) {
            return ProcessedImage.error("Only valid JPG and PNG images are supported.");
        }

        String finalExt = isPng ? ".png" : ".jpg";
        byte[] finalBytes = rawBytes;

        // Jika sudah dimampatkan oleh pelayar (<=200KB & <=512px), terus simpan tanpa re-encode
        if (rawBytes.length > SKIP_REENCODE_BYTES || width > MAX_IMAGE_DIM || height > MAX_IMAGE_DIM) {
            if ((long) width * (long) height > MAX_SAFE_PIXELS) {
                return ProcessedImage.error("Image resolution is too large. Please choose a smaller image.");
            }

            BufferedImage srcImg = ImageIO.read(new ByteArrayInputStream(rawBytes));
            if (srcImg == null) {
                return ProcessedImage.error("Unable to process image. Please upload another JPG or PNG.");
            }

            double scale = Math.min(1.0, (double) MAX_IMAGE_DIM / Math.max(width, height));
            int targetW = Math.max(1, (int) Math.round(width * scale));
            int targetH = Math.max(1, (int) Math.round(height * scale));

            BufferedImage resized = new BufferedImage(targetW, targetH, BufferedImage.TYPE_INT_RGB);
            Graphics2D g2d = resized.createGraphics();
            try {
                g2d.setColor(Color.WHITE);
                g2d.fillRect(0, 0, targetW, targetH);
                g2d.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
                g2d.setRenderingHint(RenderingHints.KEY_RENDERING, RenderingHints.VALUE_RENDER_QUALITY);
                g2d.drawImage(srcImg, 0, 0, targetW, targetH, null);
            } finally {
                g2d.dispose();
            }

            finalBytes = encodeJpeg(resized, JPEG_QUALITY);
            finalExt = ".jpg";
        }

        String savedFileName = "CUST_" + customerId + "_" + System.currentTimeMillis() + finalExt;
        return ProcessedImage.ok(savedFileName, finalBytes);
    }

    private byte[] encodeJpeg(BufferedImage image, float quality) throws IOException {
        ByteArrayOutputStream baos = new ByteArrayOutputStream(32 * 1024);
        Iterator<ImageWriter> writers = ImageIO.getImageWritersByFormatName("jpeg");
        if (!writers.hasNext()) {
            ImageIO.write(image, "jpg", baos);
            return baos.toByteArray();
        }

        ImageWriter writer = writers.next();
        try (ImageOutputStream ios = ImageIO.createImageOutputStream(baos)) {
            writer.setOutput(ios);
            ImageWriteParam param = writer.getDefaultWriteParam();
            if (param.canWriteCompressed()) {
                param.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);
                param.setCompressionQuality(quality);
            }
            writer.write(null, new IIOImage(image, null, null), param);
        } finally {
            writer.dispose();
        }
        return baos.toByteArray();
    }

    private void cleanupOldDiskFile(String oldFileName, String newFileName, int customerId) {
        if (oldFileName == null || oldFileName.trim().isEmpty()) return;
        String oldClean = oldFileName.trim();
        if (oldClean.equals(newFileName)) return;
        if (!oldClean.matches("(?i)^CUST_" + customerId + "_\\d+\\.(jpg|jpeg|png)$")) return;

        try {
            File oldFile = new File(ProfileImageServlet.getPersistentProfileDir(), oldClean);
            Files.deleteIfExists(oldFile.toPath());
        } catch (IOException ignored) {}
    }

    private void writeFallbackDiskFile(String fileName, byte[] bytes) {
        try {
            File targetFile = new File(ProfileImageServlet.getPersistentProfileDir(), fileName);
            Files.write(targetFile.toPath(), bytes);
        } catch (IOException e) {
            System.err.println("[ProfileServlet] Disk fallback write failed: " + e.getMessage());
        }
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("customer") == null) {
            response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
            return;
        }
        response.sendRedirect(request.getContextPath() + "/customer/profile.jsp");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");
        HttpSession session = request.getSession(false);
        String ctx = request.getContextPath();

        if (session == null || session.getAttribute("customer") == null) {
            response.sendRedirect(ctx + "/login.jsp?tab=customer");
            return;
        }

        Customer currentCustomer = (Customer) session.getAttribute("customer");
        String action;
        String name;
        String phone;
        String email;
        String idNumber;
        String ageStr;
        String address;
        String removePicFlg;

        try {
            action       = request.getParameter("action");
            name         = request.getParameter("name");
            phone        = request.getParameter("phone");
            email        = request.getParameter("email");
            idNumber     = request.getParameter("idNumber");
            ageStr       = request.getParameter("age");
            address      = request.getParameter("address");
            removePicFlg = request.getParameter("removePicFlag");
        } catch (IllegalStateException ex) {
            request.setAttribute("editing", true);
            request.setAttribute("saveError", "Uploaded image exceeds the maximum allowed size (10MB).");
            request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);
            return;
        }

        CustomerDAO customerDAO = new CustomerDAO();

        try {
            if ("delete".equalsIgnoreCase(action)) {
                boolean deleted = customerDAO.deleteCustomer(currentCustomer.getCustomerId());
                if (deleted) {
                    String oldPic = (String) session.getAttribute("customerProfilePicSession");
                    cleanupOldDiskFile(oldPic, "", currentCustomer.getCustomerId());
                    session.invalidate();
                    request.setAttribute("success", "Your account has been permanently deleted.");
                    request.getRequestDispatcher("/login.jsp?tab=customer").forward(request, response);
                } else {
                    request.setAttribute("deleteError", "Unable to delete account. Please try again.");
                    request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);
                }
                return;
            }

            // 1. Semakan format medan teks tanpa menyentuh DB dahulu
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
            }

            if (isBlank(idNumber)) {
                fieldErrors.put("idNumber", "Identification number is required.");
            } else if (!idNumber.trim().matches("^\\d{6}-\\d{2}-\\d{4}$")) {
                fieldErrors.put("idNumber", "Please enter a valid identification number (YYMMDD-ST-NNNN).");
            }

            Integer age = null;
            if (isBlank(ageStr)) {
                fieldErrors.put("age", "Age is required.");
            } else {
                try {
                    age = Integer.parseInt(ageStr.trim());
                    if (age < 18 || age > 120) {
                        fieldErrors.put("age", "Applicant must be between 18 and 120 years old.");
                    }
                } catch (NumberFormatException e) {
                    fieldErrors.put("age", "Please enter a valid numeric age.");
                }
            }

            if (isBlank(address)) {
                fieldErrors.put("address", "Home address is required.");
            }

            // 2. Baca & sahkan gambar (jika ada dimuat naik)
            ProcessedImage uploadedImage = null;
            try {
                uploadedImage = readAndOptimizeImage(request, "profilePicEditFile", currentCustomer.getCustomerId());
            } catch (IllegalStateException ex) {
                fieldErrors.put("profilePic", "Profile picture exceeds the 10MB limit.");
            }
            if (uploadedImage != null && uploadedImage.errorMessage != null) {
                fieldErrors.put("profilePic", uploadedImage.errorMessage);
                uploadedImage = null;
            }

            if (!fieldErrors.isEmpty()) {
                forwardWithErrors(request, response, fieldErrors, name, phone, email, idNumber, ageStr, address);
                return;
            }

            boolean shouldUpdatePic = false;
            String nextProfilePic = null;
            byte[] nextProfilePicBytes = null;
            if (uploadedImage != null) {
                shouldUpdatePic = true;
                nextProfilePic = uploadedImage.fileName;
                nextProfilePicBytes = uploadedImage.bytes;
            } else if ("true".equalsIgnoreCase(removePicFlg)) {
                shouldUpdatePic = true;
                nextProfilePic = "";
                nextProfilePicBytes = null;
            }

            // 3. Gunakan SATU sambungan DB & SATU kenyataan UPDATE sahaja
            String oldProfilePic = (String) session.getAttribute("customerProfilePicSession");
            boolean updated;
            boolean usedDbImgCol;
            boolean usedDbDataCol;

            try (Connection conn = DBConnection.getConnection()) {
                if (shouldUpdatePic) {
                    ensureProfileImageColumnsOnce(conn);
                }
                usedDbImgCol = shouldUpdatePic && hasProfileImgCol;
                usedDbDataCol = usedDbImgCol && hasProfileImgDataCol;

                if (customerDAO.emailExistsForOther(conn, email, currentCustomer.getCustomerId())) {
                    fieldErrors.put("email", "This email address is already in use. Please use a different email.");
                }
                if (customerDAO.icExistsForOther(conn, idNumber, currentCustomer.getCustomerId())) {
                    fieldErrors.put("idNumber", "This MyKad number is already registered to another account.");
                }
                if (!fieldErrors.isEmpty()) {
                    forwardWithErrors(request, response, fieldErrors, name, phone, email, idNumber, ageStr, address);
                    return;
                }

                // Jika tiada lajur BYTEA (sandaran), tulis fail ke cakera tempatan dahulu
                if (usedDbImgCol && !usedDbDataCol && nextProfilePicBytes != null) {
                    writeFallbackDiskFile(nextProfilePic, nextProfilePicBytes);
                }

                Customer updatedCustomer = new Customer();
                updatedCustomer.setCustomerId(currentCustomer.getCustomerId());
                updatedCustomer.setName(name.trim());
                updatedCustomer.setPhoneNum(phone.trim());
                updatedCustomer.setEmail(email.trim());
                updatedCustomer.setIdentityCardNum(idNumber.trim());
                updatedCustomer.setAge(age);
                updatedCustomer.setAddress(address.trim());
                updatedCustomer.setPassword(currentCustomer.getPassword());

                updated = customerDAO.updateCustomerWithProfileImage(
                        conn,
                        updatedCustomer,
                        usedDbImgCol,
                        nextProfilePic,
                        nextProfilePicBytes,
                        usedDbDataCol
                );

                if (updated) {
                    session.setAttribute("customer", updatedCustomer);
                    session.setAttribute("userName", updatedCustomer.getName());
                    session.setAttribute("userEmail", updatedCustomer.getEmail());
                    if (shouldUpdatePic && usedDbImgCol) {
                        session.setAttribute("customerProfilePicSession", nextProfilePic != null ? nextProfilePic : "");
                        cleanupOldDiskFile(oldProfilePic, nextProfilePic, currentCustomer.getCustomerId());
                    }
                    if (shouldUpdatePic && !usedDbImgCol) {
                        session.setAttribute("profileFlashError", "Profile saved, but profile picture column is unavailable.");
                    } else {
                        session.setAttribute("profileFlashSuccess", "Profile updated successfully.");
                    }
                    // Post-Redirect-Get: elakkan muat naik semula imej apabila pengguna tekan refresh
                    response.sendRedirect(ctx + "/customer/profile.jsp");
                    return;
                }
            }

            request.setAttribute("editing", true);
            request.setAttribute("saveError", "Failed to update profile. Please try again.");
            request.setAttribute("draftName", name);
            request.setAttribute("draftPhone", phone);
            request.setAttribute("draftEmail", email);
            request.setAttribute("draftIdNum", idNumber);
            request.setAttribute("draftAge", ageStr);
            request.setAttribute("draftAddress", address);
            request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);

        } catch (SQLException e) {
            e.printStackTrace();
            request.setAttribute("editing", true);
            request.setAttribute("saveError", "Database error while updating profile. Please try again.");
            request.setAttribute("draftName", name);
            request.setAttribute("draftPhone", phone);
            request.setAttribute("draftEmail", email);
            request.setAttribute("draftIdNum", idNumber);
            request.setAttribute("draftAge", ageStr);
            request.setAttribute("draftAddress", address);
            request.getRequestDispatcher("/customer/profile.jsp").forward(request, response);
        }
    }

    private void forwardWithErrors(HttpServletRequest request, HttpServletResponse response,
                                   Map<String, String> fieldErrors, String name, String phone,
                                   String email, String idNumber, String ageStr, String address)
            throws ServletException, IOException {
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
    }

    private boolean isBlank(String val) {
        return val == null || val.trim().isEmpty();
    }
}