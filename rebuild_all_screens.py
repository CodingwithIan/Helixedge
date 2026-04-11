import os

common_head = """<!DOCTYPE html>
<html class="light" lang="en">
<head>
    <meta charset="utf-8"/>
    <meta content="width=device-width, initial-scale=1.0" name="viewport"/>
    <title>HelixEdge</title>
    <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&display=swap" rel="stylesheet"/>
    <link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet"/>
    <style>
        body {
            font-family: 'Inter', sans-serif;
            background-color: #F8FAFC;
            color: #0F172A;
        }
        .material-symbols-outlined {
            font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
            vertical-align: middle;
        }
        /* Strict Brutalist Resets */
        * { box-shadow: none !important; border-radius: 0px !important; text-transform: none; }
        .uppercase-strict { text-transform: uppercase !important; }
        .brutalist-border { border: 1px solid #0F172A; }
        .brutalist-border-b { border-bottom: 1px solid #0F172A; }
        .brutalist-border-r { border-right: 1px solid #0F172A; }
        .brutalist-border-l { border-left: 1px solid #0F172A; }
        .brutalist-border-t { border-top: 1px solid #0F172A; }
    </style>
</head>
<body class="h-screen flex flex-col overflow-hidden bg-[#F8FAFC]">
"""

nav_template = """
<header class="bg-[#F8FAFC] brutalist-border-b flex justify-between items-center w-full px-6 h-16 shrink-0">
    <div class="flex items-center gap-8">
        <div class="flex items-center gap-3">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-6 w-auto mix-blend-multiply">
            <span class="text-[12px] font-bold uppercase-strict tracking-widest text-[#0F172A]">HelixEdge</span>
        </div>
        <nav class="hidden md:flex gap-6">
            <a class="text-[11px] uppercase-strict font-bold tracking-widest text-[#64748B] hover:text-[#0F172A] pb-1 transition-colors {active_a}" href="mode_A.html">Clinical</a>
            <a class="text-[11px] uppercase-strict font-bold tracking-widest text-[#64748B] hover:text-[#0F172A] pb-1 transition-colors {active_b}" href="mode_B.html">Analysis</a>
            <a class="text-[11px] uppercase-strict font-bold tracking-widest text-[#64748B] hover:text-[#0F172A] pb-1 transition-colors {active_list}" href="patient_list.html">Ledger</a>
            <a class="text-[11px] uppercase-strict font-bold tracking-widest text-[#64748B] hover:text-[#0F172A] pb-1 transition-colors {active_moh}" href="MoH.html">Fleet Command</a>
        </nav>
    </div>
    <div class="flex items-center gap-4">
        <div class="font-mono text-[10px] text-[#0D9488] uppercase-strict tracking-widest border border-[#0D9488] px-3 py-1 bg-[#0D9488]/10">
            System Offline • Local Runtime Active
        </div>
    </div>
</header>
"""

script_template = """
<script>
  const pages = ['landing.html','sign_in.html','sign_up.html','sample_upload.html','patient_list.html','mode_A.html','mode_B.html','clinical_report.html','MoH.html'];
  document.addEventListener('keydown', (e) => {
    const current = window.location.pathname.split('/').pop() || 'landing.html';
    const idx = pages.indexOf(current);
    if(idx === -1) return;
    if(e.key === 'ArrowRight' && idx < pages.length - 1) window.location.href = pages[idx + 1];
    if(e.key === 'ArrowLeft' && idx > 0) window.location.href = pages[idx - 1];
  });
</script>
</body>
</html>
"""

# MODE A
mode_a = common_head + nav_template.format(active_a="text-[#0D9488] border-b-2 border-[#0D9488]", active_b="", active_list="", active_moh="") + """
<main class="flex-1 flex flex-col relative w-full h-full p-8 bg-[#F8FAFC]">
    <!-- Top Left Alert Box -->
    <div class="absolute top-8 left-8 brutalist-border bg-white p-4 max-w-sm">
        <h3 class="text-[10px] font-bold text-[#EF4444] uppercase-strict tracking-widest mb-4 border-b border-[#EF4444] pb-2">Avoided Empirical Prescriptions</h3>
        <ul class="text-[11px] font-mono text-[#0F172A] space-y-2 uppercase-strict">
            <li class="flex justify-between border-b border-[#CBD5E1] pb-1">
                <span>Ceftriaxone</span>
                <span class="text-[#EF4444]">Contraindicated</span>
            </li>
            <li class="flex justify-between border-b border-[#CBD5E1] pb-1">
                <span>Azithromycin</span>
                <span class="text-[#EF4444]">Res. detected</span>
            </li>
        </ul>
    </div>

    <!-- Top Right Telemetry Bar -->
    <div class="absolute top-8 right-8 h-8 flex items-center justify-end">
        <div class="font-mono text-[10px] font-bold text-[#0F172A] tracking-widest border border-[#0F172A] p-2 bg-white">
            SYS.OK // SYNC.LIVE // 14:02:44
        </div>
    </div>

    <!-- Central Traffic Light Card Area -->
    <div class="flex-1 flex items-center justify-center">
        <!-- State: Safe -->
        <div class="w-[700px] border-4 border-[#10B981] bg-[#10B981]/10 flex flex-col justify-center items-center p-16 text-center">
            <span class="material-symbols-outlined text-[#10B981] text-[80px] mb-6" style="font-variation-settings: 'FILL' 1;">check_circle</span>
            <h1 class="text-[#0F172A] text-[48px] font-black uppercase-strict tracking-tighter leading-none mb-2">Standard Protocol</h1>
            <p class="font-mono text-[12px] text-[#0F172A] uppercase-strict tracking-widest mt-4">Safe to proceed. Sequence cleared against AMR database.</p>
        </div>
    </div>

    <!-- Bottom Action Area -->
    <div class="absolute bottom-16 left-0 right-0 flex justify-center">
        <a href="sample_upload.html" class="px-8 py-4 bg-[#0F172A] text-[#F8FAFC] text-[12px] font-bold uppercase-strict tracking-widest brutalist-border hover:bg-[#1E293B] transition-colors flex items-center gap-2">
            Initialize Next Assay
            <span class="material-symbols-outlined text-[16px]">science</span>
        </a>
    </div>
</main>
""" + script_template

# MODE B
mode_b = common_head + nav_template.format(active_a="", active_b="text-[#0D9488] border-b-2 border-[#0D9488]", active_list="", active_moh="") + """
<main class="flex-1 grid grid-cols-12 gap-0 overflow-hidden brutalist-border-t">
    
    <!-- Left Column: Quality Metrics -->
    <section class="col-span-3 brutalist-border-r flex flex-col bg-white overflow-y-auto">
        <div class="p-4 brutalist-border-b bg-[#F8FAFC] sticky top-0 z-10 flex justify-between">
            <h2 class="text-[10px] font-bold tracking-widest text-[#0F172A] uppercase-strict">Quality Metrics</h2>
            <span class="material-symbols-outlined text-[14px]">analytics</span>
        </div>
        <div class="p-4 flex flex-col gap-8">
            <!-- Sparkline 1 -->
            <div>
                <div class="flex justify-between items-baseline mb-2">
                    <h3 class="text-[11px] font-bold uppercase-strict">Q-Score</h3>
                    <span class="font-mono text-[10px] font-bold text-[#10B981]">Avg: 34.2</span>
                </div>
                <div class="h-24 w-full brutalist-border relative">
                    <svg class="absolute inset-0 h-full w-full" preserveAspectRatio="none" viewBox="0 0 100 100">
                        <polyline fill="none" points="0,80 10,75 20,40 30,50 40,20 50,30 60,10 70,25 80,15 90,5 100,20" stroke="#0F172A" stroke-linecap="square" stroke-linejoin="miter" stroke-width="2"></polyline>
                    </svg>
                    <div class="absolute bottom-0 left-0 w-full h-[1px] bg-[#0F172A] opacity-20"></div>
                </div>
            </div>
            <!-- Sparkline 2 -->
            <div>
                <div class="flex justify-between items-baseline mb-2">
                    <h3 class="text-[11px] font-bold uppercase-strict">Error Rates</h3>
                    <span class="font-mono text-[10px] font-bold text-[#EF4444]">0.02%</span>
                </div>
                <div class="h-24 w-full brutalist-border relative">
                    <svg class="absolute inset-0 h-full w-full" preserveAspectRatio="none" viewBox="0 0 100 100">
                        <polyline fill="none" points="0,95 15,90 25,92 40,85 55,70 65,88 75,90 85,85 100,95" stroke="#EF4444" stroke-linecap="square" stroke-linejoin="miter" stroke-width="2"></polyline>
                    </svg>
                </div>
            </div>
            <!-- Flat Bar Chart -->
            <div>
                <div class="flex justify-between items-baseline mb-2">
                    <h3 class="text-[11px] font-bold uppercase-strict">Read Length</h3>
                    <span class="font-mono text-[10px] font-bold text-[#0F172A]">N50: 12kb</span>
                </div>
                <div class="h-24 w-full brutalist-border flex items-end p-1">
                    <div class="w-1/12 bg-[#64748B] h-[10%]"></div><div class="w-1/12 bg-[#64748B] h-[20%]"></div>
                    <div class="w-1/12 bg-[#64748B] h-[40%]"></div><div class="w-1/12 bg-[#64748B] h-[80%]"></div>
                    <div class="w-1/12 bg-[#0F172A] h-[100%]"></div><div class="w-1/12 bg-[#64748B] h-[70%]"></div>
                    <div class="w-1/12 bg-[#64748B] h-[50%]"></div><div class="w-1/12 bg-[#64748B] h-[30%]"></div>
                    <div class="w-1/12 bg-[#64748B] h-[15%]"></div><div class="w-1/12 bg-[#64748B] h-[5%]"></div>
                </div>
            </div>
        </div>
    </section>

    <!-- Center Column: AMR Hits Feed -->
    <section class="col-span-5 brutalist-border-r flex flex-col bg-white">
        <div class="p-4 brutalist-border-b bg-[#F8FAFC] flex justify-between items-center shrink-0">
            <h2 class="text-[10px] font-bold tracking-widest text-[#0F172A] uppercase-strict">Real-time AMR hits</h2>
            <button class="text-[10px] font-bold tracking-widest text-[#0F172A] uppercase-strict border border-[#0F172A] px-2 py-1">Filter</button>
        </div>
        <div class="flex-1 overflow-y-auto">
            <table class="w-full text-left border-collapse">
                <thead class="sticky top-0 bg-[#F8FAFC] brutalist-border-b">
                    <tr class="text-[9px] text-[#64748B] uppercase-strict tracking-widest font-bold">
                        <th class="p-3 w-24">Time</th><th class="p-3">Pathogen</th><th class="p-3">Gene</th><th class="p-3 text-right">Conf.</th>
                    </tr>
                </thead>
                <tbody class="font-mono text-[11px] uppercase-strict">
                    <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9] cursor-pointer">
                        <td class="p-3">14:02:11</td><td class="p-3 font-bold text-[#0F172A]">E. coli</td>
                        <td class="p-3"><span class="text-[#EF4444] border border-[#EF4444] px-1 font-bold">AmpC +</span></td>
                        <td class="p-3 text-right">99.8%</td>
                    </tr>
                    <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9] cursor-pointer">
                        <td class="p-3">14:01:45</td><td class="p-3 font-bold text-[#0F172A]">K. pneumoniae</td>
                        <td class="p-3"><span class="text-[#F59E0B] border border-[#F59E0B] px-1 font-bold">CTX-M-15</span></td>
                        <td class="p-3 text-right">95.2%</td>
                    </tr>
                    <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9] cursor-pointer">
                        <td class="p-3">14:00:12</td><td class="p-3 font-bold text-[#0F172A]">S. aureus</td>
                        <td class="p-3 text-[#64748B]">mecA -</td><td class="p-3 text-right">99.9%</td>
                    </tr>
                    <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9] cursor-pointer">
                        <td class="p-3">13:58:30</td><td class="p-3 font-bold text-[#0F172A]">P. aeruginosa</td>
                        <td class="p-3 text-[#64748B]">VIM -</td><td class="p-3 text-right">98.5%</td>
                    </tr>
                    <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9] cursor-pointer bg-[#EF4444]/5">
                        <td class="p-3">13:55:05</td><td class="p-3 font-bold text-[#0F172A]">A. baumannii</td>
                        <td class="p-3"><span class="text-[#EF4444] border border-[#EF4444] px-1 font-bold">OXA-23 +</span></td>
                        <td class="p-3 text-right">99.1%</td>
                    </tr>
                </tbody>
            </table>
        </div>
    </section>

    <!-- Right Column: Alignment Heatmap -->
    <section class="col-span-4 flex flex-col bg-white">
        <div class="p-4 brutalist-border-b bg-[#F8FAFC] shrink-0">
            <h2 class="text-[10px] font-bold tracking-widest text-[#0F172A] uppercase-strict">Regional alignment heatmap</h2>
        </div>
        <div class="flex-1 p-4 flex flex-col gap-4 overflow-y-auto">
            <div class="flex justify-between items-end mb-2">
                <span class="text-[10px] font-mono font-bold text-[#0F172A] border border-[#0F172A] px-2 py-1 uppercase-strict">REF: NC_000913.3</span>
            </div>
            
            <!-- Brutalist Grid representation -->
            <div class="brutalist-border p-1 bg-white aspect-square w-full">
                <div class="grid grid-cols-10 grid-rows-10 w-full h-full gap-0 bg-[#0F172A]/10 border border-[#0F172A]/10">
                    <div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-80 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-90 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-100 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-5 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div><div class="bg-[#EF4444] opacity-100 border-[0.5px] border-white cursor-pointer relative"><div class="absolute -inset-1 border-2 border-[#0F172A]"></div></div><div class="bg-[#0D9488] opacity-80 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-70 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0F172A] opacity-90 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0F172A] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-5 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div>
                    <!-- (Repeating pattern abstracted logically for hardware performance constraint) -->
                    <div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-70 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-80 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-90 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-100 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-70 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-80 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-5 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-80 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-70 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-90 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-100 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-50 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-70 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-80 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-60 border-[0.5px] border-white"></div>
                    <div class="bg-[#0D9488] opacity-5 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-10 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-20 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-40 border-[0.5px] border-white"></div><div class="bg-[#0D9488] opacity-30 border-[0.5px] border-white"></div>
                </div>
            </div>

            <!-- Inspect Locus Block -->
            <div class="mt-4 brutalist-border bg-white text-[11px] p-4 uppercase-strict">
                <h4 class="font-bold text-[#0F172A] mb-3 border-b border-[#0F172A] pb-1">Selected Target Locus</h4>
                <div class="grid grid-cols-2 gap-4 font-mono font-bold text-[#0F172A]">
                    <div>POS: <span class="font-normal text-[#64748B]">4,128,930</span></div>
                    <div>COV: <span class="font-normal text-[#64748B]">145X</span></div>
                    <div>GEN: <span class="font-normal text-[#64748B]">BLACTX-M</span></div>
                    <div>ALR: <span class="text-[#EF4444] border border-[#EF4444] px-1 bg-[#EF4444]/10">ACTIVE</span></div>
                </div>
            </div>
        </div>
    </section>

</main>
""" + script_template

# MoH
moh = common_head + nav_template.format(active_a="", active_b="", active_list="", active_moh="text-[#0D9488] border-b-2 border-[#0D9488]") + """
<main class="flex-1 grid grid-cols-10 h-full bg-[#F8FAFC]">
    
    <!-- Left Column: Nodes (20%) -->
    <section class="col-span-2 brutalist-border-r flex flex-col bg-white">
        <div class="p-4 brutalist-border-b bg-[#F8FAFC]">
            <h2 class="text-[10px] font-bold tracking-widest uppercase-strict text-[#0F172A]">Active Operational Nodes</h2>
        </div>
        <div class="flex-1 overflow-y-auto">
            <!-- Node List using exact flat squares and brutalist borders -->
            <div class="p-4 border-b border-[#E2E8F0] flex items-start gap-4">
                <div class="w-3 h-3 bg-[#10B981] brutalist-border shrink-0 mt-0.5"></div>
                <div class="flex flex-col uppercase-strict pb-1">
                    <span class="text-[12px] font-bold text-[#0F172A]">Kemri Alupe (Busia)</span>
                    <span class="text-[9px] text-[#64748B] font-mono">OP • 0.4MS</span>
                </div>
            </div>
            
            <div class="p-4 border-b border-[#E2E8F0] flex items-start gap-4">
                <div class="w-3 h-3 bg-[#F59E0B] brutalist-border shrink-0 mt-0.5"></div>
                <div class="flex flex-col uppercase-strict pb-1">
                    <span class="text-[12px] font-bold text-[#0F172A]">Malaba Border Post</span>
                    <span class="text-[9px] text-[#64748B] font-mono">SYNC • 12.1KB/S</span>
                </div>
            </div>
            
            <div class="p-4 border-b border-[#E2E8F0] flex items-start gap-4 bg-[#EF4444]/10">
                <div class="w-3 h-3 bg-[#EF4444] brutalist-border shrink-0 mt-0.5"></div>
                <div class="flex flex-col uppercase-strict pb-1">
                    <span class="text-[12px] font-bold text-[#0F172A]">Busia Referral</span>
                    <span class="text-[9px] text-[#EF4444] font-mono font-bold">INCIDENT • CRITICAL</span>
                </div>
            </div>

            <div class="p-4 flex justify-between items-center bg-[#F8FAFC] brutalist-border-t border-b border-[#0F172A] mt-8 mx-4">
                <span class="text-[10px] uppercase-strict tracking-widest text-[#64748B]">Total Active</span>
                <span class="font-mono text-[12px] font-bold text-[#0F172A]">142</span>
            </div>
        </div>
    </section>

    <!-- Center Column: Map (60%) -->
    <section class="col-span-6 relative bg-white flex flex-col brutalist-border-r">
        <div class="absolute inset-0 z-0 p-8 flex items-center justify-center pointer-events-none opacity-50">
            <!-- Brutalist Vector Map Outline -->
            <svg class="w-full h-full stroke-[#0F172A] fill-none" style="stroke-width: 1px;" viewBox="0 0 800 600">
                <path d="M400 0 L420 50 L410 120 L450 180 L440 250 L460 300 L445 400 L470 500 L450 600"></path>
                <path d="M0 250 L100 240 L200 260 L300 245 L400 250 L500 255 L600 240 L800 250"></path>
                <!-- Hard shaded polygon for hotspot -->
                <path d="M420 230 L460 210 L480 240 L450 270 L425 260 Z" fill="#EF4444" fill-opacity="0.2" stroke="#EF4444" stroke-width="2"></path>
                <!-- Flat rectangles for nodes instead of circles -->
                <rect x="408" y="118" width="6" height="6" fill="#0F172A"></rect>
                <rect x="438" y="248" width="8" height="8" fill="#EF4444"></rect>
                <rect x="428" y="238" width="6" height="6" fill="#0F172A"></rect>
            </svg>
        </div>

        <div class="absolute top-6 left-6 z-10">
            <div class="brutalist-border bg-white px-4 py-2 text-[10px] font-mono font-bold uppercase-strict flex items-center gap-3">
                <span class="w-2 h-2 bg-[#EF4444] brutalist-border"></span>
                Threat Level: Alpha-Strike
            </div>
        </div>

        <div class="absolute bottom-6 right-6 z-10 w-64 bg-white brutalist-border p-4">
            <div class="text-[9px] uppercase-strict tracking-widest text-[#64748B] mb-2">Coordinate Lock</div>
            <div class="text-[12px] font-mono text-[#0F172A] font-bold border-b border-[#0F172A] pb-2 mb-2">0°27'43.2"N  34°06'32.4"E</div>
            <div class="flex gap-1 h-3">
                <div class="w-2/3 bg-[#0F172A]"></div>
                <div class="w-1/6 bg-[#EF4444]"></div>
                <div class="w-1/6 bg-[#64748B]/30"></div>
            </div>
        </div>

        <footer class="mt-auto brutalist-border-t p-4 z-10 flex justify-between uppercase-strict text-[9px] font-mono font-bold text-[#64748B] bg-white">
            <div>Local Render • Edge Relay Active</div>
            <div class="flex gap-4"><span>LAT:422MS</span><span>LOSS:0.002%</span></div>
        </footer>
    </section>

    <!-- Right Column: Telemetry Charts (20%) -->
    <section class="col-span-2 bg-[#F8FAFC] flex flex-col p-6">
        <h2 class="text-[10px] font-bold tracking-widest uppercase-strict text-[#0F172A] mb-6">Threat Telemetry</h2>
        
        <div class="brutalist-border bg-white p-4 mb-8 border-l-4 border-l-[#EF4444]">
            <h3 class="text-[10px] font-bold text-[#EF4444] uppercase-strict tracking-widest mb-2 border-b border-[#EF4444] pb-2">Critical Flag: MDR Cholera</h3>
            <p class="text-[10px] font-mono uppercase-strict text-[#0F172A] mt-2">Ciprofloxacin resistance verified in Busia referral isolates. Pivot immediately.</p>
        </div>

        <div class="space-y-6">
            <h3 class="text-[9px] font-bold uppercase-strict tracking-widest text-[#64748B]">Voided Empirical Tx (30d)</h3>
            <div class="space-y-5">
                <div>
                    <div class="flex justify-between text-[10px] font-mono font-bold uppercase-strict mb-1">
                        <span class="text-[#0F172A]">Ceftriaxone</span>
                        <span class="text-[#0F172A]">88.2% RES</span>
                    </div>
                    <div class="h-4 w-full brutalist-border flex bg-white">
                        <div class="h-full bg-[#0F172A]" style="width: 88.2%;"></div>
                    </div>
                </div>
                <div>
                    <div class="flex justify-between text-[10px] font-mono font-bold uppercase-strict mb-1">
                        <span class="text-[#0F172A]">Azithromycin</span>
                        <span class="text-[#0F172A]">74.5% RES</span>
                    </div>
                    <div class="h-4 w-full brutalist-border flex bg-white">
                        <div class="h-full bg-[#0F172A]" style="width: 74.5%;"></div>
                    </div>
                </div>
                <div>
                    <div class="flex justify-between text-[10px] font-mono font-bold uppercase-strict mb-1">
                        <span class="text-[#0F172A]">Amoxicillin</span>
                        <span class="text-[#0F172A]">62.1% RES</span>
                    </div>
                    <div class="h-4 w-full brutalist-border flex bg-white">
                        <div class="h-full bg-[#0F172A]" style="width: 62.1%;"></div>
                    </div>
                </div>
            </div>
        </div>
    </section>
</main>
""" + script_template

patient_list = common_head + nav_template.format(active_a="", active_b="", active_list="text-[#0D9488] border-b-2 border-[#0D9488]", active_moh="") + """
<main class="flex-1 flex flex-col p-8 w-full max-w-[1200px] mx-auto overflow-hidden">
    <div class="flex justify-between items-end mb-6 brutalist-border-b pb-4">
        <div>
            <h1 class="text-2xl font-black uppercase-strict tracking-tighter text-[#0F172A]">Clinical Sequence Ledger</h1>
            <p class="text-[10px] font-mono font-bold uppercase-strict text-[#64748B] mt-1">Aggregated ingestion tracking table</p>
        </div>
        <a href="sample_upload.html" class="px-6 py-3 bg-[#0F172A] text-[#F8FAFC] text-[10px] font-bold uppercase-strict tracking-widest brutalist-border hover:bg-[#1E293B] transition-colors">
            + New Ingestion
        </a>
    </div>

    <div class="flex-1 brutalist-border bg-white overflow-hidden flex flex-col">
        <table class="w-full text-left border-collapse">
            <thead class="bg-[#F8FAFC] brutalist-border-b">
                <tr class="text-[10px] text-[#0F172A] uppercase-strict tracking-widest font-bold">
                    <th class="p-4 border-r border-[#E2E8F0]">Run ID</th>
                    <th class="p-4 border-r border-[#E2E8F0]">Target Loc</th>
                    <th class="p-4 border-r border-[#E2E8F0]">Status</th>
                    <th class="p-4 border-r border-[#E2E8F0]">AMR Flg</th>
                    <th class="p-4 text-right">Action Grid</th>
                </tr>
            </thead>
            <tbody class="font-mono text-[11px] uppercase-strict">
                <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9]">
                    <td class="p-4 font-bold text-[#0F172A] border-r border-[#E2E8F0]">SEQ-8842-A</td>
                    <td class="p-4 border-r border-[#E2E8F0] text-[#64748B]">BUSIA-REF-14</td>
                    <td class="p-4 border-r border-[#E2E8F0]"><span class="text-[#0D9488] font-bold">COMPLETED</span></td>
                    <td class="p-4 border-r border-[#E2E8F0]"><span class="text-[#EF4444] border border-[#EF4444] bg-[#EF4444]/10 px-2 py-1 font-bold">DETECTED</span></td>
                    <td class="p-4 text-right">
                        <a href="report.html" class="brutalist-border px-3 py-1 bg-white hover:bg-[#0F172A] hover:text-white transition-colors">View Rpt</a>
                    </td>
                </tr>
                <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9]">
                    <td class="p-4 font-bold text-[#0F172A] border-r border-[#E2E8F0]">SEQ-8843-B</td>
                    <td class="p-4 border-r border-[#E2E8F0] text-[#64748B]">ALUPE-STA-2</td>
                    <td class="p-4 border-r border-[#E2E8F0]"><span class="text-[#F59E0B] font-bold">SYNCING...</span></td>
                    <td class="p-4 border-r border-[#E2E8F0]"><span class="text-[#64748B]">PENDING</span></td>
                    <td class="p-4 text-right">
                        <span class="brutalist-border px-3 py-1 bg-[#E2E8F0] text-[#94A3B8] cursor-not-allowed">Wait</span>
                    </td>
                </tr>
                <tr class="border-b border-[#E2E8F0] hover:bg-[#F1F5F9]">
                    <td class="p-4 font-bold text-[#0F172A] border-r border-[#E2E8F0]">SEQ-8839-X</td>
                    <td class="p-4 border-r border-[#E2E8F0] text-[#64748B]">MALABA-01</td>
                    <td class="p-4 border-r border-[#E2E8F0]"><span class="text-[#0D9488] font-bold">COMPLETED</span></td>
                    <td class="p-4 border-r border-[#E2E8F0]"><span class="text-[#0F172A] font-bold">CLEAR</span></td>
                    <td class="p-4 text-right">
                        <a href="report.html" class="brutalist-border px-3 py-1 bg-white hover:bg-[#0F172A] hover:text-white transition-colors">View Rpt</a>
                    </td>
                </tr>
            </tbody>
        </table>
    </div>
</main>
""" + script_template


with open('designs/mode_A.html', 'w') as f: f.write(mode_a)
with open('designs/mode_B.html', 'w') as f: f.write(mode_b)
with open('designs/MoH.html', 'w') as f: f.write(moh)
with open('designs/patient_list.html', 'w') as f: f.write(patient_list)

