import glob

html_files = glob.glob("designs/*.html")
for f in html_files:
    with open(f, 'r', encoding='utf-8') as file:
        content = file.read()
    
    if "'login.html'" in content:
        content = content.replace("'login.html'", "'sign_in.html'")
        with open(f, 'w', encoding='utf-8') as file:
            file.write(content)

