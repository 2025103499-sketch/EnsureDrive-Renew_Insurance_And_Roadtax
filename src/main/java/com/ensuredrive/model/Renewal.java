package com.ensuredrive.model;

import java.sql.Date;

public class Renewal {
    private int renewalId;
    private int customerId;
    private int vehicleId;
    private Integer insuranceId;
    private Integer previousRenewalId;
    private Date renewalDate;
    private String status;

    // Medan paparan tambahan (hasil JOIN dengan VEHICLE & INSURANCE)
    private String plateNumber;
    private String brand;
    private String model;
    private String insuranceType;
    private String coverageType;
    private double pricePerYear;

    public int getRenewalId() { return renewalId; }
    public void setRenewalId(int renewalId) { this.renewalId = renewalId; }

    public int getCustomerId() { return customerId; }
    public void setCustomerId(int customerId) { this.customerId = customerId; }

    public int getVehicleId() { return vehicleId; }
    public void setVehicleId(int vehicleId) { this.vehicleId = vehicleId; }

    public Integer getInsuranceId() { return insuranceId; }
    public void setInsuranceId(Integer insuranceId) { this.insuranceId = insuranceId; }

    public Integer getPreviousRenewalId() { return previousRenewalId; }
    public void setPreviousRenewalId(Integer previousRenewalId) { this.previousRenewalId = previousRenewalId; }

    public Date getRenewalDate() { return renewalDate; }
    public void setRenewalDate(Date renewalDate) { this.renewalDate = renewalDate; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getPlateNumber() { return plateNumber; }
    public void setPlateNumber(String plateNumber) { this.plateNumber = plateNumber; }

    public String getBrand() { return brand; }
    public void setBrand(String brand) { this.brand = brand; }

    public String getModel() { return model; }
    public void setModel(String model) { this.model = model; }

    public String getInsuranceType() { return insuranceType; }
    public void setInsuranceType(String insuranceType) { this.insuranceType = insuranceType; }

    public String getCoverageType() { return coverageType; }
    public void setCoverageType(String coverageType) { this.coverageType = coverageType; }

    public double getPricePerYear() { return pricePerYear; }
    public void setPricePerYear(double pricePerYear) { this.pricePerYear = pricePerYear; }
}