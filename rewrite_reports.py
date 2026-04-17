import re

report_html = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta content="width=device-width, initial-scale=1.0" name="viewport"/>
<title>HelixEdge - Clinical Report</title>
<script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
<link href="https://fonts.googleapis.com" rel="preconnect"/>
<link crossorigin="" href="https://fonts.gstatic.com" rel="preconnect"/>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=JetBrains+Mono:wght@400;500;700&display=swap" rel="stylesheet"/>
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet"/>
<script id="tailwind-config">
  tailwind.config = {
    theme: {
      extend: {
        colors: {
          "primary": "#0D9488",
          "background-dark": "#1E293B",
          "paper": "#F8FAFC",
          "text-primary": "#0F172A",
          "text-muted": "#64748B",
          "border-muted": "#CBD5E1",
          "semantic-safe": "#10B981",
          "semantic-danger": "#EF4444"
        },
        fontFamily: {
          "sans": ["Inter", "sans-serif"],
          "mono": ["JetBrains Mono", "monospace"]
        },
        borderRadius: { "DEFAULT": "0px", "sm": "0px", "md": "0px", "lg": "0px", "xl": "0px", "2xl": "0px", "3xl": "0px", "full": "0px" }
      }
    }
  }
</script>
<style>
  body { font-family: 'Inter', sans-serif; background-color: #1E293B; color: #0F172A; }
  .uppercase-strict { text-transform: uppercase !important; }
  .brutalist-border { border: 1px solid #0F172A; }
  .a4-paper { width: 210mm; min-height: 297mm; margin: 2rem auto; background-color: #F8FAFC; border: 4px solid #0F172A; }
</style>
</head>
<body class="min-h-screen flex flex-col antialiased selection:bg-primary selection:text-white">

  <!-- Unified Navigation Header -->
  <header class="bg-background-dark flex justify-between items-center w-full px-6 h-14 shrink-0 border-b border-[#0F172A] fixed top-0 z-50">
    <div class="flex items-center gap-8">
      <div class="flex items-center gap-3">
          <img src="../logo.png" alt="HelixEdge Logo" class="h-6 w-auto brightness-0 invert">
          <span class="text-[12px] font-bold uppercase-strict tracking-widest text-[#F8FAFC]">HelixEdge</span>
      </div>
      <nav class="hidden md:flex gap-6">
          <a class="text-[11px] uppercase-strict font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="mode_A.html">Clinical</a>
          <a class="text-[11px] uppercase-strict font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="mode_B.html">Analysis</a>
          <a class="text-[11px] uppercase-strict font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="patient_list.html">Ledger</a>
          <a class="text-[11px] uppercase-strict font-bold tracking-widest pb-1 transition-colors text-semantic-safe border-b-2 border-semantic-safe" href="report.html">Reports</a>
          <a class="text-[11px] uppercase-strict font-bold tracking-widest pb-1 transition-colors text-[#94A3B8] hover:text-[#F8FAFC]" href="MoH.html">Fleet Command</a>
      </nav>
    </div>
    <div class="flex items-center gap-4">
      <div class="font-mono text-[10px] text-semantic-safe uppercase-strict tracking-widest border border-semantic-safe/30 px-3 py-1 bg-semantic-safe/10">
          System Offline • Local Runtime Active
      </div>
    </div>
  </header>

  <!-- Report Canvas -->
  <main class="flex-1 mt-14 overflow-y-auto">
    <div class="a4-paper p-16 flex flex-col">
      
      <!-- Document Header -->
      <div class="flex justify-between items-end border-b-2 border-[#0F172A] pb-6 mb-12">
        <div class="flex flex-col gap-2">
            <img src="../logo.png" alt="HelixEdge Logo" class="h-8 w-auto grayscale mix-blend-multiply opacity-80" />
            <h1 class="text-2xl font-black uppercase-strict tracking-tighter mt-4">Clinical Action Report</h1>
        </div>
        <div class="text-right font-mono text-[11px] text-text-muted flex flex-col gap-1 uppercase-strict">
            <div class="text-[#0F172A] font-bold">RUN ID: <span class="text-primary">SEQ-8842-A</span></div>
            <div>DATE: 2026-04-11 14:02 EAT</div>
            <div>STATION: FAC-0032-NRB</div>
        </div>
      </div>

      <!-- Patient Demographics -->
      <div class="grid grid-cols-3 gap-6 mb-12 border border-[#0F172A] p-6 bg-[#F1F5F9]">
        <div class="flex flex-col gap-1">
            <span class="text-[10px] font-mono text-text-muted uppercase-strict font-bold border-b border-border-muted pb-1 mb-1">Patient Profile</span>
            <span class="font-bold text-[14px]">Adult, Male (34)</span>
        </div>
        <div class="flex flex-col gap-1">
            <span class="text-[10px] font-mono text-text-muted uppercase-strict font-bold border-b border-border-muted pb-1 mb-1">Clinical Presentation</span>
            <span class="font-bold text-[14px]">Bacteremia / Sepsis</span>
        </div>
        <div class="flex flex-col gap-1">
            <span class="text-[10px] font-mono text-text-muted uppercase-strict font-bold border-b border-border-muted pb-1 mb-1">Current Protocol</span>
            <span class="font-bold text-[14px]">Ceftriaxone (Empirical)</span>
        </div>
      </div>

      <!-- Dominant Clinical Directive -->
      <div class="border-4 border-semantic-danger bg-semantic-danger/10 p-10 mb-12 text-center flex flex-col items-center">
        <span class="material-symbols-outlined text-semantic-danger text-[64px] mb-4">gpp_bad</span>
        <h2 class="text-4xl font-black text-semantic-danger uppercase-strict tracking-tighter mb-2">Protocol Failure</h2>
        <p class="font-mono text-[13px] font-bold text-[#0F172A] uppercase-strict tracking-widest mt-2">CTX-M Extended-Spectrum Beta-Lactamase Detected</p>
      </div>

      <!-- Proof Component: Avoided Prescriptions -->
      <div class="border border-[#0F172A] mb-12">
        <div class="bg-[#0F172A] text-paper font-mono text-[11px] font-bold uppercase-strict tracking-widest p-3">
            Contraindicated Therapeutics (Avoided)
        </div>
        <div class="p-6 grid grid-cols-2 gap-4 bg-white">
            <div class="flex items-center gap-3 border border-border-muted p-3 opacity-50 bg-[#F1F5F9]">
                <span class="material-symbols-outlined text-semantic-danger text-[20px]">close</span>
                <span class="font-bold uppercase-strict line-through decoration-semantic-danger decoration-2">Ceftriaxone</span>
            </div>
            <div class="flex items-center gap-3 border border-border-muted p-3 opacity-50 bg-[#F1F5F9]">
                <span class="material-symbols-outlined text-semantic-danger text-[20px]">close</span>
                <span class="font-bold uppercase-strict line-through decoration-semantic-danger decoration-2">Cefotaxime</span>
            </div>
            <div class="flex items-center gap-3 border border-border-muted p-3 opacity-50 bg-[#F1F5F9]">
                <span class="material-symbols-outlined text-semantic-danger text-[20px]">close</span>
                <span class="font-bold uppercase-strict line-through decoration-semantic-danger decoration-2">Penicillin G</span>
            </div>
        </div>
      </div>

      <!-- Recommended Action -->
      <div class="border border-[#0F172A] mb-12">
        <div class="bg-primary text-paper font-mono text-[11px] font-bold uppercase-strict tracking-widest p-3">
            Recommended Action Plan
        </div>
        <div class="p-6 bg-[#F8FAFC] border-b border-[#0F172A] flex gap-4 items-start">
            <span class="material-symbols-outlined text-primary text-[28px]">check_circle</span>
            <div>
                <div class="font-bold text-[18px] uppercase-strict tracking-tight mb-1">Escalate to Carbapenem</div>
                <div class="text-[14px] text-text-muted">Meropenem or Imipenem indicated. High susceptibility profile detected (99.8% confidence).</div>
            </div>
        </div>
      </div>

      <!-- Footer Signatures -->
      <div class="mt-auto grid grid-cols-2 gap-16 pt-16">
        <div class="flex flex-col">
            <div class="border-b-2 border-[#0F172A] h-12 mb-2"></div>
            <div class="text-[10px] font-mono text-text-muted uppercase-strict font-bold">Attending Clinician Signature</div>
        </div>
        <div class="flex flex-col">
            <div class="border-b-2 border-[#0F172A] h-12 mb-2"></div>
            <div class="text-[10px] font-mono text-text-muted uppercase-strict font-bold">Medical License Number</div>
        </div>
      </div>
      
    </div>
  </main>

  <script>
    const pages = ['landing.html','sign_in.html','sign_up.html','sample_upload.html','patient_list.html','mode_A.html','mode_B.html','report.html','clinical_report.html','MoH.html'];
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

# Rewrite both report files to the exact identical A4 design
with open('designs/report.html', 'w') as f:
    f.write(report_html)

with open('designs/clinical_report.html', 'w') as f:
    f.write(report_html.replace('Ceftriaxone (Empirical)', 'Standard Protocol'))

print("Reports Rewritten to flawless 3-layer A4 design.")
