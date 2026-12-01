package com.ensuredrive.dao;

import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Timestamp;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import com.ensuredrive.model.RenewalDocument;
import com.ensuredrive.util.DBConnection;
import java.util.HashSet;
import java.util.Set;

public class AdminDAO {

    // ══════════════════════════════════════════════════════════════════════════
    // DTO CLASSES
    // ══════════════════════════════════════════════════════════════════════════

    public static class AdminAppSummary {
        private int renewalId;
        private String formattedId;
        private int customerId;
        private String customerName;
        private String customerPhone;
        private String customerEmail;
        private int vehicleId;
        private String plateNumber;
        private String brand;
        private String model;
        private int vehicleYear;
        private String vehicleType;
        private int insuranceId;
        private String insuranceType;
        private String coverageType;
        private String policyPeriod;
        private double ncd;
        private double pricePerYear;
        private String expiryDate;
        private String submittedDate;
        private String status;
        private List<RenewalDocument> documents = new ArrayList<>();

        public int getRenewalId() { return renewalId; }
        public void setRenewalId(int renewalId) { this.renewalId = renewalId; }

        public String getFormattedId() { return formattedId; }
        public void setFormattedId(String formattedId) { this.formattedId = formattedId; }

        public int getCustomerId() { return customerId; }
        public void setCustomerId(int customerId) { this.customerId = customerId; }

        public String getCustomerName() { return customerName; }
        public void setCustomerName(String customerName) { this.customerName = customerName; }

        public String getCustomerPhone() { return customerPhone; }
        public void setCustomerPhone(String customerPhone) { this.customerPhone = customerPhone; }

        public String getCustomerEmail() { return customerEmail; }
        public void setCustomerEmail(String customerEmail) { this.customerEmail = customerEmail; }

        public int getVehicleId() { return vehicleId; }
        public void setVehicleId(int vehicleId) { this.vehicleId = vehicleId; }

        public String getPlateNumber() { return plateNumber; }
        public void setPlateNumber(String plateNumber) { this.plateNumber = plateNumber; }

        public String getBrand() { return brand; }
        public void setBrand(String brand) { this.brand = brand; }

        public String getModel() { return model; }
        public void setModel(String model) { this.model = model; }

        public int getVehicleYear() { return vehicleYear; }
        public void setVehicleYear(int vehicleYear) { this.vehicleYear = vehicleYear; }

        public String getVehicleType() { return vehicleType; }
        public void setVehicleType(String vehicleType) { this.vehicleType = vehicleType; }

        public int getInsuranceId() { return insuranceId; }
        public void setInsuranceId(int insuranceId) { this.insuranceId = insuranceId; }

        public String getInsuranceType() { return insuranceType; }
        public void setInsuranceType(String insuranceType) { this.insuranceType = insuranceType; }

        public String getCoverageType() { return coverageType; }
        public void setCoverageType(String coverageType) { this.coverageType = coverageType; }

        public String getPolicyPeriod() { return policyPeriod; }
        public void setPolicyPeriod(String policyPeriod) { this.policyPeriod = policyPeriod; }

        public double getNcd() { return ncd; }
        public void setNcd(double ncd) { this.ncd = ncd; }

        public double getPricePerYear() { return pricePerYear; }
        public void setPricePerYear(double pricePerYear) { this.pricePerYear = pricePerYear; }

        public String getExpiryDate() { return expiryDate; }
        public void setExpiryDate(String expiryDate) { this.expiryDate = expiryDate; }

        public String getSubmittedDate() { return submittedDate; }
        public void setSubmittedDate(String submittedDate) { this.submittedDate = submittedDate; }

        public String getStatus() { return status; }
        public void setStatus(String status) { this.status = status; }

        public List<RenewalDocument> getDocuments() { return documents; }
        public void setDocuments(List<RenewalDocument> documents) { this.documents = documents; }
    }

    public static class AdminAppDetail extends AdminAppSummary {
        private String customerGender;
        private int customerAge;
        private String customerIdType;
        private String customerIcNumber;
        private String customerAddress;

        private int engineCc;
        private String ownershipType;
        private String protectionType;

        private String updatedDate;
        private String adminNotes;
        private String approvalNotes;
        private String rejectionReason;
        private boolean whatsappSent;
        private String completionDate;
        private String roadTaxExpiryDate;
        private String additionalCoverageRaw;

        public String getCustomerGender() { return customerGender; }
        public void setCustomerGender(String customerGender) { this.customerGender = customerGender; }

        public int getCustomerAge() { return customerAge; }
        public void setCustomerAge(int customerAge) { this.customerAge = customerAge; }

        public String getCustomerIdType() { return customerIdType; }
        public void setCustomerIdType(String customerIdType) { this.customerIdType = customerIdType; }

        public String getCustomerIcNumber() { return customerIcNumber; }
        public void setCustomerIcNumber(String customerIcNumber) { this.customerIcNumber = customerIcNumber; }

        public String getCustomerAddress() { return customerAddress; }
        public void setCustomerAddress(String customerAddress) { this.customerAddress = customerAddress; }

        public int getEngineCc() { return engineCc; }
        public void setEngineCc(int engineCc) { this.engineCc = engineCc; }

        public String getOwnershipType() { return ownershipType; }
        public void setOwnershipType(String ownershipType) { this.ownershipType = ownershipType; }

        public String getProtectionType() { return protectionType; }
        public void setProtectionType(String protectionType) { this.protectionType = protectionType; }

        public String getUpdatedDate() { return updatedDate; }
        public void setUpdatedDate(String updatedDate) { this.updatedDate = updatedDate; }

        public String getAdminNotes() { return adminNotes; }
        public void setAdminNotes(String adminNotes) { this.adminNotes = adminNotes; }

        public String getApprovalNotes() { return approvalNotes; }
        public void setApprovalNotes(String approvalNotes) { this.approvalNotes = approvalNotes; }

        public String getRejectionReason() { return rejectionReason; }
        public void setRejectionReason(String rejectionReason) { this.rejectionReason = rejectionReason; }

        public boolean isWhatsappSent() { return whatsappSent; }
        public void setWhatsappSent(boolean whatsappSent) { this.whatsappSent = whatsappSent; }

        public String getCompletionDate() { return completionDate; }
        public void setCompletionDate(String completionDate) { this.completionDate = completionDate; }

        public String getRoadTaxExpiryDate() { return roadTaxExpiryDate; }
        public void setRoadTaxExpiryDate(String roadTaxExpiryDate) { this.roadTaxExpiryDate = roadTaxExpiryDate; }

        public String getAdditionalCoverageRaw() { return additionalCoverageRaw; }
        public void setAdditionalCoverageRaw(String additionalCoverageRaw) { this.additionalCoverageRaw = additionalCoverageRaw; }
    }

    public static class AdminCustomerRecord {
        private int customerId;
        private String formattedId;
        private String name;
        private String email;
        private String phone;
        private String icNumber;
        private String gender;
        private int age;
        private String address;
        private int vehicleCount;
        private String renewalStatus;
        private String latestAppId;
        private int latestRenewalId;
        private List<AdminAppSummary> applications = new ArrayList<>();

        public int getCustomerId() { return customerId; }
        public void setCustomerId(int customerId) { this.customerId = customerId; }

        public String getFormattedId() { return formattedId; }
        public void setFormattedId(String formattedId) { this.formattedId = formattedId; }

        public String getName() { return name; }
        public void setName(String name) { this.name = name; }

        public String getEmail() { return email; }
        public void setEmail(String email) { this.email = email; }

        public String getPhone() { return phone; }
        public void setPhone(String phone) { this.phone = phone; }

        public String getIcNumber() { return icNumber; }
        public void setIcNumber(String icNumber) { this.icNumber = icNumber; }

        public String getGender() { return gender; }
        public void setGender(String gender) { this.gender = gender; }

        public int getAge() { return age; }
        public void setAge(int age) { this.age = age; }

        public String getAddress() { return address; }
        public void setAddress(String address) { this.address = address; }

        public int getVehicleCount() { return vehicleCount; }
        public void setVehicleCount(int vehicleCount) { this.vehicleCount = vehicleCount; }

        public String getRenewalStatus() { return renewalStatus; }
        public void setRenewalStatus(String renewalStatus) { this.renewalStatus = renewalStatus; }

        public String getLatestAppId() { return latestAppId; }
        public void setLatestAppId(String latestAppId) { this.latestAppId = latestAppId; }

        public int getLatestRenewalId() { return latestRenewalId; }
        public void setLatestRenewalId(int latestRenewalId) { this.latestRenewalId = latestRenewalId; }

        public List<AdminAppSummary> getApplications() { return applications; }
        public void setApplications(List<AdminAppSummary> applications) { this.applications = applications; }
    }

    public static class AdminCustomerDetail extends AdminCustomerRecord {
        private String idType;
        private double totalSpent;

        public String getIdType() { return idType; }
        public void setIdType(String idType) { this.idType = idType; }

        public double getTotalSpent() { return totalSpent; }
        public void setTotalSpent(double totalSpent) { this.totalSpent = totalSpent; }
    }

    public static class FinanceMonthSummary {
        private String month;
        private double revenue;
        private double payouts;
        private double profit;
        private int transactions;

        public FinanceMonthSummary(String month, double revenue, double payouts, double profit, int transactions) {
            this.month = month;
            this.revenue = revenue;
            this.payouts = payouts;
            this.profit = profit;
            this.transactions = transactions;
        }

        public String getMonth() { return month; }
        public void setMonth(String month) { this.month = month; }

        public double getRevenue() { return revenue; }
        public void setRevenue(double revenue) { this.revenue = revenue; }

        public double getPayouts() { return payouts; }
        public void setPayouts(double payouts) { this.payouts = payouts; }

        public double getProfit() { return profit; }
        public void setProfit(double profit) { this.profit = profit; }

        public int getTransactions() { return transactions; }
        public void setTransactions(int transactions) { this.transactions = transactions; }
    }

    public static class FinanceAuditItem {
        private String ref;
        private String customer;
        private String type;
        private String provider;
        private double amount;
        private double commission;
        private double net;
        private String date;
        private String status;

        public FinanceAuditItem(String ref, String customer, String type, String provider,
                                double amount, double commission, double net, String date, String status) {
            this.ref = ref;
            this.customer = customer;
            this.type = type;
            this.provider = provider;
            this.amount = amount;
            this.commission = commission;
            this.net = net;
            this.date = date;
            this.status = status;
        }

        public String getRef() { return ref; }
        public void setRef(String ref) { this.ref = ref; }

        public String getCustomer() { return customer; }
        public void setCustomer(String customer) { this.customer = customer; }

        public String getType() { return type; }
        public void setType(String type) { this.type = type; }

        public String getProvider() { return provider; }
        public void setProvider(String provider) { this.provider = provider; }

        public double getAmount() { return amount; }
        public void setAmount(double amount) { this.amount = amount; }

        public double getCommission() { return commission; }
        public void setCommission(double commission) { this.commission = commission; }

        public double getNet() { return net; }
        public void setNet(double net) { this.net = net; }

        public String getDate() { return date; }
        public void setDate(String date) { this.date = date; }

        public String getStatus() { return status; }
        public void setStatus(String status) { this.status = status; }
    }

    public static class AdminEmployee {
        private int adminId;
        private String formattedId;
        private String name;
        private String email;
        private String phone;
        private String role;
        private String status;

        public AdminEmployee() {}

        public AdminEmployee(int adminId, String formattedId, String name, String email, String phone, String role, String status) {
            this.adminId = adminId;
            this.formattedId = formattedId;
            this.name = name;
            this.email = email;
            this.phone = phone;
            this.role = role;
            this.status = status;
        }

        public int getAdminId() { return adminId; }
        public void setAdminId(int adminId) { this.adminId = adminId; }

        public String getFormattedId() { return formattedId; }
        public void setFormattedId(String formattedId) { this.formattedId = formattedId; }

        public String getName() { return name; }
        public void setName(String name) { this.name = name; }

        public String getEmail() { return email; }
        public void setEmail(String email) { this.email = email; }

        public String getPhone() { return phone; }
        public void setPhone(String phone) { this.phone = phone; }

        public String getRole() { return role; }
        public void setRole(String role) { this.role = role; }

        public String getStatus() { return status; }
        public void setStatus(String status) { this.status = status; }
    }

    public static class AdminNotificationItem {
        private int id;
        private String title;
        private String message;
        private String type;
        private boolean read;
        private String time;

        public AdminNotificationItem() {}

        public AdminNotificationItem(int id, String title, String message, String type, boolean read, String time) {
            this.id = id;
            this.title = title;
            this.message = message;
            this.type = type;
            this.read = read;
            this.time = time;
        }

        public int getId() { return id; }
        public void setId(int id) { this.id = id; }

        public String getTitle() { return title; }
        public void setTitle(String title) { this.title = title; }

        public String getMessage() { return message; }
        public void setMessage(String message) { this.message = message; }

        public String getType() { return type; }
        public void setType(String type) { this.type = type; }

        public boolean isRead() { return read; }
        public void setRead(boolean read) { this.read = read; }

        public String getTime() { return time; }
        public void setTime(String time) { this.time = time; }
    }

    public static class AdminProfileInfo {
        private int adminId;
        private String name;
        private String email;
        private String phone;
        private String role;
        private String profilePic;

        public AdminProfileInfo() {}

        public AdminProfileInfo(int adminId, String name, String email, String phone, String role, String profilePic) {
            this.adminId = adminId;
            this.name = name;
            this.email = email;
            this.phone = phone;
            this.role = role;
            this.profilePic = profilePic;
        }

        public int getAdminId() { return adminId; }
        public void setAdminId(int adminId) { this.adminId = adminId; }

        public String getName() { return name; }
        public void setName(String name) { this.name = name; }

        public String getEmail() { return email; }
        public void setEmail(String email) { this.email = email; }

        public String getPhone() { return phone; }
        public void setPhone(String phone) { this.phone = phone; }

        public String getRole() { return role; }
        public void setRole(String role) { this.role = role; }

        public String getProfilePic() { return profilePic; }
        public void setProfilePic(String profilePic) { this.profilePic = profilePic; }
    }

    // ══════════════════════════════════════════════════════════════════════════
    // HELPER METHODS
    // ══════════════════════════════════════════════════════════════════════════

    private boolean hasColumn(ResultSet rs, String columnName) {
        try {
            ResultSetMetaData meta = rs.getMetaData();
            int count = meta.getColumnCount();
            for (int i = 1; i <= count; i++) {
                if (columnName.equalsIgnoreCase(meta.getColumnName(i))
                        || columnName.equalsIgnoreCase(meta.getColumnLabel(i))) {
                    return true;
                }
            }
        } catch (SQLException ignored) {}
        return false;
    }

    private void insertCustomerNotification(Connection conn, int customerId, int renewalId, int vehicleId,
                                            String title, String message, String notifType) {
        String sql = "INSERT INTO NOTIFICATION (CUSTOMER_ID, RENEWAL_ID, VEHICLE_ID, TITLE, MESSAGE, NOTIF_TYPE, IS_READ, IS_REMINDER) " +
                     "VALUES (?, ?, ?, ?, ?, ?, 0, 0)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            ps.setInt(2, renewalId);
            ps.setInt(3, vehicleId);
            ps.setString(4, title);
            ps.setString(5, message);
            ps.setString(6, notifType);
            ps.executeUpdate();
        } catch (SQLException ignored) {}
    }

    // ══════════════════════════════════════════════════════════════════════════
    // DASHBOARD & APPLICATION MANAGEMENT METHODS
    // ══════════════════════════════════════════════════════════════════════════

    public int getTotalCustomers() throws SQLException {
        String sql = "SELECT COUNT(*) FROM CUSTOMER";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            if (rs.next()) return rs.getInt(1);
        }
        return 0;
    }

    public List<AdminAppSummary> getAllRenewalApplications() throws SQLException {
        List<AdminAppSummary> list = new ArrayList<>();
        Map<Integer, AdminAppSummary> appMap = new HashMap<>();

        String sql = "SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, r.RENEWAL_DATE, r.STATUS, " +
                     "c.NAME AS CUST_NAME, c.PHONE_NUM, c.EMAIL, " +
                     "v.PLATE_NUMBER, v.BRAND, v.MODEL, v.VEHICLE_YEAR, v.VEHICLE_TYPE, " +
                     "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.POLICY_PERIOD, i.NCD, i.PRICE_PER_YEAR, i.EXPIRY_DATE " +
                     "FROM RENEWAL r " +
                     "JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID " +
                     "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "ORDER BY r.RENEWAL_ID DESC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                AdminAppSummary item = new AdminAppSummary();
                int renId = rs.getInt("RENEWAL_ID");
                item.setRenewalId(renId);
                item.setFormattedId(String.format("REN-%03d", renId));
                item.setCustomerId(rs.getInt("CUSTOMER_ID"));
                item.setCustomerName(rs.getString("CUST_NAME"));
                item.setCustomerPhone(rs.getString("PHONE_NUM"));
                item.setCustomerEmail(rs.getString("EMAIL"));

                item.setVehicleId(rs.getInt("VEHICLE_ID"));
                item.setPlateNumber(rs.getString("PLATE_NUMBER"));
                item.setBrand(rs.getString("BRAND"));
                item.setModel(rs.getString("MODEL"));
                item.setVehicleYear(rs.getInt("VEHICLE_YEAR"));
                item.setVehicleType(rs.getString("VEHICLE_TYPE") != null ? rs.getString("VEHICLE_TYPE") : "Car");

                item.setInsuranceId(rs.getInt("INSURANCE_ID"));
                item.setInsuranceType(rs.getString("INSURANCE_TYPE"));
                item.setCoverageType(rs.getString("COVERAGE_TYPE") != null ? rs.getString("COVERAGE_TYPE") : "First Party");
                item.setPolicyPeriod(rs.getString("POLICY_PERIOD") != null ? rs.getString("POLICY_PERIOD") : "1 Year");
                item.setNcd(rs.getDouble("NCD"));
                item.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));
                item.setExpiryDate(rs.getDate("EXPIRY_DATE") != null ? rs.getDate("EXPIRY_DATE").toString() : "—");

                item.setSubmittedDate(rs.getDate("RENEWAL_DATE") != null ? rs.getDate("RENEWAL_DATE").toString() : "—");
                item.setStatus(rs.getString("STATUS") != null ? rs.getString("STATUS") : "Pending Review");

                list.add(item);
                appMap.put(renId, item);
            }

            if (!appMap.isEmpty()) {
                String docSql = "SELECT DOCUMENT_ID, RENEWAL_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, UPLOAD_DATE " +
                                "FROM DOCUMENT ORDER BY DOCUMENT_ID ASC";
                try (PreparedStatement psDoc = conn.prepareStatement(docSql);
                     ResultSet rsDoc = psDoc.executeQuery()) {
                    while (rsDoc.next()) {
                        int rId = rsDoc.getInt("RENEWAL_ID");
                        AdminAppSummary parent = appMap.get(rId);
                        if (parent != null) {
                            RenewalDocument doc = new RenewalDocument();
                            doc.setDocumentId(rsDoc.getInt("DOCUMENT_ID"));
                            doc.setRenewalId(rId);
                            doc.setDocType(rsDoc.getString("DOCUMENT_TYPE") != null ? rsDoc.getString("DOCUMENT_TYPE") : "Insurance Cover Note");
                            doc.setName(rsDoc.getString("FILE_NAME") != null ? rsDoc.getString("FILE_NAME") : "Document.pdf");
                            doc.setFilePath(rsDoc.getString("FILE_PATH"));
                            doc.setSize(rsDoc.getString("FILE_SIZE") != null ? rsDoc.getString("FILE_SIZE") : "245 KB");
                            doc.setUploadedAt(rsDoc.getDate("UPLOAD_DATE") != null ? rsDoc.getDate("UPLOAD_DATE").toString() : "—");
                            parent.getDocuments().add(doc);
                        }
                    }
                } catch (SQLException ignored) {}
            }
        }
        return list;
    }

    public AdminAppDetail getRenewalApplicationById(int renewalId) throws SQLException {
        String sql = "SELECT r.*, " +
                     "c.NAME AS CUST_NAME, c.PHONE_NUM, c.EMAIL, c.ADDRESS, c.IC_NUM, " +
                     "v.PLATE_NUMBER, v.BRAND, v.MODEL, v.VEHICLE_YEAR, v.VEHICLE_TYPE, " +
                     "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.POLICY_PERIOD, i.NCD, i.PRICE_PER_YEAR, i.EXPIRY_DATE, i.START_DATE " +
                     "FROM RENEWAL r " +
                     "JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID " +
                     "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "WHERE r.RENEWAL_ID = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, renewalId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;

                AdminAppDetail d = new AdminAppDetail();
                d.setRenewalId(renewalId);
                d.setFormattedId(String.format("REN-%03d", renewalId));
                d.setCustomerId(rs.getInt("CUSTOMER_ID"));
                d.setCustomerName(rs.getString("CUST_NAME"));
                d.setCustomerPhone(rs.getString("PHONE_NUM"));
                d.setCustomerEmail(rs.getString("EMAIL"));
                d.setCustomerAddress(rs.getString("ADDRESS") != null ? rs.getString("ADDRESS") : "—");
                d.setCustomerIcNumber(rs.getString("IC_NUM") != null ? rs.getString("IC_NUM") : "—");
                d.setCustomerGender(hasColumn(rs, "GENDER") && rs.getString("GENDER") != null ? rs.getString("GENDER") : "Malaysian Citizen");
                d.setCustomerAge(hasColumn(rs, "AGE") && rs.getInt("AGE") > 0 ? rs.getInt("AGE") : 30);
                d.setCustomerIdType(hasColumn(rs, "ID_TYPE") && rs.getString("ID_TYPE") != null ? rs.getString("ID_TYPE") : "MyKad (IC)");

                d.setVehicleId(rs.getInt("VEHICLE_ID"));
                d.setPlateNumber(rs.getString("PLATE_NUMBER"));
                d.setBrand(rs.getString("BRAND"));
                d.setModel(rs.getString("MODEL"));
                d.setVehicleYear(rs.getInt("VEHICLE_YEAR"));
                d.setVehicleType(rs.getString("VEHICLE_TYPE") != null ? rs.getString("VEHICLE_TYPE") : "Car");
                d.setEngineCc(hasColumn(rs, "ENGINE_CC") && rs.getInt("ENGINE_CC") > 0 ? rs.getInt("ENGINE_CC") : 1500);
                d.setOwnershipType(hasColumn(rs, "OWNERSHIP_TYPE") && rs.getString("OWNERSHIP_TYPE") != null ? rs.getString("OWNERSHIP_TYPE") : "Private");
                d.setProtectionType(hasColumn(rs, "PROTECTION_TYPE") && rs.getString("PROTECTION_TYPE") != null ? rs.getString("PROTECTION_TYPE") : "Comprehensive");

                d.setInsuranceId(rs.getInt("INSURANCE_ID"));
                d.setInsuranceType(rs.getString("INSURANCE_TYPE"));
                d.setCoverageType(rs.getString("COVERAGE_TYPE") != null ? rs.getString("COVERAGE_TYPE") : "First Party");
                d.setPolicyPeriod(rs.getString("POLICY_PERIOD") != null ? rs.getString("POLICY_PERIOD") : "1 Year");
                d.setNcd(rs.getDouble("NCD"));
                d.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));
                d.setExpiryDate(rs.getDate("EXPIRY_DATE") != null ? rs.getDate("EXPIRY_DATE").toString() : "—");

                String subDate = rs.getDate("RENEWAL_DATE") != null ? rs.getDate("RENEWAL_DATE").toString() : "—";
                d.setSubmittedDate(subDate);
                d.setUpdatedDate(hasColumn(rs, "UPDATED_DATE") && rs.getDate("UPDATED_DATE") != null ? rs.getDate("UPDATED_DATE").toString() : subDate);
                d.setStatus(rs.getString("STATUS") != null ? rs.getString("STATUS") : "Pending Review");

                d.setAdminNotes(hasColumn(rs, "ADMIN_NOTES") && rs.getString("ADMIN_NOTES") != null ? rs.getString("ADMIN_NOTES") : "");
                d.setApprovalNotes(hasColumn(rs, "APPROVAL_NOTES") && rs.getString("APPROVAL_NOTES") != null ? rs.getString("APPROVAL_NOTES") : "");
                d.setRejectionReason(hasColumn(rs, "REJECTION_REASON") && rs.getString("REJECTION_REASON") != null ? rs.getString("REJECTION_REASON") : "");
                d.setWhatsappSent((hasColumn(rs, "WHATSAPP_SENT") && rs.getInt("WHATSAPP_SENT") == 1)
                        || "Waiting for Customer Confirmation".equalsIgnoreCase(d.getStatus()));
                d.setCompletionDate(hasColumn(rs, "COMPLETION_DATE") && rs.getDate("COMPLETION_DATE") != null ? rs.getDate("COMPLETION_DATE").toString() : "—");
                d.setRoadTaxExpiryDate(hasColumn(rs, "ROADTAX_EXPIRY_DATE") && rs.getDate("ROADTAX_EXPIRY_DATE") != null ? rs.getDate("ROADTAX_EXPIRY_DATE").toString() : d.getExpiryDate());
                d.setAdditionalCoverageRaw(hasColumn(rs, "ADDITIONAL_COVERAGE") && rs.getString("ADDITIONAL_COVERAGE") != null ? rs.getString("ADDITIONAL_COVERAGE") : "windscreen,flood,towing");

                String docSql = "SELECT DOCUMENT_ID, RENEWAL_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, UPLOAD_DATE " +
                                "FROM DOCUMENT WHERE RENEWAL_ID = ? ORDER BY DOCUMENT_ID ASC";
                try (PreparedStatement psDoc = conn.prepareStatement(docSql)) {
                    psDoc.setInt(1, renewalId);
                    try (ResultSet rsDoc = psDoc.executeQuery()) {
                        while (rsDoc.next()) {
                            RenewalDocument doc = new RenewalDocument();
                            doc.setDocumentId(rsDoc.getInt("DOCUMENT_ID"));
                            doc.setRenewalId(renewalId);
                            doc.setDocType(rsDoc.getString("DOCUMENT_TYPE") != null ? rsDoc.getString("DOCUMENT_TYPE") : "Insurance Cover Note");
                            doc.setName(rsDoc.getString("FILE_NAME") != null ? rsDoc.getString("FILE_NAME") : "Document.pdf");
                            doc.setFilePath(rsDoc.getString("FILE_PATH"));
                            doc.setSize(rsDoc.getString("FILE_SIZE") != null ? rsDoc.getString("FILE_SIZE") : "245 KB");
                            doc.setUploadedAt(rsDoc.getDate("UPLOAD_DATE") != null ? rsDoc.getDate("UPLOAD_DATE").toString() : "—");
                            d.getDocuments().add(doc);
                        }
                    }
                } catch (SQLException ignored) {}

                return d;
            }
        }
    }

    public Map<String, Double> getMonthlyRevenueMap() {
        Map<String, Double> map = new LinkedHashMap<>();
        map.put("Jan", 14200.0);
        map.put("Feb", 18500.0);
        map.put("Mar", 16800.0);
        map.put("Apr", 22400.0);
        map.put("May", 25900.0);
        map.put("Jun", 29400.0);

        String sql = "SELECT TO_CHAR(PAYMENT_DATE, 'Mon') AS MTH, SUM(AMOUNT) AS TOTAL " +
                     "FROM PAYMENT WHERE UPPER(STATUS) = 'COMPLETED' " +
                     "GROUP BY TO_CHAR(PAYMENT_DATE, 'Mon')";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String mth = rs.getString("MTH");
                double total = rs.getDouble("TOTAL");
                if (mth != null && map.containsKey(mth) && total > 0) {
                    map.put(mth, map.get(mth) + total);
                }
            }
        } catch (SQLException ignored) {}
        return map;
    }

    public boolean approveApplication(int renewalId, String company, String plan, double premium) throws SQLException {
        return approveApplication(renewalId, company, plan, premium, null);
    }

 // Kemas kini kaedah approveApplication dalam AdminDAO.java
    public boolean approveApplication(int renewalId, String company, String plan, double premium, String notes) throws SQLException {
        String getRenSql = "SELECT CUSTOMER_ID, VEHICLE_ID, INSURANCE_ID FROM RENEWAL WHERE RENEWAL_ID = ?";

        try (Connection conn = DBConnection.getConnection()) {
            conn.setAutoCommit(false);
            try {
                int customerId = 0;
                int vehicleId = 0;
                Integer insuranceId = null;

                try (PreparedStatement ps = conn.prepareStatement(getRenSql)) {
                    ps.setInt(1, renewalId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) {
                            conn.rollback();
                            return false;
                        }
                        customerId = rs.getInt("CUSTOMER_ID");
                        vehicleId = rs.getInt("VEHICLE_ID");
                        int insVal = rs.getInt("INSURANCE_ID");
                        if (!rs.wasNull() && insVal > 0) {
                            insuranceId = insVal;
                        }
                    }
                }

                String safeCompany = (company != null && !company.trim().isEmpty()) ? company.trim() : "Takaful Malaysia";
                String safePlan = (plan != null && !plan.trim().isEmpty()) ? plan.trim() : "Comprehensive";

                // 1. Kemas kini atau cipta rekod INSURANCE dengan pelan & harga yang diluluskan Admin
                if (insuranceId != null) {
                    String updIns = "UPDATE INSURANCE SET INSURANCE_TYPE = ?, COVERAGE_TYPE = ?, PRICE_PER_YEAR = ? WHERE INSURANCE_ID = ?";
                    try (PreparedStatement ps = conn.prepareStatement(updIns)) {
                        ps.setString(1, safeCompany);
                        ps.setString(2, safePlan);
                        ps.setDouble(3, premium);
                        ps.setInt(4, insuranceId);
                        ps.executeUpdate();
                    }
                } else {
                    String insSql = "INSERT INTO INSURANCE (VEHICLE_ID, INSURANCE_TYPE, COVERAGE_TYPE, PRICE_PER_YEAR, EXPIRY_DATE) " +
                                    "VALUES (?, ?, ?, ?, ADD_MONTHS(SYSDATE, 12))";
                    try (PreparedStatement ps = conn.prepareStatement(insSql, new String[]{"INSURANCE_ID"})) {
                        ps.setInt(1, vehicleId);
                        ps.setString(2, safeCompany);
                        ps.setString(3, safePlan);
                        ps.setDouble(4, premium);
                        ps.executeUpdate();
                        try (ResultSet genKeys = ps.getGeneratedKeys()) {
                            if (genKeys.next()) {
                                insuranceId = genKeys.getInt(1);
                            }
                        }
                    }
                }

                // 2. Kemas kini status RENEWAL kepada 'Approved' supaya Tracker pelanggan bergerak
                String updRen = (insuranceId != null)
                        ? "UPDATE RENEWAL SET STATUS = 'Approved', INSURANCE_ID = ? WHERE RENEWAL_ID = ?"
                        : "UPDATE RENEWAL SET STATUS = 'Approved' WHERE RENEWAL_ID = ?";
                try (PreparedStatement ps = conn.prepareStatement(updRen)) {
                    if (insuranceId != null) {
                        ps.setInt(1, insuranceId);
                        ps.setInt(2, renewalId);
                    } else {
                        ps.setInt(1, renewalId);
                    }
                    ps.executeUpdate();
                }

                // 3. Hantar Notifikasi kepada Customer supaya muncul di halaman Notifications pelanggan
                String formattedId = String.format("REN-%03d", renewalId);
                String notifTitle = "Renewal Approved (" + formattedId + ")";
                String notifMsg = "Your renewal application " + formattedId + " (" + safeCompany + " - " + safePlan +
                                  ", RM " + String.format("%.2f", premium) + ") has been approved. Please proceed to payment.";
                if (notes != null && !notes.trim().isEmpty()) {
                    notifMsg += " Note: " + notes.trim();
                }

                insertCustomerNotification(conn, customerId, renewalId, notifTitle, notifMsg);

                conn.commit();
                return true;
            } catch (SQLException ex) {
                conn.rollback();
                throw ex;
            } finally {
                conn.setAutoCommit(true);
            }
        }
    }

    // Sisipkan notifikasi ke jadual NOTIFICATION mengikut lajur sebenar yang wujud dalam Oracle
    private void insertCustomerNotification(Connection conn, int customerId, int renewalId, String title, String message) {
        Set<String> cols = new HashSet<>();
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT COLUMN_NAME FROM USER_TAB_COLUMNS WHERE TABLE_NAME = 'NOTIFICATION'");
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                cols.add(rs.getString(1).toUpperCase());
            }
        } catch (SQLException ignored) {}

        if (cols.isEmpty() || !cols.contains("CUSTOMER_ID")) {
            return;
        }

        List<String> colNames = new ArrayList<>();
        List<String> placeholders = new ArrayList<>();
        List<Object> params = new ArrayList<>();

        colNames.add("CUSTOMER_ID");
        placeholders.add("?");
        params.add(customerId);

        if (cols.contains("RENEWAL_ID")) {
            colNames.add("RENEWAL_ID");
            placeholders.add("?");
            params.add(renewalId);
        }
        if (cols.contains("TITLE")) {
            colNames.add("TITLE");
            placeholders.add("?");
            params.add(title);
        }
        if (cols.contains("MESSAGE")) {
            colNames.add("MESSAGE");
            placeholders.add("?");
            params.add(message);
        }
        if (cols.contains("NOTIFICATION_TYPE")) {
            colNames.add("NOTIFICATION_TYPE");
            placeholders.add("?");
            params.add("approval");
        } else if (cols.contains("TYPE")) {
            colNames.add("TYPE");
            placeholders.add("?");
            params.add("approval");
        }
        if (cols.contains("STATUS")) {
            colNames.add("STATUS");
            placeholders.add("?");
            params.add("Unread");
        }
        if (cols.contains("IS_READ")) {
            colNames.add("IS_READ");
            placeholders.add("?");
            params.add(0);
        }
        if (cols.contains("CREATED_AT")) {
            colNames.add("CREATED_AT");
            placeholders.add("SYSDATE");
        } else if (cols.contains("NOTIFICATION_DATE")) {
            colNames.add("NOTIFICATION_DATE");
            placeholders.add("SYSDATE");
        }

        String sql = "INSERT INTO NOTIFICATION (" + String.join(", ", colNames) + ") VALUES (" + String.join(", ", placeholders) + ")";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            for (int i = 0; i < params.size(); i++) {
                Object val = params.get(i);
                if (val instanceof Integer) {
                    ps.setInt(i + 1, (Integer) val);
                } else {
                    ps.setString(i + 1, val.toString());
                }
            }
            ps.executeUpdate();
        } catch (SQLException e) {
            e.printStackTrace();
        }
    }

    public boolean rejectApplication(int renewalId, String reason) throws SQLException {
        String selectSql = "SELECT r.CUSTOMER_ID, r.VEHICLE_ID, v.PLATE_NUMBER " +
                           "FROM RENEWAL r JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                           "WHERE r.RENEWAL_ID = ?";
        String updateSql = "UPDATE RENEWAL SET STATUS = 'Rejected' WHERE RENEWAL_ID = ?";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int customerId = -1;
            int vehicleId  = -1;
            String plate   = "";

            try (PreparedStatement psSel = conn.prepareStatement(selectSql)) {
                psSel.setInt(1, renewalId);
                try (ResultSet rs = psSel.executeQuery()) {
                    if (rs.next()) {
                        customerId = rs.getInt("CUSTOMER_ID");
                        vehicleId  = rs.getInt("VEHICLE_ID");
                        plate      = rs.getString("PLATE_NUMBER");
                    } else {
                        conn.rollback();
                        return false;
                    }
                }
            }

            try (PreparedStatement psUpd = conn.prepareStatement(updateSql)) {
                psUpd.setInt(1, renewalId);
                psUpd.executeUpdate();
            }

            try (PreparedStatement psOpt = conn.prepareStatement("UPDATE RENEWAL SET REJECTION_REASON = ?, UPDATED_DATE = SYSDATE WHERE RENEWAL_ID = ?")) {
                psOpt.setString(1, reason);
                psOpt.setInt(2, renewalId);
                psOpt.executeUpdate();
            } catch (SQLException ignored) {}

            String formattedId = String.format("REN-%03d", renewalId);
            String title = "Renewal Application Rejected (" + formattedId + ")";
            String msg   = "Your renewal application (" + formattedId + ") for " + plate + " was rejected. Reason: " + reason;
            insertCustomerNotification(conn, customerId, renewalId, vehicleId, title, msg, "error");

            conn.commit();
            return true;
        } catch (SQLException ex) {
            if (conn != null) conn.rollback();
            throw ex;
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }

    public boolean markWhatsappSent(int renewalId) throws SQLException {
        String sql = "UPDATE RENEWAL SET STATUS = 'Waiting for Customer Confirmation' " +
                     "WHERE RENEWAL_ID = ? AND STATUS IN ('Pending Review', 'Pending', 'Waiting for Admin Verification')";
        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, renewalId);
                ps.executeUpdate();
            }
            try (PreparedStatement psOpt = conn.prepareStatement("UPDATE RENEWAL SET WHATSAPP_SENT = 1, UPDATED_DATE = SYSDATE WHERE RENEWAL_ID = ?")) {
                psOpt.setInt(1, renewalId);
                psOpt.executeUpdate();
            } catch (SQLException ignored) {}
            return true;
        }
    }

    public boolean saveAdminNotes(int renewalId, String notes) {
        String sql = "UPDATE RENEWAL SET ADMIN_NOTES = ?, UPDATED_DATE = SYSDATE WHERE RENEWAL_ID = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, notes);
            ps.setInt(2, renewalId);
            return ps.executeUpdate() > 0;
        } catch (SQLException ignored) {
            return false;
        }
    }
    
    public void saveRenewalDocument(int renewalId, String docType, String fileName, String fileUrl) {
        String[] ddlList = {
            "CREATE TABLE RENEWAL_DOCUMENT (" +
            "DOC_ID NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY, " +
            "RENEWAL_ID NUMBER NOT NULL, " +
            "DOC_TYPE VARCHAR2(100), " +
            "FILE_NAME VARCHAR2(255), " +
            "FILE_URL VARCHAR2(500), " +
            "UPLOADED_AT DATE DEFAULT SYSDATE)"
        };
        try (Connection conn = DBConnection.getConnection()) {
            for (String ddl : ddlList) {
                try (java.sql.Statement st = conn.createStatement()) {
                    st.executeUpdate(ddl);
                } catch (SQLException ignored) {}
            }
            String sql = "INSERT INTO RENEWAL_DOCUMENT (RENEWAL_ID, DOC_TYPE, FILE_NAME, FILE_URL, UPLOADED_AT) " +
                         "VALUES (?, ?, ?, ?, SYSDATE)";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, renewalId);
                ps.setString(2, docType);
                ps.setString(3, fileName);
                ps.setString(4, fileUrl);
                ps.executeUpdate();
            }
        } catch (SQLException e) {
            e.printStackTrace();
        }
    }

    public boolean settleRenewalApplication(int renewalId, String completionDateStr, String insuranceExpiryStr,
                                            String roadTaxExpiryStr, List<RenewalDocument> docs) throws SQLException {
        String selectSql = "SELECT r.CUSTOMER_ID, r.VEHICLE_ID, r.INSURANCE_ID, v.PLATE_NUMBER " +
                           "FROM RENEWAL r JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                           "WHERE r.RENEWAL_ID = ?";

        String updateRenSql = "UPDATE RENEWAL SET STATUS = 'Renewal Completed' WHERE RENEWAL_ID = ?";
        String updateInsSql = "UPDATE INSURANCE SET START_DATE = ?, EXPIRY_DATE = ? WHERE INSURANCE_ID = ?";
        String insertDocSql = "INSERT INTO DOCUMENT (RENEWAL_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, UPLOAD_DATE) " +
                              "VALUES (?, ?, ?, ?, ?, SYSDATE)";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int customerId  = -1;
            int vehicleId   = -1;
            int insuranceId = 0;
            String plate    = "";

            try (PreparedStatement psSel = conn.prepareStatement(selectSql)) {
                psSel.setInt(1, renewalId);
                try (ResultSet rs = psSel.executeQuery()) {
                    if (rs.next()) {
                        customerId  = rs.getInt("CUSTOMER_ID");
                        vehicleId   = rs.getInt("VEHICLE_ID");
                        insuranceId = rs.getInt("INSURANCE_ID");
                        plate       = rs.getString("PLATE_NUMBER");
                    } else {
                        conn.rollback();
                        return false;
                    }
                }
            }

            try (PreparedStatement psRen = conn.prepareStatement(updateRenSql)) {
                psRen.setInt(1, renewalId);
                psRen.executeUpdate();
            }

            Date compDate = Date.valueOf(completionDateStr);
            Date insExp   = Date.valueOf(insuranceExpiryStr);
            Date rtExp    = Date.valueOf(roadTaxExpiryStr);

            if (insuranceId > 0) {
                try (PreparedStatement psIns = conn.prepareStatement(updateInsSql)) {
                    psIns.setDate(1, compDate);
                    psIns.setDate(2, insExp);
                    psIns.setInt(3, insuranceId);
                    psIns.executeUpdate();
                }
            }

            try (PreparedStatement psOpt = conn.prepareStatement(
                    "UPDATE RENEWAL SET COMPLETION_DATE = ?, ROADTAX_EXPIRY_DATE = ?, UPDATED_DATE = SYSDATE WHERE RENEWAL_ID = ?")) {
                psOpt.setDate(1, compDate);
                psOpt.setDate(2, rtExp);
                psOpt.setInt(3, renewalId);
                psOpt.executeUpdate();
            } catch (SQLException ignored) {}

            if (docs != null && !docs.isEmpty()) {
                try (PreparedStatement psDoc = conn.prepareStatement(insertDocSql)) {
                    for (RenewalDocument d : docs) {
                        psDoc.setInt(1, renewalId);
                        psDoc.setString(2, d.getDocType());
                        psDoc.setString(3, d.getName());
                        psDoc.setString(4, d.getFilePath());
                        psDoc.setString(5, d.getSize());
                        psDoc.addBatch();
                    }
                    psDoc.executeBatch();
                }
            }

            String formattedId = String.format("REN-%03d", renewalId);
            String title = "Renewal Completed! (" + formattedId + ")";
            String msg   = "Your insurance & road tax renewal for " + plate + " is now completed (Expiry: " + insuranceExpiryStr + "). Download your documents under Track Renewal Status.";
            insertCustomerNotification(conn, customerId, renewalId, vehicleId, title, msg, "success");

            conn.commit();
            return true;
        } catch (SQLException ex) {
            if (conn != null) conn.rollback();
            throw ex;
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }

    public boolean quickUpdateRenewalStatus(int renewalId, String newStatus) throws SQLException {
        String selectInfoSql = "SELECT r.CUSTOMER_ID, r.VEHICLE_ID, v.PLATE_NUMBER " +
                               "FROM RENEWAL r JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                               "WHERE r.RENEWAL_ID = ?";
        String updateSql = "UPDATE RENEWAL SET STATUS = ? WHERE RENEWAL_ID = ?";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int customerId = -1;
            int vehicleId  = -1;
            String plate   = "";

            try (PreparedStatement psSel = conn.prepareStatement(selectInfoSql)) {
                psSel.setInt(1, renewalId);
                try (ResultSet rs = psSel.executeQuery()) {
                    if (rs.next()) {
                        customerId = rs.getInt("CUSTOMER_ID");
                        vehicleId  = rs.getInt("VEHICLE_ID");
                        plate      = rs.getString("PLATE_NUMBER");
                    } else {
                        conn.rollback();
                        return false;
                    }
                }
            }

            try (PreparedStatement psUpd = conn.prepareStatement(updateSql)) {
                psUpd.setString(1, newStatus);
                psUpd.setInt(2, renewalId);
                psUpd.executeUpdate();
            }

            try (PreparedStatement psOpt = conn.prepareStatement("UPDATE RENEWAL SET UPDATED_DATE = SYSDATE WHERE RENEWAL_ID = ?")) {
                psOpt.setInt(1, renewalId);
                psOpt.executeUpdate();
            } catch (SQLException ignored) {}

            String formattedId = String.format("REN-%03d", renewalId);
            String title = "Application Status Updated (" + formattedId + ")";
            String msg   = "Your renewal application for " + plate + " is now: " + newStatus + ".";
            String nType = "info";

            if ("Payment Required".equalsIgnoreCase(newStatus) || "Approved".equalsIgnoreCase(newStatus)) {
                title = "Please Proceed with Your Payment";
                msg   = "Your renewal application (" + formattedId + ") for " + plate + " has been approved. Please proceed with your payment.";
                nType = "success";
            } else if ("Renewal Completed".equalsIgnoreCase(newStatus)) {
                title = "Renewal Completed!";
                msg   = "Your insurance renewal (" + formattedId + ") for " + plate + " is completed. You can now view and download your documents.";
                nType = "success";
            } else if ("Rejected".equalsIgnoreCase(newStatus)) {
                title = "Renewal Application Rejected";
                msg   = "Your renewal application (" + formattedId + ") for " + plate + " was rejected. Please check details or contact admin.";
                nType = "error";
            }

            insertCustomerNotification(conn, customerId, renewalId, vehicleId, title, msg, nType);

            conn.commit();
            return true;
        } catch (SQLException ex) {
            if (conn != null) conn.rollback();
            throw ex;
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }

    public boolean addRenewalDocuments(int renewalId, List<RenewalDocument> docs) throws SQLException {
        if (docs == null || docs.isEmpty()) return false;

        String selectInfoSql = "SELECT r.CUSTOMER_ID, r.VEHICLE_ID, v.PLATE_NUMBER " +
                               "FROM RENEWAL r JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                               "WHERE r.RENEWAL_ID = ?";

        String insertDocSql = "INSERT INTO DOCUMENT (RENEWAL_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH, FILE_SIZE, UPLOAD_DATE) " +
                              "VALUES (?, ?, ?, ?, ?, SYSDATE)";

        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            int customerId = -1;
            int vehicleId  = -1;
            String plate   = "";

            try (PreparedStatement psSel = conn.prepareStatement(selectInfoSql)) {
                psSel.setInt(1, renewalId);
                try (ResultSet rs = psSel.executeQuery()) {
                    if (rs.next()) {
                        customerId = rs.getInt("CUSTOMER_ID");
                        vehicleId  = rs.getInt("VEHICLE_ID");
                        plate      = rs.getString("PLATE_NUMBER");
                    }
                }
            }

            try (PreparedStatement psDoc = conn.prepareStatement(insertDocSql)) {
                for (RenewalDocument d : docs) {
                    psDoc.setInt(1, renewalId);
                    psDoc.setString(2, d.getDocType());
                    psDoc.setString(3, d.getName());
                    psDoc.setString(4, d.getFilePath());
                    psDoc.setString(5, d.getSize());
                    psDoc.addBatch();
                }
                psDoc.executeBatch();
            }

            if (customerId > 0) {
                String formattedId = String.format("REN-%03d", renewalId);
                String title = "New Renewal Document Uploaded";
                String msg   = docs.size() + " document(s) uploaded for your renewal (" + formattedId + " · " + plate + "). View under Track Renewal Status.";
                insertCustomerNotification(conn, customerId, renewalId, vehicleId, title, msg, "info");
            }

            conn.commit();
            return true;
        } catch (SQLException ex) {
            if (conn != null) conn.rollback();
            throw ex;
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }

    public boolean deleteRenewalApplication(int renewalId) throws SQLException {
        String checkSql = "SELECT STATUS FROM RENEWAL WHERE RENEWAL_ID = ?";
        Connection conn = null;
        try {
            conn = DBConnection.getConnection();
            conn.setAutoCommit(false);

            String currentStatus = "";
            try (PreparedStatement psChk = conn.prepareStatement(checkSql)) {
                psChk.setInt(1, renewalId);
                try (ResultSet rs = psChk.executeQuery()) {
                    if (rs.next()) {
                        currentStatus = rs.getString("STATUS");
                    } else {
                        conn.rollback();
                        return false;
                    }
                }
            }

            if (!"Renewal Completed".equalsIgnoreCase(currentStatus) && !"Rejected".equalsIgnoreCase(currentStatus)) {
                conn.rollback();
                return false;
            }

            String[] childDeletes = {
                "DELETE FROM DOCUMENT WHERE RENEWAL_ID = ?",
                "DELETE FROM NOTIFICATION WHERE RENEWAL_ID = ?",
                "DELETE FROM PAYMENT WHERE RENEWAL_ID = ?"
            };
            for (String delSql : childDeletes) {
                try (PreparedStatement psChild = conn.prepareStatement(delSql)) {
                    psChild.setInt(1, renewalId);
                    psChild.executeUpdate();
                } catch (SQLException ignored) {}
            }

            try (PreparedStatement psDelRen = conn.prepareStatement("DELETE FROM RENEWAL WHERE RENEWAL_ID = ?")) {
                psDelRen.setInt(1, renewalId);
                int affected = psDelRen.executeUpdate();
                conn.commit();
                return affected > 0;
            }
        } catch (SQLException ex) {
            if (conn != null) conn.rollback();
            throw ex;
        } finally {
            if (conn != null) {
                conn.setAutoCommit(true);
                conn.close();
            }
        }
    }

    // ══════════════════════════════════════════════════════════════════════════
    // CUSTOMER RECORDS & CUSTOMER DETAIL METHODS
    // ══════════════════════════════════════════════════════════════════════════

    public List<AdminCustomerRecord> getAllCustomerRecords() throws SQLException {
        List<AdminCustomerRecord> customers = new ArrayList<>();
        Map<Integer, AdminCustomerRecord> custMap = new LinkedHashMap<>();

        String custSql = "SELECT c.*, (SELECT COUNT(*) FROM VEHICLE v WHERE v.CUSTOMER_ID = c.CUSTOMER_ID) AS VEH_COUNT " +
                         "FROM CUSTOMER c ORDER BY c.CUSTOMER_ID ASC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(custSql);
             ResultSet rs = ps.executeQuery()) {

            while (rs.next()) {
                AdminCustomerRecord rec = new AdminCustomerRecord();
                int cId = rs.getInt("CUSTOMER_ID");
                rec.setCustomerId(cId);
                rec.setFormattedId(String.format("CUST-%03d", cId));
                rec.setName(rs.getString("NAME") != null ? rs.getString("NAME") : "Customer");
                rec.setEmail(rs.getString("EMAIL") != null ? rs.getString("EMAIL") : "—");
                rec.setPhone(rs.getString("PHONE_NUM") != null ? rs.getString("PHONE_NUM") : "—");
                rec.setIcNumber(rs.getString("IC_NUM") != null ? rs.getString("IC_NUM") : "—");
                rec.setAddress(rs.getString("ADDRESS") != null ? rs.getString("ADDRESS") : "—");
                rec.setGender(hasColumn(rs, "GENDER") && rs.getString("GENDER") != null ? rs.getString("GENDER") : "Male");
                rec.setAge(hasColumn(rs, "AGE") && rs.getInt("AGE") > 0 ? rs.getInt("AGE") : 30);
                rec.setVehicleCount(rs.getInt("VEH_COUNT"));
                rec.setRenewalStatus("No Active Renewal");

                customers.add(rec);
                custMap.put(cId, rec);
            }
        }

        List<AdminAppSummary> allApps = getAllRenewalApplications();
        for (AdminAppSummary app : allApps) {
            AdminCustomerRecord parent = custMap.get(app.getCustomerId());
            if (parent != null) {
                parent.getApplications().add(app);
            }
        }

        for (AdminCustomerRecord rec : customers) {
            List<AdminAppSummary> cApps = rec.getApplications();
            if (!cApps.isEmpty()) {
                AdminAppSummary latest = cApps.get(0);
                rec.setLatestAppId(latest.getFormattedId());
                rec.setLatestRenewalId(latest.getRenewalId());

                boolean hasPending    = false;
                boolean hasApproved   = false;
                boolean hasInProgress = false;
                boolean hasCompleted  = false;

                for (AdminAppSummary a : cApps) {
                    String st = a.getStatus() != null ? a.getStatus().trim() : "";
                    if ("Pending Review".equalsIgnoreCase(st) || "Pending".equalsIgnoreCase(st)) {
                        hasPending = true;
                    } else if ("Approved".equalsIgnoreCase(st)) {
                        hasApproved = true;
                    } else if ("Waiting for Admin Verification".equalsIgnoreCase(st)
                            || "Waiting for Customer Confirmation".equalsIgnoreCase(st)
                            || "Payment Required".equalsIgnoreCase(st)
                            || "Payment Completed".equalsIgnoreCase(st)) {
                        hasInProgress = true;
                    } else if ("Renewal Completed".equalsIgnoreCase(st) || "Completed".equalsIgnoreCase(st)) {
                        hasCompleted = true;
                    }
                }

                if (hasPending) rec.setRenewalStatus("Pending Review");
                else if (hasApproved) rec.setRenewalStatus("Approved");
                else if (hasInProgress) rec.setRenewalStatus("In Progress");
                else if (hasCompleted) rec.setRenewalStatus("Completed");
                else rec.setRenewalStatus("No Active Renewal");
            }
        }

        return customers;
    }

    public AdminCustomerDetail getCustomerDetailById(int customerId) throws SQLException {
        String sql = "SELECT * FROM CUSTOMER WHERE CUSTOMER_ID = ?";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                if (!rs.next()) return null;

                AdminCustomerDetail detail = new AdminCustomerDetail();
                detail.setCustomerId(customerId);
                detail.setFormattedId(String.format("CUST-%03d", customerId));
                detail.setName(rs.getString("NAME") != null ? rs.getString("NAME") : "");
                detail.setEmail(rs.getString("EMAIL") != null ? rs.getString("EMAIL") : "");
                detail.setPhone(rs.getString("PHONE_NUM") != null ? rs.getString("PHONE_NUM") : "");
                detail.setIcNumber(rs.getString("IC_NUM") != null ? rs.getString("IC_NUM") : "");
                detail.setAddress(rs.getString("ADDRESS") != null ? rs.getString("ADDRESS") : "");
                detail.setGender(hasColumn(rs, "GENDER") && rs.getString("GENDER") != null ? rs.getString("GENDER") : "Male");
                detail.setAge(hasColumn(rs, "AGE") && rs.getInt("AGE") > 0 ? rs.getInt("AGE") : 30);
                detail.setIdType(hasColumn(rs, "ID_TYPE") && rs.getString("ID_TYPE") != null ? rs.getString("ID_TYPE") : "MyKad (IC)");

                double spent = 0.0;
                String paySql = "SELECT COALESCE(SUM(p.AMOUNT), 0) " +
                                "FROM PAYMENT p JOIN RENEWAL r ON p.RENEWAL_ID = r.RENEWAL_ID " +
                                "WHERE r.CUSTOMER_ID = ? AND UPPER(p.STATUS) = 'COMPLETED'";
                try (PreparedStatement psPay = conn.prepareStatement(paySql)) {
                    psPay.setInt(1, customerId);
                    try (ResultSet rsPay = psPay.executeQuery()) {
                        if (rsPay.next()) {
                            spent = rsPay.getDouble(1);
                        }
                    }
                } catch (SQLException ignored) {}

                List<AdminAppSummary> allApps = getAllRenewalApplications();
                double fallbackSpent = 0.0;
                for (AdminAppSummary app : allApps) {
                    if (app.getCustomerId() == customerId) {
                        detail.getApplications().add(app);
                        if ("Renewal Completed".equalsIgnoreCase(app.getStatus())
                                || "Payment Completed".equalsIgnoreCase(app.getStatus())) {
                            fallbackSpent += app.getPricePerYear();
                        }
                    }
                }

                detail.setTotalSpent(spent > 0 ? spent : fallbackSpent);
                return detail;
            }
        }
    }

    public boolean updateCustomerProfile(int customerId, String name, String phone, String email,
                                         String gender, int age, String idNumber, String address) throws SQLException {
        String coreSql = "UPDATE CUSTOMER SET NAME = ?, PHONE_NUM = ?, EMAIL = ?, IC_NUM = ?, ADDRESS = ? WHERE CUSTOMER_ID = ?";

        try (Connection conn = DBConnection.getConnection()) {
            boolean updated;
            try (PreparedStatement ps = conn.prepareStatement(coreSql)) {
                ps.setString(1, name);
                ps.setString(2, phone);
                ps.setString(3, email);
                ps.setString(4, idNumber);
                ps.setString(5, address);
                ps.setInt(6, customerId);
                updated = ps.executeUpdate() > 0;
            }

            try (PreparedStatement psOpt = conn.prepareStatement("UPDATE CUSTOMER SET GENDER = ?, AGE = ? WHERE CUSTOMER_ID = ?")) {
                psOpt.setString(1, gender);
                psOpt.setInt(2, age);
                psOpt.setInt(3, customerId);
                psOpt.executeUpdate();
            } catch (SQLException ignored) {}

            return updated;
        }
    }

    // ══════════════════════════════════════════════════════════════════════════
    // FINANCE & AUDIT METHODS (admin/finance.jsp)
    // ══════════════════════════════════════════════════════════════════════════

    public Map<String, FinanceMonthSummary> getSixMonthFinanceData() {
        Map<String, FinanceMonthSummary> map = new LinkedHashMap<>();
        map.put("Jan", new FinanceMonthSummary("Jan", 14200, 12780, 1420, 12));
        map.put("Feb", new FinanceMonthSummary("Feb", 18500, 16650, 1850, 16));
        map.put("Mar", new FinanceMonthSummary("Mar", 16800, 15120, 1680, 14));
        map.put("Apr", new FinanceMonthSummary("Apr", 22400, 20160, 2240, 19));
        map.put("May", new FinanceMonthSummary("May", 25900, 23310, 2590, 22));
        map.put("Jun", new FinanceMonthSummary("Jun", 29400, 26460, 2940, 26));

        String sql = "SELECT TO_CHAR(PAYMENT_DATE, 'Mon') AS MTH, SUM(AMOUNT) AS TOTAL, COUNT(*) AS CNT " +
                     "FROM PAYMENT WHERE UPPER(STATUS) = 'COMPLETED' " +
                     "GROUP BY TO_CHAR(PAYMENT_DATE, 'Mon')";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String mth = rs.getString("MTH");
                double total = rs.getDouble("TOTAL");
                int cnt = rs.getInt("CNT");
                if (mth != null && map.containsKey(mth) && total > 0) {
                    FinanceMonthSummary cur = map.get(mth);
                    double newRev = cur.getRevenue() + total;
                    double newProfit = Math.round(newRev * 0.10 * 100.0) / 100.0;
                    double newPayouts = newRev - newProfit;
                    cur.setRevenue(newRev);
                    cur.setPayouts(newPayouts);
                    cur.setProfit(newProfit);
                    cur.setTransactions(cur.getTransactions() + cnt);
                }
            }
        } catch (SQLException ignored) {}

        return map;
    }

    public Map<String, List<FinanceAuditItem>> getAuditTrailByMonth() {
        Map<String, List<FinanceAuditItem>> auditMap = new LinkedHashMap<>();
        String[] months = {"Jan", "Feb", "Mar", "Apr", "May", "Jun"};
        for (String m : months) {
            auditMap.put(m, new ArrayList<>());
        }

        String sql = "SELECT p.PAYMENT_ID, p.AMOUNT, p.PAYMENT_DATE, TO_CHAR(p.PAYMENT_DATE, 'Mon') AS MTH, " +
                     "c.NAME AS CUST_NAME, i.INSURANCE_TYPE " +
                     "FROM PAYMENT p " +
                     "JOIN RENEWAL r ON p.RENEWAL_ID = r.RENEWAL_ID " +
                     "JOIN CUSTOMER c ON r.CUSTOMER_ID = c.CUSTOMER_ID " +
                     "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                     "WHERE UPPER(p.STATUS) = 'COMPLETED' " +
                     "ORDER BY p.PAYMENT_DATE DESC, p.PAYMENT_ID DESC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String mth = rs.getString("MTH");
                if (mth != null && auditMap.containsKey(mth)) {
                    int payId = rs.getInt("PAYMENT_ID");
                    double amt = rs.getDouble("AMOUNT");
                    double comm = Math.round(amt * 0.10 * 100.0) / 100.0;
                    double net = amt - comm;
                    String dateStr = rs.getDate("PAYMENT_DATE") != null ? rs.getDate("PAYMENT_DATE").toString() : "2025-06-25";
                    String provider = rs.getString("INSURANCE_TYPE") != null ? rs.getString("INSURANCE_TYPE") : "Allianz";
                    auditMap.get(mth).add(new FinanceAuditItem(
                        String.format("TXN-%04d", payId),
                        rs.getString("CUST_NAME"),
                        "Ins + RT",
                        provider,
                        amt,
                        comm,
                        net,
                        dateStr,
                        "Paid"
                    ));
                }
            }
        } catch (SQLException ignored) {}

        auditMap.get("Jun").add(new FinanceAuditItem("TXN-0061", "Ahmad Razif", "Ins + RT", "Allianz", 1545, 154, 1391, "2025-06-25", "Paid"));
        auditMap.get("Jun").add(new FinanceAuditItem("TXN-0060", "Siti Nurhaliza", "Insurance", "Zurich Takaful", 680, 68, 612, "2025-06-22", "Paid"));
        auditMap.get("Jun").add(new FinanceAuditItem("TXN-0059", "Mohd Farizal", "Ins + RT", "Tokio Marine", 1120, 112, 1008, "2025-06-20", "Paid"));

        auditMap.get("May").add(new FinanceAuditItem("TXN-0058", "Nurul Ain", "Insurance", "Takaful Malaysia", 890, 89, 801, "2025-05-28", "Paid"));
        auditMap.get("May").add(new FinanceAuditItem("TXN-0057", "Hazwan Zulkifli", "Ins + RT", "AIG", 1340, 134, 1206, "2025-05-18", "Paid"));

        auditMap.get("Mar").add(new FinanceAuditItem("TXN-0054", "Lim Wei Jie", "Ins + RT", "Etiqa Takaful", 1250, 125, 1125, "2025-03-19", "Paid"));
        auditMap.get("Feb").add(new FinanceAuditItem("TXN-0051", "Priya Nair", "Insurance", "Allianz", 980, 98, 882, "2025-02-14", "Paid"));
        auditMap.get("Jan").add(new FinanceAuditItem("TXN-0048", "Khairul Anuar", "Ins + RT", "Zurich Takaful", 1420, 142, 1278, "2025-01-21", "Paid"));

        return auditMap;
    }

    // ══════════════════════════════════════════════════════════════════════════
    // EMPLOYEE MANAGEMENT METHODS (admin/employees.jsp -> jadual EMPLOYEE)
    // ══════════════════════════════════════════════════════════════════════════

    public List<AdminEmployee> getAllEmployees() {
        List<AdminEmployee> list = new ArrayList<>();
        String sql = "SELECT * FROM EMPLOYEE ORDER BY EMPLOYEE_ID ASC";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                int id = rs.getInt("EMPLOYEE_ID");
                String name = rs.getString("EMPLOYEE_NAME") != null ? rs.getString("EMPLOYEE_NAME") : "Employee";
                String email = rs.getString("EMAIL") != null ? rs.getString("EMAIL") : "staff@ensuredrive.my";
                String phone = hasColumn(rs, "PHONE_NUM") && rs.getString("PHONE_NUM") != null
                        ? rs.getString("PHONE_NUM")
                        : "011-2345 6789";
                String rawRole = hasColumn(rs, "ROLE") && rs.getString("ROLE") != null
                        ? rs.getString("ROLE").trim()
                        : "STAFF";
                String displayRole = "ADMIN".equalsIgnoreCase(rawRole) ? "Admin" : "Staff";
                String status = hasColumn(rs, "STATUS") && rs.getString("STATUS") != null
                        ? rs.getString("STATUS")
                        : "Active";

                list.add(new AdminEmployee(
                    id,
                    String.format("EMP-%03d", id),
                    name,
                    email,
                    phone,
                    displayRole,
                    status
                ));
            }
        } catch (SQLException ignored) {}

        return list;
    }

    public boolean addEmployee(String name, String email, String phone, String role) throws SQLException {
        String dbRole = "Admin".equalsIgnoreCase(role) ? "ADMIN" : "STAFF";
        String fullSql = "INSERT INTO EMPLOYEE (EMPLOYEE_NAME, EMAIL, PASSWORD, ROLE, PHONE_NUM, STATUS) VALUES (?, ?, ?, ?, ?, 'Active')";
        String fallbackSql = "INSERT INTO EMPLOYEE (EMPLOYEE_NAME, EMAIL, PASSWORD, ROLE) VALUES (?, ?, ?, ?)";

        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(fullSql)) {
                ps.setString(1, name);
                ps.setString(2, email);
                ps.setString(3, "EnsureDrive@123");
                ps.setString(4, dbRole);
                ps.setString(5, phone);
                return ps.executeUpdate() > 0;
            } catch (SQLException e) {
                try (PreparedStatement psFallback = conn.prepareStatement(fallbackSql)) {
                    psFallback.setString(1, name);
                    psFallback.setString(2, email);
                    psFallback.setString(3, "EnsureDrive@123");
                    psFallback.setString(4, dbRole);
                    return psFallback.executeUpdate() > 0;
                }
            }
        }
    }

    public boolean updateEmployeeRole(int employeeId, String role) throws SQLException {
        String dbRole = "Admin".equalsIgnoreCase(role) ? "ADMIN" : "STAFF";
        String sql = "UPDATE EMPLOYEE SET ROLE = ? WHERE EMPLOYEE_ID = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, dbRole);
            ps.setInt(2, employeeId);
            return ps.executeUpdate() > 0;
        }
    }

    public boolean toggleEmployeeStatus(int employeeId) throws SQLException {
        String selectSql = "SELECT STATUS FROM EMPLOYEE WHERE EMPLOYEE_ID = ?";
        String updateSql = "UPDATE EMPLOYEE SET STATUS = ? WHERE EMPLOYEE_ID = ?";

        try (Connection conn = DBConnection.getConnection()) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate("ALTER TABLE EMPLOYEE ADD (STATUS VARCHAR2(20) DEFAULT 'Active')");
            } catch (SQLException ignored) {}

            String currentStatus = "Active";
            try (PreparedStatement psSel = conn.prepareStatement(selectSql)) {
                psSel.setInt(1, employeeId);
                try (ResultSet rs = psSel.executeQuery()) {
                    if (rs.next() && rs.getString("STATUS") != null) {
                        currentStatus = rs.getString("STATUS");
                    }
                }
            }

            String nextStatus = "Active".equalsIgnoreCase(currentStatus) ? "Inactive" : "Active";
            try (PreparedStatement psUpd = conn.prepareStatement(updateSql)) {
                psUpd.setString(1, nextStatus);
                psUpd.setInt(2, employeeId);
                return psUpd.executeUpdate() > 0;
            }
        }
    }

    // ══════════════════════════════════════════════════════════════════════════
    // ADMIN NOTIFICATIONS METHODS (admin/notification.jsp)
    // ══════════════════════════════════════════════════════════════════════════

    private void ensureAdminNotificationTable(Connection conn) {
        String createSql = "CREATE TABLE ADMIN_NOTIFICATION (" +
                           "NOTIF_ID NUMBER GENERATED BY DEFAULT ON NULL AS IDENTITY PRIMARY KEY, " +
                           "TITLE VARCHAR2(200) NOT NULL, " +
                           "MESSAGE VARCHAR2(1000) NOT NULL, " +
                           "NOTIF_TYPE VARCHAR2(30) DEFAULT 'info', " +
                           "IS_READ NUMBER(1) DEFAULT 0, " +
                           "CREATED_AT TIMESTAMP DEFAULT CURRENT_TIMESTAMP)";
        try (Statement st = conn.createStatement()) {
            st.executeUpdate(createSql);

            String seedSql = "INSERT INTO ADMIN_NOTIFICATION (TITLE, MESSAGE, NOTIF_TYPE, IS_READ) VALUES (?, ?, ?, ?)";
            try (PreparedStatement ps = conn.prepareStatement(seedSql)) {
                ps.setString(1, "New Renewal Application Submitted (REN-005)");
                ps.setString(2, "Ahmad Razif submitted a Comprehensive renewal request for VKA 8821 (Allianz). Review documents to issue quotation.");
                ps.setString(3, "warning");
                ps.setInt(4, 0);
                ps.addBatch();

                ps.setString(1, "Customer Completed Payment (REN-004)");
                ps.setString(2, "Siti Nurhaliza completed FPX payment of RM 680.00 for JRT 4410 (Zurich Takaful). Ready for policy settlement.");
                ps.setString(3, "success");
                ps.setInt(4, 0);
                ps.addBatch();

                ps.setString(1, "Additional Document Uploaded (REN-003)");
                ps.setString(2, "Mohd Farizal uploaded Vehicle Ownership Certificate (VOC) for WXY 1920.");
                ps.setString(3, "info");
                ps.setInt(4, 0);
                ps.addBatch();

                ps.setString(1, "Policy Renewal Completed (REN-001)");
                ps.setString(2, "Cover note and road tax receipt for BNM 3309 have been issued and sent to Nurul Ain.");
                ps.setString(3, "success");
                ps.setInt(4, 1);
                ps.addBatch();

                ps.executeBatch();
            }
        } catch (SQLException ignored) {}
    }

    public List<AdminNotificationItem> getAdminNotifications() {
        List<AdminNotificationItem> list = new ArrayList<>();
        String sql = "SELECT NOTIF_ID, TITLE, MESSAGE, NOTIF_TYPE, IS_READ, CREATED_AT " +
                     "FROM ADMIN_NOTIFICATION ORDER BY IS_READ ASC, NOTIF_ID DESC";

        SimpleDateFormat sdf = new SimpleDateFormat("dd MMM yyyy, hh:mm a");

        try (Connection conn = DBConnection.getConnection()) {
            ensureAdminNotificationTable(conn);

            try (PreparedStatement ps = conn.prepareStatement(sql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int id = rs.getInt("NOTIF_ID");
                    String title = rs.getString("TITLE") != null ? rs.getString("TITLE") : "System Notification";
                    String message = rs.getString("MESSAGE") != null ? rs.getString("MESSAGE") : "";
                    String type = rs.getString("NOTIF_TYPE") != null ? rs.getString("NOTIF_TYPE").toLowerCase() : "info";
                    if (!type.equals("warning") && !type.equals("success") && !type.equals("info") && !type.equals("error")) {
                        type = "info";
                    }
                    boolean isRead = rs.getInt("IS_READ") == 1;
                    Timestamp ts = rs.getTimestamp("CREATED_AT");
                    String timeStr = (ts != null) ? sdf.format(ts) : "Just now";

                    list.add(new AdminNotificationItem(id, title, message, type, isRead, timeStr));
                }
            }
        } catch (SQLException ignored) {}

        return list;
    }

    public boolean markAdminNotificationsRead(List<Integer> ids) throws SQLException {
        if (ids == null || ids.isEmpty()) return false;
        String sql = "UPDATE ADMIN_NOTIFICATION SET IS_READ = 1 WHERE NOTIF_ID = ?";
        try (Connection conn = DBConnection.getConnection()) {
            ensureAdminNotificationTable(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (Integer id : ids) {
                    ps.setInt(1, id);
                    ps.addBatch();
                }
                ps.executeBatch();
                return true;
            }
        }
    }

    public boolean deleteAdminNotifications(List<Integer> ids) throws SQLException {
        if (ids == null || ids.isEmpty()) return false;
        String sql = "DELETE FROM ADMIN_NOTIFICATION WHERE NOTIF_ID = ?";
        try (Connection conn = DBConnection.getConnection()) {
            ensureAdminNotificationTable(conn);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (Integer id : ids) {
                    ps.setInt(1, id);
                    ps.addBatch();
                }
                ps.executeBatch();
                return true;
            }
        }
    }

    // ══════════════════════════════════════════════════════════════════════════
    // ADMIN PROFILE METHODS (admin/profile.jsp -> jadual EMPLOYEE)
    // ══════════════════════════════════════════════════════════════════════════

    private void ensureEmployeeProfileColumns(Connection conn) {
        String[] alterStatements = {
            "ALTER TABLE EMPLOYEE ADD (PHONE_NUM VARCHAR2(30))",
            "ALTER TABLE EMPLOYEE ADD (PROFILE_PIC VARCHAR2(500))"
        };
        for (String sql : alterStatements) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate(sql);
            } catch (SQLException ignored) {}
        }
    }

    public AdminProfileInfo getAdminProfile(int employeeId, String fallbackName, String fallbackEmail) {
        String safeName = (fallbackName != null && !fallbackName.trim().isEmpty()) ? fallbackName.trim() : "Nurul Azira";
        String safeEmail = (fallbackEmail != null && !fallbackEmail.trim().isEmpty()) ? fallbackEmail.trim() : "nurulazira@gmail.com";
        AdminProfileInfo info = new AdminProfileInfo(employeeId, safeName, safeEmail, "011-2345678", "System Administrator", null);

        String sql = (employeeId > 0)
                ? "SELECT * FROM EMPLOYEE WHERE EMPLOYEE_ID = ?"
                : "SELECT * FROM EMPLOYEE WHERE LOWER(EMAIL) = LOWER(?)";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            if (employeeId > 0) {
                ps.setInt(1, employeeId);
            } else {
                ps.setString(1, safeEmail);
            }

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    info.setAdminId(rs.getInt("EMPLOYEE_ID"));
                    if (rs.getString("EMPLOYEE_NAME") != null && !rs.getString("EMPLOYEE_NAME").trim().isEmpty()) {
                        info.setName(rs.getString("EMPLOYEE_NAME").trim());
                    }
                    if (rs.getString("EMAIL") != null && !rs.getString("EMAIL").trim().isEmpty()) {
                        info.setEmail(rs.getString("EMAIL").trim());
                    }
                    if (hasColumn(rs, "PHONE_NUM") && rs.getString("PHONE_NUM") != null && !rs.getString("PHONE_NUM").trim().isEmpty()) {
                        info.setPhone(rs.getString("PHONE_NUM").trim());
                    }
                    if (hasColumn(rs, "ROLE") && rs.getString("ROLE") != null && !rs.getString("ROLE").trim().isEmpty()) {
                        String dbRole = rs.getString("ROLE").trim();
                        info.setRole("ADMIN".equalsIgnoreCase(dbRole) ? "System Administrator" : dbRole);
                    }
                    if (hasColumn(rs, "PROFILE_PIC") && rs.getString("PROFILE_PIC") != null && !rs.getString("PROFILE_PIC").trim().isEmpty()) {
                        info.setProfilePic(rs.getString("PROFILE_PIC").trim());
                    }
                }
            }
        } catch (SQLException ignored) {}

        return info;
    }

    public boolean updateAdminProfile(int employeeId, String currentEmail, String name, String email, String phone) throws SQLException {
        try (Connection conn = DBConnection.getConnection()) {
            ensureEmployeeProfileColumns(conn);

            if (employeeId > 0) {
                String sql = "UPDATE EMPLOYEE SET EMPLOYEE_NAME = ?, EMAIL = ?, PHONE_NUM = ? WHERE EMPLOYEE_ID = ?";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, name);
                    ps.setString(2, email);
                    ps.setString(3, phone);
                    ps.setInt(4, employeeId);
                    return ps.executeUpdate() > 0;
                }
            } else {
                String sql = "UPDATE EMPLOYEE SET EMPLOYEE_NAME = ?, EMAIL = ?, PHONE_NUM = ? WHERE LOWER(EMAIL) = LOWER(?)";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, name);
                    ps.setString(2, email);
                    ps.setString(3, phone);
                    ps.setString(4, currentEmail);
                    return ps.executeUpdate() > 0;
                }
            }
        }
    }

    public boolean updateAdminProfilePic(int employeeId, String currentEmail, String profilePicPath) throws SQLException {
        try (Connection conn = DBConnection.getConnection()) {
            ensureEmployeeProfileColumns(conn);

            if (employeeId > 0) {
                String sql = "UPDATE EMPLOYEE SET PROFILE_PIC = ? WHERE EMPLOYEE_ID = ?";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, profilePicPath);
                    ps.setInt(2, employeeId);
                    return ps.executeUpdate() > 0;
                }
            } else {
                String sql = "UPDATE EMPLOYEE SET PROFILE_PIC = ? WHERE LOWER(EMAIL) = LOWER(?)";
                try (PreparedStatement ps = conn.prepareStatement(sql)) {
                    ps.setString(1, profilePicPath);
                    ps.setString(2, currentEmail);
                    return ps.executeUpdate() > 0;
                }
            }
        }
    }
}