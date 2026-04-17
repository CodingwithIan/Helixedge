import re

files = [
    'designs/mode_A.html', 
    'designs/mode_B.html', 
    'designs/patient_list.html', 
    'designs/sample_upload.html'
]

# We want to change the outermost backgrounds from F8FAFC to F1F5F9 (slightly darker slate)
# And make sure inner panels are F8FAFC or White with distinct borders.
for f in files:
    with open(f, 'r') as file:
        content = file.read()

    # 1. Change the body and main 
    # Current body/main might have bg-[#F8FAFC]
    content = re.sub(r'bg-\[\#F8FAFC\]', r'bg-[#F1F5F9]', content)

    # 2. Add #E2E8F0 subtle inner shadows/borders to things that had border-[#CBD5E1]
    # to add more structure without being purely flat white
    content = re.sub(r'border-\[\#CBD5E1\]', r'border-[#94A3B8]', content)

    # 3. For any white panels that look too stark, we change bg-white to bg-[#F8FAFC] (the true Clinical Off-White) 
    # to slightly mute the glaring #FFFFFF while keeping them lighter than the #F1F5F9 background.
    content = re.sub(r'bg-white', r'bg-[#F8FAFC]', content)

    # 4. For MoH, the identity explicitly says "Dark Theme (#1E293B)". Let's check MoH specifically later, 
    # but the user said "keep them light them though" -> so maybe they just meant the Light dashboards.
    
    with open(f, 'w') as file:
        file.write(content)

print("Light Theme background layered to F1F5F9 to reduce white-glare.")
