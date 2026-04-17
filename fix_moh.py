import re

f = 'designs/MoH.html'
with open(f, 'r') as file:
    content = file.read()

# Fix Header
if '<header' in content:
    content = re.sub(
        r'<header\s+class="[^"]*"',
        '<header class="bg-[#1E293B] flex justify-between items-center w-full px-6 h-14 shrink-0 border-b border-[#0F172A]"',
        content
    )
    content = re.sub(r'class="h-6 w-auto mix-blend-multiply"', r'class="h-6 w-auto brightness-0 invert"', content)
    content = re.sub(r'text-\[#0F172A\]">HelixEdge', r'text-[#F8FAFC]">HelixEdge', content)
    content = re.sub(r'text-\[#0D9488\] border-b-2 border-\[#0D9488\]', r'text-[#10B981] border-b-2 border-[#10B981]', content)
    content = re.sub(r'text-\[#64748B\] hover:text-\[#0F172A\]', r'text-[#94A3B8] hover:text-[#F8FAFC]', content)
    content = re.sub(r'text-\[#0D9488\] uppercase-strict tracking-widest border border-\[#0D9488\] px-3 py-1 bg-\[#0D9488\]/10', r'text-[#10B981] uppercase-strict tracking-widest border border-[#10B981]/30 px-3 py-1 bg-[#10B981]/10', content)

# Fix blinding whites
content = re.sub(r'bg-\[\#F8FAFC\]', r'bg-[#F1F5F9]', content) # outermost
content = re.sub(r'bg-white', r'bg-[#F8FAFC]', content)        # inner panels
content = re.sub(r'border-\[\#CBD5E1\]', r'border-[#94A3B8]', content)

with open(f, 'w') as file:
    file.write(content)
print("MoH fixed to Light but less glaring.")
