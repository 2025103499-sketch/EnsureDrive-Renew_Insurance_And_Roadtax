package com.ensuredrive.util;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

public class InsuranceCalculator {

    public static class QuotationBreakdown {
        public BigDecimal basePrice;
        public BigDecimal ncdPercent;
        public BigDecimal ncdDiscount;
        public BigDecimal priceAfterNcd;
        public BigDecimal sstPercent;
        public BigDecimal sstAmount;
        public BigDecimal stampDuty;
        public BigDecimal insuranceBaseTotal; // Selepas NCD + SST 8% + Duti Setem
        public BigDecimal agencyFeePercent;
        public BigDecimal agencyFeeAmount;
        public BigDecimal serviceCharge;
        public BigDecimal additionalRoadTax;
        public BigDecimal grandTotal;

        public String getAdminNotesSummary(String agencyName) {
            return String.format(
                "Insurance Base (incl. %.0f%% SST & Stamp): RM %.2f | %s (RM %.2f) Fee: RM %.2f | Additional/Road Tax: RM %.2f",
                sstPercent,
                insuranceBaseTotal,
                agencyName != null ? agencyName : "Direct / Default Agency",
                serviceCharge,
                agencyFeeAmount,
                additionalRoadTax
            );
        }
    }

    /**
     * Kira sebut harga secara langsung berdasarkan angka yang diberikan.
     */
    public static QuotationBreakdown calculate(
            double basePriceVal,
            double ncdPercentVal,
            double sstPercentVal,
            double stampDutyVal,
            double agencyFeePercentVal,
            double serviceChargeVal,
            double roadTaxVal) {

        QuotationBreakdown b = new QuotationBreakdown();
        b.basePrice = bd(basePriceVal);
        b.ncdPercent = bd(ncdPercentVal);
        b.sstPercent = bd(sstPercentVal);
        b.stampDuty = bd(stampDutyVal);
        b.agencyFeePercent = bd(agencyFeePercentVal);
        b.serviceCharge = bd(serviceChargeVal);
        b.additionalRoadTax = bd(roadTaxVal);

        // 1. Diskaun NCD = base_price * (ncd / 100)
        b.ncdDiscount = b.basePrice
                .multiply(b.ncdPercent)
                .divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);

        // 2. Harga Selepas NCD = base_price - diskaun_ncd
        b.priceAfterNcd = b.basePrice.subtract(b.ncdDiscount).setScale(2, RoundingMode.HALF_UP);

        // 3. SST (8%) = harga_selepas_ncd * (sst_percent / 100)
        b.sstAmount = b.priceAfterNcd
                .multiply(b.sstPercent)
                .divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);

        // 4. Insurance Base = harga_selepas_ncd + SST + stamp_duty
        b.insuranceBaseTotal = b.priceAfterNcd
                .add(b.sstAmount)
                .add(b.stampDuty)
                .setScale(2, RoundingMode.HALF_UP);

        // 5. Agency Fee (%) = insurance_base * (agency_fee_percent / 100)
        b.agencyFeeAmount = b.insuranceBaseTotal
                .multiply(b.agencyFeePercent)
                .divide(BigDecimal.valueOf(100), 2, RoundingMode.HALF_UP);

        // 6. Grand Total = insurance_base + agency_fee + service_charge + road_tax
        b.grandTotal = b.insuranceBaseTotal
                .add(b.agencyFeeAmount)
                .add(b.serviceCharge)
                .add(b.additionalRoadTax)
                .setScale(2, RoundingMode.HALF_UP);

        return b;
    }

    /**
     * Ambil harga asas dari jadual AGENCY & AGENCY_PRICE_LIST kemudian kira automatik.
     */
    public static QuotationBreakdown calculateFromDatabase(
            int agencyId,
            String insuranceType,
            String coverageType,
            int engineCapacity,
            double ncdPercent,
            double roadTaxAmount) throws SQLException {

        String sql = "SELECT a.AGENCY_NAME, a.AGENCY_FEE_PERCENT, a.SERVICE_CHARGE, " +
                     "apl.BASE_PRICE, apl.STAMP_DUTY, apl.SST_PERCENT " +
                     "FROM AGENCY a " +
                     "JOIN AGENCY_PRICE_LIST apl ON a.AGENCY_ID = apl.AGENCY_ID " +
                     "WHERE a.AGENCY_ID = ? " +
                     "AND UPPER(apl.INSURANCE_TYPE) = UPPER(?) " +
                     "AND UPPER(apl.COVERAGE_TYPE) = UPPER(?) " +
                     "AND ? BETWEEN apl.MIN_CC AND apl.MAX_CC " +
                     "AND apl.IS_ACTIVE = 1";

        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, agencyId);
            ps.setString(2, insuranceType);
            ps.setString(3, coverageType);
            ps.setInt(4, engineCapacity);

            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return calculate(
                        rs.getDouble("BASE_PRICE"),
                        ncdPercent,
                        rs.getDouble("SST_PERCENT"),
                        rs.getDouble("STAMP_DUTY"),
                        rs.getDouble("AGENCY_FEE_PERCENT"),
                        rs.getDouble("SERVICE_CHARGE"),
                        roadTaxAmount
                    );
                }
            }
        }
        return null;
    }

    private static BigDecimal bd(double value) {
        return BigDecimal.valueOf(value).setScale(2, RoundingMode.HALF_UP);
    }
}