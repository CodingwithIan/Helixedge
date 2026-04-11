import re

with open('designs/sign_in.html', 'r', encoding='utf-8') as f:
    content = f.read()

replacement_main = """<!-- Main Content - Centered Clinical Focus -->
<main class="flex-1 flex items-center justify-center w-full relative p-6 bg-[#F8FAFC]">
    
    <!-- Authentication Panel (Deep Slate Charcoal) -->
    <div class="w-full max-w-[380px] bg-[#1E293B] flex flex-col pt-12 pb-10 px-10 relative">
        
        <!-- Ghost border for the clinical panel -->
        <div class="absolute inset-0 border border-[#CBD5E1]/20 pointer-events-none"></div>

        <!-- Panel Header -->
        <div class="flex flex-col mb-10">
            <span class="font-mono text-[#94A3B8] text-[11px] uppercase tracking-[0.05em] mb-4 border-b border-white/10 pb-2">HelixEdge // Auth</span>
            <h1 class="text-[#F1F5F9] text-[24px] font-semibold tracking-[-0.02em] leading-tight">System access</h1>
            <p class="text-[#CBD5E1] text-[13px] mt-2 leading-relaxed">Enter your credentials to initialize the diagnostic environment.</p>
        </div>

        <!-- Login Form Structure -->
        <form class="flex flex-col gap-6" action="mode_A.html">
            
            <!-- Email Input Group -->
            <div class="flex flex-col relative group">
                <!-- Label positioned exactly 4px above input -->
                <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">Email address</label>
                <!-- 1px solid border, 0px radius, flat background -->
                <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="clinician@helixedge.net" type="email" required />
            </div>

            <!-- Password Input Group -->
            <div class="flex flex-col relative group">
                <!-- Label positioned exactly 4px above input -->
                <div class="flex items-end justify-between mb-1">
                    <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em]">Password</label>
                </div>
                <!-- 1px solid border, 0px radius, flat background -->
                <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="Sequence key" type="password" required />
            </div>

            <!-- Submit Action (Primary Button) -->
            <button type="submit" class="mt-4 w-full h-12 bg-gradient-to-r from-[#00685f] to-[#008378] text-[#F8FAFC] text-[14px] font-medium tracking-[0.02em] rounded-none hover:opacity-90 transition-opacity active:opacity-100 flex items-center justify-center gap-2 cursor-pointer border-none shadow-none">
                Authenticate
                <span class="material-symbols-outlined text-[18px]">lock_open</span>
            </button>
        </form>
    </div>

    <!-- Active Telemetry Block -->
    <div class="absolute bottom-8 text-center w-full z-10 pointer-events-none">
        <span class="font-mono text-[10px] text-[#64748B] tracking-[0.05em] uppercase">
            Secured via local runtime encryption
        </span>
    </div>
</main>"""

# Replace the <main> block
match = re.search(r'<main.*?</main>', content, re.DOTALL)
if match:
    content = content[:match.start()] + replacement_main + content[match.end():]
    
    # Also fix header "go back" button href to landing.html
    # Find button and replace it with anchor
    content = re.sub(r'<button aria-label="Go back".*?<span class="material-symbols-outlined.*?</button>', r'<a href="landing.html" aria-label="Return to landing" class="flex items-center gap-2 text-[#0F172A] hover:text-[#0D9488] transition-colors focus:outline-none"><span class="material-symbols-outlined text-[24px]">arrow_back</span> <span class="text-[14px] font-medium tracking-tight">Abort</span></a>', content, flags=re.DOTALL)

    with open('designs/sign_in.html', 'w', encoding='utf-8') as f:
        f.write(content)
    print("Replaced sign_in main block.")
else:
    print("Failed to find main block")

