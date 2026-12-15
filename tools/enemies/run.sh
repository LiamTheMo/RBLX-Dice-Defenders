#!/bin/sh
# usage: run.sh <script.py> <work_dir> <out_dir>   (headless Blender)
"C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --python "$(dirname "$0")/$1" -- "$2" "$3"
