package com.ensuredrive.model;

public class RenewalDocument {
    private int documentId;
    private int renewalId;
    private String name;
    private String docType;
    private String size;
    private String uploadedAt;
    private String filePath;

    public int getDocumentId() { return documentId; }
    public void setDocumentId(int documentId) { this.documentId = documentId; }

    public int getRenewalId() { return renewalId; }
    public void setRenewalId(int renewalId) { this.renewalId = renewalId; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDocType() { return docType; }
    public void setDocType(String docType) { this.docType = docType; }

    public String getSize() { return size; }
    public void setSize(String size) { this.size = size; }

    public String getUploadedAt() { return uploadedAt; }
    public void setUploadedAt(String uploadedAt) { this.uploadedAt = uploadedAt; }

    public String getFilePath() { return filePath; }
    public void setFilePath(String filePath) { this.filePath = filePath; }
}
