#!/bin/sh
# Rift Crawler v3, whole pipeline (headless). Shaping is done in the LIVE Blender via MCP: exec live.py; run('build_rc3.py').
#   1 build model   2 render 4 views + hero + compare.png   3 bake colour+AO atlas   4 rig + 4 actions + FBX   5 unlit baked renders
R="$(cd "$(dirname "$0")/../.." && pwd)"; W=$R/Assets/Models/Enemies/_v2/RiftCrawler; O=$W/handmade_v3; E="$R/tools/enemies"
B="C:/Program Files/Blender Foundation/Blender 5.2/blender.exe"
"$B" -b --python $E/build_rc3.py -- $W/handmade_work $O 2>&1 | grep -E "bbox|Error|Traceback|line|miss"
"$B" -b $O/RiftCrawler_model.blend --python $E/render_rc3.py -- $W/handmade_work $O 2>&1 | grep -E "METRICS|Error|Traceback"
python $E/compose.py $W/handmade_work $O
[ "$1" = "all" ] || exit 0
"$B" -b $O/RiftCrawler_model.blend --python $E/bake_rc3.py -- $O 2>&1 | grep -E "BAKED|Error|Traceback"
"$B" -b $O/RiftCrawler_baked.blend --python $E/rig_rc3.py -- $O 2>&1 | grep -E "RIGGED|Error|Traceback"
"$B" -b $O/RiftCrawler_baked.blend --python $E/render_baked_rc3.py -- $O 2>&1 | grep -E "Error|Traceback"
