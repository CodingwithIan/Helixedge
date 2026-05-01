import re

files = [
    "helixedge_frontend/lib/features/analytics/presentation/genomic_telemetry_screen.dart",
    "helixedge_frontend/lib/features/analytics/presentation/pipeline_telemetry_screen.dart",
    "helixedge_frontend/lib/features/clinical/presentation/batch_results_screen.dart",
    "helixedge_frontend/lib/features/clinical/presentation/clinical_directive_screen.dart",
    "helixedge_frontend/lib/features/global/presentation/error_screen.dart",
    "helixedge_frontend/lib/features/global/presentation/history_screen.dart",
    "helixedge_frontend/lib/features/global/presentation/secure_sync_screen.dart"
]

for fpath in files:
    with open(fpath, "r") as f:
        lines = f.readlines()
    
    out_lines = []
    seen_title = False
    seen_leading = False
    in_appbar = False
    
    for line in lines:
        if 'AppBar(' in line:
            in_appbar = True
            seen_title = False
            seen_leading = False
            
        if in_appbar:
            if 'title:' in line:
                if seen_title:
                    continue  # skip second title
                seen_title = True
            if 'leading:' in line:
                if seen_leading:
                    continue # skip second leading
                seen_leading = True
            if ');' in line or ')' == line.strip() and not '(' in line:
               pass
        out_lines.append(line)
        
    with open(fpath, "w") as f:
        f.writelines(out_lines)
