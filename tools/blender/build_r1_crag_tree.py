"""Procedural stylized windswept crag tree (R1) for Blender 5.3 -> Godot GLB.

Exports crag_tree.glb under assets/custom/environment/river/. Reuses Builder
and export_asset from adjacent build_r1_landmarks.py. Ground pivot at trunk
center z=0, single white material with linear CORNER FLOAT_COLOR ACTIVE,
height ~2.35m, under 650 triangles.
"""

from pathlib import Path
import math, random, runpy
import bpy
from mathutils import Euler, Matrix, Vector

SCRIPT = Path(globals().get("__file__", "tools/blender/build_r1_crag_tree.py")).resolve()
ROOT = SCRIPT.parents[2]
OUT_DIR = ROOT / "assets" / "custom" / "environment" / "river"

_LM = runpy.run_path(str(SCRIPT.parent / "build_r1_landmarks.py"), run_name="build_r1_landmarks")
Builder, export_asset = _LM["Builder"], _LM["export_asset"]
hx, mix, TAU = _LM["hx"], _LM["mix"], _LM["TAU"]
export_asset.__globals__["OUT_DIR"] = OUT_DIR


def add_cushion(b, center, rx, ry, rz, sweep, pid, seed, sides=6, rot=(0.0, 0.0, 0.0)):
    rng = random.Random(seed)
    mat = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    bot = [mat @ Vector((-0.12 * sweep, rng.uniform(-0.04, 0.04) * ry, -0.58 * rz))]
    top = [mat @ Vector((0.88 * sweep, rng.uniform(-0.04, 0.04) * ry, 1.00 * rz))]
    rings = [bot]
    for z_fac, r_fac, x_fac, ph in ((-0.18, 1.04, 0.18, 0.0), (0.52, 0.74, 0.62, 0.26)):
        ring = []
        for s in range(sides):
            a = TAU * s / sides + ph + rng.uniform(-0.14, 0.14)
            ca, sa = math.cos(a), math.sin(a)
            wind = 1.0 + (0.22 * ca if ca > 0.0 else 0.10 * ca)
            jr = rng.uniform(0.87, 1.13) * r_fac * wind
            jz = z_fac + rng.uniform(-0.07, 0.07)
            ring.append(mat @ Vector((ca * rx * jr + x_fac * sweep, sa * ry * jr, jz * rz)))
        rings.append(ring)
    rings.append(top)
    b.tapered_ring(rings, pid, caps=(False, False))


def add_tuft(b, base, direction, length, width, thick, pid, roll=0.0):
    p0 = Vector(base)
    d = Vector(direction).normalized()
    ref = Vector((0.0, 0.0, 1.0)) if abs(d.z) < 0.92 else Vector((1.0, 0.0, 0.0))
    u0 = ref.cross(d).normalized()
    v0 = d.cross(u0).normalized()
    cr, sr = math.cos(roll), math.sin(roll)
    u, v = u0 * cr + v0 * sr, -u0 * sr + v0 * cr
    mid = p0 + d * (length * 0.38)
    ring = [mid + u * width, mid + v * thick, mid - u * width, mid - v * (thick * 0.65)]
    tip = p0 + d * length + Vector((0.0, 0.0, length * 0.06))
    b.tapered_ring([[p0], ring, [tip]], pid, caps=(False, False))


def build_crag_tree(b):
    c_bark_hi, c_bark_lo = hx("#9c6742"), hx("#26150e")
    c_teal, c_lime, c_tip = hx("#103b45"), hx("#a6e64c"), hx("#c4f261")

    def bark_fn(p, n, c):
        if n.z < -0.10:
            return mix(c, c_bark_lo, min(1.0, (-n.z - 0.10) * 0.75))
        return mix(c, c_bark_hi, max(0.0, n.z * 0.62 - n.y * 0.18) * 0.42)

    def leaf_fn(p, n, c, boost=0.0):
        h = max(0.0, min(1.0, (p.z - 1.00) / 1.35))
        sun = n.z * 0.78 + n.x * 0.16 - n.y * 0.18
        if sun < 0.0:
            return mix(c, c_teal, min(1.0, (-sun) * 1.15 + (1.0 - h) * 0.24))
        s = min(1.0, max(0.0, (sun - 0.06) * 0.92 + h * 0.32 + max(0.0, p.x) * 0.08 + boost))
        return mix(c, c_tip if boost > 0.0 else c_lime, s)

    p_bark = b.spec("#382014", "#7a4b2d", 0.0, 1.95, ao=0.34, lit=0.15, fn=bark_fn)
    p_leaf = b.spec("#1b6254", "#318e67", 1.00, 2.35, ao=0.14, lit=0.14, fn=leaf_fn)
    p_tuft = b.spec("#23745b", "#55b562", 1.05, 2.35, ao=0.10, lit=0.15,
                    fn=lambda p, n, c: leaf_fn(p, n, c, boost=0.18))

    # Slim bent warm walnut trunk (ground pivot centered at 0, 0, 0)
    b.tube(
        [(0.00, 0.00, 0.00), (0.01, -0.01, 0.24), (-0.06, 0.03, 0.58), (0.03, 0.04, 0.94),
         (0.18, 0.01, 1.32), (0.32, -0.03, 1.66), (0.42, -0.02, 1.98)],
        [0.112, 0.084, 0.072, 0.062, 0.050, 0.038, 0.024],
        p_bark, sides=6, caps=(True, True), twist=0.65, r_mult=[1.08, 0.94, 1.04, 0.92, 1.06, 0.96],
    )

    # Gripping surface roots anchored against windward tension
    for pts, rads, ph in (
        ([(-0.02, -0.01, 0.14), (-0.16, -0.07, 0.055), (-0.34, -0.14, 0.008)], [0.056, 0.036, 0.0], 0.2),
        ([(0.02, -0.02, 0.12), (0.14, -0.13, 0.045), (0.27, -0.22, 0.008)], [0.048, 0.030, 0.0], 0.7),
        ([(-0.01, 0.03, 0.13), (-0.06, 0.18, 0.050), (-0.12, 0.31, 0.008)], [0.052, 0.032, 0.0], 1.1),
    ):
        b.tube(pts, rads, p_bark, sides=4, caps=(True, False), phase=ph)

    # Asymmetric windswept branches + gnarled windward accent twig
    for pts, rads, sides, caps in (
        ([(0.03, 0.03, 0.92), (0.26, -0.06, 1.02), (0.56, -0.16, 1.10), (0.84, -0.20, 1.15)],
         [0.044, 0.034, 0.024, 0.015], 5, (True, True)),
        ([(0.11, 0.02, 1.16), (-0.08, 0.10, 1.30), (-0.28, 0.17, 1.44)],
         [0.036, 0.026, 0.016], 4, (True, True)),
        ([(0.19, 0.01, 1.35), (0.42, 0.10, 1.50), (0.68, 0.18, 1.61), (0.94, 0.22, 1.68)],
         [0.042, 0.032, 0.023, 0.014], 5, (True, True)),
        ([(0.31, -0.03, 1.64), (0.44, -0.14, 1.72), (0.58, -0.22, 1.79)],
         [0.032, 0.023, 0.014], 4, (True, True)),
        ([(0.25, -0.01, 1.52), (0.04, -0.12, 1.62), (-0.16, -0.19, 1.68)],
         [0.024, 0.014, 0.0], 4, (True, False)),
    ):
        b.tube(pts, rads, p_bark, sides=sides, caps=caps, twist=0.35)

    # Asymmetric layered leafy cushions sweeping sideways (+X)
    cushions = (
        ((0.62, -0.18, 1.15), 0.46, 0.34, 0.17, 0.14, 6, (0.04, 0.05, -0.10), 101),
        ((0.98, -0.22, 1.19), 0.30, 0.23, 0.12, 0.10, 5, (0.02, 0.04, -0.14), 102),
        ((-0.26, 0.16, 1.47), 0.34, 0.28, 0.15, 0.07, 6, (-0.05, 0.06, 0.12), 103),
        ((-0.46, 0.24, 1.43), 0.22, 0.18, 0.11, 0.05, 5, (-0.06, 0.07, 0.16), 104),
        ((0.58, 0.18, 1.67), 0.50, 0.38, 0.19, 0.16, 6, (-0.03, 0.05, 0.08), 105),
        ((1.02, 0.24, 1.72), 0.33, 0.25, 0.13, 0.12, 5, (-0.02, 0.04, 0.12), 106),
        ((0.54, -0.24, 1.80), 0.38, 0.29, 0.16, 0.13, 6, (0.05, 0.05, -0.12), 107),
        ((0.36, -0.02, 2.08), 0.50, 0.39, 0.22, 0.16, 6, (0.03, 0.05, -0.05), 108),
        ((0.04, 0.08, 2.14), 0.33, 0.27, 0.16, 0.10, 5, (-0.04, 0.06, 0.08), 109),
        ((0.76, -0.04, 2.12), 0.34, 0.25, 0.14, 0.14, 5, (0.02, 0.04, -0.07), 110),
    )
    for center, rx, ry, rz, sw, sides, rot, seed in cushions:
        add_cushion(b, center, rx, ry, rz, sw, p_leaf, seed, sides=sides, rot=rot)

    # Faceted stylized small leaf tufts accentuating windswept rims & sunlit crown
    tufts = (
        ((0.76, -0.34, 1.18), (0.84, -0.42, 0.34), 0.21, 0.062, 0.034, 0.18),
        ((1.12, -0.22, 1.22), (0.94, -0.10, 0.32), 0.23, 0.064, 0.034, -0.12),
        ((0.58, -0.02, 1.24), (0.74, 0.32, 0.58), 0.17, 0.055, 0.030, 0.25),
        ((-0.48, 0.24, 1.48), (-0.45, 0.35, 0.82), 0.16, 0.052, 0.028, -0.20),
        ((-0.22, 0.00, 1.54), (0.52, -0.35, 0.78), 0.17, 0.054, 0.030, 0.15),
        ((-0.18, 0.32, 1.55), (0.58, 0.45, 0.68), 0.17, 0.054, 0.030, -0.18),
        ((0.84, 0.38, 1.72), (0.86, 0.38, 0.34), 0.21, 0.062, 0.034, -0.16),
        ((1.18, 0.26, 1.76), (0.95, 0.12, 0.28), 0.24, 0.066, 0.036, 0.10),
        ((0.56, 0.18, 1.80), (0.70, 0.22, 0.68), 0.18, 0.058, 0.032, -0.14),
        ((0.74, -0.32, 1.84), (0.86, -0.36, 0.36), 0.20, 0.060, 0.032, 0.22),
        ((0.44, -0.38, 1.84), (0.62, -0.52, 0.58), 0.17, 0.054, 0.030, 0.28),
        ((0.58, -0.18, 1.91), (0.74, -0.18, 0.65), 0.17, 0.055, 0.030, -0.08),
        ((-0.08, 0.16, 2.20), (0.42, 0.28, 0.86), 0.15, 0.052, 0.028, -0.22),
        ((0.14, 0.06, 2.24), (0.76, 0.12, 0.64), 0.16, 0.056, 0.030, 0.12),
        ((0.34, -0.02, 2.24), (0.82, -0.08, 0.56), 0.17, 0.058, 0.032, -0.10),
        ((0.42, -0.24, 2.18), (0.80, -0.40, 0.44), 0.18, 0.058, 0.032, 0.20),
        ((0.64, 0.14, 2.20), (0.88, 0.28, 0.38), 0.19, 0.060, 0.032, -0.16),
        ((0.94, -0.05, 2.16), (0.95, -0.08, 0.30), 0.23, 0.064, 0.034, 0.08),
    )
    for base, d, ln, w, th, roll in tufts:
        add_tuft(b, base, d, ln, w, th, p_tuft, roll=roll)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    vl = bpy.context.view_layer
    prev_active, prev_sel = vl.objects.active, list(bpy.context.selected_objects)
    prev_mode = prev_active.mode if prev_active else "OBJECT"
    if prev_mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    try:
        export_asset("crag_tree", build_crag_tree)
    finally:
        for o in list(bpy.context.selected_objects):
            o.select_set(False)
        for o in prev_sel:
            if o.name in bpy.data.objects:
                o.select_set(True)
        if prev_active and prev_active.name in bpy.data.objects:
            vl.objects.active = prev_active
            if prev_mode != "OBJECT":
                try:
                    bpy.ops.object.mode_set(mode=prev_mode)
                except RuntimeError:
                    pass


if globals().get("__name__") != "build_r1_crag_tree":
    main()
