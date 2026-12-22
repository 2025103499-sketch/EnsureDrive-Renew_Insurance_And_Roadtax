package com.ensuredrive.controller;

import java.io.IOException;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import com.ensuredrive.dao.CustomerDAO;
import com.ensuredrive.model.Customer;
import com.ensuredrive.util.EmailService;

@WebServlet("/RegisterServlet")
public class RegisterServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String name     = request.getParameter("name");
        String gender   = request.getParameter("gender");
        String idType   = request.getParameter("idType");
        String idNumber = request.getParameter("idNumber");
        String ageStr   = request.getParameter("age");
        String address  = request.getParameter("address");
        String email    = request.getParameter("email");
        String phone    = request.getParameter("phone");
        String password = request.getParameter("password");
        String confirm  = request.getParameter("confirm");

        String formattedIdNumber = formatIdNumber(idType, idNumber);
        String formattedPhone    = formatPhoneNumber(phone);

        List<String> errors = new ArrayList<>();

        if (isBlank(name) || isBlank(gender) || isBlank(idType) || isBlank(formattedIdNumber) ||
            isBlank(ageStr) || isBlank(address) || isBlank(email) || isBlank(formattedPhone) ||
            isBlank(password) || isBlank(confirm)) {
            errors.add("Please fill in all required fields.");
        }

        if ("MyKad".equalsIgnoreCase(idType != null ? idType.trim() : "")) {
            String icDigits = formattedIdNumber.replaceAll("\\D", "");
            if (icDigits.length() != 12) {
                errors.add("MyKad number must be 12 digits (formatted as XXXXXX-XX-XXXX).");
            }
        }

        if (!isBlank(email) && !email.trim().matches("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")) {
            errors.add("Please enter a valid email address.");
        }

        if (!isBlank(formattedPhone)) {
            String phoneDigits = formattedPhone.replaceAll("\\D", "");
            if (phoneDigits.length() < 10 || phoneDigits.length() > 11 ||
                !formattedPhone.replaceAll("\\s+", "").matches("^[0-9+\\-]{8,15}$")) {
                errors.add("Please enter a valid phone number (e.g. 012-3456789).");
            }
        }

        Integer age = null;
        if (!isBlank(ageStr)) {
            try {
                age = Integer.parseInt(ageStr.trim());
                if (age < 18) {
                    errors.add("Applicant must be at least 18 years old.");
                }
            } catch (NumberFormatException e) {
                errors.add("Please enter a valid numeric age.");
            }
        }

        if (!isBlank(password)) {
            if (password.length() < 8) {
                errors.add("Password must be at least 8 characters long.");
            }
            if (!password.matches(".*[A-Z].*")) {
                errors.add("Password must include at least one uppercase letter (A-Z).");
            }
            if (!password.matches(".*[a-z].*")) {
                errors.add("Password must include at least one lowercase letter (a-z).");
            }
            if (!password.matches(".*\\d.*")) {
                errors.add("Password must include at least one number (0-9).");
            }
            if (!password.matches(".*[!@#$%^&*()_+\\-=\\[\\]{};':\"\\\\|,.<>/?~`].*")) {
                errors.add("Password must include at least one symbol (!@#$%^&*()_+-=?).");
            }
        }

        if (!isBlank(password) && !isBlank(confirm) && !password.equals(confirm)) {
            errors.add("Passwords do not match. Please try again.");
        }

        CustomerDAO customerDAO = new CustomerDAO();

        try {
            if (errors.isEmpty()) {
                if (customerDAO.emailExists(email.trim())) {
                    errors.add("This email address is already registered. Please use a different email.");
                }
                if (customerDAO.icExists(formattedIdNumber)) {
                    errors.add("This Identification Number is already registered in the system.");
                }
            }

            if (!errors.isEmpty()) {
                preserveFormAttributes(request, name, gender, idType, formattedIdNumber, ageStr, address, email, formattedPhone);
                request.setAttribute("errors", errors);
                request.getRequestDispatcher("/register.jsp").forward(request, response);
                return;
            }

            // Build Customer JavaBean and save to database
            Customer customer = new Customer();
            customer.setName(name.trim());
            customer.setIdentityCardNum(formattedIdNumber);
            customer.setAge(age);
            customer.setEmail(email.trim());
            customer.setPhoneNum(formattedPhone);
            customer.setPassword(password);
            customer.setAddress(address.trim());

            boolean created = customerDAO.registerCustomer(customer);

            if (created) {
                // Send welcome email to customer & alert email to admin asynchronously
                try {
                    String cleanEmail = email.trim();
                    String cleanName  = name.trim();
                    String baseUrl    = EmailService.getBaseUrl(request);
                    EmailService.sendRegistrationWelcome(cleanEmail, cleanName, baseUrl);
                    EmailService.sendAdminNewCustomerAlert(cleanName, cleanEmail, formattedPhone, baseUrl);
                } catch (Exception emailEx) {
                    System.err.println("[RegisterServlet] Failed to queue registration emails: " + emailEx.getMessage());
                }

                request.setAttribute("step", "verify");
                request.setAttribute("email", email.trim());
                request.getRequestDispatcher("/register.jsp").forward(request, response);
            } else {
                errors.add("Failed to register account. Please try again.");
                preserveFormAttributes(request, name, gender, idType, formattedIdNumber, ageStr, address, email, formattedPhone);
                request.setAttribute("errors", errors);
                request.getRequestDispatcher("/register.jsp").forward(request, response);
            }

        } catch (SQLException e) {
            e.printStackTrace();
            errors.add("Database error: " + e.getMessage());
            preserveFormAttributes(request, name, gender, idType, formattedIdNumber, ageStr, address, email, formattedPhone);
            request.setAttribute("errors", errors);
            request.getRequestDispatcher("/register.jsp").forward(request, response);
        }
    }

    private String formatIdNumber(String idType, String rawId) {
        if (rawId == null) return "";
        String trimmed = rawId.trim();
        if ("MyKad".equalsIgnoreCase(idType != null ? idType.trim() : "")) {
            String digits = trimmed.replaceAll("\\D", "");
            if (digits.length() == 12) {
                return digits.substring(0, 6) + "-" + digits.substring(6, 8) + "-" + digits.substring(8, 12);
            }
        }
        return trimmed;
    }

    private String formatPhoneNumber(String rawPhone) {
        if (rawPhone == null) return "";
        String trimmed = rawPhone.trim();
        String digits = trimmed.replaceAll("\\D", "");
        if (digits.length() >= 10 && digits.length() <= 11) {
            return digits.substring(0, 3) + "-" + digits.substring(3);
        }
        return trimmed;
    }

    private boolean isBlank(String val) {
        return val == null || val.trim().isEmpty();
    }

    private void preserveFormAttributes(HttpServletRequest request, String name, String gender,
                                        String idType, String idNumber, String age,
                                        String address, String email, String phone) {
        request.setAttribute("name", name);
        request.setAttribute("gender", gender);
        request.setAttribute("idType", idType);
        request.setAttribute("idNumber", idNumber);
        request.setAttribute("age", age);
        request.setAttribute("address", address);
        request.setAttribute("email", email);
        request.setAttribute("phone", phone);
    }
}