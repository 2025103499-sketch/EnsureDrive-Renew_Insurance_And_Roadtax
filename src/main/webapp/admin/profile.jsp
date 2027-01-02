<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.sql.*, java.net.URLEncoder" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.AdminProfileInfo" %>
<%@ page import="com.ensuredrive.util.DBConnection" %>
<%!
    public String escapeHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }
    public String escJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("'", "\\'")
                  .replace("\"", "\\\"")
                  .replace("\r", "")
                  .replace("\n", " ");
    }
%>
<%
    // Kawalan sesi pentadbir / staf (Employee)
    Object adminObj = session.getAttribute("employee") != null
            ? session.getAttribute("employee")
            : session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
        return;
    }

    Employee adminUser = (Employee) adminObj;
    AdminDAO adminDAO = new AdminDAO();
    AdminProfileInfo profile = adminDAO.getAdminProfile(
        adminUser.getEmployeeId(),
        adminUser.getEmployeeName(),
        adminUser.getEmail()
    );

    String sessionPic = (String) session.getAttribute("adminProfilePicSession");
    String sessionPhone = (String) session.getAttribute("adminPhoneSession");
    if (sessionPic != null) {
        profile.setProfilePic(sessionPic.isEmpty() ? null : sessionPic);
    }
    if ((profile.getPhone() == null || "011-2345678".equals(profile.getPhone())) && sessionPhone != null && !sessionPhone.isEmpty()) {
        profile.setPhone(sessionPhone);
    }

    // Semak lajur PROFILE_IMAGE kekal dalam Oracle Database
    try (Connection conn = DBConnection.getConnection()) {
        try (PreparedStatement ps = conn.prepareStatement(
                "SELECT PROFILE_IMAGE FROM EMPLOYEE WHERE EMPLOYEE_ID = ?")) {
            ps.setInt(1, adminUser.getEmployeeId());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    String dbImg = rs.getString("PROFILE_IMAGE");
                    if (dbImg != null && !dbImg.trim().isEmpty()) {
                        profile.setProfilePic(dbImg.trim());
                        session.setAttribute("adminProfilePicSession", dbImg.trim());
                    } else {
                        profile.setProfilePic(null);
                        session.setAttribute("adminProfilePicSession", "");
                    }
                }
            }
        }
    } catch (Exception ignored) {}

    String resolvedPicUrl = "";
    if (profile.getProfilePic() != null && !profile.getProfilePic().trim().isEmpty()) {
        String rawPic = profile.getProfilePic().trim();
        if (rawPic.startsWith("http") || rawPic.startsWith("/") || rawPic.startsWith("data:")) {
            resolvedPicUrl = rawPic;
        } else {
            resolvedPicUrl = request.getContextPath() + "/ProfileImageServlet?file=" + URLEncoder.encode(rawPic, "UTF-8");
        }
    }
    boolean hasProfilePic = !resolvedPicUrl.isEmpty();

    Boolean savedFlag = (Boolean) session.getAttribute("adminProfileSaved");
    String errorMsg   = (String) session.getAttribute("adminProfileError");
    session.removeAttribute("adminProfileSaved");
    session.removeAttribute("adminProfileError");

    boolean isSaved = (savedFlag != null && savedFlag);
    String initialLetter = (profile.getName() != null && !profile.getName().isEmpty())
            ? profile.getName().substring(0, 1).toUpperCase()
            : "A";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Admin Profile - EnsureDrive</title>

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

    <!-- Admin Sidebar -->
    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="profile" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Error Alert (if any) -->
            <% if (errorMsg != null) { %>
                <div class="p-4 bg-red-50 border border-red-200 rounded-2xl flex items-center gap-3">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0"></i>
                    <p class="text-sm text-red-700 font-semibold"><%= escapeHtml(errorMsg) %></p>
                </div>
            <% } %>

            <!-- Header & Action Buttons -->
            <div class="flex items-center justify-between flex-wrap gap-4">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Admin Profile</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Manage your administrator account information</p>
                </div>

                <div class="flex items-center gap-3 flex-wrap">
                    <% if (isSaved) { %>
                        <div id="profileSavedToast"
                             class="flex items-center gap-2 px-4 py-2 bg-emerald-100 text-emerald-700 font-semibold text-sm rounded-xl border border-emerald-200 transition-opacity duration-300">
                            <i data-lucide="check-circle" class="w-3.5 h-3.5"></i> Profile updated successfully
                        </div>
                    <% } %>

                    <!-- View Mode Button -->
                    <div id="viewModeButtons">
                        <button type="button" onclick="enableEditMode()"
                                class="flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-colors">
                            <i data-lucide="edit-2" class="w-3.5 h-3.5"></i> Edit Profile
                        </button>
                    </div>

                    <!-- Edit Mode Buttons -->
                    <div id="editModeButtons" class="hidden flex gap-2">
                        <button type="button" onclick="cancelEditMode()"
                                class="px-4 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold text-sm rounded-xl hover:bg-[#E0E0E0] transition-colors">
                            Cancel
                        </button>
                        <button type="submit" form="adminProfileForm"
                                class="px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-colors">
                            Save Changes
                        </button>
                    </div>
                </div>
            </div>

            <!-- Main Profile Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-6">
                <!-- Avatar & Identity Header -->
                <div class="flex items-center gap-5 mb-6 pb-6 border-b border-[rgba(32,33,36,0.08)]">
                    <div class="relative shrink-0 group">
                        <div id="avatarBox"
                             onclick="handleAdminAvatarClickInView()"
                             title="<%= hasProfilePic ? "Click to view picture" : "" %>"
                             class="w-20 h-20 rounded-2xl overflow-hidden bg-[#202124] flex items-center justify-center text-3xl font-bold text-[#F5D001] <%= hasProfilePic ? "cursor-pointer ring-0 hover:ring-2 hover:ring-[#202124]/25 transition-all" : "" %>">
                            <img id="avatarPreviewImg" src="<%= escapeHtml(resolvedPicUrl) %>" alt="Admin"
                                 class="<%= hasProfilePic ? "" : "hidden" %> w-full h-full object-cover transition-transform duration-200 <%= hasProfilePic ? "group-hover:scale-105" : "" %>" />
                            <span id="avatarInitialText" class="<%= hasProfilePic ? "hidden" : "" %>"><%= escapeHtml(initialLetter) %></span>
                        </div>

                        <!-- Hover Overlay untuk View Gambar (Hanya dalam View Mode apabila ada gambar) -->
                        <div id="avatarViewOverlay"
                             onclick="handleAdminAvatarClickInView()"
                             title="View profile picture"
                             class="<%= hasProfilePic ? "flex" : "hidden" %> absolute inset-0 rounded-2xl items-center justify-center bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity cursor-pointer">
                            <i data-lucide="zoom-in" class="w-[18px] h-[18px] text-white"></i>
                        </div>

                        <!-- Hover Overlay untuk Upload Gambar (Hanya dalam Edit Mode) -->
                        <button type="button" id="avatarEditOverlay" onclick="triggerPicPicker()" title="Upload profile picture"
                                class="hidden absolute inset-0 rounded-2xl items-center justify-center bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity cursor-pointer">
                            <i data-lucide="upload" class="w-[18px] h-[18px] text-white"></i>
                        </button>
                    </div>

                    <div>
                        <h2 class="font-bold text-xl text-[#333333]"><%= escapeHtml(profile.getName()) %></h2>
                        <div class="text-sm text-[#6B7280] mt-0.5"><%= escapeHtml(profile.getEmail()) %></div>
                        <span class="mt-1 inline-block px-2.5 py-0.5 bg-[#F5D001]/20 text-[#333333] text-xs font-semibold rounded-full border border-[#F5D001]/40">
                            <%= escapeHtml(profile.getRole()) %>
                        </span>

                        <!-- Navigation Upload / Replace / Remove (Hanya muncul semasa Edit Mode) -->
                        <div id="avatarEditControls" class="hidden">
                            <div class="flex items-center gap-3 mt-2">
                                <button type="button" onclick="triggerPicPicker()"
                                        class="text-xs text-[#2878C7] font-semibold hover:underline cursor-pointer flex items-center gap-1">
                                    <i data-lucide="upload" class="w-[11px] h-[11px]"></i>
                                    <span id="uploadLabelText"><%= hasProfilePic ? "Replace Picture" : "Upload Picture" %></span>
                                </button>

                                <button type="button" id="removePicBtn" onclick="removeAdminPicInEdit()"
                                        class="<%= hasProfilePic ? "" : "hidden" %> text-xs text-red-500 font-semibold hover:underline flex items-center gap-1">
                                    <i data-lucide="x-circle" class="w-[11px] h-[11px]"></i> Remove
                                </button>
                            </div>
                            <div class="text-xs text-[#6B7280] mt-0.5">Supported: JPG, JPEG, PNG</div>
                        </div>
                    </div>
                </div>

                <!-- View Mode Fields -->
                <div id="profileViewFields" class="grid grid-cols-2 md:grid-cols-3 gap-3">
                    <div class="bg-[#F5F6F8] p-3.5 rounded-xl border border-[rgba(32,33,36,0.06)]">
                        <div class="text-[11px] font-semibold text-[#6B7280] uppercase tracking-wider">Full Name</div>
                        <div class="text-sm font-semibold text-[#333333] mt-1"><%= escapeHtml(profile.getName()) %></div>
                    </div>

                    <div class="bg-[#F5F6F8] p-3.5 rounded-xl border border-[rgba(32,33,36,0.06)]">
                        <div class="text-[11px] font-semibold text-[#6B7280] uppercase tracking-wider">Email Address</div>
                        <div class="text-sm font-semibold text-[#333333] mt-1 break-all"><%= escapeHtml(profile.getEmail()) %></div>
                    </div>

                    <div class="bg-[#F5F6F8] p-3.5 rounded-xl border border-[rgba(32,33,36,0.06)]">
                        <div class="text-[11px] font-semibold text-[#6B7280] uppercase tracking-wider">Phone Number</div>
                        <div class="text-sm font-semibold text-[#333333] mt-1"><%= escapeHtml(profile.getPhone()) %></div>
                    </div>

                    <div class="bg-[#F5F6F8] p-3.5 rounded-xl border border-[rgba(32,33,36,0.06)]">
                        <div class="text-[11px] font-semibold text-[#6B7280] uppercase tracking-wider">Role</div>
                        <div class="text-sm font-semibold text-[#333333] mt-1"><%= escapeHtml(profile.getRole()) %></div>
                    </div>
                </div>

                <!-- Edit Mode Form -->
                <form id="adminProfileForm" action="<%= request.getContextPath() %>/AdminProfileServlet"
                      method="post" enctype="multipart/form-data" class="hidden">
                    <input type="hidden" name="action" value="updateProfile" />
                    <input type="hidden" id="adminRemovePicFlag" name="removePicFlag" value="false" />
                    <input type="file" id="hiddenPicInput" name="profilePicEditFile" accept=".jpg,.jpeg,.png,image/*"
                           onchange="handlePicFileSelected(this)" class="hidden" />

                    <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                        <div>
                            <label class="text-sm font-semibold text-[#333333] block mb-1.5">Full Name</label>
                            <input type="text" id="draftNameInput" name="name" required
                                   value="<%= escapeHtml(profile.getName()) %>"
                                   class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                        </div>

                        <div>
                            <label class="text-sm font-semibold text-[#333333] block mb-1.5">Phone Number</label>
                            <input type="tel" id="draftPhoneInput" name="phone"
                                   value="<%= escapeHtml(profile.getPhone()) %>"
                                   class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                        </div>

                        <div class="md:col-span-2">
                            <label class="text-sm font-semibold text-[#333333] block mb-1.5">Email Address</label>
                            <input type="email" id="draftEmailInput" name="email" required
                                   value="<%= escapeHtml(profile.getEmail()) %>"
                                   class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                        </div>
                    </div>
                </form>
            </div>

            <!-- Account Security Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2 mb-4">
                    <i data-lucide="shield" class="w-3.5 h-3.5"></i> Account Security
                </h3>
                <div class="flex items-center justify-between flex-wrap gap-4">
                    <div>
                        <div class="text-sm font-semibold text-[#333333]">Administrator Account</div>
                        <div class="text-xs text-[#6B7280] mt-0.5">
                            This is a system-configured administrator account. Contact system administrator to change credentials.
                        </div>
                    </div>
                    <div class="flex items-center gap-2 px-3 py-2 bg-[#F5D001]/10 rounded-xl border border-[#F5D001]/30">
                        <div class="w-2 h-2 bg-emerald-500 rounded-full"></div>
                        <span class="text-xs font-semibold text-[#333333]">Active Session</span>
                    </div>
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

        const initialValues = {
            name: document.getElementById('draftNameInput').value,
            phone: document.getElementById('draftPhoneInput').value,
            email: document.getElementById('draftEmailInput').value,
            picSrc: "<%= escJs(resolvedPicUrl) %>"
        };

        function isAdminEditMode() {
            return !document.getElementById('adminProfileForm').classList.contains('hidden');
        }

        function handleAdminAvatarClickInView() {
            if (isAdminEditMode()) return;
            const img = document.getElementById('avatarPreviewImg');
            if (img && !img.classList.contains('hidden') && img.src) {
                if (typeof openAvatarLightbox === 'function') {
                    openAvatarLightbox(img.src, '<%= escJs(profile.getName()) %>');
                }
            }
        }

        function enableEditMode() {
            document.getElementById('draftNameInput').value = initialValues.name;
            document.getElementById('draftPhoneInput').value = initialValues.phone;
            document.getElementById('draftEmailInput').value = initialValues.email;

            document.getElementById('viewModeButtons').classList.add('hidden');
            document.getElementById('editModeButtons').classList.remove('hidden');
            document.getElementById('profileViewFields').classList.add('hidden');
            document.getElementById('adminProfileForm').classList.remove('hidden');

            // Tunjukkan kawalan muat naik/tukar/padam gambar hanya dalam Edit Mode
            document.getElementById('avatarViewOverlay').classList.add('hidden');
            document.getElementById('avatarViewOverlay').classList.remove('flex');
            document.getElementById('avatarEditOverlay').classList.remove('hidden');
            document.getElementById('avatarEditOverlay').classList.add('flex');
            document.getElementById('avatarEditControls').classList.remove('hidden');
        }

        function cancelEditMode() {
            document.getElementById('editModeButtons').classList.add('hidden');
            document.getElementById('viewModeButtons').classList.remove('hidden');
            document.getElementById('adminProfileForm').classList.add('hidden');
            document.getElementById('profileViewFields').classList.remove('hidden');

            // Sembunyikan semula kawalan edit gambar apabila kembali ke View Mode
            document.getElementById('avatarEditOverlay').classList.add('hidden');
            document.getElementById('avatarEditOverlay').classList.remove('flex');
            document.getElementById('avatarEditControls').classList.add('hidden');
            document.getElementById('adminRemovePicFlag').value = "false";
            document.getElementById('hiddenPicInput').value = "";

            const img = document.getElementById('avatarPreviewImg');
            const initial = document.getElementById('avatarInitialText');
            const viewOverlay = document.getElementById('avatarViewOverlay');
            if (initialValues.picSrc) {
                img.src = initialValues.picSrc;
                img.classList.remove('hidden');
                initial.classList.add('hidden');
                viewOverlay.classList.remove('hidden');
                viewOverlay.classList.add('flex');
                document.getElementById('uploadLabelText').textContent = "Replace Picture";
                document.getElementById('removePicBtn').classList.remove('hidden');
            } else {
                img.src = "";
                img.classList.add('hidden');
                initial.classList.remove('hidden');
                viewOverlay.classList.add('hidden');
                viewOverlay.classList.remove('flex');
                document.getElementById('uploadLabelText').textContent = "Upload Picture";
                document.getElementById('removePicBtn').classList.add('hidden');
            }
        }

        function triggerPicPicker() {
            if (!isAdminEditMode()) return;
            document.getElementById('hiddenPicInput').click();
        }

        function handlePicFileSelected(input) {
            if (!isAdminEditMode() || !input.files || !input.files[0]) return;
            document.getElementById('adminRemovePicFlag').value = "false";

            const reader = new FileReader();
            reader.onload = function(e) {
                const img = document.getElementById('avatarPreviewImg');
                const initial = document.getElementById('avatarInitialText');
                img.src = e.target.result;
                img.classList.remove('hidden');
                initial.classList.add('hidden');
                document.getElementById('uploadLabelText').textContent = "Replace Picture";
                document.getElementById('removePicBtn').classList.remove('hidden');
            };
            reader.readAsDataURL(input.files[0]);
        }

        function removeAdminPicInEdit() {
            if (!isAdminEditMode()) return;
            document.getElementById('adminRemovePicFlag').value = "true";
            document.getElementById('hiddenPicInput').value = "";

            const img = document.getElementById('avatarPreviewImg');
            const initial = document.getElementById('avatarInitialText');
            img.src = "";
            img.classList.add('hidden');
            initial.classList.remove('hidden');
            document.getElementById('uploadLabelText').textContent = "Upload Picture";
            document.getElementById('removePicBtn').classList.add('hidden');
        }

        const savedToast = document.getElementById('profileSavedToast');
        if (savedToast) {
            setTimeout(function() {
                savedToast.style.opacity = '0';
                setTimeout(function() {
                    savedToast.classList.add('hidden');
                }, 300);
            }, 3000);
        }
    </script>
</body>
</html>