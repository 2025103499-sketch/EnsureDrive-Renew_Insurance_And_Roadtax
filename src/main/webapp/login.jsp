<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="com.ensuredrive.controller.SocialLoginServlet" %>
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
                  .replace("\n", "");
    }
%>
<%
    String initialTab = request.getParameter("tab");
    if (initialTab == null || (!initialTab.equals("customer") && !initialTab.equals("admin"))) {
        Object attrTab = request.getAttribute("tab");
        initialTab = (attrTab != null) ? attrTab.toString() : "customer";
    }
    String errorMsg = (String) request.getAttribute("error");
    String successMsg = (String) request.getAttribute("success");
    String infoMsg = (String) request.getAttribute("info");
    String prefillEmail = (request.getAttribute("email") != null) ? request.getAttribute("email").toString() : "";
    boolean focusPassword = Boolean.TRUE.equals(request.getAttribute("focusPassword"));

    String googleClientId = SocialLoginServlet.getGoogleClientId();
    String facebookAppId = SocialLoginServlet.getFacebookAppId();
    boolean googleEnabled = googleClientId != null && !googleClientId.isEmpty();
    boolean facebookEnabled = facebookAppId != null && !facebookAppId.isEmpty();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Sign In - EnsureDrive</title>

    <!-- Google Fonts: Poppins, Inter & DM Mono -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=DM+Mono:wght@400;500&family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">

    <!-- Tailwind CSS CDN -->
    <script src="https://cdn.tailwindcss.com"></script>

    <!-- Lucide Icons CDN -->
    <script src="https://unpkg.com/lucide@latest"></script>

    <% if (googleEnabled) { %>
    <!-- Google Identity Services SDK -->
    <script src="https://accounts.google.com/gsi/client" async defer></script>
    <% } %>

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
        .font-mono-dm {
            font-family: 'DM Mono', monospace;
        }
    </style>
</head>
<body class="min-h-screen bg-[#F5F6F8] flex">

    <!-- ── Left Panel (Dark Branding & Features) ── -->
    <div class="hidden lg:flex lg:w-1/2 bg-[#202124] flex-col justify-between p-12 relative overflow-hidden">
        <div class="absolute inset-0 opacity-5 pointer-events-none">
            <div class="absolute top-20 left-20 w-96 h-96 bg-[#F5D001] rounded-full blur-3xl"></div>
            <div class="absolute bottom-20 right-10 w-64 h-64 bg-[#2878C7] rounded-full blur-3xl"></div>
        </div>

        <div class="relative z-10">
            <div class="mb-16">
                <!-- EnsureDrive Logo (Dark Mode) -->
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
                        <div class="font-poppins font-extrabold text-[15px] text-[#F5F6F8] leading-none">
                            Ensure<span class="text-[#2878C7]">Drive</span>
                        </div>
                        <div class="font-semibold text-[8.5px] text-white/50 tracking-[0.09em] uppercase mt-1">
                            Renew with Confidence
                        </div>
                    </div>
                </a>
            </div>

            <h1 class="font-poppins text-4xl font-bold text-white leading-tight mb-4">
                Renew Insurance &amp;<br />
                <span class="text-[#F5D001]">Road Tax</span><br />
                Effortlessly
            </h1>
            <p class="text-white/50 text-sm leading-relaxed max-w-sm">
                Submit your renewal request online. Our admin will review your details and send personalised insurance quotations via WhatsApp.
            </p>
        </div>

        <div class="relative z-10 grid grid-cols-2 gap-4">
            <div class="bg-white/5 rounded-xl p-4 flex items-center gap-3">
                <span class="text-xl">&#128203;</span>
                <span class="text-white/70 text-xs font-medium">Submit Renewal Online</span>
            </div>
            <div class="bg-white/5 rounded-xl p-4 flex items-center gap-3">
                <span class="text-xl">&#128242;</span>
                <span class="text-white/70 text-xs font-medium">WhatsApp Quotation</span>
            </div>
            <div class="bg-white/5 rounded-xl p-4 flex items-center gap-3">
                <span class="text-xl">&#128179;</span>
                <span class="text-white/70 text-xs font-medium">Secure Online Payment</span>
            </div>
            <div class="bg-white/5 rounded-xl p-4 flex items-center gap-3">
                <span class="text-xl">&#128202;</span>
                <span class="text-white/70 text-xs font-medium">Real-Time Status Tracker</span>
            </div>
        </div>
    </div>

    <!-- ── Right Panel (Login Form & Social SSO) ── -->
    <div class="flex-1 flex items-center justify-center p-8 overflow-y-auto">
        <div class="w-full max-w-md my-auto">
            <div class="mb-7">
                <a href="${pageContext.request.contextPath}/index.jsp"
                   class="inline-flex items-center gap-1.5 text-xs text-[#6B7280] hover:text-[#333333] mb-4 transition-colors">
                    <i data-lucide="chevron-left" class="w-3.5 h-3.5"></i> Back to Home
                </a>

                <!-- EnsureDrive Logo (Light Mode) -->
                <div class="mb-5 flex items-center gap-3">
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

                <h2 class="font-poppins text-2xl font-bold text-[#333333] mb-1">Welcome back</h2>
                <p class="text-[#6B7280] text-sm">Sign in to your EnsureDrive account</p>
            </div>

            <!-- Role Switch Tabs -->
            <div class="flex bg-[#ECEDEF] rounded-xl p-1 mb-6">
                <button type="button" id="tabCustomer" onclick="switchTab('customer')"
                        class="flex-1 py-2 rounded-lg text-sm font-semibold transition-all bg-white text-[#333333] shadow-sm">
                    Customer
                </button>
                <button type="button" id="tabAdmin" onclick="switchTab('admin')"
                        class="flex-1 py-2 rounded-lg text-sm font-semibold transition-all text-[#6B7280]">
                    Administrator
                </button>
            </div>

            <!-- Success Message (e.g. after Registration or Logout) -->
            <% if (successMsg != null && !successMsg.isEmpty()) { %>
                <div class="mb-4 p-3 bg-emerald-50 border border-emerald-200 rounded-xl flex items-start gap-2">
                    <i data-lucide="check-circle" class="w-4 h-4 text-emerald-600 shrink-0 mt-0.5"></i>
                    <p class="text-sm text-emerald-700 font-medium"><%= escHtml(successMsg) %></p>
                </div>
            <% } %>

            <!-- Info Message (e.g. after Email-First lookup) -->
            <% if (infoMsg != null && !infoMsg.isEmpty()) { %>
                <div id="serverInfoBox" class="mb-4 p-3 bg-blue-50 border border-blue-200 rounded-xl flex items-start gap-2">
                    <i data-lucide="info" class="w-4 h-4 text-[#2878C7] shrink-0 mt-0.5"></i>
                    <p class="text-sm text-blue-800 font-medium"><%= escHtml(infoMsg) %></p>
                </div>
            <% } %>

            <!-- Error Message from LoginServlet / SocialLoginServlet -->
            <% if (errorMsg != null && !errorMsg.isEmpty()) { %>
                <div id="serverErrorBox" class="mb-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                    <div>
                        <p class="text-sm text-red-700"><%= escHtml(errorMsg) %></p>
                        <% if (errorMsg.contains("Account not found")) { %>
                            <a href="${pageContext.request.contextPath}/register.jsp"
                               class="inline-block mt-1.5 text-xs font-bold text-[#333333] underline">
                                Register Account
                            </a>
                        <% } %>
                    </div>
                </div>
            <% } %>

            <!-- Client-Side Error Box (for Social Login SDK messages) -->
            <div id="clientErrorBox" class="hidden mb-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2">
                <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                <p id="clientErrorText" class="text-sm text-red-700"></p>
            </div>

            <!-- Standard Login Form (POST to LoginServlet) -->
            <form action="${pageContext.request.contextPath}/LoginServlet" method="post" class="space-y-4">
                <input type="hidden" name="role" id="roleInput" value="<%= escHtml(initialTab) %>" />

                <div>
                    <label for="emailInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Email Address</label>
                    <input type="email" id="emailInput" name="email" value="<%= escHtml(prefillEmail) %>" required
                           class="w-full px-4 py-3 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]"
                           placeholder="e.g. EnsureDrive@gmail.com" />
                </div>

                <div>
                    <label for="passwordInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                        Password<span class="text-red-500 ml-0.5">*</span>
                    </label>
                    <div class="relative">
                        <input type="password" id="passwordInput" name="password" required
                               placeholder="Enter your password"
                               class="w-full px-4 py-3 pr-11 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                        <button type="button" onclick="togglePasswordVisibility()" aria-label="Toggle password visibility"
                                class="absolute right-3 top-1/2 -translate-y-1/2 text-[#6B7280] hover:text-[#333333] transition-colors">
                            <i id="eyeIconShow" data-lucide="eye" class="w-4 h-4"></i>
                            <i id="eyeIconHide" data-lucide="eye-off" class="w-4 h-4 hidden"></i>
                        </button>
                    </div>
                </div>

                <button type="submit"
                        class="w-full py-3 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all shadow-sm hover:shadow-md">
                    Sign In
                </button>
            </form>

            <!-- Hidden Form for Social Sign-In Token Submission (POST to SocialLoginServlet) -->
            <form id="socialLoginForm" action="${pageContext.request.contextPath}/SocialLoginServlet" method="post" class="hidden">
                <input type="hidden" name="provider" id="socialProviderInput" value="" />
                <input type="hidden" name="credential" id="socialCredentialInput" value="" />
                <input type="hidden" name="email" id="socialEmailInput" value="" />
            </form>

            <!-- Customer-only Links & Social Login Options -->
            <div id="customerLinks">
                <div class="mt-3 flex items-center justify-between text-xs">
                    <a href="${pageContext.request.contextPath}/forgot-password.jsp"
                       class="text-[#2878C7] font-semibold hover:underline">
                        Forgot Password?
                    </a>
                    <div>
                        <span class="text-[#6B7280]">New here? </span>
                        <a href="${pageContext.request.contextPath}/register.jsp"
                           class="font-semibold text-[#333333] hover:underline">
                            Register Account
                        </a>
                    </div>
                </div>

                <!-- Divider -->
                <div class="my-6 flex items-center gap-3">
                    <div class="flex-1 h-px bg-[rgba(32,33,36,0.12)]"></div>
                    <span class="text-[11px] font-semibold text-[#6B7280] uppercase tracking-wider">Or continue with</span>
                    <div class="flex-1 h-px bg-[rgba(32,33,36,0.12)]"></div>
                </div>

                <!-- Social / SSO Buttons -->
                <div class="space-y-3">
                    <% if (googleEnabled) { %>
                        <!-- Official Google Identity Services Button -->
                        <div id="googleBtnContainer" class="w-full flex justify-center min-h-[44px]"></div>
                    <% } else { %>
                        <!-- Fallback styled button shown until GOOGLE_CLIENT_ID is configured -->
                        <button type="button" onclick="handleGoogleFallback()"
                                class="w-full py-3 px-4 bg-[#202124] hover:bg-black text-white font-semibold rounded-xl text-sm transition-all border border-[#333740] flex items-center justify-center gap-3">
                            <svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true">
                                <path fill="#EA4335" d="M12 5.04c1.64 0 3.11.56 4.27 1.66l3.2-3.2C17.54 1.69 14.97.6 12 .6 7.31.6 3.26 3.29 1.29 7.21l3.73 2.89C5.9 7.45 8.7 5.04 12 5.04z"/>
                                <path fill="#4285F4" d="M23.49 12.27c0-.79-.07-1.54-.19-2.27H12v4.51h6.47c-.29 1.48-1.14 2.73-2.4 3.58l3.71 2.88c2.16-2 3.71-4.95 3.71-8.7z"/>
                                <path fill="#FBBC05" d="M5.02 14.1a7.17 7.17 0 0 1-.37-2.1c0-.73.13-1.44.37-2.1L1.29 7.01A11.4 11.4 0 0 0 .6 12c0 1.84.44 3.58 1.22 5.11l3.2-3.01z"/>
                                <path fill="#34A853" d="M12 23.4c3.24 0 5.95-1.07 7.93-2.91l-3.71-2.88c-1.07.72-2.45 1.15-4.22 1.15-3.3 0-6.1-2.41-6.98-5.65l-3.73 2.89C3.26 20.71 7.31 23.4 12 23.4z"/>
                            </svg>
                            <span>Continue with Google</span>
                        </button>
                    <% } %>

                    <!-- Facebook Sign-In Button -->
                    <button type="button" onclick="handleFacebookLogin()"
                            class="w-full py-3 px-4 bg-[#202124] hover:bg-black text-white font-semibold rounded-xl text-sm transition-all border border-[#333740] flex items-center justify-center gap-3">
                        <svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true">
                            <circle cx="12" cy="12" r="11" fill="#1877F2"/>
                            <path fill="#FFFFFF" d="M15.12 12.66l.44-2.89h-2.77V7.89c0-.79.39-1.56 1.63-1.56h1.26V3.87s-1.14-.2-2.24-.2c-2.28 0-3.77 1.38-3.77 3.89v2.21H7.14v2.89h2.53v6.99a10.1 10.1 0 0 0 3.12 0v-6.99h2.33z"/>
                        </svg>
                        <span>Continue with Facebook</span>
                    </button>

                    <!-- Email-First Continuation Button -->
                    <button type="button" onclick="openEmailModal()"
                            class="w-full py-3 px-4 bg-[#202124] hover:bg-black text-white font-semibold rounded-xl text-sm transition-all border border-[#333740] flex items-center justify-center gap-3">
                        <i data-lucide="mail" class="w-[18px] h-[18px] text-white"></i>
                        <span>Continue with email</span>
                    </button>
                </div>

                <!-- Continue Another Way Toggle -->
                <div class="mt-4 text-center">
                    <button type="button" onclick="toggleOtherWays()"
                            class="text-sm font-semibold text-[#333333] hover:text-[#2878C7] transition-colors">
                        Continue another way
                    </button>

                    <div id="otherWaysPanel" class="hidden mt-3 p-3.5 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-left space-y-2 text-xs">
                        <button type="button" onclick="focusStandardLogin()"
                                class="w-full flex items-center gap-2 px-3 py-2 rounded-lg hover:bg-[#F5F6F8] text-[#333333] font-medium">
                            <i data-lucide="key-round" class="w-4 h-4 text-[#2878C7]"></i>
                            <span>Sign in with Email &amp; Password</span>
                        </button>
                        <a href="${pageContext.request.contextPath}/register.jsp"
                           class="w-full flex items-center gap-2 px-3 py-2 rounded-lg hover:bg-[#F5F6F8] text-[#333333] font-medium">
                            <i data-lucide="user-plus" class="w-4 h-4 text-emerald-600"></i>
                            <span>Create a new EnsureDrive account</span>
                        </a>
                        <a href="${pageContext.request.contextPath}/forgot-password.jsp"
                           class="w-full flex items-center gap-2 px-3 py-2 rounded-lg hover:bg-[#F5F6F8] text-[#333333] font-medium">
                            <i data-lucide="shield-question" class="w-4 h-4 text-amber-600"></i>
                            <span>Reset forgotten password</span>
                        </a>
                    </div>
                </div>
            </div>

            <!-- Admin-only Placeholder Container (prevents null DOM references) -->
            <div id="adminLinks" class="hidden mt-4 text-center text-xs text-[#6B7280]">
                Authorized EnsureDrive administrators and staff only.
            </div>
        </div>
    </div>

    <!-- ── Continue with Email Modal ── -->
    <div id="emailModal" class="hidden fixed inset-0 z-50 bg-black/50 backdrop-blur-sm flex items-center justify-center p-4">
        <div class="bg-white rounded-2xl shadow-xl border border-[rgba(32,33,36,0.1)] p-6 w-full max-w-sm">
            <div class="flex items-center justify-between mb-3">
                <h3 class="font-poppins text-lg font-bold text-[#202124]">Continue with email</h3>
                <button type="button" onclick="closeEmailModal()" class="text-[#6B7280] hover:text-[#202124]">
                    <i data-lucide="x" class="w-5 h-5"></i>
                </button>
            </div>
            <p class="text-xs text-[#6B7280] mb-4">
                Enter your email address. If you already have an account, we will prompt you for your password; otherwise, we will guide you through registration.
            </p>
            <div class="space-y-3">
                <div>
                    <label for="modalEmailInput" class="text-xs font-semibold text-[#333333] block mb-1">Email Address</label>
                    <input type="email" id="modalEmailInput" placeholder="you@example.com"
                           class="w-full px-3.5 py-2.5 bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7]" />
                </div>
                <p id="modalEmailError" class="hidden text-xs text-red-600 font-medium"></p>
                <div class="flex gap-2 pt-1">
                    <button type="button" onclick="closeEmailModal()"
                            class="flex-1 py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#E0E0E0]">
                        Cancel
                    </button>
                    <button type="button" onclick="submitEmailContinue()"
                            class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00]">
                        Continue
                    </button>
                </div>
            </div>
        </div>
    </div>

    <script>
        lucide.createIcons();

        const GOOGLE_CLIENT_ID = '<%= escJs(googleClientId) %>';
        const FACEBOOK_APP_ID = '<%= escJs(facebookAppId) %>';
        const GOOGLE_ENABLED = <%= googleEnabled %>;
        const FACEBOOK_ENABLED = <%= facebookEnabled %>;
        const SHOULD_FOCUS_PASSWORD = <%= focusPassword %>;

        function showClientError(msg) {
            const box = document.getElementById('clientErrorBox');
            const text = document.getElementById('clientErrorText');
            const serverErr = document.getElementById('serverErrorBox');
            if (serverErr) serverErr.classList.add('hidden');
            text.textContent = msg;
            box.classList.remove('hidden');
            lucide.createIcons();
        }

        function hideClientError() {
            const box = document.getElementById('clientErrorBox');
            if (box) box.classList.add('hidden');
        }

        function switchTab(role, clearInputs) {
            if (typeof clearInputs === 'undefined') clearInputs = true;

            const roleInput = document.getElementById('roleInput');
            const tabCustomer = document.getElementById('tabCustomer');
            const tabAdmin = document.getElementById('tabAdmin');
            const customerLinks = document.getElementById('customerLinks');
            const adminLinks = document.getElementById('adminLinks');
            const emailInput = document.getElementById('emailInput');
            const passwordInput = document.getElementById('passwordInput');

            roleInput.value = role;

            if (role === 'admin') {
                tabAdmin.className = "flex-1 py-2 rounded-lg text-sm font-semibold transition-all bg-white text-[#333333] shadow-sm";
                tabCustomer.className = "flex-1 py-2 rounded-lg text-sm font-semibold transition-all text-[#6B7280]";
                if (customerLinks) customerLinks.classList.add('hidden');
                if (adminLinks) adminLinks.classList.remove('hidden');
                emailInput.placeholder = "Administrator email";
                passwordInput.placeholder = "Administrator password";
            } else {
                tabCustomer.className = "flex-1 py-2 rounded-lg text-sm font-semibold transition-all bg-white text-[#333333] shadow-sm";
                tabAdmin.className = "flex-1 py-2 rounded-lg text-sm font-semibold transition-all text-[#6B7280]";
                if (adminLinks) adminLinks.classList.add('hidden');
                if (customerLinks) customerLinks.classList.remove('hidden');
                emailInput.placeholder = "e.g. EnsureDrive@gmail.com";
                passwordInput.placeholder = "Enter your password";
            }

            if (clearInputs) {
                emailInput.value = "";
                passwordInput.value = "";
                hideClientError();
                const errBox = document.getElementById('serverErrorBox');
                const infoBox = document.getElementById('serverInfoBox');
                if (errBox) errBox.classList.add('hidden');
                if (infoBox) infoBox.classList.add('hidden');
            }
        }

        function togglePasswordVisibility() {
            const pwdInput = document.getElementById('passwordInput');
            const eyeShow = document.getElementById('eyeIconShow');
            const eyeHide = document.getElementById('eyeIconHide');

            if (pwdInput.type === 'password') {
                pwdInput.type = 'text';
                eyeShow.classList.add('hidden');
                eyeHide.classList.remove('hidden');
            } else {
                pwdInput.type = 'password';
                eyeShow.classList.remove('hidden');
                eyeHide.classList.add('hidden');
            }
        }

        // Google Identity Services Callback
        function handleGoogleCredentialResponse(response) {
            if (!response || !response.credential) {
                showClientError("Google authentication failed: No credential received.");
                return;
            }
            document.getElementById('socialProviderInput').value = 'google';
            document.getElementById('socialCredentialInput').value = response.credential;
            document.getElementById('socialEmailInput').value = '';
            document.getElementById('socialLoginForm').submit();
        }

        function initGoogleButton() {
            if (!GOOGLE_ENABLED) return;
            if (!window.google || !google.accounts || !google.accounts.id) {
                setTimeout(initGoogleButton, 250);
                return;
            }
            try {
                google.accounts.id.initialize({
                    client_id: GOOGLE_CLIENT_ID,
                    callback: handleGoogleCredentialResponse,
                    auto_select: false
                });
                const container = document.getElementById('googleBtnContainer');
                if (container) {
                    const width = Math.min(400, container.parentElement.offsetWidth || 380);
                    google.accounts.id.renderButton(container, {
                        type: 'standard',
                        theme: 'filled_black',
                        size: 'large',
                        text: 'continue_with',
                        shape: 'rectangular',
                        logo_alignment: 'left',
                        width: width
                    });
                }
            } catch (err) {
                showClientError("Failed to initialize Google Sign-In: " + err.message);
            }
        }

        function handleGoogleFallback() {
            showClientError("Google Sign-In is not configured yet. Please set the GOOGLE_CLIENT_ID environment variable on the server or sign in with your email and password.");
        }

        // Facebook SDK Initialization & Sign-In
        window.fbAsyncInit = function() {
            if (!FACEBOOK_ENABLED || !window.FB) return;
            FB.init({
                appId: FACEBOOK_APP_ID,
                cookie: false,
                xfbml: false,
                version: 'v21.0'
            });
        };

        if (FACEBOOK_ENABLED) {
            (function(d, s, id) {
                var js, fjs = d.getElementsByTagName(s)[0];
                if (d.getElementById(id)) return;
                js = d.createElement(s);
                js.id = id;
                js.src = "https://connect.facebook.net/en_US/sdk.js";
                fjs.parentNode.insertBefore(js, fjs);
            }(document, 'script', 'facebook-jssdk'));
        }

        function handleFacebookLogin() {
            hideClientError();
            if (!FACEBOOK_ENABLED) {
                showClientError("Facebook Sign-In is not configured yet. Please set the FACEBOOK_APP_ID environment variable on the server or sign in with your email and password.");
                return;
            }
            if (!window.FB) {
                showClientError("Facebook SDK is still loading or blocked by your browser. Please try again.");
                return;
            }
            FB.login(function(response) {
                if (response && response.authResponse && response.authResponse.accessToken) {
                    document.getElementById('socialProviderInput').value = 'facebook';
                    document.getElementById('socialCredentialInput').value = response.authResponse.accessToken;
                    document.getElementById('socialEmailInput').value = '';
                    document.getElementById('socialLoginForm').submit();
                } else {
                    showClientError("Facebook Sign-In was cancelled or failed. Please try again.");
                }
            }, { scope: 'public_profile,email' });
        }

        // Email-First Modal Handlers
        function openEmailModal() {
            hideClientError();
            document.getElementById('modalEmailError').classList.add('hidden');
            const currentEmail = document.getElementById('emailInput').value.trim();
            document.getElementById('modalEmailInput').value = currentEmail;
            document.getElementById('emailModal').classList.remove('hidden');
            setTimeout(function() {
                document.getElementById('modalEmailInput').focus();
            }, 50);
        }

        function closeEmailModal() {
            document.getElementById('emailModal').classList.add('hidden');
        }

        function submitEmailContinue() {
            const emailVal = document.getElementById('modalEmailInput').value.trim();
            const errEl = document.getElementById('modalEmailError');
            const emailRegex = /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/;

            if (!emailRegex.test(emailVal)) {
                errEl.textContent = "Please enter a valid email address.";
                errEl.classList.remove('hidden');
                return;
            }

            errEl.classList.add('hidden');
            document.getElementById('socialProviderInput').value = 'email';
            document.getElementById('socialCredentialInput').value = '';
            document.getElementById('socialEmailInput').value = emailVal;
            document.getElementById('socialLoginForm').submit();
        }

        function toggleOtherWays() {
            document.getElementById('otherWaysPanel').classList.toggle('hidden');
        }

        function focusStandardLogin() {
            document.getElementById('otherWaysPanel').classList.add('hidden');
            document.getElementById('emailInput').focus();
        }

        window.addEventListener('DOMContentLoaded', function() {
            switchTab('<%= escJs(initialTab) %>', false);
            if (GOOGLE_ENABLED) {
                initGoogleButton();
            }
            if (SHOULD_FOCUS_PASSWORD) {
                const pwdEl = document.getElementById('passwordInput');
                if (pwdEl) pwdEl.focus();
            }
            const modalInput = document.getElementById('modalEmailInput');
            if (modalInput) {
                modalInput.addEventListener('keydown', function(e) {
                    if (e.key === 'Enter') {
                        e.preventDefault();
                        submitEmailContinue();
                    }
                });
            }
        });
    </script>
</body>
</html>