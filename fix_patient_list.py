import re

with open('rebuild_all_screens.py', 'r') as f:
    text = f.read()

# Grab patient_list code from my previous rebuild script
start = text.find('patient_list = common_head')
end = text.find('with open(\'designs/mode_A.html\'')
code = text[start:end]

# Evaluate just that portion to recreate patient_list string in python
loc = {}
exec(text[:text.find('mode_a =')], globals(), loc)
exec(code, globals(), loc)

with open('designs/patient_list.html', 'w') as f:
    f.write(loc['patient_list'])

