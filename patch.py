import os
import re
import glob

# Phase 1: Prototype Navigation System
script_payload = """
<script>
  // Prototype Navigation System - HelixEdge
  const pages = [
    'landing.html',
    'login.html',
    'sign_up.html',
    'sample_upload.html',
    'mode_A.html',
    'mode_B.html',
    'clinical_report.html',
    'MoH.html'
  ];

  document.addEventListener('keydown', (e) => {
    let currentPage = window.location.pathname.split('/').pop() || 'landing.html';
    let currentIndex = pages.indexOf(currentPage);
    
    if (currentIndex === -1) return;

    if (e.key === 'ArrowRight' && currentIndex < pages.length - 1) {
      window.location.href = pages[currentIndex + 1];
    } else if (e.key === 'ArrowLeft' && currentIndex > 0) {
      window.location.href = pages[currentIndex - 1];
    }
  });
</script>
</body>
"""

html_files = glob.glob("designs/*.html")
for f in html_files:
    with open(f, 'r', encoding='utf-8') as file:
        content = file.read()
    
    if 'Prototype Navigation System' not in content:
        content = content.replace('</body>', script_payload)
        with open(f, 'w', encoding='utf-8') as file:
            file.write(content)

# Patch 2: Annihilate 3D Shadows
for report_file in ['designs/clinical_report.html', 'designs/report.html']:
    if os.path.exists(report_file):
        with open(report_file, 'r', encoding='utf-8') as file:
            content = file.read()
        content = re.sub(r'box-shadow:\s*0\s+25px\s+50px\s+-12px\s+rgba\(0,\s*0,\s*0,\s*0\.5\);', 'border: 1px solid #CBD5E1;', content)
        with open(report_file, 'w', encoding='utf-8') as file:
            file.write(content)

