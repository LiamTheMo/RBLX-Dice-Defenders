#!/bin/sh
# one render-compare round: build + render + compose
R="$(cd "$(dirname "$0")/../.." && pwd)"; W=$R/Assets/Models/Enemies/_v2/RiftCrawler
sh $R/tools/enemies/run.sh build_rc2.py $W/handmade_work $W/handmade_final 2>&1 | grep -E "bbox|METRICS|Error|error|Traceback|line"
python $R/tools/enemies/compose.py $W/handmade_work $W/handmade_final
