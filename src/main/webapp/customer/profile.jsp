<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.sql.*, java.net.URLEncoder" %>
<%@ page import="com.ensuredrive.model.Customer" %>
<%@ page import="com.ensuredrive.util.DBConnection" %>
<%!
    public String escHtml(String val) {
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
                  .replace("\n", " ")
                  .replace("</", "<\\/");
    }
%>
<%
    String ctx = request.getContextPath();
    Customer customer = (Customer) session.getAttribute("customer");
    if (customer == null) {
        response.sendRedirect(ctx + "/login.jsp?tab=customer");
        return;
    }

    boolean isEditing = Boolean.TRUE.equals(request.getAttribute("editing"));

    String saveSuccess = (String) request.getAttribute("saveSuccess");
    if (saveSuccess == null) {
        saveSuccess = (String) session.getAttribute("profileFlashSuccess");
        session.removeAttribute("profileFlashSuccess");
    }
    String saveError = (String) request.getAttribute("saveError");
    if (saveError == null) {
        saveError = (String) session.getAttribute("profileFlashError");
        session.removeAttribute("profileFlashError");
    }
    String deleteError = (String) request.getAttribute("deleteError");

    @SuppressWarnings("unchecked")
    Map<String, String> fieldErrors = (Map<String, String>) request.getAttribute("fieldErrors");
    if (fieldErrors == null) fieldErrors = new HashMap<>();

    // Nilai paparan semasa (dari sesi)
    String curName    = customer.getName() != null ? customer.getName() : "";
    String curIdNum   = customer.getIdentityCardNum() != null ? customer.getIdentityCardNum() : "";
    String curAge     = customer.getAge() != null ? String.valueOf(customer.getAge()) : "";
    String curEmail   = customer.getEmail() != null ? customer.getEmail() : "";
    String curPhone   = customer.getPhoneNum() != null ? customer.getPhoneNum() : "";
    String curAddress = customer.getAddress() != null ? customer.getAddress() : "";

    // Ambil nama fail gambar profil dari sesi; hanya query DB sekali jika belum di-cache dalam sesi
    String storedProfilePic = (String) session.getAttribute("customerProfilePicSession");
    if (storedProfilePic == null) {
        String dbFetched = null;
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(
                     "SELECT PROFILE_IMAGE FROM CUSTOMER WHERE CUSTOMER_ID = ?")) {
            ps.setInt(1, customer.getCustomerId());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    String dbImg = rs.getString("PROFILE_IMAGE");
                    dbFetched = (dbImg != null && !dbImg.trim().isEmpty()) ? dbImg.trim() : "";
                } else {
                    dbFetched = "";
                }
            }
        } catch (Exception ignored) {}
        if (dbFetched != null) {
            storedProfilePic = dbFetched;
            session.setAttribute("customerProfilePicSession", storedProfilePic);
        } else {
            storedProfilePic = "";
        }
    }

    String profilePicUrl = "";
    if (!storedProfilePic.isEmpty()) {
        if (storedProfilePic.startsWith("http") || storedProfilePic.startsWith("/") || storedProfilePic.startsWith("data:")) {
            profilePicUrl = storedProfilePic;
        } else {
            profilePicUrl = ctx + "/ProfileImageServlet?file=" + URLEncoder.encode(storedProfilePic, "UTF-8").replace("+", "%20");
        }
    }
    boolean hasProfilePic = !profilePicUrl.isEmpty();

    // Terbitkan jantina daripada digit terakhir nombor MyKad (Ganjil = Male, Genap = Female)
    String derivedGender = "Male";
    String digitsOnly = curIdNum.replaceAll("\\D", "");
    if (!digitsOnly.isEmpty()) {
        int lastDigit = Character.getNumericValue(digitsOnly.charAt(digitsOnly.length() - 1));
        derivedGender = (lastDigit % 2 == 0) ? "Female" : "Male";
    }

    // Nilai draf (jika kembali daripada ralat pengesahan borang)
    String draftName    = request.getAttribute("draftName") != null ? request.getAttribute("draftName").toString() : curName;
    String draftPhone   = request.getAttribute("draftPhone") != null ? request.getAttribute("draftPhone").toString() : curPhone;
    String draftEmail   = request.getAttribute("draftEmail") != null ? request.getAttribute("draftEmail").toString() : curEmail;
    String draftIdNum   = request.getAttribute("draftIdNum") != null ? request.getAttribute("draftIdNum").toString() : curIdNum;
    String draftAge     = request.getAttribute("draftAge") != null ? request.getAttribute("draftAge").toString() : curAge;
    String draftAddress = request.getAttribute("draftAddress") != null ? request.getAttribute("draftAddress").toString() : curAddress;

    String initialChar = !curName.isEmpty() ? curName.substring(0, 1).toUpperCase() : "C";
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>My Profile - EnsureDrive</title>

    <!-- Google Fonts: Poppins & Inter -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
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

    <!-- Save Confirmation Modal -->
    <div id="saveConfirmModal" onclick="if(event.target === this) closeSaveModal();"
         class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-[rgba(32,33,36,0.08)]">
            <h3 class="font-poppins font-bold text-[#333333] text-base mb-2">Save Changes?</h3>
            <p class="text-sm text-[#6B7280] mb-5">Are you sure you want to save these changes to your profile?</p>
            <div class="flex gap-3">
                <button type="button" onclick="closeSaveModal()"
                        class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                    Cancel
                </button>
                <button type="button" id="confirmSaveBtn" onclick="submitProfileForm()"
                        class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] disabled:opacity-60">
                    Confirm
                </button>
            </div>
        </div>
    </div>

    <!-- Discard Changes Confirmation Modal -->
    <div id="discardConfirmModal" onclick="if(event.target === this) closeDiscardModal();"
         class="hidden fixed inset-0 z-50 flex items-center justify-center bg-black/40 backdrop-blur-sm p-4">
        <div class="bg-white rounded-2xl p-6 max-w-sm w-full shadow-2xl border border-[rgba(32,33,36,0.08)]">
            <h3 class="font-poppins font-bold text-[#333333] text-base mb-2">Discard Changes?</h3>
            <p class="text-sm text-[#6B7280] mb-5">Are you sure you want to discard your changes?</p>
            <div class="flex gap-3">
                <button type="button" onclick="closeDiscardModal()"
                        class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                    Continue Editing
                </button>
                <a href="<%= escHtml(ctx) %>/customer/profile.jsp"
                   class="flex-1 text-center py-2.5 bg-red-600 text-white font-bold rounded-xl text-sm hover:bg-red-700">
                    Discard Changes
                </a>
            </div>
        </div>
    </div>

    <!-- Sidebar -->
    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="profile" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Header & Action Buttons -->
            <div class="flex items-center justify-between flex-wrap gap-3">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">My Profile</h1>
                    <p class="text-[#6B7280] text-sm mt-1">View and update your personal information</p>
                </div>

                <div id="viewActionBtns" class="<%= isEditing ? "hidden" : "" %>">
                    <button type="button" onclick="enterEditMode()"
                            class="flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-colors">
                        <i data-lucide="edit-2" class="w-3.5 h-3.5"></i> Edit Profile
                    </button>
                </div>

                <div id="editActionBtns" class="<%= isEditing ? "flex gap-2" : "hidden gap-2" %>">
                    <button type="button" onclick="handleCancelEdit()"
                            class="px-4 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold text-sm rounded-xl hover:bg-[#E0E0E0] transition-colors">
                        Cancel
                    </button>
                    <button type="button" id="editSaveBtn" onclick="openSaveModal()"
                            class="px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-colors disabled:opacity-60">
                        Save Changes
                    </button>
                </div>
            </div>

            <!-- Save Success Alert -->
            <% if (saveSuccess != null && !saveSuccess.isEmpty()) { %>
                <div id="successBanner" class="flex items-center gap-2 bg-emerald-50 border border-emerald-200 rounded-xl px-4 py-3 text-emerald-700 text-sm font-semibold">
                    <i data-lucide="check-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= escHtml(saveSuccess) %></span>
                </div>
            <% } %>

            <!-- Save Error Alert -->
            <% if (saveError != null && !saveError.isEmpty()) { %>
                <div class="flex items-center gap-2 bg-red-50 border border-red-200 rounded-xl px-4 py-3 text-red-700 text-sm font-semibold">
                    <i data-lucide="alert-circle" class="w-4 h-4 shrink-0"></i>
                    <span><%= escHtml(saveError) %></span>
                </div>
            <% } %>

            <!-- Profile Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-6">

                <!-- Avatar & Profile Header -->
                <div class="flex items-center gap-5 mb-6 pb-6 border-b border-[rgba(32,33,36,0.08)]">
                    <div class="relative shrink-0 group">
                        <div id="avatarBoxWrapper"
                             onclick="handleAvatarClickInView()"
                             title="<%= hasProfilePic ? "Click to view picture" : "" %>"
                             class="w-20 h-20 rounded-2xl overflow-hidden bg-[#F5D001] flex items-center justify-center text-3xl font-bold text-[#202124] <%= (!isEditing && hasProfilePic) ? "cursor-pointer ring-0 hover:ring-2 hover:ring-[#202124]/25 transition-all" : "" %>">
                            <img id="avatarPreviewImg"
                                 <% if (hasProfilePic) { %>src="<%= escHtml(profilePicUrl) %>"<% } %>
                                 alt="Profile"
                                 loading="eager"
                                 decoding="async"
                                 onerror="handleAvatarLoadError()"
                                 class="<%= hasProfilePic ? "" : "hidden" %> w-full h-full object-cover transition-transform duration-200 <%= (!isEditing && hasProfilePic) ? "group-hover:scale-105" : "" %>" />
                            <span id="avatarInitialSpan" class="<%= hasProfilePic ? "hidden" : "" %>"><%= escHtml(initialChar) %></span>
                        </div>

                        <!-- Hover Overlay untuk View Gambar (Hanya dalam View Mode apabila ada gambar) -->
                        <div id="avatarViewOverlay"
                             onclick="handleAvatarClickInView()"
                             title="View profile picture"
                             class="<%= (!isEditing && hasProfilePic) ? "flex" : "hidden" %> absolute inset-0 rounded-2xl items-center justify-center bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity cursor-pointer">
                            <i data-lucide="zoom-in" class="w-[18px] h-[18px] text-white"></i>
                        </div>

                        <!-- Hover Overlay untuk Upload Gambar (Hanya dalam Edit Mode) -->
                        <label id="avatarEditOverlay" title="Upload profile picture"
                               class="<%= isEditing ? "flex" : "hidden" %> absolute inset-0 rounded-2xl items-center justify-center bg-black/40 opacity-0 group-hover:opacity-100 transition-opacity cursor-pointer">
                            <i data-lucide="upload" class="w-[18px] h-[18px] text-white"></i>
                            <input type="file" id="avatarFileInput1" accept=".jpg,.jpeg,.png" class="hidden" onchange="handlePicUpload(event)" />
                        </label>
                    </div>

                    <div>
                        <h2 class="font-bold text-xl text-[#333333]"><%= escHtml(curName) %></h2>
                        <div class="text-sm text-[#6B7280] mt-0.5"><%= escHtml(curEmail) %></div>
                        <span class="mt-1 inline-block px-2.5 py-0.5 bg-emerald-100 text-emerald-700 text-xs font-semibold rounded-full border border-emerald-200">
                            Active Customer
                        </span>

                        <!-- Upload / Replace / Remove (Hanya muncul semasa Edit Mode) -->
                        <div id="avatarEditControls" class="<%= isEditing ? "" : "hidden" %>">
                            <div class="flex items-center gap-3 mt-2">
                                <label class="text-xs text-[#2878C7] font-semibold hover:underline cursor-pointer flex items-center gap-1">
                                    <i data-lucide="upload" class="w-3 h-3"></i>
                                    <span id="uploadLabelText"><%= hasProfilePic ? "Replace Picture" : "Upload Picture" %></span>
                                    <input type="file" id="avatarFileInput2" accept=".jpg,.jpeg,.png" class="hidden" onchange="handlePicUpload(event)" />
                                </label>
                                <button type="button" id="removePicBtn" onclick="removeProfilePic()"
                                        class="<%= hasProfilePic ? "" : "hidden" %> text-xs text-red-500 font-semibold hover:underline flex items-center gap-1">
                                    <i data-lucide="x-circle" class="w-3 h-3"></i> Remove
                                </button>
                            </div>
                            <div class="text-xs text-[#6B7280] mt-0.5">Supported: JPG, JPEG, PNG (auto-optimized for fast upload)</div>
                            <div id="avatarUploadStatus" class="hidden text-xs font-medium mt-1"></div>
                            <% if (fieldErrors.containsKey("profilePic")) { %>
                                <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                    <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("profilePic")) %>
                                </p>
                            <% } %>
                        </div>
                    </div>
                </div>

                <!-- VIEW MODE -->
                <div id="viewModeContainer" class="<%= isEditing ? "hidden" : "" %>">
                    <div class="grid grid-cols-2 md:grid-cols-3 gap-3">
                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Full Name</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= escHtml(curName) %></div>
                        </div>
                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Gender</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= escHtml(derivedGender) %></div>
                        </div>
                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Identification Type</div>
                            <div class="text-sm font-semibold text-[#333333]">MyKad</div>
                        </div>
                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">MyKad Number</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= escHtml(curIdNum) %></div>
                        </div>
                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Age</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= !curAge.isEmpty() ? escHtml(curAge) + " years old" : "—" %></div>
                        </div>
                        <div class="bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Phone Number</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= escHtml(curPhone) %></div>
                        </div>
                        <div class="col-span-2 md:col-span-3 bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Email Address</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= escHtml(curEmail) %></div>
                        </div>
                        <div class="col-span-2 md:col-span-3 bg-[#F5F6F8] rounded-xl p-3">
                            <div class="text-xs text-[#6B7280] font-medium mb-0.5">Home Address</div>
                            <div class="text-sm font-semibold text-[#333333]"><%= escHtml(curAddress) %></div>
                        </div>
                    </div>
                </div>

                <!-- EDIT MODE -->
                <div id="editModeContainer" class="<%= isEditing ? "" : "hidden" %>">
                    <form id="profileUpdateForm" action="<%= escHtml(ctx) %>/ProfileServlet"
                          method="post" enctype="multipart/form-data">
                        <input type="hidden" name="action" value="update" />
                        <input type="hidden" id="removePicFlagInput" name="removePicFlag" value="false" />
                        <input type="file" id="editModePicFileInput" name="profilePicEditFile" accept=".jpg,.jpeg,.png" class="hidden" />

                        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                            <!-- Full Name -->
                            <div>
                                <label for="editName" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Full Name<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="text" id="editName" name="name" value="<%= escHtml(draftName) %>" required
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition <%= fieldErrors.containsKey("name") ? "border-red-400 bg-red-50" : "border-[#E0E0E0]" %>" />
                                <% if (fieldErrors.containsKey("name")) { %>
                                    <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                        <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("name")) %>
                                    </p>
                                <% } %>
                            </div>

                            <!-- Phone Number -->
                            <div>
                                <label for="editPhone" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Phone Number<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="tel" id="editPhone" name="phone" value="<%= escHtml(draftPhone) %>" required
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition <%= fieldErrors.containsKey("phone") ? "border-red-400 bg-red-50" : "border-[#E0E0E0]" %>" />
                                <% if (fieldErrors.containsKey("phone")) { %>
                                    <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                        <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("phone")) %>
                                    </p>
                                <% } %>
                            </div>

                            <!-- Email Address -->
                            <div>
                                <label for="editEmail" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Email Address<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="email" id="editEmail" name="email" value="<%= escHtml(draftEmail) %>" required
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition <%= fieldErrors.containsKey("email") ? "border-red-400 bg-red-50" : "border-[#E0E0E0]" %>" />
                                <% if (fieldErrors.containsKey("email")) { %>
                                    <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                        <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("email")) %>
                                    </p>
                                <% } %>
                            </div>

                            <!-- MyKad Number -->
                            <div>
                                <label for="editIdNumber" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    MyKad Number<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="text" id="editIdNumber" name="idNumber" value="<%= escHtml(draftIdNum) %>" placeholder="YYMMDD-ST-NNNN" required
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition <%= fieldErrors.containsKey("idNumber") ? "border-red-400 bg-red-50" : "border-[#E0E0E0]" %>" />
                                <% if (fieldErrors.containsKey("idNumber")) { %>
                                    <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                        <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("idNumber")) %>
                                    </p>
                                <% } %>
                            </div>

                            <!-- Age -->
                            <div>
                                <label for="editAge" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Age (18 &amp; above)<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="number" id="editAge" name="age" value="<%= escHtml(draftAge) %>" min="18" max="120" required
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition <%= fieldErrors.containsKey("age") ? "border-red-400 bg-red-50" : "border-[#E0E0E0]" %>" />
                                <% if (fieldErrors.containsKey("age")) { %>
                                    <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                        <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("age")) %>
                                    </p>
                                <% } %>
                            </div>

                            <!-- Read-Only Gender & Identification Type -->
                            <div class="grid grid-cols-2 gap-3">
                                <div class="bg-[#F5F6F8] rounded-xl p-3 border border-[rgba(32,33,36,0.08)]">
                                    <div class="text-xs text-[#6B7280] font-medium mb-0.5">
                                        Gender <span class="text-[10px] text-[#6B7280]/60">(read-only)</span>
                                    </div>
                                    <div class="text-sm font-semibold text-[#333333]"><%= escHtml(derivedGender) %></div>
                                </div>
                                <div class="bg-[#F5F6F8] rounded-xl p-3 border border-[rgba(32,33,36,0.08)]">
                                    <div class="text-xs text-[#6B7280] font-medium mb-0.5">
                                        ID Type <span class="text-[10px] text-[#6B7280]/60">(read-only)</span>
                                    </div>
                                    <div class="text-sm font-semibold text-[#333333]">MyKad</div>
                                </div>
                            </div>

                            <!-- Home Address -->
                            <div class="md:col-span-2">
                                <label for="editAddress" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Home Address<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <textarea id="editAddress" name="address" rows="2" required
                                          class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] resize-none <%= fieldErrors.containsKey("address") ? "border-red-400 bg-red-50" : "border-[rgba(32,33,36,0.12)]" %>"><%= escHtml(draftAddress) %></textarea>
                                <% if (fieldErrors.containsKey("address")) { %>
                                    <p class="text-xs text-red-500 mt-1 flex items-center gap-1">
                                        <i data-lucide="alert-circle" class="w-3 h-3"></i> <%= escHtml(fieldErrors.get("address")) %>
                                    </p>
                                <% } %>
                            </div>
                        </div>
                    </form>
                </div>
            </div>

            <!-- Danger Zone -->
            <div class="bg-red-50/40 border border-red-200 rounded-2xl shadow-sm p-5">
                <div class="flex items-start justify-between flex-wrap gap-4">
                    <div>
                        <h3 class="font-bold text-red-700 text-sm flex items-center gap-2">
                            <i data-lucide="alert-circle" class="w-4 h-4"></i> Danger Zone
                        </h3>
                        <p class="text-xs text-[#6B7280] mt-1 max-w-sm">
                            Permanently delete your account. All your profile data, vehicles, and renewal history will be removed. This action cannot be undone.
                        </p>
                    </div>

                    <button type="button" id="showDeleteBtn" onclick="toggleDeleteConfirm(true)"
                            class="<%= (deleteError != null) ? "hidden" : "flex" %> items-center gap-2 px-4 py-2.5 bg-red-600 text-white font-bold text-sm rounded-xl hover:bg-red-700 transition-all shrink-0">
                        <i data-lucide="trash-2" class="w-3.5 h-3.5"></i> Delete Account
                    </button>

                    <div id="deleteConfirmBox" class="<%= (deleteError != null) ? "" : "hidden" %> w-full mt-2 p-4 bg-red-100 border border-red-300 rounded-xl space-y-3">
                        <p class="text-sm font-bold text-red-800">
                            Are you sure you want to delete your account? This action cannot be undone.
                        </p>
                        <p class="text-xs text-red-700">
                            All your profile data, vehicles, and renewal history will be permanently removed.
                        </p>

                        <% if (deleteError != null && !deleteError.isEmpty()) { %>
                            <div class="flex items-center gap-2 px-3 py-2 bg-red-50 border border-red-300 rounded-xl text-red-700 text-xs">
                                <i data-lucide="alert-circle" class="w-3 h-3 shrink-0"></i>
                                <span><%= escHtml(deleteError) %></span>
                            </div>
                        <% } %>

                        <form action="<%= escHtml(ctx) %>/ProfileServlet" method="post" class="flex gap-3">
                            <input type="hidden" name="action" value="delete" />
                            <button type="button" onclick="toggleDeleteConfirm(false)"
                                    class="flex-1 py-2.5 bg-white border border-red-300 text-red-700 font-semibold rounded-xl text-sm hover:bg-red-50">
                                Cancel
                            </button>
                            <button type="submit"
                                    class="flex-1 py-2.5 bg-red-700 text-white font-bold rounded-xl text-sm hover:bg-red-800 flex items-center justify-center gap-2">
                                <i data-lucide="trash-2" class="w-3.5 h-3.5"></i> Delete Account
                            </button>
                        </form>
                    </div>
                </div>
            </div>

        </div>
    </main>

    <script>
        lucide.createIcons();

        function toggleDesktopSidebar() {
            const sb = document.getElementById('desktopSidebar');
            if (!sb) return;
            const labels = sb.querySelectorAll('.sidebar-label');
            const iconClose = document.getElementById('sbIconClose');
            const iconOpen = document.getElementById('sbIconOpen');
            if (sb.classList.contains('w-60')) {
                sb.classList.remove('w-60'); sb.classList.add('w-16');
                labels.forEach(function(el) { el.classList.add('hidden'); });
                if (iconClose) iconClose.classList.add('hidden');
                if (iconOpen) iconOpen.classList.remove('hidden');
            } else {
                sb.classList.remove('w-16'); sb.classList.add('w-60');
                labels.forEach(function(el) { el.classList.remove('hidden'); });
                if (iconClose) iconClose.classList.remove('hidden');
                if (iconOpen) iconOpen.classList.add('hidden');
            }
        }
        function openMobileNav() {
            const el = document.getElementById('mobileNavDrawer');
            if (el) el.classList.remove('hidden');
        }
        function closeMobileNav() {
            const el = document.getElementById('mobileNavDrawer');
            if (el) el.classList.add('hidden');
        }

        const initialValues = {
            name: document.getElementById('editName').value,
            phone: document.getElementById('editPhone').value,
            email: document.getElementById('editEmail').value,
            idNumber: document.getElementById('editIdNumber').value,
            age: document.getElementById('editAge').value,
            address: document.getElementById('editAddress').value
        };
        let picChangedInEdit = false;
        let isOptimizingPic = false;
        let picTaskSeq = 0;
        let activePreviewUrl = null;

        function isInEditMode() {
            return !document.getElementById('editModeContainer').classList.contains('hidden');
        }

        function setAvatarStatus(text, isError) {
            const el = document.getElementById('avatarUploadStatus');
            if (!el) return;
            if (!text) {
                el.textContent = '';
                el.classList.add('hidden');
                return;
            }
            el.textContent = text;
            el.classList.remove('hidden', 'text-red-500', 'text-emerald-700', 'text-[#6B7280]');
            if (isError === true) el.classList.add('text-red-500');
            else if (isError === false) el.classList.add('text-emerald-700');
            else el.classList.add('text-[#6B7280]');
        }

        function revokeActivePreviewUrl() {
            if (activePreviewUrl) {
                URL.revokeObjectURL(activePreviewUrl);
                activePreviewUrl = null;
            }
        }

        function showAvatarPlaceholder() {
            const img = document.getElementById('avatarPreviewImg');
            const initial = document.getElementById('avatarInitialSpan');
            const uploadText = document.getElementById('uploadLabelText');
            const removeBtn = document.getElementById('removePicBtn');
            const viewOverlay = document.getElementById('avatarViewOverlay');
            const box = document.getElementById('avatarBoxWrapper');

            img.removeAttribute('src');
            img.classList.add('hidden');
            initial.classList.remove('hidden');
            if (uploadText) uploadText.textContent = "Upload Picture";
            if (removeBtn) removeBtn.classList.add('hidden');
            if (viewOverlay) {
                viewOverlay.classList.add('hidden');
                viewOverlay.classList.remove('flex');
            }
            if (box) {
                box.classList.remove('cursor-pointer', 'hover:ring-2', 'hover:ring-[#202124]/25');
                box.removeAttribute('title');
            }
        }

        function handleAvatarLoadError() {
            const img = document.getElementById('avatarPreviewImg');
            if (!img || !img.getAttribute('src')) return;
            showAvatarPlaceholder();
        }

        function handleAvatarClickInView() {
            if (isInEditMode()) return;
            const img = document.getElementById('avatarPreviewImg');
            if (img && !img.classList.contains('hidden') && img.getAttribute('src')) {
                if (typeof openAvatarLightbox === 'function') {
                    openAvatarLightbox(img.src, '<%= escJs(curName) %>');
                }
            }
        }

        function enterEditMode() {
            document.getElementById('viewModeContainer').classList.add('hidden');
            document.getElementById('editModeContainer').classList.remove('hidden');
            document.getElementById('viewActionBtns').classList.add('hidden');
            document.getElementById('editActionBtns').classList.remove('hidden');
            document.getElementById('editActionBtns').classList.add('flex');

            document.getElementById('avatarViewOverlay').classList.add('hidden');
            document.getElementById('avatarViewOverlay').classList.remove('flex');
            document.getElementById('avatarEditOverlay').classList.remove('hidden');
            document.getElementById('avatarEditOverlay').classList.add('flex');
            document.getElementById('avatarEditControls').classList.remove('hidden');

            const banner = document.getElementById('successBanner');
            if (banner) banner.classList.add('hidden');
        }

        function isDirty() {
            return picChangedInEdit ||
                   document.getElementById('editName').value !== initialValues.name ||
                   document.getElementById('editPhone').value !== initialValues.phone ||
                   document.getElementById('editEmail').value !== initialValues.email ||
                   document.getElementById('editIdNumber').value !== initialValues.idNumber ||
                   document.getElementById('editAge').value !== initialValues.age ||
                   document.getElementById('editAddress').value !== initialValues.address;
        }

        function handleCancelEdit() {
            if (isDirty()) {
                document.getElementById('discardConfirmModal').classList.remove('hidden');
            } else {
                window.location.href = "<%= escJs(ctx) %>/customer/profile.jsp";
            }
        }

        function closeDiscardModal() {
            document.getElementById('discardConfirmModal').classList.add('hidden');
        }

        function openSaveModal() {
            if (isOptimizingPic) {
                setAvatarStatus("Please wait while your image finishes optimizing...", null);
                return;
            }
            const form = document.getElementById('profileUpdateForm');
            if (form && !form.reportValidity()) {
                return;
            }
            document.getElementById('saveConfirmModal').classList.remove('hidden');
        }

        function closeSaveModal() {
            document.getElementById('saveConfirmModal').classList.add('hidden');
        }

        function submitProfileForm() {
            if (isOptimizingPic) return;
            const form = document.getElementById('profileUpdateForm');
            if (form && !form.reportValidity()) {
                closeSaveModal();
                return;
            }
            const confirmBtn = document.getElementById('confirmSaveBtn');
            const saveBtn = document.getElementById('editSaveBtn');
            if (confirmBtn) {
                confirmBtn.disabled = true;
                confirmBtn.textContent = 'Saving...';
            }
            if (saveBtn) {
                saveBtn.disabled = true;
                saveBtn.textContent = 'Saving...';
            }
            closeSaveModal();
            form.submit();
        }

        function toggleDeleteConfirm(show) {
            const btn = document.getElementById('showDeleteBtn');
            const box = document.getElementById('deleteConfirmBox');
            if (show) {
                btn.classList.add('hidden');
                box.classList.remove('hidden');
            } else {
                btn.classList.remove('hidden');
                box.classList.add('hidden');
            }
        }

        function compressProfileImage(file, maxDim, quality) {
            return new Promise(function(resolve, reject) {
                const tempUrl = URL.createObjectURL(file);
                const image = new Image();
                image.onload = function() {
                    try {
                        const w = image.naturalWidth || image.width;
                        const h = image.naturalHeight || image.height;

                        // Jika sudah kecil (<= 200KB dan <= 512px), terus guna fail asal
                        if (file.size <= 200 * 1024 && w <= maxDim && h <= maxDim) {
                            URL.revokeObjectURL(tempUrl);
                            resolve(file);
                            return;
                        }

                        const scale = Math.min(1, maxDim / Math.max(w, h));
                        const targetW = Math.max(1, Math.round(w * scale));
                        const targetH = Math.max(1, Math.round(h * scale));

                        const canvas = document.createElement('canvas');
                        canvas.width = targetW;
                        canvas.height = targetH;
                        const ctx2d = canvas.getContext('2d');
                        ctx2d.fillStyle = '#FFFFFF';
                        ctx2d.fillRect(0, 0, targetW, targetH);
                        ctx2d.drawImage(image, 0, 0, targetW, targetH);
                        URL.revokeObjectURL(tempUrl);

                        canvas.toBlob(function(blob) {
                            if (!blob) {
                                reject(new Error('Compression failed'));
                                return;
                            }
                            const optimized = new File([blob], 'profile_avatar.jpg', { type: 'image/jpeg' });
                            resolve(optimized);
                        }, 'image/jpeg', quality);
                    } catch (err) {
                        URL.revokeObjectURL(tempUrl);
                        reject(err);
                    }
                };
                image.onerror = function() {
                    URL.revokeObjectURL(tempUrl);
                    reject(new Error('Invalid image'));
                };
                image.src = tempUrl;
            });
        }

        function setSaveButtonBusy(busy) {
            isOptimizingPic = busy;
            const saveBtn = document.getElementById('editSaveBtn');
            if (saveBtn) {
                saveBtn.disabled = busy;
                saveBtn.textContent = busy ? 'Optimizing...' : 'Save Changes';
            }
        }

        // Mampatkan imej di pelayar (max 512px JPEG) supaya pratonton & upload sangat pantas
        function handlePicUpload(event) {
            if (!isInEditMode()) return;
            const input = event.target;
            const file = input.files && input.files[0];
            input.value = '';
            if (!file) return;

            const isAllowedExt = /\.(jpe?g|png)$/i.test(file.name);
            const isAllowedType = file.type === 'image/jpeg' || file.type === 'image/png' || file.type === '';
            if (!isAllowedExt || !isAllowedType) {
                setAvatarStatus('Only JPG, JPEG, and PNG images are supported.', true);
                return;
            }
            if (file.size > 10 * 1024 * 1024) {
                setAvatarStatus('Image is too large (max 10MB). Please select a smaller image.', true);
                return;
            }

            const currentSeq = ++picTaskSeq;
            setSaveButtonBusy(true);
            setAvatarStatus('Optimizing image for fast upload...', null);

            compressProfileImage(file, 512, 0.82).then(function(optimizedFile) {
                if (currentSeq !== picTaskSeq) return;

                const dt = new DataTransfer();
                dt.items.add(optimizedFile);
                document.getElementById('editModePicFileInput').files = dt.files;
                document.getElementById('removePicFlagInput').value = "false";
                picChangedInEdit = true;

                revokeActivePreviewUrl();
                activePreviewUrl = URL.createObjectURL(optimizedFile);

                const img = document.getElementById('avatarPreviewImg');
                const initial = document.getElementById('avatarInitialSpan');
                const uploadText = document.getElementById('uploadLabelText');
                const removeBtn = document.getElementById('removePicBtn');

                img.src = activePreviewUrl;
                img.classList.remove('hidden');
                initial.classList.add('hidden');
                uploadText.textContent = "Replace Picture";
                removeBtn.classList.remove('hidden');

                const sizeKb = Math.max(1, Math.round(optimizedFile.size / 1024));
                setAvatarStatus('Ready to upload (' + sizeKb + ' KB). Click Save Changes.', false);
            }).catch(function() {
                if (currentSeq !== picTaskSeq) return;
                setAvatarStatus('Unable to process this image. Please try another JPG or PNG.', true);
            }).finally(function() {
                if (currentSeq === picTaskSeq) {
                    setSaveButtonBusy(false);
                }
            });
        }

        function removeProfilePic() {
            if (!isInEditMode()) return;
            picTaskSeq++;
            setSaveButtonBusy(false);
            revokeActivePreviewUrl();

            picChangedInEdit = true;
            document.getElementById('removePicFlagInput').value = "true";
            document.getElementById('editModePicFileInput').value = "";
            document.getElementById('avatarFileInput1').value = "";
            document.getElementById('avatarFileInput2').value = "";

            showAvatarPlaceholder();
            setAvatarStatus('Picture will be removed when you click Save Changes.', null);
        }

        document.addEventListener('keydown', function(e) {
            if (e.key !== 'Escape') return;
            closeSaveModal();
            closeDiscardModal();
        });
    </script>
</body>
</html>