package com.ensuredrive.model;

import java.io.Serializable;
import java.sql.Date;

public class Insurance implements Serializable {
    private static final long serialVersionUID = 1L;

    private int insuranceId;
    private int vehicleId;
    private String policyNum;
    private Date startDate;
    private Date expiryDate;
    private String status;
    private String insuranceType;
    private String policyPeriod;
    private double ncd;
    private String coverageType;
    private double pricePerYear;

    public Insurance() {}

    public int getInsuranceId() { return insuranceId; }
    public void setInsuranceId(int insuranceId) { this.insuranceId = insuranceId; }

    public int getVehicleId() { return vehicleId; }
    public void setVehicleId(int vehicleId) { this.vehicleId = vehicleId; }

    public String getPolicyNum() { return policyNum; }
    public void setPolicyNum(String policyNum) { this.policyNum = policyNum; }

    public Date getStartDate() { return startDate; }
    public void setStartDate(Date startDate) { this.startDate = startDate; }

    public Date getExpiryDate() { return expiryDate; }
    public void setExpiryDate(Date expiryDate) { this.expiryDate = expiryDate; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getInsuranceType() { return insuranceType; }
    public void setInsuranceType(String insuranceType) { this.insuranceType = insuranceType; }

    public String getPolicyPeriod() { return policyPeriod; }
    public void setPolicyPeriod(String policyPeriod) { this.policyPeriod = policyPeriod; }

    public double getNcd() { return ncd; }
    public void setNcd(double ncd) { this.ncd = ncd; }

    public String getCoverageType() { return coverageType; }
    public void setCoverageType(String coverageType) { this.coverageType = coverageType; }

    public double getPricePerYear() { return pricePerYear; }
    public void setPricePerYear(double pricePerYear) { this.pricePerYear = pricePerYear; }
}