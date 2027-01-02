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

    List<Notification> mine = new ArrayList<>();
    try {
        NotificationDAO notifDAO = new NotificationDAO();
        mine = notifDAO.getCustomerNotifications(customer.getCustomerId());
    } catch (Exception e) {
        e.printStackTrace();
    }

    int unreadCount = 0;
    for (Notification n : mine) {
        if (!n.isRead()) unreadCount++;
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Notifications - EnsureDrive</title>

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

    <!-- Hidden Form for Bulk & Single Actions -->
    <form id="notifActionForm" action="${pageContext.request.contextPath}/NotificationServlet" method="post" class="hidden">
        <input type="hidden" name="action" id="notifFormAction" value="" />
        <input type="hidden" name="ids" id="notifFormIds" value="" />
        <input type="hidden" name="renewalId" id="notifFormRenewalId" value="" />
    </form>

    <!-- Sidebar -->
    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="notifications" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-5">

            <!-- Header -->
            <div class="flex items-center justify-between flex-wrap gap-3">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Notifications</h1>
                    <p class="text-[#6B7280] text-sm mt-1">
                        <span id="totalNotifCount"><%= mine.size() %></span> total &middot;
                        <span class="font-semibold text-[#2878C7]"><span id="unreadSubtitleCount"><%= unreadCount %></span> unread</span>
                    </p>
                </div>
                <% if (unreadCount > 0) { %>
                    <span id="unreadHeaderPill" class="px-3 py-1 bg-[#F5D001]/20 text-[#333333] text-xs font-bold rounded-full border border-[#F5D001]/40">
                        <span id="unreadPillCount"><%= unreadCount %></span> unread
                    </span>
                <% } %>
            </div>

            <!-- Bulk Actions Toolbar -->
            <% if (!mine.isEmpty()) { %>
                <div class="flex items-center gap-3 flex-wrap bg-white/70 border border-white/60 rounded-2xl px-4 py-3 shadow-sm">
                    <label class="flex items-center gap-2 cursor-pointer select-none">
                        <input type="checkbox" id="selectAllCheckbox" onchange="toggleSelectAll(this.checked)"
                               class="w-4 h-4 accent-[#F5D001] rounded" />
                        <span id="selectAllLabel" class="text-sm font-semibold text-[#333333]">Select all</span>
                    </label>

                    <div id="bulkActionButtons" class="hidden flex items-center gap-3 flex-wrap flex-1">
                        <div class="w-px h-4 bg-[rgba(32,33,36,0.15)]"></div>
                        <button type="button" onclick="submitBulkAction('markRead')"
                                class="flex items-center gap-1.5 px-3 py-1.5 bg-blue-100 text-blue-700 font-semibold text-xs rounded-lg hover:bg-blue-200 transition-all border border-blue-200">
                            <i data-lucide="check-circle" class="w-3.5 h-3.5"></i> Mark as Read
                        </button>
                        <button type="button" onclick="submitBulkAction('delete')"
                                class="flex items-center gap-1.5 px-3 py-1.5 bg-red-100 text-red-700 font-semibold text-xs rounded-lg hover:bg-red-200 transition-all border border-red-200">
                            <i data-lucide="x-circle" class="w-3.5 h-3.5"></i> Delete (<span id="deleteSelectedCount">0</span>)
                        </button>
                        <button type="button" onclick="clearSelection()"
                                class="text-xs text-[#6B7280] hover:text-[#333333] transition-colors ml-auto">
                            Clear selection
                        </button>
                    </div>
                </div>
            <% } %>

            <!-- Notification List -->
            <div class="space-y-2">
                <% for (Notification n : mine) {
                    int nid = n.getNotificationId();
                    String type = n.getType();
                    boolean isUnread = !n.isRead();
                    boolean isPayment = n.isHasPaymentLink();

                    String borderColor = "border-blue-200";
                    String unreadBg    = "bg-blue-50";
                    String iconBg      = "bg-blue-100";
                    String iconName    = "bell";
                    String iconColor   = "text-blue-600";

                    if ("warning".equals(type)) {
                        borderColor = "border-amber-200";
                        unreadBg    = "bg-amber-50";
                        iconBg      = "bg-amber-100";
                        iconName    = "alert-circle";
                        iconColor   = "text-amber-600";
                    } else if ("success".equals(type)) {
                        borderColor = "border-emerald-200";
                        unreadBg    = "bg-emerald-50";
                        iconBg      = "bg-emerald-100";
                        iconName    = "check-circle";
                        iconColor   = "text-emerald-600";
                    } else if ("error".equals(type)) {
                        borderColor = "border-red-200";
                        unreadBg    = "bg-red-50";
                        iconBg      = "bg-red-100";
                        iconName    = "x-circle";
                        iconColor   = "text-red-600";
                    }

                    String outerBorder = isPayment
                        ? "border-emerald-300 shadow-md shadow-emerald-100"
                        : ("border " + borderColor);
                    String bgClass = isUnread ? unreadBg : "bg-white/50";
                %>
                    <div id="notifCard_<%= nid %>"
                         data-id="<%= nid %>"
                         data-unread="<%= isUnread %>"
                         data-payment="<%= isPayment %>"
                         data-border-color="<%= borderColor %>"
                         class="notif-card rounded-2xl border-2 transition-all <%= outerBorder %> <%= bgClass %>">

                        <div class="p-4 flex items-start gap-3">
                            <!-- Checkbox -->
                            <div class="mt-0.5 shrink-0">
                                <input type="checkbox" value="<%= nid %>" onchange="handleRowCheckboxChange()"
                                       class="notif-checkbox w-4 h-4 accent-[#F5D001] rounded cursor-pointer" />
                            </div>

                            <!-- Icon -->
                            <div class="w-8 h-8 rounded-lg flex items-center justify-center shrink-0 <%= iconBg %>">
                                <i data-lucide="<%= iconName %>" class="w-4 h-4 <%= iconColor %>"></i>
                            </div>

                            <!-- Clickable Content -->
                            <div class="flex-1 min-w-0 cursor-pointer" onclick="handleExpandNotif(<%= nid %>)">
                                <div class="flex items-center gap-2 flex-wrap">
                                    <span id="notifTitle_<%= nid %>" class="text-sm text-[#333333] <%= isUnread ? "font-bold" : "font-semibold" %>">
                                        <%= n.getTitle() %>
                                    </span>
                                    <% if (isUnread) { %>
                                        <span id="unreadDot_<%= nid %>" class="w-2 h-2 bg-[#2878C7] rounded-full shrink-0"></span>
                                    <% } %>
                                    <% if (isPayment) { %>
                                        <span class="px-2 py-0.5 bg-emerald-100 text-emerald-700 text-[10px] font-bold rounded-full border border-emerald-200">
                                            ACTION REQUIRED
                                        </span>
                                    <% } %>
                                    <span id="readBadge_<%= nid %>" class="<%= isUnread ? "hidden" : "" %> px-2 py-0.5 bg-gray-100 text-gray-500 text-[10px] font-semibold rounded-full">
                                        Read
                                    </span>
                                </div>
                                <p id="collapsedMsg_<%= nid %>" class="text-xs text-[#6B7280] mt-0.5 truncate">
                                    <%= n.getMessage() %>
                                </p>
                                <span class="text-[10px] text-[#6B7280]/60 mt-0.5 block"><%= n.getTime() %></span>
                            </div>

                            <!-- Single Delete Button -->
                            <button type="button" onclick="deleteSingleNotif(event, <%= nid %>)"
                                    class="p-1.5 text-[#6B7280] hover:text-red-500 hover:bg-red-50 rounded-lg transition-all shrink-0"
                                    title="Delete notification">
                                <i data-lucide="x-circle" class="w-3.5 h-3.5"></i>
                            </button>
                        </div>

                        <!-- Expanded Content Panel -->
                        <div id="expandedPanel_<%= nid %>" class="hidden px-4 pb-4 border-t <%= borderColor %> mt-0 pt-3">
                            <p class="text-sm text-[#333333] leading-relaxed mb-3"><%= n.getMessage() %></p>

                            <% if (n.getVehicleRegNumber() != null && !n.getVehicleRegNumber().isEmpty()) { %>
                                <div class="flex items-center gap-2 mb-3 px-3 py-2 bg-[#F5F6F8] rounded-xl border border-[rgba(32,33,36,0.1)] text-sm">
                                    <i data-lucide="car" class="w-3.5 h-3.5 text-[#333333]"></i>
                                    <span class="text-[#6B7280] text-xs font-medium">Vehicle:</span>
                                    <span class="font-bold text-[#333333] text-xs font-mono"><%= n.getVehicleRegNumber() %></span>
                                </div>
                            <% } %>

                            <div class="flex flex-wrap gap-2">
                                <% if (isPayment && n.getRenewalId() != null) { %>
                                    <button type="button" onclick="proceedToPayment(<%= n.getRenewalId() %>, <%= nid %>)"
                                            class="flex items-center gap-2 px-5 py-2.5 bg-emerald-500 hover:bg-emerald-600 text-white font-bold rounded-xl text-sm transition-all shadow-sm hover:shadow-md">
                                        <i data-lucide="credit-card" class="w-4 h-4"></i> Proceed to Payment
                                    </button>
                                <% } %>

                                <% if (!n.isReminder() && n.getRenewalId() != null) { %>
                                    <!-- POST melalui NotificationServlet supaya ?id= tidak dipaparkan di URL -->
                                    <button type="button" onclick="trackRenewal(<%= n.getRenewalId() %>, <%= nid %>)"
                                            class="flex items-center gap-2 px-5 py-2.5 bg-blue-500 hover:bg-blue-600 text-white font-bold rounded-xl text-sm transition-all shadow-sm hover:shadow-md">
                                        <i data-lucide="activity" class="w-4 h-4"></i> Track Renewal Status
                                    </button>
                                <% } %>

                                <% if (n.isReminder()) { %>
                                    <a href="${pageContext.request.contextPath}/customer/renewal.jsp"
                                       class="flex items-center gap-2 px-5 py-2.5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all shadow-sm hover:shadow-md">
                                        <i data-lucide="file-text" class="w-4 h-4"></i> Apply for Renewal
                                    </a>
                                <% } %>
                            </div>
                        </div>
                    </div>
                <% } %>

                <!-- Empty State -->
                <% if (mine.isEmpty()) { %>
                    <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-12 text-center">
                        <div class="w-14 h-14 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                            <i data-lucide="check-circle" class="w-6 h-6 text-emerald-600"></i>
                        </div>
                        <h3 class="font-poppins font-bold text-[#333333] mb-1">No notifications available.</h3>
                        <p class="text-sm text-[#6B7280]">You&apos;re all clear. New notifications will appear here.</p>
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

        let currentExpandedId = null;
        let currentUnreadCount = <%= unreadCount %>;

        // Kembangkan/tutup notifikasi & tandakan sebagai dibaca secara automatik
        function handleExpandNotif(nid) {
            const panel        = document.getElementById('expandedPanel_' + nid);
            const collapsedMsg = document.getElementById('collapsedMsg_' + nid);
            const isOpening    = panel.classList.contains('hidden');

            // Tutup panel lain yang sedang terbuka
            if (currentExpandedId !== null && currentExpandedId !== nid) {
                const prevPanel = document.getElementById('expandedPanel_' + currentExpandedId);
                const prevMsg   = document.getElementById('collapsedMsg_' + currentExpandedId);
                if (prevPanel) prevPanel.classList.add('hidden');
                if (prevMsg) prevMsg.classList.remove('hidden');
            }

            if (isOpening) {
                panel.classList.remove('hidden');
                collapsedMsg.classList.add('hidden');
                currentExpandedId = nid;

                const card = document.getElementById('notifCard_' + nid);
                if (card && card.getAttribute('data-unread') === 'true') {
                    markSingleReadVisuallyAndServer(nid, card);
                }
            } else {
                panel.classList.add('hidden');
                collapsedMsg.classList.remove('hidden');
                currentExpandedId = null;
            }
        }

        function markSingleReadVisuallyAndServer(nid, card) {
            card.setAttribute('data-unread', 'false');
            const isPayment   = card.getAttribute('data-payment') === 'true';
            const borderColor = card.getAttribute('data-border-color');
            const outerBorder = isPayment ? "border-emerald-300 shadow-md shadow-emerald-100" : ("border " + borderColor);

            // Semak sama ada kotak pilihan sedang ditanda
            const chk = card.querySelector('.notif-checkbox');
            const selStyle = (chk && chk.checked) ? "border-[#F5D001] shadow-md shadow-[#F5D001]/20" : outerBorder;
            card.className = "notif-card rounded-2xl border-2 transition-all " + selStyle + " bg-white/50";

            const titleEl = document.getElementById('notifTitle_' + nid);
            if (titleEl) {
                titleEl.classList.remove('font-bold');
                titleEl.classList.add('font-semibold');
            }
            const dotEl = document.getElementById('unreadDot_' + nid);
            if (dotEl) dotEl.classList.add('hidden');

            const readBadge = document.getElementById('readBadge_' + nid);
            if (readBadge) readBadge.classList.remove('hidden');

            if (currentUnreadCount > 0) {
                currentUnreadCount--;
                const subEl  = document.getElementById('unreadSubtitleCount');
                const pillEl = document.getElementById('unreadPillCount');
                const pillBox = document.getElementById('unreadHeaderPill');
                if (subEl) subEl.textContent = currentUnreadCount;
                if (pillEl) pillEl.textContent = currentUnreadCount;
                if (currentUnreadCount === 0 && pillBox) pillBox.classList.add('hidden');
            }

            // Hantar kemaskini ke NotificationServlet secara latar (AJAX)
            fetch("${pageContext.request.contextPath}/NotificationServlet", {
                method: "POST",
                headers: { "Content-Type": "application/x-www-form-urlencoded" },
                body: "action=markRead&ajax=true&ids=" + encodeURIComponent(nid)
            });
        }

        // Kawalan pilihan kotak semak (Checkbox)
        function handleRowCheckboxChange() {
            const checkboxes = document.querySelectorAll('.notif-checkbox');
            let checkedCount = 0;

            checkboxes.forEach(function(cb) {
                const nid  = cb.value;
                const card = document.getElementById('notifCard_' + nid);
                const isUnread    = card.getAttribute('data-unread') === 'true';
                const isPayment   = card.getAttribute('data-payment') === 'true';
                const borderColor = card.getAttribute('data-border-color');

                // Tentukan warna latar belakang semasa
                let bgCls = "bg-white/50";
                if (isUnread) {
                    if (borderColor === "border-amber-200") bgCls = "bg-amber-50";
                    else if (borderColor === "border-emerald-200") bgCls = "bg-emerald-50";
                    else if (borderColor === "border-red-200") bgCls = "bg-red-50";
                    else bgCls = "bg-blue-50";
                }

                if (cb.checked) {
                    checkedCount++;
                    card.className = "notif-card rounded-2xl border-2 transition-all border-[#F5D001] shadow-md shadow-[#F5D001]/20 " + bgCls;
                } else {
                    const outerBorder = isPayment ? "border-emerald-300 shadow-md shadow-emerald-100" : ("border " + borderColor);
                    card.className = "notif-card rounded-2xl border-2 transition-all " + outerBorder + " " + bgCls;
                }
            });

            const selectAllCb  = document.getElementById('selectAllCheckbox');
            const selectAllLbl = document.getElementById('selectAllLabel');
            const bulkBar      = document.getElementById('bulkActionButtons');
            const delCountSpan = document.getElementById('deleteSelectedCount');

            if (selectAllCb) {
                selectAllCb.checked = (checkboxes.length > 0 && checkedCount === checkboxes.length);
            }
            if (checkedCount > 0) {
                selectAllLbl.textContent = checkedCount + " selected";
                delCountSpan.textContent = checkedCount;
                bulkBar.classList.remove('hidden');
            } else {
                selectAllLbl.textContent = "Select all";
                bulkBar.classList.add('hidden');
            }
        }

        function toggleSelectAll(checked) {
            const checkboxes = document.querySelectorAll('.notif-checkbox');
            checkboxes.forEach(function(cb) {
                cb.checked = checked;
            });
            handleRowCheckboxChange();
        }

        function clearSelection() {
            toggleSelectAll(false);
        }

        function getSelectedIdsCsv() {
            const selected = [];
            document.querySelectorAll('.notif-checkbox:checked').forEach(function(cb) {
                selected.push(cb.value);
            });
            return selected.join(",");
        }

        function submitBulkAction(actionName) {
            const csv = getSelectedIdsCsv();
            if (!csv) return;
            document.getElementById('notifFormAction').value = actionName;
            document.getElementById('notifFormIds').value = csv;
            document.getElementById('notifActionForm').submit();
        }

        function deleteSingleNotif(event, nid) {
            event.stopPropagation();
            document.getElementById('notifFormAction').value = "delete";
            document.getElementById('notifFormIds').value = nid;
            document.getElementById('notifActionForm').submit();
        }

        function proceedToPayment(renewalId, notifId) {
            document.getElementById('notifFormAction').value = "proceedPayment";
            document.getElementById('notifFormIds').value = notifId;
            document.getElementById('notifFormRenewalId').value = renewalId;
            document.getElementById('notifActionForm').submit();
        }

        function trackRenewal(renewalId, notifId) {
            document.getElementById('notifFormAction').value = "trackRenewal";
            document.getElementById('notifFormIds').value = notifId;
            document.getElementById('notifFormRenewalId').value = renewalId;
            document.getElementById('notifActionForm').submit();
        }
    </script>
</body>
</html>