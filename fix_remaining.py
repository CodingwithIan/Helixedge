import re

# 1. Fix report.html and clinical_report.html logo
for f_name in ['designs/report.html', 'designs/clinical_report.html']:
    with open(f_name, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Fix the logo issue (stretching)
    content = content.replace(
        '<div class="flex flex-col">\\n            <img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto mb-2 mix-blend-multiply">',
        '<div class="flex flex-col items-start">\\n            <img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto object-contain self-start mb-2 mix-blend-multiply">'
    )
    # Just in case some formatted version had it on one line:
    content = content.replace(
        '<div class="flex flex-col">\n            <img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto mb-2 mix-blend-multiply">',
        '<div class="flex flex-col items-start">\n            <img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto object-contain self-start mb-2 mix-blend-multiply">'
    )
    with open(f_name, 'w', encoding='utf-8') as f:
        f.write(content)

# 2. Fix sample_upload.html action
with open('designs/sample_upload.html', 'r', encoding='utf-8') as f:
    su_content = f.read()

su_content = su_content.replace('action="mode_A.html"', 'action="patient_list.html"')
with open('designs/sample_upload.html', 'w', encoding='utf-8') as f:
    f.write(su_content)

print("Applied minor fixes to report and sample_upload")
