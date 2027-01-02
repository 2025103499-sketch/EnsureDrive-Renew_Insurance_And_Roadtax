<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="com.ensuredrive.model.Customer" %>
<%@ page import="com.ensuredrive.util.DBConnection" %>
<%!
    public String escHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public static class DashVehicle {
        public String plate;
        public String brand;
        public String model;
        public String year;
        public String type;
    }

    public static class DashApp {
        public String id;
        public String plate;
        public String vehicle;
        public String status;
        public String insurer;
        public String expiry;
    }

    public static class DashIns {
        public String plate;
        public String insurer;
        public String coverage;
        public String expiry;
    }
%>
<%
    // Semakan sesi pelanggan (Customer)
    Object custObj = session.getAttribute("customer");
    if (custObj == null || !(custObj instanceof Customer)) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
        return;
    }

    Customer customer = (Customer) custObj;
    int customerId = customer.getCustomerId();
    String fullName = (customer.getName() != null && !customer.getName().trim().isEmpty())
            ? customer.getName().trim() : "Customer";
    String firstName = fullName.split("\\s+")[0];

    int vehicleCount = 0;
    int activeAppCount = 0;
    int completedCount = 0;
    int approvedCount = 0;

    List<DashVehicle> vehicleList = new ArrayList<>();
    List<DashApp> appList = new ArrayList<>();
    List<DashIns> insuranceList = new ArrayList<>();

    try (Connection conn = DBConnection.getConnection()) {
        // 1. Dapatkan senarai kenderaan pelanggan
        String vehSql = "SELECT VEHICLE_ID, PLATE_NUMBER, BRAND, MODEL, VEHICLE_YEAR, VEHICLE_TYPE " +
                        "FROM VEHICLE WHERE CUSTOMER_ID = ? ORDER BY VEHICLE_ID DESC";
        try (PreparedStatement ps = conn.prepareStatement(vehSql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    DashVehicle v = new DashVehicle();
                    v.plate = rs.getString("PLATE_NUMBER");
                    v.brand = rs.getString("BRAND");
                    v.model = rs.getString("MODEL");
                    v.year  = String.valueOf(rs.getInt("VEHICLE_YEAR"));
                    v.type  = rs.getString("VEHICLE_TYPE") != null ? rs.getString("VEHICLE_TYPE") : "Car";
                    vehicleList.add(v);
                }
            }
        }
        vehicleCount = vehicleList.size();

        // 2. Dapatkan permohonan pembaharuan (Renewal) & ringkasan insurans
        String renSql = "SELECT r.RENEWAL_ID, r.STATUS, r.RENEWAL_DATE, v.PLATE_NUMBER, v.BRAND, v.MODEL, " +
                        "i.INSURANCE_TYPE, i.COVERAGE_TYPE, i.EXPIRY_DATE, i.PRICE_PER_YEAR " +
                        "FROM RENEWAL r " +
                        "JOIN VEHICLE v ON r.VEHICLE_ID = v.VEHICLE_ID " +
                        "LEFT JOIN INSURANCE i ON r.INSURANCE_ID = i.INSURANCE_ID " +
                        "WHERE r.CUSTOMER_ID = ? ORDER BY r.RENEWAL_ID DESC";
        try (PreparedStatement ps = conn.prepareStatement(renSql)) {
            ps.setInt(1, customerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    int renId = rs.getInt("RENEWAL_ID");
                    String st = rs.getString("STATUS") != null ? rs.getString("STATUS").trim() : "Pending Review";

                    if ("Renewal Completed".equalsIgnoreCase(st) || "Completed".equalsIgnoreCase(st)) {
                        completedCount++;
                    } else if ("Approved".equalsIgnoreCase(st) || "Payment Required".equalsIgnoreCase(st)) {
                        approvedCount++;
                        activeAppCount++;
                    } else if (!"Rejected".equalsIgnoreCase(st)) {
                        activeAppCount++;
                    }

                    DashApp app = new DashApp();
                    app.id      = String.format("REN-%03d", renId);
                    app.plate   = rs.getString("PLATE_NUMBER");
                    app.vehicle = (rs.getString("BRAND") != null ? rs.getString("BRAND") : "") + " " +
                                  (rs.getString("MODEL") != null ? rs.getString("MODEL") : "");
                    app.status  = st;
                    app.insurer = rs.getString("INSURANCE_TYPE") != null ? rs.getString("INSURANCE_TYPE") : "Pending Quote";
                    app.expiry  = rs.getDate("EXPIRY_DATE") != null ? rs.getDate("EXPIRY_DATE").toString() : "—";
                    appList.add(app);

                    if (rs.getString("INSURANCE_TYPE") != null) {
                        DashIns ins = new DashIns();
                        ins.plate    = rs.getString("PLATE_NUMBER");
                        ins.insurer  = rs.getString("INSURANCE_TYPE");
                        ins.coverage = rs.getString("COVERAGE_TYPE") != null ? rs.getString("COVERAGE_TYPE") : "Comprehensive";
                        ins.expiry   = rs.getDate("EXPIRY_DATE") != null ? rs.getDate("EXPIRY_DATE").toString() : "—";
                        insuranceList.add(ins);
                    }
                }
            }
        }
    } catch (Exception ignored) {
        // Kekalkan nilai lalai 0 jika jadual belum mempunyai rekod
    }

    String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Customer Dashboard - EnsureDrive</title>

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

    <!-- Customer Sidebar -->
    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="dashboard" />
    </jsp:include>

    <!-- Main Content Area -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">
            <!-- Greeting Header -->
            <div>
                <h1 class="font-poppins text-2xl font-bold text-[#333333]">Good morning, <%= escHtml(firstName) %> 👋</h1>
                <p class="text-[#6B7280] text-sm mt-1">Here is your vehicle renewal overview.</p>
            </div>

            <!-- 4 KPI Cards -->
            <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                    <div class="w-9 h-9 rounded-xl bg-[#F5D001]/20 text-[#202124] flex items-center justify-center mb-3">
                        <i data-lucide="car" class="w-4 h-4"></i>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= vehicleCount %></div>
                    <div class="text-xs font-medium text-[#6B7280] mt-1">Vehicles</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                    <div class="w-9 h-9 rounded-xl bg-blue-50 text-blue-600 flex items-center justify-center mb-3">
                        <i data-lucide="file-text" class="w-4 h-4"></i>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= activeAppCount %></div>
                    <div class="text-xs font-medium text-[#6B7280] mt-1">Active Applications</div>
                    <div class="text-[11px] text-blue-600 font-medium mt-0.5">In progress</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                    <div class="w-9 h-9 rounded-xl bg-emerald-50 text-emerald-600 flex items-center justify-center mb-3">
                        <i data-lucide="check-circle-2" class="w-4 h-4"></i>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= completedCount %></div>
                    <div class="text-xs font-medium text-[#6B7280] mt-1">Completed</div>
                </div>

                <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                    <div class="w-9 h-9 rounded-xl bg-gray-100 text-gray-600 flex items-center justify-center mb-3">
                        <i data-lucide="credit-card" class="w-4 h-4"></i>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= approvedCount %></div>
                    <div class="text-xs font-medium text-[#6B7280] mt-1">Approved</div>
                    <div class="text-[11px] text-[#6B7280] mt-0.5"><%= approvedCount > 0 ? "Ready for payment" : "None pending" %></div>
                </div>
            </div>

            <!-- My Vehicles & My Applications Grid -->
            <div class="grid grid-cols-1 lg:grid-cols-2 gap-5">
                <!-- My Vehicles Card -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                    <div class="flex items-center justify-between mb-4">
                        <h2 class="font-poppins font-bold text-sm text-[#333333] flex items-center gap-2">
                            <i data-lucide="car" class="w-4 h-4"></i> My Vehicles
                        </h2>
                        <a href="<%= ctx %>/customer/vehicles.jsp" class="text-xs font-semibold text-[#2878C7] hover:underline">View All &rarr;</a>
                    </div>

                    <% if (vehicleList.isEmpty()) { %>
                        <div class="bg-[#F5F6F8] rounded-xl p-6 text-center">
                            <p class="text-xs text-[#6B7280] mb-3">No vehicles registered yet.</p>
                            <a href="<%= ctx %>/customer/vehicles.jsp"
                               class="inline-flex items-center gap-1.5 px-4 py-2 bg-[#F5D001] text-[#202124] font-bold text-xs rounded-xl hover:bg-[#E0BD00] transition-colors">
                                + Add Vehicle
                            </a>
                        </div>
                    <% } else { %>
                        <div class="space-y-2.5">
                            <% for (int i = 0; i < Math.min(3, vehicleList.size()); i++) {
                                DashVehicle v = vehicleList.get(i);
                            %>
                                <div class="flex items-center justify-between p-3 bg-[#F5F6F8] rounded-xl">
                                    <div>
                                        <div class="font-bold text-sm text-[#333333]"><%= escHtml(v.plate) %></div>
                                        <div class="text-xs text-[#6B7280]"><%= escHtml(v.brand) %> <%= escHtml(v.model) %> (<%= escHtml(v.year) %>)</div>
                                    </div>
                                    <span class="px-2.5 py-1 bg-white border border-[#E0E0E0] rounded-lg text-[11px] font-semibold text-[#333333]">
                                        <%= escHtml(v.type) %>
                                    </span>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>

                <!-- My Applications Card -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                    <div class="flex items-center justify-between mb-4">
                        <h2 class="font-poppins font-bold text-sm text-[#333333] flex items-center gap-2">
                            <i data-lucide="activity" class="w-4 h-4"></i> My Applications
                        </h2>
                        <a href="<%= ctx %>/customer/tracker.jsp" class="text-xs font-semibold text-[#2878C7] hover:underline">Track &rarr;</a>
                    </div>

                    <% if (appList.isEmpty()) { %>
                        <div class="bg-[#F5F6F8] rounded-xl p-6 text-center">
                            <p class="text-xs text-[#6B7280] mb-3">No renewal applications submitted yet.</p>
                            <a href="<%= ctx %>/customer/renewal.jsp"
                               class="inline-flex items-center gap-1.5 px-4 py-2 bg-[#F5D001] text-[#202124] font-bold text-xs rounded-xl hover:bg-[#E0BD00] transition-colors">
                                Apply for Renewal
                            </a>
                        </div>
                    <% } else { %>
                        <div class="space-y-2.5">
                            <% for (int i = 0; i < Math.min(3, appList.size()); i++) {
                                DashApp a = appList.get(i);
                            %>
                                <div class="flex items-center justify-between p-3 bg-[#F5F6F8] rounded-xl">
                                    <div>
                                        <div class="font-bold text-sm text-[#333333]"><%= escHtml(a.id) %> &middot; <%= escHtml(a.plate) %></div>
                                        <div class="text-xs text-[#6B7280]"><%= escHtml(a.insurer) %></div>
                                    </div>
                                    <span class="px-2.5 py-1 bg-[#F5D001]/20 text-[#333333] rounded-lg text-[11px] font-semibold">
                                        <%= escHtml(a.status) %>
                                    </span>
                                </div>
                            <% } %>
                        </div>
                    <% } %>
                </div>
            </div>

            <!-- Renewal Process Flow -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                <h2 class="font-poppins font-bold text-sm text-[#333333] flex items-center gap-2 mb-4">
                    <i data-lucide="chevron-right" class="w-4 h-4"></i> Renewal Process Flow
                </h2>
                <div class="flex flex-wrap items-center gap-2 text-xs font-medium text-[#333333]">
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Complete Profile</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Add Vehicle &amp; Insurance</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Apply for Renewal</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Admin Reviews &amp; Contacts via WhatsApp</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Confirm Insurance Plan</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Admin Approves</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Click Notification &rarr; Make Payment</span>
                    <span class="text-gray-400">&rsaquo;</span>
                    <span class="px-3 py-1.5 bg-[#F5F6F8] border border-[#E0E0E0] rounded-lg">Renewal Completed</span>
                </div>
            </div>

            <!-- Insurance Summary -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl p-5 shadow-sm">
                <div class="flex items-center justify-between mb-4">
                    <h2 class="font-poppins font-bold text-sm text-[#333333] flex items-center gap-2">
                        <i data-lucide="shield" class="w-4 h-4"></i> Insurance Summary
                    </h2>
                    <a href="<%= ctx %>/customer/vehicles.jsp" class="text-xs font-semibold text-[#2878C7] hover:underline">Manage &rarr;</a>
                </div>

                <% if (insuranceList.isEmpty()) { %>
                    <p class="text-xs text-[#6B7280]">No active insurance policies linked yet.</p>
                <% } else { %>
                    <div class="grid grid-cols-1 md:grid-cols-2 gap-3">
                        <% for (DashIns ins : insuranceList) { %>
                            <div class="p-3.5 bg-[#F5F6F8] rounded-xl flex items-center justify-between">
                                <div>
                                    <div class="font-bold text-sm text-[#333333]"><%= escHtml(ins.plate) %> &middot; <%= escHtml(ins.insurer) %></div>
                                    <div class="text-xs text-[#6B7280]"><%= escHtml(ins.coverage) %></div>
                                </div>
                                <div class="text-right">
                                    <div class="text-[10px] text-[#6B7280] uppercase">Expiry</div>
                                    <div class="text-xs font-semibold text-[#333333]"><%= escHtml(ins.expiry) %></div>
                                </div>
                            </div>
                        <% } %>
                    </div>
                <% } %>
            </div>
        </div>
    </main>

    <!-- Floating WhatsApp Support Button -->
    <a href="https://wa.me/60112345678" target="_blank" rel="noopener noreferrer" title="Chat with EnsureDrive Support"
       class="fixed bottom-5 right-5 z-40 w-12 h-12 rounded-full bg-[#25D366] text-white shadow-lg flex items-center justify-center hover:scale-105 transition-transform">
        <i data-lucide="message-circle" class="w-6 h-6"></i>
    </a>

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
    </script>
</body>
</html>