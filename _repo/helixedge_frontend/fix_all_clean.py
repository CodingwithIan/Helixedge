import re

files = [
    "lib/features/analytics/presentation/genomic_telemetry_screen.dart",
    "lib/features/analytics/presentation/pipeline_telemetry_screen.dart",
    "lib/features/clinical/presentation/batch_results_screen.dart",
    "lib/features/clinical/presentation/clinical_directive_screen.dart",
    "lib/features/global/presentation/error_screen.dart",
    "lib/features/global/presentation/history_screen.dart",
    "lib/features/global/presentation/secure_sync_screen.dart"
]

leading_snippet = "        leading: const BackButton(),\n"
title_snippet = "        title: Row(\n          children: [\n            Image.asset('assets/images/logo.png', height: 24),\n            const SizedBox(width: 8),\n            const Text('HelixEdge'),\n          ],\n        ),\n"

for fpath in files:
    try:
        with open(fpath, "r") as f:
            content = f.read()
            
        # VERY careful parser
        # We find `appBar: AppBar(` or just `AppBar(`
        # We want to replace the `title:` and `leading:` inside it.
        # It's much safer to find the body of `AppBar(` and just replace its title and leading.
        # But we're in Python, so let's do a dumb but effective balancing bracket parser:
        
        start_idx = content.find('AppBar(')
        if start_idx == -1:
            continue
            
        open_count = 0
        in_appbar = False
        arg_starts = []
        end_idx = -1
        
        for i in range(start_idx, len(content)):
            if content[i] == '(':
                open_count += 1
                if open_count == 1:
                    in_appbar = True
            elif content[i] == ')':
                open_count -= 1
                if open_count == 0 and in_appbar:
                    end_idx = i
                    break
        
        if end_idx != -1:
            appbar_body = content[start_idx:end_idx+1]
            
            # Remove title: ... \n or title: ... , \n
            # It could span multiple lines. Regex with (?s) inside a balance checker?
            # Better: let's just do a regex that removes `title: ... ,` but we can't easily with regex.
            # actually we can just find "title:" and remove until the next top-level argument!
            
            # Since these files are simple, let's just split by lines and filter.
            # But arguments can be multi-line.
            # Let's replace the whole `appBar: AppBar(...)` with a completely new one?
            # No, some have `backgroundColor: ...`
            pass
            
    except Exception as e:
        pass

