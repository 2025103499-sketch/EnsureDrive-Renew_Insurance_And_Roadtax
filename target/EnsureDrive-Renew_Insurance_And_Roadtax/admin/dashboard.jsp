<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.DecimalFormat" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminAppSummary" %>
<%!
    // Fungsi pembantu gaya lencana status
    public String getAdminStatusBadgeClass(String status) {
        if (status == null) return "bg-amber-100 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase();
        if (s.contains("renewal completed")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed")) return "bg-teal-100 text-teal-700 border-teal-200";
        if (s.contains("approved")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.contains("payment required")) return "bg-orange-100 text-orange-700 border-orange-200";
        if (s.contains("confirmation")) return "bg-purple-100 text-purple-700 border-purple-200";
        if (s.contains("verification")) return "bg-blue-100 text-blue-700 border-blue-200";
        if (s.contains("rejected")) return "bg-red-100 text-red-700 border-red-200";
        return "bg-amber-100 text-amber-700 border-amber-200";
    }
%>
<%
    // Kawalan sesi pentadbir (Admin)
    Object adminObj = session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
        return;
    }

    String flashSuccess = (String) session.getAttribute("adminFlashSuccess");
    String flashError   = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashSuccess");
    session.removeAttribute("adminFlashError");

    DecimalFormat df = new DecimalFormat("#,##0.00");

    int totalCustomers = 0;
    List<AdminAppSummary> allApps = new ArrayList<>();
    Map<String, Double> monthlyRevenueMap = new LinkedHashMap<>();

    try {
        AdminDAO adminDAO = new AdminDAO();
        totalCustomers    = adminDAO.getTotalCustomers();
        allApps           = adminDAO.getAllRenewalApplications();
        monthlyRevenueMap = adminDAO.getMonthlyRevenueMap();
    } catch (Exception e) {
        e.printStackTrace();
    }

    // Penapisan kategori aplikasi mengikut logik AdminDashboard
    List<AdminAppSummary> pendingApps      = new ArrayList<>();
    List<AdminAppSummary> approvedApps     = new ArrayList<>();
    List<AdminAppSummary> paymentCompleted = new ArrayList<>();
    List<AdminAppSummary> renewalCompleted = new ArrayList<>();
    List<AdminAppSummary> activeApps       = new ArrayList<>();

    for (AdminAppSummary app : allApps) {
        String st = app.getStatus() != null ? app.getStatus().trim() : "Pending Review";

        if ("Pending Review".equalsIgnoreCase(st)
                || "Pending".equalsIgnoreCase(st)
                || "Waiting for Admin Verification".equalsIgnoreCase(st)
                || "Waiting for Customer Confirmation".equalsIgnoreCase(st)) {
            pendingApps.add(app);
        }
        if ("Approved".equalsIgnoreCase(st) || "Payment Required".equalsIgnoreCase(st)) {
            approvedApps.add(app);
        }
        if ("Payment Completed".equalsIgnoreCase(st)) {
            paymentCompleted.add(app);
        }
        if ("Renewal Completed".equalsIgnoreCase(st) || "Completed".equalsIgnoreCase(st)) {
            renewalCompleted.add(app);
        }
        if (!"Renewal Completed".equalsIgnoreCase(st)
                && !"Completed".equalsIgnoreCase(st)
                && !"Rejected".equalsIgnoreCase(st)) {
            activeApps.add(app);
        }
    }

    // Data carta trafik
    String[] trafficLabels = {"Direct Website", "WhatsApp Referral", "Social Media", "Walk-in / Agent"};
    int[] trafficValues    = {42, 31, 18, 9};
    String[] trafficColors = {"#F5D001", "#2878C7", "#10B981", "#202124"};
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Admin Dashboard - EnsureDrive</title>

    <!-- Google Fonts: Poppins & Inter -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">

    <!-- Tailwind CSS CDN -->
    <script src="https://cdn.tailwindcss.com"></script>

    <!-- Lucide Icons CDN -->
    <script src="https://unpkg.com/lucide@latest"></script>

    <!-- Chart.js CDN -->
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>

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

    <!-- Admin Sidebar -->
    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="dashboard" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Header -->
            <div>
                <h1 class="font-poppins text-2xl font-bold text-[#333333]">Admin Dashboard</h1>
                <p class="text-[#6B7280] text-sm mt-1">Renewal applications overview &mdash; EnsureDrive Management</p>
            </div>

            <!-- Flash Messages -->
            <% if (flashSuccess != null) { %>
                <div class="flex items-center gap-2 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-700 text-sm font-semibold">
                    <i data-lucide="check-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= flashSuccess %></span>
                </div>
            <% } %>
            <% if (flashError != null) { %>
                <div class="flex items-center gap-2 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-700 text-sm font-semibold">
                    <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= flashError %></span>
                </div>
            <% } %>

            <!-- 5 KPI Stat Cards -->
            <div class="grid grid-cols-2 lg:grid-cols-5 gap-4">
                <!-- Card 1: Total Customers -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-blue-100 text-blue-700">
                        <i data-lucide="users" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= totalCustomers %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Total Customers</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Registered accounts</div>
                </div>

                <!-- Card 2: Pending Applications -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-amber-100 text-amber-700">
                        <i data-lucide="clock" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= pendingApps.size() %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Pending Applications</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Awaiting review</div>
                </div>

                <!-- Card 3: Approved Applications -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-emerald-100 text-emerald-700">
                        <i data-lucide="check-circle" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= approvedApps.size() %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Approved Applications</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Awaiting payment</div>
                </div>

                <!-- Card 4: Payment Completed -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-teal-100 text-teal-700">
                        <i data-lucide="credit-card" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= paymentCompleted.size() %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Payment Completed</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Verify &amp; settle</div>
                </div>

                <!-- Card 5: Renewal Completed -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="w-10 h-10 rounded-xl flex items-center justify-center mb-3 bg-green-100 text-green-700">
                        <i data-lucide="thumbs-up" class="w-[18px] h-[18px]"></i>
                    </div>
                    <div class="font-poppins text-3xl font-bold text-[#333333]"><%= renewalCompleted.size() %></div>
                    <div class="text-sm font-semibold text-[#333333] mt-0.5">Renewal Completed</div>
                    <div class="text-xs text-[#6B7280] mt-0.5">Fully processed</div>
                </div>
            </div>

            <!-- Analytics Charts Row -->
            <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
                <!-- Left Chart: Monthly Revenue & Profit -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm lg:col-span-2 p-5">
                    <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-4">
                        <i data-lucide="bar-chart-3" class="w-3.5 h-3.5"></i> Monthly Revenue &amp; Profit
                    </h3>
                    <div class="h-[210px] w-full">
                        <canvas id="revenueProfitChart"></canvas>
                    </div>
                </div>

                <!-- Right Chart: Traffic Sources -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-3">
                        <i data-lucide="trending-up" class="w-3.5 h-3.5"></i> Traffic Sources
                    </h3>
                    <div class="h-[150px] w-full flex items-center justify-center">
                        <canvas id="trafficPieChart"></canvas>
                    </div>
                    <div class="space-y-2 mt-3">
                        <% for (int i = 0; i < trafficLabels.length; i++) { %>
                            <div class="flex items-center justify-between text-xs">
                                <div class="flex items-center gap-2">
                                    <div class="w-2.5 h-2.5 rounded-full" style="background-color: <%= trafficColors[i] %>;"></div>
                                    <span class="text-[#6B7280]"><%= trafficLabels[i] %></span>
                                </div>
                                <span class="font-bold text-[#333333]"><%= trafficValues[i] %>%</span>
                            </div>
                        <% } %>
                    </div>
                </div>
            </div>

            <!-- Active Applications Section -->
            <div>
                <div class="flex items-center justify-between mb-4">
                    <h2 class="font-poppins text-lg font-bold text-[#333333]">Active Applications</h2>
                    <span class="text-xs text-[#6B7280]"><%= activeApps.size() %> applications requiring action</span>
                </div>

                <% if (activeApps.isEmpty()) { %>
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm text-center py-12 text-[#6B7280]">
                        <i data-lucide="check-circle" class="w-9 h-9 mx-auto mb-3 text-emerald-400"></i>
                        <p class="font-semibold text-[#333333]">No active applications. All caught up!</p>
                    </div>
                <% } else { %>
                    <div class="grid grid-cols-1 lg:grid-cols-2 xl:grid-cols-3 gap-4">
                        <% for (AdminAppSummary app : activeApps) {
                            int renId = app.getRenewalId();
                            String st = app.getStatus();
                            String badgeCls = getAdminStatusBadgeClass(st);
                            String rawPhone = app.getCustomerPhone() != null ? app.getCustomerPhone().replaceAll("[^0-9]", "") : "";
                            if (rawPhone.startsWith("0")) {
                                rawPhone = "6" + rawPhone;
                            }
                        %>
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5 flex flex-col justify-between space-y-4 hover:border-[#F5D001] transition-all">
                                <!-- Top Row: ID & Status Badge -->
                                <div>
                                    <div class="flex items-center justify-between gap-2 mb-3">
                                        <span class="font-mono text-xs font-bold text-[#333333] bg-[#F5F6F8] px-2.5 py-1 rounded-lg">
                                            <%= app.getFormattedId() %>
                                        </span>
                                        <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold border <%= badgeCls %>">
                                            <%= st %>
                                        </span>
                                    </div>

                                    <!-- Customer & Vehicle Info -->
                                    <div class="space-y-1.5">
                                        <div class="flex items-center gap-2 text-sm font-bold text-[#333333]">
                                            <i data-lucide="user" class="w-3.5 h-3.5 text-[#6B7280] shrink-0"></i>
                                            <span class="truncate"><%= app.getCustomerName() %></span>
                                        </div>
                                        <div class="flex items-center gap-2 text-xs text-[#6B7280]">
                                            <i data-lucide="car" class="w-3.5 h-3.5 shrink-0"></i>
                                            <span class="font-semibold text-[#333333]"><%= app.getPlateNumber() %></span>
                                            <span>&middot; <%= app.getBrand() %> <%= app.getModel() %> (<%= app.getVehicleYear() %>)</span>
                                        </div>
                                        <div class="flex items-center gap-2 text-xs text-[#6B7280]">
                                            <i data-lucide="calendar" class="w-3.5 h-3.5 shrink-0"></i>
                                            <span>Submitted: <%= app.getSubmittedDate() %></span>
                                        </div>
                                        <% if (app.getPricePerYear() > 0) { %>
                                            <div class="flex items-center gap-2 text-xs font-semibold text-[#2878C7]">
                                                <i data-lucide="shield" class="w-3.5 h-3.5 shrink-0"></i>
                                                <span>
                                                    <%= app.getInsuranceType() != null ? app.getInsuranceType() : "Policy" %> &middot; RM <%= df.format(app.getPricePerYear()) %>
                                                </span>
                                            </div>
                                        <% } %>
                                    </div>
                                </div>

                                <!-- Card Action Footer -->
                                <div class="pt-3 border-t border-[rgba(32,33,36,0.08)] flex items-center gap-2 flex-wrap">
                                    <a href="${pageContext.request.contextPath}/admin/applications.jsp?id=<%= renId %>"
                                       class="flex-1 inline-flex items-center justify-center gap-1.5 px-3 py-2 bg-[#202124] text-white font-semibold text-xs rounded-xl hover:bg-black transition-colors">
                                        <i data-lucide="eye" class="w-3.5 h-3.5"></i> Manage
                                    </a>

                                    <% if (!rawPhone.isEmpty()) { %>
                                        <a href="https://wa.me/<%= rawPhone %>" target="_blank" rel="noopener noreferrer"
                                           class="inline-flex items-center justify-center gap-1 px-3 py-2 bg-emerald-100 text-emerald-700 font-semibold text-xs rounded-xl hover:bg-emerald-200 transition-colors"
                                           title="Contact via WhatsApp">
                                            <i data-lucide="message-circle" class="w-3.5 h-3.5"></i> WhatsApp
                                        </a>
                                    <% } %>

                                    <!-- Quick Status Progression Action -->
                                    <% if ("Pending Review".equalsIgnoreCase(st) || "Pending".equalsIgnoreCase(st)) { %>
                                        <form action="${pageContext.request.contextPath}/AdminApplicationServlet" method="post" class="inline">
                                            <input type="hidden" name="action" value="quickUpdate" />
                                            <input type="hidden" name="renewalId" value="<%= renId %>" />
                                            <input type="hidden" name="newStatus" value="Waiting for Admin Verification" />
                                            <input type="hidden" name="redirect" value="/admin/dashboard.jsp" />
                                            <button type="submit"
                                                    class="px-3 py-2 bg-[#F5D001] text-[#202124] font-bold text-xs rounded-xl hover:bg-[#E0BD00] transition-colors">
                                                Start Review
                                            </button>
                                        </form>
                                    <% } else if ("Payment Completed".equalsIgnoreCase(st)) { %>
                                        <form action="${pageContext.request.contextPath}/AdminApplicationServlet" method="post" class="inline">
                                            <input type="hidden" name="action" value="quickUpdate" />
                                            <input type="hidden" name="renewalId" value="<%= renId %>" />
                                            <input type="hidden" name="newStatus" value="Renewal Completed" />
                                            <input type="hidden" name="redirect" value="/admin/dashboard.jsp" />
                                            <button type="submit"
                                                    class="px-3 py-2 bg-emerald-600 text-white font-bold text-xs rounded-xl hover:bg-emerald-700 transition-colors">
                                                Verify &amp; Complete
                                            </button>
                                        </form>
                                    <% } %>
                                </div>
                            </div>
                        <% } %>
                    </div>
                <% } %>
            </div>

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

        // 1. Chart.js: Monthly Revenue & Profit Area Chart
        const revLabels = [
            <%
                int mIdx = 0;
                for (String mKey : monthlyRevenueMap.keySet()) {
            %>
                "<%= mKey %>"<%= (mIdx < monthlyRevenueMap.size() - 1) ? "," : "" %>
            <%
                    mIdx++;
                }
            %>
        ];

        const revValues = [
            <%
                int vIdx = 0;
                for (Double val : monthlyRevenueMap.values()) {
            %>
                <%= Math.round(val) %><%= (vIdx < monthlyRevenueMap.size() - 1) ? "," : "" %>
            <%
                    vIdx++;
                }
            %>
        ];

        const profitValues = revValues.map(function(r) { return Math.round(r * 0.28); });

        const ctxRev = document.getElementById('revenueProfitChart').getContext('2d');
        const gradRev = ctxRev.createLinearGradient(0, 0, 0, 210);
        gradRev.addColorStop(0, 'rgba(245, 208, 1, 0.35)');
        gradRev.addColorStop(1, 'rgba(245, 208, 1, 0.0)');

        const gradProf = ctxRev.createLinearGradient(0, 0, 0, 210);
        gradProf.addColorStop(0, 'rgba(32, 33, 36, 0.28)');
        gradProf.addColorStop(1, 'rgba(32, 33, 36, 0.0)');

        new Chart(ctxRev, {
            type: 'line',
            data: {
                labels: revLabels,
                datasets: [
                    {
                        label: 'Revenue (RM)',
                        data: revValues,
                        borderColor: '#F5D001',
                        backgroundColor: gradRev,
                        borderWidth: 2.5,
                        fill: true,
                        tension: 0.35,
                        pointRadius: 3
                    },
                    {
                        label: 'Profit (RM)',
                        data: profitValues,
                        borderColor: '#202124',
                        backgroundColor: gradProf,
                        borderWidth: 2,
                        fill: true,
                        tension: 0.35,
                        pointRadius: 3
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: {
                        display: true,
                        labels: { boxWidth: 10, font: { size: 11, family: 'Inter' } }
                    }
                },
                scales: {
                    x: {
                        grid: { display: false },
                        ticks: { color: '#6B7280', font: { size: 11 } }
                    },
                    y: {
                        grid: { color: 'rgba(32, 33, 36, 0.06)' },
                        ticks: { color: '#6B7280', font: { size: 11 } }
                    }
                }
            }
        });

        // 2. Chart.js: Traffic Sources Doughnut Chart
        const ctxPie = document.getElementById('trafficPieChart').getContext('2d');
        new Chart(ctxPie, {
            type: 'doughnut',
            data: {
                labels: ["Direct Website", "WhatsApp Referral", "Social Media", "Walk-in / Agent"],
                datasets: [{
                    data: [42, 31, 18, 9],
                    backgroundColor: ["#F5D001", "#2878C7", "#10B981", "#202124"],
                    borderWidth: 2,
                    borderColor: '#FFFFFF'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '62%',
                plugins: {
                    legend: { display: false }
                }
            }
        });
    </script>
</body>
</html>