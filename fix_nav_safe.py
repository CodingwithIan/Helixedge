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
</html>"""

folder = 'designs'
for filename in os.listdir(folder):
    if filename.endswith('.html'):
        filepath = os.path.join(folder, filename)
        with open(filepath, 'r', encoding='utf-8') as f:
            content = f.read()

        # Find the last <script> tag. All our navigation scripts are the last <script> before </body>.
        last_script_idx = content.rfind('<script')
        
        if last_script_idx != -1:
            # Check if this script actually contains 'pages' to be safe
            if 'pages' in content[last_script_idx:]:
                # Replace everything from the last <script> to the end of the file
                content = content[:last_script_idx] + nav_script
                
                with open(filepath, 'w', encoding='utf-8') as f:
                    f.write(content)
                print(f"Updated nav safely in {filename}")

