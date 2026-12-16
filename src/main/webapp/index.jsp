<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en" class="scroll-smooth">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>EnsureDrive - Renew Insurance &amp; Roadtax</title>
    <meta name="description" content="EnsureDrive streamlines the renewal of insurance and road tax offering a user-friendly interface for customers and admins." />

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
    </style>
</head>
<body id="home" class="min-h-screen bg-[#F5F6F8]">

    <!-- ── Sticky Nav ── -->
    <header class="sticky top-0 z-50 bg-white/90 backdrop-blur-sm border-b border-[rgba(32,33,36,0.08)] shadow-sm">
        <div class="max-w-6xl mx-auto px-6 py-3 flex items-center justify-between gap-4">
            
            <!-- EnsureDrive Logo (Light Mode) -->
            <a href="#home" class="flex items-center gap-3">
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

            <!-- Desktop Nav Links -->
            <nav class="hidden md:flex items-center gap-6">
                <a href="#home" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Home</a>
                <a href="#about" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">About Us</a>
                <a href="#services" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Services</a>
                <a href="#process" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">How It Works</a>
                <a href="#contact" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Contact Us</a>
				<a href="${pageContext.request.contextPath}/api-console.jsp" class="text-sm font-bold text-[#2878C7] hover:text-[#202124] transition-colors">Web API</a>
            </nav>

            <!-- Desktop CTA Buttons -->
            <div class="hidden md:flex items-center gap-2">
                <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
                   class="px-4 py-2 text-sm font-semibold text-[#333333] bg-[#ECEDEF] rounded-xl hover:bg-[#F5D001]/30 transition-all">
                    Customer Login
                </a>
                <a href="${pageContext.request.contextPath}/register.jsp"
                   class="px-4 py-2 text-sm font-bold text-[#202124] bg-[#F5D001] rounded-xl hover:bg-[#E0BD00] transition-all">
                    Register Account
                </a>
                <a href="${pageContext.request.contextPath}/login.jsp?tab=admin"
                   class="px-4 py-2 text-sm font-semibold text-white bg-[#202124] rounded-xl hover:bg-black transition-all">
                    Admin Login
                </a>
            </div>

            <!-- Mobile Menu Button -->
            <button id="mobileMenuBtn" type="button" aria-label="Toggle navigation" aria-expanded="false"
                    class="md:hidden p-2 text-[#333333]" onclick="toggleMobileMenu()">
                <i id="menuIconOpen" data-lucide="menu" class="w-5 h-5"></i>
                <i id="menuIconClose" data-lucide="x" class="w-5 h-5 hidden"></i>
            </button>
        </div>

        <!-- Mobile Menu Drawer -->
        <div id="mobileMenu" class="hidden md:hidden bg-white border-t border-[rgba(32,33,36,0.08)] px-6 py-4 space-y-3">
            <a href="#home" onclick="closeMobileMenu()" class="block text-sm font-medium text-[#6B7280] py-1">Home</a>
            <a href="#about" onclick="closeMobileMenu()" class="block text-sm font-medium text-[#6B7280] py-1">About Us</a>
            <a href="#services" onclick="closeMobileMenu()" class="block text-sm font-medium text-[#6B7280] py-1">Services</a>
            <a href="#process" onclick="closeMobileMenu()" class="block text-sm font-medium text-[#6B7280] py-1">How It Works</a>
            <a href="#contact" onclick="closeMobileMenu()" class="block text-sm font-medium text-[#6B7280] py-1">Contact Us</a>
<a href="${pageContext.request.contextPath}/api-console.jsp" onclick="closeMobileMenu()" class="block text-sm font-bold text-[#2878C7] py-1">Web API</a>
            <div class="pt-3 border-t border-[rgba(32,33,36,0.08)] space-y-2">
                <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
                   class="block text-center w-full py-2.5 bg-[#ECEDEF] text-[#333333] font-semibold rounded-xl text-sm">
                    Customer Login
                </a>
                <a href="${pageContext.request.contextPath}/register.jsp"
                   class="block text-center w-full py-2.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm">
                    Register Account
                </a>
                <a href="${pageContext.request.contextPath}/login.jsp?tab=admin"
                   class="block text-center w-full py-2.5 bg-[#202124] text-white font-semibold rounded-xl text-sm">
                    Admin Login
                </a>
            </div>
        </div>
    </header>

    <!-- ── Hero Section ── -->
    <section class="bg-[#202124] text-white relative overflow-hidden">
        <div class="absolute inset-0 opacity-[0.06] pointer-events-none">
            <div class="absolute top-0 right-0 w-[500px] h-[500px] bg-[#F5D001] rounded-full blur-3xl"></div>
            <div class="absolute bottom-0 left-0 w-[300px] h-[300px] bg-[#2878C7] rounded-full blur-3xl"></div>
        </div>
        <div class="relative z-10 max-w-6xl mx-auto px-6 py-24 md:py-32 grid md:grid-cols-2 gap-12 items-center">
            <div>
                <div class="inline-flex items-center gap-2 px-3 py-1.5 bg-[#F5D001]/15 border border-[#F5D001]/30 rounded-full text-xs font-semibold text-[#F5D001] mb-6">
                    <span class="w-1.5 h-1.5 bg-[#F5D001] rounded-full animate-pulse"></span>
                    Malaysia&apos;s Insurance &amp; Road Tax Online Platform
                </div>
                <h1 class="font-poppins text-4xl md:text-5xl font-bold leading-[1.12] mb-5 tracking-[-0.03em]">
                    Your Vehicle Insurance &amp; Road Tax Renewal
                    <span class="text-[#F5D001]">Made Easy.</span>
                </h1>
                <p class="text-white/60 text-base leading-relaxed mb-8 max-w-md">
                    Renew your vehicle insurance and road tax conveniently through EnsureDrive. Submit your application, track your renewal status, make payments, and access your documents — all in one place.
                </p>
                <div class="flex flex-wrap gap-3">
                    <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
                       class="px-7 py-3.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl hover:bg-[#E0BD00] transition-all shadow-lg shadow-[#F5D001]/20 text-sm">
                        Apply for Renewal
                    </a>
                    <a href="#services"
                       class="px-7 py-3.5 bg-white/10 text-white font-semibold rounded-xl hover:bg-white/15 transition-all text-sm border border-white/20">
                        Learn More
                    </a>
                </div>
            </div>

            <!-- Hero Visual -->
            <div class="hidden md:flex items-center justify-center">
                <div class="relative w-80 h-80">
                    <div class="absolute inset-0 bg-[#F5D001]/10 rounded-full"></div>
                    <div class="absolute inset-8 bg-[#F5D001]/15 rounded-full"></div>
                    <div class="absolute inset-0 flex items-center justify-center">
                        <div class="text-center">
                            <div class="w-24 h-24 bg-[#F5D001] rounded-3xl flex items-center justify-center mx-auto mb-4 shadow-xl shadow-[#F5D001]/30">
                                <!-- Compact EnsureDrive Icon -->
                                <svg width="34" height="34" viewBox="0 0 40 40" fill="none" class="shrink-0">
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
                            </div>
                            <div class="grid grid-cols-2 gap-3 mt-4">
                                <div class="bg-white/10 rounded-xl p-3 text-center">
                                    <i data-lucide="shield-check" class="w-5 h-5 mx-auto text-[#FFF3A3]"></i>
                                    <div class="text-xs text-white/70 mt-1 font-medium">Insurance</div>
                                </div>
                                <div class="bg-white/10 rounded-xl p-3 text-center">
                                    <i data-lucide="file-check-2" class="w-5 h-5 mx-auto text-[#FFF3A3]"></i>
                                    <div class="text-xs text-white/70 mt-1 font-medium">Road Tax</div>
                                </div>
                                <div class="bg-white/10 rounded-xl p-3 text-center">
                                    <i data-lucide="credit-card" class="w-5 h-5 mx-auto text-[#FFF3A3]"></i>
                                    <div class="text-xs text-white/70 mt-1 font-medium">Payment</div>
                                </div>
                                <div class="bg-white/10 rounded-xl p-3 text-center">
                                    <i data-lucide="activity" class="w-5 h-5 mx-auto text-[#FFF3A3]"></i>
                                    <div class="text-xs text-white/70 mt-1 font-medium">Tracking</div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>

    <!-- ── Services Section ── -->
    <section id="services" class="py-20 px-6 max-w-6xl mx-auto scroll-mt-20">
        <div class="text-center mb-12">
            <h2 class="font-poppins text-3xl font-bold text-[#333333] mb-3">Our Services</h2>
            <p class="text-[#6B7280] max-w-lg mx-auto text-sm leading-relaxed">
                Everything you need to manage your vehicle renewal in one seamless platform.
            </p>
        </div>
        <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5">
            <!-- Service 1 -->
            <div class="bg-white/70 backdrop-blur-md border border-white/60 rounded-2xl shadow-sm p-6 hover:shadow-md hover:-translate-y-0.5 transition-all group">
                <div class="w-12 h-12 rounded-2xl flex items-center justify-center mb-4 bg-[#F5D001]/25 text-[#202124]">
                    <i data-lucide="shield-check" class="w-[22px] h-[22px]" stroke-width="1.8"></i>
                </div>
                <h3 class="font-poppins font-bold text-[#333333] mb-2">Insurance Renewal</h3>
                <p class="text-sm text-[#6B7280] leading-relaxed">Renew your vehicle insurance conveniently through the system.</p>
            </div>
            <!-- Service 2 -->
            <div class="bg-white/70 backdrop-blur-md border border-white/60 rounded-2xl shadow-sm p-6 hover:shadow-md hover:-translate-y-0.5 transition-all group">
                <div class="w-12 h-12 rounded-2xl flex items-center justify-center mb-4 bg-[#2878C7]/10 text-[#2878C7]">
                    <i data-lucide="file-check-2" class="w-[22px] h-[22px]" stroke-width="1.8"></i>
                </div>
                <h3 class="font-poppins font-bold text-[#333333] mb-2">Road Tax Renewal</h3>
                <p class="text-sm text-[#6B7280] leading-relaxed">Manage your road tax renewal application in one place.</p>
            </div>
            <!-- Service 3 -->
            <div class="bg-white/70 backdrop-blur-md border border-white/60 rounded-2xl shadow-sm p-6 hover:shadow-md hover:-translate-y-0.5 transition-all group">
                <div class="w-12 h-12 rounded-2xl flex items-center justify-center mb-4 bg-[#202124]/10 text-[#333333]">
                    <i data-lucide="credit-card" class="w-[22px] h-[22px]" stroke-width="1.8"></i>
                </div>
                <h3 class="font-poppins font-bold text-[#333333] mb-2">Online Payment</h3>
                <p class="text-sm text-[#6B7280] leading-relaxed">Make secure payments for your renewal application online.</p>
            </div>
            <!-- Service 4 -->
            <div class="bg-white/70 backdrop-blur-md border border-white/60 rounded-2xl shadow-sm p-6 hover:shadow-md hover:-translate-y-0.5 transition-all group">
                <div class="w-12 h-12 rounded-2xl flex items-center justify-center mb-4 bg-[#F5D001]/25 text-[#202124]">
                    <i data-lucide="activity" class="w-[22px] h-[22px]" stroke-width="1.8"></i>
                </div>
                <h3 class="font-poppins font-bold text-[#333333] mb-2">Renewal Tracking</h3>
                <p class="text-sm text-[#6B7280] leading-relaxed">Track the real-time progress of your renewal application.</p>
            </div>
            <!-- Service 5 -->
            <div class="bg-white/70 backdrop-blur-md border border-white/60 rounded-2xl shadow-sm p-6 hover:shadow-md hover:-translate-y-0.5 transition-all group">
                <div class="w-12 h-12 rounded-2xl flex items-center justify-center mb-4 bg-[#2878C7]/10 text-[#2878C7]">
                    <i data-lucide="folder-down" class="w-[22px] h-[22px]" stroke-width="1.8"></i>
                </div>
                <h3 class="font-poppins font-bold text-[#333333] mb-2">Document Access</h3>
                <p class="text-sm text-[#6B7280] leading-relaxed">View and download documents uploaded by shop staff.</p>
            </div>
            <!-- Service 6 -->
            <div class="bg-white/70 backdrop-blur-md border border-white/60 rounded-2xl shadow-sm p-6 hover:shadow-md hover:-translate-y-0.5 transition-all group">
                <div class="w-12 h-12 rounded-2xl flex items-center justify-center mb-4 bg-[#202124]/10 text-[#333333]">
                    <i data-lucide="bell-ring" class="w-[22px] h-[22px]" stroke-width="1.8"></i>
                </div>
                <h3 class="font-poppins font-bold text-[#333333] mb-2">Renewal Notifications</h3>
                <p class="text-sm text-[#6B7280] leading-relaxed">Receive alerts about your renewal status and expiry dates.</p>
            </div>
        </div>
    </section>

    <!-- ── How It Works Section ── -->
    <section id="process" class="py-20 px-6 bg-[#202124] scroll-mt-20">
        <div class="max-w-6xl mx-auto">
            <div class="text-center mb-12">
                <h2 class="font-poppins text-3xl font-bold text-white mb-3">How It Works</h2>
                <p class="text-white/50 max-w-lg mx-auto text-sm">A simple four-step process from registration to receiving your documents.</p>
            </div>
            <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-6 relative">
                <!-- Step 1 -->
                <div class="relative">
                    <div class="bg-white/5 border border-white/10 rounded-2xl p-6 h-full">
                        <div class="font-poppins w-12 h-12 bg-[#F5D001] rounded-2xl flex items-center justify-center font-bold text-[#202124] text-lg mb-4 shadow-lg shadow-[#F5D001]/20">
                            1
                        </div>
                        <h3 class="font-poppins font-bold text-white mb-2">Register</h3>
                        <p class="text-sm text-white/50 leading-relaxed">Create your EnsureDrive account in minutes.</p>
                    </div>
                    <div class="hidden lg:block absolute top-10 -right-3 text-[#F5D001]/40 z-10">
                        <i data-lucide="chevron-right" class="w-5 h-5"></i>
                    </div>
                </div>
                <!-- Step 2 -->
                <div class="relative">
                    <div class="bg-white/5 border border-white/10 rounded-2xl p-6 h-full">
                        <div class="font-poppins w-12 h-12 bg-[#F5D001] rounded-2xl flex items-center justify-center font-bold text-[#202124] text-lg mb-4 shadow-lg shadow-[#F5D001]/20">
                            2
                        </div>
                        <h3 class="font-poppins font-bold text-white mb-2">Submit Renewal</h3>
                        <p class="text-sm text-white/50 leading-relaxed">Enter your vehicle and insurance information.</p>
                    </div>
                    <div class="hidden lg:block absolute top-10 -right-3 text-[#F5D001]/40 z-10">
                        <i data-lucide="chevron-right" class="w-5 h-5"></i>
                    </div>
                </div>
                <!-- Step 3 -->
                <div class="relative">
                    <div class="bg-white/5 border border-white/10 rounded-2xl p-6 h-full">
                        <div class="font-poppins w-12 h-12 bg-[#F5D001] rounded-2xl flex items-center justify-center font-bold text-[#202124] text-lg mb-4 shadow-lg shadow-[#F5D001]/20">
                            3
                        </div>
                        <h3 class="font-poppins font-bold text-white mb-2">Make Payment</h3>
                        <p class="text-sm text-white/50 leading-relaxed">Complete your renewal payment securely.</p>
                    </div>
                    <div class="hidden lg:block absolute top-10 -right-3 text-[#F5D001]/40 z-10">
                        <i data-lucide="chevron-right" class="w-5 h-5"></i>
                    </div>
                </div>
                <!-- Step 4 -->
                <div class="relative">
                    <div class="bg-white/5 border border-white/10 rounded-2xl p-6 h-full">
                        <div class="font-poppins w-12 h-12 bg-[#F5D001] rounded-2xl flex items-center justify-center font-bold text-[#202124] text-lg mb-4 shadow-lg shadow-[#F5D001]/20">
                            4
                        </div>
                        <h3 class="font-poppins font-bold text-white mb-2">Track &amp; Receive Documents</h3>
                        <p class="text-sm text-white/50 leading-relaxed">Track your status and access all uploaded documents.</p>
                    </div>
                </div>
            </div>
            <div class="text-center mt-10">
                <a href="${pageContext.request.contextPath}/register.jsp"
                   class="inline-block px-8 py-3.5 bg-[#F5D001] text-[#202124] font-bold rounded-xl hover:bg-[#E0BD00] transition-all text-sm shadow-lg shadow-[#F5D001]/20">
                    Get Started — Register Now
                </a>
            </div>
        </div>
    </section>

    <!-- ── Why EnsureDrive Section ── -->
    <section id="about" class="py-20 px-6 max-w-6xl mx-auto scroll-mt-20">
        <div class="grid md:grid-cols-2 gap-12 items-center">
            <div>
                <h2 class="font-poppins text-3xl font-bold text-[#333333] mb-3">Why Choose EnsureDrive?</h2>
                <p class="text-[#6B7280] text-sm leading-relaxed mb-8">
                    Built specifically for Malaysian vehicle owners who want a faster, clearer, and more organised renewal experience.
                </p>
                <div class="space-y-4">
                    <div class="flex items-start gap-4">
                        <div class="w-10 h-10 bg-[#F5D001]/15 text-[#202124] rounded-xl flex items-center justify-center shrink-0">
                            <i data-lucide="check-circle-2" class="w-[18px] h-[18px]"></i>
                        </div>
                        <div>
                            <div class="font-bold text-[#333333] text-sm">Convenient</div>
                            <div class="text-xs text-[#6B7280] mt-0.5 leading-relaxed">Manage your entire renewal online.</div>
                        </div>
                    </div>
                    <div class="flex items-start gap-4">
                        <div class="w-10 h-10 bg-[#F5D001]/15 text-[#202124] rounded-xl flex items-center justify-center shrink-0">
                            <i data-lucide="timer-reset" class="w-[18px] h-[18px]"></i>
                        </div>
                        <div>
                            <div class="font-bold text-[#333333] text-sm">Time-Saving</div>
                            <div class="text-xs text-[#6B7280] mt-0.5 leading-relaxed">Reduce back-and-forth WhatsApp communication.</div>
                        </div>
                    </div>
                    <div class="flex items-start gap-4">
                        <div class="w-10 h-10 bg-[#F5D001]/15 text-[#202124] rounded-xl flex items-center justify-center shrink-0">
                            <i data-lucide="database" class="w-[18px] h-[18px]"></i>
                        </div>
                        <div>
                            <div class="font-bold text-[#333333] text-sm">Organised</div>
                            <div class="text-xs text-[#6B7280] mt-0.5 leading-relaxed">Customer and renewal information stored systematically.</div>
                        </div>
                    </div>
                    <div class="flex items-start gap-4">
                        <div class="w-10 h-10 bg-[#F5D001]/15 text-[#202124] rounded-xl flex items-center justify-center shrink-0">
                            <i data-lucide="scan-search" class="w-[18px] h-[18px]"></i>
                        </div>
                        <div>
                            <div class="font-bold text-[#333333] text-sm">Transparent</div>
                            <div class="text-xs text-[#6B7280] mt-0.5 leading-relaxed">Track your application status at every step.</div>
                        </div>
                    </div>
                    <div class="flex items-start gap-4">
                        <div class="w-10 h-10 bg-[#F5D001]/15 text-[#202124] rounded-xl flex items-center justify-center shrink-0">
                            <i data-lucide="cloud-download" class="w-[18px] h-[18px]"></i>
                        </div>
                        <div>
                            <div class="font-bold text-[#333333] text-sm">Accessible</div>
                            <div class="text-xs text-[#6B7280] mt-0.5 leading-relaxed">View your renewal documents online, anytime.</div>
                        </div>
                    </div>
                </div>
            </div>

            <div class="bg-[#202124] rounded-3xl p-8 text-white">
                <h3 class="font-poppins font-bold text-xl mb-6">Ready to Get Started?</h3>
                <p class="text-white/60 text-sm leading-relaxed mb-6">
                    Join EnsureDrive today and experience a smarter way to renew your vehicle insurance and road tax.
                </p>
                <div class="space-y-3">
                    <a href="${pageContext.request.contextPath}/register.jsp"
                       class="block text-center w-full py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl hover:bg-[#E0BD00] transition-all text-sm">
                        Register New Account
                    </a>
                    <a href="${pageContext.request.contextPath}/login.jsp?tab=customer"
                       class="block text-center w-full py-3 bg-white/10 text-white font-semibold rounded-xl hover:bg-white/15 transition-all text-sm border border-white/20">
                        Customer Login
                    </a>
                    <div class="text-center pt-2">
                        <a href="${pageContext.request.contextPath}/login.jsp?tab=admin"
                           class="text-xs text-white/40 hover:text-white/70 transition-colors">
                            Administrator? Click here to log in &rarr;
                        </a>
                    </div>
                </div>
            </div>
        </div>
    </section>

    <!-- ── Footer ── -->
    <footer id="contact" class="bg-[#202124] text-white py-12 px-6 scroll-mt-20">
        <div class="max-w-6xl mx-auto">
            <div class="grid grid-cols-1 md:grid-cols-3 gap-10 mb-10">
                <div>
                    <!-- EnsureDrive Logo (Dark Mode) -->
                    <div class="flex items-center gap-3">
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
                    </div>
                    <p class="text-white/50 text-xs leading-relaxed mt-4 max-w-xs">
                        EnsureDrive – Insurance &amp; Road Tax Online System. A convenient digital platform for Malaysian vehicle owners.
                    </p>
                </div>

                <div>
                    <div class="text-xs font-bold text-white/40 uppercase tracking-widest mb-4">Quick Links</div>
                    <div class="space-y-2">
                        <a href="#home" class="block text-sm text-white/60 hover:text-white transition-colors">Home</a>
                        <a href="#about" class="block text-sm text-white/60 hover:text-white transition-colors">About Us</a>
                        <a href="#services" class="block text-sm text-white/60 hover:text-white transition-colors">Services</a>
                        <a href="#process" class="block text-sm text-white/60 hover:text-white transition-colors">How It Works</a>
                       <a href="#contact" class="block text-sm text-white/60 hover:text-white transition-colors">Contact Us</a>
<a href="${pageContext.request.contextPath}/api-console.jsp" class="block text-sm text-[#F5D001] hover:text-white transition-colors font-semibold">Web API Console</a>
                    </div>
                </div>

                <div>
                    <div class="text-xs font-bold text-white/40 uppercase tracking-widest mb-4">Contact Us</div>
                    <div class="space-y-3 text-sm text-white/60">
                        <div class="flex items-center gap-2">
                            <i data-lucide="phone" class="w-3.5 h-3.5 text-[#F5D001]"></i> +60 11-2345 6789
                        </div>
                        <div class="flex items-center gap-2">
                            <i data-lucide="mail" class="w-3.5 h-3.5 text-[#2878C7]"></i> support@ensuredrive.my
                        </div>
                        <div class="flex items-start gap-2">
                            <i data-lucide="clock" class="w-3.5 h-3.5 text-[#F5D001] mt-0.5 shrink-0"></i>
                            <span>Mon – Sat, 9:00 AM – 6:00 PM</span>
                        </div>
                    </div>
                </div>
            </div>

            <div class="border-t border-white/[0.08] pt-6 flex items-center justify-between flex-wrap gap-3">
                <p class="text-white/30 text-xs">&copy; 2026 EnsureDrive. All rights reserved.</p>
                <div class="flex gap-4">
                    <a href="${pageContext.request.contextPath}/login.jsp?tab=customer" class="text-xs text-white/40 hover:text-white transition-colors">Customer Login</a>
                    <a href="${pageContext.request.contextPath}/register.jsp" class="text-xs text-white/40 hover:text-white transition-colors">Register</a>
                    <a href="${pageContext.request.contextPath}/login.jsp?tab=admin" class="text-xs text-white/40 hover:text-white transition-colors">Admin Login</a>
                </div>
            </div>
        </div>
    </footer>

    <!-- Initialize Lucide Icons & Mobile Menu Toggle -->
    <script>
        lucide.createIcons();

        function toggleMobileMenu() {
            const menu = document.getElementById('mobileMenu');
            const openIcon = document.getElementById('menuIconOpen');
            const closeIcon = document.getElementById('menuIconClose');
            const btn = document.getElementById('mobileMenuBtn');

            const isHidden = menu.classList.contains('hidden');
            if (isHidden) {
                menu.classList.remove('hidden');
                openIcon.classList.add('hidden');
                closeIcon.classList.remove('hidden');
                btn.setAttribute('aria-expanded', 'true');
            } else {
                closeMobileMenu();
            }
        }

        function closeMobileMenu() {
            const menu = document.getElementById('mobileMenu');
            const openIcon = document.getElementById('menuIconOpen');
            const closeIcon = document.getElementById('menuIconClose');
            const btn = document.getElementById('mobileMenuBtn');

            menu.classList.add('hidden');
            openIcon.classList.remove('hidden');
            closeIcon.classList.add('hidden');
            btn.setAttribute('aria-expanded', 'false');
        }
    </script>
</body>
</html>