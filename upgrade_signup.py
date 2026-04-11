import re

with open('designs/sign_up.html', 'r', encoding='utf-8') as f:
    content = f.read()

replacement_main = """<!-- Minimal Back Button (Back-to-Main Exception) -->
<div class="fixed top-0 left-0 w-full h-16 flex items-center px-8 bg-[#F8FAFC] z-50">
    <a href="sign_in.html" class="flex items-center gap-2 text-[#0F172A] hover:text-[#0D9488] transition-colors focus:outline-none">
        <span class="material-symbols-outlined text-[24px]">arrow_back</span>
        <span class="text-[14px] font-medium tracking-tight">Return to login</span>
    </a>
</div>

<!-- Main Centered Layout -->
<main class="w-full min-h-screen flex items-center justify-center p-6 bg-[#F8FAFC] pt-20">
    
    <!-- Registration Panel (Deep Slate Charcoal) -->
    <div class="w-full max-w-[500px] bg-[#1E293B] flex flex-col pt-12 pb-10 px-10 sm:px-12 relative mt-4 mb-12">
        
        <!-- Ghost border for the clinical panel -->
        <div class="absolute inset-0 border border-[#CBD5E1]/20 pointer-events-none"></div>

        <!-- Panel Header -->
        <div class="flex flex-col mb-10 w-full">
            <span class="font-mono text-[#94A3B8] text-[11px] uppercase tracking-[0.05em] mb-4 border-b border-white/10 pb-2">HelixEdge // Node Provisioning</span>
            <h1 class="text-[#F1F5F9] text-[24px] font-semibold tracking-[-0.02em] leading-tight">Institutional Registration</h1>
            <p class="text-[#CBD5E1] text-[13px] mt-2 leading-relaxed">Secure clinical access provisioning.</p>
        </div>

        <!-- Registration Form Structure -->
        <form class="flex flex-col gap-8" action="sign_in.html">
            
            <!-- Personal Data Section -->
            <div class="flex flex-col gap-5">
                <!-- 2-Column Grid: Name -->
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-5">
                    <div class="flex flex-col relative group">
                        <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">First name</label>
                        <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="e.g. Sarah" type="text" required />
                    </div>
                    <div class="flex flex-col relative group">
                        <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">Last name</label>
                        <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="e.g. Connor" type="text" required />
                    </div>
                </div>

                <!-- Single Column: Email -->
                <div class="flex flex-col relative group">
                    <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">Institutional email</label>
                    <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="name@hospital.org" type="email" required />
                </div>

                <!-- Single Column: Password -->
                <div class="flex flex-col relative group">
                    <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">Password</label>
                    <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="Sequence key" type="password" required />
                </div>
            </div>

            <!-- Institutional Details Section -->
            <div class="flex flex-col gap-5">
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-5">
                    <div class="flex flex-col relative group">
                        <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">Institution name</label>
                        <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="Medical Center" type="text" required />
                    </div>
                    <div class="flex flex-col relative group">
                        <label class="text-[#F8FAFC] font-medium text-[12px] tracking-[0.05em] mb-1">Department</label>
                        <input class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" placeholder="e.g. Infectious Disease" type="text" required />
                    </div>
                </div>
            </div>

            <div class="flex flex-col gap-6 mt-2">
                <!-- Submit Action (Primary Button) -->
                <button type="submit" class="w-full h-12 bg-gradient-to-r from-[#00685f] to-[#008378] text-[#F8FAFC] text-[14px] font-medium tracking-[0.02em] rounded-none hover:opacity-90 transition-opacity active:opacity-100 flex items-center justify-center gap-2 cursor-pointer border-none shadow-none">
                    Register institution
                    <span class="material-symbols-outlined text-[18px]">arrow_forward</span>
                </button>

                <!-- Technical Security Notice -->
                <div class="w-full border border-[#0D9488]/30 bg-[#0D9488]/5 p-3 flex justify-center items-center">
                    <p class="text-[10px] text-[#CBD5E1] font-mono uppercase tracking-[0.05em]">
                        [ SECURED VIA E2E ENCRYPTION // HIPAA COMPLIANT ]
                    </p>
                </div>
            </div>
        </form>

        <!-- Footer Links -->
        <div class="mt-8 text-center text-[12px] text-[#94A3B8]">
            Need assistance? <a href="#" class="text-[#0D9488] hover:text-[#008378] font-medium focus:outline-none">Contact IT Support</a>
        </div>
    </div>
</main>"""

match_div = re.search(r'<!-- Minimal Back Button.*?<script>', content, re.DOTALL)
if match_div:
    content = content[:match_div.start()] + replacement_main + "\n<script>" + content[match_div.end():]
    with open('designs/sign_up.html', 'w', encoding='utf-8') as f:
        f.write(content)
    print("Replaced sign_up block")
else:
    print("Failed to find block")
