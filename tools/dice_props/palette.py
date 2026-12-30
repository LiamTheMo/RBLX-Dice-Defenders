"""python tools/dice_props/palette.py : draws Assets/Models/Dice/_props/palette.png again after a new row in kit.RAMPS (rows are only ever added at the end). Then
upload the image and record it: python tools/dice_props/ids.py palette <image id>; python tools/film/meshes.py. kit.py itself only runs inside Blender."""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
t = open(os.path.join(HERE, "kit.py"), encoding="utf8").read()
ns = {}
exec(t[t.index("RAMPS = ["):t.index("ROW = {")] + t[t.index("def draw_palette"):t.index("class Prop(Mesh)")], ns)
ns["draw_palette"](os.path.join(HERE, "../../Assets/Models/Dice/_props/palette.png"))
print(len(ns["RAMPS"]), "rows")
