"""Pose words for the boss files (exec'd by run.py after poser.py). Hand spots are absolute, `x` counts outward from the body."""
from dataclasses import dataclass, field


@dataclass
class Clip:
    """keys: (seconds, pose, ease). marks: (seconds, "impact[:Feel[:scale]]"). shake: (from, to, degrees). beat: fn(t) -> pose added on top."""
    seconds: float
    keys: list
    marks: list = field(default_factory=list)
    shake: tuple = None
    beat: object = None
    loop: bool = False

    def pose(self, t):
        p = PO.at(self.keys, t)
        if self.beat:
            p = add(p, self.beat(t))
        if self.shake and self.shake[0] < t < self.shake[1]:
            k = self.shake[2] * min(1, (t - self.shake[0]) / 0.25, (self.shake[1] - t) / 0.1)
            p = add(p, {CHEST: (k * math.sin(t * 61), k * math.sin(t * 47), 0), HEAD: (k * math.sin(t * 53 + 1), k * math.sin(t * 71), 0),
                        "hips": (0.02 * k * math.sin(t * 57), 0, 0.02 * k * math.sin(t * 66))})
        return p

    def shots(self):
        """The moments worth seeing: every key and the middle of the strike."""
        ts = sorted({round(k[0], 2) for k in self.keys})
        for t, m in self.marks:
            ts += [round(t - 0.07, 2)]
        ts = sorted(set(ts))
        return ts[::3] if self.loop else ts[:12]


def side(s):
    return 1 if s == "L" else -1


def hand(s, x, y, z, pole=(1.0, 0.5, -0.3)):
    """One wrist at an absolute spot; pole = where the elbow points (outward, back, up)."""
    e = f"{HAND}_{s}"
    h, k = PO.head[e], side(s)
    return {f"{HAND[0].lower()}{HAND[1:]}_{s}": (k * x - h.x, y - h.y, z - h.z), f"pole_{e}": (k * pole[0], pole[1], pole[2])}


def hands(x, y, z, pole=(1.0, 0.5, -0.3)):
    return {**hand("L", x, y, z, pole), **hand("R", x, y, z, pole)}


def armed(s, x, y, z, d, pole=(1.0, 0.5, -0.3)):
    """A fist at an absolute spot with its weapon (AIMS) pointing along d; x and d.x count outward."""
    e, k = f"{HAND}_{s}", side(s)
    return {**hand(s, x, y, z, pole), "aim_" + e: tuple(Vector((k * d[0], d[1], d[2])).normalized() - PO.aims[e])}


def both_armed(x, y, z, d, pole=(1.0, 0.5, -0.3)):
    return {**armed("L", x, y, z, d, pole), **armed("R", x, y, z, d, pole)}


def spin(deg):
    """Turns the whole figure, feet included (+ = to his left)."""
    return {"Root": (0, 0, deg)}


def wrist(rx=0, ry=0, rz=0):
    return both(**{HAND: (rx, ry, rz)})


def step(s, x=0, y=0, z=0, pitch=0, yaw=0):
    """A foot moved from its rest place (x outward); pitch + lifts the heel, yaw + turns the toe out."""
    return {f"foot_{s}": (side(s) * x, y, z), f"Foot_{s}": (pitch, 0, side(s) * yaw)}


def wide(x=0.5, y=0.0):
    """Feet apart, one a little ahead: a planted stance."""
    return add(step("L", x, -y, 0, 0, 12), step("R", x, y, 0, 0, 12))


def body(down=0, fwd=0, x=0, lean=0, chest=0, head=0, twist=0, tilt=0, nod=None):
    """down / fwd / x move the hips; lean bows the hips, chest the chest; twist turns chest over hips to the character's left."""
    return {"hips": (x, -fwd, -down), HIPS: (lean, tilt * 0.5, twist * 0.35), CHEST: (chest, tilt * 0.5, twist * 0.65), HEAD: (head, -tilt * 0.6, -twist * 0.55)}


def shots(rig, po, name, poses, times, fps, out):
    """Workbench renders of the clip from the match camera's side (front three-quarter, a little above)."""
    sc = bpy.context.scene
    if not sc.get("_sheet"):
        sc["_sheet"] = 1
        skin = [o for o in bpy.data.objects if o.type == "MESH" and (o.parent == rig or any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers))]
        for o in bpy.data.objects:
            o.hide_render = o not in skin
        for o in skin:
            o.hide_set(False)
        bpy.ops.mesh.primitive_grid_add(x_subdivisions=16, y_subdivisions=16, size=32, location=(0, 0, -0.02))
        g = bpy.context.object
        g.modifiers.new("w", "WIREFRAME").thickness = 0.05
        cam = bpy.data.objects.new("SheetCam", bpy.data.cameras.new("SheetCam"))
        sc.collection.objects.link(cam)
        c = CAM or (9, -23, 13, 0, -0.8, 5.2, 14)
        eye, at_ = Vector(c[:3]), Vector(c[3:6])
        cam.location, cam.rotation_euler = eye, (at_ - eye).to_track_quat("-Z", "Y").to_euler()
        cam.data.type, cam.data.ortho_scale = "ORTHO", c[6]
        sc.camera = cam
        sc.render.engine = "BLENDER_WORKBENCH"
        sc.display.shading.light, sc.display.shading.color_type = "STUDIO", "MATERIAL" if BONES else "TEXTURE"
        sc.view_settings.exposure = 0.9
        sc.display.shading.show_cavity = True
        sc.render.resolution_x = sc.render.resolution_y = 300
        sc.render.resolution_percentage = 100
        sc.render.film_transparent = False
        sc.view_settings.view_transform = "Standard"
    for i, t in enumerate(times):
        for n, (loc, q) in po.solve(poses[min(len(poses) - 1, round(t * fps))])[0].items():
            pb = rig.pose.bones[n]
            pb.rotation_mode = "QUATERNION"
            pb.location, pb.rotation_quaternion = loc, q
        sc.render.filepath = os.path.join(out, f"{name}@{i:02d}_{t:.2f}.png")
        bpy.ops.render.render(write_still=True)
