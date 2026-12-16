<%--  <%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%> --%>
<!-- <!DOCTYPE html> -->
<!-- <html lang="en" class="scroll-smooth"> -->
<!-- <head> -->
<!--     <meta charset="UTF-8" /> -->
<!--     <meta name="viewport" content="width=device-width, initial-scale=1.0" /> -->
<!--     <title>EnsureDrive - Web API Console</title> -->
<!--     <meta name="description" content="Interactive RESTful Web API Console for EnsureDrive Insurance & Roadtax Renewal System." /> -->

<!--     Google Fonts: Poppins, Inter & DM Mono -->
<!--     <link rel="preconnect" href="https://fonts.googleapis.com"> -->
<!--     <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin> -->
<!--     <link href="https://fonts.googleapis.com/css2?family=DM+Mono:wght@400;500&family=Inter:wght@300;400;500;600;700&family=Poppins:wght@400;500;600;700;800&display=swap" rel="stylesheet"> -->

<!--     Tailwind CSS CDN -->
<!--     <script src="https://cdn.tailwindcss.com"></script> -->

<!--     Lucide Icons CDN -->
<!--     <script src="https://unpkg.com/lucide@latest"></script> -->

<!--     <style> -->
/*         html, body { */
/*             font-family: 'Inter', sans-serif; */
/*             margin: 0; */
/*             padding: 0; */
/*             background-color: #F5F6F8; */
/*             color: #333333; */
/*         } */
/*         .font-poppins { */
/*             font-family: 'Poppins', sans-serif; */
/*         } */
/*         .font-mono-code { */
/*             font-family: 'DM Mono', monospace; */
/*         } */
<!--     </style> -->
<!-- </head> -->
<!-- <body class="min-h-screen bg-[#F5F6F8] flex flex-col"> -->

<!--     ── Sticky Nav (Selaras dengan index.jsp) ── -->
<!--     <header class="sticky top-0 z-50 bg-white/90 backdrop-blur-sm border-b border-[rgba(32,33,36,0.08)] shadow-sm"> -->
<!--         <div class="max-w-6xl mx-auto px-6 py-3 flex items-center justify-between gap-4"> -->

<!--             EnsureDrive Logo -->
<%--             <a href="${pageContext.request.contextPath}/index.jsp" class="flex items-center gap-3"> --%>
<!--                 <svg width="40" height="40" viewBox="0 0 40 40" fill="none" class="shrink-0"> -->
<!--                     <rect width="40" height="40" rx="11" fill="#F5D001" /> -->
<!--                     <path d="M4 28 L4 22 Q4 20 6.5 20 L10 20 L13.5 14.5 Q15 12.5 18 12.5 L24 12.5 Q27 12.5 28.5 14.5 L31 20 L35 20 Q37 20 37 22 L37 28 Z" fill="#202124" /> -->
<!--                     <path d="M15.5 20 L17.5 14 L25 14 L28 20 Z" fill="#FFF3A3" opacity="0.85" /> -->
<!--                     <circle cx="29.5" cy="28" r="5.5" fill="#202124" /> -->
<!--                     <circle cx="29.5" cy="28" r="2.8" fill="#F5D001" /> -->
<!--                     <circle cx="29.5" cy="28" r="1.1" fill="#202124" /> -->
<!--                     <circle cx="11.5" cy="28" r="5.5" fill="#202124" /> -->
<!--                     <circle cx="11.5" cy="28" r="2.8" fill="#F5D001" /> -->
<!--                     <circle cx="11.5" cy="28" r="1.1" fill="#202124" /> -->
<!--                     <ellipse cx="36.2" cy="22.5" rx="1.8" ry="2.2" fill="#2878C7" /> -->
<!--                     <ellipse cx="36.2" cy="22.5" rx="0.8" ry="1" fill="#fff" opacity="0.7" /> -->
<!--                     <line x1="3.5" y1="21.5" x2="0" y2="21.5" stroke="#2878C7" stroke-width="2.2" stroke-linecap="round" /> -->
<!--                     <line x1="3.5" y1="24.5" x2="0.5" y2="24.5" stroke="#2878C7" stroke-width="1.5" stroke-linecap="round" opacity="0.65" /> -->
<!--                     <line x1="4.5" y1="18.5" x2="2.5" y2="18.5" stroke="#2878C7" stroke-width="1" stroke-linecap="round" opacity="0.4" /> -->
<!--                     <text x="19.5" y="24.5" text-anchor="middle" font-family="Arial,sans-serif" font-weight="900" font-size="7.5" fill="#F5D001" opacity="0.55">E</text> -->
<!--                 </svg> -->
<!--                 <div> -->
<!--                     <div class="font-poppins font-extrabold text-[15px] text-[#202124] leading-none"> -->
<!--                         Ensure<span class="text-[#2878C7]">Drive</span> -->
<!--                     </div> -->
<!--                     <div class="font-semibold text-[8.5px] text-[#6B7280] tracking-[0.09em] uppercase mt-1"> -->
<!--                         Renew with Confidence -->
<!--                     </div> -->
<!--                 </div> -->
<!--             </a> -->

<!--             Desktop Nav Links -->
<!--             <nav class="hidden md:flex items-center gap-6"> -->
<%--                 <a href="${pageContext.request.contextPath}/index.jsp" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Home</a> --%>
<!--                 <button type="button" onclick="selectModule('customers')" id="nav-customers" class="text-sm font-bold text-[#202124] transition-colors">Customer API</button> -->
<!--                 <button type="button" onclick="selectModule('vehicles')" id="nav-vehicles" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Vehicle API</button> -->
<!--                 <button type="button" onclick="selectModule('renewals')" id="nav-renewals" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Renewal API</button> -->
<!--             </nav> -->

<!--             Desktop CTA Buttons -->
<!--             <div class="hidden md:flex items-center gap-2"> -->
<%--                 <a href="${pageContext.request.contextPath}/index.jsp" --%>
<!--                    class="px-4 py-2 text-sm font-semibold text-[#333333] bg-[#ECEDEF] rounded-xl hover:bg-[#F5D001]/30 transition-all"> -->
<!--                     Back to Home -->
<!--                 </a> -->
<%--                 <a href="${pageContext.request.contextPath}/login.jsp?tab=admin" --%>
<!--                    class="px-4 py-2 text-sm font-semibold text-white bg-[#202124] rounded-xl hover:bg-black transition-all"> -->
<!--                     Admin Portal -->
<!--                 </a> -->
<!--             </div> -->
<!--         </div> -->
<!--     </header> -->

<!--     ── Dark Hero Banner ── -->
<!--     <section class="bg-[#202124] text-white relative overflow-hidden"> -->
<!--         <div class="absolute inset-0 opacity-[0.06] pointer-events-none"> -->
<!--             <div class="absolute top-0 right-0 w-[420px] h-[420px] bg-[#F5D001] rounded-full blur-3xl"></div> -->
<!--             <div class="absolute bottom-0 left-0 w-[260px] h-[260px] bg-[#2878C7] rounded-full blur-3xl"></div> -->
<!--         </div> -->
<!--         <div class="relative z-10 max-w-6xl mx-auto px-6 py-12 flex flex-col md:flex-row md:items-center md:justify-between gap-6"> -->
<!--             <div> -->
<!--                 <div class="inline-flex items-center gap-2 px-3 py-1.5 bg-[#F5D001]/15 border border-[#F5D001]/30 rounded-full text-xs font-semibold text-[#F5D001] mb-4"> -->
<!--                     <span class="w-1.5 h-1.5 bg-[#F5D001] rounded-full animate-pulse"></span> -->
<!--                     RESTful Web Services &amp; Live JSON Explorer -->
<!--                 </div> -->
<!--                 <h1 class="font-poppins text-3xl md:text-4xl font-bold leading-tight tracking-[-0.02em]"> -->
<!--                     EnsureDrive <span class="text-[#F5D001]">Web API Console.</span> -->
<!--                 </h1> -->
<!--                 <p class="text-white/60 text-sm mt-2 max-w-xl leading-relaxed"> -->
<!--                     Execute live CRUD operations for Customer, Vehicle, and Renewal modules directly against the EnsureDrive PostgreSQL database. -->
<!--                 </p> -->
<!--             </div> -->

<!--             <div class="bg-white/5 border border-white/15 rounded-2xl p-4 shrink-0"> -->
<!--                 <div class="text-[11px] font-bold uppercase tracking-wider text-white/40 mb-1">Active Server Base URL</div> -->
<!--                 <div id="active-server-url" class="font-mono-code text-xs text-[#F5D001] break-all"></div> -->
<!--             </div> -->
<!--         </div> -->
<!--     </section> -->

<!--     ── Main Workspace ── -->
<!--     <main class="max-w-6xl w-full mx-auto px-6 py-10 flex-1"> -->

<!--         3 Module Selector Cards -->
<!--         <div class="grid grid-cols-1 md:grid-cols-3 gap-4 mb-8"> -->
<!--             <button type="button" id="card-customers" onclick="selectModule('customers')" -->
<!--                     class="text-left p-5 rounded-2xl border-2 border-[#F5D001] bg-white shadow-sm transition-all"> -->
<!--                 <div class="flex items-center justify-between mb-1"> -->
<!--                     <span class="font-poppins font-bold text-[#202124] text-base">1. Customer CRUD API</span> -->
<!--                     <span class="px-2 py-0.5 text-[10px] font-bold rounded-md bg-[#F5D001] text-[#202124]">CRUD</span> -->
<!--                 </div> -->
<!--                 <div class="font-mono-code text-xs text-[#2878C7] font-medium">/api/customers</div> -->
<!--                 <p class="text-xs text-[#6B7280] mt-1.5">Create, Read, Update &amp; Delete customer profiles.</p> -->
<!--             </button> -->

<!--             <button type="button" id="card-vehicles" onclick="selectModule('vehicles')" -->
<!--                     class="text-left p-5 rounded-2xl border border-[rgba(32,33,36,0.1)] bg-white/80 hover:bg-white shadow-sm transition-all"> -->
<!--                 <div class="flex items-center justify-between mb-1"> -->
<!--                     <span class="font-poppins font-bold text-[#202124] text-base">2. Vehicle CRUD API</span> -->
<!--                     <span class="px-2 py-0.5 text-[10px] font-bold rounded-md bg-[#ECEDEF] text-[#333333]">CRUD</span> -->
<!--                 </div> -->
<!--                 <div class="font-mono-code text-xs text-[#2878C7] font-medium">/api/vehicles</div> -->
<!--                 <p class="text-xs text-[#6B7280] mt-1.5">Add, View, Update &amp; Delete registered vehicles.</p> -->
<!--             </button> -->

<!--             <button type="button" id="card-renewals" onclick="selectModule('renewals')" -->
<!--                     class="text-left p-5 rounded-2xl border border-[rgba(32,33,36,0.1)] bg-white/80 hover:bg-white shadow-sm transition-all"> -->
<!--                 <div class="flex items-center justify-between mb-1"> -->
<!--                     <span class="font-poppins font-bold text-[#202124] text-base">3. Renewal &amp; Reminder API</span> -->
<!--                     <span class="px-2 py-0.5 text-[10px] font-bold rounded-md bg-[#ECEDEF] text-[#333333]">USE CASE</span> -->
<!--                 </div> -->
<!--                 <div class="font-mono-code text-xs text-[#2878C7] font-medium">/api/renewals</div> -->
<!--                 <p class="text-xs text-[#6B7280] mt-1.5">Receive reminders, review &amp; update renewal applications.</p> -->
<!--             </button> -->
<!--         </div> -->

<!--         2-Column Request & Response Grid -->
<!--         <div class="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start"> -->

<!--             Left Column: Request Builder (5 cols) -->
<!--             <div class="lg:col-span-5 bg-white rounded-2xl border border-[rgba(32,33,36,0.08)] shadow-sm p-6"> -->
<!--                 <h2 id="form-title" class="font-poppins font-bold text-lg text-[#202124] mb-4">Customer CRUD Operations</h2> -->

<!--                 Operation Method Buttons -->
<!--                 <div id="op-buttons" class="flex flex-wrap gap-2 mb-4"></div> -->

<!--                 Live Endpoint Preview -->
<!--                 <div class="bg-[#202124] rounded-xl px-3.5 py-2.5 flex items-center gap-2.5 mb-5 overflow-x-auto"> -->
<!--                     <span id="preview-method" class="font-mono-code text-[11px] font-bold px-2 py-0.5 rounded bg-emerald-500 text-[#202124] shrink-0">GET</span> -->
<!--                     <span id="preview-url" class="font-mono-code text-xs text-white/90 whitespace-nowrap"></span> -->
<!--                 </div> -->

<!--                 Dynamic Input Form -->
<!--                 <div id="dynamic-form" class="space-y-3"></div> -->

<!--                 Submit Button -->
<!--                 <button type="button" id="btn-send" onclick="sendApiRequest()" -->
<!--                         class="mt-6 w-full py-3.5 px-5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold text-sm rounded-xl shadow-md shadow-[#F5D001]/25 transition-all flex items-center justify-center gap-2"> -->
<!--                     <i data-lucide="send" class="w-4 h-4"></i> -->
<!--                     <span>Send API Request</span> -->
<!--                 </button> -->
<!--             </div> -->

<!--             Right Column: Live Server Response (7 cols) -->
<!--             <div class="lg:col-span-7 bg-white rounded-2xl border border-[rgba(32,33,36,0.08)] shadow-sm p-6"> -->
<!--                 <div class="flex flex-wrap items-center justify-between gap-3 mb-4"> -->
<!--                     <div class="flex items-center gap-2.5"> -->
<!--                         <h2 class="font-poppins font-bold text-lg text-[#202124]">Live Response</h2> -->
<!--                         <span id="status-pill" class="font-mono-code text-xs font-semibold px-2.5 py-1 rounded-lg bg-[#ECEDEF] text-[#333333]">Ready</span> -->
<!--                         <span id="time-pill" class="font-mono-code text-xs text-[#6B7280]"></span> -->
<!--                     </div> -->

<!--                     <div class="flex items-center gap-2"> -->
<!--                         <div class="inline-flex bg-[#F5F6F8] p-1 rounded-xl border border-[rgba(32,33,36,0.08)]"> -->
<!--                             <button type="button" id="btn-tab-table" onclick="setView('table')" -->
<!--                                     class="px-3 py-1 rounded-lg text-xs font-bold bg-[#202124] text-white transition-all"> -->
<!--                                 Table View -->
<!--                             </button> -->
<!--                             <button type="button" id="btn-tab-json" onclick="setView('json')" -->
<!--                                     class="px-3 py-1 rounded-lg text-xs font-semibold text-[#6B7280] hover:text-[#202124] transition-all"> -->
<!--                                 Raw JSON -->
<!--                             </button> -->
<!--                         </div> -->
<!--                         <button type="button" onclick="copyJson()" title="Copy JSON" -->
<!--                                 class="p-2 rounded-xl bg-[#F5F6F8] hover:bg-[#ECEDEF] text-[#333333] border border-[rgba(32,33,36,0.08)] transition-all"> -->
<!--                             <i data-lucide="copy" class="w-4 h-4"></i> -->
<!--                         </button> -->
<!--                     </div> -->
<!--                 </div> -->

<!--                 Table Container -->
<!--                 <div id="view-table" class="overflow-x-auto rounded-xl border border-[rgba(32,33,36,0.08)] max-h-[520px]"> -->
<!--                     <div class="p-10 text-center text-sm text-[#6B7280]"> -->
<!--                         Click <strong>Send API Request</strong> to load live records from the database. -->
<!--                     </div> -->
<!--                 </div> -->

<!--                 Raw JSON Container -->
<!--                 <pre id="view-json" class="hidden bg-[#202124] text-emerald-300 font-mono-code text-xs p-4 rounded-xl max-h-[520px] overflow-auto whitespace-pre-wrap break-words">// JSON output will appear here...</pre> -->
<!--             </div> -->
<!--         </div> -->
<!--     </main> -->

<!--     ── Footer (Selaras dengan index.jsp) ── -->
<!--     <footer class="bg-[#202124] text-white py-8 px-6 mt-12"> -->
<!--         <div class="max-w-6xl mx-auto flex flex-col sm:flex-row items-center justify-between gap-4"> -->
<!--             <p class="text-white/40 text-xs">&copy; 2026 EnsureDrive. REST API Interactive Console.</p> -->
<!--             <div class="flex gap-5 text-xs"> -->
<%--                 <a href="${pageContext.request.contextPath}/index.jsp" class="text-white/60 hover:text-white transition-colors">Home</a> --%>
<%--                 <a href="${pageContext.request.contextPath}/api/customers" target="_blank" class="text-white/60 hover:text-[#F5D001] transition-colors">/api/customers</a> --%>
<%--                 <a href="${pageContext.request.contextPath}/api/vehicles" target="_blank" class="text-white/60 hover:text-[#F5D001] transition-colors">/api/vehicles</a> --%>
<%--                 <a href="${pageContext.request.contextPath}/api/renewals" target="_blank" class="text-white/60 hover:text-[#F5D001] transition-colors">/api/renewals</a> --%>
<!--             </div> -->
<!--         </div> -->
<!--     </footer> -->

<!--     <script> -->
//         const CONTEXT_PATH = "${pageContext.request.contextPath}";
//         let activeModule = "customers";
//         let activeOp = "GET_ALL";
//         let lastResponseData = null;

//         const MODULE_CONFIG = {
//             customers: {
//                 title: "Customer CRUD Operations",
//                 endpoint: "/api/customers",
//                 ops: [
//                     { id: "GET_ALL", method: "GET", label: "Read All" },
//                     { id: "GET_ONE", method: "GET", label: "Read by ID" },
//                     { id: "POST", method: "POST", label: "Create" },
//                     { id: "PUT", method: "PUT", label: "Update" },
//                     { id: "DELETE", method: "DELETE", label: "Delete" }
//                 ]
//             },
//             vehicles: {
//                 title: "Vehicle CRUD Operations",
//                 endpoint: "/api/vehicles",
//                 ops: [
//                     { id: "GET_ALL", method: "GET", label: "View All" },
//                     { id: "GET_ONE", method: "GET", label: "View by ID" },
//                     { id: "POST", method: "POST", label: "Add Vehicle" },
//                     { id: "PUT", method: "PUT", label: "Update" },
//                     { id: "DELETE", method: "DELETE", label: "Delete" }
//                 ]
//             },
//             renewals: {
//                 title: "Renewal & Reminder Operations",
//                 endpoint: "/api/renewals",
//                 ops: [
//                     { id: "GET_REMINDERS", method: "GET", label: "Receive Reminders" },
//                     { id: "GET_ALL", method: "GET", label: "Review All" },
//                     { id: "GET_ONE", method: "GET", label: "Review by ID" },
//                     { id: "POST", method: "POST", label: "Submit New" },
//                     { id: "PUT", method: "PUT", label: "Update Status" }
//                 ]
//             }
//         };

//         const METHOD_BADGE = {
//             GET: "bg-emerald-500 text-[#202124]",
//             POST: "bg-[#F5D001] text-[#202124]",
//             PUT: "bg-[#2878C7] text-white",
//             DELETE: "bg-red-500 text-white"
//         };

//         function selectModule(mod) {
//             activeModule = mod;
//             ["customers", "vehicles", "renewals"].forEach(m => {
//                 const card = document.getElementById("card-" + m);
//                 const nav = document.getElementById("nav-" + m);
//                 if (m === mod) {
//                     card.className = "text-left p-5 rounded-2xl border-2 border-[#F5D001] bg-white shadow-sm transition-all";
//                     nav.className = "text-sm font-bold text-[#202124] transition-colors";
//                 } else {
//                     card.className = "text-left p-5 rounded-2xl border border-[rgba(32,33,36,0.1)] bg-white/80 hover:bg-white shadow-sm transition-all";
//                     nav.className = "text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors";
//                 }
//             });
//             document.getElementById("form-title").textContent = MODULE_CONFIG[mod].title;
//             activeOp = MODULE_CONFIG[mod].ops[0].id;
//             renderOpButtons();
//             renderFormFields();
//             sendApiRequest();
//         }

//         function selectOp(opId) {
//             activeOp = opId;
//             renderOpButtons();
//             renderFormFields();
//         }

//         function renderOpButtons() {
//             const container = document.getElementById("op-buttons");
//             container.innerHTML = MODULE_CONFIG[activeModule].ops.map(op => {
//                 const isSelected = op.id === activeOp;
//                 return `
//                     <button type="button" onclick="selectOp('\${op.id}')"
//                             class="px-3 py-1.5 rounded-xl text-xs font-semibold border transition-all flex items-center gap-1.5 \${isSelected ? 'border-[#202124] bg-[#202124] text-white shadow-sm' : 'border-[rgba(32,33,36,0.12)] bg-[#F5F6F8] text-[#333333] hover:bg-[#ECEDEF]'}">
//                         <span class="font-mono-code text-[10px] font-bold px-1.5 py-0.5 rounded \${METHOD_BADGE[op.method]}">\${op.method}</span>
//                         <span>\${op.label}</span>
//                     </button>
//                 `;
//             }).join("");
//         }

//         function refreshEndpointPreview() {
//             const opObj = MODULE_CONFIG[activeModule].ops.find(o => o.id === activeOp);
//             const badge = document.getElementById("preview-method");
//             badge.textContent = opObj.method;
//             badge.className = "font-mono-code text-[11px] font-bold px-2 py-0.5 rounded shrink-0 " + METHOD_BADGE[opObj.method];

//             let url = CONTEXT_PATH + MODULE_CONFIG[activeModule].endpoint;
//             const idEl = document.getElementById("target-id");
//             const idVal = idEl ? idEl.value.trim() : "";

//             if (activeModule === "renewals" && activeOp === "GET_REMINDERS") {
//                 url += "/reminders" + (idVal ? "/" + idVal : "");
//             } else if (["GET_ONE", "PUT", "DELETE"].includes(activeOp)) {
//                 url += "/" + (idVal || "{id}");
//             }

//             document.getElementById("preview-url").textContent = url;
//             return { method: opObj.method, url };
//         }

//         function renderFormFields(prefill = {}) {
//             const box = document.getElementById("dynamic-form");
//             const inputCls = "w-full px-3.5 py-2.5 text-sm bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl focus:outline-none focus:border-[#2878C7] focus:bg-white transition-all";
//             const labelCls = "block text-xs font-semibold text-[#333333] mb-1";
//             let html = "";

//             if (activeModule === "customers") {
//                 if (activeOp === "GET_ALL") {
//                     html = `<div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124]">Fetches all customer records via <strong>GET /api/customers</strong>.</div>`;
//                 } else if (activeOp === "GET_ONE" || activeOp === "DELETE") {
//                     html = `<div><label class="\${labelCls}">Customer ID *</label><input type="number" id="target-id" class="\${inputCls}" placeholder="e.g. 1" value="\${prefill.customerId || ''}" oninput="refreshEndpointPreview()"></div>`;
//                 } else {
//                     html = `
//                         \${activeOp === 'PUT' ? `<div><label class="\${labelCls}">Target Customer ID *</label><input type="number" id="target-id" class="\${inputCls}" value="\${prefill.customerId || ''}" oninput="refreshEndpointPreview()"></div>` : ''}
//                         <div><label class="\${labelCls}">Full Name *</label><input type="text" id="f-name" class="\${inputCls}" placeholder="Ahmad Razif bin Zulkifli" value="\${prefill.name || ''}"></div>
//                         <div class="grid grid-cols-2 gap-3">
//                             <div><label class="\${labelCls}">IC Number *</label><input type="text" id="f-ic" class="\${inputCls}" placeholder="900101-01-1234" value="\${prefill.identityCardNum || ''}"></div>
//                             <div><label class="\${labelCls}">Age *</label><input type="number" id="f-age" class="\${inputCls}" placeholder="25" value="\${prefill.age || ''}"></div>
//                         </div>
//                         <div class="grid grid-cols-2 gap-3">
//                             <div><label class="\${labelCls}">Email *</label><input type="email" id="f-email" class="\${inputCls}" placeholder="user@email.com" value="\${prefill.email || ''}"></div>
//                             <div><label class="\${labelCls}">Phone Number *</label><input type="text" id="f-phone" class="\${inputCls}" placeholder="012-3456789" value="\${prefill.phoneNum || ''}"></div>
//                         </div>
//                         <div><label class="\${labelCls}">Address</label><input type="text" id="f-address" class="\${inputCls}" placeholder="Selangor, Malaysia" value="\${prefill.address || ''}"></div>
//                         \${activeOp === 'POST' ? `<div><label class="\${labelCls}">Password</label><input type="password" id="f-pass" class="\${inputCls}" value="123456"></div>` : ''}
//                     `;
//                 }
//             } else if (activeModule === "vehicles") {
//                 if (activeOp === "GET_ALL") {
//                     html = `<div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124]">Fetches all registered vehicles via <strong>GET /api/vehicles</strong>.</div>`;
//                 } else if (activeOp === "GET_ONE" || activeOp === "DELETE") {
//                     html = `<div><label class="\${labelCls}">Vehicle ID *</label><input type="number" id="target-id" class="\${inputCls}" placeholder="e.g. 1" value="\${prefill.vehicleId || ''}" oninput="refreshEndpointPreview()"></div>`;
//                 } else {
//                     html = `
//                         \${activeOp === 'PUT' ? `<div><label class="\${labelCls}">Target Vehicle ID *</label><input type="number" id="target-id" class="\${inputCls}" value="\${prefill.vehicleId || ''}" oninput="refreshEndpointPreview()"></div>` : ''}
//                         <div class="grid grid-cols-2 gap-3">
//                             <div><label class="\${labelCls}">Customer ID *</label><input type="number" id="v-cust" class="\${inputCls}" placeholder="e.g. 1" value="\${prefill.customerId || ''}"></div>
//                             <div><label class="\${labelCls}">Plate Number *</label><input type="text" id="v-plate" class="\${inputCls}" placeholder="JWU 8899" value="\${prefill.plateNumber || ''}"></div>
//                         </div>
//                         <div class="grid grid-cols-2 gap-3">
//                             <div>
//                                 <label class="\${labelCls}">Vehicle Type</label>
//                                 <select id="v-type" class="\${inputCls}">
//                                     <option value="Car" \${prefill.vehicleType === 'Car' ? 'selected' : ''}>Car</option>
//                                     <option value="Motorcycle" \${prefill.vehicleType === 'Motorcycle' ? 'selected' : ''}>Motorcycle</option>
//                                     <option value="SUV" \${prefill.vehicleType === 'SUV' ? 'selected' : ''}>SUV</option>
//                                     <option value="MPV" \${prefill.vehicleType === 'MPV' ? 'selected' : ''}>MPV</option>
//                                 </select>
//                             </div>
//                             <div><label class="\${labelCls}">Brand</label><input type="text" id="v-brand" class="\${inputCls}" placeholder="Perodua" value="\${prefill.brand || ''}"></div>
//                         </div>
//                         <div class="grid grid-cols-2 gap-3">
//                             <div><label class="\${labelCls}">Model</label><input type="text" id="v-model" class="\${inputCls}" placeholder="Myvi" value="\${prefill.model || ''}"></div>
//                             <div><label class="\${labelCls}">Year</label><input type="number" id="v-year" class="\${inputCls}" placeholder="2023" value="\${prefill.vehicleYear || '2023'}"></div>
//                         </div>
//                         <div><label class="\${labelCls}">Engine Capacity</label><input type="text" id="v-cc" class="\${inputCls}" placeholder="1500cc" value="\${prefill.engineCapacity || ''}"></div>
//                     `;
//                 }
//             } else if (activeModule === "renewals") {
//                 if (activeOp === "GET_REMINDERS") {
//                     html = `
//                         <div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124]">Generates insurance &amp; road tax expiry reminders. Leave Customer ID empty to view all.</div>
//                         <div><label class="\${labelCls}">Filter by Customer ID (Optional)</label><input type="number" id="target-id" class="\${inputCls}" placeholder="All customers" oninput="refreshEndpointPreview()"></div>
//                     `;
//                 } else if (activeOp === "GET_ALL") {
//                     html = `<div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124]">Retrieves all submitted renewal applications via <strong>GET /api/renewals</strong>.</div>`;
//                 } else if (activeOp === "GET_ONE") {
//                     html = `<div><label class="\${labelCls}">Renewal ID *</label><input type="number" id="target-id" class="\${inputCls}" placeholder="e.g. 1" value="\${prefill.renewalId || ''}" oninput="refreshEndpointPreview()"></div>`;
//                 } else if (activeOp === "POST") {
//                     html = `
//                         <div class="grid grid-cols-2 gap-3">
//                             <div><label class="\${labelCls}">Customer ID *</label><input type="number" id="r-cust" class="\${inputCls}" placeholder="e.g. 1"></div>
//                             <div><label class="\${labelCls}">Vehicle ID *</label><input type="number" id="r-veh" class="\${inputCls}" placeholder="e.g. 1"></div>
//                         </div>
//                         <div class="grid grid-cols-2 gap-3">
//                             <div>
//                                 <label class="\${labelCls}">Renewal Type</label>
//                                 <select id="r-type" class="\${inputCls}">
//                                     <option value="INSURANCE">INSURANCE</option>
//                                     <option value="ROAD TAX">ROAD TAX</option>
//                                 </select>
//                             </div>
//                             <div><label class="\${labelCls}">Status</label><input type="text" id="r-status" class="\${inputCls}" value="Pending Review"></div>
//                         </div>
//                     `;
//                 } else if (activeOp === "PUT") {
//                     html = `
//                         <div><label class="\${labelCls}">Target Renewal ID *</label><input type="number" id="target-id" class="\${inputCls}" value="\${prefill.renewalId || ''}" oninput="refreshEndpointPreview()"></div>
//                         <div class="grid grid-cols-2 gap-3">
//                             <div>
//                                 <label class="\${labelCls}">Renewal Type</label>
//                                 <select id="r-type" class="\${inputCls}">
//                                     <option value="INSURANCE" \${prefill.renewalType === 'INSURANCE' ? 'selected' : ''}>INSURANCE</option>
//                                     <option value="ROAD TAX" \${prefill.renewalType === 'ROAD TAX' ? 'selected' : ''}>ROAD TAX</option>
//                                 </select>
//                             </div>
//                             <div>
//                                 <label class="\${labelCls}">Application Status *</label>
//                                 <select id="r-status" class="\${inputCls}">
//                                     <option value="Pending Review" \${prefill.status === 'Pending Review' ? 'selected' : ''}>Pending Review</option>
//                                     <option value="Approved" \${prefill.status === 'Approved' ? 'selected' : ''}>Approved</option>
//                                     <option value="Payment Required" \${prefill.status === 'Payment Required' ? 'selected' : ''}>Payment Required</option>
//                                     <option value="Completed" \${prefill.status === 'Completed' ? 'selected' : ''}>Completed</option>
//                                     <option value="Rejected" \${prefill.status === 'Rejected' ? 'selected' : ''}>Rejected</option>
//                                 </select>
//                             </div>
//                         </div>
//                     `;
//                 }
//             }

//             box.innerHTML = html;
//             refreshEndpointPreview();
//         }

//         function getRequestPayload() {
//             if (activeModule === "customers") {
//                 const payload = {
//                     name: document.getElementById("f-name")?.value,
//                     identityCardNum: document.getElementById("f-ic")?.value,
//                     age: parseInt(document.getElementById("f-age")?.value || "0", 10),
//                     email: document.getElementById("f-email")?.value,
//                     phoneNum: document.getElementById("f-phone")?.value,
//                     address: document.getElementById("f-address")?.value
//                 };
//                 if (activeOp === "POST" && document.getElementById("f-pass")?.value) {
//                     payload.password = document.getElementById("f-pass").value;
//                 }
//                 return payload;
//             }
//             if (activeModule === "vehicles") {
//                 return {
//                     customerId: parseInt(document.getElementById("v-cust")?.value || "0", 10),
//                     plateNumber: document.getElementById("v-plate")?.value,
//                     vehicleType: document.getElementById("v-type")?.value,
//                     brand: document.getElementById("v-brand")?.value,
//                     model: document.getElementById("v-model")?.value,
//                     vehicleYear: parseInt(document.getElementById("v-year")?.value || "0", 10),
//                     engineCapacity: document.getElementById("v-cc")?.value
//                 };
//             }
//             if (activeModule === "renewals") {
//                 const payload = {
//                     renewalType: document.getElementById("r-type")?.value,
//                     status: document.getElementById("r-status")?.value
//                 };
//                 const cust = document.getElementById("r-cust")?.value;
//                 const veh = document.getElementById("r-veh")?.value;
//                 if (cust) payload.customerId = parseInt(cust, 10);
//                 if (veh) payload.vehicleId = parseInt(veh, 10);
//                 return payload;
//             }
//             return {};
//         }

//         async function sendApiRequest() {
//             const { method, url } = refreshEndpointPreview();
//             if (url.includes("{id}")) {
//                 alert("Please enter a valid numeric ID first.");
//                 return;
//             }

//             const btn = document.getElementById("btn-send");
//             const statusPill = document.getElementById("status-pill");
//             const timePill = document.getElementById("time-pill");

//             btn.disabled = true;
//             statusPill.textContent = "Loading...";
//             statusPill.className = "font-mono-code text-xs font-semibold px-2.5 py-1 rounded-lg bg-[#ECEDEF] text-[#333333]";

//             const opts = { method, headers: {} };
//             if (method === "POST" || method === "PUT") {
//                 opts.headers["Content-Type"] = "application/json";
//                 opts.body = JSON.stringify(getRequestPayload());
//             }

//             const t0 = performance.now();
//             try {
//                 const res = await fetch(url, opts);
//                 const ms = Math.round(performance.now() - t0);
//                 const text = await res.text();

//                 let data;
//                 try {
//                     data = JSON.parse(text);
//                 } catch (e) {
//                     data = { rawResponse: text };
//                 }

//                 lastResponseData = data;
//                 statusPill.textContent = res.status + " " + (res.statusText || (res.ok ? "OK" : "Error"));
//                 statusPill.className = "font-mono-code text-xs font-bold px-2.5 py-1 rounded-lg " +
//                     (res.ok ? "bg-emerald-100 text-emerald-800 border border-emerald-300" : "bg-red-100 text-red-800 border border-red-300");
//                 timePill.textContent = ms + " ms";

//                 document.getElementById("view-json").textContent = JSON.stringify(data, null, 2);
//                 renderResponseTable(data);
//             } catch (err) {
//                 statusPill.textContent = "Network Error";
//                 statusPill.className = "font-mono-code text-xs font-bold px-2.5 py-1 rounded-lg bg-red-100 text-red-800";
//                 timePill.textContent = "";
//                 document.getElementById("view-json").textContent = String(err);
//                 document.getElementById("view-table").innerHTML = `<div class="p-8 text-center text-sm text-red-600">Failed to reach <strong>\${url}</strong>: \${err.message}</div>`;
//             } finally {
//                 btn.disabled = false;
//             }
//         }

//         function renderResponseTable(data) {
//             const container = document.getElementById("view-table");
//             const rows = Array.isArray(data) ? data : (data && typeof data === "object" ? [data] : []);

//             if (rows.length === 0) {
//                 container.innerHTML = `<div class="p-10 text-center text-sm text-[#6B7280]">No records found (Empty JSON array <code>[]</code>).</div>`;
//                 return;
//             }

//             const cols = Object.keys(rows[0]);
//             const hasActions = (activeModule === "customers" && rows[0].customerId !== undefined) ||
//                                (activeModule === "vehicles" && rows[0].vehicleId !== undefined) ||
//                                (activeModule === "renewals" && rows[0].renewalId !== undefined);

//             let html = `<table class="w-full text-left border-collapse text-xs">
//                 <thead class="bg-[#202124] text-white sticky top-0">
//                     <tr>
//                         \${cols.map(c => `<th class="py-3 px-3.5 font-poppins font-semibold text-[#F5D001] whitespace-nowrap">\${c}</th>`).join("")}
//                         \${hasActions ? `<th class="py-3 px-3.5 font-poppins font-semibold text-[#F5D001] whitespace-nowrap">Actions</th>` : ""}
//                     </tr>
//                 </thead>
//                 <tbody class="divide-y divide-[rgba(32,33,36,0.08)] bg-white">`;

//             rows.forEach((row, idx) => {
//                 html += `<tr class="hover:bg-[#F5F6F8] transition-colors">`;
//                 cols.forEach(c => {
//                     const val = (row[c] === null || row[c] === undefined) ? "-" : row[c];
//                     html += `<td class="py-2.5 px-3.5 text-[#333333] whitespace-nowrap">\${escapeHtml(String(val))}</td>`;
//                 });
//                 if (hasActions) {
//                     html += `<td class="py-2.5 px-3.5 whitespace-nowrap flex gap-1.5">
//                         <button type="button" onclick="triggerQuickEdit(\${idx})" class="px-2.5 py-1 rounded-lg bg-[#2878C7]/10 text-[#2878C7] hover:bg-[#2878C7] hover:text-white font-semibold transition-all">Edit</button>
//                         \${activeModule !== 'renewals' ? `<button type="button" onclick="triggerQuickDelete(\${idx})" class="px-2.5 py-1 rounded-lg bg-red-50 text-red-600 hover:bg-red-600 hover:text-white font-semibold transition-all">Delete</button>` : ''}
//                     </td>`;
//                 }
//                 html += `</tr>`;
//             });

//             html += `</tbody></table>`;
//             container.innerHTML = html;
//         }

//         function triggerQuickEdit(idx) {
//             const rows = Array.isArray(lastResponseData) ? lastResponseData : [lastResponseData];
//             const item = rows[idx];
//             if (!item) return;
//             activeOp = "PUT";
//             renderOpButtons();
//             renderFormFields(item);
//         }

//         function triggerQuickDelete(idx) {
//             const rows = Array.isArray(lastResponseData) ? lastResponseData : [lastResponseData];
//             const item = rows[idx];
//             if (!item) return;
//             const id = activeModule === "customers" ? item.customerId : item.vehicleId;
//             if (!confirm("Delete record ID #" + id + "?")) return;
//             activeOp = "DELETE";
//             renderOpButtons();
//             renderFormFields(item);
//             sendApiRequest();
//         }

//         function setView(mode) {
//             const isTable = mode === "table";
//             document.getElementById("view-table").classList.toggle("hidden", !isTable);
//             document.getElementById("view-json").classList.toggle("hidden", isTable);
//             document.getElementById("btn-tab-table").className = isTable
//                 ? "px-3 py-1 rounded-lg text-xs font-bold bg-[#202124] text-white transition-all"
//                 : "px-3 py-1 rounded-lg text-xs font-semibold text-[#6B7280] hover:text-[#202124] transition-all";
//             document.getElementById("btn-tab-json").className = !isTable
//                 ? "px-3 py-1 rounded-lg text-xs font-bold bg-[#202124] text-white transition-all"
//                 : "px-3 py-1 rounded-lg text-xs font-semibold text-[#6B7280] hover:text-[#202124] transition-all";
//         }

//         function copyJson() {
//             if (!lastResponseData) return;
//             navigator.clipboard.writeText(JSON.stringify(lastResponseData, null, 2));
//             alert("JSON response copied to clipboard.");
//         }

//         function escapeHtml(s) {
//             return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
//         }

//         window.addEventListener("DOMContentLoaded", () => {
//             lucide.createIcons();
//             document.getElementById("active-server-url").textContent = window.location.origin + CONTEXT_PATH;
//             selectModule("customers");
//         });
<!--     </script> -->
<!-- </body> -->
<!-- </html> -->

<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<!DOCTYPE html>
<html lang="en" class="scroll-smooth">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>EnsureDrive - Web API Console</title>
    <meta name="description" content="Interactive RESTful Web API Console for EnsureDrive Insurance & Roadtax Renewal System." />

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
        .font-mono-code {
            font-family: 'DM Mono', monospace;
        }
    </style>
</head>
<body class="min-h-screen bg-[#F5F6F8] flex flex-col">

    <!-- ── Sticky Nav ── -->
    <header class="sticky top-0 z-50 bg-white/95 backdrop-blur-sm border-b border-[rgba(32,33,36,0.08)] shadow-sm">
        <div class="max-w-7xl mx-auto px-6 py-3 flex items-center justify-between gap-4">

            <!-- EnsureDrive Logo -->
            <a href="${pageContext.request.contextPath}/index.jsp" class="flex items-center gap-3">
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
                <a href="${pageContext.request.contextPath}/index.jsp" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Home</a>
                <button type="button" onclick="selectModule('customers')" id="nav-customers" class="text-sm font-bold text-[#202124] transition-colors">Customer API</button>
                <button type="button" onclick="selectModule('vehicles')" id="nav-vehicles" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Vehicle API</button>
                <button type="button" onclick="selectModule('renewals')" id="nav-renewals" class="text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors">Renewal API</button>
            </nav>

            <!-- Desktop CTA Buttons -->
            <div class="hidden md:flex items-center gap-2">
                <a href="${pageContext.request.contextPath}/index.jsp"
                   class="px-4 py-2 text-sm font-semibold text-[#333333] bg-[#ECEDEF] rounded-xl hover:bg-[#F5D001]/30 transition-all">
                    Back to Home
                </a>
                <a href="${pageContext.request.contextPath}/login.jsp?tab=admin"
                   class="px-4 py-2 text-sm font-semibold text-white bg-[#202124] rounded-xl hover:bg-black transition-all">
                    Admin Portal
                </a>
            </div>
        </div>
    </header>

    <!-- ── Compact Hero Banner ── -->
    <section class="bg-[#202124] text-white relative overflow-hidden">
        <div class="absolute inset-0 opacity-[0.06] pointer-events-none">
            <div class="absolute top-0 right-0 w-[420px] h-[420px] bg-[#F5D001] rounded-full blur-3xl"></div>
            <div class="absolute bottom-0 left-0 w-[260px] h-[260px] bg-[#2878C7] rounded-full blur-3xl"></div>
        </div>
        <div class="relative z-10 max-w-7xl mx-auto px-6 py-9 flex flex-col md:flex-row md:items-center md:justify-between gap-5">
            <div>
                <div class="inline-flex items-center gap-2 px-3 py-1 bg-[#F5D001]/15 border border-[#F5D001]/30 rounded-full text-xs font-semibold text-[#F5D001] mb-3">
                    <span class="w-1.5 h-1.5 bg-[#F5D001] rounded-full animate-pulse"></span>
                    RESTful Web API Interactive Dashboard
                </div>
                <h1 class="font-poppins text-2xl md:text-3xl font-bold leading-tight tracking-[-0.02em]">
                    EnsureDrive <span class="text-[#F5D001]">Web API Console</span>
                </h1>
                <p class="text-white/60 text-xs md:text-sm mt-1.5 max-w-2xl">
                    Manage and test live REST API operations for Customer, Vehicle, and Renewal modules directly connected to the PostgreSQL database.
                </p>
            </div>

            <div class="bg-white/5 border border-white/15 rounded-2xl px-4 py-3 shrink-0">
                <div class="text-[10px] font-bold uppercase tracking-wider text-white/40 mb-0.5">Live Server Endpoint</div>
                <div id="active-server-url" class="font-mono-code text-xs text-[#F5D001] break-all"></div>
            </div>
        </div>
    </section>

    <!-- ── Main Workspace ── -->
    <main class="max-w-7xl w-full mx-auto px-6 py-8 flex-1">

        <!-- 3 Module Selector Cards -->
        <div class="grid grid-cols-1 md:grid-cols-3 gap-4 mb-7">
            <button type="button" id="card-customers" onclick="selectModule('customers')"
                    class="text-left p-5 rounded-2xl border-2 border-[#F5D001] bg-white shadow-sm transition-all">
                <div class="flex items-center justify-between mb-1">
                    <span class="font-poppins font-bold text-[#202124] text-base flex items-center gap-2">
                        <i data-lucide="users" class="w-4 h-4 text-[#2878C7]"></i>
                        <span>1. Customer API</span>
                    </span>
                    <span class="px-2 py-0.5 text-[10px] font-bold rounded-md bg-[#F5D001] text-[#202124]">CRUD</span>
                </div>
                <div class="font-mono-code text-xs text-[#2878C7] font-medium">/api/customers</div>
                <p class="text-xs text-[#6B7280] mt-1">View, register, update details &amp; delete customer records.</p>
            </button>

            <button type="button" id="card-vehicles" onclick="selectModule('vehicles')"
                    class="text-left p-5 rounded-2xl border border-[rgba(32,33,36,0.1)] bg-white/80 hover:bg-white shadow-sm transition-all">
                <div class="flex items-center justify-between mb-1">
                    <span class="font-poppins font-bold text-[#202124] text-base flex items-center gap-2">
                        <i data-lucide="car" class="w-4 h-4 text-[#2878C7]"></i>
                        <span>2. Vehicle API</span>
                    </span>
                    <span class="px-2 py-0.5 text-[10px] font-bold rounded-md bg-[#ECEDEF] text-[#333333]">CRUD</span>
                </div>
                <div class="font-mono-code text-xs text-[#2878C7] font-medium">/api/vehicles</div>
                <p class="text-xs text-[#6B7280] mt-1">View, add, update specifications &amp; delete vehicles.</p>
            </button>

            <button type="button" id="card-renewals" onclick="selectModule('renewals')"
                    class="text-left p-5 rounded-2xl border border-[rgba(32,33,36,0.1)] bg-white/80 hover:bg-white shadow-sm transition-all">
                <div class="flex items-center justify-between mb-1">
                    <span class="font-poppins font-bold text-[#202124] text-base flex items-center gap-2">
                        <i data-lucide="file-check-2" class="w-4 h-4 text-[#2878C7]"></i>
                        <span>3. Renewal API</span>
                    </span>
                    <span class="px-2 py-0.5 text-[10px] font-bold rounded-md bg-[#ECEDEF] text-[#333333]">USE CASE</span>
                </div>
                <div class="font-mono-code text-xs text-[#2878C7] font-medium">/api/renewals</div>
                <p class="text-xs text-[#6B7280] mt-1">Expiry reminders, review &amp; update renewal applications.</p>
            </button>
        </div>

        <!-- Toast Feedback Banner -->
        <div id="toast-banner" class="hidden mb-6 px-4 py-3 rounded-xl border text-xs font-semibold flex items-center justify-between gap-3">
            <div class="flex items-center gap-2">
                <i id="toast-icon" data-lucide="check-circle-2" class="w-4 h-4 shrink-0"></i>
                <span id="toast-text"></span>
            </div>
            <button type="button" onclick="hideToast()" class="opacity-60 hover:opacity-100">
                <i data-lucide="x" class="w-4 h-4"></i>
            </button>
        </div>

        <!-- 2-Column Request & Response Grid -->
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-6 items-start">

            <!-- Left Column: Friendly Request Form (5 cols) -->
            <div class="lg:col-span-5 bg-white rounded-2xl border border-[rgba(32,33,36,0.08)] shadow-sm p-6">
                <div class="flex items-center justify-between mb-3">
                    <h2 id="form-title" class="font-poppins font-bold text-lg text-[#202124]">Customer Module Operations</h2>
                </div>

                <!-- Step 1: Choose Action -->
                <div class="text-[11px] font-bold uppercase tracking-wider text-[#6B7280] mb-2">1. Select Operation</div>
                <div id="op-buttons" class="flex flex-wrap gap-2 mb-4"></div>

                <!-- Live Endpoint Preview -->
                <div class="bg-[#202124] rounded-xl px-3.5 py-2.5 flex items-center gap-2.5 mb-5 overflow-x-auto">
                    <span id="preview-method" class="font-mono-code text-[11px] font-bold px-2 py-0.5 rounded bg-emerald-500 text-[#202124] shrink-0">GET</span>
                    <span id="preview-url" class="font-mono-code text-xs text-white/90 whitespace-nowrap"></span>
                </div>

                <!-- Step 2: Dynamic Input Form -->
                <div id="dynamic-form" class="space-y-3.5"></div>

                <!-- Submit Button -->
                <button type="button" id="btn-send" onclick="sendApiRequest()"
                        class="mt-6 w-full py-3.5 px-5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold text-sm rounded-xl shadow-md shadow-[#F5D001]/25 transition-all flex items-center justify-center gap-2">
                    <i data-lucide="play" class="w-4 h-4"></i>
                    <span id="btn-send-label">Send API Request</span>
                </button>
            </div>

            <!-- Right Column: Live Server Response (7 cols) -->
            <div class="lg:col-span-7 bg-white rounded-2xl border border-[rgba(32,33,36,0.08)] shadow-sm p-6">
                <div class="flex flex-wrap items-center justify-between gap-3 mb-4">
                    <div class="flex items-center gap-2.5">
                        <h2 class="font-poppins font-bold text-lg text-[#202124]">Live Response</h2>
                        <span id="status-pill" class="font-mono-code text-xs font-semibold px-2.5 py-1 rounded-lg bg-[#ECEDEF] text-[#333333]">Ready</span>
                        <span id="time-pill" class="font-mono-code text-xs text-[#6B7280]"></span>
                    </div>

                    <div class="flex items-center gap-2">
                        <div class="inline-flex bg-[#F5F6F8] p-1 rounded-xl border border-[rgba(32,33,36,0.08)]">
                            <button type="button" id="btn-tab-table" onclick="setView('table')"
                                    class="px-3 py-1 rounded-lg text-xs font-bold bg-[#202124] text-white transition-all">
                                Table View
                            </button>
                            <button type="button" id="btn-tab-json" onclick="setView('json')"
                                    class="px-3 py-1 rounded-lg text-xs font-semibold text-[#6B7280] hover:text-[#202124] transition-all">
                                Raw JSON
                            </button>
                        </div>
                        <button type="button" onclick="copyJson()" title="Copy JSON"
                                class="p-2 rounded-xl bg-[#F5F6F8] hover:bg-[#ECEDEF] text-[#333333] border border-[rgba(32,33,36,0.08)] transition-all">
                            <i data-lucide="copy" class="w-4 h-4"></i>
                        </button>
                    </div>
                </div>

                <!-- Quick Search Bar -->
                <div id="search-bar-wrap" class="mb-3 relative">
                    <i data-lucide="search" class="w-4 h-4 text-[#6B7280] absolute left-3.5 top-1/2 -translate-y-1/2"></i>
                    <input type="text" id="table-search" oninput="filterTableRows()"
                           placeholder="Search table (name, plate number, status, ID...)"
                           class="w-full pl-9 pr-4 py-2 text-xs bg-[#F5F6F8] border border-[rgba(32,33,36,0.1)] rounded-xl focus:outline-none focus:border-[#2878C7] focus:bg-white transition-all" />
                </div>

                <!-- Table Container -->
                <div id="view-table" class="overflow-x-auto rounded-xl border border-[rgba(32,33,36,0.08)] max-h-[520px]">
                    <div class="p-10 text-center text-sm text-[#6B7280]">
                        Loading data from server...
                    </div>
                </div>

                <!-- Raw JSON Container -->
                <pre id="view-json" class="hidden bg-[#202124] text-emerald-300 font-mono-code text-xs p-4 rounded-xl max-h-[520px] overflow-auto whitespace-pre-wrap break-words">// JSON output will appear here...</pre>
            </div>
        </div>
    </main>

    <!-- ── Footer ── -->
    <footer class="bg-[#202124] text-white py-7 px-6 mt-12">
        <div class="max-w-7xl mx-auto flex flex-col sm:flex-row items-center justify-between gap-4">
            <p class="text-white/40 text-xs">&copy; 2026 EnsureDrive. REST API Interactive Console.</p>
            <div class="flex gap-5 text-xs">
                <a href="${pageContext.request.contextPath}/index.jsp" class="text-white/60 hover:text-white transition-colors">Home</a>
                <a href="${pageContext.request.contextPath}/api/customers" target="_blank" class="text-white/60 hover:text-[#F5D001] transition-colors">/api/customers</a>
                <a href="${pageContext.request.contextPath}/api/vehicles" target="_blank" class="text-white/60 hover:text-[#F5D001] transition-colors">/api/vehicles</a>
                <a href="${pageContext.request.contextPath}/api/renewals" target="_blank" class="text-white/60 hover:text-[#F5D001] transition-colors">/api/renewals</a>
            </div>
        </div>
    </footer>

    <script>
        const CONTEXT_PATH = "${pageContext.request.contextPath}";
        let activeModule = "customers";
        let activeOp = "GET_ALL";
        let lastResponseData = null;
        let currentEditRecord = null;

        // Cache latest records for user-friendly dropdown selectors
        const cachedData = {
            customers: [],
            vehicles: [],
            renewals: []
        };

        const MODULE_CONFIG = {
            customers: {
                title: "Customer Module Operations",
                endpoint: "/api/customers",
                ops: [
                    { id: "GET_ALL", method: "GET", label: "All Customers", btnText: "Load All Customers" },
                    { id: "GET_ONE", method: "GET", label: "Find by ID", btnText: "View Customer Details" },
                    { id: "POST", method: "POST", label: "Register New", btnText: "Save New Customer" },
                    { id: "PUT", method: "PUT", label: "Update", btnText: "Save Customer Changes" },
                    { id: "DELETE", method: "DELETE", label: "Delete Record", btnText: "Delete This Customer" }
                ]
            },
            vehicles: {
                title: "Vehicle Module Operations",
                endpoint: "/api/vehicles",
                ops: [
                    { id: "GET_ALL", method: "GET", label: "All Vehicles", btnText: "Load All Vehicles" },
                    { id: "GET_ONE", method: "GET", label: "Find by ID", btnText: "View Vehicle Details" },
                    { id: "POST", method: "POST", label: "Add Vehicle", btnText: "Save New Vehicle" },
                    { id: "PUT", method: "PUT", label: "Update", btnText: "Save Vehicle Changes" },
                    { id: "DELETE", method: "DELETE", label: "Delete Record", btnText: "Delete This Vehicle" }
                ]
            },
            renewals: {
                title: "Renewal Module Operations",
                endpoint: "/api/renewals",
                ops: [
                    { id: "GET_REMINDERS", method: "GET", label: "Expiry Reminders", btnText: "Check Renewal Reminders" },
                    { id: "GET_ALL", method: "GET", label: "All Applications", btnText: "Load All Applications" },
                    { id: "GET_ONE", method: "GET", label: "Review by ID", btnText: "View Application Details" },
                    { id: "POST", method: "POST", label: "Submit Application", btnText: "Submit New Application" },
                    { id: "PUT", method: "PUT", label: "Update Status", btnText: "Save Application Changes" }
                ]
            }
        };

        const METHOD_BADGE = {
            GET: "bg-emerald-500 text-[#202124]",
            POST: "bg-[#F5D001] text-[#202124]",
            PUT: "bg-[#2878C7] text-white",
            DELETE: "bg-red-500 text-white"
        };

        function showToast(message, isSuccess = true) {
            const banner = document.getElementById("toast-banner");
            const text = document.getElementById("toast-text");
            const icon = document.getElementById("toast-icon");

            text.textContent = message;
            banner.className = isSuccess
                ? "mb-6 px-4 py-3 rounded-xl border border-emerald-300 bg-emerald-50 text-emerald-900 text-xs font-semibold flex items-center justify-between gap-3"
                : "mb-6 px-4 py-3 rounded-xl border border-red-300 bg-red-50 text-red-900 text-xs font-semibold flex items-center justify-between gap-3";

            icon.setAttribute("data-lucide", isSuccess ? "check-circle-2" : "alert-circle");
            lucide.createIcons();
        }

        function hideToast() {
            document.getElementById("toast-banner").classList.add("hidden");
        }

        async function preloadDropdownData() {
            try {
                const [cRes, vRes, rRes] = await Promise.all([
                    fetch(CONTEXT_PATH + "/api/customers").then(r => r.ok ? r.json() : []).catch(() => []),
                    fetch(CONTEXT_PATH + "/api/vehicles").then(r => r.ok ? r.json() : []).catch(() => []),
                    fetch(CONTEXT_PATH + "/api/renewals").then(r => r.ok ? r.json() : []).catch(() => [])
                ]);
                if (Array.isArray(cRes)) cachedData.customers = cRes;
                if (Array.isArray(vRes)) cachedData.vehicles = vRes;
                if (Array.isArray(rRes)) cachedData.renewals = rRes;
            } catch (ignored) {}
        }

        function selectModule(mod) {
            activeModule = mod;
            currentEditRecord = null;
            hideToast();
            document.getElementById("table-search").value = "";

            ["customers", "vehicles", "renewals"].forEach(m => {
                const card = document.getElementById("card-" + m);
                const nav = document.getElementById("nav-" + m);
                if (m === mod) {
                    card.className = "text-left p-5 rounded-2xl border-2 border-[#F5D001] bg-white shadow-sm transition-all";
                    nav.className = "text-sm font-bold text-[#202124] transition-colors";
                } else {
                    card.className = "text-left p-5 rounded-2xl border border-[rgba(32,33,36,0.1)] bg-white/80 hover:bg-white shadow-sm transition-all";
                    nav.className = "text-sm font-medium text-[#6B7280] hover:text-[#333333] transition-colors";
                }
            });

            document.getElementById("form-title").textContent = MODULE_CONFIG[mod].title;
            activeOp = MODULE_CONFIG[mod].ops[0].id;
            renderOpButtons();
            renderFormFields();
            sendApiRequest(true);
        }

        function selectOp(opId, prefillRecord = null) {
            activeOp = opId;
            hideToast();

            if (prefillRecord) {
                currentEditRecord = prefillRecord;
            } else if (opId === "PUT") {
                const list = cachedData[activeModule];
                currentEditRecord = (list && list.length > 0) ? list[0] : null;
            } else {
                currentEditRecord = null;
            }

            renderOpButtons();
            renderFormFields(currentEditRecord || {});
        }

        function renderOpButtons() {
            const container = document.getElementById("op-buttons");
            const ops = MODULE_CONFIG[activeModule].ops;
            const currentOpObj = ops.find(o => o.id === activeOp);

            document.getElementById("btn-send-label").textContent = currentOpObj ? currentOpObj.btnText : "Send Request";

            const sendBtn = document.getElementById("btn-send");
            if (activeOp === "DELETE") {
                sendBtn.className = "mt-6 w-full py-3.5 px-5 bg-red-600 hover:bg-red-700 text-white font-bold text-sm rounded-xl shadow-md transition-all flex items-center justify-center gap-2";
            } else {
                sendBtn.className = "mt-6 w-full py-3.5 px-5 bg-[#F5D001] hover:bg-[#E0BD00] text-[#202124] font-bold text-sm rounded-xl shadow-md shadow-[#F5D001]/25 transition-all flex items-center justify-center gap-2";
            }

            container.innerHTML = ops.map(op => {
                const isSelected = op.id === activeOp;
                return `
                    <button type="button" onclick="selectOp('\${op.id}')"
                            class="px-3 py-1.5 rounded-xl text-xs font-semibold border transition-all flex items-center gap-1.5 \${isSelected ? 'border-[#202124] bg-[#202124] text-white shadow-sm' : 'border-[rgba(32,33,36,0.12)] bg-[#F5F6F8] text-[#333333] hover:bg-[#ECEDEF]'}">
                        <span class="font-mono-code text-[10px] font-bold px-1.5 py-0.5 rounded \${METHOD_BADGE[op.method]}">\${op.method}</span>
                        <span>\${op.label}</span>
                    </button>
                `;
            }).join("");
        }

        function refreshEndpointPreview() {
            const opObj = MODULE_CONFIG[activeModule].ops.find(o => o.id === activeOp);
            const badge = document.getElementById("preview-method");
            badge.textContent = opObj.method;
            badge.className = "font-mono-code text-[11px] font-bold px-2 py-0.5 rounded shrink-0 " + METHOD_BADGE[opObj.method];

            let url = CONTEXT_PATH + MODULE_CONFIG[activeModule].endpoint;
            const idEl = document.getElementById("target-id");
            const idVal = idEl ? idEl.value.trim() : "";

            if (activeModule === "renewals" && activeOp === "GET_REMINDERS") {
                url += "/reminders" + (idVal ? "/" + idVal : "");
            } else if (["GET_ONE", "PUT", "DELETE"].includes(activeOp)) {
                url += "/" + (idVal || "{id}");
            }

            document.getElementById("preview-url").textContent = url;
            return { method: opObj.method, url };
        }

        function buildRecordSelector(moduleName, selectedId, onChangeFnName, includeAllOption = false) {
            const list = cachedData[moduleName] || [];
            let optionsHtml = includeAllOption ? `<option value="">-- All Customers --</option>` : `<option value="">-- Select Record --</option>`;

            list.forEach(item => {
                let id = "";
                let label = "";
                if (moduleName === "customers") {
                    id = item.customerId;
                    label = `#\${item.customerId} — \${item.name} (\${item.identityCardNum || 'No IC'})`;
                } else if (moduleName === "vehicles") {
                    id = item.vehicleId;
                    label = `#\${item.vehicleId} — \${item.plateNumber} (\${item.brand || ''} \${item.model || ''})`;
                } else if (moduleName === "renewals") {
                    id = item.renewalId;
                    label = `REN-#\${item.renewalId} — \${item.plateNumber || 'Vehicle #' + item.vehicleId} [\${item.status || 'Pending'}]`;
                }
                const sel = String(selectedId) === String(id) ? "selected" : "";
                optionsHtml += `<option value="\${id}" \${sel}>\${escapeHtml(label)}</option>`;
            });

            return `
                <select id="target-id" onchange="\${onChangeFnName}(this.value)"
                        class="w-full px-3.5 py-2.5 text-sm bg-[#F5F6F8] border border-[rgba(32,33,36,0.15)] rounded-xl font-medium text-[#202124] focus:outline-none focus:border-[#2878C7] focus:bg-white transition-all">
                    \${optionsHtml}
                </select>
            `;
        }

        function onSelectRecordToEdit(selectedId) {
            if (!selectedId) {
                currentEditRecord = null;
                renderFormFields({});
                return;
            }
            const list = cachedData[activeModule] || [];
            const idKey = activeModule === "customers" ? "customerId" : (activeModule === "vehicles" ? "vehicleId" : "renewalId");
            const found = list.find(item => String(item[idKey]) === String(selectedId));
            currentEditRecord = found || { [idKey]: selectedId };
            renderFormFields(currentEditRecord);
        }

        function renderLockedInfoBox(items) {
            return `
                <div class="p-3.5 rounded-xl bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] space-y-2">
                    <div class="flex items-center gap-1.5 text-[11px] font-bold uppercase tracking-wider text-[#6B7280]">
                        <i data-lucide="lock" class="w-3.5 h-3.5 text-[#202124]"></i>
                        <span>Fixed Information (Read-Only)</span>
                    </div>
                    <div class="grid grid-cols-2 gap-2 pt-1">
                        \${items.map(i => `
                            <div class="bg-white px-3 py-2 rounded-lg border border-[rgba(32,33,36,0.06)]">
                                <div class="text-[10px] text-[#6B7280] font-medium">\${i.label}</div>
                                <div class="text-xs font-bold text-[#202124] truncate">\${escapeHtml(String(i.value || '-'))}</div>
                            </div>
                        `).join("")}
                    </div>
                </div>
            `;
        }

        function renderFormFields(prefill = {}) {
            const box = document.getElementById("dynamic-form");
            const inputCls = "w-full px-3.5 py-2.5 text-sm bg-[#F5F6F8] border border-[rgba(32,33,36,0.12)] rounded-xl focus:outline-none focus:border-[#2878C7] focus:bg-white transition-all";
            const labelCls = "block text-xs font-semibold text-[#333333] mb-1";
            let html = "";

            // ── MODULE 1: CUSTOMERS ──
            if (activeModule === "customers") {
                if (activeOp === "GET_ALL") {
                    html = `<div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124] leading-relaxed">Displays all registered customers from the EnsureDrive database.</div>`;
                } else if (activeOp === "GET_ONE" || activeOp === "DELETE") {
                    html = `
                        <div>
                            <label class="\${labelCls}">Select Customer *</label>
                            \${buildRecordSelector("customers", prefill.customerId || "", "refreshEndpointPreview")}
                        </div>
                        \${activeOp === "DELETE" ? `<div class="p-3 rounded-xl bg-red-50 border border-red-200 text-xs text-red-700">Warning: This action will permanently delete the customer record.</div>` : ""}
                    `;
                } else if (activeOp === "POST") {
                    html = `
                        <div><label class="\${labelCls}">Full Name *</label><input type="text" id="f-name" class="\${inputCls}" placeholder="e.g. Ahmad Razif bin Zulkifli"></div>
                        <div class="grid grid-cols-2 gap-3">
                            <div><label class="\${labelCls}">Identity Card No. *</label><input type="text" id="f-ic" class="\${inputCls}" placeholder="900101-01-1234"></div>
                            <div><label class="\${labelCls}">Age *</label><input type="number" id="f-age" class="\${inputCls}" placeholder="25"></div>
                        </div>
                        <div class="grid grid-cols-2 gap-3">
                            <div><label class="\${labelCls}">Email Address *</label><input type="email" id="f-email" class="\${inputCls}" placeholder="name@email.com"></div>
                            <div><label class="\${labelCls}">Phone Number *</label><input type="text" id="f-phone" class="\${inputCls}" placeholder="012-3456789"></div>
                        </div>
                        <div><label class="\${labelCls}">Home Address</label><input type="text" id="f-address" class="\${inputCls}" placeholder="No. 12, Jalan Maju 3, Selangor"></div>
                        <div><label class="\${labelCls}">Account Password</label><input type="password" id="f-pass" class="\${inputCls}" value="123456"></div>
                    `;
                } else if (activeOp === "PUT") {
                    html = `
                        <div>
                            <label class="\${labelCls}">Select Customer to Update *</label>
                            \${buildRecordSelector("customers", prefill.customerId || "", "onSelectRecordToEdit")}
                        </div>
                        \${prefill.customerId ? `
                            \${renderLockedInfoBox([
                                { label: "Customer ID", value: "#" + prefill.customerId },
                                { label: "Identity Card No. (IC)", value: prefill.identityCardNum }
                            ])}
                            <div class="pt-1 text-[11px] font-bold uppercase tracking-wider text-[#2878C7]">Modifiable Fields</div>
                            <div><label class="\${labelCls}">Full Name *</label><input type="text" id="f-name" class="\${inputCls}" value="\${escapeAttr(prefill.name || '')}"></div>
                            <div class="grid grid-cols-2 gap-3">
                                <div><label class="\${labelCls}">Age *</label><input type="number" id="f-age" class="\${inputCls}" value="\${prefill.age || ''}"></div>
                                <div><label class="\${labelCls}">Phone Number *</label><input type="text" id="f-phone" class="\${inputCls}" value="\${escapeAttr(prefill.phoneNum || '')}"></div>
                            </div>
                            <div><label class="\${labelCls}">Email Address *</label><input type="email" id="f-email" class="\${inputCls}" value="\${escapeAttr(prefill.email || '')}"></div>
                            <div><label class="\${labelCls}">Home Address</label><input type="text" id="f-address" class="\${inputCls}" value="\${escapeAttr(prefill.address || '')}"></div>
                        ` : `<div class="p-3.5 rounded-xl bg-[#F5F6F8] text-xs text-[#6B7280]">Please select a customer above or click the <strong>Edit</strong> button in the table on the right.</div>`}
                    `;
                }
            }

            // ── MODULE 2: VEHICLES ──
            else if (activeModule === "vehicles") {
                if (activeOp === "GET_ALL") {
                    html = `<div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124] leading-relaxed">Displays all vehicles registered in the EnsureDrive system.</div>`;
                } else if (activeOp === "GET_ONE" || activeOp === "DELETE") {
                    html = `
                        <div>
                            <label class="\${labelCls}">Select Vehicle *</label>
                            \${buildRecordSelector("vehicles", prefill.vehicleId || "", "refreshEndpointPreview")}
                        </div>
                        \${activeOp === "DELETE" ? `<div class="p-3 rounded-xl bg-red-50 border border-red-200 text-xs text-red-700">Warning: This vehicle record will be removed from the system.</div>` : ""}
                    `;
                } else if (activeOp === "POST") {
                    const custOptions = (cachedData.customers || []).map(c =>
                        `<option value="\${c.customerId}">#\${c.customerId} — \${escapeHtml(c.name)}</option>`
                    ).join("");
                    html = `
                        <div>
                            <label class="\${labelCls}">Vehicle Owner (Customer) *</label>
                            <select id="v-cust" class="\${inputCls}">
                                <option value="">-- Select Owner --</option>
                                \${custOptions}
                            </select>
                        </div>
                        <div class="grid grid-cols-2 gap-3">
                            <div><label class="\${labelCls}">Plate Number *</label><input type="text" id="v-plate" class="\${inputCls}" placeholder="JWU 8899"></div>
                            <div>
                                <label class="\${labelCls}">Vehicle Type</label>
                                <select id="v-type" class="\${inputCls}">
                                    <option value="Car">Car</option>
                                    <option value="Motorcycle">Motorcycle</option>
                                    <option value="SUV">SUV</option>
                                    <option value="MPV">MPV</option>
                                </select>
                            </div>
                        </div>
                        <div class="grid grid-cols-2 gap-3">
                            <div><label class="\${labelCls}">Brand</label><input type="text" id="v-brand" class="\${inputCls}" placeholder="Perodua"></div>
                            <div><label class="\${labelCls}">Model</label><input type="text" id="v-model" class="\${inputCls}" placeholder="Myvi"></div>
                        </div>
                        <div class="grid grid-cols-2 gap-3">
                            <div><label class="\${labelCls}">Manufacturing Year</label><input type="number" id="v-year" class="\${inputCls}" value="2023"></div>
                            <div><label class="\${labelCls}">Engine Capacity (cc)</label><input type="text" id="v-cc" class="\${inputCls}" placeholder="1500cc"></div>
                        </div>
                    `;
                } else if (activeOp === "PUT") {
                    html = `
                        <div>
                            <label class="\${labelCls}">Select Vehicle to Update *</label>
                            \${buildRecordSelector("vehicles", prefill.vehicleId || "", "onSelectRecordToEdit")}
                        </div>
                        \${prefill.vehicleId ? `
                            \${renderLockedInfoBox([
                                { label: "Vehicle ID / Owner", value: "#" + prefill.vehicleId + " (Cust #" + prefill.customerId + ")" },
                                { label: "Plate Number", value: prefill.plateNumber }
                            ])}
                            <div class="pt-1 text-[11px] font-bold uppercase tracking-wider text-[#2878C7]">Modifiable Specifications</div>
                            <div class="grid grid-cols-2 gap-3">
                                <div>
                                    <label class="\${labelCls}">Vehicle Type</label>
                                    <select id="v-type" class="\${inputCls}">
                                        <option value="Car" \${prefill.vehicleType === 'Car' ? 'selected' : ''}>Car</option>
                                        <option value="Motorcycle" \${prefill.vehicleType === 'Motorcycle' ? 'selected' : ''}>Motorcycle</option>
                                        <option value="SUV" \${prefill.vehicleType === 'SUV' ? 'selected' : ''}>SUV</option>
                                        <option value="MPV" \${prefill.vehicleType === 'MPV' ? 'selected' : ''}>MPV</option>
                                    </select>
                                </div>
                                <div><label class="\${labelCls}">Brand</label><input type="text" id="v-brand" class="\${inputCls}" value="\${escapeAttr(prefill.brand || '')}"></div>
                            </div>
                            <div class="grid grid-cols-2 gap-3">
                                <div><label class="\${labelCls}">Model</label><input type="text" id="v-model" class="\${inputCls}" value="\${escapeAttr(prefill.model || '')}"></div>
                                <div><label class="\${labelCls}">Manufacturing Year</label><input type="number" id="v-year" class="\${inputCls}" value="\${prefill.vehicleYear || ''}"></div>
                            </div>
                            <div><label class="\${labelCls}">Engine Capacity (cc)</label><input type="text" id="v-cc" class="\${inputCls}" value="\${escapeAttr(prefill.engineCapacity || '')}"></div>
                        ` : `<div class="p-3.5 rounded-xl bg-[#F5F6F8] text-xs text-[#6B7280]">Please select a vehicle above or click the <strong>Edit</strong> button in the table on the right.</div>`}
                    `;
                }
            }

            // ── MODULE 3: RENEWALS ──
            else if (activeModule === "renewals") {
                if (activeOp === "GET_REMINDERS") {
                    html = `
                        <div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124] leading-relaxed">Generates insurance &amp; road tax expiry reminders based on remaining policy days.</div>
                        <div>
                            <label class="\${labelCls}">Filter by Customer (Optional)</label>
                            \${buildRecordSelector("customers", "", "refreshEndpointPreview", true)}
                        </div>
                    `;
                } else if (activeOp === "GET_ALL") {
                    html = `<div class="p-3.5 rounded-xl bg-[#F5D001]/15 border border-[#F5D001]/40 text-xs text-[#202124] leading-relaxed">Review all submitted insurance and road tax renewal applications.</div>`;
                } else if (activeOp === "GET_ONE") {
                    html = `
                        <div>
                            <label class="\${labelCls}">Select Renewal Application *</label>
                            \${buildRecordSelector("renewals", prefill.renewalId || "", "refreshEndpointPreview")}
                        </div>
                    `;
                } else if (activeOp === "POST") {
                    const custOptions = (cachedData.customers || []).map(c =>
                        `<option value="\${c.customerId}">#\${c.customerId} — \${escapeHtml(c.name)}</option>`
                    ).join("");
                    const vehOptions = (cachedData.vehicles || []).map(v =>
                        `<option value="\${v.vehicleId}">#\${v.vehicleId} — \${escapeHtml(v.plateNumber)} (\${escapeHtml(v.brand || '')} \${escapeHtml(v.model || '')})</option>`
                    ).join("");
                    html = `
                        <div>
                            <label class="\${labelCls}">Customer *</label>
                            <select id="r-cust" class="\${inputCls}">
                                <option value="">-- Select Customer --</option>
                                \${custOptions}
                            </select>
                        </div>
                        <div>
                            <label class="\${labelCls}">Vehicle *</label>
                            <select id="r-veh" class="\${inputCls}">
                                <option value="">-- Select Vehicle --</option>
                                \${vehOptions}
                            </select>
                        </div>
                        <div class="grid grid-cols-2 gap-3">
                            <div>
                                <label class="\${labelCls}">Renewal Type</label>
                                <select id="r-type" class="\${inputCls}">
                                    <option value="INSURANCE">INSURANCE</option>
                                    <option value="ROAD TAX">ROAD TAX</option>
                                </select>
                            </div>
                            <div>
                                <label class="\${labelCls}">Initial Status</label>
                                <input type="text" id="r-status" class="\${inputCls} bg-gray-100 text-gray-500" value="Pending Review" readonly>
                            </div>
                        </div>
                    `;
                } else if (activeOp === "PUT") {
                    html = `
                        <div>
                            <label class="\${labelCls}">Select Application to Update *</label>
                            \${buildRecordSelector("renewals", prefill.renewalId || "", "onSelectRecordToEdit")}
                        </div>
                        \${prefill.renewalId ? `
                            \${renderLockedInfoBox([
                                { label: "Renewal ID / Date", value: "REN-#" + prefill.renewalId + " (" + (prefill.renewalDate || '-') + ")" },
                                { label: "Vehicle & Customer", value: (prefill.plateNumber || 'Veh #' + prefill.vehicleId) + " (Cust #" + prefill.customerId + ")" }
                            ])}
                            <div class="pt-1 text-[11px] font-bold uppercase tracking-wider text-[#2878C7]">Modifiable Fields</div>
                            <div>
                                <label class="\${labelCls}">Renewal Type *</label>
                                <select id="r-type" class="\${inputCls}">
                                    <option value="INSURANCE" \${prefill.renewalType === 'INSURANCE' ? 'selected' : ''}>INSURANCE</option>
                                    <option value="ROAD TAX" \${prefill.renewalType === 'ROAD TAX' ? 'selected' : ''}>ROAD TAX</option>
                                </select>
                            </div>
                            <div>
                                <label class="\${labelCls}">Application Status *</label>
                                <select id="r-status" class="\${inputCls}">
                                    <option value="Pending Review" \${prefill.status === 'Pending Review' ? 'selected' : ''}>Pending Review</option>
                                    <option value="Approved" \${prefill.status === 'Approved' ? 'selected' : ''}>Approved</option>
                                    <option value="Payment Required" \${prefill.status === 'Payment Required' ? 'selected' : ''}>Payment Required</option>
                                    <option value="Completed" \${prefill.status === 'Completed' ? 'selected' : ''}>Completed</option>
                                    <option value="Rejected" \${prefill.status === 'Rejected' ? 'selected' : ''}>Rejected</option>
                                </select>
                            </div>
                        ` : `<div class="p-3.5 rounded-xl bg-[#F5F6F8] text-xs text-[#6B7280]">Please select an application above or click the <strong>Edit</strong> button in the table on the right.</div>`}
                    `;
                }
            }

            box.innerHTML = html;
            lucide.createIcons();
            refreshEndpointPreview();
        }

        function getRequestPayload() {
            if (activeModule === "customers") {
                if (activeOp === "PUT" && currentEditRecord) {
                    return {
                        name: document.getElementById("f-name")?.value,
                        identityCardNum: currentEditRecord.identityCardNum, // Preserve original IC
                        age: parseInt(document.getElementById("f-age")?.value || "0", 10),
                        email: document.getElementById("f-email")?.value,
                        phoneNum: document.getElementById("f-phone")?.value,
                        address: document.getElementById("f-address")?.value
                    };
                }
                const payload = {
                    name: document.getElementById("f-name")?.value,
                    identityCardNum: document.getElementById("f-ic")?.value,
                    age: parseInt(document.getElementById("f-age")?.value || "0", 10),
                    email: document.getElementById("f-email")?.value,
                    phoneNum: document.getElementById("f-phone")?.value,
                    address: document.getElementById("f-address")?.value
                };
                if (document.getElementById("f-pass")?.value) {
                    payload.password = document.getElementById("f-pass").value;
                }
                return payload;
            }

            if (activeModule === "vehicles") {
                if (activeOp === "PUT" && currentEditRecord) {
                    return {
                        customerId: currentEditRecord.customerId,       // Preserve original owner
                        plateNumber: currentEditRecord.plateNumber,     // Preserve original plate number
                        vehicleType: document.getElementById("v-type")?.value,
                        brand: document.getElementById("v-brand")?.value,
                        model: document.getElementById("v-model")?.value,
                        vehicleYear: parseInt(document.getElementById("v-year")?.value || "0", 10),
                        engineCapacity: document.getElementById("v-cc")?.value
                    };
                }
                return {
                    customerId: parseInt(document.getElementById("v-cust")?.value || "0", 10),
                    plateNumber: document.getElementById("v-plate")?.value,
                    vehicleType: document.getElementById("v-type")?.value,
                    brand: document.getElementById("v-brand")?.value,
                    model: document.getElementById("v-model")?.value,
                    vehicleYear: parseInt(document.getElementById("v-year")?.value || "0", 10),
                    engineCapacity: document.getElementById("v-cc")?.value
                };
            }

            if (activeModule === "renewals") {
                if (activeOp === "PUT" && currentEditRecord) {
                    const payload = {
                        renewalType: document.getElementById("r-type")?.value,
                        status: document.getElementById("r-status")?.value
                    };
                    if (currentEditRecord.vehicleId) payload.vehicleId = currentEditRecord.vehicleId;
                    if (currentEditRecord.insuranceId) payload.insuranceId = currentEditRecord.insuranceId;
                    return payload;
                }
                return {
                    customerId: parseInt(document.getElementById("r-cust")?.value || "0", 10),
                    vehicleId: parseInt(document.getElementById("r-veh")?.value || "0", 10),
                    renewalType: document.getElementById("r-type")?.value,
                    status: document.getElementById("r-status")?.value
                };
            }
            return {};
        }

        async function sendApiRequest(isInitialLoad = false) {
            const { method, url } = refreshEndpointPreview();
            if (url.includes("{id}")) {
                showToast("Please select a record from the dropdown list first.", false);
                return;
            }

            const btn = document.getElementById("btn-send");
            const statusPill = document.getElementById("status-pill");
            const timePill = document.getElementById("time-pill");

            btn.disabled = true;
            statusPill.textContent = "Processing...";
            statusPill.className = "font-mono-code text-xs font-semibold px-2.5 py-1 rounded-lg bg-[#ECEDEF] text-[#333333]";

            const opts = { method, headers: {} };
            if (method === "POST" || method === "PUT") {
                opts.headers["Content-Type"] = "application/json";
                opts.body = JSON.stringify(getRequestPayload());
            }

            const t0 = performance.now();
            try {
                const res = await fetch(url, opts);
                const ms = Math.round(performance.now() - t0);
                const text = await res.text();

                let data;
                try {
                    data = JSON.parse(text);
                } catch (e) {
                    data = { rawResponse: text };
                }

                lastResponseData = data;
                statusPill.textContent = res.status + " " + (res.statusText || (res.ok ? "OK" : "Error"));
                statusPill.className = "font-mono-code text-xs font-bold px-2.5 py-1 rounded-lg " +
                    (res.ok ? "bg-emerald-100 text-emerald-800 border border-emerald-300" : "bg-red-100 text-red-800 border border-red-300");
                timePill.textContent = ms + " ms";

                document.getElementById("view-json").textContent = JSON.stringify(data, null, 2);
                renderResponseTable(data);

                // Refresh cached dropdowns & show user-friendly toast notification
                if (res.ok) {
                    if (activeOp === "GET_ALL" && Array.isArray(data)) {
                        cachedData[activeModule] = data;
                    } else if (method === "POST" || method === "PUT" || method === "DELETE") {
                        await preloadDropdownData();
                        if (method === "PUT") {
                            currentEditRecord = data;
                            renderFormFields(data);
                            showToast("Success! Record has been updated in the database.", true);
                        } else if (method === "POST") {
                            showToast("Success! New record has been saved to the database.", true);
                        } else if (method === "DELETE") {
                            renderFormFields({});
                            showToast("Success! Record has been deleted from the database.", true);
                        }
                    }
                } else if (!isInitialLoad) {
                    showToast(data.error || "Request failed (" + res.status + "). Please check your input.", false);
                }
            } catch (err) {
                statusPill.textContent = "Network Error";
                statusPill.className = "font-mono-code text-xs font-bold px-2.5 py-1 rounded-lg bg-red-100 text-red-800";
                timePill.textContent = "";
                document.getElementById("view-json").textContent = String(err);
                document.getElementById("view-table").innerHTML = `<div class="p-8 text-center text-sm text-red-600">Failed to reach server <strong>\${url}</strong>: \${err.message}</div>`;
            } finally {
                btn.disabled = false;
            }
        }

        function formatBadgeCell(colName, val) {
            const str = String(val);
            if (colName === "status" || colName === "reminderStatus") {
                const upper = str.toUpperCase();
                let cls = "bg-gray-100 text-gray-700";
                if (upper.includes("APPROVED") || upper.includes("COMPLETED") || upper.includes("UPCOMING") || upper.includes("ACTIVE")) {
                    cls = "bg-emerald-100 text-emerald-800";
                } else if (upper.includes("PENDING") || upper.includes("SOON") || upper.includes("REQUIRED")) {
                    cls = "bg-amber-100 text-amber-800";
                } else if (upper.includes("EXPIRED") || upper.includes("REJECTED")) {
                    cls = "bg-red-100 text-red-800";
                }
                return `<span class="px-2 py-0.5 rounded-full text-[11px] font-bold \${cls}">\${escapeHtml(str)}</span>`;
            }
            return escapeHtml(str);
        }

        function renderResponseTable(data) {
            const container = document.getElementById("view-table");
            const rows = Array.isArray(data) ? data : (data && typeof data === "object" ? [data] : []);

            if (rows.length === 0) {
                container.innerHTML = `<div class="p-10 text-center text-sm text-[#6B7280]">No records found (Empty JSON array <code>[]</code>).</div>`;
                return;
            }

            const cols = Object.keys(rows[0]);
            const hasActions = (activeModule === "customers" && rows[0].customerId !== undefined) ||
                               (activeModule === "vehicles" && rows[0].vehicleId !== undefined) ||
                               (activeModule === "renewals" && rows[0].renewalId !== undefined && activeOp !== "GET_REMINDERS");

            let html = `<table id="data-result-table" class="w-full text-left border-collapse text-xs">
                <thead class="bg-[#202124] text-white sticky top-0">
                    <tr>
                        \${hasActions ? `<th class="py-3 px-3.5 font-poppins font-semibold text-[#F5D001] whitespace-nowrap">Actions</th>` : ""}
                        \${cols.map(c => `<th class="py-3 px-3.5 font-poppins font-semibold text-[#F5D001] whitespace-nowrap">\${c}</th>`).join("")}
                    </tr>
                </thead>
                <tbody class="divide-y divide-[rgba(32,33,36,0.08)] bg-white">`;

            rows.forEach((row, idx) => {
                html += `<tr class="hover:bg-[#F5F6F8] transition-colors">`;
                if (hasActions) {
                    html += `<td class="py-2.5 px-3.5 whitespace-nowrap flex gap-1.5">
                        <button type="button" onclick="triggerQuickEdit(\${idx})" class="px-2.5 py-1 rounded-lg bg-[#2878C7]/10 text-[#2878C7] hover:bg-[#2878C7] hover:text-white font-bold transition-all">Edit</button>
                        \${activeModule !== 'renewals' ? `<button type="button" onclick="triggerQuickDelete(\${idx})" class="px-2.5 py-1 rounded-lg bg-red-50 text-red-600 hover:bg-red-600 hover:text-white font-bold transition-all">Delete</button>` : ''}
                    </td>`;
                }
                cols.forEach(c => {
                    const rawVal = row[c];
                    const cellContent = (rawVal === null || rawVal === undefined || rawVal === "") ? "-" : formatBadgeCell(c, rawVal);
                    html += `<td class="py-2.5 px-3.5 text-[#333333] whitespace-nowrap">\${cellContent}</td>`;
                });
                html += `</tr>`;
            });

            html += `</tbody></table>`;
            container.innerHTML = html;
        }

        function filterTableRows() {
            const q = document.getElementById("table-search").value.toLowerCase();
            const table = document.getElementById("data-result-table");
            if (!table) return;
            const trs = table.querySelectorAll("tbody tr");
            trs.forEach(tr => {
                tr.style.display = tr.textContent.toLowerCase().includes(q) ? "" : "none";
            });
        }

        function triggerQuickEdit(idx) {
            const rows = Array.isArray(lastResponseData) ? lastResponseData : [lastResponseData];
            const item = rows[idx];
            if (!item) return;
            selectOp("PUT", item);
            window.scrollTo({ top: 220, behavior: "smooth" });
        }

        function triggerQuickDelete(idx) {
            const rows = Array.isArray(lastResponseData) ? lastResponseData : [lastResponseData];
            const item = rows[idx];
            if (!item) return;
            const id = activeModule === "customers" ? item.customerId : item.vehicleId;
            if (!confirm("Confirm deletion of record ID #" + id + "?")) return;
            activeOp = "DELETE";
            renderOpButtons();
            renderFormFields(item);
            sendApiRequest();
        }

        function setView(mode) {
            const isTable = mode === "table";
            document.getElementById("view-table").classList.toggle("hidden", !isTable);
            document.getElementById("search-bar-wrap").classList.toggle("hidden", !isTable);
            document.getElementById("view-json").classList.toggle("hidden", isTable);

            document.getElementById("btn-tab-table").className = isTable
                ? "px-3 py-1 rounded-lg text-xs font-bold bg-[#202124] text-white transition-all"
                : "px-3 py-1 rounded-lg text-xs font-semibold text-[#6B7280] hover:text-[#202124] transition-all";
            document.getElementById("btn-tab-json").className = !isTable
                ? "px-3 py-1 rounded-lg text-xs font-bold bg-[#202124] text-white transition-all"
                : "px-3 py-1 rounded-lg text-xs font-semibold text-[#6B7280] hover:text-[#202124] transition-all";
        }

        function copyJson() {
            if (!lastResponseData) return;
            navigator.clipboard.writeText(JSON.stringify(lastResponseData, null, 2));
            showToast("JSON response copied to clipboard.", true);
        }

        function escapeHtml(s) {
            return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        }

        function escapeAttr(s) {
            return String(s).replace(/&/g, "&amp;").replace(/"/g, "&quot;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
        }

        window.addEventListener("DOMContentLoaded", async () => {
            lucide.createIcons();
            document.getElementById("active-server-url").textContent = window.location.origin + CONTEXT_PATH;
            await preloadDropdownData();
            selectModule("customers");
        });
    </script>
</body>
</html>