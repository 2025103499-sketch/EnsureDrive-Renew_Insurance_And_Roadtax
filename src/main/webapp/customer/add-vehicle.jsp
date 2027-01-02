<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%
    // Kawalan sesi pelanggan
    Customer customer = (Customer) session.getAttribute("customer");
    if (customer == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
        return;
    }

    boolean isDone = Boolean.TRUE.equals(request.getAttribute("addDone"));
    String addError = (String) request.getAttribute("addError");
    String savedPlate = (String) request.getAttribute("savedPlate");

    // Dapatkan senarai nombor plat sedia ada untuk semakan pendua di bahagian klien
    List existingPlates = new ArrayList();
    try {
        VehicleDAO vDao = new VehicleDAO();
        List userVehicles = vDao.getVehiclesByCustomerId(customer.getCustomerId());
        for (int i = 0; i < userVehicles.size(); i++) {
            Vehicle ev = (Vehicle) userVehicles.get(i);
            if (ev.getPlateNumber() != null) {
                existingPlates.add(ev.getPlateNumber().replaceAll("\\s+", "").toUpperCase());
            }
        }
    } catch (Exception e) {
        e.printStackTrace();
    }

    String[] providers = {"Allianz", "Takaful Malaysia", "Etiqa", "Kurnia", "Zurich", "MSIG", "Liberty Insurance", "AXA Affin"};
    String[] docTypes  = {
        "Vehicle Registration Card (VOC / Geran)",
        "Previous Insurance Cover Note",
        "Road Tax Receipt",
        "Company Registration (SSM)",
        "Owner IC / Passport"
    };
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Add New Vehicle - EnsureDrive</title>

    <!-- Google Fonts: Poppins & Inter -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">

    <!-- Tailwind CSS CDN -->
    <script src="https://cdn.tailwindcss.com"></script>

    <!-- Lucide Icons CDN -->
    <script src="https://unpkg.com/lucide@latest"></script>

    <style>
        html, body {
            font-family: 'Inter', sans-serif;
            margin: 0;
            padding: 0;
            background-color: #F5F6F8;
            color: #333333;
        }
        .font-poppins { font-family: 'Poppins', sans-serif; }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Discard Changes Confirmation Modal -->
    <div id="discardConfirmModal" class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-[rgba(32,33,36,0.08)]">
            <h3 class="font-poppins font-bold text-[#333333] text-base mb-2">Discard Changes?</h3>
            <p class="text-sm text-[#6B7280] mb-5">
                Are you sure you want to discard your changes? No vehicle information will be created.
            </p>
            <div class="flex gap-3">
                <button type="button" onclick="closeDiscardModal()"
                        class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                    Continue Editing
                </button>
                <a href="${pageContext.request.contextPath}/customer/vehicles.jsp"
                   class="flex-1 text-center py-2.5 bg-red-600 text-white font-bold rounded-xl text-sm hover:bg-red-700">
                    Discard Changes
                </a>
            </div>
        </div>
    </div>

    <!-- Sidebar -->
    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="vehicles" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <% if (isDone) { %>
            <!-- ══════════════════════════════════════════════════════════════ -->
            <!-- VEHICLE SAVED! SUCCESS STATE                                   -->
            <!-- ══════════════════════════════════════════════════════════════ -->
            <div class="p-6 flex items-center justify-center min-h-[28rem]">
                <div class="text-center max-w-sm bg-white border border-[#E0E0E0] rounded-2xl p-8 shadow-sm">
                    <div class="w-16 h-16 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="check-circle" class="w-7 h-7 text-emerald-600"></i>
                    </div>
                    <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">Vehicle Saved!</h2>
                    <p class="text-[#6B7280] text-sm mb-6">
                        Vehicle <%= savedPlate != null ? "(" + savedPlate + ") " : "" %>and insurance details registered successfully.
                    </p>
                    <a href="${pageContext.request.contextPath}/customer/vehicles.jsp"
                       class="block w-full py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-all">
                        Back to My Vehicles
                    </a>
                </div>
            </div>

        <% } else { %>
            <!-- ══════════════════════════════════════════════════════════════ -->
            <!-- MULTI-STEP ADD VEHICLE WIZARD                                  -->
            <!-- ══════════════════════════════════════════════════════════════ -->
            <div class="p-6 space-y-6">

                <div>
                    <button type="button" onclick="handleBackClick()"
                            class="text-sm text-[#6B7280] hover:text-[#333333] mb-4 inline-flex items-center gap-1 transition-colors">
                        &larr; Back
                    </button>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Add New Vehicle</h1>
                </div>

                <% if (addError != null && !addError.isEmpty()) { %>
                    <div class="flex items-center gap-2 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-700 text-sm font-semibold">
                        <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                        <span><%= addError %></span>
                    </div>
                <% } %>

                <!-- Step Progress Indicators (Rendered Dynamically by JS) -->
                <div id="stepIndicatorsContainer" class="hidden flex items-center gap-2"></div>

                <!-- GlassCard Wizard Container -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-6">

                    <!-- ── STEP 0: SELECT OWNERSHIP TYPE ── -->
                    <div id="step0Container" class="space-y-4">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                            Vehicle Ownership Type
                        </h3>
                        <p class="text-sm text-[#6B7280]">Please select who owns this vehicle before continuing.</p>

                        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                            <button type="button" onclick="selectOwnership('Individual')"
                                    class="p-6 rounded-2xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001] hover:bg-[#F5D001]/5 transition-all text-left group">
                                <div class="text-3xl mb-3">&#128100;</div>
                                <div class="font-bold text-[#333333] text-base">Individual</div>
                                <div class="text-xs text-[#6B7280] mt-1">
                                    Personal vehicle registered under your name
                                </div>
                            </button>

                            <button type="button" onclick="selectOwnership('Company')"
                                    class="p-6 rounded-2xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001] hover:bg-[#F5D001]/5 transition-all text-left group">
                                <div class="text-3xl mb-3">&#127970;</div>
                                <div class="font-bold text-[#333333] text-base">Company</div>
                                <div class="text-xs text-[#6B7280] mt-1">
                                    Vehicle registered under a company name
                                </div>
                            </button>
                        </div>
                    </div>

                    <!-- ── WIZARD FORM (STEPS 1..N) ── -->
                    <form id="addVehicleForm" action="${pageContext.request.contextPath}/VehicleServlet" method="post" enctype="multipart/form-data" class="hidden">
                        <input type="hidden" name="action" value="add" />
                        <input type="hidden" name="ownershipType" id="ownershipTypeInput" value="" />

                        <!-- Bekas tersembunyi untuk menghantar fail sebenar & jenis dokumen ke VehicleServlet -->
                        <div id="hiddenFileInputsContainer" class="hidden"></div>

                        <!-- STEP 1: VEHICLE INFORMATION -->
                        <div id="stepVehicle" class="hidden space-y-4">
                            <div class="flex items-center gap-3 mb-2">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                                    <i data-lucide="car" class="w-3.5 h-3.5"></i> Vehicle Information
                                </h3>
                                <span id="ownershipBadge" class="px-2.5 py-1 rounded-full text-xs font-bold border"></span>
                            </div>

                            <div id="step1ErrorBanner" class="hidden flex items-start gap-2 px-4 py-3 bg-red-50 border border-red-200 rounded-xl text-sm text-red-700">
                                <i data-lucide="alert-circle" class="w-4 h-4 mt-0.5 shrink-0"></i>
                                <ul id="step1ErrorList" class="list-disc list-inside space-y-0.5"></ul>
                            </div>

                            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                                <div>
                                    <label for="vehTypeInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Vehicle Type</label>
                                    <select id="vehTypeInput" name="vehicleType"
                                            class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <option value="Car">Car</option>
                                        <option value="Motorcycle">Motorcycle</option>
                                        <option value="Van">Van</option>
                                        <option value="Lorry">Lorry</option>
                                    </select>
                                </div>

                                <div>
                                    <label for="protTypeInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Protection Type</label>
                                    <select id="protTypeInput" name="coverageType" onchange="syncCoverageType(this.value)"
                                            class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <option value="First Party">First Party</option>
                                        <option value="Third Party">Third Party</option>
                                    </select>
                                </div>

                                <div>
                                    <label for="regNumInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Vehicle Registration Number<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <input type="text" id="regNumInput" name="plateNumber" placeholder="WXY 1234"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm uppercase focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                    <p id="errRegNum" class="hidden text-xs text-red-500 mt-1 flex items-center gap-1"></p>
                                </div>

                                <div>
                                    <label for="brandInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Vehicle Brand<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <input type="text" id="brandInput" name="brand" placeholder="Perodua, Honda"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                    <p id="errBrand" class="hidden text-xs text-red-500 mt-1 flex items-center gap-1"></p>
                                </div>

                                <div>
                                    <label for="modelInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Vehicle Model<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <input type="text" id="modelInput" name="model" placeholder="Myvi, Wave 125"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                    <p id="errModel" class="hidden text-xs text-red-500 mt-1 flex items-center gap-1"></p>
                                </div>

                                <div>
                                    <label for="yearInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Year of Manufacture</label>
                                    <input type="number" id="yearInput" name="vehicleYear" placeholder="2020" min="1970" max="2030"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                </div>

                                <div>
                                    <label for="ccInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Engine Capacity (CC)</label>
                                    <input type="text" id="ccInput" name="engineCapacity" placeholder="1300"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                </div>
                            </div>
                        </div>

                        <!-- STEP 2 (COMPANY ONLY): COMPANY / OWNER INFORMATION -->
                        <div id="stepCompany" class="hidden space-y-4">
                            <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                                <i data-lucide="user" class="w-3.5 h-3.5"></i> Company / Owner Information
                            </h3>
                            <div class="bg-blue-50 border border-blue-200 rounded-xl p-3 mb-4">
                                <p class="text-xs text-blue-700 font-medium">
                                    Since this vehicle is registered under a Company, please provide the company owner details below.
                                </p>
                            </div>
                            <div id="compErrorBanner" class="hidden flex items-center gap-2 px-4 py-3 bg-red-50 border border-red-200 rounded-xl text-sm text-red-700">
                                <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                                <span>Company name, phone number, and address are required.</span>
                            </div>
                            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                                <div>
                                    <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Vehicle Owner Name (Company Name)<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <input type="text" id="compNameInput" name="companyName" placeholder="Syarikat ABC Sdn Bhd"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                </div>
                                <div>
                                    <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Owner Phone Number<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <input type="tel" id="compPhoneInput" name="companyPhone" placeholder="012-XXXXXXX"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                </div>
                                <div>
                                    <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Identification Type<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <select name="companyIdType"
                                            class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <option value="Company Reg. No.">Company Reg. No.</option>
                                        <option value="MyKad">MyKad</option>
                                        <option value="Passport">Passport</option>
                                        <option value="Army ID">Army ID</option>
                                    </select>
                                </div>
                                <div>
                                    <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Owner Address<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <textarea id="compAddrInput" name="companyAddress" rows="2" placeholder="Company registered address"
                                              class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] resize-none"></textarea>
                                </div>
                            </div>
                        </div>

                        <!-- STEP 2/3: PREVIOUS INSURANCE DETAILS -->
                        <div id="stepInsurance" class="hidden space-y-4">
                            <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                                <i data-lucide="shield" class="w-3.5 h-3.5"></i> Previous Insurance Details
                            </h3>

                            <div id="insErrorBanner" class="hidden flex items-center gap-2 px-4 py-3 bg-red-50 border border-red-200 rounded-xl text-sm text-red-700">
                                <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                                <span>Policy expiry date is required.</span>
                            </div>

                            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                                <div>
                                    <label for="providerSelect" class="text-sm font-semibold text-[#333333] block mb-1.5">Previous Insurance Provider</label>
                                    <select id="providerSelect" name="insuranceType"
                                            class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <% for (int pIdx = 0; pIdx < providers.length; pIdx++) { String p = providers[pIdx]; %>
                                            <option value="<%= p %>"><%= p %></option>
                                        <% } %>
                                    </select>
                                </div>

                                <div>
                                    <label for="expiryDateInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                        Policy Expiry Date<span class="text-red-500 ml-0.5">*</span>
                                    </label>
                                    <input type="date" id="expiryDateInput" name="expiryDate"
                                           class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                    <p id="errExpiry" class="hidden text-xs text-red-500 mt-1 flex items-center gap-1">
                                        Policy expiry date is required.
                                    </p>
                                </div>

                                <div>
                                    <label for="ncdSelect" class="text-sm font-semibold text-[#333333] block mb-1.5">NCD Percentage</label>
                                    <select id="ncdSelect" name="ncd"
                                            class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <option value="0">0% (New / Claimed)</option>
                                        <option value="25">25% (1st Year)</option>
                                        <option value="30">30% (2nd Year)</option>
                                        <option value="38.33">38.33% (3rd Year)</option>
                                        <option value="45">45% (4th Year)</option>
                                        <option value="55">55% (5th Year &amp; Above)</option>
                                    </select>
                                </div>

                                <div>
                                    <label for="covTypeSelect" class="text-sm font-semibold text-[#333333] block mb-1.5">Coverage Type</label>
                                    <select id="covTypeSelect" onchange="document.getElementById('protTypeInput').value = this.value"
                                            class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <option value="First Party">First Party</option>
                                        <option value="Third Party">Third Party</option>
                                    </select>
                                </div>
                            </div>
                        </div>

                        <!-- STEP 3/4: PREVIOUS ADDITIONAL COVERAGE & VEHICLE DOC UPLOAD -->
                        <div id="stepAddons" class="hidden space-y-5">
                            <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                                <i data-lucide="plus" class="w-3.5 h-3.5"></i> Previous Additional Coverage
                            </h3>

                            <!-- Add-ons Grid -->
                            <div class="grid grid-cols-2 sm:grid-cols-3 gap-3">
                                <button type="button" onclick="toggleAddon(this, 'addon_accident')"
                                        class="p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all">
                                    <div class="text-xl mb-2">&#128663;</div>
                                    <div class="font-bold text-sm text-[#333333]">Accidental Damage</div>
                                    <div class="addon-badge hidden mt-1.5 flex items-center gap-1 text-emerald-600 text-xs font-bold">
                                        &#10003; Selected
                                    </div>
                                    <input type="hidden" id="addon_accident" name="addon_accident" value="false" />
                                </button>

                                <button type="button" onclick="toggleAddon(this, 'addon_theft')"
                                        class="p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all">
                                    <div class="text-xl mb-2">&#128293;</div>
                                    <div class="font-bold text-sm text-[#333333]">Theft &amp; Fire</div>
                                    <div class="addon-badge hidden mt-1.5 flex items-center gap-1 text-emerald-600 text-xs font-bold">
                                        &#10003; Selected
                                    </div>
                                    <input type="hidden" id="addon_theft" name="addon_theft" value="false" />
                                </button>

                                <button type="button" onclick="toggleAddon(this, 'addon_windscreen')"
                                        class="p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all">
                                    <div class="text-xl mb-2">&#129695;</div>
                                    <div class="font-bold text-sm text-[#333333]">Windscreen</div>
                                    <div class="addon-badge hidden mt-1.5 flex items-center gap-1 text-emerald-600 text-xs font-bold">
                                        &#10003; Selected
                                    </div>
                                    <input type="hidden" id="addon_windscreen" name="addon_windscreen" value="false" />
                                </button>

                                <button type="button" onclick="toggleAddon(this, 'addon_towing')"
                                        class="p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all">
                                    <div class="text-xl mb-2">&#128667;</div>
                                    <div class="font-bold text-sm text-[#333333]">24-Hour Towing</div>
                                    <div class="addon-badge hidden mt-1.5 flex items-center gap-1 text-emerald-600 text-xs font-bold">
                                        &#10003; Selected
                                    </div>
                                    <input type="hidden" id="addon_towing" name="addon_towing" value="false" />
                                </button>

                                <button type="button" onclick="toggleAddon(this, 'addon_personalAccident')"
                                        class="p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all">
                                    <div class="text-xl mb-2">&#129658;</div>
                                    <div class="font-bold text-sm text-[#333333]">Personal Accident</div>
                                    <div class="addon-badge hidden mt-1.5 flex items-center gap-1 text-emerald-600 text-xs font-bold">
                                        &#10003; Selected
                                    </div>
                                    <input type="hidden" id="addon_personalAccident" name="addon_personalAccident" value="false" />
                                </button>

                                <button type="button" onclick="toggleAddon(this, 'addon_eHailing')"
                                        class="p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all">
                                    <div class="text-xl mb-2">&#128241;</div>
                                    <div class="font-bold text-sm text-[#333333]">E-Hailing</div>
                                    <div class="addon-badge hidden mt-1.5 flex items-center gap-1 text-emerald-600 text-xs font-bold">
                                        &#10003; Selected
                                    </div>
                                    <input type="hidden" id="addon_eHailing" name="addon_eHailing" value="false" />
                                </button>
                            </div>

                            <!-- Shared Vehicle Document Upload Section -->
                            <div>
                                <label class="text-sm font-semibold text-[#333333] block mb-3">Upload Documents (Geran / VOC &amp; Supporting Docs)</label>
                                <div class="flex gap-2 mb-3 flex-wrap">
                                    <select id="docTypeSelect"
                                            class="flex-1 px-3 py-2 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                        <% for (int dIdx = 0; dIdx < docTypes.length; dIdx++) { String dt = docTypes[dIdx]; %>
                                            <option value="<%= dt %>"><%= dt %></option>
                                        <% } %>
                                    </select>
                                    <label class="flex items-center gap-2 px-4 py-2 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm cursor-pointer hover:bg-[#E0BD00] transition-all">
                                        <i data-lucide="upload" class="w-3.5 h-3.5"></i> Choose File
                                        <input type="file" id="vehDocFileInput" multiple accept=".pdf,.jpg,.jpeg,.png" class="hidden" onchange="handleDocUpload(event)" />
                                    </label>
                                </div>
                                <p class="text-xs text-[#6B7280] mb-3">Supported: PDF, JPG, JPEG, PNG (You can attach Geran and other supporting documents)</p>

                                <div id="uploadedFilesList" class="hidden space-y-2"></div>

                                <div id="emptyDocsDropzone" class="border-2 border-dashed border-[rgba(32,33,36,0.15)] rounded-xl p-6 text-center text-[#6B7280]">
                                    <i data-lucide="upload" class="w-5 h-5 mx-auto mb-2 opacity-50"></i>
                                    <p class="text-xs">No documents uploaded yet</p>
                                </div>
                            </div>
                        </div>

                        <!-- Wizard Navigation Footer -->
                        <div class="flex gap-3 mt-6 pt-5 border-t border-[rgba(32,33,36,0.08)]">
                            <button type="button" id="wizardBackBtn" onclick="handleWizardPrev()"
                                    class="px-5 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0] transition-colors">
                                Change Type
                            </button>
                            <button type="button" id="wizardNextBtn" onclick="handleWizardNext()"
                                    class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-colors">
                                Continue
                            </button>
                        </div>
                    </form>

                </div>
            </div>
        <% } %>
    </main>

    <script>
        lucide.createIcons();

        // Sidebar & Mobile Drawer helpers
        function toggleDesktopSidebar() {
            const sb = document.getElementById('desktopSidebar');
            if (!sb) return;
            const labels = sb.querySelectorAll('.sidebar-label');
            const iconClose = document.getElementById('sbIconClose');
            const iconOpen = document.getElementById('sbIconOpen');
            if (sb.classList.contains('w-60')) {
                sb.classList.remove('w-60'); sb.classList.add('w-16');
                labels.forEach(el => el.classList.add('hidden'));
                if (iconClose) iconClose.classList.add('hidden');
                if (iconOpen) iconOpen.classList.remove('hidden');
            } else {
                sb.classList.remove('w-16'); sb.classList.add('w-60');
                labels.forEach(el => el.classList.remove('hidden'));
                if (iconClose) iconClose.classList.remove('hidden');
                if (iconOpen) iconOpen.classList.add('hidden');
            }
        }
        function openMobileNav() {
            const el = document.getElementById('mobileNavDrawer');
            if (el) el.classList.remove('hidden');
        }
        function closeMobileNav() {
            const el = document.getElementById('mobileNavDrawer');
            if (el) el.classList.add('hidden');
        }

        // Senarai plat sedia ada untuk semakan pendua
        const existingPlates = [
            <% for (int i = 0; i < existingPlates.size(); i++) { %>
                "<%= existingPlates.get(i) %>"<%= (i < existingPlates.size() - 1) ? "," : "" %>
            <% } %>
        ];

        let ownershipType = "";
        let currentStep = 1;
        let uploadedDocs = [];

        function selectOwnership(type) {
            ownershipType = type;
            currentStep = 1;
            document.getElementById('ownershipTypeInput').value = type;

            document.getElementById('step0Container').classList.add('hidden');
            document.getElementById('addVehicleForm').classList.remove('hidden');
            document.getElementById('stepIndicatorsContainer').classList.remove('hidden');

            const badge = document.getElementById('ownershipBadge');
            badge.textContent = type;
            badge.className = type === "Company"
                ? "px-2.5 py-1 rounded-full text-xs font-bold border bg-blue-100 text-blue-700 border-blue-200"
                : "px-2.5 py-1 rounded-full text-xs font-bold border bg-emerald-100 text-emerald-700 border-emerald-200";

            renderStepView();
        }

        function renderStepView() {
            const isCompany = (ownershipType === "Company");
            const stepLabels = isCompany ? ["Vehicle", "Company Info", "Insurance", "Add-ons"] : ["Vehicle", "Insurance", "Add-ons"];
            const totalSteps = stepLabels.length;

            // Render Step Indicators
            const indContainer = document.getElementById('stepIndicatorsContainer');
            indContainer.innerHTML = stepLabels.map(function(lbl, idx) {
                const stepNum = idx + 1;
                const isDone = currentStep > stepNum;
                const isActive = currentStep === stepNum;
                const circleCls = isDone
                    ? "bg-emerald-500 text-white"
                    : (isActive ? "bg-[#F5D001] text-[#202124]" : "bg-[#ECEDEF] text-[#6B7280]");
                const textCls = isActive ? "text-[#333333]" : "text-[#6B7280]";
                const lineCls = isDone ? "bg-emerald-500" : "bg-[#ECEDEF]";
                const iconHtml = isDone ? "&#10003;" : stepNum;
                const lineHtml = (idx < totalSteps - 1)
                    ? '<div class="h-0.5 flex-1 ' + lineCls + '"></div>'
                    : '';

                return '<div class="flex items-center gap-2 flex-1">' +
                    '<div class="w-7 h-7 rounded-full flex items-center justify-center text-xs font-bold shrink-0 ' + circleCls + '">' +
                        iconHtml +
                    '</div>' +
                    '<span class="text-xs font-medium hidden sm:block ' + textCls + '">' + lbl + '</span>' +
                    lineHtml +
                '</div>';
            }).join("");

            // Sembunyikan semua panel langkah dahulu
            document.getElementById('stepVehicle').classList.add('hidden');
            document.getElementById('stepCompany').classList.add('hidden');
            document.getElementById('stepInsurance').classList.add('hidden');
            document.getElementById('stepAddons').classList.add('hidden');

            // Tunjukkan panel langkah semasa
            if (currentStep === 1) {
                document.getElementById('stepVehicle').classList.remove('hidden');
            } else if (isCompany && currentStep === 2) {
                document.getElementById('stepCompany').classList.remove('hidden');
            } else if ((!isCompany && currentStep === 2) || (isCompany && currentStep === 3)) {
                document.getElementById('stepInsurance').classList.remove('hidden');
            } else {
                document.getElementById('stepAddons').classList.remove('hidden');
            }

            // Kemas kini teks butang navigasi
            document.getElementById('wizardBackBtn').textContent = (currentStep > 1) ? "Back" : "Change Type";
            document.getElementById('wizardNextBtn').textContent = (currentStep === totalSteps) ? "Save Vehicle & Insurance" : "Continue";
        }

        function syncCoverageType(val) {
            document.getElementById('covTypeSelect').value = val;
        }

        function validateStep1() {
            const regNum = document.getElementById('regNumInput').value.trim();
            const brand  = document.getElementById('brandInput').value.trim();
            const model  = document.getElementById('modelInput').value.trim();

            const errs = [];
            const errRegEl   = document.getElementById('errRegNum');
            const errBrandEl = document.getElementById('errBrand');
            const errModelEl = document.getElementById('errModel');

            errRegEl.classList.add('hidden');
            errBrandEl.classList.add('hidden');
            errModelEl.classList.add('hidden');

            if (!regNum) {
                const msg = "Vehicle registration number is required.";
                errs.push(msg);
                errRegEl.textContent = msg;
                errRegEl.classList.remove('hidden');
            } else {
                const normalized = regNum.replace(/\s+/g, "").toUpperCase();
                if (existingPlates.includes(normalized)) {
                    const msg = "This vehicle is already registered in your account.";
                    errs.push(msg);
                    errRegEl.textContent = msg;
                    errRegEl.classList.remove('hidden');
                }
            }

            if (!brand) {
                const msg = "Vehicle brand is required.";
                errs.push(msg);
                errBrandEl.textContent = msg;
                errBrandEl.classList.remove('hidden');
            }

            if (!model) {
                const msg = "Vehicle model is required.";
                errs.push(msg);
                errModelEl.textContent = msg;
                errModelEl.classList.remove('hidden');
            }

            const banner = document.getElementById('step1ErrorBanner');
            const list   = document.getElementById('step1ErrorList');
            if (errs.length > 0) {
                list.innerHTML = errs.map(function(e) { return '<li>' + e + '</li>'; }).join("");
                banner.classList.remove('hidden');
                return false;
            }
            banner.classList.add('hidden');
            return true;
        }

        function validateCompanyStep() {
            const name = document.getElementById('compNameInput').value.trim();
            const phone = document.getElementById('compPhoneInput').value.trim();
            const addr = document.getElementById('compAddrInput').value.trim();
            const banner = document.getElementById('compErrorBanner');

            if (!name || !phone || !addr) {
                banner.classList.remove('hidden');
                return false;
            }
            banner.classList.add('hidden');
            return true;
        }

        function validateInsuranceStep() {
            const expiry = document.getElementById('expiryDateInput').value.trim();
            const banner = document.getElementById('insErrorBanner');
            const errEl  = document.getElementById('errExpiry');

            if (!expiry) {
                banner.classList.remove('hidden');
                errEl.classList.remove('hidden');
                return false;
            }
            banner.classList.add('hidden');
            errEl.classList.add('hidden');
            return true;
        }

        function handleWizardPrev() {
            if (currentStep > 1) {
                currentStep--;
                renderStepView();
            } else {
                ownershipType = "";
                document.getElementById('addVehicleForm').classList.add('hidden');
                document.getElementById('stepIndicatorsContainer').classList.add('hidden');
                document.getElementById('step0Container').classList.remove('hidden');
            }
        }

        function handleWizardNext() {
            const isCompany = (ownershipType === "Company");
            const totalSteps = isCompany ? 4 : 3;
            const insStep = isCompany ? 3 : 2;

            if (currentStep === 1 && !validateStep1()) return;
            if (isCompany && currentStep === 2 && !validateCompanyStep()) return;
            if (currentStep === insStep && !validateInsuranceStep()) return;

            if (currentStep < totalSteps) {
                currentStep++;
                renderStepView();
            } else {
                syncHiddenFileInputs();
                document.getElementById('addVehicleForm').submit();
            }
        }

        function toggleAddon(btn, hiddenInputId) {
            const input = document.getElementById(hiddenInputId);
            const badge = btn.querySelector('.addon-badge');
            const isSelected = input.value === "true";

            if (isSelected) {
                input.value = "false";
                btn.className = "p-4 rounded-xl border-2 border-[rgba(32,33,36,0.12)] bg-white hover:border-[#F5D001]/40 text-left transition-all";
                badge.classList.add('hidden');
            } else {
                input.value = "true";
                btn.className = "p-4 rounded-xl border-2 border-[#F5D001] bg-[#F5D001]/10 text-left transition-all";
                badge.classList.remove('hidden');
            }
        }

        // VehicleDocUpload Client-Side Handler (Simpan objek File sebenar untuk penghantaran multipart)
        function handleDocUpload(event) {
            const files = event.target.files;
            if (!files || files.length === 0) return;

            const docType = document.getElementById('docTypeSelect').value;

            for (let i = 0; i < files.length; i++) {
                const file = files[i];
                const sizeKb = Math.max(1, Math.round(file.size / 1024)) + " KB";
                const ext = file.name.split('.').pop().toUpperCase();

                uploadedDocs.push({
                    file: file,
                    name: file.name,
                    docType: docType,
                    size: sizeKb,
                    ext: ext
                });
            }

            event.target.value = "";
            renderUploadedDocs();
        }

        function removeDoc(index) {
            uploadedDocs.splice(index, 1);
            renderUploadedDocs();
        }

        function syncHiddenFileInputs() {
            const container = document.getElementById('hiddenFileInputsContainer');
            container.innerHTML = "";

            uploadedDocs.forEach(function(item) {
                const dt = new DataTransfer();
                dt.items.add(item.file);

                const fileInput = document.createElement('input');
                fileInput.type = 'file';
                fileInput.name = 'geranFile';
                fileInput.files = dt.files;

                const typeInput = document.createElement('input');
                typeInput.type = 'hidden';
                typeInput.name = 'docTypes';
                typeInput.value = item.docType;

                container.appendChild(fileInput);
                container.appendChild(typeInput);
            });
        }

        function renderUploadedDocs() {
            syncHiddenFileInputs();

            const listEl = document.getElementById('uploadedFilesList');
            const dropEl = document.getElementById('emptyDocsDropzone');

            if (uploadedDocs.length === 0) {
                listEl.classList.add('hidden');
                dropEl.classList.remove('hidden');
                return;
            }

            dropEl.classList.add('hidden');
            listEl.classList.remove('hidden');
            listEl.innerHTML = uploadedDocs.map(function(f, idx) {
                return '<div class="flex items-center gap-3 bg-[#F5F6F8] rounded-xl p-3">' +
                    '<div class="w-8 h-8 bg-[#202124] rounded-lg flex items-center justify-center text-[10px] font-bold text-[#F5D001] shrink-0">' +
                        f.ext +
                    '</div>' +
                    '<div class="flex-1 min-w-0">' +
                        '<div class="text-xs font-semibold text-[#333333] truncate">' + f.name + '</div>' +
                        '<div class="text-[10px] text-[#6B7280]">' + f.docType + ' &middot; ' + f.size + '</div>' +
                    '</div>' +
                    '<button type="button" onclick="removeDoc(' + idx + ')" class="text-[#6B7280] hover:text-red-500 transition-colors">' +
                        '&#10005;' +
                    '</button>' +
                '</div>';
            }).join("");
        }

        // Discard Changes Check
        function isDirty() {
            if (!ownershipType) return false;
            return document.getElementById('regNumInput').value.trim() !== "" ||
                   document.getElementById('brandInput').value.trim() !== "" ||
                   document.getElementById('modelInput').value.trim() !== "" ||
                   document.getElementById('expiryDateInput').value.trim() !== "" ||
                   uploadedDocs.length > 0;
        }

        function handleBackClick() {
            if (isDirty()) {
                document.getElementById('discardConfirmModal').classList.remove('hidden');
            } else {
                window.location.href = "${pageContext.request.contextPath}/customer/vehicles.jsp";
            }
        }

        function closeDiscardModal() {
            document.getElementById('discardConfirmModal').classList.add('hidden');
        }
    </script>
</body>
</html>