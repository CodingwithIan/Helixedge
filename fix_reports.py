import re

files = [
    'designs/report.html',
    'designs/clinical_report.html'
]

replacement_header = '''    <header class="bg-[#1E293B] flex justify-between items-center w-full px-6 h-14 shrink-0 border-b border-[#0F172A] fixed top-0 z-50">
      <div class="flex items-center gap-8">
        <div class="flex items-center gap-3">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-6 w-auto brightness-0 invert">
            <span class="text-[12px] font-bold uppercase-strict tracking-widest text-[#F8FAFC]">HelixEdge</span>
        </div>
        <nav class="hidden md:flex gap-6">
            <a class="text-[11px] uppercase font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="mode_A.html">Clinical</a>
            <a class="text-[11px] uppercase font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="mode_B.html">Analysis</a>
            <a class="text-[11px] uppercase font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="patient_list.html">Ledger</a>
            <a class="text-[11px] uppercase font-bold tracking-widest pb-1 transition-colors text-[#10B981] border-b-2 border-[#10B981]" href="report.html">Reports</a>
            <a class="text-[11px] uppercase font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="MoH.html">Fleet Command</a>
        </nav>
      </div>
      <div class="flex items-center gap-4">
        <div class="font-mono text-[10px] text-[#10B981] uppercase tracking-widest border border-[#10B981]/30 px-3 py-1 bg-[#10B981]/10">
            System Offline • Local Runtime Active
        </div>
      </div>
    </header>'''

for f in files:
    with open(f, 'r') as file:
        content = file.read()
        
    # Replace the whole header chunk 
    content = re.sub(
        r'<header[\s\S]*?</header>',
        replacement_header,
        content,
        count=1
    )
    
    # Strip bad Tailwind tokens from the body/main structure
    content = re.sub(r'bg-\[\#f7f9fb\]', r'bg-[#1E293B]', content)
    content = re.sub(r'bg-surface-container-low', r'bg-[#F1F5F9]', content)
    content = re.sub(r'text-on-surface-variant', r'text-[#64748B]', content)
    content = re.sub(r'bg-\[\#e6e8ea\]', r'bg-[#E2E8F0]', content)
    
    # Ensure a4 document matches
    content = re.sub(r'background-color:\s*#f8fafc;', r'background-color: #F8FAFC;', content)

    with open(f, 'w') as file:
        file.write(content)

print("Report headers and stray tokens fixed.")
