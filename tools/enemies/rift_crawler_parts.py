"""Rift Crawler v3: hand-authored parts as explicit coordinates (studs). Pure python, no bpy.
Frame: front = -Y, +X = Roblox left (L), Z up, feet on Z=0. Edit a part here, run `sh tools/enemies/rr3.sh`.
A solid is one of
  {"k":"loft","rings":[[(x,y,z),..],..],"bands":[mat per ring gap],"cap":mat}   rings bridged in order, ends capped
  {"k":"mesh","v":[(x,y,z)..],"f":[(i,j,k,..,mat)],"thick":dz|None,"mirror":bool}   explicit faces (+ optional thickening)
  {"k":"prism","poly":[(x,y,z)..],"t":thickness,"mat":m}                 flat blade extruded both ways
A decal is {"k":"strip"|"poly","part":name,"mode":ray mode,"pts2d":[..],"w":width}.
Materials: plate plate2 dark glow fang (5)."""

PAL = {"plate": (0.14, 0.05, 0.30), "plate2": (0.26, 0.11, 0.50), "dark": (0.065, 0.048, 0.10),
       "cyan": (0.05, 0.80, 1.00), "fang": (0.42, 0.37, 0.50)}

# ---------------------------------------------------------------- ring helpers
BELL = [(-1, 0), (-1, .28), (-.80, .60), (-.45, .86), (0, 1), (.45, .86), (.80, .60), (1, .28), (1, 0)]

def bell(y, hw, zb, zt, k=1.0):
    """9-point shell cross-section, left foot -> apex -> right foot; k>1 = pointier ridge."""
    return [(round(fx * hw, 3), y, round(zb + fz * (zt - zb) * (1 if fz < 1 else 1), 3)) for fx, fz in BELL]

def octa(y, hw, zlo, zhi, ch):
    return [(-hw + ch, y, zlo), (hw - ch, y, zlo), (hw, y, zlo + ch), (hw, y, zhi - ch),
            (hw - ch, y, zhi), (-hw + ch, y, zhi), (-hw, y, zhi - ch), (-hw, y, zlo + ch)]

# ---------------------------------------------------------------- BODY (pivot mid-back, studs)
ZB = 0.66   # shell skirt height
def plate(rings, bands):
    return {"k": "loft", "rings": [bell(y, hw * 1.08, ZB, zt) for y, hw, zt in rings], "bands": bands, "cap": "plate"}

BODY_SOLIDS = [
    {"k": "loft", "bands": ["dark"] * 4, "cap": "dark", "rings": [
        octa(-0.80, 0.70, 0.30, 1.12, 0.26), octa(-0.30, 0.88, 0.20, 1.20, 0.36), octa(0.40, 0.95, 0.20, 1.26, 0.36),
        octa(1.00, 0.88, 0.24, 1.24, 0.34), octa(1.45, 0.55, 0.40, 1.05, 0.24)]},
    # row 1 (low, wing fins): first ring = recessed underside, so every front edge overhangs a dark undercut
    plate([(-0.50, 0.82, 1.02), (-0.70, 0.86, 1.40), (-0.45, 0.89, 1.66), (-0.20, 0.91, 1.80), (0.14, 0.92, 1.42)], ["dark", "plate", "plate", "plate"]),
    # row 2
    plate([(0.04, 0.94, 1.20), (-0.12, 0.98, 1.70), (0.15, 1.00, 1.96), (0.40, 1.00, 2.06), (0.70, 1.00, 1.62)], ["dark", "plate", "plate", "plate"]),
    # row 3 (big rear dome)
    plate([(0.78, 1.00, 1.36), (0.52, 1.04, 2.00), (0.80, 1.06, 2.16), (1.05, 1.06, 2.16), (1.28, 1.02, 1.86), (1.48, 0.88, 1.40), (1.60, 0.60, 1.00)],
          ["dark", "plate", "plate", "plate", "plate", "plate"]),
    # ridge spike on rear dome (4-sided blade, swept back)
    {"k": "loft", "bands": ["plate2", "plate2"], "cap": "plate2", "rings": [
        [(-0.34, 0.70, 2.02), (0.34, 0.70, 2.02), (0.34, 1.10, 2.08), (-0.34, 1.10, 2.08)],
        [(-0.16, 1.00, 2.16), (0.16, 1.00, 2.16), (0.16, 1.24, 2.18), (-0.16, 1.24, 2.18)],
        [(0.0, 1.46, 2.34), (0.0, 1.46, 2.34), (0.0, 1.46, 2.34), (0.0, 1.46, 2.34)]]},
]
# fins: flat blades. row-1 wings (big, up and out) and small row-3 side fins; mirrored in builder
FIN_R = []   # removed: stray fins read as artifacts
WING_R = [  # visor ear-wings: flat pointed blades swept back along the shell
    {"k": "prism", "t": 0.11, "mat": "plate2", "poly": [(0.76, -1.02, 1.04), (0.82, -0.44, 1.22), (1.20, -0.26, 1.52), (1.04, -0.84, 1.34)]},
]

# ---------------------------------------------------------------- HEAD (skull + pointed visor + eyes)
HEAD_SOLIDS = [
    {"k": "loft", "bands": ["dark"] * 4, "cap": "dark", "rings": [
        octa(-1.47, 0.36, 0.56, 0.88, 0.08), octa(-1.34, 0.64, 0.44, 1.00, 0.16), octa(-1.15, 0.70, 0.40, 1.04, 0.20),
        octa(-0.90, 0.78, 0.38, 1.08, 0.20), octa(-0.55, 0.80, 0.42, 1.12, 0.20)]},
    # pointed visor shield: right half verts, mirrored, thickened downward
    {"k": "mesh", "mirror": True, "thick": 0.13, "v": [
        (0, -0.46, 1.52), (0, -0.90, 1.34), (0, -1.54, 0.70),          # 0 1 2 ridge
        (0.40, -0.52, 1.42), (0.42, -0.92, 1.22), (0.30, -1.36, 0.94),  # 3 4 5
        (0.82, -0.52, 1.28), (0.90, -0.92, 1.10), (0.64, -1.24, 1.02)], # 6 7 8
     "f": [(0, 3, 4, 1, "plate"), (1, 4, 5, 2, "plate2"), (3, 6, 7, 4, "plate"), (4, 7, 8, 5, "plate")]},
]

# ---------------------------------------------------------------- TUSK (curved fang, right/+X; pivot = base)
TUSK_R = {"base": (0.30, -1.28, 0.48), "ctrl": (0.52, -1.52, 0.38), "tip": (0.34, -1.48, 0.12), "r": (0.18, 0.15, 0.11, 0.06)}

# ---------------------------------------------------------------- LEGS (right/+X, front->back), 6-gon plate rings
LEG_Y = [-0.90, -0.33, 0.25, 0.83]       # hip y
LEG_FAN = [-0.06, -0.02, 0.02, 0.06]     # foot y shift
# centreline (x, z, w = half width along Y, d = half thickness) hip -> tip
LEG_RINGS = [(0.90, 0.88, 0.17, 0.26), (1.10, 0.78, 0.21, 0.30), (1.32, 0.62, 0.23, 0.34),
             (1.44, 0.38, 0.17, 0.22), (1.52, 0.17, 0.09, 0.12), (1.56, 0.0, 0.0, 0.0)]
LEG_PIVOT = (0.90, 0.88)
# raised knee plate outline (dy, z) on the outer face (ray along X), projected onto the leg, pushed out
KNEE_PLATE = [(-0.20, 0.80), (0.20, 0.80), (0.26, 0.62), (0.0, 0.36), (-0.26, 0.62)]

# ---------------------------------------------------------------- DECALS (2D polylines in the ray plane)
EYE = [(0.14, 0.66), (0.17, 0.80), (0.40, 0.93), (0.58, 0.87), (0.46, 0.64), (0.28, 0.54)]   # (x,z) right eye
CRACKS_BODY = [   # mode "down": (x, y)
    [(0.02, -0.52), (0.08, -0.28), (0.03, -0.08)], [(0.08, -0.28), (-0.30, -0.14), (-0.55, 0.0)], [(0.08, -0.28), (0.34, -0.18), (0.58, -0.02)],
    [(-0.60, 0.16), (-0.34, 0.34), (-0.40, 0.56), (-0.12, 0.62)], [(0.55, 0.14), (0.30, 0.30), (0.36, 0.52), (0.62, 0.58)],
    [(0.0, 0.70), (0.12, 0.92), (-0.06, 1.12), (0.08, 1.34)], [(0.12, 0.92), (0.50, 1.00), (0.66, 0.84)], [(-0.06, 1.12), (-0.50, 1.20), (-0.70, 1.0)],
    [(0.78, 0.66), (0.60, 0.84), (0.72, 1.06)], [(-0.82, 0.70), (-0.62, 0.86), (-0.74, 1.08)],
]
CRACKS_HEAD = [[(0.0, -0.62), (0.10, -0.80), (-0.02, -1.0), (0.04, -1.22)], [(0.10, -0.80), (0.42, -0.74), (0.62, -0.62)], [(-0.02, -1.0), (-0.38, -0.96), (-0.60, -0.80)]]
CRACKS_LEG = [[(-0.18, 0.78), (0.0, 0.62)], [(0.18, 0.78), (0.0, 0.62)], [(0.0, 0.62), (0.02, 0.42)]]   # (dy, z) Y-crack
