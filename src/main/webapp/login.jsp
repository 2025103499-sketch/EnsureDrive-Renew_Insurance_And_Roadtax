<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    String initialTab = request.getParameter("tab");
    if (initialTab == null || (!initialTab.equals("customer") && !initialTab.equals("admin"))) {
        Object attrTab = request.getAttribute("tab");
        initialTab = (attrTab != null) ? attrTab.toString() : "customer";
    }
    String errorMsg = (String) request.getAttribute("error");
    String successMsg = (String) request.getAttribute("success");
    String prefillEmail = (request.getAttribute("email") != null) ? request.getAttribute("email").toString() : "";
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

    <!-- ── Right Panel (Login Form) ── -->
    <div class="flex-1 flex items-center justify-center p-8">
        <div class="w-full max-w-md">
            <div class="mb-8">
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
                    <p class="text-sm text-emerald-700 font-medium"><%= successMsg %></p>
                </div>
            <% } %>

            <!-- Error Message from LoginServlet -->
            <% if (errorMsg != null && !errorMsg.isEmpty()) { %>
                <div id="serverErrorBox" class="mb-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2">
                    <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0 mt-0.5"></i>
                    <div>
                        <p class="text-sm text-red-700"><%= errorMsg %></p>
                        <% if (errorMsg.contains("Account not found")) { %>
                            <a href="${pageContext.request.contextPath}/register.jsp"
                               class="inline-block mt-1.5 text-xs font-bold text-[#333333] underline">
                                Register Account
                            </a>
                        <% } %>
                    </div>
                </div>
            <% } %>

            <!-- Login Form (POST to LoginServlet) -->
            <form action="${pageContext.request.contextPath}/LoginServlet" method="post" class="space-y-4">
                <input type="hidden" name="role" id="roleInput" value="<%= initialTab %>" />

                <div>
                    <label for="emailInput" class="text-sm font-semibold text-[#333333] block mb-1.5">Email Address</label>
                    <input type="email" id="emailInput" name="email" value="<%= prefillEmail %>" required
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

            <!-- Customer-only Links -->
            <div id="customerLinks">
                <div class="mt-3 text-center">
                    <a href="${pageContext.request.contextPath}/forgot-password.jsp"
                       class="text-sm text-[#2878C7] font-semibold hover:underline">
                        Forgot Password?
                    </a>
                </div>

                <div class="mt-4 text-center">
                    <span class="text-sm text-[#6B7280]">New to EnsureDrive? </span>
                    <a href="${pageContext.request.contextPath}/register.jsp"
                       class="text-sm font-semibold text-[#333333] hover:underline">
                        Register Account
                    </a>
                </div>

                <!-- Customer Demo Helper -->
              
            </div>

            <!-- Admin-only Demo Helper -->
           

        </div>
    </div>

    <script>
        lucide.createIcons();

        function switchTab(role, clearInputs = true) {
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
                customerLinks.classList.add('hidden');
                adminLinks.classList.remove('hidden');
                emailInput.placeholder = "Administrator email";
                passwordInput.placeholder = "Administrator password";
            } else {
                tabCustomer.className = "flex-1 py-2 rounded-lg text-sm font-semibold transition-all bg-white text-[#333333] shadow-sm";
                tabAdmin.className = "flex-1 py-2 rounded-lg text-sm font-semibold transition-all text-[#6B7280]";
                adminLinks.classList.add('hidden');
                customerLinks.classList.remove('hidden');
                emailInput.placeholder = "e.g. EnsureDrive@gmail.com";
                passwordInput.placeholder = "Enter your password";
            }

            if (clearInputs) {
                emailInput.value = "";
                passwordInput.value = "";
                const errBox = document.getElementById('serverErrorBox');
                if (errBox) errBox.classList.add('hidden');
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

        function toggleAdminCreds() {
            const box = document.getElementById('adminCredsBox');
            const txt = document.getElementById('adminCredsToggleText');
            const isHidden = box.classList.contains('hidden');

            if (isHidden) {
                box.classList.remove('hidden');
                txt.textContent = "Hide demo administrator credentials";
            } else {
                box.classList.add('hidden');
                txt.textContent = "Show demo administrator credentials";
            }
        }

        function fillCredential(inputId, value) {
            document.getElementById(inputId).value = value;
        }

        // Tetapkan tab awal berdasarkan parameter ?tab=customer atau ?tab=admin
        window.addEventListener('DOMContentLoaded', function() {
            switchTab('<%= initialTab %>', false);
        });
    </script>
</body>
</html>