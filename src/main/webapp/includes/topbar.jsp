<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, java.util.*, java.util.regex.*, java.net.URLEncoder, java.lang.reflect.Method, com.ensuredrive.util.DBConnection" %>
<%!
    public String escTopbarHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }

    public String escTopbarJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("'", "\\'")
                  .replace("\"", "\\\"")
                  .replace("\r", "")
                  .replace("\n", " ");
    }

    public String extractBeanProp(Object obj, String[] methods, String[] mapKeys) {
        if (obj == null) return null;
        if (obj instanceof Map) {
            Map m = (Map) obj;
            for (int i = 0; i != mapKeys.length; i++) {
                Object v = m.get(mapKeys[i]);
                if (v != null && !v.toString().trim().isEmpty()) return v.toString().trim();
            }
        } else {
            for (int i = 0; i != methods.length; i++) {
                try {
                    Method m = obj.getClass().getMethod(methods[i], new Class[0]);
                    Object res = m.invoke(obj, new Object[0]);
                    if (res != null && !res.toString().trim().isEmpty()) return res.toString().trim();
                } catch (Exception ignored) {}
            }
        }
        return null;
    }

    public int extractRenIdFromText(String title, String msg) {
        String combined = (title != null ? title : "") + " " + (msg != null ? msg : "");
        Matcher m = Pattern.compile("(?i)REN-0*(\\d+)").matcher(combined);
        if (m.find()) {
            try { return Integer.parseInt(m.group(1)); } catch (Exception ignored) {}
        }
        return 0;
    }
%>
<%
    String tbCtx = request.getContextPath();
    Object empObj = session != null ? session.getAttribute("employee") : null;
    if (empObj == null && session != null) empObj = session.getAttribute("admin");
    Object custObj = session != null ? session.getAttribute("customer") : null;
    if (custObj == null && session != null) custObj = session.getAttribute("user");

    boolean isAdminUser = (empObj != null);
    String displayName = "User";
    String displayRole = isAdminUser ? "ADMIN" : "CUSTOMER";
    int currentCustomerId = 0;
    int currentEmployeeId = 0;

    if (isAdminUser) {
        String n = extractBeanProp(empObj,
                new String[]{"getEmployeeName", "getName", "getFullName", "getUsername"},
                new String[]{"employeeName", "EMPLOYEE_NAME", "name", "NAME"});
        if (n != null) displayName = n;
        String r = extractBeanProp(empObj,
                new String[]{"getRole"},
                new String[]{"role", "ROLE"});
        if (r != null) displayRole = r.toUpperCase();
        String eidStr = extractBeanProp(empObj,
                new String[]{"getEmployeeId", "getAdminId", "getId"},
                new String[]{"employeeId", "EMPLOYEE_ID", "adminId", "ADMIN_ID", "id"});
        if (eidStr != null) {
            try { currentEmployeeId = Integer.parseInt(eidStr); } catch (Exception ignored) {}
        }
    } else if (custObj != null) {
        String n = extractBeanProp(custObj,
                new String[]{"getName", "getFullName", "getCustomerName"},
                new String[]{"name", "NAME", "fullName", "FULL_NAME"});
        if (n != null) displayName = n;
        String cidStr = extractBeanProp(custObj,
                new String[]{"getCustomerId", "getId"},
                new String[]{"customerId", "CUSTOMER_ID", "id"});
        if (cidStr != null) {
            try { currentCustomerId = Integer.parseInt(cidStr); } catch (Exception ignored) {}
        }
    }
    if (currentCustomerId <= 0 && session != null && session.getAttribute("customerId") != null) {
        try { currentCustomerId = Integer.parseInt(session.getAttribute("customerId").toString()); } catch (Exception ignored) {}
    }

    String avatarInitial = displayName.isEmpty() ? "U" : displayName.substring(0, 1).toUpperCase();
    String storedTopPic = "";
    if (session != null) {
        Object sessPicObj = isAdminUser
                ? session.getAttribute("adminProfilePicSession")
                : session.getAttribute("customerProfilePicSession");
        if (sessPicObj != null) {
            storedTopPic = sessPicObj.toString().trim();
        }
    }

    String notifPageUrl = isAdminUser
            ? (tbCtx + "/admin/notification.jsp")
            : (application.getResource("/customer/notifications.jsp") != null
                ? (tbCtx + "/customer/notifications.jsp")
                : (tbCtx + "/customer/tracker.jsp"));

    int unreadCount = 0;
    List recentNotifs = new ArrayList();

    try (Connection conn = DBConnection.getConnection()) {
        if (storedTopPic.isEmpty()) {
            if (isAdminUser && currentEmployeeId > 0) {
                try (PreparedStatement psImg = conn.prepareStatement(
                        "SELECT PROFILE_IMAGE FROM EMPLOYEE WHERE EMPLOYEE_ID = ?")) {
                    psImg.setInt(1, currentEmployeeId);
                    try (ResultSet rsImg = psImg.executeQuery()) {
                        if (rsImg.next() && rsImg.getString("PROFILE_IMAGE") != null) {
                            storedTopPic = rsImg.getString("PROFILE_IMAGE").trim();
                            if (session != null) session.setAttribute("adminProfilePicSession", storedTopPic);
                        }
                    }
                } catch (Exception ignored) {}
            } else if (!isAdminUser && currentCustomerId > 0) {
                try (PreparedStatement psImg = conn.prepareStatement(
                        "SELECT PROFILE_IMAGE FROM CUSTOMER WHERE CUSTOMER_ID = ?")) {
                    psImg.setInt(1, currentCustomerId);
                    try (ResultSet rsImg = psImg.executeQuery()) {
                        if (rsImg.next() && rsImg.getString("PROFILE_IMAGE") != null) {
                            storedTopPic = rsImg.getString("PROFILE_IMAGE").trim();
                            if (session != null) session.setAttribute("customerProfilePicSession", storedTopPic);
                        }
                    }
                } catch (Exception ignored) {}
            }
        }

        String tbl = isAdminUser ? "ADMIN_NOTIFICATION" : "NOTIFICATION";
        Set cols = new HashSet();
        try (PreparedStatement psMeta = conn.prepareStatement(
                "SELECT column_name FROM information_schema.columns WHERE table_schema = 'public' AND LOWER(table_name) = LOWER(?)")) {
            psMeta.setString(1, tbl);
            try (ResultSet rsMeta = psMeta.executeQuery()) {
                while (rsMeta.next()) {
                    cols.add(rsMeta.getString(1).toUpperCase());
                }
            }
        }

        if (!cols.isEmpty()) {
            String idCol = cols.contains("NOTIFICATION_ID") ? "NOTIFICATION_ID" :
                          (cols.contains("ADMIN_NOTIF_ID") ? "ADMIN_NOTIF_ID" :
                          (cols.contains("NOTIF_ID") ? "NOTIF_ID" : "1"));
            String unreadWhere = "";
            if (cols.contains("IS_READ") && cols.contains("STATUS")) {
                unreadWhere = "(COALESCE(IS_READ, 0) = 0 OR UPPER(COALESCE(STATUS, 'UNREAD')) = 'UNREAD')";
            } else if (cols.contains("IS_READ")) {
                unreadWhere = "COALESCE(IS_READ, 0) = 0";
            } else if (cols.contains("STATUS")) {
                unreadWhere = "UPPER(COALESCE(STATUS, 'UNREAD')) = 'UNREAD'";
            } else {
                unreadWhere = "1 = 1";
            }

            if (!isAdminUser && cols.contains("CUSTOMER_ID") && currentCustomerId > 0) {
                String cSql = "SELECT COUNT(*) FROM NOTIFICATION WHERE CUSTOMER_ID = ? AND " + unreadWhere;
                try (PreparedStatement psC = conn.prepareStatement(cSql)) {
                    psC.setInt(1, currentCustomerId);
                    try (ResultSet rsC = psC.executeQuery()) {
                        if (rsC.next()) unreadCount = rsC.getInt(1);
                    }
                }

                String listSql = "SELECT * FROM NOTIFICATION WHERE CUSTOMER_ID = ? ORDER BY " + idCol + " DESC LIMIT 6";
                try (PreparedStatement psL = conn.prepareStatement(listSql)) {
                    psL.setInt(1, currentCustomerId);
                    try (ResultSet rsL = psL.executeQuery()) {
                        while (rsL.next()) {
                            Map m = new HashMap();
                            String title = cols.contains("TITLE") && rsL.getString("TITLE") != null ? rsL.getString("TITLE") : "Notification";
                            String msg   = cols.contains("MESSAGE") && rsL.getString("MESSAGE") != null ? rsL.getString("MESSAGE") : "";
                            int notifId = 0;
                            if (!"1".equals(idCol)) {
                                try {
                                    Object no = rsL.getObject(idCol);
                                    if (no != null) notifId = Integer.parseInt(no.toString());
                                } catch (Exception ignored) {}
                            }
                            int renId = 0;
                            if (cols.contains("RENEWAL_ID")) {
                                try {
                                    Object ro = rsL.getObject("RENEWAL_ID");
                                    if (ro != null) renId = Integer.parseInt(ro.toString());
                                } catch (Exception ignored) {}
                            }
                            if (renId <= 0) renId = extractRenIdFromText(title, msg);

                            String combinedLower = (title + " " + msg).toLowerCase();
                            String targetUrl = notifPageUrl;
                            String actionHint = "View notification";
                            String postAction = "";

                            if (combinedLower.contains("approved") || combinedLower.contains("payment required")
                                    || combinedLower.contains("proceed to payment") || combinedLower.contains("quotation ready")) {
                                if (renId > 0) {
                                    postAction = "proceedPayment";
                                    actionHint = "Proceed to Payment";
                                } else {
                                    targetUrl = tbCtx + "/customer/tracker.jsp";
                                    actionHint = "Track Status";
                                }
                            } else if (combinedLower.contains("reminder") || combinedLower.contains("expir")) {
                                targetUrl = tbCtx + "/customer/renewal.jsp";
                                actionHint = "Apply for Renewal";
                            } else if (renId > 0) {
                                postAction = "trackRenewal";
                                actionHint = "Track Application";
                            }

                            m.put("title", title);
                            m.put("message", msg);
                            m.put("targetUrl", targetUrl);
                            m.put("actionHint", actionHint);
                            m.put("postAction", postAction);
                            m.put("renewalId", Integer.valueOf(renId));
                            m.put("notifId", Integer.valueOf(notifId));
                            recentNotifs.add(m);
                        }
                    }
                }
            } else if (isAdminUser) {
                String cSql = "SELECT COUNT(*) FROM ADMIN_NOTIFICATION WHERE " + unreadWhere;
                try (PreparedStatement psC = conn.prepareStatement(cSql);
                     ResultSet rsC = psC.executeQuery()) {
                    if (rsC.next()) unreadCount = rsC.getInt(1);
                }

                String listSql = "SELECT * FROM ADMIN_NOTIFICATION ORDER BY " + idCol + " DESC LIMIT 6";
                try (PreparedStatement psL = conn.prepareStatement(listSql);
                     ResultSet rsL = psL.executeQuery()) {
                    while (rsL.next()) {
                        Map m = new HashMap();
                        String title = cols.contains("TITLE") && rsL.getString("TITLE") != null ? rsL.getString("TITLE") : "Admin Alert";
                        String msg   = cols.contains("MESSAGE") && rsL.getString("MESSAGE") != null ? rsL.getString("MESSAGE") : "";
                        int renId = 0;
                        if (cols.contains("RENEWAL_ID")) {
                            try {
                                Object ro = rsL.getObject("RENEWAL_ID");
                                if (ro != null) renId = Integer.parseInt(ro.toString());
                            } catch (Exception ignored) {}
                        }
                        if (renId <= 0) renId = extractRenIdFromText(title, msg);

                        String combinedLower = (title + " " + msg).toLowerCase();
                        String targetUrl = notifPageUrl;
                        String actionHint = "View notification";

                        if (renId > 0) {
                            targetUrl = tbCtx + "/admin/applications.jsp?id=" + renId;
                            actionHint = combinedLower.contains("payment") ? "Verify Payment" : "Manage Application";
                        } else if (combinedLower.contains("customer") && (combinedLower.contains("register") || combinedLower.contains("new") || combinedLower.contains("account"))) {
                            targetUrl = tbCtx + "/admin/dashboard.jsp";
                            actionHint = "Open Dashboard";
                        } else if (combinedLower.contains("expir")) {
                            targetUrl = tbCtx + "/admin/applications.jsp";
                            actionHint = "View Applications";
                        }

                        m.put("title", title);
                        m.put("message", msg);
                        m.put("targetUrl", targetUrl);
                        m.put("actionHint", actionHint);
                        recentNotifs.add(m);
                    }
                }
            }
        }
    } catch (Exception ignored) {}

    String topPicUrl = "";
    if (!storedTopPic.isEmpty()) {
        if (storedTopPic.startsWith("http") || storedTopPic.startsWith("/") || storedTopPic.startsWith("data:")) {
            topPicUrl = storedTopPic;
        } else {
            topPicUrl = tbCtx + "/ProfileImageServlet?file=" + URLEncoder.encode(storedTopPic, "UTF-8");
        }
    }
    boolean hasTopPic = !topPicUrl.isEmpty();
%>
<header class="sticky top-0 z-30 h-16 bg-white border-b border-[#E5E7EB] px-4 sm:px-6 flex items-center justify-between gap-2">
    <div class="flex items-center gap-2.5 min-w-0">
        <!-- Mobile / Tablet Hamburger Button -->
        <button type="button" onclick="openMobileNav()" aria-label="Open navigation" title="Menu"
                class="<%= isAdminUser ? "lg:hidden" : "md:hidden" %> p-2 -ml-1 rounded-xl bg-[#F5F6F8] text-[#202124] hover:bg-[#F5D001] transition-colors shrink-0">
            <i data-lucide="menu" class="w-5 h-5"></i>
        </button>

        <span class="text-xs font-semibold text-[#6B7280] truncate">
            <%= isAdminUser ? "EnsureDrive Management Console" : "EnsureDrive Customer Portal" %>
        </span>
    </div>

    <div class="flex items-center gap-3 sm:gap-4 shrink-0">
        <!-- Notification Bell with Smart Deep-Link Dropdown -->
        <div class="relative">
            <button type="button" onclick="toggleTopbarNotifMenu()"
                    class="relative p-2 rounded-xl text-[#374151] hover:bg-[#F3F4F6] transition-colors"
                    title="Notifications">
                <i data-lucide="bell" class="w-5 h-5"></i>
                <% if (unreadCount > 0) { %>
                    <span class="absolute top-1.5 right-1.5 flex h-2.5 w-2.5">
                        <span class="animate-ping absolute inline-flex h-full w-full rounded-full bg-[#F5D001] opacity-90"></span>
                        <span class="relative inline-flex rounded-full h-2.5 w-2.5 bg-[#F5D001] ring-2 ring-white"></span>
                    </span>
                <% } %>
            </button>

            <div id="topbarNotifDropdown"
                 class="hidden absolute right-0 mt-2 w-80 sm:w-96 bg-white border border-[#E5E7EB] rounded-2xl shadow-xl z-50 overflow-hidden">
                <div class="px-4 py-3 bg-[#F9FAFB] border-b border-[#E5E7EB] flex items-center justify-between">
                    <div class="flex items-center gap-2">
                        <span class="w-2 h-2 rounded-full bg-[#F5D001]"></span>
                        <span class="font-poppins text-xs font-bold text-[#202124]">Notifications</span>
                    </div>
                    <% if (unreadCount > 0) { %>
                        <span class="px-2 py-0.5 bg-[#FEF9C3] border border-[#F5D001] text-[#202124] rounded-full text-[10px] font-bold">
                            <%= unreadCount %> New
                        </span>
                    <% } %>
                </div>

                <div class="max-h-72 overflow-y-auto divide-y divide-[#F3F4F6]">
                    <% if (recentNotifs.isEmpty()) { %>
                        <div class="p-6 text-center text-xs text-[#6B7280]">No notifications yet.</div>
                    <% } else { %>
                        <%
                            for (int nIdx = 0; nIdx != recentNotifs.size(); nIdx++) {
                                Map nItem = (Map) recentNotifs.get(nIdx);
                                String nTitle = (String) nItem.get("title");
                                String nMsg = (String) nItem.get("message");
                                String nUrl = (String) nItem.get("targetUrl");
                                String nHint = (String) nItem.get("actionHint");
                                String nPostAction = (String) nItem.get("postAction");
                                Integer nRenIdObj = (Integer) nItem.get("renewalId");
                                Integer nNotifIdObj = (Integer) nItem.get("notifId");
                                int nRenId = (nRenIdObj != null) ? nRenIdObj.intValue() : 0;
                                int nNotifId = (nNotifIdObj != null) ? nNotifIdObj.intValue() : 0;
                                boolean usePost = !isAdminUser && nPostAction != null && !nPostAction.isEmpty() && nRenId > 0;
                        %>
                            <% if (usePost) { %>
                                <button type="button"
                                        onclick="submitTopbarNotifAction('<%= escTopbarJs(nPostAction) %>', <%= nRenId %>, <%= nNotifId %>)"
                                        class="w-full text-left flex items-start gap-3 p-3.5 hover:bg-[#F9FAFB] transition-colors">
                                    <span class="w-2.5 h-2.5 rounded-full bg-[#F5D001] ring-2 ring-[#F5D001]/30 mt-1 shrink-0"></span>
                                    <span class="min-w-0 flex-1 block">
                                        <span class="block text-xs font-bold text-[#202124] truncate"><%= escTopbarHtml(nTitle) %></span>
                                        <span class="block text-[11px] text-[#6B7280] line-clamp-2 mt-0.5"><%= escTopbarHtml(nMsg) %></span>
                                        <span class="block text-[10px] font-bold text-[#2878C7] mt-1"><%= escTopbarHtml(nHint) %> &rarr;</span>
                                    </span>
                                </button>
                            <% } else { %>
                                <a href="<%= escTopbarHtml(nUrl) %>" class="flex items-start gap-3 p-3.5 hover:bg-[#F9FAFB] transition-colors">
                                    <span class="w-2.5 h-2.5 rounded-full bg-[#F5D001] ring-2 ring-[#F5D001]/30 mt-1 shrink-0"></span>
                                    <div class="min-w-0 flex-1">
                                        <div class="text-xs font-bold text-[#202124] truncate"><%= escTopbarHtml(nTitle) %></div>
                                        <div class="text-[11px] text-[#6B7280] line-clamp-2 mt-0.5"><%= escTopbarHtml(nMsg) %></div>
                                        <div class="text-[10px] font-bold text-[#2878C7] mt-1"><%= escTopbarHtml(nHint) %> &rarr;</div>
                                    </div>
                                </a>
                            <% } %>
                        <% } %>
                    <% } %>
                </div>

                <a href="<%= notifPageUrl %>"
                   class="block text-center py-2.5 bg-[#F9FAFB] border-t border-[#E5E7EB] text-xs font-bold text-[#202124] hover:bg-[#F3F4F6]">
                    View All Notifications
                </a>
            </div>
        </div>

        <!-- User Profile Badge -->
        <div class="flex items-center gap-2.5">
            <% if (hasTopPic) { %>
                <div onclick="openAvatarLightbox('<%= escTopbarJs(topPicUrl) %>', '<%= escTopbarJs(displayName) %>')"
                     title="Click to view profile picture"
                     class="relative group w-8 h-8 rounded-full overflow-hidden bg-[#202124] cursor-pointer ring-0 hover:ring-2 hover:ring-[#F5D001] transition-all shrink-0">
                    <img src="<%= escTopbarHtml(topPicUrl) %>" alt="<%= escTopbarHtml(displayName) %>"
                         class="w-full h-full object-cover group-hover:scale-110 transition-transform duration-200" />
                    <div class="absolute inset-0 bg-black/35 opacity-0 group-hover:opacity-100 transition-opacity flex items-center justify-center">
                        <i data-lucide="zoom-in" class="w-3.5 h-3.5 text-white"></i>
                    </div>
                </div>
            <% } else { %>
                <div class="w-8 h-8 rounded-full bg-[#202124] text-white font-poppins font-bold text-xs flex items-center justify-center shrink-0">
                    <%= escTopbarHtml(avatarInitial) %>
                </div>
            <% } %>

            <div class="leading-tight hidden sm:block">
                <div class="text-xs font-bold text-[#202124]"><%= escTopbarHtml(displayName) %></div>
                <div class="text-[10px] font-semibold text-[#6B7280] uppercase"><%= escTopbarHtml(displayRole) %></div>
            </div>
        </div>

        <!-- Subtle Divider for Visual Separation (Error Prevention) -->
        <div class="h-6 w-px bg-[#E5E7EB]" aria-hidden="true"></div>

        <!-- Top-Right Log Out Button (HCI: Visibility, Consistency & Confirmation) -->
        <button type="button"
                onclick="<%= isAdminUser ? "openAdminLogoutModal()" : "openCustomerLogoutModal()" %>"
                title="Log Out" aria-label="Log Out"
                class="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl text-xs font-semibold text-red-600 bg-red-50 border border-red-200/80 hover:bg-red-600 hover:text-white hover:border-red-600 transition-colors shrink-0">
            <i data-lucide="log-out" class="w-4 h-4 shrink-0"></i>
            <span class="hidden sm:inline">Log Out</span>
        </button>
    </div>
</header>

<% if (!isAdminUser) { %>
    <!-- Hidden POST Form for Clean Customer Notification Navigation -->
    <form id="topbarNotifActionForm" action="<%= escTopbarHtml(tbCtx) %>/NotificationServlet" method="post" class="hidden">
        <input type="hidden" name="action" id="topbarNotifAction" value="" />
        <input type="hidden" name="ids" id="topbarNotifIds" value="" />
        <input type="hidden" name="renewalId" id="topbarNotifRenewalId" value="" />
    </form>
<% } %>

<!-- Profile Picture Lightbox Modal -->
<div id="globalAvatarLightboxModal"
     onclick="if(event.target === this) closeAvatarLightbox();"
     class="hidden fixed inset-0 z-[100] flex items-center justify-center bg-black/75 backdrop-blur-sm p-4">
    <div class="relative bg-white rounded-2xl p-4 max-w-md w-full shadow-2xl border border-[rgba(32,33,36,0.12)]">
        <div class="flex items-center justify-between mb-3">
            <span id="lightboxUserName" class="font-poppins font-bold text-sm text-[#333333]">Profile Picture</span>
            <button type="button" onclick="closeAvatarLightbox()"
                    class="p-1.5 rounded-lg bg-[#F5F6F8] text-[#333333] hover:bg-[#E0E0E0] transition-colors">
                <i data-lucide="x" class="w-4 h-4"></i>
            </button>
        </div>
        <div class="w-full aspect-square rounded-xl overflow-hidden bg-[#202124] flex items-center justify-center">
            <img id="lightboxPreviewImage" src="" alt="Profile Preview" class="w-full h-full object-contain" />
        </div>
    </div>
</div>

<script>
    function openMobileNav() {
        var drawer = document.getElementById('mobileNavDrawer');
        if (drawer) {
            drawer.classList.remove('hidden');
            if (typeof lucide !== 'undefined') lucide.createIcons();
        }
    }

    function closeMobileNav() {
        var drawer = document.getElementById('mobileNavDrawer');
        if (drawer) drawer.classList.add('hidden');
    }

    function toggleTopbarNotifMenu() {
        var el = document.getElementById('topbarNotifDropdown');
        if (el) el.classList.toggle('hidden');
    }

    function submitTopbarNotifAction(action, renewalId, notifId) {
        var form = document.getElementById('topbarNotifActionForm');
        if (!form) return;
        document.getElementById('topbarNotifAction').value = action || '';
        document.getElementById('topbarNotifRenewalId').value = renewalId > 0 ? String(renewalId) : '';
        document.getElementById('topbarNotifIds').value = notifId > 0 ? String(notifId) : '';
        form.submit();
    }

    document.addEventListener('click', function(e) {
        var dd = document.getElementById('topbarNotifDropdown');
        if (dd && !dd.parentElement.contains(e.target)) {
            dd.classList.add('hidden');
        }
    });

    function openAvatarLightbox(imgUrl, userName) {
        if (!imgUrl) return;
        var modal = document.getElementById('globalAvatarLightboxModal');
        var imgEl = document.getElementById('lightboxPreviewImage');
        var nameEl = document.getElementById('lightboxUserName');
        if (modal && imgEl) {
            imgEl.src = imgUrl;
            if (nameEl) nameEl.textContent = userName || 'Profile Picture';
            modal.classList.remove('hidden');
        }
    }

    function closeAvatarLightbox() {
        var modal = document.getElementById('globalAvatarLightboxModal');
        var imgEl = document.getElementById('lightboxPreviewImage');
        if (modal) modal.classList.add('hidden');
        if (imgEl) imgEl.src = '';
    }

    document.addEventListener('keydown', function(e) {
        if (e.key === 'Escape') {
            closeAvatarLightbox();
            closeMobileNav();
        }
    });
    
    window.addEventListener("pageshow", function (event) {
        var historyTraversal = event.persisted ||
            (typeof window.performance !== "undefined" &&
             window.performance.getEntriesByType("navigation").length > 0 &&
             window.performance.getEntriesByType("navigation")[0].type === "back_forward");
        if (historyTraversal) {
            window.location.reload();
        }
    });
</script>