import re

with open('designs/landing.html', 'r', encoding='utf-8') as f:
    content = f.read()

# Regex to match the main block completely
main_match = re.search(r'<!-- Left Panel.*?<main.*?</main>', content, re.DOTALL)
if main_match:
    original_main = main_match.group(0)
    
    new_main = """<!-- Left Panel: 55% Width, Deep Slate -->
<main class="w-full md:w-[55%] bg-deep-slate h-[512px] md:h-screen flex items-center justify-center relative">
    
    <!-- 1px Structural Gridlines (The "Ghost Border") & Crosshairs -->
    <!-- The border container creates the "Precision Ledger" aesthetic. -->
    <div class="absolute inset-8 border border-white/10 pointer-events-none">
        <div class="absolute -top-1 -left-1 w-3 h-3 border-t border-l border-white/40"></div>
        <div class="absolute -top-1 -right-1 w-3 h-3 border-t border-r border-white/40"></div>
        <div class="absolute -bottom-1 -left-1 w-3 h-3 border-b border-l border-white/40"></div>
        <div class="absolute -bottom-1 -right-1 w-3 h-3 border-b border-r border-white/40"></div>
    </div>

    <!-- Hardware Telemetry Proof -->
    <div class="absolute bottom-10 left-12 font-mono text-[10px] text-white/30 tracking-[0.05em] uppercase z-10 pointer-events-none">
        [ SYS: OFFLINE LOCAL COMPUTE // RAM TARGET: &lt;4GB ]
    </div>

    <!-- Main Content Area -->
    <div class="px-12 w-full max-w-[600px] z-10 flex flex-col items-start relative">
        
        <!-- Technical Spec Label -->
        <span class="font-mono text-[11px] text-[#94A3B8] tracking-[0.05em] mb-6 uppercase border-b border-white/10 pb-2 w-full max-w-[400px]">
            HelixEdge V1.0 // Clinical Genomic Surveillance
        </span>
        
        <!-- Strict Sentence Case Heading (Removed First-letter uppercase class) -->
        <h1 class="text-white text-display mb-10 leading-[1.05] tracking-[-0.05em] text-[56px] md:text-[64px]">
            Outpace amr. <br />Save lives.
        </h1>
        
        <!-- Missing CTA Button with Subtle Linear Gradient and 0px Border Radius -->
        <a href="sign_in.html" class="flex items-center gap-3 bg-gradient-to-r from-[#00685f] to-[#008378] text-white font-medium text-[15px] px-8 py-4 rounded-none hover:brightness-110 active:brightness-90 transition-all cursor-pointer">
            Initialize diagnostic
            <span class="material-symbols-outlined text-[18px]">arrow_forward</span>
        </a>
    </div>
</main>"""

    content = content.replace(original_main, new_main)
    with open('designs/landing.html', 'w', encoding='utf-8') as f:
        f.write(content)
    print("Successfully upgraded landing.html")
else:
    print("Failed to find main block")

