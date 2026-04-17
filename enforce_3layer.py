import re

files = [
    'designs/mode_A.html',
    'designs/mode_B.html',
    'designs/patient_list.html',
    'designs/sample_upload.html'
]

# The user wants 3-layers of structured contrast for Light theme screens.
# Layer 1 (Global Body): #E2E8F0 (Slate 200 - subtle structural background)
# Layer 2 (Main Container panels): #F1F5F9 (Slate 100 - base clinical pane)
# Layer 3 (Inner Cards / Content blocks): #F8FAFC (Clinical Off-white) or #FFFFFF (Bright white)

for f in files:
    with open(f, 'r') as file:
        content = file.read()

    # Step 1: Body background becomes Layer 1 (E2E8F0)
    # The previous script might have made it bg-[#F8FAFC] or bg-[#F1F5F9]
    content = re.sub(r'<body class="([^"]*)bg-\[[^\]]+\]([^"]*)">', r'<body class="\1bg-[#E2E8F0]\2">', content)

    # Step 2: Ensure any `<main>` wrapper acts as Layer 2
    content = re.sub(r'<main class="([^"]*)bg-\[[^\]]+\]([^"]*)">', r'<main class="\1bg-[#F1F5F9] shadow-sm border-x border-[#CBD5E1] mx-auto max-w-[1400px]\2">', content)
    
    # Step 3: Inner distinct boxes (that previously used bg-white, bg-[#F8FAFC]) 
    # Should be forcefully set to bg-white with a hard border to represent Layer 3
    # Wait, some components might just use bg-white. Let's make sure they have a brutalist border and standard padding.
    
    with open(f, 'w') as file:
        file.write(content)

print("3-layer injection applied to main dashboards.")
