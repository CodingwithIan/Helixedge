import os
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
        content = f.read()

    # Look for duplicate titles
    # Replace the OLD title entirely, keep the row one
    # This is a bit tricky, but since it's a small codebase, let's just make the script look for `title: const Text('...'),` or similar and remove it.
    
    # We added `title: Row(...)` at the start of AppBar. Let's find the original `title:` and remove it.
    content = re.sub(r'(\n\s*)title:\s*const Text\([^)]+\),', r'', content)
    content = re.sub(r'(\n\s*)title:\s*Text\([^)]+\),', r'', content)
    
    # Remove original leading: Let's remove any `leading:\s*IconButton\([^)]+\),` or similar
    content = re.sub(r'(\n\s*)leading:\s*IconButton\([^)]+\),', r'', content)
    content = re.sub(r'(\n\s*)leading:\s*BackButton\([^)]*\),', r'', content)

    with open(fpath, "w") as f:
        f.write(content)
