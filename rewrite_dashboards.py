import re

def rewrite_page(filepath, title, active_tab):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # CSS upgrade
    new_css = r"""<style>
        .material-symbols-outlined {
            font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
            vertical-align: middle;
        }
        body {
            font-family: 'Inter', sans-serif;
            background-color: #0F172A; /* Deep Slate Background */
            color: #F8FAFC;
        }
        .brutalist-grid {
            display: grid;
            gap: 1px;
            background-color: rgba(203, 213, 225, 0.2); /* Ghost Borders */
            border: 1px solid rgba(203, 213, 225, 0.2);
        }
        .brutalist-panel {
            background-color: #1E293B;
            padding: 1.5rem;
        }
    </style>"""

    # We will just replace the core body.
    body_content = ""
    if "mode_A" in filepath:
        body_content = """
<header class="flex justify-between items-center w-full px-6 py-4 border-b border-[#CBD5E1]/20 bg-[#0F172A] fixed top-0 z-50">
    <div class="flex items-center gap-8">
        <div class="flex items-center gap-3">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-6 w-auto mix-blend-screen opacity-90" style="filter: invert(1);">
            <div class="text-sm font-bold tracking-widest text-[#F8FAFC] uppercase">HelixEdge</div>
        </div>
        <nav class="hidden md:flex items-center gap-6">
            <a class="text-[#0D9488] border-b border-[#0D9488] font-bold text-xs uppercase tracking-widest pb-1" href="mode_A.html">Clinical Dashboard</a>
            <a class="text-[#94A3B8] hover:text-[#F8FAFC] text-xs uppercase tracking-widest pb-1 transition-colors" href="mode_B.html">Sequence Analysis</a>
            <a class="text-[#94A3B8] hover:text-[#F8FAFC] text-xs uppercase tracking-widest pb-1 transition-colors" href="MoH.html">MoH Telemetry</a>
        </nav>
    </div>
    <div class="text-[10px] font-mono text-[#0D9488] uppercase tracking-widest border border-[#0D9488]/30 px-3 py-1 bg-[#0D9488]/10">
        System Offline • Local Runtime Active
    </div>
</header>

<main class="pt-24 px-6 pb-10 max-w-[1600px] mx-auto min-h-screen">
    <div class="flex justify-between items-end mb-6">
        <div>
            <h1 class="text-3xl font-bold uppercase tracking-tight text-[#F8FAFC]">Clinical Protocol Overview</h1>
            <p class="text-xs font-mono text-[#94A3B8] uppercase mt-2">Active Surveillance Grid</p>
        </div>
        <button class="bg-[#0D9488] text-[#F8FAFC] px-6 py-3 font-bold text-xs uppercase tracking-widest hover:bg-[#0F766E] transition-colors border border-[#0D9488]">
            Ingest Sample Sequence
        </button>
    </div>

    <div class="brutalist-grid grid-cols-1 lg:grid-cols-3">
        <!-- Main Stats -->
        <div class="brutalist-panel lg:col-span-2 flex flex-col justify-between">
            <div class="flex justify-between items-start mb-8">
                <h2 class="text-xs font-bold uppercase tracking-widest text-[#94A3B8]">Analyzed Sequences (72h)</h2>
                <span class="material-symbols-outlined text-[#0D9488]">analytics</span>
            </div>
            <div class="text-6xl font-bold text-[#F8FAFC] mb-2 tracking-tighter">1,048</div>
            <div class="h-24 w-full border-b border-[#CBD5E1]/20 flex items-end gap-1 overflow-hidden mt-4">
                <!-- Flat vector representation -->
                <div class="w-1/12 bg-[#0D9488]/20 h-[30%]"></div>
                <div class="w-1/12 bg-[#0D9488]/40 h-[45%]"></div>
                <div class="w-1/12 bg-[#0D9488]/60 h-[70%]"></div>
                <div class="w-1/12 bg-[#0D9488]/80 h-[50%]"></div>
                <div class="w-1/12 bg-[#0D9488] h-[90%]"></div>
                <div class="w-1/12 bg-[#0D9488]/40 h-[60%]"></div>
            </div>
        </div>

        <!-- Critical Alerts -->
        <div class="brutalist-panel bg-[#EF4444]/10 border-b-4 border-[#EF4444]">
             <div class="flex justify-between items-start mb-6">
                <h2 class="text-xs font-bold uppercase tracking-widest text-[#EF4444]">AMR Detections</h2>
                <span class="material-symbols-outlined text-[#EF4444]">warning</span>
            </div>
            <ul class="flex flex-col gap-4">
                <li class="border border-[#EF4444]/20 p-3 bg-[#0F172A]">
                    <div class="flex justify-between">
                        <span class="font-mono text-sm font-bold text-[#F8FAFC]">S. aureus (MRSA)</span>
                        <span class="text-xs font-bold text-[#EF4444]">CRITICAL</span>
                    </div>
                    <div class="text-[10px] text-[#94A3B8] font-mono mt-2 uppercase">Marker: mecA • Seq: #883-AL</div>
                </li>
                <li class="border border-[#EF4444]/20 p-3 bg-[#0F172A]">
                    <div class="flex justify-between">
                        <span class="font-mono text-sm font-bold text-[#F8FAFC]">K. pneumoniae</span>
                        <span class="text-xs font-bold text-[#EF4444]">CRITICAL</span>
                    </div>
                    <div class="text-[10px] text-[#94A3B8] font-mono mt-2 uppercase">Marker: blaKPC • Seq: #884-TX</div>
                </li>
            </ul>
        </div>
    </div>

    <div class="brutalist-grid grid-cols-1 mt-6">
        <div class="brutalist-panel">
            <h2 class="text-xs font-bold uppercase tracking-widest text-[#94A3B8] mb-6">Recent Clinical Isolates</h2>
            <div class="w-full overflow-x-auto">
                <table class="w-full text-left border-collapse">
                    <thead>
                        <tr class="border-b border-[#CBD5E1]/20">
                            <th class="py-3 px-4 text-[10px] uppercase font-bold tracking-widest text-[#94A3B8]">Sample ID</th>
                            <th class="py-3 px-4 text-[10px] uppercase font-bold tracking-widest text-[#94A3B8]">Pathogen</th>
                            <th class="py-3 px-4 text-[10px] uppercase font-bold tracking-widest text-[#94A3B8]">Confidence</th>
                            <th class="py-3 px-4 text-[10px] uppercase font-bold tracking-widest text-[#94A3B8]">Status</th>
                            <th class="py-3 px-4 text-[10px] uppercase font-bold tracking-widest text-[#94A3B8] text-right">Action</th>
                        </tr>
                    </thead>
                    <tbody class="font-mono text-sm">
                        <tr class="border-b border-[#CBD5E1]/10 hover:bg-[#CBD5E1]/5 transition-colors">
                            <td class="py-4 px-4 text-[#F8FAFC]">SEQ-8842-A</td>
                            <td class="py-4 px-4 text-[#F8FAFC]">P. aeruginosa</td>
                            <td class="py-4 px-4 text-[#0D9488]">99.82%</td>
                            <td class="py-4 px-4 text-[#EF4444]">AMR Flag</td>
                            <td class="py-4 px-4 text-right">
                                <a href="report.html" class="text-[10px] font-bold uppercase tracking-widest text-[#0D9488] border border-[#0D9488]/30 px-3 py-1 hover:bg-[#0D9488]/10 transition-colors">View Report</a>
                            </td>
                        </tr>
                        <tr class="border-b border-[#CBD5E1]/10 hover:bg-[#CBD5E1]/5 transition-colors">
                            <td class="py-4 px-4 text-[#F8FAFC]">SEQ-8843-B</td>
                            <td class="py-4 px-4 text-[#94A3B8]">E. coli (Wild Type)</td>
                            <td class="py-4 px-4 text-[#0D9488]">99.95%</td>
                            <td class="py-4 px-4 text-[#94A3B8]">Cleared</td>
                            <td class="py-4 px-4 text-right">
                                <button class="text-[10px] font-bold uppercase tracking-widest text-[#94A3B8] border border-[#94A3B8]/30 px-3 py-1 opacity-50 cursor-not-allowed">Standard</button>
                            </td>
                        </tr>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</main>
"""
    elif "mode_B" in filepath:
        body_content = """
<header class="flex justify-between items-center w-full px-6 py-4 border-b border-[#CBD5E1]/20 bg-[#0F172A] fixed top-0 z-50">
    <div class="flex items-center gap-8">
        <div class="flex items-center gap-3">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-6 w-auto mix-blend-screen opacity-90" style="filter: invert(1);">
            <div class="text-sm font-bold tracking-widest text-[#F8FAFC] uppercase">HelixEdge</div>
        </div>
        <nav class="hidden md:flex items-center gap-6">
            <a class="text-[#94A3B8] hover:text-[#F8FAFC] text-xs uppercase tracking-widest pb-1 transition-colors" href="mode_A.html">Clinical Dashboard</a>
            <a class="text-[#0D9488] border-b border-[#0D9488] font-bold text-xs uppercase tracking-widest pb-1" href="mode_B.html">Sequence Analysis</a>
            <a class="text-[#94A3B8] hover:text-[#F8FAFC] text-xs uppercase tracking-widest pb-1 transition-colors" href="MoH.html">MoH Telemetry</a>
        </nav>
    </div>
    <div class="text-[10px] font-mono text-[#0D9488] uppercase tracking-widest border border-[#0D9488]/30 px-3 py-1 bg-[#0D9488]/10">
        System Offline • Local Pattern Matching Active
    </div>
</header>

<main class="pt-28 px-6 pb-10 max-w-[1600px] mx-auto min-h-screen">
    <div class="flex gap-6 h-[calc(100vh-160px)]">
        <!-- Left Nav list -->
        <div class="w-80 flex flex-col gap-4 border border-[#CBD5E1]/20 bg-[#1E293B] p-4">
            <div class="relative mb-4">
                <input type="text" placeholder="Search sequence records..." class="w-full bg-[#0F172A] border border-[#CBD5E1]/20 px-3 py-2 text-xs font-mono text-[#F8FAFC] focus:outline-none focus:border-[#0D9488]">
            </div>
            <div class="text-[10px] uppercase font-bold tracking-widest text-[#94A3B8] mb-2">Pending Pipelines</div>
            <div class="flex flex-col gap-2 overflow-y-auto">
                <button class="text-left p-3 border border-[#0D9488] bg-[#0D9488]/10 group">
                    <div class="font-mono text-sm font-bold text-[#F8FAFC] group-hover:text-[#0D9488] transition-colors">SEQ-8842-A</div>
                    <div class="text-[10px] text-[#0D9488] uppercase mt-1">P. aeruginosa • 99.82%</div>
                </button>
                <button class="text-left p-3 border border-[#CBD5E1]/20 bg-[#0F172A] hover:bg-[#1E293B] group transition-colors">
                    <div class="font-mono text-sm font-bold text-[#94A3B8] group-hover:text-[#F8FAFC]">SEQ-8843-B</div>
                    <div class="text-[10px] text-[#64748B] uppercase mt-1">Pending Validation</div>
                </button>
            </div>
        </div>

        <!-- Main Display / Track -->
        <div class="flex-1 flex flex-col border border-[#CBD5E1]/20 bg-[#1E293B] overflow-hidden relative">
            <div class="flex justify-between items-center p-4 border-b border-[#CBD5E1]/20 bg-[#0F172A]">
                <div class="flex items-center gap-4">
                    <span class="text-lg font-bold font-mono text-[#F8FAFC]">SEQ-8842-A</span>
                    <span class="text-[10px] px-2 py-0.5 border border-[#EF4444]/30 bg-[#EF4444]/10 text-[#EF4444] uppercase font-bold tracking-widest">AMR Flag Confirmed</span>
                </div>
                <div class="flex gap-2">
                    <button class="border border-[#CBD5E1]/20 text-[#F8FAFC] bg-[#1E293B] px-4 py-2 text-[10px] font-bold uppercase tracking-widest hover:border-[#0D9488] transition-colors">Recalibrate</button>
                    <a href="report.html" class="bg-[#0D9488] text-[#F8FAFC] px-4 py-2 text-[10px] font-bold uppercase tracking-widest hover:bg-[#0F766E] border border-[#0D9488] transition-colors text-center">Generate Report</a>
                </div>
            </div>
            
            <div class="p-6 flex-1 overflow-y-auto">
                <div class="brutalist-grid grid-cols-2 mb-6">
                    <div class="p-4 bg-[#0F172A] border border-[#CBD5E1]/20">
                        <label class="text-[10px] uppercase font-bold tracking-widest text-[#94A3B8] block mb-2">Detected Strain</label>
                        <div class="text-xl font-mono text-[#F8FAFC]">Pseudomonas aeruginosa</div>
                    </div>
                    <div class="p-4 bg-[#0F172A] border border-[#CBD5E1]/20">
                        <label class="text-[10px] uppercase font-bold tracking-widest text-[#94A3B8] block mb-2">Resistance Marker</label>
                        <div class="text-xl font-mono text-[#EF4444]">blaNDM-1</div>
                    </div>
                </div>

                <!-- Abstract Flat Vector Sequence -->
                <div class="w-full h-32 border border-[#CBD5E1]/20 bg-[#0F172A] flex relative overflow-hidden group">
                    <!-- Overlay Grid -->
                    <div class="absolute inset-0" style="background-image: linear-gradient(to right, #1E293B 1px, transparent 1px); background-size: 20px 100%;"></div>
                    <!-- Mock Flat Sequence lines -->
                    <div class="absolute top-[20%] left-0 w-[40%] h-[2px] bg-[#64748B]"></div>
                    <div class="absolute top-[40%] left-[10%] w-[80%] h-[2px] bg-[#0D9488]"></div>
                    <div class="absolute top-[60%] left-[30%] w-[20%] h-[2px] bg-[#EF4444]"></div>
                    <div class="absolute top-[80%] left-[5%] w-[60%] h-[2px] bg-[#64748B]"></div>
                    
                    <div class="absolute inset-y-0 left-[20%] w-[1px] bg-[#0D9488] opacity-50"></div>
                    <div class="absolute inset-y-0 left-[60%] w-[1px] bg-[#EF4444] opacity-50"></div>

                    <!-- Highlight block -->
                    <div class="absolute top-0 bottom-0 left-[35%] w-[15%] bg-[#EF4444]/10 border-x border-[#EF4444]/50 flex items-end p-2">
                        <span class="text-[9px] font-mono text-[#EF4444] font-bold">MUTATION LOCUS</span>
                    </div>
                </div>
            </div>
            
            <div class="mt-auto border-t border-[#CBD5E1]/20 p-2 bg-[#0F172A] text-center text-[9px] font-mono text-[#64748B] uppercase">
                Render Engine: Flat 2D Ledger • Depth disabled for hardware compliance
            </div>
        </div>
    </div>
</main>
"""
    elif "MoH" in filepath:
        body_content = """
<header class="flex justify-between items-center w-full px-6 py-4 border-b border-[#CBD5E1]/20 bg-[#0F172A] fixed top-0 z-50">
    <div class="flex items-center gap-8">
        <div class="flex items-center gap-3">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-6 w-auto mix-blend-screen opacity-90" style="filter: invert(1);">
            <div class="text-sm font-bold tracking-widest text-[#F8FAFC] uppercase">HelixEdge</div>
        </div>
        <nav class="hidden md:flex items-center gap-6">
            <a class="text-[#94A3B8] hover:text-[#F8FAFC] text-xs uppercase tracking-widest pb-1 transition-colors" href="mode_A.html">Clinical Dashboard</a>
            <a class="text-[#94A3B8] hover:text-[#F8FAFC] text-xs uppercase tracking-widest pb-1 transition-colors" href="mode_B.html">Sequence Analysis</a>
            <a class="text-[#0D9488] border-b border-[#0D9488] font-bold text-xs uppercase tracking-widest pb-1" href="MoH.html">MoH Telemetry</a>
        </nav>
    </div>
    <div class="text-[10px] font-mono text-[#EF4444] uppercase tracking-widest border border-[#EF4444]/30 px-3 py-1 bg-[#EF4444]/10">
        Encrypted Payload Ready
    </div>
</header>

<main class="pt-28 px-6 pb-10 max-w-[1600px] mx-auto min-h-screen flex flex-col">
    <div class="mb-6 border-l-4 border-[#0D9488] pl-4">
        <h1 class="text-2xl font-bold uppercase tracking-tight text-[#F8FAFC]">Ministry of Health Transmission Node</h1>
        <p class="text-xs font-mono text-[#94A3B8] uppercase mt-1">Aggregated Public Health Meta-Data Queue</p>
    </div>

    <!-- 20/60/20 Grid structural setup -->
    <div class="flex flex-1 gap-1">
        <!-- 20% Panel -->
        <div class="w-[20%] flex flex-col gap-1">
            <div class="bg-[#1E293B] border border-[#CBD5E1]/20 p-6 flex-1">
                 <h2 class="text-[10px] font-bold uppercase tracking-widest text-[#94A3B8] mb-4">Transmission Queue</h2>
                 <div class="flex flex-col gap-3">
                    <!-- Queue Item -->
                    <div class="border-l-2 border-[#0D9488] bg-[#0F172A] p-2 pl-3">
                        <div class="text-xs font-mono text-[#F8FAFC]">PKG-71A</div>
                        <div class="text-[9px] text-[#0D9488] uppercase mt-0.5">Ready</div>
                    </div>
                     <div class="border-l-2 border-[#64748B] bg-[#0F172A] p-2 pl-3 opacity-60">
                        <div class="text-xs font-mono text-[#F8FAFC]">PKG-71B</div>
                        <div class="text-[9px] text-[#64748B] uppercase mt-0.5">Pending Batch</div>
                    </div>
                 </div>
            </div>
        </div>

        <!-- 60% Panel -->
        <div class="flex-1 bg-[#1E293B] border border-[#CBD5E1]/20 p-6 flex flex-col relative overflow-hidden">
            <div class="flex justify-between items-center border-b border-[#CBD5E1]/20 pb-4 mb-4">
                <h2 class="text-xs font-bold uppercase tracking-widest text-[#F8FAFC]">Payload Inspection: PKG-71A</h2>
                <div class="font-mono text-[10px] text-[#94A3B8]">SIZE: 4.2 MB • SHA-256: 8f4e...</div>
            </div>
            
            <div class="flex-1 grid grid-cols-2 gap-4">
                <!-- Telemetry Code Window -->
                <div class="bg-[#0F172A] border border-[#CBD5E1]/20 p-4 font-mono text-[11px] text-[#0D9488] overflow-y-auto leading-relaxed">
> INIT SECURE PROTOCOL v4.1
> COMPILING REGIONAL AMR STATISTICS...
[OK] P. aeruginosa isolated incidences: 14
[OK] MRSA isolated incidences: 8
[OK] K. pneumoniae isolated incidences: 2

> STRIPPING PATIENT IDENTIFIERS...
[OK] HIPAA/GDPR SANITIZATION COMPLETE.

> ENCRYPTING PAYLOAD
[####################] 100%

> READY FOR OUTBOUND RELAY WHEN INTERNET DETECTED.
                </div>
                
                <!-- Map / Graph representation (Flat Bricks) -->
                <div class="bg-[#0F172A] border border-[#CBD5E1]/20 flex flex-col gap-2 p-4">
                     <span class="text-[9px] uppercase font-bold text-[#94A3B8]">Regional Hotspot Distribution</span>
                     <div class="flex-1 flex items-end gap-2 border-b border-[#CBD5E1]/20 pb-2">
                        <div class="w-1/4 h-[30%] bg-[#64748B]"></div>
                        <div class="w-1/4 h-[80%] bg-[#EF4444]"></div>
                        <div class="w-1/4 h-[40%] bg-[#0D9488]"></div>
                        <div class="w-1/4 h-[20%] bg-[#64748B]"></div>
                     </div>
                     <div class="flex justify-between text-[9px] font-mono text-[#64748B]">
                        <span>R-NORTH</span>
                        <span>R-CENTRAL</span>
                        <span>R-SOUTH</span>
                        <span>R-EAST</span>
                     </div>
                </div>
            </div>

            <div class="mt-6 flex justify-end gap-4">
                <button class="bg-transparent border border-[#CBD5E1]/20 text-[#F8FAFC] px-6 py-2 text-xs font-bold uppercase tracking-widest hover:bg-[#CBD5E1]/10 transition-colors">Discard</button>
                <button class="bg-[#0D9488] border border-[#0D9488] text-[#F8FAFC] px-6 py-2 text-xs font-bold uppercase tracking-widest hover:bg-[#0F766E] transition-colors">Transmit Payload</button>
            </div>
        </div>

        <!-- 20% Panel -->
        <div class="w-[20%] flex flex-col gap-1">
            <div class="bg-[#1E293B] border border-[#CBD5E1]/20 p-6 flex flex-col gap-6">
                <div>
                   <h2 class="text-[10px] font-bold uppercase tracking-widest text-[#94A3B8]">Connection Status</h2>
                   <div class="flex items-center gap-2 mt-2">
                      <div class="w-2 h-2 bg-[#EF4444] border border-[#EF4444]"></div>
                      <span class="font-mono text-xs text-[#EF4444] font-bold uppercase">Airgapped</span>
                   </div>
                </div>
                 <div>
                   <h2 class="text-[10px] font-bold uppercase tracking-widest text-[#94A3B8]">Last Successful Sync</h2>
                   <div class="font-mono text-xs text-[#F8FAFC] mt-2">08 APR 2026 14:00</div>
                </div>
            </div>
            <div class="bg-[#0F172A] border border-[#CBD5E1]/20 p-4 mt-auto">
                 <div class="text-[9px] font-mono text-[#64748B] uppercase">Local telemetry logging active. Requires physical drive validation to extract outside of sync window.</div>
            </div>
        </div>
    </div>
</main>
"""

    content = re.sub(r'<style>.*?</style>', new_css, content, flags=re.DOTALL)
    match = re.search(r'<body.*?</body>', content, re.DOTALL)
    
    # We will inject the prototype script at the bottom of body
    script = """
<script>
  // Prototype Navigation System - HelixEdge
  const pages = ['landing.html','sign_in.html','sign_up.html','sample_upload.html','mode_A.html','mode_B.html','MoH.html','report.html','clinical_report.html'];
  document.addEventListener('keydown', (e) => {
    const current = window.location.pathname.split('/').pop() || 'landing.html';
    const idx = pages.indexOf(current);
    if(idx === -1) return;
    if(e.key === 'ArrowRight' && idx < pages.length - 1) window.location.href = pages[idx + 1];
    if(e.key === 'ArrowLeft' && idx > 0) window.location.href = pages[idx - 1];
  });
</script>
</body>
"""
    new_body = f'<body class="antialiased font-body">\n{body_content}\n{script}'
    content = content[:match.start()] + new_body + content[match.end():]
    
    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)

rewrite_page('designs/mode_A.html', 'Dashboard', 'mode_A')
rewrite_page('designs/mode_B.html', 'Analysis', 'mode_B')
rewrite_page('designs/MoH.html', 'Ministry', 'MoH')

print("Rewrote mode_A, mode_B, and MoH")
