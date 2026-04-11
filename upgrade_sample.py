import re

with open('designs/sample_upload.html', 'r', encoding='utf-8') as f:
    content = f.read()

new_body_content = """<body class="bg-[#F1F5F9] text-[#0F172A] antialiased min-h-screen w-full flex flex-col font-sans">
    
    <!-- Top Navigation Shell (Deep Slate) -->
    <nav class="w-full h-16 bg-[#1E293B] flex items-center justify-between px-8 border-b border-[#CBD5E1]/20">
        <div class="flex items-center gap-2">
            <span class="text-[#F8FAFC] font-bold text-[14px] tracking-[0.1em] uppercase">HelixEdge</span>
            <span class="text-[#94A3B8] font-mono text-[10px] uppercase ml-2 pt-0.5 border-l border-[#94A3B8]/30 pl-3">Data Ingestion</span>
        </div>
        <div class="hidden md:flex gap-8">
            <a href="mode_A.html" class="text-[#94A3B8] hover:text-[#F8FAFC] text-[12px] font-medium transition-colors">Clinical Home</a>
            <a href="mode_B.html" class="text-[#94A3B8] hover:text-[#F8FAFC] text-[12px] font-medium transition-colors">Research</a>
            <a href="sample_upload.html" class="text-[#0D9488] text-[12px] font-medium border-b border-[#0D9488] pb-1">Ingest Sample</a>
            <a href="MoH.html" class="text-[#94A3B8] hover:text-[#F8FAFC] text-[12px] font-medium transition-colors">Command</a>
        </div>
    </nav>

    <!-- Main Content Wrapper -->
    <main class="w-full max-w-[800px] mx-auto mt-12 mb-24 px-4 flex-1">
        
        <!-- Brutalist Clinical Container -->
        <div class="w-full bg-[#F8FAFC] border border-[#CBD5E1] p-10 sm:p-14 relative shadow-none">
            <!-- Ghost Border for Depth -->
            <div class="absolute inset-0 border border-[#CBD5E1]/40 pointer-events-none"></div>
            
            <!-- Header Text -->
            <header class="mb-12 border-b border-[#CBD5E1] pb-6">
                <h1 class="text-[#0F172A] text-[28px] font-semibold tracking-[-0.02em] leading-tight">Patient Intake &amp; Sequence</h1>
                <p class="text-[#64748B] text-[13px] font-mono tracking-[0.02em] uppercase mt-3">System ready for localized data ingestion.</p>
            </header>

            <form action="mode_A.html" class="flex flex-col gap-12">
                
                <!-- Section 1: Patient Metadata -->
                <section class="flex flex-col gap-6">
                    <h2 class="text-[#0F172A] text-[13px] font-bold uppercase tracking-[0.05em] flex items-center gap-2 mb-2">
                        <span class="material-symbols-outlined text-[18px] text-[#0D9488]">person</span> Patient Metadata
                    </h2>
                    
                    <!-- Field Group -->
                    <div class="flex flex-col relative group">
                        <label class="text-[#0F172A] font-medium text-[12px] tracking-[0.05em] mb-1">Patient ID (Auto-generated)</label>
                        <input type="text" readonly value="HX-2026-8891" class="w-full h-11 bg-[#F1F5F9] border border-[#94A3B8] text-[#64748B] text-[14px] px-3 font-mono rounded-none focus:outline-none cursor-not-allowed" />
                    </div>

                    <!-- Field Group -->
                    <div class="flex flex-col relative group">
                        <label class="text-[#0F172A] font-medium text-[12px] tracking-[0.05em] mb-1">Clinical presentation</label>
                        <textarea rows="3" placeholder="Describe symptoms and phenotypical observations (e.g., persistent high fever, unresponsive to augmentin...)" class="w-full bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] p-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8] resize-none" required></textarea>
                    </div>

                    <!-- Field Group -->
                    <div class="flex flex-col relative group">
                        <label class="text-[#0F172A] font-medium text-[12px] tracking-[0.05em] mb-1">Current empirical prescription</label>
                        <input type="text" placeholder="Specify current medication and dosage" class="w-full h-11 bg-[#F8FAFC] border border-[#6D7A77] text-[#0F172A] text-[14px] px-3 focus:outline-none focus:border-[#0D9488] focus:ring-0 transition-colors rounded-none placeholder:text-[#94A3B8]" required />
                    </div>
                </section>

                <!-- Section 2: Edge Compute Staging -->
                <section class="flex flex-col gap-6">
                    <h2 class="text-[#0F172A] text-[13px] font-bold uppercase tracking-[0.05em] flex items-center gap-2 mb-2">
                        <span class="material-symbols-outlined text-[18px] text-[#0D9488]">hard_drive</span> Edge Compute Staging
                    </h2>
                    
                    <!-- Explicitly 1px dashed Deep Slate border -->
                    <div class="w-full border border-dashed border-[#1E293B] bg-[#F8FAFC] p-12 flex flex-col items-center justify-center cursor-pointer hover:bg-[#F1F5F9] transition-colors relative group">
                        <!-- Flat folder vector icon -->
                        <span class="material-symbols-outlined text-[40px] text-[#1E293B] mb-4 group-hover:text-[#0D9488] transition-colors font-light">folder</span>
                        <p class="text-[#0F172A] font-medium text-[14px] mb-2 text-center">Select local directory or raw sequence file</p>
                        <!-- CRITICAL DATA CONSTRAINT -->
                        <p class="text-[#64748B] text-[12px] font-medium tracking-[0.02em]">Max allowed: 10gb (fastq) / 4gb (cram).</p>
                    </div>

                    <!-- Telemetry Proof -->
                    <div class="w-full border border-[#CBD5E1] bg-[#F1F5F9] p-4 flex items-start gap-3 mt-1">
                        <span class="material-symbols-outlined text-[18px] text-[#64748B] mt-[1px]">terminal</span>
                        <div class="flex flex-col font-mono text-[10px] text-[#0F172A] tracking-[0.05em] uppercase leading-relaxed">
                            <span>LOCAL DISK: 312GB FREE // RAM: 2.1GB AVAIL</span>
                            <span class="text-[#64748B]">ENCRYPT: AES-256 LOCAL // NODE: CLINICAL-OFFLINE</span>
                        </div>
                    </div>
                </section>

                <!-- Primary Action -->
                <div class="pt-4 border-t border-[#CBD5E1]">
                    <button type="submit" class="w-full h-14 bg-[#0D9488] text-[#F8FAFC] font-semibold text-[13px] tracking-[0.05em] uppercase rounded-none hover:opacity-90 active:opacity-100 transition-opacity flex items-center justify-center gap-2 border-none cursor-pointer">
                        Ingest Sample Sequence
                        <span class="material-symbols-outlined text-[18px]">dns</span>
                    </button>
                </div>
            </form>
        </div>
    </main>

    <script>"""

# Match everything from <body ...> up to <script>
match = re.search(r'<body[^>]*>.*?<script>', content, re.DOTALL)
if match:
    new_html = content[:match.start()] + new_body_content + content[match.end()-8:]
    with open('designs/sample_upload.html', 'w', encoding='utf-8') as f:
        f.write(new_html)
    print("Replaced sample_upload body.")
else:
    print("Failed to replace sample_upload block.")
