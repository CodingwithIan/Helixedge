import re

with open('designs/landing.html', 'r', encoding='utf-8') as f:
    content = f.read()

replacement_aside = """<!-- Right Panel: 45% Width, Clinical Off-White -->
<aside class="w-full md:w-[45%] bg-[#F8FAFC] h-[512px] md:h-screen flex items-center justify-center relative border-l border-[#CBD5E1] overflow-hidden">
    
    <!-- Precision Grid Background (Architectural Medical Device feel) -->
    <div class="absolute inset-0 pointer-events-none" style="background-image: linear-gradient(#CBD5E1 1px, transparent 1px), linear-gradient(90deg, #CBD5E1 1px, transparent 1px); background-size: 64px 64px; opacity: 0.3;"></div>

    <!-- Technical Framing lines (Ghost Borders) -->
    <div class="absolute inset-12 border border-[#94A3B8]/30 pointer-events-none hidden md:block">
        <div class="absolute top-1/4 left-0 w-2 h-[1px] bg-[#0D9488]"></div>
        <div class="absolute bottom-1/3 right-0 w-2 h-[1px] bg-[#0D9488]"></div>
        <div class="absolute top-0 right-1/4 w-[1px] h-2 bg-[#0D9488]"></div>
    </div>

    <!-- Minimalist DNA & Genomic Stream (Geometric 2D, NO curves) -->
    <div class="relative w-full max-w-[400px] h-[500px] flex items-center justify-center pointer-events-none">
        
        <!-- Central Helix Axis -->
        <div class="absolute left-1/2 top-10 bottom-10 w-[1px] bg-[#94A3B8]/40 -translate-x-1/2"></div>
        
        <!-- SVG Vector Geometry (Strict Flat 2D, Sharp Angles, No 3D Ribbons) -->
        <svg class="absolute inset-0 w-full h-full" fill="none" viewBox="0 0 400 500" xmlns="http://www.w3.org/2000/svg">
            
            <!-- Rigid 2D horizontal lines representing sequencing reads -->
            <g stroke="#0D9488" stroke-width="2" stroke-linecap="square">
                <line x1="120" y1="100" x2="280" y2="100" opacity="0.8" />
                <line x1="150" y1="140" x2="250" y2="140" opacity="0.4" />
                <line x1="100" y1="180" x2="300" y2="180" opacity="0.9" />
                <line x1="170" y1="220" x2="230" y2="220" opacity="0.3" />
                <line x1="130" y1="260" x2="270" y2="260" opacity="0.7" />
                <line x1="80"  y1="300" x2="320" y2="300" opacity="1.0" /> <!-- Target Sequence -->
                <line x1="160" y1="340" x2="240" y2="340" opacity="0.4" />
                <line x1="140" y1="380" x2="260" y2="380" opacity="0.6" />
                <line x1="110" y1="420" x2="290" y2="420" opacity="0.5" />
            </g>

            <!-- Diagonal Data Connector Lines (Structural wireframe logic) -->
            <path d="M 120 100 L 150 140 L 100 180 L 170 220 L 130 260 L 80 300 L 160 340 L 140 380 L 110 420" stroke="#CBD5E1" stroke-width="1" fill="none" stroke-linejoin="bevel" />
            <path d="M 280 100 L 250 140 L 300 180 L 230 220 L 270 260 L 320 300 L 240 340 L 260 380 L 290 420" stroke="#CBD5E1" stroke-width="1" fill="none" stroke-linejoin="bevel" />
            
            <!-- Targeted Triage Marker (Softened Crimson on AMR hit) -->
            <rect x="78" y="298" width="4" height="4" fill="#0D9488" />
            <rect x="318" y="298" width="4" height="4" fill="#EF4444" /> <!-- AMR Red State Hit -->
            <circle cx="200" cy="300" r="3" fill="#1E293B" stroke="#0D9488" stroke-width="1.5" />
        </svg>

        <!-- Diagnostic Tooltip Overlay (Glassmorphism + Structural Spec) -->
        <!-- background: inverse_surface, left edge: primary -->
        <div class="absolute top-[270px] left-[65%] bg-[#1E293B]/90 backdrop-blur-[12px] border-l-2 border-[#0D9488] p-3 w-[190px] z-10 transition-all rounded-none shadow-[0_24px_48px_rgba(30,41,59,0.1)] hover:border-[#EF4444] cursor-default pointer-events-auto">
            <div class="flex justify-between items-center mb-2 border-b border-[#F8FAFC]/10 pb-1.5">
                <span class="text-[#CBD5E1] font-mono text-[9px] uppercase tracking-[0.1em]">Locus 104.B Shift</span>
                <span class="w-1.5 h-1.5 bg-[#EF4444] block animate-pulse"></span>
            </div>
            <div class="text-[#F1F5F9] font-mono text-[11px] leading-relaxed">
                Ref: <span class="text-[#0D9488]">GATC</span><br/>
                Obj: <span class="text-[#EF4444]">TACC</span><br/>
                <span class="text-[#94A3B8] text-[9px] mt-1.5 block uppercase tracking-wider relative">AMR Marker Detected</span>
            </div>
        </div>

        <!-- Cascading Stream Elements (Raw Genomic Data) -->
        <div class="absolute inset-0 pointer-events-none overflow-hidden">
            <div class="absolute left-[15%] top-[-20%] flex flex-col space-y-3 animate-stream-down text-[#0D9488] font-mono text-[12px] font-bold tracking-[0.2em] opacity-40" style="animation-duration: 10s;">
                <span>C</span><span>G</span><span>T</span><span>G</span><span>C</span><span>A</span><span>T</span>
            </div>
            <div class="absolute right-[22%] top-[-10%] flex flex-col space-y-3 animate-stream-down text-[#0D9488] font-mono text-[10px] font-bold tracking-[0.2em] opacity-20" style="animation-duration: 8s; animation-delay: 2s;">
                <span>A</span><span>G</span><span>C</span><span>A</span><span>T</span><span>G</span>
            </div>
        </div>
    </div>

    <!-- Active Telemetry Block (Bottom Right) -->
    <div class="absolute bottom-8 right-10 text-right flex flex-col items-end gap-2 z-10 pointer-events-none bg-[#F8FAFC]/80 backdrop-blur pb-1 pl-2">
        <span class="font-mono text-[10px] text-[#0F172A] tracking-[0.05em] uppercase flex items-center justify-end gap-2">
            <span class="w-1.5 h-1.5 bg-[#10B981] block"></span> Local Sequencer: Idle
        </span>
        <span class="font-mono text-[10px] text-[#64748B] tracking-[0.05em] uppercase border-t border-[#CBD5E1] pt-1">
            0 Active Uploads &mdash; Fully Offline
        </span>
    </div>
</aside>"""

# We search for the <aside> tag block up to </aside>
match = re.search(r'<aside.*?</aside>', content, re.DOTALL)
if match:
    content = content[:match.start()] + replacement_aside + content[match.end():]
    with open('designs/landing.html', 'w', encoding='utf-8') as f:
        f.write(content)
    print("Replaced aside panel.")
else:
    print("Failed to find aside panel.")

