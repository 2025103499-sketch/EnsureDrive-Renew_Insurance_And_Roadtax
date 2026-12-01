package com.ensuredrive.model;

public class Notification {
    private int notificationId;
    private Integer customerId;
    private Integer renewalId;
    private Integer vehicleId;
    private String title;
    private String message;
    private String type; // "info", "warning", "success", "error"
    private boolean read;
    private boolean reminder;
    private String time;

    // Medan tambahan hasil JOIN dengan VEHICLE & RENEWAL
    private String vehicleRegNumber;
    private boolean hasPaymentLink;

    public int getNotificationId() { return notificationId; }
    public void setNotificationId(int notificationId) { this.notificationId = notificationId; }

    public Integer getCustomerId() { return customerId; }
    public void setCustomerId(Integer customerId) { this.customerId = customerId; }

    public Integer getRenewalId() { return renewalId; }
    public void setRenewalId(Integer renewalId) { this.renewalId = renewalId; }

    public Integer getVehicleId() { return vehicleId; }
    public void setVehicleId(Integer vehicleId) { this.vehicleId = vehicleId; }

    public String getTitle() { return title; }
    public void setTitle(String title) { this.title = title; }

    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }

    public String getType() { return type; }
    public void setType(String type) { this.type = type; }

    public boolean isRead() { return read; }
    public void setRead(boolean read) { this.read = read; }

    public boolean isReminder() { return reminder; }
    public void setReminder(boolean reminder) { this.reminder = reminder; }

    public String getTime() { return time; }
    public void setTime(String time) { this.time = time; }

    public String getVehicleRegNumber() { return vehicleRegNumber; }
    public void setVehicleRegNumber(String vehicleRegNumber) { this.vehicleRegNumber = vehicleRegNumber; }

    public boolean isHasPaymentLink() { return hasPaymentLink; }
    public void setHasPaymentLink(boolean hasPaymentLink) { this.hasPaymentLink = hasPaymentLink; }
}