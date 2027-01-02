<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.util.regex.*" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminNotificationItem" %>
<%!
    public String escapeHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public int extractAdminRenId(String title, String message) {
        String combined = (title != null ? title : "") + " " + (message != null ? message : "");
        Matcher m = Pattern.compile("(?i)REN-0*(\\d+)").matcher(combined);
        if (m.find()) {
            try { return Integer.parseInt(m.group(1)); } catch (Exception ignored) {}
        }
        return 0;
    }
%>
<%
    // Admin session guard
    Object adminObj = session.getAttribute("employee") != null ? session.getAttribute("employee") : session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
        return;
    }

    String ctx = request.getContextPath();
    String flashError = (String) session.getAttribute("adminFlashError");
    session.removeAttribute("adminFlashError");

    AdminDAO adminDAO = new AdminDAO();
    List<AdminNotificationItem> mine = adminDAO.getAdminNotifications();

    int totalCount = mine.size();
    int unreadCount = 0;
    for (AdminNotificationItem n : mine) {
        if (!n.isRead()) unreadCount++;
    }

    String[] adminNotifTriggers = {
        "New renewal application submitted",
        "Customer uploaded documents",
        "Customer completed payment",
        "Policy expiring soon",
        "Urgent admin review required"
    };
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Notifications - EnsureDrive</title>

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

    <!-- Hidden Form for Mark as Read & Delete Actions -->
    <form id="notifActionForm" action="<%= ctx %>/AdminNotificationServlet" method="post" class="hidden">
        <input type="hidden" name="action" id="notifActionInput" value="" />
        <input type="hidden" name="ids" id="notifIdsInput" value="" />
    </form>

    <!-- Admin Sidebar -->
    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="notifications" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-5">

            <% if (flashError != null) { %>
                <div class="p-4 bg-red-50 border border-red-200 rounded-2xl flex items-center gap-3">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0"></i>
                    <p class="text-sm text-red-700 font-semibold"><%= escapeHtml(flashError) %></p>
                </div>
            <% } %>

            <!-- Header -->
            <div class="flex items-center justify-between flex-wrap gap-3">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Notifications</h1>
                    <p class="text-[#6B7280] text-sm mt-1">
                        <%= totalCount %> total &middot; <span class="font-semibold text-[#2878C7]"><%= unreadCount %> unread</span>
                    </p>
                </div>
                <% if (unreadCount > 0) { %>
                    <span class="px-3 py-1 bg-[#F5D001]/20 text-[#333333] text-xs font-bold rounded-full border border-[#F5D001]/40">
                        <%= unreadCount %> unread
                    </span>
                <% } %>
            </div>

            <!-- Trigger Info Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-4">
                <div class="text-xs font-bold text-[#6B7280] uppercase tracking-wider mb-2">You are notified when:</div>
                <div class="flex flex-wrap gap-2">
                    <% for (String trig : adminNotifTriggers) { %>
                        <span class="px-2.5 py-1 bg-[#F5F6F8] rounded-full text-xs text-[#333333] border border-[rgba(32,33,36,0.08)]">
                            <%= escapeHtml(trig) %>
                        </span>
                    <% } %>
                </div>
            </div>

            <!-- Bulk Selection Toolbar -->
            <% if (totalCount > 0) { %>
                <div class="flex items-center gap-3 flex-wrap bg-white/70 border border-white/60 rounded-2xl px-4 py-3 shadow-sm">
                    <label class="flex items-center gap-2 cursor-pointer select-none">
                        <input type="checkbox" id="selectAllNotifs" onchange="toggleSelectAll(this.checked)"
                               class="w-4 h-4 accent-[#F5D001] rounded cursor-pointer" />
                        <span id="selectAllLabel" class="text-sm font-semibold text-[#333333]">Select all</span>
                    </label>

                    <div id="bulkActionControls" class="hidden flex items-center gap-3 flex-wrap flex-1">
                        <div class="w-px h-4 bg-[rgba(32,33,36,0.15)]"></div>

                        <button type="button" onclick="handleBulkMarkRead()"
                                class="flex items-center gap-1.5 px-3 py-1.5 bg-blue-100 text-blue-700 font-semibold text-xs rounded-lg hover:bg-blue-200 border border-blue-200 transition-colors">
                            <i data-lucide="check-circle" class="w-[13px] h-[13px]"></i> Mark as Read
                        </button>

                        <button type="button" onclick="handleBulkDelete()"
                                class="flex items-center gap-1.5 px-3 py-1.5 bg-red-100 text-red-700 font-semibold text-xs rounded-lg hover:bg-red-200 border border-red-200 transition-colors">
                            <i data-lucide="x-circle" class="w-[13px] h-[13px]"></i>
                            <span>Delete (<span id="bulkDeleteCount">0</span>)</span>
                        </button>

                        <button type="button" onclick="clearSelection()"
                                class="text-xs text-[#6B7280] hover:text-[#333333] transition-colors ml-auto">
                            Clear
                        </button>
                    </div>
                </div>
            <% } %>

            <!-- Notification Cards List -->
            <div class="space-y-2">
                <% if (totalCount > 0) {
                    for (AdminNotificationItem n : mine) {
                        boolean isUnread = !n.isRead();
                        String type = n.getType();
                        String titleText = n.getTitle() != null ? n.getTitle() : "";
                        String msgText = n.getMessage() != null ? n.getMessage() : "";
                        String lowerCombined = (titleText + " " + msgText).toLowerCase();
                        int renId = extractAdminRenId(titleText, msgText);

                        String navUrl = null;
                        String navLabel = null;
                        String navBtnClass = "bg-[#202124] hover:bg-black text-white";
                        if (renId > 0) {
                            navUrl = ctx + "/admin/applications.jsp?id=" + renId;
                            if (lowerCombined.contains("payment")) {
                                navLabel = "Verify Payment (REN-" + String.format("%03d", renId) + ")";
                                navBtnClass = "bg-emerald-600 hover:bg-emerald-700 text-white";
                            } else {
                                navLabel = "Manage Application (REN-" + String.format("%03d", renId) + ")";
                                navBtnClass = "bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124]";
                            }
                        } else if (lowerCombined.contains("customer") && (lowerCombined.contains("register") || lowerCombined.contains("account") || lowerCombined.contains("new"))) {
                            navUrl = ctx + "/admin/dashboard.jsp";
                            navLabel = "Open Dashboard";
                        } else if (lowerCombined.contains("expir")) {
                            navUrl = ctx + "/admin/applications.jsp";
                            navLabel = "View Applications";
                        }

                        String borderClass = "border-blue-200";
                        String unreadBgClass = "bg-blue-50";
                        String iconBgClass = "bg-blue-100";

                        if ("warning".equals(type)) {
                            borderClass = "border-amber-200";
                            unreadBgClass = "bg-amber-50";
                            iconBgClass = "bg-amber-100";
                        } else if ("success".equals(type)) {
                            borderClass = "border-emerald-200";
                            unreadBgClass = "bg-emerald-50";
                            iconBgClass = "bg-emerald-100";
                        } else if ("error".equals(type)) {
                            borderClass = "border-red-200";
                            unreadBgClass = "bg-red-50";
                            iconBgClass = "bg-red-100";
                        }

                        String cardBgClass = isUnread ? unreadBgClass : "bg-white/50";
                %>
                    <div id="notifCard-<%= n.getId() %>"
                         data-default-border="<%= borderClass %>"
                         class="notif-card rounded-2xl border <%= borderClass %> <%= cardBgClass %> transition-all">
                        <div class="p-4 flex items-start gap-3">
                            <input type="checkbox"
                                   value="<%= n.getId() %>"
                                   data-unread="<%= isUnread ? "1" : "0" %>"
                                   onchange="handleRowCheckboxChange()"
                                   class="notif-checkbox w-4 h-4 accent-[#F5D001] rounded cursor-pointer mt-0.5 shrink-0" />

                            <div class="w-8 h-8 rounded-lg flex items-center justify-center shrink-0 <%= iconBgClass %>">
                                <% if ("warning".equals(type)) { %>
                                    <i data-lucide="alert-circle" class="w-4 h-4 text-amber-600"></i>
                                <% } else if ("success".equals(type)) { %>
                                    <i data-lucide="check-circle" class="w-4 h-4 text-emerald-600"></i>
                                <% } else if ("error".equals(type)) { %>
                                    <i data-lucide="x-circle" class="w-4 h-4 text-red-600"></i>
                                <% } else { %>
                                    <span class="text-blue-600 font-bold text-xs">&#8505;</span>
                                <% } %>
                            </div>

                            <div class="flex-1 min-w-0 <%= isUnread ? "cursor-pointer" : "" %>"
                                 <% if (isUnread) { %>onclick="submitNotifAction('markRead', '<%= n.getId() %>')"<% } %>>
                                <div class="flex items-center gap-2 flex-wrap">
                                    <span class="text-sm text-[#333333] <%= isUnread ? "font-bold" : "font-semibold" %>">
                                        <%= escapeHtml(titleText) %>
                                    </span>
                                    <% if (isUnread) { %>
                                        <span class="w-2 h-2 bg-[#2878C7] rounded-full shrink-0"></span>
                                    <% } else { %>
                                        <span class="px-2 py-0.5 bg-gray-100 text-gray-500 text-[10px] font-semibold rounded-full">
                                            Read
                                        </span>
                                    <% } %>
                                </div>
                                <p class="text-xs text-[#6B7280] mt-0.5"><%= escapeHtml(msgText) %></p>
                                <span class="text-[10px] text-[#6B7280]/60 mt-0.5 block"><%= escapeHtml(n.getTime()) %></span>

                                <% if (navUrl != null && navLabel != null) { %>
                                    <div class="mt-2.5">
                                        <a href="<%= escapeHtml(navUrl) %>" onclick="event.stopPropagation();"
                                           class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-bold transition-all shadow-sm <%= navBtnClass %>">
                                            <i data-lucide="arrow-right-circle" class="w-3.5 h-3.5"></i>
                                            <%= escapeHtml(navLabel) %>
                                        </a>
                                    </div>
                                <% } %>
                            </div>

                            <button type="button"
                                    onclick="submitNotifAction('delete', '<%= n.getId() %>')"
                                    title="Delete notification"
                                    class="p-1.5 text-[#6B7280] hover:text-red-500 hover:bg-red-50 rounded-lg transition-all shrink-0">
                                <i data-lucide="x-circle" class="w-3.5 h-3.5"></i>
                            </button>
                        </div>
                    </div>
                <%
                    }
                } else {
                %>
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-12 text-center">
                        <div class="w-14 h-14 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                            <i data-lucide="check-circle" class="w-6 h-6 text-emerald-600"></i>
                        </div>
                        <h3 class="font-poppins font-bold text-[#333333] mb-1">No notifications</h3>
                        <p class="text-sm text-[#6B7280]">You&apos;re all clear.</p>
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

        function submitNotifAction(action, idsCsv) {
            if (!idsCsv || idsCsv.trim() === "") return;
            document.getElementById('notifActionInput').value = action;
            document.getElementById('notifIdsInput').value = idsCsv;
            document.getElementById('notifActionForm').submit();
        }

        function handleRowCheckboxChange() {
            const checkboxes = Array.from(document.querySelectorAll('.notif-checkbox'));
            const checkedBoxes = checkboxes.filter(cb => cb.checked);
            const selectedCount = checkedBoxes.length;

            checkboxes.forEach(cb => {
                const card = document.getElementById('notifCard-' + cb.value);
                if (!card) return;
                const defaultBorder = card.getAttribute('data-default-border');
                if (cb.checked) {
                    card.classList.remove('border', defaultBorder);
                    card.classList.add('border-2', 'border-[#F5D001]', 'shadow-md', 'shadow-[#F5D001]/20');
                } else {
                    card.classList.remove('border-2', 'border-[#F5D001]', 'shadow-md', 'shadow-[#F5D001]/20');
                    card.classList.add('border', defaultBorder);
                }
            });

            const selectAllCb = document.getElementById('selectAllNotifs');
            const selectAllLabel = document.getElementById('selectAllLabel');
            const bulkControls = document.getElementById('bulkActionControls');
            const bulkDeleteCount = document.getElementById('bulkDeleteCount');

            if (selectAllCb) {
                selectAllCb.checked = (checkboxes.length > 0 && selectedCount === checkboxes.length);
            }
            if (selectAllLabel) {
                selectAllLabel.textContent = selectedCount > 0 ? (selectedCount + ' selected') : 'Select all';
            }
            if (bulkDeleteCount) {
                bulkDeleteCount.textContent = String(selectedCount);
            }
            if (bulkControls) {
                if (selectedCount > 0) bulkControls.classList.remove('hidden');
                else bulkControls.classList.add('hidden');
            }
        }

        function toggleSelectAll(checked) {
            document.querySelectorAll('.notif-checkbox').forEach(cb => {
                cb.checked = checked;
            });
            handleRowCheckboxChange();
        }

        function clearSelection() {
            toggleSelectAll(false);
        }

        function handleBulkMarkRead() {
            const unreadIds = Array.from(document.querySelectorAll('.notif-checkbox:checked'))
                .filter(cb => cb.getAttribute('data-unread') === '1')
                .map(cb => cb.value);

            if (unreadIds.length === 0) {
                clearSelection();
                return;
            }
            submitNotifAction('markRead', unreadIds.join(','));
        }

        function handleBulkDelete() {
            const selectedIds = Array.from(document.querySelectorAll('.notif-checkbox:checked'))
                .map(cb => cb.value);

            if (selectedIds.length === 0) return;
            submitNotifAction('delete', selectedIds.join(','));
        }
    </script>
</body>
</html>