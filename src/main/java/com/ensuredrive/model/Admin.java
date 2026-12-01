package com.ensuredrive.model;

public class Admin extends Employee {
    private static final long serialVersionUID = 1L;

    public Admin() {
        super();
        setRole("ADMIN");
    }

    public int getAdminId() {
        return getEmployeeId();
    }

    public void setAdminId(int adminId) {
        setEmployeeId(adminId);
    }

    public String getName() {
        return getEmployeeName();
    }

    public void setName(String name) {
        setEmployeeName(name);
    }
}