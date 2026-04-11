import re
import glob

# Patch 3: Repair Dead Internal Routes (Global Navbars)
# Find all html files, replace href="#" or similar inside specifically named links
html_files = glob.glob("designs/*.html")
for f in html_files:
    with open(f, 'r', encoding='utf-8') as file:
        content = file.read()
    
    content = re.sub(r'<a([^>]+)href="[^"]*"([^>]*)>\s*(Dashboard|Clinical)\s*</a>', r'<a\1href="mode_A.html"\2>\3</a>', content)
    content = re.sub(r'<a([^>]+)href="[^"]*"([^>]*)>\s*(Analysis|Research)\s*</a>', r'<a\1href="mode_B.html"\2>\3</a>', content)
    content = re.sub(r'<a([^>]+)href="[^"]*"([^>]*)>\s*(Upload sample)\s*</a>', r'<a\1href="sample_upload.html"\2>\3</a>', content)
    content = re.sub(r'<a([^>]+)href="[^"]*"([^>]*)>\s*(Fleet Status|Command)\s*</a>', r'<a\1href="MoH.html"\2>\3</a>', content)
    content = re.sub(r'<a([^>]+href="[^"]*"[^>]*)>\s*(Patients)\s*</a>\s*', '', content) # Remove Patients link completely
    
    with open(f, 'w', encoding='utf-8') as file:
        file.write(content)

# Patch 1: Integrate Missing Logo Asset (landing.html)
with open('designs/landing.html', 'r', encoding='utf-8') as file:
    content = file.read()
# Let's replace generic logo text HelixEdge with img if it exists in the header
content = re.sub(r'<a\s+href="#"\s+class="[^"]*font-bold[^"]*".*?>[^<]*HelixEdge[^<]*</a>', r'<a href="#" class="flex items-center"><img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto"></a>', content)
with open('designs/landing.html', 'w', encoding='utf-8') as file:
    file.write(content)

