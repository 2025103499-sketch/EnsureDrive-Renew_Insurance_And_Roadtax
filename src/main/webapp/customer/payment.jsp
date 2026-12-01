<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.DecimalFormat" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%
    // Kawalan sesi pelanggan
    Customer customer = (Customer) session.getAttribute("customer");
    if (customer == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
        return;
    }

    DecimalFormat df = new DecimalFormat("#,##0.00");
    DecimalFormat dfWhole = new DecimalFormat("#,##0");

    boolean isPaid = Boolean.TRUE.equals(request.getAttribute("paymentPaid"));
    String paymentError = (String) request.getAttribute("paymentError");

    // Jika parameter ?renewalId=... dihantar dari halaman Notifikasi
    Integer requestedRenewalId = null;
    String reqIdParam = request.getParameter("renewalId");
    if (reqIdParam != null && !reqIdParam.trim().isEmpty()) {
        try {
            requestedRenewalId = Integer.parseInt(reqIdParam.trim());
        } catch (NumberFormatException ignored) {}
    }

    Renewal payApp = null;
    if (!isPaid) {
        try {
            PaymentDAO paymentDAO = new PaymentDAO();
            payApp = paymentDAO.getPayableRenewal(customer.getCustomerId(), requestedRenewalId);
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    // Atribut resit selepas bayaran berjaya
    String receiptRef     = (String) request.getAttribute("receiptRef");
    String receiptCompany = (String) request.getAttribute("receiptCompany");
    String receiptPlan    = (String) request.getAttribute("receiptPlan");
    Double receiptAmount  = (Double) request.getAttribute("receiptAmount");
    String receiptMethod  = (String) request.getAttribute("receiptMethod");
    String receiptPlate   = (String) request.getAttribute("receiptPlate");
    String receiptDate    = (String) request.getAttribute("receiptDate");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Payment - EnsureDrive</title>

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
        @media print {
            body * { visibility: hidden; }
            #receiptPrintArea, #receiptPrintArea * { visibility: visible; }
            #receiptPrintArea { position: absolute; left: 0; top: 0; width: 100%; }
            .no-print { display: none !important; }
        }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Cancel Payment Confirmation Modal -->
    <div id="cancelConfirmModal" class="hidden fixed inset-0 z-50 bg-black/40 backdrop-blur-sm flex items-center justify-center p-4">
        <div class="bg-white rounded-2xl shadow-xl p-6 w-full max-w-sm">
            <h3 class="font-poppins text-lg font-bold text-[#333333] mb-2">Cancel Payment?</h3>
            <p class="text-sm text-[#6B7280] mb-5">
                Are you sure you want to cancel the payment? Your renewal application will remain in the system.
            </p>
            <div class="flex gap-3">
                <button type="button" onclick="closeCancelModal()"
                        class="flex-1 py-2.5 bg-[#F5D001] text-[#202124] font-semibold rounded-xl text-sm hover:bg-[#E0BD00]">
                    Continue Payment
                </button>
                <a href="${pageContext.request.contextPath}/customer/dashboard.jsp"
                   class="flex-1 text-center py-2.5 border border-[rgba(32,33,36,0.2)] text-[#333333] font-semibold rounded-xl text-sm hover:bg-[#F5F6F8]">
                    Cancel Payment
                </a>
            </div>
        </div>
    </div>

    <!-- Sidebar -->
    <jsp:include page="/includes/customer-sidebar.jsp">
        <jsp:param name="activePage" value="payment" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <% if (isPaid) { %>
            <!-- ══════════════════════════════════════════════════════════════ -->
            <!-- STATE 1: PAYMENT SUCCESSFUL!                                   -->
            <!-- ══════════════════════════════════════════════════════════════ -->
            <div class="p-6 flex items-center justify-center min-h-[28rem]">
                <div id="receiptPrintArea" class="text-center max-w-sm w-full bg-white border border-[#E0E0E0] rounded-2xl p-6 sm:p-8 shadow-sm">
                    <div class="w-20 h-20 bg-emerald-100 rounded-full flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="check-circle" class="w-9 h-9 text-emerald-600"></i>
                    </div>
                    <h2 class="font-poppins text-2xl font-bold text-[#333333] mb-2">Payment Successful!</h2>
                    <p class="text-[#6B7280] text-sm mb-6">
                        Admin has been notified to verify and complete your renewal.
                    </p>

                    <div class="bg-[#F5F6F8] rounded-2xl p-5 text-left mb-6 space-y-2.5">
                        <div class="flex justify-between text-sm">
                            <span class="text-[#6B7280]">Reference</span>
                            <span class="font-mono font-bold text-[#333333]"><%= receiptRef != null ? receiptRef : "ENS-REN-001" %></span>
                        </div>
                        <% if (receiptPlate != null) { %>
                            <div class="flex justify-between text-sm">
                                <span class="text-[#6B7280]">Vehicle</span>
                                <span class="font-bold text-[#333333]"><%= receiptPlate %></span>
                            </div>
                        <% } %>
                        <div class="flex justify-between text-sm">
                            <span class="text-[#6B7280]">Company</span>
                            <span class="font-bold text-[#333333]"><%= receiptCompany != null ? receiptCompany : "Allianz" %></span>
                        </div>
                        <div class="flex justify-between text-sm">
                            <span class="text-[#6B7280]">Plan</span>
                            <span class="font-bold text-[#333333] text-right max-w-[58%]"><%= receiptPlan != null ? receiptPlan : "First Party" %></span>
                        </div>
                        <% if (receiptMethod != null) { %>
                            <div class="flex justify-between text-sm">
                                <span class="text-[#6B7280]">Method</span>
                                <span class="font-semibold text-[#333333]"><%= receiptMethod %></span>
                            </div>
                        <% } %>
                        <% if (receiptDate != null) { %>
                            <div class="flex justify-between text-sm">
                                <span class="text-[#6B7280]">Date</span>
                                <span class="font-semibold text-[#333333]"><%= receiptDate %></span>
                            </div>
                        <% } %>
                        <div class="flex justify-between text-sm pt-1 border-t border-[#E0E0E0]">
                            <span class="text-[#6B7280]">Total</span>
                            <span class="font-bold text-[#2878C7]">
                                RM <%= receiptAmount != null ? df.format(receiptAmount) : "0.00" %>
                            </span>
                        </div>
                        <div class="flex justify-between items-center text-sm">
                            <span class="text-[#6B7280]">Status</span>
                            <span class="px-2.5 py-0.5 rounded-full text-xs font-semibold border bg-emerald-100 text-emerald-700 border-emerald-200">
                                Payment Completed
                            </span>
                        </div>
                    </div>

                    <button type="button" onclick="window.print()"
                            class="no-print flex items-center gap-2 mx-auto px-5 py-2.5 bg-[#202124] text-white font-semibold rounded-xl text-sm hover:bg-black transition-colors">
                        <i data-lucide="download" class="w-3.5 h-3.5"></i> Download Receipt
                    </button>
                </div>
            </div>

        <% } else if (payApp == null) { %>
            <!-- ══════════════════════════════════════════════════════════════ -->
            <!-- STATE 2: NO PAYMENT REQUIRED                                   -->
            <!-- ══════════════════════════════════════════════════════════════ -->
            <div class="p-6 flex items-center justify-center min-h-[28rem]">
                <div class="text-center max-w-sm bg-white border border-[#E0E0E0] rounded-2xl p-8 shadow-sm">
                    <div class="w-16 h-16 bg-[#ECEDEF] rounded-full flex items-center justify-center mx-auto mb-4">
                        <i data-lucide="credit-card" class="w-7 h-7 text-[#6B7280]"></i>
                    </div>
                    <h2 class="font-poppins text-xl font-bold text-[#333333] mb-2">No Payment Required</h2>
                    <p class="text-[#6B7280] text-sm leading-relaxed">
                        The Payment page is only accessible after the administrator approves your renewal application. You will receive a notification with a <strong class="text-[#333333]">"Proceed to Payment"</strong> button &mdash; click it to arrive here.
                    </p>
                </div>
            </div>

        <% } else {
            String formattedRenId = String.format("REN-%03d", payApp.getRenewalId());
            double totalPremium = payApp.getPricePerYear();
            long atomeInstalment = Math.round(Math.ceil(totalPremium / 3.0));
        %>
            <!-- ══════════════════════════════════════════════════════════════ -->
            <!-- STATE 3: CHECKOUT & PAYMENT METHOD SELECTION                   -->
            <!-- ══════════════════════════════════════════════════════════════ -->
            <div class="p-6 space-y-6">

                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Payment</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Complete renewal payment for <%= formattedRenId %></p>
                </div>

                <form id="paymentCheckoutForm" action="${pageContext.request.contextPath}/PaymentServlet" method="post">
                    <input type="hidden" name="renewalId" value="<%= payApp.getRenewalId() %>" />
                    <input type="hidden" id="selectedPaymentMethod" name="selectedPaymentMethod" value="fpx" />

                    <div class="grid grid-cols-1 lg:grid-cols-5 gap-6">

                        <!-- Left Column: Payment Methods & BNPL (3/5) -->
                        <div class="lg:col-span-3 space-y-4">

                            <!-- Payment Method Card -->
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm mb-4">Payment Method</h3>
                                <div class="space-y-2">
                                    <label id="methodLabel_fpx" onclick="selectStandardMethod('fpx')"
                                           class="flex items-center gap-4 p-4 rounded-xl border-2 cursor-pointer transition-all border-[#F5D001] bg-[#F5D001]/5">
                                        <input type="radio" name="methodRadio" id="radio_fpx" value="fpx" checked class="accent-[#F5D001]" />
                                        <span class="text-xl">&#127974;</span>
                                        <div>
                                            <div class="font-semibold text-sm text-[#333333]">Online Banking (FPX)</div>
                                            <div class="text-xs text-[#6B7280]">Maybank, CIMB, Public Bank, RHB</div>
                                        </div>
                                    </label>

                                    <label id="methodLabel_card" onclick="selectStandardMethod('card')"
                                           class="flex items-center gap-4 p-4 rounded-xl border-2 cursor-pointer transition-all border-[rgba(32,33,36,0.12)] bg-white">
                                        <input type="radio" name="methodRadio" id="radio_card" value="card" class="accent-[#F5D001]" />
                                        <span class="text-xl">&#128179;</span>
                                        <div>
                                            <div class="font-semibold text-sm text-[#333333]">Debit / Credit Card</div>
                                            <div class="text-xs text-[#6B7280]">Visa, Mastercard, PayWave</div>
                                        </div>
                                    </label>
                                </div>
                            </div>

                            <!-- Buy Now, Pay Later (BNPL) Card -->
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm mb-4">Buy Now, Pay Later (BNPL)</h3>
                                <div class="grid grid-cols-2 gap-3">
                                    <button type="button" id="bnplBtn_atome" onclick="toggleBnpl('atome')"
                                            class="p-4 rounded-xl border-2 text-left transition-all bg-pink-50 border-pink-200">
                                        <div class="text-xl mb-1">&#127800;</div>
                                        <div class="font-bold text-sm text-[#333333]">Atome</div>
                                        <div class="text-xs text-[#6B7280]">3 interest-free instalments</div>
                                        <div id="bnplCheck_atome" class="hidden mt-1 text-xs text-emerald-600 font-bold">&#10003; Selected</div>
                                    </button>

                                    <button type="button" id="bnplBtn_spaylater" onclick="toggleBnpl('spaylater')"
                                            class="p-4 rounded-xl border-2 text-left transition-all bg-orange-50 border-orange-200">
                                        <div class="text-xl mb-1">&#128722;</div>
                                        <div class="font-bold text-sm text-[#333333]">SPayLater</div>
                                        <div class="text-xs text-[#6B7280]">Shopee Pay Later</div>
                                        <div id="bnplCheck_spaylater" class="hidden mt-1 text-xs text-emerald-600 font-bold">&#10003; Selected</div>
                                    </button>
                                </div>

                                <div id="atomeInstalmentInfo" class="hidden mt-3 bg-pink-50 border border-pink-200 rounded-xl p-3 text-xs text-pink-700">
                                    3 instalments of <strong>RM <%= dfWhole.format(atomeInstalment) %></strong> &mdash; First payment today.
                                </div>
                            </div>

                        </div>

                        <!-- Right Column: Sticky Order Summary (2/5) -->
                        <div class="lg:col-span-2">
                            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5 sticky top-6">
                                <h3 class="font-poppins font-bold text-[#333333] text-sm mb-3">Order Summary</h3>
                                <div class="text-xs text-[#6B7280] mb-4 pb-3 border-b border-[rgba(32,33,36,0.08)]">
                                    <%= formattedRenId %> &mdash; <%= payApp.getPlateNumber() %> (<%= payApp.getBrand() %> <%= payApp.getModel() %>)
                                </div>

                                <div class="space-y-3 text-sm">
                                    <div class="bg-[#F5F6F8] rounded-xl p-3 space-y-2">
                                        <div class="flex justify-between">
                                            <span class="text-[#6B7280]">Insurance Company</span>
                                            <span class="font-bold text-[#333333]"><%= payApp.getInsuranceType() %></span>
                                        </div>
                                        <div class="flex justify-between">
                                            <span class="text-[#6B7280]">Insurance Plan</span>
                                            <span class="font-semibold text-[#333333] text-right max-w-[55%]"><%= payApp.getCoverageType() %></span>
                                        </div>
                                    </div>
                                    <div class="flex justify-between font-bold text-lg pt-2 border-t border-[rgba(32,33,36,0.08)]">
                                        <span>Total</span>
                                        <span class="text-[#2878C7]">RM <%= df.format(totalPremium) %></span>
                                    </div>
                                </div>

                                <% if (paymentError != null && !paymentError.isEmpty()) { %>
                                    <div class="mt-4 p-3 bg-red-50 border border-red-200 rounded-xl flex items-start gap-2">
                                        <i data-lucide="alert-circle" class="w-3.5 h-3.5 text-red-500 shrink-0 mt-0.5"></i>
                                        <p class="text-xs text-red-700"><%= paymentError %></p>
                                    </div>
                                <% } %>

                                <button type="button" id="paySubmitBtn" onclick="submitCheckoutPayment()"
                                        class="w-full mt-5 py-3 bg-[#F5D001] text-[#202124] font-bold rounded-xl text-sm hover:bg-[#E0BD00] transition-all shadow-md hover:shadow-lg disabled:cursor-wait disabled:opacity-70 flex items-center justify-center gap-2">
                                    <i id="paySpinnerIcon" data-lucide="loader-2" class="hidden w-4 h-4 animate-spin"></i>
                                    <span id="payBtnText">Pay Now</span>
                                </button>

                                <button type="button" onclick="openCancelModal()"
                                        class="w-full mt-2 py-2.5 border border-[rgba(32,33,36,0.2)] text-[#6B7280] font-medium rounded-xl text-sm hover:bg-[#F5F6F8] transition-all">
                                    Cancel Payment
                                </button>

                                <div class="mt-3 flex items-center justify-center gap-2 text-xs text-[#6B7280]">
                                    <i data-lucide="shield" class="w-3 h-3 text-emerald-500"></i> Secured by SSL encryption
                                </div>
                            </div>
                        </div>

                    </div>
                </form>

            </div>
        <% } %>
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

        let activeStandard = "fpx";
        let activeBnpl = null;

        function selectStandardMethod(method) {
            activeStandard = method;
            activeBnpl = null;
            document.getElementById('selectedPaymentMethod').value = method;

            const lblFpx  = document.getElementById('methodLabel_fpx');
            const lblCard = document.getElementById('methodLabel_card');

            if (method === 'fpx') {
                document.getElementById('radio_fpx').checked = true;
                lblFpx.className  = "flex items-center gap-4 p-4 rounded-xl border-2 cursor-pointer transition-all border-[#F5D001] bg-[#F5D001]/5";
                lblCard.className = "flex items-center gap-4 p-4 rounded-xl border-2 cursor-pointer transition-all border-[rgba(32,33,36,0.12)] bg-white";
            } else {
                document.getElementById('radio_card').checked = true;
                lblCard.className = "flex items-center gap-4 p-4 rounded-xl border-2 cursor-pointer transition-all border-[#F5D001] bg-[#F5D001]/5";
                lblFpx.className  = "flex items-center gap-4 p-4 rounded-xl border-2 cursor-pointer transition-all border-[rgba(32,33,36,0.12)] bg-white";
            }

            // Reset BNPL buttons
            document.getElementById('bnplBtn_atome').className = "p-4 rounded-xl border-2 text-left transition-all bg-pink-50 border-pink-200";
            document.getElementById('bnplBtn_spaylater').className = "p-4 rounded-xl border-2 text-left transition-all bg-orange-50 border-orange-200";
            document.getElementById('bnplCheck_atome').classList.add('hidden');
            document.getElementById('bnplCheck_spaylater').classList.add('hidden');
            document.getElementById('atomeInstalmentInfo').classList.add('hidden');

            document.getElementById('payBtnText').textContent = "Pay Now";
        }

        function toggleBnpl(bnplId) {
            const atomeBtn = document.getElementById('bnplBtn_atome');
            const spayBtn  = document.getElementById('bnplBtn_spaylater');
            const atomeChk = document.getElementById('bnplCheck_atome');
            const spayChk  = document.getElementById('bnplCheck_spaylater');
            const atomeInf = document.getElementById('atomeInstalmentInfo');

            if (activeBnpl === bnplId) {
                // Nyahpilih BNPL -> kembali kepada kaedah standard
                selectStandardMethod(activeStandard);
                return;
            }

            activeBnpl = bnplId;
            document.getElementById('selectedPaymentMethod').value = bnplId;

            if (bnplId === 'atome') {
                atomeBtn.className = "p-4 rounded-xl border-2 text-left transition-all border-pink-400 bg-pink-50";
                spayBtn.className  = "p-4 rounded-xl border-2 text-left transition-all bg-orange-50 border-orange-200";
                atomeChk.classList.remove('hidden');
                spayChk.classList.add('hidden');
                atomeInf.classList.remove('hidden');
                document.getElementById('payBtnText').textContent = "Pay with Atome";
            } else {
                spayBtn.className  = "p-4 rounded-xl border-2 text-left transition-all border-orange-400 bg-orange-50";
                atomeBtn.className = "p-4 rounded-xl border-2 text-left transition-all bg-pink-50 border-pink-200";
                spayChk.classList.remove('hidden');
                atomeChk.classList.add('hidden');
                atomeInf.classList.add('hidden');
                document.getElementById('payBtnText').textContent = "Pay with SPayLater";
            }
        }

        function submitCheckoutPayment() {
            const btn     = document.getElementById('paySubmitBtn');
            const spinner = document.getElementById('paySpinnerIcon');
            const btnText = document.getElementById('payBtnText');

            btn.disabled = true;
            btn.setAttribute('aria-busy', 'true');
            spinner.classList.remove('hidden');
            btnText.textContent = "Processing Payment\u2026";

            window.setTimeout(function() {
                document.getElementById('paymentCheckoutForm').submit();
            }, 900);
        }

        function openCancelModal() {
            document.getElementById('cancelConfirmModal').classList.remove('hidden');
        }

        function closeCancelModal() {
            document.getElementById('cancelConfirmModal').classList.add('hidden');
        }
    </script>
</body>
</html>