import glob, re

files = {
    'designs/mode_A.html': 'mode_A.html',
    'designs/mode_B.html': 'mode_B.html',
    'designs/patient_list.html': 'patient_list.html',
    'designs/MoH.html': 'MoH.html',
    'designs/report.html': 'report.html',
    'designs/clinical_report.html': 'clinical_report.html'
}

tab_data = [
    ('mode_A.html', 'Clinical'),
    ('mode_B.html', 'Analysis'),
    ('patient_list.html', 'Ledger'),
    ('report.html', 'Reports'),
    ('MoH.html', 'Fleet Command')
]

for filepath, current_file in files.items():
    nav_html = '        <nav class="hidden md:flex gap-6">\n'
    for link_href, link_text in tab_data:
        # Match clinical_report.html active state to report.html
        is_active = (current_file == link_href) or (current_file == 'clinical_report.html' and link_href == 'report.html')
        
        base_classes = "text-[11px] uppercase-strict font-bold tracking-widest pb-1 transition-colors"
        if is_active:
            classes = f"{base_classes} text-[#0D9488] border-b-2 border-[#0D9488]"
        else:
            classes = f"{base_classes} text-[#64748B] hover:text-[#0F172A]"
            
        nav_html += f'            <a class="{classes}" href="{link_href}">{link_text}</a>\n'
    nav_html += '        </nav>'

    with open(filepath, 'r') as f:
        content = f.read()

    # Replace the <nav> block
    new_content = re.sub(r'<nav[^>]*>[\s\S]*?</nav>', nav_html, content)
    
    with open(filepath, 'w') as f:
        f.write(new_content)

print("Headers standardized.")
