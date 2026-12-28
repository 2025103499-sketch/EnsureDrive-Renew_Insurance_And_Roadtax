<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    String activePage = request.getParameter("activePage");
    if (activePage == null) activePage = "";
    String ctx = request.getContextPath();
%>

<!-- Desktop Sidebar -->
<aside id="desktopSidebar" class="hidden lg:flex flex-col w-60 bg-[#202124] text-white shrink-0 transition-all duration-200 select-none">
    <!-- Brand Header -->
    <div id="adminSbHeader" class="h-16 px-3 flex items-center justify-between border-b border-white/10">
        <a href="<%= ctx %>/admin/dashboard.jsp" class="sidebar-label flex items-center gap-2.5 min-w-0">
            <div class="w-9 h-9 rounded-xl bg-[#F5D001] text-[#202124] flex items-center justify-center font-poppins font-extrabold text-base shrink-0">
                ED
            </div>
            <div class="truncate">
                <div class="font-poppins font-bold text-sm text-white leading-tight">EnsureDrive</div>
                <div class="text-[10px] text-[#F5D001] font-semibold uppercase tracking-wider">Admin Portal</div>
            </div>
        </a>

        <button type="button" id="adminSbToggleBtn" onclick="toggleDesktopSidebar()" title="Minimize / Expand Sidebar"
                class="shrink-0 w-9 h-9 rounded-xl flex items-center justify-center text-gray-300 hover:text-white hover:bg-white/10 transition-colors">
            <span id="sbIconClose"><i data-lucide="panel-left-close" class="w-4 h-4"></i></span>
            <span id="sbIconOpen" class="hidden text-[#F5D001]"><i data-lucide="panel-left-open" class="w-5 h-5"></i></span>
        </button>
    </div>

    <!-- Navigation Links -->
    <nav class="flex-1 px-2.5 py-4 space-y-1 overflow-y-auto text-sm">
        <a href="<%= ctx %>/admin/dashboard.jsp" title="Dashboard"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "dashboard".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="layout-dashboard" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Dashboard</span>
        </a>

        <a href="<%= ctx %>/admin/applications.jsp" title="Applications"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "applications".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="file-check-2" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Applications</span>
        </a>

        <a href="<%= ctx %>/admin/customers.jsp" title="Customers"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "customers".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="user-check" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Customers</span>
        </a>

        <a href="<%= ctx %>/admin/finance.jsp" title="Finance & Audit"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "finance".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="bar-chart-3" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Finance &amp; Audit</span>
        </a>

        <a href="<%= ctx %>/admin/employees.jsp" title="Employees"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "employees".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="users" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Employees</span>
        </a>

        <a href="<%= ctx %>/admin/notification.jsp" title="Notifications"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "notifications".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="bell" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Notifications</span>
        </a>

        <a href="<%= ctx %>/api-console.jsp" title="Web API Console"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "api-console".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="terminal" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Web API Console</span>
        </a>

        <a href="<%= ctx %>/admin/profile.jsp" title="Profile"
           class="admin-nav-item flex items-center gap-3 px-3 py-2.5 rounded-xl font-medium transition-colors <%= "profile".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10 hover:text-white" %>">
            <i data-lucide="user-cog" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Profile</span>
        </a>
    </nav>

    <!-- Logout Footer (With Confirmation) -->
    <div class="p-2.5 border-t border-white/10">
        <button type="button" onclick="openAdminLogoutModal()" title="Sign Out"
                class="admin-nav-item w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium bg-red-500/15 text-red-400 hover:bg-red-500 hover:text-white transition-colors">
            <i data-lucide="log-out" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label truncate">Sign Out</span>
        </button>
    </div>
</aside>

<!-- Mobile Navigation Drawer -->
<div id="mobileNavDrawer" class="hidden fixed inset-0 z-50 lg:hidden">
    <div class="fixed inset-0 bg-black/50 backdrop-blur-sm" onclick="closeMobileNav()"></div>
    <div class="relative w-64 max-w-[80vw] h-full bg-[#202124] text-white flex flex-col z-10">
        <div class="h-16 px-4 flex items-center justify-between border-b border-white/10">
            <div class="flex items-center gap-2.5">
                <div class="w-8 h-8 rounded-xl bg-[#F5D001] text-[#202124] flex items-center justify-center font-poppins font-extrabold text-sm">
                    ED
                </div>
                <span class="font-poppins font-bold text-sm text-white">EnsureDrive Admin</span>
            </div>
            <button type="button" onclick="closeMobileNav()" class="p-1.5 text-gray-400 hover:text-white rounded-lg">
                <i data-lucide="x" class="w-4 h-4"></i>
            </button>
        </div>

        <nav class="flex-1 px-3 py-4 space-y-1 overflow-y-auto text-sm">
            <a href="<%= ctx %>/admin/dashboard.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "dashboard".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="layout-dashboard" class="w-4 h-4"></i> Dashboard
            </a>
            <a href="<%= ctx %>/admin/applications.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "applications".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="file-check-2" class="w-4 h-4"></i> Applications
            </a>
            <a href="<%= ctx %>/admin/customers.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "customers".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="user-check" class="w-4 h-4"></i> Customers
            </a>
            <a href="<%= ctx %>/admin/finance.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "finance".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="bar-chart-3" class="w-4 h-4"></i> Finance &amp; Audit
            </a>
            <a href="<%= ctx %>/admin/employees.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "employees".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="users" class="w-4 h-4"></i> Employees
            </a>
            <a href="<%= ctx %>/admin/notification.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "notifications".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="bell" class="w-4 h-4"></i> Notifications
            </a>
            <a href="<%= ctx %>/api-console.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "api-console".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="terminal" class="w-4 h-4"></i> Web API Console
            </a>
            <a href="<%= ctx %>/admin/profile.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl <%= "profile".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-gray-300 hover:bg-white/10" %>">
                <i data-lucide="user-cog" class="w-4 h-4"></i> Profile
            </a>
        </nav>

        <div class="p-3 border-t border-white/10">
            <button type="button" onclick="if(typeof closeMobileNav === 'function') closeMobileNav(); openAdminLogoutModal();"
                    class="w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium text-red-400 hover:bg-red-500/10 transition-colors">
                <i data-lucide="log-out" class="w-4 h-4"></i> Sign Out
            </button>
        </div>
    </div>
</div>

<!-- Admin Logout Confirmation Modal -->
<div id="adminLogoutModal"
     onclick="if(event.target === this) closeAdminLogoutModal();"
     class="hidden fixed inset-0 z-[100] flex items-center justify-center bg-black/45 backdrop-blur-sm p-4">
    <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-[rgba(32,33,36,0.08)]">
        <div class="flex items-center gap-3 mb-3">
            <div class="w-10 h-10 rounded-xl bg-red-100 text-red-600 flex items-center justify-center shrink-0">
                <i data-lucide="log-out" class="w-5 h-5"></i>
            </div>
            <div>
                <h3 class="font-poppins font-bold text-[#333333] text-base leading-tight">Sign Out?</h3>
                <p class="text-xs text-[#6B7280] mt-0.5">EnsureDrive Admin Portal</p>
            </div>
        </div>
        <p class="text-sm text-[#6B7280] mb-5">
            Are you sure you want to sign out from the administrator console?
        </p>
        <div class="flex gap-3">
            <button type="button" onclick="closeAdminLogoutModal()"
                    class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0] transition-colors">
                Cancel
            </button>
            <a href="<%= ctx %>/LogoutServlet"
               class="flex-1 text-center py-2.5 bg-red-600 text-white font-bold rounded-xl text-sm hover:bg-red-700 transition-colors">
                Yes, Sign Out
            </a>
        </div>
    </div>
</div>

<script>
    function openAdminLogoutModal() {
        var modal = document.getElementById('adminLogoutModal');
        if (modal) {
            modal.classList.remove('hidden');
            if (typeof lucide !== 'undefined') lucide.createIcons();
        }
    }

    function closeAdminLogoutModal() {
        var modal = document.getElementById('adminLogoutModal');
        if (modal) modal.classList.add('hidden');
    }

    document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
            closeAdminLogoutModal();
        }
    });

    (function() {
        var sb = document.getElementById('desktopSidebar');
        if (!sb) return;

        function syncAdminSidebarLayout() {
            var isMini = sb.classList.contains('w-16');
            var headerBox = document.getElementById('adminSbHeader');
            var toggleBtn = document.getElementById('adminSbToggleBtn');
            var navItems = sb.querySelectorAll('.admin-nav-item');

            if (isMini) {
                if (headerBox) { headerBox.classList.remove('justify-between'); headerBox.classList.add('justify-center'); }
                if (toggleBtn) { toggleBtn.classList.add('bg-white/10'); }
                navItems.forEach(function(a) { a.classList.add('justify-center'); });
                try { localStorage.setItem('ed_admin_sb_mini', '1'); } catch (e) {}
            } else {
                if (headerBox) { headerBox.classList.add('justify-between'); headerBox.classList.remove('justify-center'); }
                if (toggleBtn) { toggleBtn.classList.remove('bg-white/10'); }
                navItems.forEach(function(a) { a.classList.remove('justify-center'); });
                try { localStorage.setItem('ed_admin_sb_mini', '0'); } catch (e) {}
            }
        }

        try {
            if (localStorage.getItem('ed_admin_sb_mini') === '1' && sb.classList.contains('w-60')) {
                sb.classList.remove('w-60');
                sb.classList.add('w-16');
                sb.querySelectorAll('.sidebar-label').forEach(function(el) { el.classList.add('hidden'); });
                var icClose = document.getElementById('sbIconClose');
                var icOpen = document.getElementById('sbIconOpen');
                if (icClose) icClose.classList.add('hidden');
                if (icOpen) icOpen.classList.remove('hidden');
            }
        } catch (e) {}

        syncAdminSidebarLayout();
        var observer = new MutationObserver(syncAdminSidebarLayout);
        observer.observe(sb, { attributes: true, attributeFilter: ['class'] });
    })();
</script>