import re

files = [
    'designs/mode_A.html', 
    'designs/mode_B.html', 
    'designs/patient_list.html', 
    'designs/sample_upload.html'
]

for f in files:
    with open(f, 'r') as file:
        content = file.read()
    
    # 1. Update the Header to Deep Slate (#1E293B) to provide strong contrast
    # Find the header tag
    if '<header' in content:
        # Give it a dark background and clinical white bordered styling
        content = re.sub(
            r'<header\s+class="[^"]*"',
            '<header class="bg-[#1E293B] flex justify-between items-center w-full px-6 h-14 shrink-0 border-b border-[#0F172A]"',
            content
        )
        
        # Invert the logo inside the header so it shows on dark
        content = re.sub(
            r'class="h-6 w-auto mix-blend-multiply"',
            r'class="h-6 w-auto brightness-0 invert"',
            content
        )
        
        # Change the HelixEdge logo text color
        content = re.sub(
            r'text-\[#0F172A\]">HelixEdge',
            r'text-[#F8FAFC]">HelixEdge',
            content
        )
        
        # Change the active tab class to stand out on dark bg
        content = re.sub(
            r'text-\[#0D9488\] border-b-2 border-\[#0D9488\]',
            r'text-[#10B981] border-b-2 border-[#10B981]',
            content
        )
        
        # Change inactive tabs
        content = re.sub(
            r'text-\[#64748B\] hover:text-\[#0F172A\]',
            r'text-[#94A3B8] hover:text-[#F8FAFC]',
            content
        )
        
        # Fix the system offline badge in top right of header
        content = re.sub(
            r'text-\[#0D9488\] uppercase-strict tracking-widest border border-\[#0D9488\] px-3 py-1 bg-\[#0D9488\]/10',
            r'text-[#10B981] uppercase-strict tracking-widest border border-[#10B981]/30 px-3 py-1 bg-[#10B981]/10',
            content
        )

    # 2. Update the background shading to give relief (Main from pure white/off-white to a structured layered look)
    # The body can stay #F8FAFC, but let's ensure panels have solid borders and shadows or distinct fills
    
    with open(f, 'w') as file:
        file.write(content)

print("Light Theme globally grounded with Deep Slate headers and better contrast.")
