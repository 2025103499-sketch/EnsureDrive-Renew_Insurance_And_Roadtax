<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.util.*, java.text.DecimalFormat" %>
<%@ page import="com.ensuredrive.model.*" %>
<%@ page import="com.ensuredrive.dao.*" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.FinanceMonthSummary" %>
<%@ page import="com.ensuredrive.dao.AdminDAO.FinanceAuditItem" %>
<%!
    public String escapeJs(String val) {
        if (val == null) return "";
        return val.replace("\\", "\\\\")
                  .replace("\"", "\\\"")
                  .replace("'", "\\'")
                  .replace("\r", "")
                  .replace("\n", " ");
    }

    public String escapeHtml(String val) {
        if (val == null) return "";
        return val.replace("&", "&amp;")
                  .replace("<", "&lt;")
                  .replace(">", "&gt;")
                  .replace("\"", "&quot;")
                  .replace("'", "&#39;");
    }
%>
<%
    // Kawalan sesi pentadbir (Admin)
    Object adminObj = session.getAttribute("admin");
    if (adminObj == null) {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=admin");
        return;
    }

    AdminDAO adminDAO = new AdminDAO();
    Map<String, FinanceMonthSummary> monthlyMap = adminDAO.getSixMonthFinanceData();
    Map<String, List<FinanceAuditItem>> auditMap = adminDAO.getAuditTrailByMonth();

    String defaultMonth = "Jun";
    FinanceMonthSummary initialMonth = monthlyMap.get(defaultMonth);
    List<FinanceAuditItem> initialAudit = auditMap.get(defaultMonth);

    DecimalFormat intDf = new DecimalFormat("#,##0");
    DecimalFormat decDf = new DecimalFormat("0.0");
    double initialMargin = (initialMonth.getRevenue() > 0)
            ? (initialMonth.getProfit() / initialMonth.getRevenue()) * 100.0
            : 0.0;
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Finance &amp; Audit - EnsureDrive</title>

    <!-- Google Fonts: Poppins & Inter -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet">

    <!-- Tailwind CSS CDN -->
    <script src="https://cdn.tailwindcss.com"></script>

    <!-- Lucide Icons CDN -->
    <script src="https://unpkg.com/lucide@latest"></script>

    <!-- Chart.js CDN -->
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>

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
            #desktopSidebar, #mobileNavDrawer, header, .no-print {
                display: none !important;
            }
            body, main {
                overflow: visible !important;
                height: auto !important;
                background: #FFFFFF !important;
            }
        }
    </style>
</head>
<body class="flex h-screen bg-[#F5F6F8] overflow-hidden">

    <!-- Admin Sidebar -->
    <jsp:include page="/includes/admin-sidebar.jsp">
        <jsp:param name="activePage" value="finance" />
    </jsp:include>

    <!-- Main Content -->
    <main class="flex-1 overflow-y-auto min-w-0">
        <!-- Sticky Topbar -->
        <jsp:include page="/includes/topbar.jsp" />

        <div class="p-6 space-y-6">

            <!-- Header & Month Filter / Download Action -->
            <div class="flex items-center justify-between flex-wrap gap-4">
                <div>
                    <h1 class="font-poppins text-2xl font-bold text-[#333333]">Finance &amp; Audit</h1>
                    <p class="text-[#6B7280] text-sm mt-1">Automated monthly P&amp;L reporting &mdash; downloadable</p>
                </div>
                <div class="flex items-center gap-3 no-print">
                    <select id="selectedMonthSelect" onchange="handleMonthChange(this.value)"
                            class="px-4 py-2.5 bg-white border border-[rgba(32,33,36,0.12)] rounded-xl text-sm font-semibold focus:outline-none focus:ring-2 focus:ring-[#2878C7]">
                        <% for (String mKey : monthlyMap.keySet()) { %>
                            <option value="<%= escapeHtml(mKey) %>" <%= defaultMonth.equals(mKey) ? "selected" : "" %>>
                                <%= escapeHtml(mKey) %>
                            </option>
                        <% } %>
                    </select>
                    <button type="button" onclick="downloadReport()"
                            class="flex items-center gap-2 px-4 py-2.5 bg-[#F5D001] text-[#202124] font-bold text-sm rounded-xl hover:bg-[#E0BD00] transition-all">
                        <i data-lucide="download" class="w-[15px] h-[15px]"></i> Download Report
                    </button>
                </div>
            </div>

            <!-- Report Error Alert Banner (Hidden by default) -->
            <div id="reportErrorBanner" class="hidden p-4 bg-red-50 border border-red-200 rounded-2xl flex items-center gap-3">
                <i data-lucide="alert-circle" class="w-4 h-4 text-red-500 shrink-0"></i>
                <p id="reportErrorText" class="text-sm text-red-700">Unable to generate the report. Please try again later.</p>
            </div>

            <!-- 4 KPI Stat Cards -->
            <div class="grid grid-cols-2 lg:grid-cols-4 gap-4">
                <!-- Gross Revenue -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Gross Revenue</span>
                        <div class="w-8 h-8 rounded-xl bg-emerald-100 text-emerald-700 flex items-center justify-center">
                            <i data-lucide="trending-up" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statRevenueValue" class="font-poppins text-2xl font-bold text-[#333333]">
                        RM <%= intDf.format(initialMonth.getRevenue()) %>
                    </div>
                    <div id="statRevenueSub" class="text-xs text-emerald-600 font-medium mt-1">
                        <%= defaultMonth %> 2025
                    </div>
                </div>

                <!-- Total Payouts -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Total Payouts</span>
                        <div class="w-8 h-8 rounded-xl bg-red-100 text-red-600 flex items-center justify-center">
                            <i data-lucide="package" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statPayoutsValue" class="font-poppins text-2xl font-bold text-[#333333]">
                        RM <%= intDf.format(initialMonth.getPayouts()) %>
                    </div>
                    <div class="text-xs text-[#6B7280] mt-1">Insurer &amp; JPJ settlements</div>
                </div>

                <!-- Net Profit -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Net Profit</span>
                        <div class="w-8 h-8 rounded-xl bg-[#F5D001]/20 text-[#333333] flex items-center justify-center">
                            <i data-lucide="dollar-sign" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statProfitValue" class="font-poppins text-2xl font-bold text-[#333333]">
                        RM <%= intDf.format(initialMonth.getProfit()) %>
                    </div>
                    <div id="statProfitSub" class="text-xs text-emerald-600 font-medium mt-1">
                        <%= decDf.format(initialMargin) %>% margin
                    </div>
                </div>

                <!-- Transactions -->
                <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                    <div class="flex items-center justify-between mb-3">
                        <span class="text-xs font-semibold text-[#6B7280] uppercase tracking-wider">Transactions</span>
                        <div class="w-8 h-8 rounded-xl bg-blue-100 text-blue-700 flex items-center justify-center">
                            <i data-lucide="activity" class="w-4 h-4"></i>
                        </div>
                    </div>
                    <div id="statTxnValue" class="font-poppins text-2xl font-bold text-[#333333]">
                        <%= initialMonth.getTransactions() %>
                    </div>
                    <div class="text-xs text-[#6B7280] mt-1">Completed policies</div>
                </div>
            </div>

            <!-- 6-Month P&L Grouped Bar Chart Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                <div class="flex items-center justify-between mb-4">
                    <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                        <i data-lucide="bar-chart-3" class="w-3.5 h-3.5"></i> 6-Month P&amp;L
                    </h3>
                    <button type="button" onclick="window.print()"
                            class="no-print flex items-center gap-1.5 text-xs text-[#2878C7] font-semibold hover:underline">
                        <i data-lucide="printer" class="w-3 h-3"></i> Print
                    </button>
                </div>
                <div class="w-full h-[230px]">
                    <canvas id="pnlBarChart"></canvas>
                </div>
            </div>

            <!-- Audit Trail Table Card -->
            <div class="bg-white border border-[#E0E0E0] rounded-2xl shadow-sm p-5">
                <div class="flex items-center justify-between mb-4 flex-wrap gap-2">
                    <h3 class="font-poppins font-bold text-[#333333] text-sm flex items-center gap-2">
                        <i data-lucide="file-text" class="w-3.5 h-3.5"></i>
                        <span>Audit Trail &mdash; <span id="auditMonthHeading"><%= defaultMonth %> 2025</span></span>
                    </h3>
                    <button type="button" onclick="downloadReport()"
                            class="no-print flex items-center gap-2 text-xs font-semibold text-[#333333] bg-[#F5D001]/20 hover:bg-[#F5D001]/40 px-3 py-1.5 rounded-lg transition-all">
                        <i data-lucide="download" class="w-3 h-3"></i> Export CSV
                    </button>
                </div>

                <!-- Empty State (Shown when selected month has 0 audit records) -->
                <div id="auditEmptyState" class="<%= initialAudit.isEmpty() ? "" : "hidden" %> text-center py-10">
                    <div class="w-14 h-14 bg-[#ECEDEF] rounded-full flex items-center justify-center mx-auto mb-3">
                        <i data-lucide="file-text" class="w-6 h-6 text-[#6B7280]"></i>
                    </div>
                    <p class="text-[#6B7280] text-sm">No transaction records found for the selected period.</p>
                </div>

                <!-- Audit Table Wrapper -->
                <div id="auditTableWrapper" class="<%= initialAudit.isEmpty() ? "hidden" : "" %> overflow-x-auto">
                    <table class="w-full text-sm">
                        <thead>
                            <tr class="border-b border-[rgba(32,33,36,0.08)]">
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Reference</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Customer</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Type</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Provider</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Amount</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Commission (10%)</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Net Revenue</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider pr-4 whitespace-nowrap">Date</th>
                                <th class="text-left pb-3 text-xs font-semibold text-[#6B7280] uppercase tracking-wider whitespace-nowrap">Payment</th>
                            </tr>
                        </thead>
                        <tbody id="auditTableBody" class="divide-y divide-[rgba(32,33,36,0.05)]">
                            <%
                                double totalAmt = 0;
                                double totalComm = 0;
                                double totalNet = 0;
                                for (FinanceAuditItem t : initialAudit) {
                                    totalAmt += t.getAmount();
                                    totalComm += t.getCommission();
                                    totalNet += t.getNet();
                            %>
                                <tr class="hover:bg-[#F5F6F8]/50">
                                    <td class="py-3 pr-4 font-mono text-xs text-[#333333]"><%= escapeHtml(t.getRef()) %></td>
                                    <td class="py-3 pr-4 font-semibold"><%= escapeHtml(t.getCustomer()) %></td>
                                    <td class="py-3 pr-4 text-[#6B7280]"><%= escapeHtml(t.getType()) %></td>
                                    <td class="py-3 pr-4 text-[#6B7280]"><%= escapeHtml(t.getProvider()) %></td>
                                    <td class="py-3 pr-4 font-semibold text-emerald-700">RM <%= intDf.format(t.getAmount()) %></td>
                                    <td class="py-3 pr-4 text-[#2878C7] font-semibold">RM <%= intDf.format(t.getCommission()) %></td>
                                    <td class="py-3 pr-4 font-bold">RM <%= intDf.format(t.getNet()) %></td>
                                    <td class="py-3 pr-4 text-xs text-[#6B7280]"><%= escapeHtml(t.getDate()) %></td>
                                    <td class="py-3">
                                        <span class="px-2 py-0.5 bg-emerald-100 text-emerald-700 text-xs font-semibold rounded-full border border-emerald-200">
                                            <%= escapeHtml(t.getStatus()) %>
                                        </span>
                                    </td>
                                </tr>
                            <% } %>
                            <tr class="bg-[#F5D001]/10 font-bold">
                                <td colspan="4" class="py-3 pr-4">Monthly Total</td>
                                <td class="py-3 pr-4 text-emerald-700">RM <%= intDf.format(totalAmt) %></td>
                                <td class="py-3 pr-4 text-[#2878C7]">RM <%= intDf.format(totalComm) %></td>
                                <td class="py-3 pr-4">RM <%= intDf.format(totalNet) %></td>
                                <td colspan="2"></td>
                            </tr>
                        </tbody>
                    </table>
                </div>
            </div>

        </div>
    </main>

    <!-- Data Registry & Scripts -->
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

        // Data Kewangan 6 Bulan daripada Oracle Database / AdminDAO
        const MONTHLY_DATA = [
            <%
                int mIdx = 0;
                for (FinanceMonthSummary ms : monthlyMap.values()) {
            %>
                {
                    month: "<%= escapeJs(ms.getMonth()) %>",
                    revenue: <%= ms.getRevenue() %>,
                    payouts: <%= ms.getPayouts() %>,
                    profit: <%= ms.getProfit() %>,
                    transactions: <%= ms.getTransactions() %>
                }<%= (mIdx < monthlyMap.size() - 1) ? "," : "" %>
            <%
                    mIdx++;
                }
            %>
        ];

        // Data Rekod Audit Transaksi Mengikut Bulan
        const AUDIT_BY_MONTH = {
            <%
                int aMonthIdx = 0;
                for (Map.Entry<String, List<FinanceAuditItem>> entry : auditMap.entrySet()) {
                    List<FinanceAuditItem> items = entry.getValue();
            %>
                "<%= escapeJs(entry.getKey()) %>": [
                    <%
                        for (int j = 0; j < items.size(); j++) {
                            FinanceAuditItem item = items.get(j);
                    %>
                        {
                            ref: "<%= escapeJs(item.getRef()) %>",
                            customer: "<%= escapeJs(item.getCustomer()) %>",
                            type: "<%= escapeJs(item.getType()) %>",
                            provider: "<%= escapeJs(item.getProvider()) %>",
                            amount: <%= item.getAmount() %>,
                            commission: <%= item.getCommission() %>,
                            net: <%= item.getNet() %>,
                            date: "<%= escapeJs(item.getDate()) %>",
                            status: "<%= escapeJs(item.getStatus()) %>"
                        }<%= (j < items.size() - 1) ? "," : "" %>
                    <%
                        }
                    %>
                ]<%= (aMonthIdx < auditMap.size() - 1) ? "," : "" %>
            <%
                    aMonthIdx++;
                }
            %>
        };

        let selectedMonth = "<%= escapeJs(defaultMonth) %>";
        let reportErrorTimer = null;

        function formatNumber(num) {
            return Number(num || 0).toLocaleString("en-MY", { maximumFractionDigits: 2 });
        }

        function escapeHtmlClient(str) {
            return String(str || "")
                .replace(/&/g, "&amp;")
                .replace(/</g, "&lt;")
                .replace(/>/g, "&gt;")
                .replace(/"/g, "&quot;");
        }

        // Tukar Bulan & Kemas Kini Kad KPI serta Jadual Audit
        function handleMonthChange(month) {
            selectedMonth = month;
            hideReportError();

            const monthData = MONTHLY_DATA.find(function(m) { return m.month === month; }) || MONTHLY_DATA[MONTHLY_DATA.length - 1];
            const auditList = AUDIT_BY_MONTH[month] || [];

            const margin = monthData.revenue > 0
                ? ((monthData.profit / monthData.revenue) * 100).toFixed(1)
                : "0.0";

            document.getElementById("statRevenueValue").textContent = "RM " + formatNumber(monthData.revenue);
            document.getElementById("statRevenueSub").textContent   = month + " 2025";
            document.getElementById("statPayoutsValue").textContent = "RM " + formatNumber(monthData.payouts);
            document.getElementById("statProfitValue").textContent  = "RM " + formatNumber(monthData.profit);
            document.getElementById("statProfitSub").textContent    = margin + "% margin";
            document.getElementById("statTxnValue").textContent     = String(monthData.transactions);

            document.getElementById("auditMonthHeading").textContent = month + " 2025";

            const emptyEl = document.getElementById("auditEmptyState");
            const tableWrapEl = document.getElementById("auditTableWrapper");
            const tbodyEl = document.getElementById("auditTableBody");

            if (auditList.length === 0) {
                tableWrapEl.classList.add("hidden");
                emptyEl.classList.remove("hidden");
                tbodyEl.innerHTML = "";
                return;
            }

            emptyEl.classList.add("hidden");
            tableWrapEl.classList.remove("hidden");

            let sumAmount = 0;
            let sumCommission = 0;
            let sumNet = 0;
            let rowsHtml = "";

            auditList.forEach(function(t) {
                sumAmount += Number(t.amount || 0);
                sumCommission += Number(t.commission || 0);
                sumNet += Number(t.net || 0);

                rowsHtml +=
                    '<tr class="hover:bg-[#F5F6F8]/50">' +
                        '<td class="py-3 pr-4 font-mono text-xs text-[#333333]">' + escapeHtmlClient(t.ref) + '</td>' +
                        '<td class="py-3 pr-4 font-semibold">' + escapeHtmlClient(t.customer) + '</td>' +
                        '<td class="py-3 pr-4 text-[#6B7280]">' + escapeHtmlClient(t.type) + '</td>' +
                        '<td class="py-3 pr-4 text-[#6B7280]">' + escapeHtmlClient(t.provider) + '</td>' +
                        '<td class="py-3 pr-4 font-semibold text-emerald-700">RM ' + formatNumber(t.amount) + '</td>' +
                        '<td class="py-3 pr-4 text-[#2878C7] font-semibold">RM ' + formatNumber(t.commission) + '</td>' +
                        '<td class="py-3 pr-4 font-bold">RM ' + formatNumber(t.net) + '</td>' +
                        '<td class="py-3 pr-4 text-xs text-[#6B7280]">' + escapeHtmlClient(t.date) + '</td>' +
                        '<td class="py-3">' +
                            '<span class="px-2 py-0.5 bg-emerald-100 text-emerald-700 text-xs font-semibold rounded-full border border-emerald-200">' +
                                escapeHtmlClient(t.status) +
                            '</span>' +
                        '</td>' +
                    '</tr>';
            });

            rowsHtml +=
                '<tr class="bg-[#F5D001]/10 font-bold">' +
                    '<td colspan="4" class="py-3 pr-4">Monthly Total</td>' +
                    '<td class="py-3 pr-4 text-emerald-700">RM ' + formatNumber(sumAmount) + '</td>' +
                    '<td class="py-3 pr-4 text-[#2878C7]">RM ' + formatNumber(sumCommission) + '</td>' +
                    '<td class="py-3 pr-4">RM ' + formatNumber(sumNet) + '</td>' +
                    '<td colspan="2"></td>' +
                '</tr>';

            tbodyEl.innerHTML = rowsHtml;
        }

        function showReportError(msg) {
            const banner = document.getElementById("reportErrorBanner");
            const textEl = document.getElementById("reportErrorText");
            textEl.textContent = msg;
            banner.classList.remove("hidden");
            if (reportErrorTimer) clearTimeout(reportErrorTimer);
            reportErrorTimer = setTimeout(function() {
                hideReportError();
            }, 4000);
        }

        function hideReportError() {
            const banner = document.getElementById("reportErrorBanner");
            if (banner) banner.classList.add("hidden");
        }

        // Muat Turun Laporan Kewangan Bulanan (CSV)
        function downloadReport() {
            const monthData = MONTHLY_DATA.find(function(m) { return m.month === selectedMonth; }) || MONTHLY_DATA[MONTHLY_DATA.length - 1];
            const auditList = AUDIT_BY_MONTH[selectedMonth] || [];

            if (auditList.length === 0) {
                showReportError("Unable to generate the report. Please try again later.");
                return;
            }

            hideReportError();

            const rows = [
                ["EnsureDrive Monthly Performance Report"],
                ["Month: " + selectedMonth + " 2025", "Generated: " + new Date().toLocaleDateString("en-MY")],
                [""],
                ["Gross Revenue (RM)", monthData.revenue],
                ["Total Payouts (RM)", monthData.payouts],
                ["Net Profit (RM)", monthData.profit],
                ["Total Transactions", monthData.transactions],
                [""],
                ["Reference", "Customer", "Type", "Provider", "Amount (RM)", "Commission (RM)", "Net (RM)", "Date", "Status"]
            ];

            auditList.forEach(function(t) {
                rows.push([
                    t.ref,
                    t.customer,
                    t.type,
                    t.provider,
                    t.amount,
                    t.commission,
                    t.net,
                    t.date,
                    t.status
                ]);
            });

            const csvContent = rows.map(function(row) {
                return row.map(function(cell) {
                    const s = String(cell === null || cell === undefined ? "" : cell).replace(/"/g, '""');
                    return '"' + s + '"';
                }).join(",");
            }).join("\r\n");

            const blob = new Blob([csvContent], { type: "text/csv;charset=utf-8;" });
            const url = URL.createObjectURL(blob);
            const a = document.createElement("a");
            a.href = url;
            a.download = "EnsureDrive_Report_" + selectedMonth + "_2025.csv";
            document.body.appendChild(a);
            a.click();
            document.body.removeChild(a);
            URL.revokeObjectURL(url);
        }

        // Inisialisasi Carta 6-Month P&L (Chart.js)
        document.addEventListener("DOMContentLoaded", function() {
            const ctx = document.getElementById("pnlBarChart");
            if (!ctx) return;

            new Chart(ctx, {
                type: "bar",
                data: {
                    labels: MONTHLY_DATA.map(function(m) { return m.month; }),
                    datasets: [
                        {
                            label: "Revenue (RM)",
                            data: MONTHLY_DATA.map(function(m) { return m.revenue; }),
                            backgroundColor: "#F5D001",
                            borderRadius: 4,
                            barPercentage: 0.78,
                            categoryPercentage: 0.72
                        },
                        {
                            label: "Payouts (RM)",
                            data: MONTHLY_DATA.map(function(m) { return m.payouts; }),
                            backgroundColor: "#2878C7",
                            borderRadius: 4,
                            barPercentage: 0.78,
                            categoryPercentage: 0.72
                        },
                        {
                            label: "Profit (RM)",
                            data: MONTHLY_DATA.map(function(m) { return m.profit; }),
                            backgroundColor: "#202124",
                            borderRadius: 4,
                            barPercentage: 0.78,
                            categoryPercentage: 0.72
                        }
                    ]
                },
                options: {
                    responsive: true,
                    maintainAspectRatio: false,
                    plugins: {
                        legend: {
                            position: "bottom",
                            labels: {
                                usePointStyle: true,
                                boxWidth: 8,
                                font: { family: "'Inter', sans-serif", size: 11 }
                            }
                        },
                        tooltip: {
                            backgroundColor: "#FFFFFF",
                            titleColor: "#333333",
                            bodyColor: "#333333",
                            borderColor: "rgba(32,33,36,0.12)",
                            borderWidth: 1,
                            cornerRadius: 12,
                            padding: 10
                        }
                    },
                    scales: {
                        x: {
                            grid: { display: false },
                            border: { display: false },
                            ticks: { color: "#6B7280", font: { size: 11 } }
                        },
                        y: {
                            border: { display: false },
                            grid: { color: "rgba(32,33,36,0.06)" },
                            ticks: { color: "#6B7280", font: { size: 11 } }
                        }
                    }
                }
            });
        });
    </script>
</body>
</html>