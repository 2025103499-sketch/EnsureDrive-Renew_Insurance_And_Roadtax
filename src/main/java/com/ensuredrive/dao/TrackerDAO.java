package com.ensuredrive.dao;

import java.nio.file.Paths;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import com.ensuredrive.model.RenewalDocument;
import com.ensuredrive.util.DBConnection;

public class TrackerDAO {

    public static class TrackerItem {
        private int renewalId;
        private int customerId;
        private int vehicleId;
        private String plateNumber;
        private String brand;
        private String model;
        private String renewalType;
        private String status;
        private Date renewalDate;
        private String insuranceType;
        private String coverageType;
        private double pricePerYear;
        private Date insuranceExpiry;
        private Date roadTaxExpiry;
        private String pickupNotes;
        private String adminNotes;
        private Double paymentAmount;
        private String paymentMethod;
        private Date paymentDate;
        private List<RenewalDocument> documents = new ArrayList<>();

        public String getFormattedId() {
            return String.format("REN-%03d", renewalId);
        }

        public int getRenewalId() { return renewalId; }
        public void setRenewalId(int renewalId) { this.renewalId = renewalId; }

        public int getCustomerId() { return customerId; }
        public void setCustomerId(int customerId) { this.customerId = customerId; }

        public int getVehicleId() { return vehicleId; }
        public void setVehicleId(int vehicleId) { this.vehicleId = vehicleId; }

        public String getPlateNumber() { return plateNumber; }
        public void setPlateNumber(String plateNumber) { this.plateNumber = plateNumber; }

        public String getBrand() { return brand; }
        public void setBrand(String brand) { this.brand = brand; }

        public String getModel() { return model; }
        public void setModel(String model) { this.model = model; }

        public String getRenewalType() { return renewalType; }
        public void setRenewalType(String renewalType) { this.renewalType = renewalType; }

        public String getStatus() { return status; }
        public void setStatus(String status) { this.status = status; }

        public Date getRenewalDate() { return renewalDate; }
        public void setRenewalDate(Date renewalDate) { this.renewalDate = renewalDate; }

        public String getInsuranceType() { return insuranceType; }
        public void setInsuranceType(String insuranceType) { this.insuranceType = insuranceType; }

        public String getCoverageType() { return coverageType; }
        public void setCoverageType(String coverageType) { this.coverageType = coverageType; }

        public double getPricePerYear() { return pricePerYear; }
        public void setPricePerYear(double pricePerYear) { this.pricePerYear = pricePerYear; }

        public Date getInsuranceExpiry() { return insuranceExpiry; }
        public void setInsuranceExpiry(Date insuranceExpiry) { this.insuranceExpiry = insuranceExpiry; }

        public Date getRoadTaxExpiry() { return roadTaxExpiry; }
        public void setRoadTaxExpiry(Date roadTaxExpiry) { this.roadTaxExpiry = roadTaxExpiry; }

        public String getPickupNotes() { return pickupNotes; }
        public void setPickupNotes(String pickupNotes) { this.pickupNotes = pickupNotes; }

        public String getAdminNotes() { return adminNotes; }
        public void setAdminNotes(String adminNotes) { this.adminNotes = adminNotes; }

        public Double getPaymentAmount() { return paymentAmount; }
        public void setPaymentAmount(Double paymentAmount) { this.paymentAmount = paymentAmount; }

        public String getPaymentMethod() { return paymentMethod; }
        public void setPaymentMethod(String paymentMethod) { this.paymentMethod = paymentMethod; }

        public Date getPaymentDate() { return paymentDate; }
        public void setPaymentDate(Date paymentDate) { this.paymentDate = paymentDate; }

        public List<RenewalDocument> getDocuments() { return documents; }
        public void setDocuments(List<RenewalDocument> documents) { this.documents = documents; }
    }

    private Set<String> getTableColumns(Connection conn, String tableName) {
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

    private void ensureSchema(Connection conn) {
        String[] alters = {
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS PICKUP_NOTES VARCHAR(500)",
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS ADMIN_NOTES VARCHAR(1000)",
            "ALTER TABLE RENEWAL ADD COLUMN IF NOT EXISTS RENEWAL_TYPE VARCHAR(50) DEFAULT 'INSURANCE'"
        };
        for (String sql : alters) {
            try (Statement st = conn.createStatement()) {
                st.executeUpdate(sql);
            } catch (SQLException ignored) {}
        }
    }

    public List<TrackerItem> getCustomerTrackerItems(int customerId) throws SQLException {
        List<TrackerItem> items = new ArrayList<>();

        try (Connection conn = DBConnection.getConnection()) {
            ensureSchema(conn);
            Set<String> renCols = getTableColumns(conn, "RENEWAL");
            Set<String> vehCols = getTableColumns(conn, "VEHICLE");

            StringBuilder sql = new StringBuilder();
            sql.append("SELECT r.RENEWAL_ID, r.CUSTOMER_ID, r.VEHICLE_ID, r.RENEWAL_DATE, ");
            sql.append("COALESCE(r.STATUS, 'Pending Review') AS STATUS, ");
            sql.append(renCols.contains("RENEWAL_TYPE") ? "COALESCE(r.RENEWAL_TYPE, 'INSURANCE') AS RENEWAL_TYPE, " : "'INSURANCE' AS RENEWAL_TYPE, ");
            sql.append(renCols.contains("PICKUP_NOTES") ? "r.PICKUP_NOTES, " : "NULL AS PICKUP_NOTES, ");
            sql.append(renCols.contains("ADMIN_NOTES") ? "r.ADMIN_NOTES, " : "NULL AS ADMIN_NOTES, ");
            sql.append("v.PLATE_NUMBER, v.BRAND, v.MODEL, ");
            sql.append(vehCols.contains("INSURANCE_EXPIRY") ? "v.INSURANCE_EXPIRY, " : "NULL AS INSURANCE_EXPIRY, ");
            sql.append(vehCols.contains("ROADTAX_EXPIRY") ? "v.ROADTAX_EXPIRY, " :
                       (vehCols.contains("ROAD_TAX_EXPIRY") ? "v.ROAD_TAX_EXPIRY AS ROADTAX_EXPIRY, " : "NULL AS ROADTAX_EXPIRY, "));
            sql.append("i.INSURANCE_TYPE, i.COVERAGE_TYPE, COALESCE(i.PRICE_PER_YEAR, 0) AS PRICE_PER_YEAR ");
            sql.append("FROM RENEWAL r ");
            sql.append("JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID ");
            sql.append("LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID ");
            sql.append("WHERE r.CUSTOMER_ID = ? ");
            sql.append("ORDER BY r.RENEWAL_ID DESC");

            try (PreparedStatement ps = conn.prepareStatement(sql.toString())) {
                ps.setInt(1, customerId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        TrackerItem item = new TrackerItem();
                        item.setRenewalId(rs.getInt("RENEWAL_ID"));
                        item.setCustomerId(rs.getInt("CUSTOMER_ID"));
                        item.setVehicleId(rs.getInt("VEHICLE_ID"));
                        item.setRenewalDate(rs.getDate("RENEWAL_DATE"));
                        item.setStatus(rs.getString("STATUS"));
                        item.setRenewalType(rs.getString("RENEWAL_TYPE"));
                        item.setPickupNotes(rs.getString("PICKUP_NOTES"));
                        item.setAdminNotes(rs.getString("ADMIN_NOTES"));
                        item.setPlateNumber(rs.getString("PLATE_NUMBER"));
                        item.setBrand(rs.getString("BRAND"));
                        item.setModel(rs.getString("MODEL"));
                        item.setInsuranceExpiry(rs.getDate("INSURANCE_EXPIRY"));
                        item.setRoadTaxExpiry(rs.getDate("ROADTAX_EXPIRY"));
                        item.setInsuranceType(rs.getString("INSURANCE_TYPE"));
                        item.setCoverageType(rs.getString("COVERAGE_TYPE"));
                        item.setPricePerYear(rs.getDouble("PRICE_PER_YEAR"));

                        populatePaymentInfo(conn, item);
                        item.setDocuments(loadDocumentsForRenewal(conn, item.getRenewalId()));
                        items.add(item);
                    }
                }
            }
        }
        return items;
    }

    private void populatePaymentInfo(Connection conn, TrackerItem item) {
        Set<String> payCols = getTableColumns(conn, "PAYMENT");
        if (payCols.isEmpty() || !payCols.contains("RENEWAL_ID")) {
            return;
        }
        String amountCol = payCols.contains("AMOUNT") ? "AMOUNT" : (payCols.contains("TOTAL_AMOUNT") ? "TOTAL_AMOUNT" : null);
        String methodCol = payCols.contains("PAYMENT_METHOD") ? "PAYMENT_METHOD" : (payCols.contains("METHOD") ? "METHOD" : null);
        String dateCol   = payCols.contains("PAYMENT_DATE") ? "PAYMENT_DATE" : (payCols.contains("PAID_DATE") ? "PAID_DATE" : null);

        if (amountCol == null) return;

        String sql = "SELECT " + amountCol + " AS AMT" +
                     (methodCol != null ? ", " + methodCol + " AS MTD" : ", 'Online Banking' AS MTD") +
                     (dateCol != null ? ", " + dateCol + " AS PDT" : ", NULL AS PDT") +
                     " FROM PAYMENT WHERE RENEWAL_ID = ? ORDER BY PAYMENT_ID DESC LIMIT 1";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, item.getRenewalId());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    item.setPaymentAmount(rs.getDouble("AMT"));
                    item.setPaymentMethod(rs.getString("MTD"));
                    item.setPaymentDate(rs.getDate("PDT"));
                }
            }
        } catch (SQLException ignored) {}
    }

    private List<RenewalDocument> loadDocumentsForRenewal(Connection conn, int renewalId) {
        List<RenewalDocument> docs = new ArrayList<>();
        String[] candidateTables = {"RENEWAL_DOCUMENT", "RENEWAL_DOCUMENTS", "DOCUMENT"};

        for (String table : candidateTables) {
            Set<String> cols = getTableColumns(conn, table);
            if (cols.isEmpty() || !cols.contains("RENEWAL_ID")) continue;

            String typeCol = cols.contains("DOC_TYPE") ? "DOC_TYPE" : (cols.contains("DOCUMENT_TYPE") ? "DOCUMENT_TYPE" : "'Document'");
            String nameCol = cols.contains("FILE_NAME") ? "FILE_NAME" : (cols.contains("DOCUMENT_NAME") ? "DOCUMENT_NAME" : (cols.contains("NAME") ? "NAME" : "'Document.pdf'"));
            String pathCol = cols.contains("FILE_PATH") ? "FILE_PATH" : (cols.contains("FILE_URL") ? "FILE_URL" : (cols.contains("DOCUMENT_PATH") ? "DOCUMENT_PATH" : "''"));

            String sql = "SELECT " + typeCol + " AS DTYPE, " + nameCol + " AS FNAME, " + pathCol + " AS FPATH " +
                         "FROM " + table + " WHERE RENEWAL_ID = ?";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                ps.setInt(1, renewalId);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        RenewalDocument doc = new RenewalDocument();
                        doc.setRenewalId(renewalId);
                        doc.setDocType(rs.getString("DTYPE"));
                        doc.setName(rs.getString("FNAME"));
                        String rawPath = rs.getString("FPATH");
                        if (rawPath != null && !rawPath.isEmpty() && !"#pickup-info".equals(rawPath)) {
                            String fileOnly = Paths.get(rawPath).getFileName().toString();
                            doc.setFilePath(fileOnly);
                        } else {
                            doc.setFilePath("#pickup-info");
                        }
                        docs.add(doc);
                    }
                }
                if (!docs.isEmpty()) return docs;
            } catch (SQLException ignored) {}
        }
        return docs;
    }
}