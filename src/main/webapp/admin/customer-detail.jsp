<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.DecimalFormat" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminCustomerDetail" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminAppSummary" %>
<%!
    public String getStatusBadgeClass(String status) {
        if (status == null) return "bg-amber-100 text-amber-700 border-amber-200";
        String s = status.trim().toLowerCase();
        if (s.contains("renewal completed") || s.equals("completed")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.contains("payment completed")) return "bg-teal-100 text-teal-700 border-teal-200";
        if (s.contains("approved")) return "bg-emerald-100 text-emerald-700 border-emerald-200";
        if (s.contains("payment required")) return "bg-orange-100 text-orange-700 border-orange-200";
        if (s.contains("confirmation")) return "bg-purple-100 text-purple-700 border-purple-200";
        if (s.contains("verification")) return "bg-blue-100 text-blue-700 border-blue-200";
        if (s.contains("rejected")) return "bg-red-100 text-red-700 border-red-200";
        return "bg-amber-100 text-amber-700 border-amber-200";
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

    String flashSuccess = (String) session.getAttribute("adminFlashSuccess");
    String flashError   = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashSuccess");
    session.removeAttribute("adminFlashError");

    AdminCustomerDetail customer = null;
    String idParam = request.getParameter("id");
    if (idParam != null && !idParam.trim().isEmpty()) {
        try {
            int custId = Integer.parseInt(idParam.trim());
            AdminDAO adminDAO = new AdminDAO();
            customer = adminDAO.getCustomerDetailById(custId);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    DecimalFormat df = new DecimalFormat("#,##0.00");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title><%= customer != null ? customer.getName() + " - Customer Detail" : "Customer Detail" %> - EnsureDrive</title>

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

        <% if (customer == null) { %>
            <div class="p-6">
                <a href="<%= request.getContextPath() %>/admin/customer.jsp"
                   class="text-sm text-[#6B7280] hover:text-[#333333] inline-flex items-center gap-1">
                    &larr; Back to Customer Records
                </a>
                <div class="mt-6 bg-white border border-[#E0E0E0] rounded-2xl p-8 text-center">
                    <p class="text-sm text-[#6B7280]">Customer record not found.</p>
                </div>
            </div>
        <% } else {
            int custId = customer.getCustomerId();
            List<AdminAppSummary> cApps = customer.getApplications();
            String genderVal = customer.getGender() != null ? customer.getGender() : "Male";
        %>

            <div class="p-6 space-y-6">

                <!-- Flash Messages -->
                <% if (flashSuccess != null) { %>
                    <div class="p-4 bg-emerald-50 border border-emerald-200 rounded-2xl flex items-center gap-3">
                        <i data-lucide="check-circle" class="w-4 h-4 text-emerald-600 shrink-0"></i>
                        <p class="text-sm text-emerald-700 font-semibold"><%= flashSuccess %></p>
                    </div>
                <% } %>
                <% if (flashError != null) { %>
                    <div class="p-4 bg-red-50 border border-red-200 rounded-2xl flex items-center gap-3">
                        <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0"></i>
                        <p class="text-sm text-red-700 font-semibold"><%= flashError %></p>
                    </div>
                <% } %>

                <!-- Back Button -->
                <a href="<%= request.getContextPath() %>/admin/customer.jsp"
                   class="text-sm text-[#6B7280] hover:text-[#333333] inline-flex items-center gap-1">
                    &larr; Back to Customer Records
                </a>

                <!-- Header Row -->
                <div class="flex items-center justify-between flex-wrap gap-4">
                    <div>
                        <h1 class="font-poppins text-2xl font-bold text-[#333333]"><%= escapeHtml(customer.getName()) %></h1>
                        <p class="text-[#6B7280] text-sm mt-1">
                            <%= escapeHtml(customer.getFormattedId()) %> &middot; RM <%= df.format(customer.getTotalSpent()) %> total
                        </p>
                    </div>

                    <!-- Toggle Edit Mode Buttons -->
                    <div id="viewModeActionWrap">
                        <button type="button" onclick="enableEditMode()"
                                class="flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-all">
                            <i data-lucide="edit-2" class="w-3.5 h-3.5"></i> Update Record
                        </button>
                    </div>

                    <div id="editModeActionWrap" class="hidden flex gap-2">
                        <button type="button" onclick="cancelEditMode()"
                                class="px-4 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold text-sm rounded-xl hover:bg-[#E0E0E0] transition-all">
                            Cancel
                        </button>
                        <button type="submit" form="updateCustomerProfileForm"
                                class="px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-all">
                            Save
                        </button>
                    </div>
                </div>

                <!-- 2-Column Content Grid -->
                <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">

                    <!-- Left Card: Profile (View & Edit Modes) -->
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-4">
                            <i data-lucide="user" class="w-3.5 h-3.5"></i> Profile
                        </h3>

                        <!-- View Mode Grid -->
                        <div id="profileViewGrid" class="grid grid-cols-2 gap-3">
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Full Name</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= escapeHtml(customer.getName()) %></div>
                            </div>
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Gender</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= escapeHtml(genderVal) %></div>
                            </div>
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Age</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= customer.getAge() %></div>
                            </div>
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">ID Type</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= escapeHtml(customer.getIdType()) %></div>
                            </div>
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">IC Number</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= escapeHtml(customer.getIcNumber()) %></div>
                            </div>
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Phone</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= escapeHtml(customer.getPhone()) %></div>
                            </div>
                            <div class="bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Email</div>
                                <div class="text-sm font-semibold text-[#333333] truncate"><%= escapeHtml(customer.getEmail()) %></div>
                            </div>
                            <div class="col-span-2 bg-[#F5F6F8] rounded-xl p-3">
                                <div class="text-xs text-[#6B7280] font-medium mb-0.5">Address</div>
                                <div class="text-sm font-semibold text-[#333333]"><%= escapeHtml(customer.getAddress()) %></div>
                            </div>
                        </div>

                        <!-- Edit Mode Form -->
                        <form id="updateCustomerProfileForm"
                              action="<%= request.getContextPath() %>/AdminCustomerServlet"
                              method="post"
                              class="hidden grid grid-cols-1 sm:grid-cols-2 gap-3">
                            <input type="hidden" name="action" value="updateProfile" />
                            <input type="hidden" name="customerId" value="<%= custId %>" />

                            <div>
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Name</label>
                                <input type="text" name="name" required value="<%= escapeHtml(customer.getName()) %>"
                                       class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                            </div>
                            <div>
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Phone</label>
                                <input type="text" name="phone" value="<%= escapeHtml(customer.getPhone()) %>"
                                       class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                            </div>
                            <div>
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Email</label>
                                <input type="email" name="email" required value="<%= escapeHtml(customer.getEmail()) %>"
                                       class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                            </div>
                            <div>
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Age</label>
                                <input type="number" min="16" max="120" name="age" value="<%= customer.getAge() %>"
                                       class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                            </div>
                            <div>
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Id Number</label>
                                <input type="text" name="idNumber" value="<%= escapeHtml(customer.getIcNumber()) %>"
                                       class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                            </div>
                            <div>
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Gender</label>
                                <select name="gender"
                                        class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                    <option value="Male" <%= "Male".equalsIgnoreCase(genderVal) ? "selected" : "" %>>Male</option>
                                    <option value="Female" <%= "Female".equalsIgnoreCase(genderVal) ? "selected" : "" %>>Female</option>
                                </select>
                            </div>
                            <div class="sm:col-span-2">
                                <label class="text-xs font-semibold text-[#333333] block mb-1">Address</label>
                                <textarea name="address" rows="2"
                                          class="w-full px-3 py-2 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] resize-none"><%= escapeHtml(customer.getAddress()) %></textarea>
                            </div>
                        </form>
                    </div>

                    <!-- Right Card: Renewal History -->
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                        <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-4">
                            <i data-lucide="activity" class="w-3.5 h-3.5"></i> Renewal History
                        </h3>

                        <% if (cApps.isEmpty()) { %>
                            <p class="text-sm text-[#6B7280]">No renewals yet.</p>
                        <% } else { %>
                            <div class="space-y-2">
                                <% for (AdminAppSummary a : cApps) {
                                    String badgeCls = getStatusBadgeClass(a.getStatus());
                                %>
                                    <a href="<%= request.getContextPath() %>/admin/application-detail.jsp?id=<%= a.getRenewalId() %>"
                                       class="block p-3 bg-[#F5F6F8] rounded-xl hover:bg-[#ECEDEF]/80 transition-colors">
                                        <div class="flex items-center justify-between mb-1">
                                            <span class="font-mono text-xs text-[#333333] font-bold"><%= escapeHtml(a.getFormattedId()) %></span>
                                            <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold border <%= badgeCls %>">
                                                <%= escapeHtml(a.getStatus()) %>
                                            </span>
                                        </div>
                                        <div class="text-xs text-[#6B7280]">
                                            <%= escapeHtml(a.getPlateNumber()) %> &middot; <%= escapeHtml(a.getSubmittedDate()) %>
                                        </div>
                                        <% if (a.getInsuranceType() != null && !a.getInsuranceType().isEmpty() && a.getPricePerYear() > 0) { %>
                                            <div class="text-xs text-[#2878C7] font-semibold mt-0.5">
                                                <%= escapeHtml(a.getInsuranceType()) %> &mdash; RM <%= df.format(a.getPricePerYear()) %>
                                            </div>
                                        <% } %>
                                    </a>
                                <% } %>
                            </div>
                        <% } %>
                    </div>

                </div>
            </div>
        <% } %>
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

        function enableEditMode() {
            document.getElementById('viewModeActionWrap').classList.add('hidden');
            document.getElementById('editModeActionWrap').classList.remove('hidden');
            document.getElementById('profileViewGrid').classList.add('hidden');
            document.getElementById('updateCustomerProfileForm').classList.remove('hidden');
        }

        function cancelEditMode() {
            document.getElementById('editModeActionWrap').classList.add('hidden');
            document.getElementById('viewModeActionWrap').classList.remove('hidden');
            document.getElementById('updateCustomerProfileForm').classList.add('hidden');
            document.getElementById('profileViewGrid').classList.remove('hidden');
        }
    </script>
</body>
</html>