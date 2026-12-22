<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List" %>
<%!
    public String escHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }
%>
<%
    String step = (request.getAttribute("step") != null) ? request.getAttribute("step").toString() : "form";
    @SuppressWarnings("unchecked")
    List<String> errors = (List<String>) request.getAttribute("errors");

    String valName    = request.getAttribute("name") != null ? request.getAttribute("name").toString() : "";
    String valGender  = request.getAttribute("gender") != null ? request.getAttribute("gender").toString() : "";
    String valIdType  = request.getAttribute("idType") != null ? request.getAttribute("idType").toString() : "";
    String valIdNum   = request.getAttribute("idNumber") != null ? request.getAttribute("idNumber").toString() : "";
    String valAge     = request.getAttribute("age") != null ? request.getAttribute("age").toString() : "";
    String valAddress = request.getAttribute("address") != null ? request.getAttribute("address").toString() : "";
    String valEmail   = request.getAttribute("email") != null ? request.getAttribute("email").toString() : "";
    String valPhone   = request.getAttribute("phone") != null ? request.getAttribute("phone").toString() : "";

    String socialEmail    = (session.getAttribute("socialEmail") != null) ? session.getAttribute("socialEmail").toString() : "";
    String socialName     = (session.getAttribute("socialName") != null) ? session.getAttribute("socialName").toString() : "";
    String socialProvider = (session.getAttribute("socialProvider") != null) ? session.getAttribute("socialProvider").toString() : "";

    if (valName.isEmpty() && !socialName.isEmpty()) {
        valName = socialName;
    }
    if (valEmail.isEmpty() && !socialEmail.isEmpty()) {
        valEmail = socialEmail;
    }
    boolean fromSocial = !socialEmail.isEmpty() && !socialProvider.isEmpty();

    if ("verify".equals(step)) {
        session.removeAttribute("socialEmail");
        session.removeAttribute("socialName");
        session.removeAttribute("socialProvider");
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Create Account - EnsureDrive</title>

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
        .font-poppins {
            font-family: 'Poppins', sans-serif;
        }
    </style>
</head>
<body class="min-h-screen bg-[#F5F6F8]">

<% if ("verify".equals(step)) { %>
    <!-- STEP 2: VERIFY YOUR EMAIL -->
    <div id="stepVerify" class="min-h-screen bg-[#F5F6F8] flex items-center justify-center p-8">
        <div class="w-full max-w-sm">
            <div class="mb-6 flex items-center gap-3">
                <svg width="40" height="40" viewBox="0 0 40 40" fill="none" class="shrink-0">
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
                <div>
                    <div class="font-poppins font-extrabold text-[15px] text-[#202124] leading-none">
                        Ensure<span class="text-[#2878C7]">Drive</span>
                    </div>
                    <div class="font-semibold text-[8.5px] text-[#6B7280] tracking-[0.09em] uppercase mt-1">
                        Renew with Confidence
                    </div>
                </div>
            </div>

            <div class="bg-white rounded-2xl p-8 shadow-sm border border-[rgba(32,33,36,0.08)] text-center">
                <div class="w-16 h-16 bg-blue-100 rounded-full flex items-center justify-center mx-auto mb-4">
                    <i data-lucide="mail" class="w-6 h-6 text-blue-600"></i>
                </div>
                <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">Verify Your Email</h2>
                <p class="text-[#6B7280] text-sm mb-2">Please verify your email address to activate your account.</p>
                <p class="text-[#333333] font-semibold text-sm mb-1"><%= escHtml(valEmail) %></p>
                <p class="text-[#6B7280] text-xs mb-6">A verification link has been sent to your email address.</p>

                <button type="button" onclick="completeVerification()"
                        class="w-full py-3 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all mb-3">
                    I Have Verified My Email
                </button>
                <button type="button" id="resendBtn" onclick="resendEmail()"
                        class="text-sm text-[#2878C7] font-semibold hover:underline">
                    Resend Verification Email
                </button>
                <p id="resendStatus" class="hidden text-xs text-emerald-600 mt-2">Verification email resent successfully.</p>
            </div>
        </div>
    </div>

    <!-- STEP 3: EMAIL VERIFIED! -->
    <div id="stepVerified" class="hidden min-h-screen bg-[#F5F6F8] flex items-center justify-center p-8">
        <div class="w-full max-w-sm text-center">
            <div class="mb-6 flex items-center justify-center gap-3">
                <svg width="40" height="40" viewBox="0 0 40 40" fill="none" class="shrink-0">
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
                <div class="text-left">
                    <div class="font-poppins font-extrabold text-[15px] text-[#202124] leading-none">
                        Ensure<span class="text-[#2878C7]">Drive</span>
                    </div>
                    <div class="font-semibold text-[8.5px] text-[#6B7280] tracking-[0.09em] uppercase mt-1">
                        Renew with Confidence
                    </div>
                </div>
            </div>

            <div class="bg-white rounded-2xl p-8 shadow-sm border border-[rgba(32,33,36,0.08)]">
                <div class="w-16 h-16 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                    <i data-lucide="check-circle" class="w-7 h-7 text-emerald-600"></i>
                </div>
                <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">Email Verified!</h2>
                <p class="text-[#6B7280] text-sm mb-2">Your email has been verified successfully.</p>
                <p class="text-[#6B7280] text-sm mb-6">Your account is now active. You can log in with your registered credentials.</p>
                <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
                   class="block w-full py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-all">
                    Go to Sign In
                </a>
            </div>
        </div>
    </div>

<% } else { %>
    <!-- STEP 1: CREATE ACCOUNT FORM -->
    <div class="min-h-screen bg-[#F5F6F8] flex items-center justify-center py-10 px-6 sm:px-8">

        <!-- Discard Changes Confirmation Modal -->
        <div id="discardModal" class="hidden fixed inset-0 z-50 bg-black/40 backdrop-blur-sm flex items-center justify-center p-4">
            <div class="bg-white rounded-2xl shadow-xl p-6 w-full max-w-sm">
                <h3 class="text-lg font-bold text-[#333333] mb-2">Discard Changes?</h3>
                <p class="text-sm text-[#6B7280] mb-5">You have unsaved changes. Are you sure you want to go back? All entered information will be lost.</p>
                <div class="flex gap-3">
                    <button type="button" onclick="closeDiscardModal()"
                            class="flex-1 py-2.5 border border-[rgba(32,33,36,0.2)] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#F5F6F8]">
                        Continue Editing
                    </button>
                    <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
                       class="flex-1 text-center py-2.5 bg-red-500 text-white font-semibold rounded-xl text-sm hover:bg-red-600">
                        Discard
                    </a>
                </div>
            </div>
        </div>

        <div class="w-full max-w-lg">
            <!-- EnsureDrive Logo -->
            <div class="mb-8">
                <a href="${pageContext.request.contextPath}/index.jsp" class="inline-flex items-center gap-3">
                    <svg width="40" height="40" viewBox="0 0 40 40" fill="none" class="shrink-0">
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
                    <div>
                        <div class="font-poppins font-extrabold text-[15px] text-[#202124] leading-none">
                            Ensure<span class="text-[#2878C7]">Drive</span>
                        </div>
                        <div class="font-semibold text-[8.5px] text-[#6B7280] tracking-[0.09em] uppercase mt-1">
                            Renew with Confidence
                        </div>
                    </div>
                </a>
            </div>

            <h2 class="font-poppins text-2xl font-bold text-[#333333] mb-1">Create Account</h2>
            <p class="text-[#6B7280] text-sm mb-6">All fields are required to create your account</p>

            <!-- Social / Email-First Verification Info Banner -->
            <% if (fromSocial) { %>
                <div class="mb-5 p-4 bg-blue-50 border border-blue-200 rounded-xl flex items-start gap-2.5">
                    <i data-lucide="info" class="w-4 h-4 text-[#2878C7] shrink-0 mt-0.5"></i>
                    <p class="text-xs text-blue-900 leading-relaxed">
                        <% if ("Email".equalsIgnoreCase(socialProvider)) { %>
                            No EnsureDrive account is linked to <strong><%= escHtml(socialEmail) %></strong>. Please complete the form below to create your account.
                        <% } else { %>
                            Your <strong><%= escHtml(socialProvider) %></strong> account (<strong><%= escHtml(socialEmail) %></strong>) has been verified! Please complete the remaining required profile details below to finish setting up your EnsureDrive account.
                        <% } %>
                    </p>
                </div>
            <% } %>

            <!-- Validation Errors Alert Banner -->
            <% if (errors != null && !errors.isEmpty()) { %>
                <div class="mb-5 p-4 bg-red-50 border border-red-200 rounded-xl space-y-1">
                    <div class="flex items-center gap-2">
                        <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0"></i>
                        <p class="text-sm text-red-700 font-bold">Please correct the following errors:</p>
                    </div>
                    <% for (String err : errors) { %>
                        <p class="text-xs text-red-600 pl-6">&bull; <%= escHtml(err) %></p>
                    <% } %>
                </div>
            <% } %>

            <!-- Form Container -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-6">
                <form id="registerForm" action="${pageContext.request.contextPath}/RegisterServlet" method="post" class="space-y-5">

                    <!-- GROUP 1: PERSONAL INFORMATION -->
                    <div class="rounded-xl border border-[#E0E0E0] bg-[#FAFAFB] p-4 space-y-4">
                        <p class="text-xs font-bold uppercase tracking-wider text-[#6B7280]">Personal Information</p>

                        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                            <!-- Full Name -->
                            <div class="md:col-span-2">
                                <label for="nameInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Full Name<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="text" id="nameInput" name="name" value="<%= escHtml(valName) %>" required
                                       placeholder="Ahmad Razif bin Zulkifli"
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                            </div>

                            <!-- Gender -->
                            <div>
                                <label for="genderSelect" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Gender<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <select id="genderSelect" name="gender" required
                                        class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                    <option value="">Select&hellip;</option>
                                    <option value="Male" <%= "Male".equals(valGender) ? "selected" : "" %>>Male</option>
                                    <option value="Female" <%= "Female".equals(valGender) ? "selected" : "" %>>Female</option>
                                </select>
                            </div>

                            <!-- Identification Type -->
                            <div>
                                <label for="idTypeSelect" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Identification Type<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <select id="idTypeSelect" name="idType" required onchange="updateIdLabel()"
                                        class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                                    <option value="">Select&hellip;</option>
                                    <option value="MyKad" <%= "MyKad".equals(valIdType) ? "selected" : "" %>>MyKad</option>
                                    <option value="Passport" <%= "Passport".equals(valIdType) ? "selected" : "" %>>Passport</option>
                                    <option value="Army ID" <%= "Army ID".equals(valIdType) ? "selected" : "" %>>Army ID</option>
                                    <option value="Police ID" <%= "Police ID".equals(valIdType) ? "selected" : "" %>>Police ID</option>
                                    <option value="Other" <%= "Other".equals(valIdType) ? "selected" : "" %>>Other</option>
                                </select>
                            </div>

                            <!-- Dynamic Identification Number -->
                            <div id="idNumberWrapper" class="<%= valIdType.isEmpty() ? "hidden" : "" %>">
                                <label id="idNumberLabel" for="idNumberInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Identification Number<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="text" id="idNumberInput" name="idNumber" value="<%= escHtml(valIdNum) %>" maxlength="20" required
                                       oninput="handleIdNumberInput()"
                                       placeholder="030702-08-0875"
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                            </div>

                            <!-- Age -->
                            <div id="ageWrapper" class="<%= valIdType.isEmpty() ? "md:col-span-2" : "" %>">
                                <label for="ageInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Age (18 &amp; above)<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="number" id="ageInput" name="age" value="<%= escHtml(valAge) %>" min="18" max="120" required
                                       placeholder="e.g. 28"
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                            </div>

                            <!-- Home Address -->
                            <div class="md:col-span-2">
                                <label for="addressInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Home Address<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <textarea id="addressInput" name="address" rows="2" required
                                          placeholder="No. 12, Jalan Maju 3, Puchong, 47810 Selangor"
                                          class="w-full px-4 py-3 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] resize-none"><%= escHtml(valAddress) %></textarea>
                            </div>
                        </div>
                    </div>

                    <!-- GROUP 2: CONTACT & ACCOUNT SECURITY -->
                    <div class="rounded-xl border border-[#E0E0E0] bg-[#FAFAFB] p-4 space-y-4">
                        <p class="text-xs font-bold uppercase tracking-wider text-[#6B7280]">Contact &amp; Account Security</p>

                        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                            <!-- Email Address -->
                            <div class="md:col-span-2">
                                <label for="emailInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Email Address<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="email" id="emailInput" name="email" value="<%= escHtml(valEmail) %>" required
                                       placeholder="you@example.com"
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                            </div>

                            <!-- Phone Number -->
                            <div class="md:col-span-2">
                                <label for="phoneInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Phone Number<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <input type="tel" id="phoneInput" name="phone" value="<%= escHtml(valPhone) %>" maxlength="13" required
                                       oninput="formatPhoneInput()"
                                       placeholder="012-3456789"
                                       class="w-full px-4 py-3 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                            </div>

                            <!-- Password -->
                            <div>
                                <label for="passwordInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Password<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <div class="relative">
                                    <input type="password" id="passwordInput" name="password" required
                                           oninput="validatePasswordRules()"
                                           placeholder="••••••••"
                                           class="w-full px-4 py-3 pr-11 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                                    <button type="button" onclick="togglePwd('passwordInput', 'eyeShow1', 'eyeHide1')"
                                            class="absolute right-3 top-1/2 -translate-y-1/2 text-[#6B7280] hover:text-[#333333] transition-colors">
                                        <i id="eyeShow1" data-lucide="eye" class="w-4 h-4"></i>
                                        <i id="eyeHide1" data-lucide="eye-off" class="w-4 h-4 hidden"></i>
                                    </button>
                                </div>
                            </div>

                            <!-- Confirm Password -->
                            <div>
                                <label for="confirmInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                                    Confirm Password<span class="text-red-500 ml-0.5">*</span>
                                </label>
                                <div class="relative">
                                    <input type="password" id="confirmInput" name="confirm" required
                                           oninput="validatePasswordRules()"
                                           placeholder="Re-enter password"
                                           class="w-full px-4 py-3 pr-11 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                                    <button type="button" onclick="togglePwd('confirmInput', 'eyeShow2', 'eyeHide2')"
                                            class="absolute right-3 top-1/2 -translate-y-1/2 text-[#6B7280] hover:text-[#333333] transition-colors">
                                        <i id="eyeShow2" data-lucide="eye" class="w-4 h-4"></i>
                                        <i id="eyeHide2" data-lucide="eye-off" class="w-4 h-4 hidden"></i>
                                    </button>
                                </div>
                            </div>

                            <!-- Password Requirements Checklist -->
                            <div id="pwdRulesBox" class="md:col-span-2 rounded-xl bg-white border border-[#E0E0E0] p-3.5 space-y-1.5 text-xs">
                                <p class="font-semibold text-[#333333] mb-1">Password requirements:</p>
                                <p id="pwdRuleLen" class="text-[#6B7280]">&#9675; At least 8 characters</p>
                                <p id="pwdRuleUpper" class="text-[#6B7280]">&#9675; At least 1 uppercase letter (A-Z)</p>
                                <p id="pwdRuleLower" class="text-[#6B7280]">&#9675; At least 1 lowercase letter (a-z)</p>
                                <p id="pwdRuleNum" class="text-[#6B7280]">&#9675; At least 1 number (0-9)</p>
                                <p id="pwdRuleSymbol" class="text-[#6B7280]">&#9675; At least 1 symbol (!@#$%^&amp;*()_+-=?)</p>
                                <p id="pwdRuleMatch" class="text-[#6B7280]">&#9675; Passwords match</p>
                            </div>
                        </div>
                    </div>

                    <!-- Action Buttons -->
                    <div class="mt-5 flex gap-3">
                        <button type="button" onclick="handleBack()"
                                class="px-5 py-3 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0] transition-colors">
                            Back to Login
                        </button>
                        <button type="submit"
                                class="flex-1 py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-all">
                            Create Account
                        </button>
                    </div>
                </form>
            </div>
        </div>
    </div>
<% } %>

    <script>
        lucide.createIcons();

        const ID_NUMBER_LABELS = {
            "MyKad": "MyKad Number",
            "Passport": "Passport Number",
            "Army ID": "Army Identification Number",
            "Police ID": "Police Identification Number",
            "Other": "Identification Number"
        };

        function updateIdLabel(clearValue) {
            if (typeof clearValue === 'undefined') clearValue = true;
            const idType = document.getElementById('idTypeSelect').value;
            const wrapper = document.getElementById('idNumberWrapper');
            const ageWrapper = document.getElementById('ageWrapper');
            const label = document.getElementById('idNumberLabel');
            const input = document.getElementById('idNumberInput');

            if (idType) {
                const labelText = ID_NUMBER_LABELS[idType] || "Identification Number";
                label.innerHTML = labelText + '<span class="text-red-500 ml-0.5">*</span>';
                input.placeholder = (idType === "MyKad") ? "030702-08-0875" : ("Enter your " + labelText.toLowerCase());
                wrapper.classList.remove('hidden');
                ageWrapper.classList.remove('md:col-span-2');
                if (clearValue) input.value = "";
            } else {
                wrapper.classList.add('hidden');
                ageWrapper.classList.add('md:col-span-2');
                if (clearValue) input.value = "";
            }
        }

        function formatMyKadValue(raw) {
            const digits = (raw || '').replace(/\D/g, '').slice(0, 12);
            if (digits.length <= 6) return digits;
            if (digits.length <= 8) return digits.slice(0, 6) + '-' + digits.slice(6);
            return digits.slice(0, 6) + '-' + digits.slice(6, 8) + '-' + digits.slice(8);
        }

        function autoCalcAgeFromMyKad() {
            const idType = document.getElementById('idTypeSelect').value;
            const idVal = document.getElementById('idNumberInput').value.replace(/\D/g, '');
            const ageInput = document.getElementById('ageInput');

            if (idType === 'MyKad' && idVal.length >= 2) {
                const yy = parseInt(idVal.substring(0, 2), 10);
                const currentYear = new Date().getFullYear();
                const currentYY = currentYear % 100;
                const fullYear = (yy <= currentYY) ? (2000 + yy) : (1900 + yy);
                const calculatedAge = currentYear - fullYear;
                if (calculatedAge >= 18 && calculatedAge <= 110) {
                    ageInput.value = calculatedAge;
                }
            }
        }

        function handleIdNumberInput() {
            const idType = document.getElementById('idTypeSelect').value;
            const input = document.getElementById('idNumberInput');
            if (idType === 'MyKad') {
                input.value = formatMyKadValue(input.value);
            }
            autoCalcAgeFromMyKad();
        }

        function formatPhoneInput() {
            const phoneEl = document.getElementById('phoneInput');
            if (!phoneEl) return;
            const digits = phoneEl.value.replace(/\D/g, '').slice(0, 11);
            if (digits.length <= 3) {
                phoneEl.value = digits;
            } else {
                phoneEl.value = digits.slice(0, 3) + '-' + digits.slice(3);
            }
        }

        function setRuleItem(elId, ok, text) {
            const el = document.getElementById(elId);
            if (!el) return;
            if (ok) {
                el.className = "text-emerald-600 font-semibold";
                el.innerHTML = "&#10003; " + text;
            } else {
                el.className = "text-[#6B7280]";
                el.innerHTML = "&#9675; " + text;
            }
        }

        function validatePasswordRules() {
            const pwdEl = document.getElementById('passwordInput');
            const confEl = document.getElementById('confirmInput');
            if (!pwdEl || !confEl) return false;

            const pwd = pwdEl.value;
            const conf = confEl.value;

            const hasLen = pwd.length >= 8;
            const hasUpper = /[A-Z]/.test(pwd);
            const hasLower = /[a-z]/.test(pwd);
            const hasNum = /[0-9]/.test(pwd);
            const hasSymbol = /[!@#$%^&*()_+\-=\[\]{};':"\\|,.<>/?~`]/.test(pwd);
            const isMatch = pwd.length > 0 && pwd === conf;

            setRuleItem('pwdRuleLen', hasLen, 'At least 8 characters');
            setRuleItem('pwdRuleUpper', hasUpper, 'At least 1 uppercase letter (A-Z)');
            setRuleItem('pwdRuleLower', hasLower, 'At least 1 lowercase letter (a-z)');
            setRuleItem('pwdRuleNum', hasNum, 'At least 1 number (0-9)');
            setRuleItem('pwdRuleSymbol', hasSymbol, 'At least 1 symbol (!@#$%^&*()_+-=?)');
            setRuleItem('pwdRuleMatch', isMatch, 'Passwords match');

            return hasLen && hasUpper && hasLower && hasNum && hasSymbol && isMatch;
        }

        function togglePwd(inputId, showId, hideId) {
            const input = document.getElementById(inputId);
            const showIcon = document.getElementById(showId);
            const hideIcon = document.getElementById(hideId);
            if (input.type === 'password') {
                input.type = 'text';
                showIcon.classList.add('hidden');
                hideIcon.classList.remove('hidden');
            } else {
                input.type = 'password';
                showIcon.classList.remove('hidden');
                hideIcon.classList.add('hidden');
            }
        }

        function handleBack() {
            const fields = ['nameInput', 'genderSelect', 'idTypeSelect', 'idNumberInput', 'ageInput', 'addressInput', 'emailInput', 'phoneInput', 'passwordInput', 'confirmInput'];
            const isDirty = fields.some(function(id) {
                const el = document.getElementById(id);
                return el && el.value.trim() !== '';
            });

            if (isDirty) {
                document.getElementById('discardModal').classList.remove('hidden');
            } else {
                window.location.href = "${pageContext.request.contextPath}/login.jsp?tab=customer";
            }
        }

        function closeDiscardModal() {
            document.getElementById('discardModal').classList.add('hidden');
        }

        let resendCount = 0;
        function resendEmail() {
            resendCount++;
            document.getElementById('resendBtn').textContent = "Resend Verification Email (" + resendCount + ")";
            document.getElementById('resendStatus').classList.remove('hidden');
        }

        function completeVerification() {
            document.getElementById('stepVerify').classList.add('hidden');
            document.getElementById('stepVerified').classList.remove('hidden');
        }

        window.addEventListener('DOMContentLoaded', function() {
            const regForm = document.getElementById('registerForm');
            if (regForm) {
                regForm.addEventListener('submit', function(e) {
                    const idType = document.getElementById('idTypeSelect').value;
                    const idInput = document.getElementById('idNumberInput');
                    if (idType === 'MyKad') {
                        idInput.value = formatMyKadValue(idInput.value);
                    }
                    formatPhoneInput();

                    if (!validatePasswordRules()) {
                        e.preventDefault();
                        document.getElementById('passwordInput').focus();
                    }
                });
            }

            if (document.getElementById('idTypeSelect')) {
                updateIdLabel(false);
                handleIdNumberInput();
                formatPhoneInput();
                validatePasswordRules();
            }
        });
    </script>
</body>
</html>