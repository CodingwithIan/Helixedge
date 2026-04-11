import re

with open('designs/landing.html', 'r') as f:
    text = f.read()

# Make sure logo is patched. Sometimes regex above misses if it's not a link.
if 'logo.png' not in text:
    text = re.sub(
        r'<span[^>]*class="[^"]*font-bold[^"]*"[^>]*>HelixEdge</span>',
        r'<img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto">',
        text
    )
    with open('designs/landing.html', 'w') as f:
        f.write(text)

