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
</html>"""

for filename in ['designs/sign_in.html', 'designs/sign_up.html']:
    with open(filename, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # Just replace </body></html> with the new script
    content = re.sub(r'</body>\s*</html>', nav_script, content, flags=re.IGNORECASE)
    
    with open(filename, 'w', encoding='utf-8') as f:
        f.write(content)

print("Applied missing nav to sign_in and sign_up")
