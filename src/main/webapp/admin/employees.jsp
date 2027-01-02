<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminEmployee" %>
<%!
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

    AdminDAO adminDAO = new AdminDAO();
    List<AdminEmployee> employees = adminDAO.getAllEmployees();

    int totalEmployees = employees.size();
    int adminCount = 0;
    int activeCount = 0;
    for (AdminEmployee emp : employees) {
        if ("Admin".equalsIgnoreCase(emp.getRole())) adminCount++;
        if ("Active".equalsIgnoreCase(emp.getStatus())) activeCount++;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Employee Management - EnsureDrive</title>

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

    <!-- ══════════════════════════════════════════════════════════════════════ -->
    <!-- ADD EMPLOYEE MODAL                                                     -->
    <!-- ══════════════════════════════════════════════════════════════════════ -->
    <div id="addEmployeeModal" class="hidden fixed inset-0 z-50 bg-[#202124]/50 backdrop-blur-sm flex items-center justify-center p-4">
        <div class="bg-white rounded-2xl shadow-2xl w-full max-w-md p-6">
            <div class="flex items-center justify-between mb-5">
                <div>
                    <h2 class="font-bold text-lg text-[#333333]">Add Employee</h2>
                    <p class="text-xs text-[#6B7280] mt-0.5">Create a new staff account</p>
                </div>
                <button type="button" onclick="closeAddEmployeeModal()"
                        class="p-2 text-[#6B7280] hover:bg-[#ECEDEF] rounded-lg transition-colors">
                    <i data-lucide="x" class="w-[17px] h-[17px]"></i>
                </button>
            </div>

            <form action="<%= request.getContextPath() %>/AdminEmployeeServlet" method="post">
                <input type="hidden" name="action" value="addEmployee" />

                <div class="space-y-4">
                    <div>
                        <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                            Full Name <span class="text-red-500">*</span>
                        </label>
                        <input type="text" name="name" required placeholder="Employee full name"
                               class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                    </div>

                    <div>
                        <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                            Email Address <span class="text-red-500">*</span>
                        </label>
                        <input type="email" name="email" required placeholder="name@ensuredrive.my"
                               class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                    </div>

                    <div>
                        <label class="text-sm font-semibold text-[#333333] block mb-1.5">
                            Phone Number <span class="text-red-500">*</span>
                        </label>
                        <input type="text" name="phone" required placeholder="012-345 6789"
                               class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                    </div>

                    <div>
                        <label class="text-sm font-semibold text-[#333333] block mb-1.5">Role</label>
                        <select name="role"
                                class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                            <option value="Staff" selected>Staff</option>
                            <option value="Admin">Admin</option>
                        </select>
                    </div>
                </div>

                <div class="flex gap-3 mt-6">
                    <button type="button" onclick="closeAddEmployeeModal()"
                            class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] rounded-xl text-sm font-semibold hover:bg-[#E0E0E0] transition-colors">
                        Cancel
                    </button>
                    <button type="submit"
                            class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] rounded-xl text-sm font-bold hover:bg-[#E0BD00] transition-colors">
                        Create Account
                    </button>
                </div>
            </form>
        </div>
    </div>

    <!-- Admin Sidebar -->
    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="employees" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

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

            <!-- Header -->
            <div class="flex items-center justify-between gap-4 flex-wrap">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Employee Management</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Manage administrator and staff access</p>
                </div>
                <button type="button" onclick="openAddEmployeeModal()"
                        class="px-4 py-2.5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] rounded-xl text-sm font-bold transition-colors flex items-center gap-2">
                    <i data-lucide="users" class="w-[15px] h-[15px]"></i> Add Employee
                </button>
            </div>

            <!-- 3 KPI Stat Cards -->
            <div class="grid grid-cols-1 sm:grid-cols-3 gap-4">
                <!-- Total Employees -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Total Employees</span>
                        <div class="w-8 h-8 rounded-xl bg-blue-100 text-blue-700 flex items-center justify-center">
                            <i data-lucide="users" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= totalEmployees %></div>
                </div>

                <!-- Administrators -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Administrators</span>
                        <div class="w-8 h-8 rounded-xl bg-indigo-100 text-indigo-700 flex items-center justify-center">
                            <i data-lucide="shield" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= adminCount %></div>
                </div>

                <!-- Active Staff -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Active Staff</span>
                        <div class="w-8 h-8 rounded-xl bg-emerald-100 text-emerald-700 flex items-center justify-center">
                            <i data-lucide="check-circle" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div class="font-poppins text-2xl font-bold text-[#333333]"><%= activeCount %></div>
                </div>
            </div>

            <!-- Search & Employees Table Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm overflow-hidden">
                <!-- Search Bar -->
                <div class="p-4 border-b border-[rgba(32,33,36,0.08)]">
                    <div class="relative max-w-sm">
                        <i data-lucide="search" class="w-[15px] h-[15px] absolute left-3 top-1/2 -translate-y-1/2 text-[#6B7280]"></i>
                        <input type="text" id="empSearchInput" oninput="filterEmployeeRows()"
                               placeholder="Search employee name, email or ID"
                               class="w-full pl-9 pr-4 py-2.5 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                    </div>
                </div>

                <!-- Table -->
                <div class="overflow-x-auto">
                    <table class="w-full text-sm">
                        <thead>
                            <tr class="bg-[#F5F6F8] text-left text-xs uppercase tracking-wider text-[#6B7280]">
                                <th class="px-5 py-3">Employee</th>
                                <th class="px-5 py-3">Contact</th>
                                <th class="px-5 py-3">Role</th>
                                <th class="px-5 py-3">Status</th>
                                <th class="px-5 py-3 text-right">Account</th>
                            </tr>
                        </thead>
                        <tbody id="employeeTableBody" class="divide-y divide-[rgba(32,33,36,0.08)]">
                            <% for (AdminEmployee emp : employees) {
                                int empId = emp.getAdminId();
                                boolean isActive = "Active".equalsIgnoreCase(emp.getStatus());
                                String searchTokens = (emp.getName() + " " + emp.getEmail() + " " + emp.getFormattedId()).toLowerCase();
                            %>
                                <tr class="employee-row hover:bg-[#F5F6F8]/70" data-search="<%= escapeHtml(searchTokens) %>">
                                    <!-- Employee -->
                                    <td class="px-5 py-4">
                                        <div class="font-semibold text-[#333333]"><%= escapeHtml(emp.getName()) %></div>
                                        <div class="text-xs text-[#6B7280] mt-0.5 font-mono"><%= escapeHtml(emp.getFormattedId()) %></div>
                                    </td>

                                    <!-- Contact -->
                                    <td class="px-5 py-4">
                                        <div class="text-[#333333]"><%= escapeHtml(emp.getEmail()) %></div>
                                        <div class="text-xs text-[#6B7280] mt-0.5"><%= escapeHtml(emp.getPhone()) %></div>
                                    </td>

                                    <!-- Role Selector -->
                                    <td class="px-5 py-4">
                                        <form action="<%= request.getContextPath() %>/AdminEmployeeServlet" method="post" class="inline">
                                            <input type="hidden" name="action" value="updateRole" />
                                            <input type="hidden" name="adminId" value="<%= empId %>" />
                                            <select name="role" onchange="this.form.submit()"
                                                    class="bg-[#ECEDEF] text-[#333333] px-2.5 py-1.5 rounded-lg text-xs font-semibold border-0 cursor-pointer focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                                <option value="Admin" <%= "Admin".equalsIgnoreCase(emp.getRole()) ? "selected" : "" %>>Admin</option>
                                                <option value="Staff" <%= "Staff".equalsIgnoreCase(emp.getRole()) ? "selected" : "" %>>Staff</option>
                                            </select>
                                        </form>
                                    </td>

                                    <!-- Status Badge -->
                                    <td class="px-5 py-4">
                                        <span class="px-2.5 py-1 rounded-full text-xs font-semibold <%= isActive ? "bg-emerald-100 text-emerald-700" : "bg-gray-100 text-gray-600" %>">
                                            <%= escapeHtml(emp.getStatus()) %>
                                        </span>
                                    </td>

                                    <!-- Account Action -->
                                    <td class="px-5 py-4 text-right">
                                        <form action="<%= request.getContextPath() %>/AdminEmployeeServlet" method="post" class="inline">
                                            <input type="hidden" name="action" value="toggleStatus" />
                                            <input type="hidden" name="adminId" value="<%= empId %>" />
                                            <button type="submit"
                                                    class="text-xs font-semibold text-[#D9A700] hover:text-[#B88D00] hover:underline">
                                                <%= isActive ? "Deactivate" : "Activate" %>
                                            </button>
                                        </form>
                                    </td>
                                </tr>
                            <% } %>

                            <!-- Empty Search Row -->
                            <tr id="emptyEmployeeRow" class="hidden">
                                <td colspan="5" class="px-5 py-10 text-center text-sm text-[#6B7280]">
                                    No employee records match your search query.
                                </td>
                            </tr>
                        </tbody>
                    </table>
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

        // Add Employee Modal Controls
        function openAddEmployeeModal() {
            document.getElementById('addEmployeeModal').classList.remove('hidden');
        }
        function closeAddEmployeeModal() {
            document.getElementById('addEmployeeModal').classList.add('hidden');
        }

        // Penapis Carian Pekerja
        function filterEmployeeRows() {
            const query = document.getElementById('empSearchInput').value.toLowerCase().trim();
            let visibleCount = 0;

            document.querySelectorAll('.employee-row').forEach(function(row) {
                const tokens = row.getAttribute('data-search') || "";
                if (!query || tokens.indexOf(query) !== -1) {
                    row.classList.remove('hidden');
                    visibleCount++;
                } else {
                    row.classList.add('hidden');
                }
            });

            const emptyRow = document.getElementById('emptyEmployeeRow');
            if (emptyRow) {
                if (visibleCount === 0) emptyRow.classList.remove('hidden');
                else emptyRow.classList.add('hidden');
            }
        }
    </script>
</body>
</html>