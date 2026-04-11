import os
import json
import shutil
import glob

history_dir = os.path.expanduser('~/.config/Code/User/History')
targets = [
    'landing.html', 'sign_in.html', 'sign_up.html', 'sample_upload.html',
    'patient_list.html', 'mode_A.html', 'mode_B.html', 'MoH.html',
    'report.html', 'clinical_report.html'
]

for folder in os.listdir(history_dir):
    folder_path = os.path.join(history_dir, folder)
    if not os.path.isdir(folder_path): continue
    entries_file = os.path.join(folder_path, 'entries.json')
    if os.path.exists(entries_file):
        try:
            with open(entries_file, 'r') as f:
                data = json.load(f)
            
            # Find the original resource name if it exists
            resource = data.get('resource', '')
            filename = os.path.basename(resource)
            if filename in targets:
                # Get the most recent entry that has a decent size
                entries = data.get('entries', [])
                entries.sort(key=lambda x: x.get('timestamp', 0), reverse=True)
                for entry in entries:
                    entry_path = os.path.join(folder_path, entry['id'])
                    if os.path.exists(entry_path):
                        size = os.path.getsize(entry_path)
                        # The blank ones are ~800 bytes. The original ones are much larger.
                        if size > 1500:
                            print(f"Recovered {filename} from {entry_path} (size: {size})")
                            shutil.copy2(entry_path, f"designs/{filename}")
                            # Remove from targets to avoid overwriting with an older one
                            targets.remove(filename)
                            break
        except Exception as e:
            pass

print("Remaining unrecovered:", targets)
