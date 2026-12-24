#!/bin/sh
# tools/enemies/anim/make.sh Boss DIR [run.py options]: bake one boss and join its contact sheet at DIR/Boss.png (run from the repo root)
boss=$1 dir=$2; shift 2; mkdir -p "$dir/$boss"
blend=$(sed -n 's/^BLEND = "\(.*\)"/\1/p' "tools/enemies/anim/$boss.py" | tr -d '\r')
d=$(cygpath -m "$dir")
"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b "Assets/Models/Enemies/_v2/$blend" -P tools/enemies/anim/run.py -- "$boss" --sheet "$d/$boss" "$@" 2>&1 | grep -E "BAKED|Error|error|line [0-9]+"
python tools/enemies/anim/sheet.py "$d/$boss" "$boss" "$d/$boss.png"
