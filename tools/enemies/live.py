"""Run a tools/enemies script inside the LIVE Blender (MCP): execute_blender_code with
   exec(open(r'<repo>/tools/enemies/live.py').read()); run('build_rc3.py')"""
import sys, os
R = r"C:\Users\asus\Projects\Roblox\RBLX-Dice-Defenders\tools\enemies"
def run(name):
    if R not in sys.path: sys.path.insert(0, R)
    for m in ("ec", "rift_crawler_parts"): sys.modules.pop(m, None)
    sys.argv = ["blender"]
    exec(compile(open(os.path.join(R, name)).read(), name, "exec"), {"__name__": "__rc3__", "__file__": os.path.join(R, name)})
