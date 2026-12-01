<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    String activePage = request.getParameter("activePage") != null ? request.getParameter("activePage") : "dashboard";
    String sbUserName = session.getAttribute("userName") != null ? session.getAttribute("userName").toString() : "Customer";
    String sbUserEmail = session.getAttribute("userEmail") != null ? session.getAttribute("userEmail").toString() : "";
    String sbInitial = !sbUserName.isEmpty() ? sbUserName.substring(0, 1).toUpperCase() : "C";
    int sbUnread = request.getAttribute("unreadCount") != null ? (Integer) request.getAttribute("unreadCount") : 0;
%>
<!-- Desktop Sidebar -->
<aside id="desktopSidebar" class="hidden md:flex h-screen bg-[#202124] flex-col transition-all duration-300 shrink-0 w-60 select-none" style="font-family: 'Poppins',sans-serif;">
    <!-- Brand & Toggle Header -->
    <div id="sbHeaderBox" class="flex items-center justify-between gap-2 px-3 py-4 border-b border-white/[0.08]">
        <a href="${pageContext.request.contextPath}/customer/dashboard.jsp" class="sidebar-label flex items-center gap-3 overflow-hidden min-w-0">
            <svg width="36" height="36" viewBox="0 0 40 40" fill="none" class="shrink-0">
                <rect width="40" height="40" rx="11" fill="#F5D001" />
                <path d="M4 28 L4 22 Q4 20 6.5 20 L10 20 L13.5 14.5 Q15 12.5 18 12.5 L24 12.5 Q27 12.5 28.5 14.5 L31 20 L35 20 Q37 20 37 22 L37 28 Z" fill="#202124" />
                <path d="M15.5 20 L17.5 14 L25 14 L28 20 Z" fill="#FFF3A3" opacity="0.85" />
                <circle cx="29.5" cy="28" r="5.5" fill="#202124" />
                <circle cx="29.5" cy="28" r="2.8" fill="#F5D001" />
                <circle cx="29.5" cy="28" r="1.1" fill="#202124" />
                <circle cx="11.5" cy="28" r="5.5" fill="#202124" />
                <circle cx="11.5" cy="28" r="2.8" fill="#F5D001" />
                <circle cx="11.5" cy="28" r="1.1" fill="#202124" />
                <ellipse cx="36.2" cy="22.5" rx="1.8" ry="2.2" fill="#2878C7" />
                <ellipse cx="36.2" cy="22.5" rx="0.8" ry="1" fill="#fff" opacity="0.7" />
                <line x1="3.5" y1="21.5" x2="0" y2="21.5" stroke="#2878C7" stroke-width="2.2" stroke-linecap="round" />
                <line x1="3.5" y1="24.5" x2="0.5" y2="24.5" stroke="#2878C7" stroke-width="1.5" stroke-linecap="round" opacity="0.65" />
                <line x1="4.5" y1="18.5" x2="2.5" y2="18.5" stroke="#2878C7" stroke-width="1" stroke-linecap="round" opacity="0.4" />
                <text x="19.5" y="24.5" text-anchor="middle" font-family="Arial,sans-serif" font-weight="900" font-size="7.5" fill="#F5D001" opacity="0.55">E</text>
            </svg>
            <div class="truncate">
                <div class="font-extrabold text-[15px] text-[#F5F6F8] leading-none">
                    Ensure<span class="text-[#2878C7]">Drive</span>
                </div>
                <div class="font-semibold text-[8.5px] text-white/50 tracking-[0.09em] uppercase mt-1">
                    Renew with Confidence
                </div>
            </div>
        </a>

        <button type="button" id="sbToggleBtn" onclick="toggleDesktopSidebar()" title="Minimize / Expand Sidebar" aria-label="Toggle navigation"
                class="shrink-0 w-9 h-9 rounded-xl flex items-center justify-center text-white/70 hover:text-white hover:bg-white/10 transition-colors">
            <span id="sbIconClose"><i data-lucide="panel-left-close" class="w-4 h-4"></i></span>
            <span id="sbIconOpen" class="hidden text-[#F5D001]"><i data-lucide="panel-left-open" class="w-5 h-5"></i></span>
        </button>
    </div>

    <div class="sidebar-label mx-4 mt-4 mb-2 px-3 py-1.5 bg-white/5 rounded-lg">
        <span class="text-[10px] uppercase tracking-widest text-[#2878C7] font-semibold">Customer Portal</span>
    </div>

    <!-- Navigation Links -->
    <nav class="flex-1 px-2 py-3 space-y-1 overflow-y-auto">
        <a href="${pageContext.request.contextPath}/customer/dashboard.jsp" title="Dashboard"
           class="sb-nav-item w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all <%= "dashboard".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-white/70 hover:text-white hover:bg-white/[0.08]" %>">
            <i data-lucide="layout-dashboard" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label flex-1 text-left truncate">Dashboard</span>
        </a>
        <a href="${pageContext.request.contextPath}/customer/profile.jsp" title="My Profile"
           class="sb-nav-item w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all <%= "profile".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-white/70 hover:text-white hover:bg-white/[0.08]" %>">
            <i data-lucide="user" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label flex-1 text-left truncate">My Profile</span>
        </a>
        <a href="${pageContext.request.contextPath}/customer/vehicles.jsp" title="My Vehicles"
           class="sb-nav-item w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all <%= "vehicles".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-white/70 hover:text-white hover:bg-white/[0.08]" %>">
            <i data-lucide="car" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label flex-1 text-left truncate">My Vehicles</span>
        </a>
        <a href="${pageContext.request.contextPath}/customer/renewal.jsp" title="Apply Renewal"
           class="sb-nav-item w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all <%= "renewal".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-white/70 hover:text-white hover:bg-white/[0.08]" %>">
            <i data-lucide="file-text" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label flex-1 text-left truncate">Apply Renewal</span>
        </a>
        <a href="${pageContext.request.contextPath}/customer/tracker.jsp" title="Track Status"
           class="sb-nav-item w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all <%= "tracker".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-white/70 hover:text-white hover:bg-white/[0.08]" %>">
            <i data-lucide="activity" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label flex-1 text-left truncate">Track Status</span>
        </a>
        <a href="${pageContext.request.contextPath}/customer/notifications.jsp" title="Notifications"
           class="sb-nav-item relative w-full flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium transition-all <%= "notifications".equals(activePage) ? "bg-[#F5D001] text-[#202124] font-bold" : "text-white/70 hover:text-white hover:bg-white/[0.08]" %>">
            <i data-lucide="bell" class="w-[18px] h-[18px] shrink-0"></i>
            <span class="sidebar-label flex-1 text-left truncate">Notifications</span>
            <% if (sbUnread > 0) { %>
                <span class="sidebar-label w-5 h-5 bg-[#2878C7] text-white rounded-full text-[10px] font-bold flex items-center justify-center"><%= sbUnread %></span>
            <% } %>
        </a>
    </nav>

    <!-- User Footer & Logout Button (With Confirmation) -->
    <div class="border-t border-white/[0.08] p-2.5">
        <div id="sbFooterRow" class="flex items-center gap-2.5">
            <div title="<%= sbUserName %>" class="w-9 h-9 bg-[#F5D001] rounded-full flex items-center justify-center text-[#202124] font-bold text-sm shrink-0">
                <%= sbInitial %>
            </div>
            <div class="sidebar-label flex-1 min-w-0">
                <div class="text-white text-xs font-semibold truncate"><%= sbUserName %></div>
                <div class="text-white/40 text-[10px] truncate"><%= sbUserEmail %></div>
            </div>
            <button type="button" onclick="openCustomerLogoutModal()" title="Sign Out" aria-label="Sign Out"
                    class="w-9 h-9 rounded-xl flex items-center justify-center bg-red-500/15 text-red-400 hover:bg-red-500 hover:text-white transition-colors shrink-0">
                <i data-lucide="log-out" class="w-4 h-4"></i>
            </button>
        </div>
    </div>
</aside>

<!-- Mobile Drawer Sidebar -->
<div id="mobileNavDrawer" class="hidden fixed inset-0 z-50 md:hidden">
    <button type="button" aria-label="Close navigation" onclick="closeMobileNav()" class="absolute inset-0 bg-[#202124]/55 backdrop-blur-sm"></button>
    <div class="relative w-60 h-screen bg-[#202124] flex flex-col shadow-2xl" style="font-family: 'Poppins',sans-serif;">
        <div class="flex items-center justify-between px-3 py-4 border-b border-white/[0.08]">
            <div class="flex items-center gap-3">
                <div class="w-8 h-8 bg-[#F5D001] rounded-lg flex items-center justify-center font-extrabold text-[#202124]">E</div>
                <span class="font-extrabold text-sm text-white">Ensure<span class="text-[#2878C7]">Drive</span></span>
            </div>
            <button type="button" onclick="closeMobileNav()" class="text-white/60 hover:text-white"><i data-lucide="x" class="w-4 h-4"></i></button>
        </div>
        <nav class="flex-1 px-2 py-3 space-y-1">
            <a href="${pageContext.request.contextPath}/customer/dashboard.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium <%= "dashboard".equals(activePage) ? "bg-[#F5D001] text-[#202124]" : "text-white/70" %>"><i data-lucide="layout-dashboard" class="w-4 h-4"></i>Dashboard</a>
            <a href="${pageContext.request.contextPath}/customer/profile.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium <%= "profile".equals(activePage) ? "bg-[#F5D001] text-[#202124]" : "text-white/70" %>"><i data-lucide="user" class="w-4 h-4"></i>My Profile</a>
            <a href="${pageContext.request.contextPath}/customer/vehicles.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium <%= "vehicles".equals(activePage) ? "bg-[#F5D001] text-[#202124]" : "text-white/70" %>"><i data-lucide="car" class="w-4 h-4"></i>My Vehicles</a>
            <a href="${pageContext.request.contextPath}/customer/renewal.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium <%= "renewal".equals(activePage) ? "bg-[#F5D001] text-[#202124]" : "text-white/70" %>"><i data-lucide="file-text" class="w-4 h-4"></i>Apply Renewal</a>
            <a href="${pageContext.request.contextPath}/customer/tracker.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium <%= "tracker".equals(activePage) ? "bg-[#F5D001] text-[#202124]" : "text-white/70" %>"><i data-lucide="activity" class="w-4 h-4"></i>Track Status</a>
            <a href="${pageContext.request.contextPath}/customer/notifications.jsp" class="flex items-center gap-3 px-3 py-2.5 rounded-xl text-sm font-medium <%= "notifications".equals(activePage) ? "bg-[#F5D001] text-[#202124]" : "text-white/70" %>"><i data-lucide="bell" class="w-4 h-4"></i>Notifications</a>
        </nav>
        <div class="border-t border-white/[0.08] p-3">
            <button type="button" onclick="if(typeof closeMobileNav === 'function') closeMobileNav(); openCustomerLogoutModal();"
                    class="w-full flex items-center gap-2 text-xs text-red-400 font-semibold px-2 py-1.5 hover:bg-red-500/10 rounded-lg transition-colors">
                <i data-lucide="log-out" class="w-4 h-4"></i> Sign Out
            </button>
        </div>
    </div>
</div>

<!-- Customer Logout Confirmation Modal -->
<div id="customerLogoutModal"
     onclick="if(event.target === this) closeCustomerLogoutModal();"
     class="hidden fixed inset-0 z-[100] flex items-center justify-center bg-black/45 backdrop-blur-sm p-4">
    <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-[rgba(32,33,36,0.08)]">
        <div class="flex items-center gap-3 mb-3">
            <div class="w-10 h-10 rounded-xl bg-red-100 text-red-600 flex items-center justify-center shrink-0">
                <i data-lucide="log-out" class="w-5 h-5"></i>
            </div>
            <div>
                <h3 class="font-poppins font-bold text-[#333333] text-base leading-tight">Sign Out?</h3>
                <p class="text-xs text-[#6B7280] mt-0.5">EnsureDrive Customer Portal</p>
            </div>
        </div>
        <p class="text-sm text-[#6B7280] mb-5">
            Are you sure you want to sign out of your account?
        </p>
        <div class="flex gap-3">
            <button type="button" onclick="closeCustomerLogoutModal()"
                    class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0] transition-colors">
                Cancel
            </button>
            <a href="${pageContext.request.contextPath}/LogoutServlet"
               class="flex-1 text-center py-2.5 bg-red-600 text-white font-bold rounded-xl text-sm hover:bg-red-700 transition-colors">
                Yes, Sign Out
            </a>
        </div>
    </div>
</div>

<script>
    function openCustomerLogoutModal() {
        var modal = document.getElementById('customerLogoutModal');
        if (modal) {
            modal.classList.remove('hidden');
            if (typeof lucide !== 'undefined') lucide.createIcons();
        }
    }

    function closeCustomerLogoutModal() {
        var modal = document.getElementById('customerLogoutModal');
        if (modal) modal.classList.add('hidden');
    }

    document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
            closeCustomerLogoutModal();
        }
    });

    (function() {
        var sb = document.getElementById('desktopSidebar');
        if (!sb) return;

        function syncCustomerSidebarLayout() {
            var isMini = sb.classList.contains('w-16');
            var headerBox = document.getElementById('sbHeaderBox');
            var toggleBtn = document.getElementById('sbToggleBtn');
            var footerRow = document.getElementById('sbFooterRow');
            var navItems = sb.querySelectorAll('.sb-nav-item');

            if (isMini) {
                if (headerBox) { headerBox.classList.remove('justify-between'); headerBox.classList.add('justify-center'); }
                if (toggleBtn) { toggleBtn.classList.add('bg-white/10'); }
                if (footerRow) { footerRow.classList.add('flex-col', 'justify-center'); }
                navItems.forEach(function(a) { a.classList.add('justify-center'); });
                try { localStorage.setItem('ed_cust_sb_mini', '1'); } catch (e) {}
            } else {
                if (headerBox) { headerBox.classList.add('justify-between'); headerBox.classList.remove('justify-center'); }
                if (toggleBtn) { toggleBtn.classList.remove('bg-white/10'); }
                if (footerRow) { footerRow.classList.remove('flex-col', 'justify-center'); }
                navItems.forEach(function(a) { a.classList.remove('justify-center'); });
                try { localStorage.setItem('ed_cust_sb_mini', '0'); } catch (e) {}
            }
        }

        try {
            if (localStorage.getItem('ed_cust_sb_mini') === '1' && sb.classList.contains('w-60')) {
                sb.classList.remove('w-60');
                sb.classList.add('w-16');
                sb.querySelectorAll('.sidebar-label').forEach(function(el) { el.classList.add('hidden'); });
                var icClose = document.getElementById('sbIconClose');
                var icOpen = document.getElementById('sbIconOpen');
                if (icClose) icClose.classList.add('hidden');
                if (icOpen) icOpen.classList.remove('hidden');
            }
        } catch (e) {}

        syncCustomerSidebarLayout();
        var observer = new MutationObserver(syncCustomerSidebarLayout);
        observer.observe(sb, { attributes: true, attributeFilter: ['class'] });
    })();
</script>