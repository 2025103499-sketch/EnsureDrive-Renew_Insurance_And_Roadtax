<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.time.*, java.time.temporal.ChronoUnit" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%
    // Kawalan sesi pelanggan
    Customer customer = (Customer) session.getAttribute("customer");
    if (customer == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
        return;
    }

    // Ambil & padam mesej flash dari sesi
    String editSuccess   = (String) session.getAttribute("vehEditSuccess");
    String deleteSuccess = (String) session.getAttribute("vehDeleteSuccess");
    String vehError      = (String) session.getAttribute("vehError");
    session.removeAttribute("vehEditSuccess");
    session.removeAttribute("vehDeleteSuccess");
    session.removeAttribute("vehError");

    VehicleDAO vehicleDAO     = new VehicleDAO();
    InsuranceDAO insuranceDAO = new InsuranceDAO();

    List<Vehicle> vehicles = new ArrayList<>();
    Map<Integer, Insurance> insuranceMap = new HashMap<>();

    try {
        vehicles     = vehicleDAO.getVehiclesByCustomerId(customer.getCustomerId());
        insuranceMap = insuranceDAO.getLatestInsuranceMapByCustomer(customer.getCustomerId());
    } catch (Exception e) {
        e.printStackTrace();
    }

    String[] providers = {"Allianz", "Takaful Malaysia", "Etiqa", "Kurnia", "Zurich", "MSIG", "Liberty Insurance", "AXA Affin"};
    double[] ncdValues = {0.0, 25.0, 30.0, 38.33, 45.0, 55.0};
    String[] ncdLabels = {"0% (New / Claimed)", "25% (1st Year)", "30% (2nd Year)", "38.33% (3rd Year)", "45% (4th Year)", "55% (5th Year & Above)"};
    LocalDate today = LocalDate.now();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>My Vehicles - EnsureDrive</title>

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

    <!-- Edit Save Confirmation Modal -->
    <div id="editSaveConfirmModal" class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-[rgba(32,33,36,0.08)]">
            <h3 class="font-poppins font-bold text-[#333333] text-base mb-2">Save Changes?</h3>
            <p class="text-sm text-[#6B7280] mb-5">
                Are you sure you want to save changes for <strong id="saveModalPlate" class="text-[#333333]"></strong>?
            </p>
            <div class="flex gap-3">
                <button type="button" onclick="closeSaveConfirmModal()"
                        class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                    Cancel
                </button>
                <button type="button" onclick="confirmEditSubmit()"
                        class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00]">
                    Confirm
                </button>
            </div>
        </div>
    </div>

    <!-- Delete Vehicle Confirmation Modal -->
    <div id="deleteVehicleModal" class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-red-200">
            <div class="w-12 h-12 bg-red-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <i data-lucide="trash-2" class="w-5 h-5 text-red-600"></i>
            </div>
            <h3 class="font-poppins font-bold text-red-800 text-base mb-2 text-center">Delete Vehicle?</h3>
            <p class="text-sm text-[#6B7280] mb-1 text-center">
                Are you sure you want to delete <strong id="deleteModalPlate" class="text-[#333333]"></strong>?
            </p>
            <p class="text-xs text-red-600 mb-5 text-center">
                This will also remove the associated insurance information.
            </p>
            <form action="${pageContext.request.contextPath}/VehicleServlet" method="post" class="flex gap-3">
                <input type="hidden" name="action" value="delete" />
                <input type="hidden" name="vehicleId" id="deleteVehicleIdInput" value="" />
                <button type="button" onclick="closeDeleteModal()"
                        class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                    Cancel
                </button>
                <button type="submit"
                        class="flex-1 py-2.5 bg-red-600 text-white font-bold rounded-xl text-sm hover:bg-red-700 flex items-center justify-center gap-1.5">
                    <i data-lucide="trash-2" class="w-3.5 h-3.5"></i> Delete
                </button>
            </form>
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

        <div class="p-6 space-y-6">

            <!-- Header -->
            <div class="flex items-center justify-between flex-wrap gap-3">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">My Vehicles</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Manage your vehicles and associated insurance details</p>
                </div>
                <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp"
                   class="flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-colors">
                    <i data-lucide="plus" class="w-4 h-4"></i> Add Vehicle
                </a>
            </div>

            <!-- Feedback Alert Banners -->
            <% if (editSuccess != null) { %>
                <div class="flex items-center gap-2 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-700 text-sm font-semibold">
                    <i data-lucide="check-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= editSuccess %></span>
                </div>
            <% } %>
            <% if (deleteSuccess != null) { %>
                <div class="flex items-center gap-2 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-700 text-sm font-semibold">
                    <i data-lucide="check-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= deleteSuccess %></span>
                </div>
            <% } %>
            <% if (vehError != null) { %>
                <div class="flex items-center gap-2 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-700 text-sm font-semibold">
                    <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= vehError %></span>
                </div>
            <% } %>

            <!-- Empty State -->
            <% if (vehicles.isEmpty()) { %>
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-12 text-center">
                    <i data-lucide="car" class="w-8 h-8 mx-auto text-[#6B7280] mb-3"></i>
                    <h3 class="font-poppins font-bold text-[#333333] mb-1">No vehicle information found.</h3>
                    <p class="text-sm text-[#6B7280] mb-5">You have not registered any vehicles yet.</p>
                    <a href="${pageContext.request.contextPath}/customer/add-vehicle.jsp"
                       class="inline-flex items-center gap-2 px-5 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00]">
                        <i data-lucide="plus" class="w-3.5 h-3.5"></i> Add Vehicle
                    </a>
                </div>
            <% } else { %>

                <!-- Vehicles List -->
                <div class="space-y-4">
                    <% for (Vehicle v : vehicles) {
                        int vid = v.getVehicleId();
                        Insurance ins = insuranceMap.get(vid);
                        String covType = (ins != null && ins.getCoverageType() != null) ? ins.getCoverageType() : "First Party";
                        String provider = (ins != null && ins.getInsuranceType() != null) ? ins.getInsuranceType() : "Allianz";
                        String expiryStr = (ins != null && ins.getExpiryDate() != null) ? ins.getExpiryDate().toString() : "";
                        double ncdVal = (ins != null) ? ins.getNcd() : 0.0;
                        String rawCc = v.getEngineCapacity() != null ? v.getEngineCapacity() : "";
                        String displayCc = rawCc.toLowerCase().endsWith("cc") ? rawCc : (rawCc.isEmpty() ? "—" : rawCc + "cc");
                    %>
                        <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm overflow-hidden">
                            <!-- Card Header Row -->
                            <div class="p-5 flex items-start gap-4 flex-wrap sm:flex-nowrap">
                                <div class="w-12 h-12 bg-[#202124] rounded-2xl flex items-center justify-center shrink-0">
                                    <i data-lucide="car" class="w-5 h-5 text-[#F5D001]"></i>
                                </div>

                                <div class="flex-1 min-w-0">
                                    <div class="flex items-center gap-3 flex-wrap">
                                        <h3 class="font-bold text-[#333333] text-lg"><%= v.getPlateNumber() %></h3>
                                        <span class="px-2 py-0.5 rounded-full text-xs font-semibold border <%= "First Party".equalsIgnoreCase(covType) ? "bg-blue-100 text-blue-700 border-blue-200" : "bg-orange-100 text-orange-700 border-orange-200" %>">
                                            <%= covType %>
                                        </span>
                                        <span class="px-2 py-0.5 rounded-full text-xs font-semibold border bg-gray-100 text-gray-600 border-gray-200">
                                            Private
                                        </span>
                                    </div>
                                    <div class="text-sm text-[#6B7280] mt-0.5">
                                        <%= v.getBrand() %> <%= v.getModel() %> (<%= v.getVehicleYear() %>) &middot; <%= v.getVehicleType() %> &middot; <%= displayCc %>
                                    </div>
                                    <% if (ins != null) { %>
                                        <div class="text-xs text-amber-600 mt-0.5">
                                            Policy expires: <%= expiryStr %> &middot; NCD: <%= String.format("%.0f", ncdVal) %>% &middot; <%= provider %>
                                        </div>
                                    <% } %>
                                </div>

                                <!-- Action Buttons -->
                                <div class="flex gap-2 shrink-0 flex-wrap justify-end">
                                    <button type="button" id="btnView_<%= vid %>" onclick="togglePanel(<%= vid %>, 'view')"
                                            class="flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#ECEDEF] text-[#333333] hover:bg-[#F5D001]/30">
                                        <i data-lucide="eye" class="w-3.5 h-3.5"></i>
                                        <span id="btnViewText_<%= vid %>">View Details</span>
                                    </button>
                                    <button type="button" id="btnEdit_<%= vid %>" onclick="togglePanel(<%= vid %>, 'edit')"
                                            class="flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#ECEDEF] text-[#333333] hover:bg-blue-100 hover:text-blue-700">
                                        <i data-lucide="edit-2" class="w-3.5 h-3.5"></i> Edit
                                    </button>
                                    <button type="button" onclick="openDeleteModal(<%= vid %>, '<%= v.getPlateNumber() %>')"
                                            class="flex items-center gap-1.5 px-3 py-2 bg-[#ECEDEF] rounded-xl text-xs font-semibold hover:bg-red-100 hover:text-red-700 transition-all">
                                        <i data-lucide="trash-2" class="w-3.5 h-3.5"></i> Delete
                                    </button>
                                </div>
                            </div>

                            <!-- ── VIEW DETAILS PANEL ── -->
                            <div id="viewPanel_<%= vid %>" class="hidden border-t border-[rgba(32,33,36,0.08)] p-5 bg-[#F5F6F8]/30 space-y-5">
                                <div>
                                    <h4 class="font-bold text-sm text-[#333333] mb-3 flex items-center gap-2">
                                        <i data-lucide="car" class="w-3.5 h-3.5 text-[#2878C7]"></i> Vehicle Information
                                    </h4>
                                    <div class="grid grid-cols-2 md:grid-cols-4 gap-3">
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Registration No.</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= v.getPlateNumber() %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Vehicle Type</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= v.getVehicleType() %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Brand</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= v.getBrand() %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Model</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= v.getModel() %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Year</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= v.getVehicleYear() %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Engine CC</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= displayCc %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Protection Type</div>
                                            <div class="text-sm font-semibold text-[#333333]"><%= covType %></div>
                                        </div>
                                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Ownership</div>
                                            <div class="text-sm font-semibold text-[#333333]">Private</div>
                                        </div>
                                    </div>
                                </div>

                                <% if (ins != null) { %>
                                    <div>
                                        <h4 class="font-bold text-sm text-[#333333] mb-3 flex items-center gap-2">
                                            <i data-lucide="shield" class="w-3.5 h-3.5 text-[#2878C7]"></i> Insurance Information
                                        </h4>
                                        <div class="grid grid-cols-2 md:grid-cols-4 gap-3 mb-3">
                                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Insurance Provider</div>
                                                <div class="text-sm font-semibold text-[#333333]"><%= provider %></div>
                                            </div>
                                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Policy Expiry</div>
                                                <div class="text-sm font-semibold text-[#333333]"><%= expiryStr %></div>
                                            </div>
                                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">NCD %</div>
                                                <div class="text-sm font-semibold text-[#333333]"><%= String.format("%.2f", ncdVal) %>%</div>
                                            </div>
                                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Coverage Type</div>
                                                <div class="text-sm font-semibold text-[#333333]"><%= covType %></div>
                                            </div>
                                        </div>
                                        <div class="text-xs font-semibold text-[#6B7280] mb-1">Policy Number</div>
                                        <span class="inline-block px-3 py-1 rounded-full text-xs font-semibold bg-emerald-100 text-emerald-700 border border-emerald-200">
                                            &#10003; <%= ins.getPolicyNum() != null ? ins.getPolicyNum() : "Active Policy" %>
                                        </span>
                                    </div>
                                <% } else { %>
                                    <p class="text-sm text-[#6B7280] italic">No insurance information recorded for this vehicle.</p>
                                <% } %>
                            </div>

                            <!-- ── EDIT PANEL ── -->
                            <div id="editPanel_<%= vid %>" class="hidden border-t border-[rgba(32,33,36,0.08)] p-5 bg-[#F5F6F8]/20">
                                <form id="editForm_<%= vid %>" action="${pageContext.request.contextPath}/VehicleServlet" method="post" class="space-y-5">
                                    <input type="hidden" name="action" value="update" />
                                    <input type="hidden" name="vehicleId" value="<%= vid %>" />

                                    <div>
                                        <h4 class="font-bold text-sm text-[#333333] mb-3 flex items-center gap-2">
                                            <i data-lucide="car" class="w-3.5 h-3.5 text-[#2878C7]"></i> Edit Vehicle Information
                                        </h4>
                                        <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Registration Number</label>
                                                <input type="text" id="editPlate_<%= vid %>" name="plateNumber" value="<%= v.getPlateNumber() %>" required
                                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm uppercase focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Vehicle Type</label>
                                                <select name="vehicleType" class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                                    <option value="Car" <%= "Car".equalsIgnoreCase(v.getVehicleType()) ? "selected" : "" %>>Car</option>
                                                    <option value="Motorcycle" <%= "Motorcycle".equalsIgnoreCase(v.getVehicleType()) ? "selected" : "" %>>Motorcycle</option>
                                                    <option value="Van" <%= "Van".equalsIgnoreCase(v.getVehicleType()) ? "selected" : "" %>>Van</option>
                                                    <option value="Lorry" <%= "Lorry".equalsIgnoreCase(v.getVehicleType()) ? "selected" : "" %>>Lorry</option>
                                                </select>
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Brand</label>
                                                <input type="text" id="editBrand_<%= vid %>" name="brand" value="<%= v.getBrand() %>" required
                                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Model</label>
                                                <input type="text" id="editModel_<%= vid %>" name="model" value="<%= v.getModel() %>" required
                                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Year</label>
                                                <input type="number" id="editYear_<%= vid %>" name="vehicleYear" value="<%= v.getVehicleYear() %>" min="1970" max="2030" required
                                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Engine CC</label>
                                                <input type="text" id="editCc_<%= vid %>" name="engineCapacity" value="<%= rawCc.replaceAll("(?i)cc", "").trim() %>" required
                                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                        </div>
                                    </div>

                                    <div>
                                        <h4 class="font-bold text-sm text-[#333333] mb-3 flex items-center gap-2">
                                            <i data-lucide="shield" class="w-3.5 h-3.5 text-[#2878C7]"></i> Edit Insurance Information
                                        </h4>
                                        <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Insurance Provider</label>
                                                <select name="insuranceType" class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                                    <% for (String p : providers) { %>
                                                        <option value="<%= p %>" <%= p.equalsIgnoreCase(provider) ? "selected" : "" %>><%= p %></option>
                                                    <% } %>
                                                </select>
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Policy Expiry Date</label>
                                                <input type="date" id="editExpiry_<%= vid %>" name="expiryDate" value="<%= expiryStr %>" required
                                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">NCD Percentage</label>
                                                <select name="ncd" class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                                    <% for (int idx = 0; idx < ncdValues.length; idx++) { %>
                                                        <option value="<%= ncdValues[idx] %>" <%= Math.abs(ncdValues[idx] - ncdVal) < 0.1 ? "selected" : "" %>>
                                                            <%= ncdLabels[idx] %>
                                                        </option>
                                                    <% } %>
                                                </select>
                                            </div>
                                            <div>
                                                <label class="text-sm font-semibold text-[#333333] block mb-1.5">Coverage Type</label>
                                                <select name="coverageType" class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                                    <option value="First Party" <%= "First Party".equalsIgnoreCase(covType) ? "selected" : "" %>>First Party</option>
                                                    <option value="Third Party" <%= "Third Party".equalsIgnoreCase(covType) ? "selected" : "" %>>Third Party</option>
                                                </select>
                                            </div>
                                        </div>
                                    </div>

                                    <!-- Client-side Validation Error Box -->
                                    <div id="editErrorBox_<%= vid %>" class="hidden flex items-start gap-2 px-4 py-3 bg-red-50 border border-red-200 rounded-xl text-sm text-red-700">
                                        <i data-lucide="alert-circle" class="w-4 h-4 mt-0.5 shrink-0"></i>
                                        <ul id="editErrorList_<%= vid %>" class="list-disc list-inside space-y-0.5"></ul>
                                    </div>

                                    <div class="flex gap-3 pt-3 border-t border-[rgba(32,33,36,0.08)]">
                                        <button type="button" onclick="togglePanel(<%= vid %>, 'view')"
                                                class="px-5 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                                            Cancel
                                        </button>
                                        <button type="button" onclick="validateAndConfirmEdit(<%= vid %>)"
                                                class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] flex items-center justify-center gap-2">
                                            <i data-lucide="check-circle" class="w-3.5 h-3.5"></i> Save Changes
                                        </button>
                                    </div>
                                </form>
                            </div>
                        </div>
                    <% } %>
                </div>
            <% } %>

        </div>
    </main>

    <script>
        lucide.createIcons();

        function toggleDesktopSidebar() {
            const sb = document.getElementById('desktopSidebar');
            const labels = sb.querySelectorAll('.sidebar-label');
            const iconClose = document.getElementById('sbIconClose');
            const iconOpen = document.getElementById('sbIconOpen');
            if (sb.classList.contains('w-60')) {
                sb.classList.remove('w-60'); sb.classList.add('w-16');
                labels.forEach(el => el.classList.add('hidden'));
                iconClose.classList.add('hidden'); iconOpen.classList.remove('hidden');
            } else {
                sb.classList.remove('w-16'); sb.classList.add('w-60');
                labels.forEach(el => el.classList.remove('hidden'));
                iconClose.classList.remove('hidden'); iconOpen.classList.add('hidden');
            }
        }
        function openMobileNav() { document.getElementById('mobileNavDrawer').classList.remove('hidden'); }
        function closeMobileNav() { document.getElementById('mobileNavDrawer').classList.add('hidden'); }

        // Kawalan Panel Lipat (View Details vs Edit)
        function togglePanel(vid, mode) {
            const viewPanel = document.getElementById('viewPanel_' + vid);
            const editPanel = document.getElementById('editPanel_' + vid);
            const btnView   = document.getElementById('btnView_' + vid);
            const btnEdit   = document.getElementById('btnEdit_' + vid);
            const viewText  = document.getElementById('btnViewText_' + vid);

            if (mode === 'view') {
                const isAlreadyOpen = !viewPanel.classList.contains('hidden');
                editPanel.classList.add('hidden');
                btnEdit.className = "flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#ECEDEF] text-[#333333] hover:bg-blue-100 hover:text-blue-700";

                if (isAlreadyOpen) {
                    viewPanel.classList.add('hidden');
                    btnView.className = "flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#ECEDEF] text-[#333333] hover:bg-[#F5D001]/30";
                    viewText.textContent = "View Details";
                } else {
                    viewPanel.classList.remove('hidden');
                    btnView.className = "flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#F5D001] text-[#202124]";
                    viewText.textContent = "Close";
                }
            } else if (mode === 'edit') {
                viewPanel.classList.add('hidden');
                btnView.className = "flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#ECEDEF] text-[#333333] hover:bg-[#F5D001]/30";
                viewText.textContent = "View Details";

                editPanel.classList.remove('hidden');
                btnEdit.className = "flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold transition-all bg-[#F5D001] text-[#202124]";
                document.getElementById('editErrorBox_' + vid).classList.add('hidden');
            }
        }

        // Pengesahan Borang Suntingan & Modal Save Changes
        let pendingEditVehicleId = null;

        function validateAndConfirmEdit(vid) {
            const plate  = document.getElementById('editPlate_' + vid).value.trim();
            const brand  = document.getElementById('editBrand_' + vid).value.trim();
            const model  = document.getElementById('editModel_' + vid).value.trim();
            const year   = document.getElementById('editYear_' + vid).value.trim();
            const cc     = document.getElementById('editCc_' + vid).value.trim();
            const expiry = document.getElementById('editExpiry_' + vid).value.trim();

            const errs = [];
            if (!plate)  errs.push("Registration number is required.");
            if (!brand)  errs.push("Vehicle brand is required.");
            if (!model)  errs.push("Vehicle model is required.");
            if (!year)   errs.push("Vehicle year is required.");
            if (!cc)     errs.push("Engine CC is required.");
            if (!expiry) errs.push("Policy expiry date is required.");

            const errBox  = document.getElementById('editErrorBox_' + vid);
            const errList = document.getElementById('editErrorList_' + vid);

            if (errs.length > 0) {
                errList.innerHTML = errs.map(e => '<li>' + e + '</li>').join('');
                errBox.classList.remove('hidden');
                return;
            }

            errBox.classList.add('hidden');
            pendingEditVehicleId = vid;
            document.getElementById('saveModalPlate').textContent = plate.toUpperCase();
            document.getElementById('editSaveConfirmModal').classList.remove('hidden');
        }

        function closeSaveConfirmModal() {
            document.getElementById('editSaveConfirmModal').classList.add('hidden');
            pendingEditVehicleId = null;
        }

        function confirmEditSubmit() {
            if (pendingEditVehicleId !== null) {
                document.getElementById('editForm_' + pendingEditVehicleId).submit();
            }
        }

        // Modal Pengesahan Padam Kenderaan
        function openDeleteModal(vid, plateNumber) {
            document.getElementById('deleteVehicleIdInput').value = vid;
            document.getElementById('deleteModalPlate').textContent = plateNumber;
            document.getElementById('deleteVehicleModal').classList.remove('hidden');
        }

        function closeDeleteModal() {
            document.getElementById('deleteVehicleModal').classList.add('hidden');
        }
    </script>
</body>
</html>