import os
import re

nav_script = """<script>
  // Prototype Navigation System - HelixEdge
  const pages = [
    'landing.html',
    'sign_in.html',
    'sign_up.html',
    'sample_upload.html',
    'patient_list.html',
    'mode_A.html',
    'mode_B.html',
    'report.html',
    'clinical_report.html',
    'MoH.html'
  ];

  document.addEventListener('keydown', (e) => {
    const current = window.location.pathname.split('/').pop() || 'landing.html';
    const idx = pages.indexOf(current);
    if(idx === -1) return;
    if(e.key === 'ArrowRight' && idx < pages.length - 1) window.location.href = pages[idx + 1];
    if(e.key === 'ArrowLeft' && idx > 0) window.location.href = pages[idx - 1];
  });
</script>
</body>
</html>
"""

folder = 'designs'
for filename in os.listdir(folder):
    if filename.endswith('.html'):
        filepath = os.path.join(folder, filename)
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()
        
        # Match any script block containing the word 'pages' leading up to the end of the HTML structure
        new_content = re.sub(r'<script(?:[^>]*)>.*?pages.*?</script>\s*(?:</body>\s*(?:</html>)?)?\s*$', nav_script, content, flags=re.DOTALL | re.IGNORECASE)
        
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(new_content)

print(f"Standardized Navigation in {len([f for f in os.listdir(folder) if f.endswith('.html')])} files")
