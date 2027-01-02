<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminCustomerRecord" %>
<%!
    public String getStatusBadgeClass(String status) {
        if (status == null) return "bg-gray-100 text-gray-600 border-gray-200";
        String s = status.trim().toLowerCase();
        if (s.equals("completed") || s.contains("renewal completed")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.equals("approved")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.equals("in progress") || s.contains("verification") || s.contains("confirmation") || s.contains("payment")) {
            return "bg-blue-100 text-blue-700 border-blue-200";
        }
        if (s.contains("pending")) return "bg-amber-100 text-amber-700 border-amber-200";
        if (s.contains("rejected")) return "bg-red-100 text-red-700 border-red-200";
        return "bg-[#ECEDEF] text-[#6B7280] border-[rgba(32,33,36,0.12)]";
    }

    public String getInitial(String fullName) {
        if (fullName == null || fullName.trim().isEmpty()) return "C";
        return String.valueOf(Character.toUpperCase(fullName.trim().charAt(0)));
    }

    public String getFirstName(String fullName) {
        if (fullName == null || fullName.trim().isEmpty()) return "Customer";
        return fullName.trim().split("\\s+")[0];
    }

    public String escapeHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }
%>
<%
    Object adminObj = session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
        return;
    }

    List<AdminCustomerRecord> customers = new ArrayList<>();
    try {
        AdminDAO adminDAO = new AdminDAO();
        customers = adminDAO.getAllCustomerRecords();
    } catch (Exception e) {
        e.printStackTrace();
    }

    String[] statusOptions = {
        "All",
        "Pending Review",
        "In Progress",
        "Approved",
        "Completed",
        "No Active Renewal"
    };
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Customer Records - EnsureDrive</title>

    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">

    <script src="https://cdn.tailwindcss.com"></script>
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

    <!-- Admin Sidebar -->
    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="customers" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Header -->
            <div class="flex items-center justify-between flex-wrap gap-3">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Customer Records</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Search, filter, and manage customer profiles</p>
                </div>
                <button type="button" onclick="exportCustomersCSV()"
                        class="flex items-center gap-2 px-4 py-2.5 bg-[#202124] text-white font-semibold text-sm rounded-xl hover:bg-black transition-all">
                    <i data-lucide="download" class="w-[15px] h-[15px]"></i> Export CSV
                </button>
            </div>

            <!-- Search & Status Filter Bar -->
            <div class="flex flex-col sm:flex-row gap-3">
                <div class="relative flex-1">
                    <i data-lucide="search" class="w-[15px] h-[15px] absolute left-4 top-1/2 -translate-y-1/2 text-[#6B7280]"></i>
                    <input type="text" id="custSearchInput" oninput="filterCustomerCards()"
                           class="w-full pl-10 pr-4 py-3 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]"
                           placeholder="Search by name, ID, or email..." />
                </div>
                <div class="flex items-center gap-2">
                    <i data-lucide="filter" class="w-3.5 h-3.5 text-[#6B7280] shrink-0"></i>
                    <select id="custStatusFilter" onchange="filterCustomerCards()"
                            class="px-4 py-3 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm font-semibold focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                        <% for (String opt : statusOptions) { %>
                            <option value="<%= escapeHtml(opt) %>"><%= escapeHtml(opt) %></option>
                        <% } %>
                    </select>
                </div>
            </div>

            <!-- Customer Cards List -->
            <div id="customerCardsList" class="space-y-3">
                <% for (AdminCustomerRecord c : customers) {
                    int cId            = c.getCustomerId();
                    String rStatus     = c.getRenewalStatus();
                    String badgeCls    = getStatusBadgeClass(rStatus);
                    String initial     = getInitial(c.getName());
                    String firstName   = getFirstName(c.getName());
                    int appCount       = c.getApplications().size();
                    String latestAppId = c.getLatestAppId();

                    String digits  = c.getPhone() != null ? c.getPhone().replaceAll("\\D", "") : "";
                    String waPhone = digits.isEmpty() ? "60123456789" : (digits.startsWith("6") ? digits : "6" + digits);
                    String searchTokens = (c.getName() + " " + c.getFormattedId() + " " + c.getEmail()).toLowerCase();
                %>
                    <div class="customer-card bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5"
                         data-formatted-id="<%= escapeHtml(c.getFormattedId()) %>"
                         data-name="<%= escapeHtml(c.getName()) %>"
                         data-email="<%= escapeHtml(c.getEmail()) %>"
                         data-phone="<%= escapeHtml(c.getPhone()) %>"
                         data-ic="<%= escapeHtml(c.getIcNumber()) %>"
                         data-status="<%= escapeHtml(rStatus) %>"
                         data-app-count="<%= appCount %>"
                         data-latest-app="<%= latestAppId != null ? escapeHtml(latestAppId) : "" %>"
                         data-search="<%= escapeHtml(searchTokens) %>">

                        <div class="flex items-start gap-4">
                            <!-- Avatar Initial -->
                            <div class="w-12 h-12 bg-[#F5D001] rounded-full flex items-center justify-center font-bold text-[#202124] text-lg shrink-0">
                                <%= escapeHtml(initial) %>
                            </div>

                            <!-- Info & Meta -->
                            <div class="flex-1 min-w-0">
                                <div class="flex items-center gap-3 flex-wrap">
                                    <h3 class="font-bold text-[#333333]"><%= escapeHtml(c.getName()) %></h3>
                                    <span class="font-mono text-xs text-[#6B7280]"><%= escapeHtml(c.getFormattedId()) %></span>
                                    <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold border <%= badgeCls %>">
                                        <%= escapeHtml(rStatus) %>
                                    </span>
                                </div>

                                <div class="grid grid-cols-2 md:grid-cols-4 gap-2 mt-3">
                                    <div class="flex items-center gap-1.5 text-xs text-[#6B7280] truncate">
                                        <i data-lucide="mail" class="w-[11px] h-[11px] shrink-0"></i>
                                        <span class="truncate"><%= escapeHtml(c.getEmail()) %></span>
                                    </div>
                                    <div class="flex items-center gap-1.5 text-xs text-[#6B7280]">
                                        <i data-lucide="phone" class="w-[11px] h-[11px] shrink-0"></i>
                                        <span><%= escapeHtml(c.getPhone()) %></span>
                                    </div>
                                    <div class="text-xs">
                                        <span class="text-[#6B7280]">Applications: </span>
                                        <span class="font-bold"><%= appCount %></span>
                                    </div>
                                    <% if (latestAppId != null && !latestAppId.isEmpty()) { %>
                                        <div class="text-xs">
                                            <span class="text-[#6B7280]">Latest: </span>
                                            <a href="<%= request.getContextPath() %>/admin/application-detail.jsp?id=<%= c.getLatestRenewalId() %>"
                                               class="font-semibold text-[#2878C7] hover:underline">
                                                <%= escapeHtml(latestAppId) %>
                                            </a>
                                        </div>
                                    <% } %>
                                </div>
                            </div>

                            <!-- Action Buttons -->
                            <div class="flex gap-2 shrink-0">
                                <a href="<%= request.getContextPath() %>/admin/customer-detail.jsp?id=<%= cId %>"
                                   class="p-2 bg-[#ECEDEF] rounded-xl hover:bg-[#F5D001]/20 transition-all inline-flex items-center justify-center"
                                   title="View & Edit Customer Details">
                                    <i data-lucide="eye" class="w-3.5 h-3.5 text-[#333333]"></i>
                                </a>
                                <button type="button"
                                        onclick="openCustomerWhatsApp('<%= escapeHtml(firstName) %>', '<%= waPhone %>')"
                                        class="flex items-center gap-1.5 px-3 py-2 bg-emerald-500 text-white rounded-xl text-xs font-semibold hover:bg-emerald-600 transition-all">
                                    <i data-lucide="message-circle" class="w-3 h-3"></i> WhatsApp
                                </button>
                            </div>
                        </div>
                    </div>
                <% } %>

                <!-- Empty State -->
                <div id="emptyCustomersState" class="<%= customers.isEmpty() ? "" : "hidden" %> bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-10 text-center">
                    <i data-lucide="users" class="w-8 h-8 text-[#6B7280] mx-auto mb-2 opacity-60"></i>
                    <p class="text-sm text-[#6B7280]">No customer records match your current search or filter.</p>
                </div>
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

        function filterCustomerCards() {
            const search = document.getElementById('custSearchInput').value.toLowerCase().trim();
            const statusFilter = document.getElementById('custStatusFilter').value;
            let visibleCount = 0;

            document.querySelectorAll('.customer-card').forEach(function(card) {
                const cStatus = card.getAttribute('data-status');
                const cSearch = card.getAttribute('data-search');

                const matchStatus = (statusFilter === "All" || cStatus === statusFilter);
                const matchSearch = (!search || cSearch.indexOf(search) !== -1);

                if (matchStatus && matchSearch) {
                    card.classList.remove('hidden');
                    visibleCount++;
                } else {
                    card.classList.add('hidden');
                }
            });

            const emptyEl = document.getElementById('emptyCustomersState');
            if (emptyEl) {
                if (visibleCount === 0) emptyEl.classList.remove('hidden');
                else emptyEl.classList.add('hidden');
            }
        }

        function openCustomerWhatsApp(firstName, waPhone) {
            const msg = "Hi " + firstName + ", this is EnsureDrive Admin. How can we assist you with your vehicle insurance & road tax renewal today?";
            window.open("https://wa.me/" + waPhone + "?text=" + encodeURIComponent(msg), "_blank", "noopener,noreferrer");
        }

        function exportCustomersCSV() {
            const rows = [
                ["Customer ID", "Full Name", "Email", "Phone", "IC Number", "Renewal Status", "Total Applications", "Latest Application"]
            ];

            document.querySelectorAll('.customer-card').forEach(function(card) {
                if (!card.classList.contains('hidden')) {
                    rows.push([
                        card.getAttribute('data-formatted-id'),
                        card.getAttribute('data-name'),
                        card.getAttribute('data-email'),
                        card.getAttribute('data-phone'),
                        card.getAttribute('data-ic'),
                        card.getAttribute('data-status'),
                        card.getAttribute('data-app-count'),
                        card.getAttribute('data-latest-app') || "—"
                    ]);
                }
            });

            const csvContent = rows.map(function(row) {
                return row.map(function(cell) {
                    const str = String(cell || "").replace(/"/g, '""');
                    return '"' + str + '"';
                }).join(",");
            }).join("\r\n");

            const blob = new Blob([csvContent], { type: "text/csv;charset=utf-8;" });
            const url = URL.createObjectURL(blob);
            const link = document.createElement("a");
            const today = new Date().toISOString().split("T")[0];
            link.setAttribute("href", url);
            link.setAttribute("download", "EnsureDrive_Customers_" + today + ".csv");
            document.body.appendChild(link);
            link.click();
            document.body.removeChild(link);
            URL.revokeObjectURL(url);
        }
    </script>
</body>
</html>