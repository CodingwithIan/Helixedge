import re
import sys

files = [
    "lib/features/analytics/presentation/genomic_telemetry_screen.dart",
    "lib/features/analytics/presentation/pipeline_telemetry_screen.dart",
    "lib/features/clinical/presentation/clinical_directive_screen.dart",
    "lib/features/global/presentation/error_screen.dart",
    "lib/features/global/presentation/history_screen.dart",
    "lib/features/global/presentation/secure_sync_screen.dart"
]

leading_snippet = "leading: const BackButton(),\n"
title_snippet = "title: Row(\n          children: [\n            Image.asset('assets/images/logo.png', height: 24),\n            const SizedBox(width: 8),\n            const Text('HelixEdge'),\n          ],\n        ),\n"

for fpath in files:
    with open(fpath, "r") as f:
        content = f.read()
    
    # We will use Regex to replace `AppBar(` with `AppBar( leading..., title...`,
    # BUT we also need to remove any EXISTING `title: ` or `leading: ` inside that AppBar.
    # To be safe, we'll just remove existing `title: const Text('...'),` or `title: Text('...'),` 
    # and `leading: IconButton(...)` or `leading: BackButton(...)` using very specific regexes.
    
    # 1. Remove old `title:` 
    content = re.sub(r'title:\s*const Text\([^)]+\),?', '', content)
    content = re.sub(r'title:\s*Text\([^)]+\),?', '', content)
    
    # 2. Remove old `leading:`
    content = re.sub(r'leading:\s*IconButton\([^)]+\),?', '', content)
    
    # Remove leading: BackButton(...)  (careful with nested parens like context.go('/'))
    # A generic regex for simple one-liners:
    content = re.sub(r'leading:\s*BackButton\([^)]*\),?', '', content)
    
    # 3. Add ours right after `AppBar(`
    # Wait, some might have `appBar: AppBar(`
    if 'AppBar(' in content:
        # replace the first occurrence
        replacement = 'AppBar(\n        ' + leading_snippet + '        ' + title_snippet
        content = content.replace('AppBar(', replacement, 1)
        
    with open(fpath, "w") as f:
        f.write(content)

