with open('designs/MoH.html', 'r', encoding='utf-8') as f:
    content = f.read()

import re

# Remove the tabs part
content = re.sub(r'<nav class="flex gap-6 border-b border-slate-200 px-6 mt-4">.*?</nav>', '', content, flags=re.DOTALL)

# Find the main container (usually the div right after header) and replace everything in it with the 20/60/20 grid
# Let's just create a completely new robust main section for MoH since the user asked to rebuild it.
rebuilt_main = """
    <main class="grid grid-cols-12 h-[calc(100vh-64px)] w-full">
        <!-- Left 20%: Node list -->
        <div class="col-span-2 border-r border-slate-200 bg-slate-50 p-4 overflow-y-auto">
            <h2 class="text-sm font-semibold text-slate-800 uppercase tracking-wider mb-4">Active Clinics</h2>
            <div class="space-y-3">
                <div class="flex items-center gap-3 px-3 py-2 bg-white border border-slate-300">
                    <span class="w-2 h-2 rounded-none bg-emerald-500"></span>
                    <span class="text-sm text-slate-700">Clinic Alpha</span>
                </div>
                <div class="flex items-center gap-3 px-3 py-2 bg-white border border-slate-300">
                    <span class="w-2 h-2 rounded-none bg-red-500"></span>
                    <span class="text-sm text-slate-700">Clinic Beta (AMR Alert)</span>
                </div>
                <div class="flex items-center gap-3 px-3 py-2 bg-white border border-slate-300">
                    <span class="w-2 h-2 rounded-none bg-amber-500"></span>
                    <span class="text-sm text-slate-700">Clinic Gamma</span>
                </div>
            </div>
        </div>

        <!-- Center 60%: The 2D Vector Map -->
        <div class="col-span-8 bg-slate-100 flex items-center justify-center border-r border-slate-200 relative">
            <div class="absolute inset-4 border border-slate-300 bg-white flex flex-col items-center justify-center">
                <span class="material-symbols-outlined text-slate-400 text-6xl mb-4">map</span>
                <p class="text-slate-500 font-medium">Offline 2D Vector Map (Kenya/Uganda Border)</p>
                <div class="mt-4 p-4 border border-red-200 bg-red-50/50">
                    <p class="text-red-600 text-sm font-semibold uppercase tracking-widest text-center">Live AMR Clusters Overlay</p>
                </div>
            </div>
        </div>

        <!-- Right 20%: AMR Telemetry Analytics -->
        <div class="col-span-2 bg-slate-50 p-4 overflow-y-auto">
            <h2 class="text-sm font-semibold text-slate-800 uppercase tracking-wider mb-4">AMR Telemetry</h2>
            
            <div class="mb-6">
                <h3 class="text-xs font-semibold text-slate-500 mb-2">Avoided Prescriptions (Last 30 Days)</h3>
                <div class="space-y-2">
                    <div>
                        <div class="flex justify-between text-xs text-slate-600 mb-1">
                            <span>Amoxicillin</span>
                            <span>42 cases</span>
                        </div>
                        <div class="w-full bg-slate-200 h-2">
                            <div class="bg-teal-600 h-2" style="width: 80%"></div>
                        </div>
                    </div>
                    <div>
                        <div class="flex justify-between text-xs text-slate-600 mb-1">
                            <span>Ciprofloxacin</span>
                            <span>28 cases</span>
                        </div>
                        <div class="w-full bg-slate-200 h-2">
                            <div class="bg-teal-600 h-2" style="width: 60%"></div>
                        </div>
                    </div>
                </div>
            </div>
            
            <div class="mb-6 p-3 border border-slate-300 bg-white">
                <h3 class="text-xs font-semibold text-slate-500 mb-2">System Status</h3>
                <div class="flex items-center gap-2 mb-2"><span class="material-symbols-outlined text-sm text-emerald-500">check_circle</span> <span class="text-xs text-slate-600">All Nodes Synchronized</span></div>
                <div class="flex items-center gap-2"><span class="material-symbols-outlined text-sm text-emerald-500">settings_input_component</span> <span class="text-xs text-slate-600">Database Engine Stable</span></div>
            </div>
        </div>
    </main>
"""

# Replace anything between <div class="flex h-screen bg-slate-50"> and <script> with our structure
# Wait, let's keep the header.

moH_parts = content.split('<header class="flex items-center justify-between px-6 py-4 bg-white border-b border-slate-200">')
if len(moH_parts) == 2:
    header_onwards = moH_parts[1]
    second_parts = header_onwards.split('</header>')
    
    # We want to replace everything from the end of the header up to the scripts with rebuilt_main
    remainder = second_parts[1]
    # Find scripts
    script_parts = remainder.split('<script>')
    
    new_content = moH_parts[0] + '<header class="flex items-center justify-between px-6 py-4 bg-white border-b border-slate-200">' + second_parts[0] + '</header>\n' + rebuilt_main + '\n<script>' + script_parts[-1]
    with open('designs/MoH.html', 'w', encoding='utf-8') as f:
        f.write(new_content)

