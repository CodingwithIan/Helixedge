import re

with open('designs/report.html', 'r', encoding='utf-8') as f:
    content = f.read()

new_css = r"""<style>
        .material-symbols-outlined {
            font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
            vertical-align: middle;
        }
        body {
            font-family: 'Inter', sans-serif;
            background-color: #1E293B; /* Deep Slate Canvas */
        }
        .a4-document {
            width: 210mm;
            min-height: 297mm;
            margin: 40px auto;
            background-color: #F8FAFC; /* Clinical Off-White */
            border: 2px solid #0F172A; /* Thick structural border */
            padding: 20mm;
            box-shadow: none !important;
            display: flex;
            flex-direction: column;
        }
        @media print {
            body { background-color: #F8FAFC; }
            .a4-document { margin: 0; border: none; padding: 0; }
            .print\:hidden { display: none !important; }
            header { display: none !important; }
        }
    </style>"""

new_main = """<main class="pt-24 pb-20 px-4">
<div class="a4-document">
    
    <!-- Document Header -->
    <div class="flex justify-between items-start pb-6 border-b-2 border-[#0F172A]">
        <div class="flex flex-col">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto mb-2 mix-blend-multiply">
            <span class="text-[#0F172A] font-bold text-[12px] uppercase tracking-widest">Clinical Ledger System</span>
        </div>
        <div class="text-right flex flex-col items-end gap-1 font-mono text-[11px] text-[#0F172A] uppercase">
            <span>RUN ID: SEQ-8842-A</span>
            <span>SEQ DATE: 11 APR 2026</span>
            <span>PATHOGEN: P. AERUGINOSA</span>
        </div>
    </div>

    <!-- Section 1: Clinical Directive (The Stamp) -->
    <section class="mt-10 bg-[#EF4444] text-[#F8FAFC] p-6 border border-[#0F172A]">
        <div class="flex flex-col gap-1">
            <span class="text-[12px] font-mono tracking-[0.2em] uppercase font-bold">Clinical Directive // AMR Detected</span>
            <h2 class="text-[32px] font-bold uppercase tracking-tight leading-none mt-2">Initiate Colistin IV Immediately.</h2>
            <p class="font-mono text-[12px] mt-4 opacity-90 uppercase">Resistance marker blaNDM-1 confirmed. Standard protocols negated.</p>
        </div>
    </section>

    <!-- Section 2: Avoided Empirical Prescriptions -->
    <section class="mt-8 border border-[#0F172A] p-6">
        <h3 class="text-[14px] font-bold uppercase tracking-widest text-[#0F172A] mb-6 flex items-center gap-2">
            <span class="material-symbols-outlined text-[#EF4444]">warning</span>
            Avoided empirical prescriptions
        </h3>
        <div class="flex flex-col gap-5">
            <!-- Strike item 1 -->
            <div class="flex items-center gap-4">
                <span class="material-symbols-outlined text-[#EF4444] text-[24px]">close</span>
                <span class="text-[20px] font-mono font-bold text-[#0F172A] line-through decoration-[#EF4444] decoration-[3px]">Ceftriaxone</span>
                <div class="ml-auto border-l border-[#CBD5E1] pl-4">
                    <label class="text-[9px] uppercase font-black text-[#64748B] block">Exclusion Reason</label>
                    <span class="font-mono text-[10px] uppercase text-[#0F172A]">blaNDM-1 detected</span>
                </div>
            </div>
            <!-- Strike item 2 -->
            <div class="flex items-center gap-4">
                <span class="material-symbols-outlined text-[#EF4444] text-[24px]">close</span>
                <span class="text-[20px] font-mono font-bold text-[#0F172A] line-through decoration-[#EF4444] decoration-[3px]">Ciprofloxacin</span>
                 <div class="ml-auto border-l border-[#CBD5E1] pl-4">
                    <label class="text-[9px] uppercase font-black text-[#64748B] block">Exclusion Reason</label>
                    <span class="font-mono text-[10px] uppercase text-[#0F172A]">blaNDM-1 detected</span>
                </div>
            </div>
        </div>
    </section>

    <!-- Data Visualization Mock (Flat & Monochome) -->
    <section class="mt-8 flex flex-col gap-4">
        <div class="flex justify-between items-center border-b border-[#CBD5E1] pb-2">
            <h4 class="text-[11px] font-bold uppercase tracking-widest text-[#0F172A]">Genomic sequencing distribution</h4>
            <span class="text-[10px] font-mono text-[#0F172A] font-bold">CONFIDENCE: 99.82%</span>
        </div>
        <div class="h-10 flex items-stretch border border-[#0F172A]">
            <div class="bg-[#0F172A] w-[65%] border-r border-[#F8FAFC]"></div>
            <div class="bg-[#64748B] w-[15%] border-r border-[#F8FAFC]"></div>
            <div class="bg-[#EF4444] w-[12%] border-r border-[#F8FAFC]"></div>
            <div class="bg-[#CBD5E1] w-[8%]"></div>
        </div>
        <div class="flex gap-4 text-[9px] font-bold uppercase tracking-widest text-[#64748B]">
            <div class="flex items-center gap-1.5"><span class="w-2 h-2 bg-[#0F172A]"></span> Wild Type</div>
            <div class="flex items-center gap-1.5"><span class="w-2 h-2 bg-[#64748B]"></span> Variant</div>
            <div class="flex items-center gap-1.5"><span class="w-2 h-2 bg-[#EF4444]"></span> AMR Marker</div>
            <div class="flex items-center gap-1.5"><span class="w-2 h-2 bg-[#CBD5E1]"></span> Unknown</div>
        </div>
    </section>

    <!-- Section 3: Signature Block -->
    <section class="mt-auto pt-24 border-t-0 p-6 px-0 pb-0">
        <div class="grid grid-cols-2 gap-12">
            <div class="flex flex-col">
                <div class="h-10 border-b border-[#0F172A]"></div>
                <label class="text-[10px] uppercase font-bold tracking-widest text-[#0F172A] mt-2">Authorizing Clinician</label>
            </div>
            <div class="flex flex-col">
                <div class="h-10 border-b border-[#0F172A]"></div>
                <label class="text-[10px] uppercase font-bold tracking-widest text-[#0F172A] mt-2">Medical License Reg</label>
            </div>
        </div>
        <div class="mt-12 flex justify-between items-center text-[10px] text-[#64748B] font-mono border-t border-[#CBD5E1] pt-4 uppercase">
            <p>HelixEdge Precision Ledger v1.0</p>
            <p>Page 01 of 01</p>
        </div>
    </section>
</div>

<!-- Floating Action for Clinical Context -->
<div class="fixed bottom-8 right-8 flex flex-col gap-4 print:hidden">
    <button class="bg-[#0F172A] text-[#F8FAFC] px-6 py-4 shadow-none hover:bg-[#1E293B] transition-colors flex items-center gap-3 border border-[#CBD5E1]/20 cursor-pointer" onclick="window.print()">
        <span class="material-symbols-outlined text-[18px]">print</span>
        <span class="text-xs font-bold uppercase tracking-widest">Generate Hardcopy</span>
    </button>
</div>
</main>"""

content = re.sub(r'<style>.*?</style>', new_css, content, flags=re.DOTALL)
match = re.search(r'<main.*?</main>', content, re.DOTALL)
if match:
    content = content[:match.start()] + new_main + content[match.end():]
    with open('designs/report.html', 'w', encoding='utf-8') as f:
        f.write(content)
    print("Replaced report HTML")

# Repeat exactly identical structural patch for `clinical_report.html` as they render the same core layout
with open('designs/clinical_report.html', 'r', encoding='utf-8') as f:
    content_cr = f.read()

content_cr = re.sub(r'<style>.*?</style>', new_css, content_cr, flags=re.DOTALL)
match_cr = re.search(r'<main.*?</main>', content_cr, re.DOTALL)
if match_cr:
    content_cr = content_cr[:match_cr.start()] + new_main + content_cr[match_cr.end():]
    with open('designs/clinical_report.html', 'w', encoding='utf-8') as f:
        f.write(content_cr)
    print("Replaced clinical_report HTML")

