<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.List" %>
<%
    String step = (request.getAttribute("step") != null) ? request.getAttribute("step").toString() : "email";
    String email = (request.getAttribute("email") != null) ? request.getAttribute("email").toString() : "";
    String emailError = (String) request.getAttribute("emailError");
    @SuppressWarnings("unchecked")
    List<String> pwErrors = (List<String>) request.getAttribute("pwErrors");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Forgot Password - EnsureDrive</title>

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
    <link rel="icon" type="image/svg+xml" href="${pageContext.request.contextPath}/assets/favicon.svg" />
</head>
<body class="min-h-screen bg-[#F5F6F8] flex items-center justify-center p-6">

    <div class="w-full max-w-md">
        <!-- Back to Login -->
        <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
           class="inline-flex items-center gap-1.5 text-xs text-[#6B7280] hover:text-[#333333] mb-6 transition-colors">
            <i data-lucide="chevron-left" class="w-3.5 h-3.5"></i> Back to Login
        </a>

        <!-- EnsureDrive Logo -->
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

        <% if ("email".equals(step)) { %>
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <!-- STEP 1: ENTER REGISTERED EMAIL                                     -->
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <div class="bg-white rounded-2xl p-8 shadow-sm border border-[rgba(32,33,36,0.08)]">
            <h2 class="font-poppins text-xl font-bold text-[#333333] mb-1">Forgot Password</h2>
            <p class="text-[#6B7280] text-sm mb-6">Enter your registered email address and we will send you a password reset link.</p>

            <form action="${pageContext.request.contextPath}/ForgotPasswordServlet" method="post" class="space-y-4">
                <input type="hidden" name="action" value="verifyEmail" />
                <div>
                    <label for="emailInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Email Address</label>
                    <input type="email" id="emailInput" name="email" value="<%= email %>" required
                           placeholder="Enter your registered email"
                           class="w-full px-4 py-3 bg-[#F5F6F8] border rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] <%= (emailError != null && !emailError.isEmpty()) ? "border-red-400 bg-red-50" : "border-[rgba(32,33,36,0.12)]" %>" />
                    <% if (emailError != null && !emailError.isEmpty()) { %>
                        <p class="text-xs text-red-600 mt-1.5 flex items-center gap-1">
                            <i data-lucide="alert-circle" class="w-3 h-3 shrink-0"></i>
                            <span><%= emailError %></span>
                        </p>
                    <% } %>
                </div>
                <button type="submit"
                        class="w-full py-3 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all">
                    Send Reset Link
                </button>
            </form>
        </div>

        <% } else if ("sent".equals(step)) { %>
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <!-- STEP 2: RESET LINK SENT                                            -->
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <div class="bg-white rounded-2xl p-8 shadow-sm border border-[rgba(32,33,36,0.08)] text-center">
            <div class="w-16 h-16 bg-blue-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <i data-lucide="mail" class="w-6 h-6 text-blue-600"></i>
            </div>
            <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">Reset Link Sent</h2>
            <p class="text-[#6B7280] text-sm mb-2">A password reset link has been sent to:</p>
            <p class="text-[#333333] font-semibold text-sm mb-6"><%= email %></p>
            <p class="text-[#6B7280] text-xs mb-6">For this system, click below to proceed directly to the reset page.</p>

            <form action="${pageContext.request.contextPath}/ForgotPasswordServlet" method="post" class="mb-3">
                <input type="hidden" name="action" value="openReset" />
                <input type="hidden" name="email" value="<%= email %>" />
                <button type="submit"
                        class="w-full py-3 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all">
                    Proceed to Reset Password
                </button>
            </form>

            <a href="${pageContext.request.contextPath}/forgot-password.jsp"
               class="text-sm text-[#6B7280] hover:text-[#333333]">
                Resend Link
            </a>
        </div>

        <% } else if ("reset".equals(step)) { %>
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <!-- STEP 3: CREATE NEW PASSWORD                                        -->
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <div class="bg-white rounded-2xl p-8 shadow-sm border border-[rgba(32,33,36,0.08)]">
            <h2 class="font-poppins text-xl font-bold text-[#333333] mb-1">Create New Password</h2>
            <p class="text-[#6B7280] text-sm mb-6">
                Enter and confirm your new password for <span class="font-semibold text-[#333333]"><%= email %></span>
            </p>

            <form action="${pageContext.request.contextPath}/ForgotPasswordServlet" method="post" class="space-y-4">
                <input type="hidden" name="action" value="resetPassword" />
                <input type="hidden" name="email" value="<%= email %>" />

                <!-- New Password -->
                <div>
                    <label for="newPwInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                        New Password<span class="text-red-500 ml-0.5">*</span>
                    </label>
                    <div class="relative">
                        <input type="password" id="newPwInput" name="newPassword" required
                               placeholder="At least 8 characters"
                               class="w-full px-4 py-3 pr-11 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                        <button type="button" onclick="togglePwd('newPwInput', 'eyeShow1', 'eyeHide1')"
                                class="absolute right-3 top-1/2 -translate-y-1/2 text-[#6B7280] hover:text-[#333333] transition-colors">
                            <i id="eyeShow1" data-lucide="eye" class="w-4 h-4"></i>
                            <i id="eyeHide1" data-lucide="eye-off" class="w-4 h-4 hidden"></i>
                        </button>
                    </div>
                </div>

                <!-- Confirm New Password -->
                <div>
                    <label for="confirmPwInput" class="text-sm font-semibold text-[#333333] block mb-1.5">
                        Confirm New Password<span class="text-red-500 ml-0.5">*</span>
                    </label>
                    <div class="relative">
                        <input type="password" id="confirmPwInput" name="confirmPassword" required
                               placeholder="Re-enter your new password"
                               class="w-full px-4 py-3 pr-11 bg-[#F5F6F8] border border-[#E0E0E0] rounded-xl text-sm focus:outline-none focus:ring-2 focus:ring-[#2878C7] transition" />
                        <button type="button" onclick="togglePwd('confirmPwInput', 'eyeShow2', 'eyeHide2')"
                                class="absolute right-3 top-1/2 -translate-y-1/2 text-[#6B7280] hover:text-[#333333] transition-colors">
                            <i id="eyeShow2" data-lucide="eye" class="w-4 h-4"></i>
                            <i id="eyeHide2" data-lucide="eye-off" class="w-4 h-4 hidden"></i>
                        </button>
                    </div>
                </div>

                <!-- Password Policy Error Box -->
                <% if (pwErrors != null && !pwErrors.isEmpty()) { %>
                    <div class="bg-red-50 border border-red-200 rounded-xl p-3 space-y-1">
                        <% for (String err : pwErrors) { %>
                            <p class="text-xs text-red-600 flex items-center gap-1">
                                <i data-lucide="alert-circle" class="w-3 h-3 shrink-0"></i>
                                <span><%= err %></span>
                            </p>
                        <% } %>
                    </div>
                <% } %>

                <button type="submit"
                        class="w-full py-3 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all">
                    Reset Password
                </button>
            </form>
        </div>

        <% } else if ("done".equals(step)) { %>
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <!-- STEP 4: PASSWORD RESET SUCCESSFUL                                  -->
        <!-- ══════════════════════════════════════════════════════════════════ -->
        <div class="bg-white rounded-2xl p-8 shadow-sm border border-[rgba(32,33,36,0.08)] text-center">
            <div class="w-16 h-16 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <i data-lucide="check-circle" class="w-6 h-6 text-emerald-600"></i>
            </div>
            <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">Password Reset Successful</h2>
            <p class="text-[#6B7280] text-sm mb-6">Your password has been reset successfully. You can now log in with your new password.</p>
            <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
               class="block w-full py-3 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold rounded-xl text-sm transition-all">
                Back to Login
            </a>
        </div>
        <% } %>

    </div>

    <script>
        lucide.createIcons();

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
    </script>
</body>
</html>