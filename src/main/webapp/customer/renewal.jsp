<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.time.LocalDate, java.net.URLEncoder, java.nio.file.Paths, com.ensuredrive.dao.*, com.ensuredrive.model.*, com.ensuredrive.util.DBConnection" %>
<%
    if (session == null || session.getAttribute("customer") == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
        return;
    }

    Customer customer = (Customer) session.getAttribute("customer");
    String ctx = request.getContextPath();

    LocalDate today = LocalDate.now();
    int currentYear = today.getYear();
    LocalDate renewalWindowLimit = today.plusDays(60);

    VehicleDAO vehicleDAO = new VehicleDAO();
    List vehicles = new ArrayList();
    Map insuranceMap = new HashMap();
    Map vehicleDocsMap = new HashMap();

    try {
        vehicles = vehicleDAO.getVehiclesByCustomerId(customer.getCustomerId());
        for (int i = 0; i < vehicles.size(); i++) {
            Vehicle v = (Vehicle) vehicles.get(i);
            vehicleDocsMap.put(Integer.valueOf(v.getVehicleId()), new ArrayList());
        }

        try (Connection conn = DBConnection.getConnection()) {
            // 1. Ambil maklumat insurans terkini bagi setiap kenderaan pelanggan
            try (PreparedStatement psIns = conn.prepareStatement(
                    "SELECT * FROM INSURANCE WHERE VEHICLE_ID = ? ORDER BY INSURANCE_ID DESC")) {
                for (int i = 0; i < vehicles.size(); i++) {
                    Vehicle v = (Vehicle) vehicles.get(i);
                    psIns.setInt(1, v.getVehicleId());
                    try (ResultSet rsIns = psIns.executeQuery()) {
                        if (rsIns.next()) {
                            ResultSetMetaData meta = rsIns.getMetaData();
                            Set cols = new HashSet();
                            for (int c = 1; c <= meta.getColumnCount(); c++) {
                                cols.add(meta.getColumnName(c).toUpperCase());
                            }
                            Insurance ins = new Insurance();
                            if (cols.contains("INSURANCE_TYPE")) ins.setInsuranceType(rsIns.getString("INSURANCE_TYPE"));
                            if (cols.contains("COVERAGE_TYPE")) ins.setCoverageType(rsIns.getString("COVERAGE_TYPE"));
                            if (cols.contains("EXPIRY_DATE")) ins.setExpiryDate(rsIns.getDate("EXPIRY_DATE"));
                            if (cols.contains("NCD")) ins.setNcd(rsIns.getDouble("NCD"));
                            insuranceMap.put(Integer.valueOf(v.getVehicleId()), ins);
                        }
                    }
                }
            } catch (SQLException ignored) {}

            // 2. Ambil SEMUA dokumen milik pelanggan bagi setiap kenderaan (PostgreSQL COALESCE)
            try (PreparedStatement psDoc = conn.prepareStatement(
                    "SELECT DOCUMENT_ID, VEHICLE_ID, DOCUMENT_TYPE, FILE_NAME, FILE_PATH FROM DOCUMENT " +
                    "WHERE VEHICLE_ID IS NOT NULL AND COALESCE(UPLOADED_BY, 'CUSTOMER') = 'CUSTOMER' ORDER BY DOCUMENT_ID ASC");
                 ResultSet rsDoc = psDoc.executeQuery()) {
                while (rsDoc.next()) {
                    Integer vidKey = Integer.valueOf(rsDoc.getInt("VEHICLE_ID"));
                    if (vehicleDocsMap.containsKey(vidKey)) {
                        Map doc = new HashMap();
                        doc.put("docType", rsDoc.getString("DOCUMENT_TYPE") != null ? rsDoc.getString("DOCUMENT_TYPE") : "Supporting Document");
                        doc.put("fileName", rsDoc.getString("FILE_NAME") != null ? rsDoc.getString("FILE_NAME") : "Document.pdf");
                        doc.put("filePath", rsDoc.getString("FILE_PATH") != null ? rsDoc.getString("FILE_PATH") : "");
                        ((List) vehicleDocsMap.get(vidKey)).add(doc);
                    }
                }
            } catch (SQLException ignored) {}
        }
    } catch (Exception e) {
        e.printStackTrace();
    }

    Boolean renewalSubmitted = (Boolean) request.getAttribute("renewalSubmitted");
    String submitError = (String) request.getAttribute("submitError");
    String preselectId = request.getParameter("vehicleId");

    String[] docTypes = {
        "Vehicle Registration Card (VOC / Geran)",
        "Previous Insurance Cover Note",
        "Road Tax Receipt",
        "Company Registration (SSM)",
        "Owner IC / Passport",
        "Other Supporting Document"
    };

    String[] submittedInfoItems = {
        "Vehicle registration & specification details",
        "All registered & newly uploaded customer documents (Geran, Cover Note, etc.)",
        "Current insurance provider & policy expiry date",
        "No Claim Discount (NCD) percentage & coverage preference",
        "Customer contact details (Name, Phone, Email)"
    };
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Apply for Renewal - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@500;600;700;800&display=swap" rel="stylesheet">
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="https://unpkg.com/lucide@latest"></script>

    <style>
        body {
            font-family: 'Inter', sans-serif;
            background-color: #F5F6F8;
            color: #202124;
        }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Customer Sidebar -->
    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="renewal" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto">
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 max-w-4xl mx-auto">
            <% if (renewalSubmitted != null && renewalSubmitted) { %>
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-8 text-center">
                    <div class="w-16 h-16 bg-emerald-100 rounded-2xl flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="check-circle" class="w-8 h-8 text-emerald-600"></i>
                    </div>
                    <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">Renewal Application Submitted!</h2>
                    <p class="text-[#6B7280] text-sm max-w-md mx-auto mb-6">
                        Your renewal request and all attached documents have been sent to the Admin for verification. Once verified, you will receive a quotation notification to proceed with payment.
                    </p>
                    <div class="flex flex-wrap gap-3 justify-center">
                        <a href="<%= ctx %>/customer/tracker.jsp"
                           class="px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-colors">
                            Track Application Status
                        </a>
                        <a href="<%= ctx %>/customer/dashboard.jsp"
                           class="px-5 py-2.5 bg-[#ECEDEF] text-[#333333] font-medium rounded-xl text-sm hover:bg-[#E0E0E0] transition-colors">
                            Back to Dashboard
                        </a>
                    </div>
                </div>
            <% } else { %>
                <div class="mb-6">
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Apply for Renewal</h1>
                    <p class="text-[#6B7280] text-sm mt-1">
                        Select an eligible vehicle below. All documents uploaded for this vehicle will be sent to the Admin, and you may attach additional documents below.
                    </p>
                </div>

                <form id="renewalForm" action="<%= ctx %>/RenewalServlet" method="post" enctype="multipart/form-data" class="space-y-6">
                    <input type="hidden" id="selectedVehicleId" name="vehicleId" value="" />
                    <div id="hiddenRenewalFileInputs" class="hidden"></div>

                    <!-- Card 1: Select Vehicle for Renewal -->
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-4">
                            <i data-lucide="car" class="w-3.5 h-3.5"></i> Select Vehicle for Renewal
                        </h3>

                        <% if (vehicles.isEmpty()) { %>
                            <div class="text-center py-8">
                                <div class="w-14 h-14 bg-[#ECEDEF] rounded-full flex items-center justify-center mx-auto mb-3">
                                    <i data-lucide="car" class="w-6 h-6 text-[#6B7280]"></i>
                                </div>
                                <p class="text-[#6B7280] text-sm mb-3">No vehicles registered. Please add a vehicle first.</p>
                                <a href="<%= ctx %>/customer/add-vehicle.jsp"
                                   class="inline-block px-4 py-2 bg-[#F5D001] text-[#202124] font-semibold rounded-xl text-sm hover:bg-[#E0BD00] transition-colors">
                                    Add Vehicle
                                </a>
                            </div>
                        <% } else { %>
                            <div class="space-y-3">
                                <% for (int i = 0; i < vehicles.size(); i++) {
                                    Vehicle v = (Vehicle) vehicles.get(i);
                                    int vid = v.getVehicleId();
                                    int vehYear = v.getVehicleYear();
                                    Insurance ins = (Insurance) insuranceMap.get(Integer.valueOf(vid));
                                    String covType = (ins != null && ins.getCoverageType() != null) ? ins.getCoverageType() : "First Party";
                                    java.sql.Date expSql = (ins != null) ? ins.getExpiryDate() : null;
                                    List vDocs = (List) vehicleDocsMap.get(Integer.valueOf(vid));

                                    // Semakan Kelayakan Logik Pembaharuan
                                    boolean isCurrentYearVehicle = (vehYear >= currentYear);
                                    boolean isExpiryTooFar = (expSql != null && expSql.toLocalDate().isAfter(renewalWindowLimit));
                                    boolean hasExistingDocs = (vDocs != null && !vDocs.isEmpty());
                                    boolean canRenew = !isCurrentYearVehicle && !isExpiryTooFar;

                                    String blockReason = "";
                                    if (isCurrentYearVehicle) {
                                        blockReason = "Not Eligible — Current-year vehicle (" + vehYear + ") is still under active first-year coverage.";
                                    } else if (isExpiryTooFar) {
                                        blockReason = "Not Eligible — Policy is still active until " + expSql.toString() + " (Renewal opens within 60 days before expiry).";
                                    }
                                %>
                                    <div id="vehCard_<%= vid %>"
                                         data-eligible="<%= canRenew ? "true" : "false" %>"
                                         data-hasdocs="<%= hasExistingDocs ? "true" : "false" %>"
                                         onclick="<%= canRenew ? "selectVehicle(" + vid + ")" : "" %>"
                                         class="vehicle-option-card w-full flex items-start gap-4 p-4 rounded-xl border-2 text-left transition-all <%= canRenew ? "cursor-pointer border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40" : "cursor-not-allowed border-[#E5E7EB] bg-[#F9FAFB] opacity-80" %>">
                                        <div class="w-10 h-10 <%= canRenew ? "bg-[#202124]" : "bg-[#9CA3AF]" %> rounded-xl flex items-center justify-center shrink-0">
                                            <i data-lucide="car" class="w-4 h-4 <%= canRenew ? "text-[#F5D001]" : "text-white" %>"></i>
                                        </div>
                                        <div class="flex-1 min-w-0">
                                            <div class="flex flex-wrap items-center gap-2">
                                                <span class="font-bold text-[#333333]">
                                                    <%= v.getPlateNumber() %> &mdash; <%= v.getBrand() %> <%= v.getModel() %>
                                                </span>
                                                <% if (vehYear > 0) { %>
                                                    <span class="text-[11px] font-semibold px-2 py-0.5 rounded-md <%= isCurrentYearVehicle ? "bg-red-100 text-red-700" : "bg-[#ECEDEF] text-[#333333]" %>">
                                                        Year: <%= vehYear %>
                                                    </span>
                                                <% } %>
                                            </div>

                                            <div class="text-xs text-[#6B7280] mt-0.5">
                                                <%= v.getVehicleType() %> &middot; <%= covType %> &middot; Private
                                            </div>

                                            <% if (ins != null) { %>
                                                <div class="mt-1.5 flex flex-wrap gap-2 text-xs">
                                                    <span class="bg-[#F5F6F8] px-2 py-0.5 rounded-lg border border-[#E5E7EB]">Prev: <%= ins.getInsuranceType() != null ? ins.getInsuranceType() : "N/A" %></span>
                                                    <span class="px-2 py-0.5 rounded-lg border <%= isExpiryTooFar ? "bg-red-50 text-red-700 border-red-200 font-semibold" : "bg-[#F5F6F8] border-[#E5E7EB]" %>">
                                                        Expiry: <%= expSql != null ? expSql.toString() : "N/A" %>
                                                    </span>
                                                    <span class="bg-[#F5F6F8] px-2 py-0.5 rounded-lg border border-[#E5E7EB]">NCD: <%= String.format("%.0f", ins.getNcd()) %>%</span>
                                                </div>
                                            <% } %>

                                            <!-- Senarai SEMUA Dokumen Berdaftar untuk Kenderaan Ini -->
                                            <div class="mt-3 pt-2.5 border-t border-[#F0F1F3]">
                                                <div class="flex items-center justify-between mb-1.5">
                                                    <span class="text-[11px] font-bold text-[#333333] uppercase tracking-wide">
                                                        Uploaded Documents (<%= vDocs != null ? vDocs.size() : 0 %>)
                                                    </span>
                                                    <a href="<%= ctx %>/customer/vehicles.jsp"
                                                       onclick="event.stopPropagation();"
                                                       class="text-[11px] text-[#2878C7] hover:underline font-semibold">
                                                        Manage in My Vehicles
                                                    </a>
                                                </div>

                                                <% if (hasExistingDocs) { %>
                                                    <div class="space-y-1.5">
                                                        <% for (int dIdx = 0; dIdx < vDocs.size(); dIdx++) {
                                                            Map docItem = (Map) vDocs.get(dIdx);
                                                            String rawPath = (String) docItem.get("filePath");
                                                            String fOnly = (rawPath != null && !rawPath.isEmpty())
                                                                ? Paths.get(rawPath).getFileName().toString()
                                                                : "";
                                                            String viewUrl = ctx + "/DocumentDownloadServlet?file=" + URLEncoder.encode(fOnly, "UTF-8") + "&mode=view";
                                                        %>
                                                            <div class="flex items-center justify-between gap-2 bg-[#F5F6F8] border border-[#E5E7EB] px-3 py-1.5 rounded-lg">
                                                                <div class="flex items-center gap-2 min-w-0">
                                                                    <i data-lucide="file-text" class="w-3.5 h-3.5 text-emerald-600 shrink-0"></i>
                                                                    <div class="truncate">
                                                                        <span class="text-xs font-semibold text-[#333333]"><%= docItem.get("fileName") %></span>
                                                                        <span class="text-[10px] text-[#6B7280] ml-1.5">(<%= docItem.get("docType") %>)</span>
                                                                    </div>
                                                                </div>
                                                                <% if (!fOnly.isEmpty()) { %>
                                                                    <a href="<%= viewUrl %>" target="_blank" onclick="event.stopPropagation();"
                                                                       class="inline-flex items-center gap-1 px-2.5 py-1 bg-white border border-[#D1D5DB] rounded-md text-[11px] font-bold text-[#2878C7] hover:bg-blue-50 shrink-0">
                                                                        <i data-lucide="eye" class="w-3 h-3"></i> View
                                                                    </a>
                                                                <% } %>
                                                            </div>
                                                        <% } %>
                                                    </div>
                                                <% } else { %>
                                                    <div class="inline-flex items-center gap-1.5 text-[11px] font-semibold bg-amber-50 text-amber-700 border border-amber-200 px-2.5 py-1 rounded-lg">
                                                        <i data-lucide="alert-triangle" class="w-3.5 h-3.5"></i>
                                                        No documents uploaded yet — you can upload below before submitting.
                                                    </div>
                                                <% } %>
                                            </div>

                                            <!-- Amaran Sekatan jika Kenderaan Tidak Layak Renew -->
                                            <% if (!canRenew) { %>
                                                <div class="mt-2.5 p-2.5 bg-red-50 border border-red-200 rounded-xl flex items-center gap-2 text-xs text-red-700 font-medium">
                                                    <i data-lucide="ban" class="w-3.5 h-3.5 shrink-0 text-red-600"></i>
                                                    <span><%= blockReason %></span>
                                                </div>
                                            <% } %>
                                        </div>
                                        <% if (canRenew) { %>
                                            <i id="vehCheck_<%= vid %>" data-lucide="check" class="hidden w-4 h-4 text-[#F5D001] shrink-0 mt-1"></i>
                                        <% } else { %>
                                            <span class="px-2.5 py-1 bg-red-100 text-red-700 text-[10px] font-bold uppercase rounded-lg shrink-0">Locked</span>
                                        <% } %>
                                    </div>
                                <% } %>
                            </div>
                        <% } %>

                        <div id="selectVehicleError" class="hidden mt-3 p-3 bg-red-50 border border-red-200 rounded-xl flex items-center gap-2 text-sm text-red-700">
                            <i data-lucide="alert-circle" class="w-3.5 h-3.5 shrink-0"></i>
                            <span id="selectVehicleErrorText">Please select an eligible vehicle to proceed.</span>
                        </div>
                    </div>

                    <!-- Card 2: Upload Additional Documents for Renewal -->
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-1">
                            <i data-lucide="upload-cloud" class="w-4 h-4"></i> Upload Documents for Renewal
                        </h3>
                        <p class="text-xs text-[#6B7280] mb-4">
                            Upload your Vehicle Grant (VOC / Geran), Cover Note, SSM, or any additional supporting documents. Both you and the Admin can view all attached files.
                        </p>

                        <div class="flex gap-2 mb-3 flex-wrap">
                            <select id="renewalDocTypeSelect"
                                    class="flex-1 min-w-[220px] px-3 py-2.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                <% for (int dIdx = 0; dIdx < docTypes.length; dIdx++) { String dt = docTypes[dIdx]; %>
                                    <option value="<%= dt %>"><%= dt %></option>
                                <% } %>
                            </select>
                            <label class="inline-flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm cursor-pointer hover:bg-[#E0BD00] transition-all">
                                <i data-lucide="upload" class="w-4 h-4"></i> Choose File(s)
                                <input type="file" id="renewalDocInput" multiple accept=".pdf,.jpg,.jpeg,.png" class="hidden" onchange="handleRenewalFileUpload(event)" />
                            </label>
                        </div>
                        <p class="text-[11px] text-[#6B7280] mb-3">Supported formats: PDF, JPG, JPEG, PNG (Multiple files allowed)</p>

                        <div id="renewalUploadedList" class="hidden space-y-2"></div>

                        <div id="renewalEmptyDropzone" class="border-2 border-dashed border-[rgba(32,33,36,0.15)] rounded-xl p-5 text-center text-[#6B7280]">
                            <i data-lucide="file-plus" class="w-5 h-5 mx-auto mb-1.5 opacity-50"></i>
                            <p class="text-xs">No extra files selected for this renewal yet</p>
                        </div>
                    </div>

                    <% if (submitError != null && !submitError.isEmpty()) { %>
                        <div class="p-4 bg-red-50 border border-red-200 rounded-2xl flex items-start gap-3">
                            <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                            <div>
                                <p class="text-sm text-red-700 font-semibold">Submission Failed</p>
                                <p class="text-xs text-red-600 mt-0.5"><%= submitError %></p>
                            </div>
                        </div>
                    <% } %>

                    <!-- Card 3: Information to be Submitted to Admin -->
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-4">
                            <i data-lucide="file-text" class="w-3.5 h-3.5"></i> Information to be Submitted to Admin
                        </h3>

                        <div class="space-y-2 mb-4">
                            <% for (int i = 0; i < submittedInfoItems.length; i++) {
                                String item = submittedInfoItems[i];
                            %>
                                <div class="flex items-center gap-3 p-3 bg-[#F5F6F8] rounded-xl">
                                    <div class="w-5 h-5 bg-emerald-100 rounded-full flex items-center justify-center shrink-0">
                                        <i data-lucide="check" class="w-3 h-3 text-emerald-600"></i>
                                    </div>
                                    <span class="text-sm text-[#333333]"><%= item %></span>
                                </div>
                            <% } %>
                        </div>

                        <button type="button" onclick="validateAndSubmitRenewal()"
                                class="w-full py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-all flex items-center justify-center gap-2">
                            <i data-lucide="send" class="w-4 h-4"></i> Submit Renewal Application
                        </button>
                    </div>
                </form>
            <% } %>
        </div>
    </main>

    <script>
        lucide.createIcons();

        let renewalQueuedDocs = [];

        function selectVehicle(vehicleId) {
            const targetCard = document.getElementById('vehCard_' + vehicleId);
            if (!targetCard || targetCard.getAttribute('data-eligible') !== 'true') {
                return;
            }

            document.getElementById('selectedVehicleId').value = vehicleId;
            document.getElementById('selectVehicleError').classList.add('hidden');

            document.querySelectorAll('.vehicle-option-card[data-eligible="true"]').forEach(card => {
                card.classList.remove('border-[#F5D001]', 'bg-[#F5D001]/5');
                card.classList.add('border-[rgba(32,33,36,0.12)]', 'bg-white');
            });
            document.querySelectorAll('[id^="vehCheck_"]').forEach(icon => {
                icon.classList.add('hidden');
            });

            targetCard.classList.remove('border-[rgba(32,33,36,0.12)]', 'bg-white');
            targetCard.classList.add('border-[#F5D001]', 'bg-[#F5D001]/5');

            const activeIcon = document.getElementById('vehCheck_' + vehicleId);
            if (activeIcon) {
                activeIcon.classList.remove('hidden');
            }
        }

        function handleRenewalFileUpload(event) {
            const files = event.target.files;
            if (!files || files.length === 0) return;

            const docType = document.getElementById('renewalDocTypeSelect').value;

            for (let i = 0; i < files.length; i++) {
                const file = files[i];
                const blobUrl = URL.createObjectURL(file);
                const sizeKb = Math.max(1, Math.round(file.size / 1024)) + " KB";
                const ext = file.name.split('.').pop().toUpperCase();

                renewalQueuedDocs.push({
                    file: file,
                    blobUrl: blobUrl,
                    name: file.name,
                    docType: docType,
                    size: sizeKb,
                    ext: ext
                });
            }

            event.target.value = "";
            renderRenewalQueuedDocs();
        }

        function removeRenewalQueuedDoc(index) {
            if (renewalQueuedDocs[index] && renewalQueuedDocs[index].blobUrl) {
                URL.revokeObjectURL(renewalQueuedDocs[index].blobUrl);
            }
            renewalQueuedDocs.splice(index, 1);
            renderRenewalQueuedDocs();
        }

        function syncRenewalHiddenInputs() {
            const container = document.getElementById('hiddenRenewalFileInputs');
            container.innerHTML = "";

            renewalQueuedDocs.forEach(function(item) {
                const dt = new DataTransfer();
                dt.items.add(item.file);

                const fileInput = document.createElement('input');
                fileInput.type = 'file';
                fileInput.name = 'renewalDocFile';
                fileInput.files = dt.files;

                const typeInput = document.createElement('input');
                typeInput.type = 'hidden';
                typeInput.name = 'renewalDocTypes';
                typeInput.value = item.docType;

                container.appendChild(fileInput);
                container.appendChild(typeInput);
            });
        }

        function renderRenewalQueuedDocs() {
            syncRenewalHiddenInputs();

            const listEl = document.getElementById('renewalUploadedList');
            const dropEl = document.getElementById('renewalEmptyDropzone');

            if (renewalQueuedDocs.length === 0) {
                listEl.classList.add('hidden');
                dropEl.classList.remove('hidden');
                return;
            }

            dropEl.classList.add('hidden');
            listEl.classList.remove('hidden');
            listEl.innerHTML = renewalQueuedDocs.map(function(f, idx) {
                return '<div class="flex items-center justify-between gap-3 bg-[#F5F6F8] border border-[#E5E7EB] rounded-xl p-3">' +
                    '<div class="flex items-center gap-3 min-w-0">' +
                        '<div class="w-8 h-8 bg-[#202124] rounded-lg flex items-center justify-center text-[10px] font-bold text-[#F5D001] shrink-0">' +
                            f.ext +
                        '</div>' +
                        '<div class="min-w-0">' +
                            '<div class="text-xs font-semibold text-[#333333] truncate">' + f.name + '</div>' +
                            '<div class="text-[10px] text-[#6B7280]">' + f.docType + ' &middot; ' + f.size + '</div>' +
                        '</div>' +
                    '</div>' +
                    '<div class="flex items-center gap-2 shrink-0">' +
                        '<a href="' + f.blobUrl + '" target="_blank" class="px-2.5 py-1 bg-white border border-[#D1D5DB] rounded-md text-[11px] font-bold text-[#2878C7] hover:bg-blue-50">' +
                            'View' +
                        '</a>' +
                        '<button type="button" onclick="removeRenewalQueuedDoc(' + idx + ')" class="px-2 py-1 text-xs text-[#6B7280] hover:text-red-500 font-bold">' +
                            '&#10005;' +
                        '</button>' +
                    '</div>' +
                '</div>';
            }).join("");
        }

        function validateAndSubmitRenewal() {
            const vid = document.getElementById('selectedVehicleId').value;
            const errBox = document.getElementById('selectVehicleError');
            const errText = document.getElementById('selectVehicleErrorText');

            if (!vid) {
                errText.textContent = "Please select an eligible vehicle to proceed.";
                errBox.classList.remove('hidden');
                return;
            }

            const targetCard = document.getElementById('vehCard_' + vid);
            const hasExistingDocs = targetCard && targetCard.getAttribute('data-hasdocs') === 'true';

            if (!hasExistingDocs && renewalQueuedDocs.length === 0) {
                errText.textContent = "Please upload at least one supporting document (e.g., Vehicle Grant / Geran) before submitting.";
                errBox.classList.remove('hidden');
                return;
            }

            syncRenewalHiddenInputs();
            document.getElementById('renewalForm').submit();
        }

        window.addEventListener('DOMContentLoaded', () => {
            const preId = "<%= preselectId != null ? preselectId : "" %>";
            if (preId) {
                selectVehicle(preId);
            }
        });
    </script>
</body>
</html>