"""R9 · Đồng Tuyết Gió Bấc (Northwind Snowfield) stylized environment assets.

Run:
  blender -b --factory-startup --python tools/blender/make_snowfield_assets.py -- assets/custom/environment/snowfield [names...]

Conventions (matching R4–R8 Blender pipeline):
- Metres, Z up, front faces Blender -Y (= Godot +Z).
- Origin = footprint centre at ground (z = 0); foundations extend below z = 0 for slopes.
- Single joined mesh, single vertex-color material ("Snowfield" bound to "Col"), Cycles AO baked.
- Low-poly stylized budgets: ~800–4,500 tris per asset, zero external textures.
"""
import os
import sys
from math import atan2, cos, hypot, pi, sin, sqrt, tau
from pathlib import Path

import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_river_assets as kit
import make_harbor_assets as harbor

C, rng, mix = kit.srgb, kit.rng, kit.mix
out = Path(kit.out_dir).resolve()
audit = Path(os.getenv("SNOW_AUDIT", "C:/tmp/art-audit/b09_r9_snowfield"))
parts = []

# Nordic Snowfield palette: crisp blue-white snow, cool alpine granite, rich dark cedar & warm hearth amber, glacial cyan ice.
SNOW_TOP = C("F2F7FC")
SNOW_MID = C("D5E4F3")
SNOW_SHADE = C("A9C2DC")

STONE_LITE = C("8F9DAD")
STONE_MID = C("697687")
STONE_DARK = C("4B5665")

TIMBER_DARK = C("442E25")
TIMBER_MID = C("694534")
TIMBER_WARM = C("8C5C3E")
PLANK_FROST = C("7C695B")

SLATE_DEEP = C("243A59")
SLATE_MID = C("355780")
SLATE_LITE = C("4B74A0")

ICE_DEEP = C("2B7FA8")
ICE_MID = C("56BFE6")
ICE_BRIGHT = C("A5F1FF")

IRON = C("323946")
BRASS = C("C99742")
WARM_GLOW = C("FFCB5E")
WARM_CORE = C("FFF0A8")
BANNER_RED = C("B3383B")
SAIL_CREAM = C("EDE6D6")
BONE_FROST = C("D5D9DF")


def add(obj, bevel=0.0, soft=False):
    if bevel > 0.0:
        kit.bevel_all([obj], bevel, segments=1)
    if soft:
        harbor.smooth([obj])
    parts.append(obj)
    return obj


def block(p, dims, col, b=0.0, yaw=0.0, pitch=0.0, jit=0.055):
    c = kit.jitter(col, jit) if jit > 0.0 else col
    return add(kit.box(p, dims, "Block", c, pitch, yaw), b)


def stick(a, b_pt, r, col, n=8, jit=0.04):
    c = kit.jitter(col, jit) if jit > 0.0 else col
    return add(harbor.rod(a, b_pt, r, "Rod", c, n), soft=True)


def cyl(z0, z1, r0, r1, col, n=10, x=0.0, y=0.0, jit=0.045, soft=False):
    c = kit.jitter(col, jit) if jit > 0.0 else col
    return add(harbor.cyl(z0, z1, r0, r1, "Cyl", c, n, x, y), soft=soft)


def blob(p, radii, col, sub=2, n_amp=0.08):
    return add(kit.blob(p, radii, "Blob", col, sub, n_amp), soft=True)


def skin(rows, colors, soft=False):
    n = len(rows[0])
    last = (len(rows) - 1) * n
    faces = [tuple(reversed(range(n))), tuple(range(last, last + n))]
    for k in range(0, last, n):
        for i in range(n):
            a, b_i = k + i, k + (i + 1) % n
            faces.append((a, b_i, b_i + n, a + n))
    me = bpy.data.meshes.new("Skin")
    me.from_pydata([v for row in rows for v in row], [], faces)
    me.update()
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for loop in me.loops:
        attr.data[loop.index].color = (*colors[loop.vertex_index // n], 1.0)
    obj = bpy.data.objects.new("Skin", me)
    bpy.context.collection.objects.link(obj)
    return add(obj, soft=soft)


def prism_gable(cx, cy, z0, w, d, h, col, yaw=0.0, axis="Y", jit=0.05):
    """Triangular gable prism. axis='Y' means ridge runs along Y (front -Y is gable end)."""
    c = kit.jitter(col, jit) if jit > 0.0 else col
    hw, hd = w * 0.5, d * 0.5
    if axis == "Y":
        verts = [
            Vector((-hw, -hd, z0)), Vector((hw, -hd, z0)), Vector((0.0, -hd, z0 + h)),
            Vector((-hw, hd, z0)), Vector((hw, hd, z0)), Vector((0.0, hd, z0 + h)),
        ]
    else:
        verts = [
            Vector((-hw, -hd, z0)), Vector((-hw, hd, z0)), Vector((-hw, 0.0, z0 + h)),
            Vector((hw, -hd, z0)), Vector((hw, hd, z0)), Vector((hw, 0.0, z0 + h)),
        ]
    rot = Matrix.Rotation(yaw, 4, "Z")
    off = Vector((cx, cy, 0.0))
    verts = [off + (rot @ v) for v in verts]
    faces = [
        (0, 2, 1), (3, 4, 5),
        (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5),
    ]
    me = bpy.data.meshes.new("Gable")
    me.from_pydata(verts, [], faces)
    me.update()
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for loop in me.loops:
        attr.data[loop.index].color = (*c, 1.0)
    obj = bpy.data.objects.new("Gable", me)
    bpy.context.collection.objects.link(obj)
    return add(obj)


def crystal_shard(base, tip, r_base, col_bot=ICE_DEEP, col_mid=ICE_MID, col_top=ICE_BRIGHT, sides=6):
    """Faceted glacial ice crystal spire from base to tip."""
    v0, v1 = Vector(base), Vector(tip)
    axis = v1 - v0
    length = axis.length
    if length < 0.05:
        return
    u_dir = axis.normalized()
    ref = Vector((1, 0, 0)) if abs(u_dir.x) < 0.8 else Vector((0, 1, 0))
    t1 = u_dir.cross(ref).normalized()
    t2 = u_dir.cross(t1).normalized()
    rows = []
    cols = []
    specs = [(0.0, r_base * 0.92, col_bot), (0.28, r_base, col_bot), (0.72, r_base * 0.68, col_mid), (1.0, 0.025, col_top)]
    for frac, rad, c in specs:
        center = v0 + u_dir * (length * frac)
        ring = []
        for i in range(sides):
            a = tau * i / sides + (0.18 if frac > 0.5 else 0.0)
            jit_r = rad * (1.0 + 0.12 * sin(i * 2.3 + frac * 5.0))
            ring.append(center + (t1 * cos(a) + t2 * sin(a)) * jit_r)
        rows.append(ring)
        cols.append(c)
    skin(rows, cols, soft=False)


def icicles_along(p0, p1, count, min_len=0.28, max_len=0.65):
    v0, v1 = Vector(p0), Vector(p1)
    for i in range(count):
        t = (i + 0.5) / count + rng.uniform(-0.04, 0.04)
        t = max(0.05, min(0.95, t))
        p = v0.lerp(v1, t)
        L = rng.uniform(min_len, max_len)
        crystal_shard(p + Vector((0, 0, 0.05)), p + Vector((0, 0, -L)), L * 0.14, ICE_MID, ICE_BRIGHT, SNOW_TOP, sides=4)


def snow_drift_mound(p, rx, ry, rz):
    blob(p, (rx, ry, rz), mix(SNOW_MID, SNOW_TOP, 0.65), sub=2, n_amp=0.07)


def pitched_snow_roof(cx, cy, eave_z, span_x, len_y, peak_h, roof_col=SLATE_MID, snow_thick=0.28, axis="Y", icicles=True):
    """Builds a pitched timber/slate roof with a thick, sculpted snowdrift blanket and optional icicles."""
    if axis == "Y":
        half_w = span_x * 0.5
        slope_len = hypot(half_w, peak_h) + 0.24
        angle = atan2(peak_h, half_w)
        # Two main roof slabs + snow cap (positive Y-rot slopes +X downward into proper A-frame!)
        for side in (-1, 1):
            mx = cx + side * half_w * 0.5
            mz = eave_z + peak_h * 0.5
            # Roof slate plane
            o = kit.box((0, 0, 0), (slope_len, len_y, 0.22), "Roof", kit.jitter(roof_col, 0.04))
            o.data.transform(Matrix.Translation((mx, cy, mz)) @ Matrix.Rotation(side * angle, 4, "Y"))
            add(o, 0.02)
            # Thick snow blanket on roof
            s = kit.box((0, 0, 0), (slope_len + 0.14, len_y + 0.18, snow_thick), "RoofSnow", SNOW_TOP)
            s.data.transform(Matrix.Translation((mx, cy, mz + 0.16)) @ Matrix.Rotation(side * angle, 4, "Y"))
            add(s, 0.06)
            # Decorative carved bargeboard along front & back eaves
            for end in (-1, 1):
                b_o = kit.box((0, 0, 0), (slope_len + 0.1, 0.14, 0.24), "Barge", TIMBER_DARK)
                b_o.data.transform(Matrix.Translation((mx, cy + end * (len_y * 0.5 - 0.05), mz - 0.04)) @ Matrix.Rotation(side * angle, 4, "Y"))
                add(b_o, 0.015)
            # Icicles hanging under eaves
            if icicles:
                ex = cx + side * (half_w + 0.12)
                icicles_along((ex, cy - len_y * 0.45, eave_z - 0.02), (ex, cy + len_y * 0.45, eave_z - 0.02), max(4, int(len_y * 1.4)))
        # Ridge beam + snow ridge pillow
        block((cx, cy, eave_z + peak_h + 0.08), (0.28, len_y + 0.45, 0.28), TIMBER_DARK, 0.02)
        block((cx, cy, eave_z + peak_h + 0.28), (0.62, len_y + 0.26, 0.26), SNOW_TOP, 0.08, jit=0.02)
        # Crossed Nordic gable finials at front & back
        for end in (-1, 1):
            ey = cy + end * (len_y * 0.5 + 0.12)
            for side in (-1, 1):
                stick((cx - side * 0.15, ey, eave_z + peak_h - 0.18), (cx + side * 0.42, ey, eave_z + peak_h + 0.58), 0.065, TIMBER_WARM, 6)
    else:
        half_d = len_y * 0.5
        slope_len = hypot(half_d, peak_h) + 0.24
        angle = atan2(peak_h, half_d)
        for side in (-1, 1):
            my = cy + side * half_d * 0.5
            mz = eave_z + peak_h * 0.5
            o = kit.box((0, 0, 0), (span_x, slope_len, 0.22), "Roof", kit.jitter(roof_col, 0.04))
            o.data.transform(Matrix.Translation((cx, my, mz)) @ Matrix.Rotation(-side * angle, 4, "X"))
            add(o, 0.02)
            s = kit.box((0, 0, 0), (span_x + 0.18, slope_len + 0.14, snow_thick), "RoofSnow", SNOW_TOP)
            s.data.transform(Matrix.Translation((cx, my, mz + 0.16)) @ Matrix.Rotation(-side * angle, 4, "X"))
            add(s, 0.06)
            if icicles:
                ey = cy + side * (half_d + 0.12)
                icicles_along((cx - span_x * 0.45, ey, eave_z - 0.02), (cx + span_x * 0.45, ey, eave_z - 0.02), max(4, int(span_x * 1.4)))
        block((cx, cy, eave_z + peak_h + 0.08), (span_x + 0.45, 0.28, 0.28), TIMBER_DARK, 0.02)
        block((cx, cy, eave_z + peak_h + 0.28), (span_x + 0.26, 0.62, 0.26), SNOW_TOP, 0.08, jit=0.02)


def warm_window(p, w, h, yaw=0.0, lit=True):
    """Framed Nordic window with wooden mullions and optional warm amber glow."""
    rot = Matrix.Rotation(yaw, 4, "Z")
    pos = Vector(p)

    def place(local_p, dims, col, b=0.01):
        o = kit.box((0, 0, 0), dims, "Win", col)
        o.data.transform(Matrix.Translation(pos) @ rot @ Matrix.Translation(local_p))
        add(o, b)

    place((0, 0.02, 0), (w + 0.24, 0.16, h + 0.24), TIMBER_DARK, 0.015)
    place((0, -0.02, 0), (w, 0.10, h), WARM_GLOW if lit else SLATE_DEEP, 0.0)
    place((0, -0.05, 0), (0.07, 0.08, h + 0.04), TIMBER_DARK, 0.0)
    place((0, -0.05, 0), (w + 0.04, 0.08, 0.07), TIMBER_DARK, 0.0)
    # Snow sill
    place((0, -0.09, -h * 0.5 - 0.09), (w + 0.34, 0.24, 0.14), TIMBER_MID, 0.015)
    place((0, -0.10, -h * 0.5 - 0.01), (w + 0.28, 0.20, 0.10), SNOW_TOP, 0.03)


def lantern_lamp(x, y, z, hang_h=0.35):
    stick((x, y, z + 0.18), (x, y, z + 0.18 + hang_h), 0.03, IRON, 6)
    cyl(z - 0.16, z + 0.16, 0.14, 0.17, WARM_GLOW, 6, x, y, jit=0.0)
    cyl(z + 0.15, z + 0.27, 0.22, 0.06, IRON, 6, x, y, jit=0.02)
    cyl(z - 0.22, z - 0.15, 0.08, 0.16, IRON, 6, x, y, jit=0.02)


def frost_weather(co, normal, col):
    """Gentle frost dusting on upward-facing surfaces + subtle height AO."""
    up = max(0.0, normal.z)
    # Keep bright warm glows & bright ice untouched
    is_glow = (col[0] > 0.78 and col[1] > 0.50 and col[2] < 0.30) or (col[2] > 0.65 and col[1] > 0.55 and col[0] < 0.45)
    if is_glow:
        return col
    if up > 0.62 and co.z > 0.25:
        n = 0.5 + 0.5 * noise.noise(co * 0.85)
        dust = kit.smooth01(0.62, 0.92, up) * (0.22 + 0.22 * n)
        col = mix(col, SNOW_TOP, dust)
    if co.z < 0.45:
        col = mix(col, SNOW_SHADE, (1.0 - max(0.0, co.z) / 0.45) * 0.22)
    return col


# ==============================================================================
# 1. NORDIC COTTAGE A — Warm Hearth Cabin (Sigrid's Village)
# ==============================================================================
def nordic_cottage_a():
    # Heavy stone plinth extending -0.8m below ground for sloped snow terrain
    block((0, 0, -0.05), (4.6, 4.4, 1.55), STONE_MID, 0.05)
    for x in (-2.0, -0.7, 0.7, 2.0):
        for y in (-2.18, 2.18):
            block((x, y, 0.35), (0.85, 0.22, 0.72), STONE_LITE, 0.04, jit=0.08)
    # Timber cabin walls
    block((0, 0, 1.72), (4.2, 4.0, 2.15), TIMBER_MID, 0.03)
    # Horizontal notched log courses on corners
    for z in (0.95, 1.45, 1.95, 2.45):
        for s in (-1, 1):
            block((0, s * 2.04, z), (4.55, 0.16, 0.18), TIMBER_WARM, 0.02)
            block((s * 2.14, 0, z + 0.12), (0.16, 4.35, 0.18), TIMBER_WARM, 0.02)
    # Corner timber posts
    for sx in (-1, 1):
        for sy in (-1, 1):
            block((sx * 2.12, sy * 2.02, 1.75), (0.28, 0.28, 2.35), TIMBER_DARK, 0.02)
    # Gable triangles front & back
    prism_gable(0, 0, 2.75, 4.2, 4.0, 2.25, TIMBER_WARM, axis="Y")
    # Steep snow-laden Nordic roof
    pitched_snow_roof(0, 0, 2.72, 5.1, 4.95, 2.45, SLATE_MID, snow_thick=0.34, axis="Y", icicles=True)
    # Stone chimney on right roof slope with snow rim
    block((1.35, 0.75, 3.65), (0.95, 0.95, 3.4), STONE_DARK, 0.04)
    block((1.35, 0.75, 5.42), (1.12, 1.12, 0.26), STONE_LITE, 0.03)
    block((1.35, 0.75, 5.60), (1.02, 1.02, 0.14), SNOW_TOP, 0.04)
    # Front timber porch (-Y)
    block((0, -2.55, 0.22), (2.2, 1.2, 0.95), STONE_DARK, 0.04)
    for sx in (-1, 1):
        block((sx * 0.95, -2.95, 1.55), (0.20, 0.20, 1.95), TIMBER_DARK, 0.015)
    pitched_snow_roof(0, -2.62, 2.38, 2.4, 1.35, 0.82, SLATE_DEEP, snow_thick=0.22, axis="Y", icicles=False)
    # Arched heavy plank front door
    add(harbor.arch_panel((0, -2.02, 1.62), 1.36, 1.95, 0.62, 0.18, 0.0, "DoorFrame", TIMBER_DARK, 8), 0.02)
    add(harbor.arch_panel((0, -2.08, 1.58), 1.12, 1.82, 0.52, 0.12, 0.0, "Door", SLATE_DEEP, 8), 0.01)
    block((0.35, -2.16, 1.48), (0.14, 0.10, 0.14), BRASS, 0.01)
    # Warm glowing windows on sides & front gable
    warm_window((-2.14, -0.35, 1.78), 0.92, 0.92, yaw=-pi / 2, lit=True)
    warm_window((2.14, -0.45, 1.78), 0.92, 0.92, yaw=pi / 2, lit=True)
    warm_window((0.0, -2.04, 3.65), 0.68, 0.68, yaw=0.0, lit=True)
    # Warm porch lantern
    lantern_lamp(0.85, -3.05, 2.02, 0.26)
    # Stacked firewood under left eaves + snowdrifts around base
    for i in range(4):
        cyl(0.42 + (i % 2) * 0.18, 1.15, 0.12, 0.12, TIMBER_WARM, 6, -2.42, -1.1 + i * 0.26)
    snow_drift_mound((-2.35, 1.55, 0.28), 0.95, 1.25, 0.55)
    snow_drift_mound((2.25, -1.55, 0.25), 0.85, 1.10, 0.50)


# ==============================================================================
# 2. NORDIC COTTAGE B — Side-Gabled Frost Log Cabin
# ==============================================================================
def nordic_cottage_b():
    block((0, 0, -0.08), (5.2, 4.1, 1.55), STONE_MID, 0.05)
    block((0, 0, 1.65), (4.85, 3.75, 2.05), PLANK_FROST, 0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            block((sx * 2.44, sy * 1.88, 1.65), (0.30, 0.30, 2.25), TIMBER_DARK, 0.02)
    block((0, -1.89, 1.65), (0.24, 0.16, 2.15), TIMBER_DARK, 0.015)
    # Side-gabled roof (ridge along X)
    prism_gable(0, 0, 2.65, 4.85, 3.75, 2.15, TIMBER_MID, axis="X")
    pitched_snow_roof(0, 0, 2.62, 5.55, 4.55, 2.30, SLATE_LITE, snow_thick=0.34, axis="X", icicles=True)
    # Front dormer window facing -Y
    block((-1.05, -1.65, 3.35), (1.35, 1.35, 1.05), TIMBER_WARM, 0.02)
    pitched_snow_roof(-1.05, -1.72, 3.82, 1.65, 1.48, 0.68, SLATE_DEEP, snow_thick=0.18, axis="Y", icicles=False)
    warm_window((-1.05, -2.35, 3.38), 0.68, 0.64, yaw=0.0, lit=True)
    # Front door on right half + shuttered window on left half
    add(harbor.arch_panel((1.15, -1.92, 1.55), 1.26, 1.88, 0.56, 0.16, 0.0, "DoorFrame", TIMBER_DARK, 8), 0.02)
    add(harbor.arch_panel((1.15, -1.98, 1.52), 1.04, 1.76, 0.48, 0.10, 0.0, "Door", TIMBER_MID, 8), 0.01)
    block((1.15, -2.32, 0.20), (1.55, 0.85, 0.95), STONE_DARK, 0.04)
    warm_window((-1.15, -1.90, 1.72), 0.96, 0.88, yaw=0.0, lit=True)
    warm_window((2.46, 0.0, 1.72), 0.88, 0.88, yaw=pi / 2, lit=False)
    # Stone chimney on left end
    block((-2.35, 0.35, 2.75), (0.95, 1.05, 4.7), STONE_DARK, 0.05)
    block((-2.35, 0.35, 5.18), (1.12, 1.22, 0.24), SNOW_TOP, 0.04)
    lantern_lamp(1.82, -2.08, 2.15, 0.22)
    snow_drift_mound((-2.4, -1.8, 0.32), 1.1, 0.85, 0.62)
    snow_drift_mound((2.5, 1.4, 0.28), 0.95, 1.05, 0.55)


# ==============================================================================
# 3. RUINED COTTAGE — Snow-Buried Abandoned Ruin
# ==============================================================================
def ruined_cottage():
    # Broken stone foundations extending below z=0
    block((0, 0, -0.10), (4.8, 4.4, 1.45), STONE_DARK, 0.05)
    # Back stone wall & left wall partially standing
    block((0, 1.98, 1.45), (4.5, 0.46, 1.95), STONE_MID, 0.04)
    block((-2.02, 0.35, 1.32), (0.46, 3.6, 1.65), STONE_MID, 0.04)
    # Jagged right & front low broken walls
    block((2.02, 0.85, 0.95), (0.46, 2.5, 0.95), STONE_LITE, 0.04)
    block((-1.05, -1.98, 0.92), (2.2, 0.44, 0.88), STONE_MID, 0.04)
    # Intact tall hearth chimney standing defiantly through snow
    block((-1.55, 1.55, 2.25), (1.15, 1.15, 4.25), STONE_DARK, 0.05)
    block((-1.55, 1.55, 4.42), (1.28, 1.28, 0.24), SNOW_TOP, 0.05)
    # Half-collapsed roof rafters & jagged broken snow-covered slab on back half
    for i in range(4):
        x = -1.6 + i * 1.05
        stick((x, 2.05, 2.45), (x + 0.15, -0.35, 3.55 - i * 0.28), 0.09, TIMBER_DARK, 6)
    o = kit.box((0, 0, 0), (3.4, 2.35, 0.26), "BrokenRoof", SLATE_DEEP)
    o.data.transform(Matrix.Translation((-0.45, 1.15, 2.85)) @ Matrix.Rotation(0.46, 4, "X") @ Matrix.Rotation(-0.14, 4, "Y"))
    add(o, 0.03)
    s = kit.box((0, 0, 0), (3.25, 2.25, 0.30), "BrokenSnow", SNOW_TOP)
    s.data.transform(Matrix.Translation((-0.45, 1.12, 3.05)) @ Matrix.Rotation(0.46, 4, "X") @ Matrix.Rotation(-0.14, 4, "Y"))
    add(s, 0.06)
    # Fallen beams, rubble boulders & deep interior snowdrifts
    stick((0.8, -1.4, 0.72), (1.8, 0.5, 1.18), 0.10, TIMBER_MID, 6)
    snow_drift_mound((0.35, 0.25, 0.65), 1.85, 1.65, 0.78)
    snow_drift_mound((1.85, -1.45, 0.45), 1.15, 1.05, 0.58)
    for rx, ry, rz, rad in [(1.4, -1.6, 0.68, 0.38), (-0.4, -2.2, 0.58, 0.32), (2.3, -0.6, 0.62, 0.35)]:
        blob((rx, ry, rz), (rad, rad * 0.85, rad * 0.75), STONE_LITE, sub=1, n_amp=0.14)


# ==============================================================================
# 4. FROST CHAPEL — Abandoned Snow Village Chapel
# ==============================================================================
def frost_chapel():
    # Stepped granite plinth
    block((0, 0, -0.10), (5.4, 6.8, 1.65), STONE_DARK, 0.05)
    # Main nave walls
    block((0, 0.25, 2.05), (4.8, 5.8, 2.75), STONE_LITE, 0.04)
    # Side stone buttresses with snow caps
    for sx in (-1, 1):
        for y in (-1.75, 0.25, 2.25):
            block((sx * 2.55, y, 1.65), (0.58, 0.52, 2.65), STONE_MID, 0.04)
            block((sx * 2.55, y, 3.02), (0.64, 0.58, 0.16), SNOW_TOP, 0.04)
    # Tall steep pitched chapel roof
    prism_gable(0, 0.25, 3.40, 4.8, 5.8, 2.85, STONE_LITE, axis="Y")
    pitched_snow_roof(0, 0.25, 3.38, 5.75, 6.65, 3.05, SLATE_DEEP, snow_thick=0.38, axis="Y", icicles=True)
    # Bell belfry tower rising from front ridge
    block((0, -1.65, 5.85), (1.75, 1.75, 2.55), TIMBER_DARK, 0.03)
    # Belfry open lantern windows + glowing frost crystal bell
    for yaw in (0.0, pi / 2, pi, -pi / 2):
        rot = Matrix.Rotation(yaw, 4, "Z")
        p = Vector((0, -1.65, 6.25)) + (rot @ Vector((0, -0.90, 0)))
        warm_window(p, 0.68, 0.92, yaw=yaw, lit=True)
    # Steep octagonal spire cap
    cyl(7.05, 9.35, 1.28, 0.08, SLATE_MID, 8, 0.0, -1.65)
    cyl(7.25, 9.45, 1.16, 0.06, SNOW_TOP, 8, 0.0, -1.65, jit=0.02)
    stick((0, -1.65, 9.30), (0, -1.65, 9.95), 0.055, BRASS, 6)
    stick((-0.34, -1.65, 9.66), (0.34, -1.65, 9.66), 0.048, BRASS, 6)
    # Grand arched front entry (-Y)
    block((0, -3.15, 0.25), (2.4, 1.05, 0.95), STONE_MID, 0.04)
    add(harbor.arch_panel((0, -2.68, 1.98), 1.95, 2.65, 0.92, 0.28, 0.0, "Portal", STONE_DARK, 10), 0.03)
    add(harbor.arch_panel((0, -2.76, 1.92), 1.56, 2.42, 0.74, 0.16, 0.0, "Door", TIMBER_DARK, 10), 0.015)
    # Tall gothic stained-glass side windows (glowing frost-blue / warm amber)
    for sx in (-1, 1):
        for y in (-0.75, 1.25):
            warm_window((sx * 2.44, y, 2.15), 0.72, 1.45, yaw=sx * pi / 2, lit=True)
    # Ice spires growing softly at chapel rear corner
    crystal_shard((-2.6, 2.8, 0.2), (-2.9, 3.1, 2.4), 0.34)
    crystal_shard((-2.1, 3.2, 0.2), (-2.2, 3.5, 1.7), 0.24)
    snow_drift_mound((2.5, -2.4, 0.32), 1.05, 0.95, 0.62)


# ==============================================================================
# 5. ICE TOWER — Glacial Fortress Watchtower (Pháo Đài Băng)
# ==============================================================================
def ice_tower():
    # Heavy octagonal battered granite base extending -1.0m underground
    cyl(-1.0, 2.4, 2.65, 2.25, STONE_DARK, 8)
    cyl(2.35, 6.45, 2.20, 2.05, STONE_MID, 8)
    # Stone quoins / band ring + cantilevered parapet
    cyl(6.25, 6.75, 2.12, 2.48, STONE_LITE, 8)
    cyl(6.70, 7.65, 2.46, 2.42, STONE_MID, 8)
    # Crenellations (8 merlons with snow caps)
    for i in range(8):
        a = tau * i / 8.0 + pi / 8.0
        mx, my = cos(a) * 2.18, sin(a) * 2.18
        block((mx, my, 7.98), (0.98, 0.42, 0.76), STONE_LITE, 0.03, yaw=a + pi / 2)
        block((mx, my, 8.42), (1.02, 0.46, 0.18), SNOW_TOP, 0.04, yaw=a + pi / 2, jit=0.02)
    # Glacial ice crown spikes erupting from top & flanks
    crystal_shard((0, 0, 7.2), (0, 0, 9.85), 0.58)
    for i in range(5):
        a = tau * i / 5.0 + 0.3
        crystal_shard((cos(a) * 1.15, sin(a) * 1.15, 7.1), (cos(a) * 1.75, sin(a) * 1.75, 8.95 + (i % 2) * 0.45), 0.34)
    # Massive ice shards frozen onto lower bastion walls
    for a, h_tip, rad in [(0.6, 4.4, 0.52), (-1.1, 3.8, 0.46), (2.4, 4.1, 0.48), (-2.5, 3.2, 0.38)]:
        bx, by = cos(a) * 2.15, sin(a) * 2.15
        crystal_shard((bx, by, 0.1), (cos(a) * 2.85, sin(a) * 2.85, h_tip), rad)
    # Arrow slits & iron-banded arched entry facing -Y
    add(harbor.arch_panel((0, -2.28, 1.48), 1.48, 2.15, 0.68, 0.26, 0.0, "Gate", IRON, 8), 0.02)
    add(harbor.arch_panel((0, -2.35, 1.45), 1.18, 1.95, 0.54, 0.14, 0.0, "Door", TIMBER_DARK, 8), 0.01)
    for i in range(4):
        a = tau * i / 4.0
        block((cos(a) * 2.10, sin(a) * 2.10, 4.75), (0.28, 0.22, 1.05), IRON, 0.01, yaw=a + pi / 2)
    # Hanging Frost Banner facing -Y
    block((0, -2.22, 4.85), (1.05, 0.10, 2.25), SLATE_MID, 0.01)
    block((0, -2.26, 5.88), (1.28, 0.16, 0.14), BRASS, 0.015)
    block((0, -2.27, 4.95), (0.45, 0.08, 0.72), ICE_BRIGHT, 0.01)
    icicles_along((-1.6, -2.42, 6.32), (1.6, -2.42, 6.32), 7, 0.35, 0.85)


# ==============================================================================
# 6. ICE WALL — 16m Glacial Curtain Wall (matches existing 16x3.2x1.2 collider)
# ==============================================================================
def ice_wall():
    # Main battered stone wall spanning X in [-8, +8], foundation down to -0.9m
    block((0, 0, 1.15), (16.0, 1.55, 4.15), STONE_MID, 0.05)
    block((0, 0, -0.35), (16.4, 2.05, 1.45), STONE_DARK, 0.05)
    # 5 heavy stone buttress piers along front & back
    for x in (-7.2, -3.6, 0.0, 3.6, 7.2):
        block((x, 0, 1.65), (1.15, 2.25, 3.65), STONE_DARK, 0.05)
        block((x, 0, 3.56), (1.22, 2.32, 0.22), SNOW_TOP, 0.05, jit=0.02)
    # Parapet walk & snow-capped battlements (10 merlons)
    block((0, 0.45, 3.18), (15.8, 0.85, 0.22), TIMBER_DARK, 0.02)
    for i in range(10):
        mx = -7.0 + i * 1.55
        block((mx, -0.68, 3.68), (0.98, 0.46, 0.88), STONE_LITE, 0.03)
        block((mx, -0.68, 4.18), (1.04, 0.52, 0.18), SNOW_TOP, 0.04, jit=0.02)
    # Glacial ice ridges erupting along parapet & wall base
    for x, h_tip, rad in [(-5.4, 5.1, 0.46), (-1.8, 5.4, 0.52), (1.6, 4.9, 0.44), (5.2, 5.2, 0.48)]:
        crystal_shard((x, -0.45, 2.65), (x + rng.uniform(-0.3, 0.3), -0.85, h_tip), rad)
    for x in (-6.2, -2.5, 2.4, 6.0):
        crystal_shard((x, -0.95, 0.0), (x + 0.2, -1.55, 2.25), 0.38)
    # Two Frost Fort banners on front face
    for x in (-3.6, 3.6):
        block((x, -1.16, 2.05), (0.95, 0.08, 1.85), SLATE_MID, 0.01)
        block((x, -1.19, 2.15), (0.38, 0.06, 0.62), ICE_BRIGHT, 0.01)
        block((x, -1.18, 2.95), (1.16, 0.14, 0.12), BRASS, 0.015)
    icicles_along((-7.4, -0.92, 3.22), (7.4, -0.92, 3.22), 14, 0.30, 0.78)


# ==============================================================================
# 7. YETI DEN ARCH — Colossal Glacial Cave Crown (Hang Vua Người Tuyết)
# ==============================================================================
def yeti_den_arch():
    # Massive boulder pillars flanking a 5.6m wide boss arena backdrop arch
    for side in (-1, 1):
        blob((side * 3.85, 0.2, 1.45), (2.25, 2.05, 2.25), STONE_DARK, sub=2, n_amp=0.14)
        blob((side * 3.35, -0.1, 3.65), (1.85, 1.75, 1.95), STONE_MID, sub=2, n_amp=0.14)
        snow_drift_mound((side * 4.45, -0.65, 0.45), 1.65, 1.45, 0.85)
    # Craggy stone & ice keystone arch spanning overhead (z = 4.6..6.8m)
    for x, z, rx, rz in [(-1.85, 5.25, 1.65, 1.15), (0.0, 5.85, 2.05, 1.25), (1.85, 5.25, 1.65, 1.15)]:
        blob((x, 0.0, z), (rx, 1.75, rz), STONE_MID, sub=2, n_amp=0.13)
        snow_drift_mound((x, -0.1, z + rz * 0.72), rx * 0.88, 1.45, 0.55)
    # Colossal radiating glacial ice crown spires
    crystal_shard((0, 0.2, 5.8), (0, -0.3, 9.15), 0.78)
    for side in (-1, 1):
        crystal_shard((side * 1.4, 0.1, 5.6), (side * 2.55, -0.4, 8.45), 0.62)
        crystal_shard((side * 3.2, -0.2, 4.4), (side * 4.85, -0.8, 7.25), 0.56)
        crystal_shard((side * 4.6, -0.6, 1.2), (side * 5.85, -1.2, 4.65), 0.54)
        # Giant frost-bleached horn/fang trophies framing the cave mouth
        stick((side * 2.6, -1.2, 2.8), (side * 1.95, -2.0, 4.3), 0.22, BONE_FROST, 7)
        stick((side * 1.95, -2.0, 4.3), (side * 1.25, -2.1, 5.15), 0.10, BONE_FROST, 6)
    # Dramatic hanging glacial icicle fangs across the underside of the arch
    icicles_along((-2.5, -0.4, 4.65), (2.5, -0.4, 4.65), 11, 0.55, 1.45)


# ==============================================================================
# 8. ICE SPIRE — Glacial Crystal Cluster (Mirror Ice Lake & Yeti Den rim)
# ==============================================================================
def ice_spire():
    snow_drift_mound((0, 0, 0.15), 1.35, 1.25, 0.48)
    blob((0.35, 0.25, 0.35), (0.85, 0.72, 0.55), STONE_DARK, sub=1, n_amp=0.15)
    crystal_shard((0.0, 0.0, -0.3), (0.12, -0.15, 4.15), 0.62)
    crystal_shard((-0.55, -0.25, -0.2), (-1.15, -0.55, 2.95), 0.44)
    crystal_shard((0.62, 0.18, -0.2), (1.28, 0.42, 2.55), 0.40)
    crystal_shard((0.10, -0.62, -0.2), (0.28, -1.18, 1.95), 0.32)
    crystal_shard((-0.38, 0.55, -0.2), (-0.75, 1.05, 2.15), 0.34)


# ==============================================================================
# 9. FROST PIER — Arctic Harbor Timber Pier & Crane (Cảng Gió Bấc)
# ==============================================================================
def frost_pier():
    # Heavy frost-crusted pilings plunging -2.6m into fjord seabed
    for x in (-3.2, -1.1, 1.1, 3.2):
        for y in (-3.8, -1.3, 1.3, 3.8):
            cyl(-2.6, 1.25, 0.24, 0.22, TIMBER_DARK, 8, x, y)
            # Ice collar right at waterline (z ~ 0.0)
            cyl(-0.25, 0.28, 0.34, 0.26, ICE_MID, 7, x, y)
    # Cross-beams & thick plank deck (z = 1.15m)
    for y in (-3.8, -1.3, 1.3, 3.8):
        block((0, y, 0.98), (7.0, 0.28, 0.28), TIMBER_DARK, 0.02)
    for i in range(16):
        py = -4.05 + i * 0.54
        block((0, py, 1.22), (7.1 + rng.uniform(-0.08, 0.08), 0.46, 0.16), PLANK_FROST, 0.015, jit=0.07)
    # Mooring bollards along pier front & sides
    for bx, by in [(-3.1, -3.9), (3.1, -3.9), (-3.1, 3.9), (3.1, 3.9)]:
        cyl(1.25, 2.05, 0.22, 0.24, TIMBER_DARK, 8, bx, by)
        cyl(1.45, 1.72, 0.28, 0.28, SAIL_CREAM, 8, bx, by, jit=0.03)
    # Timber cargo hoist / harbor crane on west side (-X)
    block((-2.6, 1.4, 2.75), (0.36, 0.36, 3.15), TIMBER_DARK, 0.02)
    stick((-2.6, 1.4, 3.95), (-1.1, -0.4, 4.65), 0.14, TIMBER_WARM, 7)
    stick((-2.6, 1.4, 2.45), (-1.75, 0.35, 4.25), 0.10, TIMBER_DARK, 6)
    stick((-1.15, -0.35, 4.60), (-1.15, -0.35, 2.65), 0.035, SAIL_CREAM, 6)
    block((-1.15, -0.35, 2.25), (0.85, 0.85, 0.78), TIMBER_WARM, 0.02)
    # Harbor storage crates & barrels + snow patches
    block((2.4, 2.6, 1.75), (1.05, 0.95, 0.95), TIMBER_WARM, 0.02)
    block((2.4, 2.6, 2.28), (0.98, 0.88, 0.14), SNOW_TOP, 0.04)
    cyl(1.28, 2.15, 0.34, 0.32, TIMBER_MID, 10, 1.35, 2.85)
    cyl(1.28, 2.05, 0.32, 0.30, TIMBER_MID, 10, 2.65, 1.45)
    # Tall harbor beacon lamp post on front-east corner
    block((2.85, -3.45, 2.95), (0.24, 0.24, 3.55), TIMBER_DARK, 0.02)
    block((2.35, -3.45, 4.55), (1.25, 0.18, 0.18), TIMBER_DARK, 0.015)
    lantern_lamp(1.85, -3.45, 4.02, 0.35)
    snow_drift_mound((-2.1, 3.2, 1.38), 1.25, 0.85, 0.32)
    snow_drift_mound((2.1, -2.5, 1.35), 0.95, 0.95, 0.25)


# ==============================================================================
# 10. ICEBREAKER SHIP — Nordic Arctic Cutter (Ferry to Isles)
# ==============================================================================
def icebreaker_ship():
    # Sculpted clinker hull running along Y (-4.6 bow to +4.4 stern)
    hull_specs = [
        (-4.75, 0.14, 0.55, 2.35),
        (-3.65, 0.95, -0.35, 1.85),
        (-1.85, 1.65, -0.65, 1.55),
        (0.25, 1.78, -0.68, 1.50),
        (2.35, 1.55, -0.58, 1.62),
        (3.85, 1.18, -0.22, 1.98),
        (4.55, 0.82, 0.35, 2.15),
    ]
    rows = []
    cols = []
    for y, hw, z_bot, z_top in hull_specs:
        z_mid = z_bot + (z_top - z_bot) * 0.58
        # 9-point U-section hull ring
        ring = [
            Vector((0.0, y, z_bot)),
            Vector((hw * 0.68, y, z_bot + 0.35)),
            Vector((hw, y, z_mid)),
            Vector((hw * 0.96, y, z_top)),
            Vector((hw * 0.82, y, z_top)),
            Vector((-hw * 0.82, y, z_top)),
            Vector((-hw * 0.96, y, z_top)),
            Vector((-hw, y, z_mid)),
            Vector((-hw * 0.68, y, z_bot + 0.35)),
        ]
        rows.append(ring)
        cols.append(TIMBER_DARK if y < -3.2 else TIMBER_MID)
    skin(rows, cols, soft=False)
    # Iron-shod icebreaking prow ram at bow (-Y)
    block((0, -4.55, 1.05), (0.34, 1.25, 1.95), IRON, 0.03, pitch=-0.35)
    # Deck planking + snow trim along gunwales
    block((0, 0.35, 1.32), (2.75, 7.25, 0.20), PLANK_FROST, 0.02)
    for sx in (-1, 1):
        block((sx * 1.48, 0.35, 1.68), (0.24, 6.85, 0.24), SNOW_TOP, 0.05, jit=0.02)
        # Nordic painted round shields mounted along gunwales
        for sy in (-1.8, -0.4, 1.0, 2.4):
            cyl(-0.08, 0.08, 0.44, 0.44, SLATE_MID if int(sy) % 2 == 0 else BANNER_RED, 10, 0, 0)
            o = parts.pop()
            o.data.transform(Matrix.Translation((sx * 1.66, sy, 1.42)) @ Matrix.Rotation(pi / 2, 4, "Y"))
            parts.append(o)
    # Warm stern captain cabin (+Y)
    block((0, 3.15, 2.08), (2.25, 2.15, 1.38), TIMBER_WARM, 0.03)
    block((0, 3.15, 2.86), (2.48, 2.38, 0.24), SNOW_TOP, 0.05)
    warm_window((0, 2.06, 2.18), 0.92, 0.56, yaw=0.0, lit=True)
    lantern_lamp(0.0, 4.45, 2.85, 0.32)
    # Tall main mast + yardarm + bellied Nordic frost-blue & cream striped sail
    cyl(1.25, 7.65, 0.20, 0.11, TIMBER_DARK, 8, 0.0, -0.45)
    stick((-2.55, -0.45, 6.15), (2.55, -0.45, 6.15), 0.095, TIMBER_DARK, 7)
    stick((-2.15, -0.45, 2.65), (2.15, -0.45, 2.65), 0.075, TIMBER_DARK, 7)
    # 5 vertical sail stripes bulging forward (-Y)
    for i in range(5):
        sx = -1.8 + i * 0.90
        col = SLATE_MID if i % 2 == 0 else SAIL_CREAM
        block((sx, -0.82, 4.42), (0.86, 0.16, 3.35), col, 0.02, pitch=0.14)
    # Masthead pennant
    block((0, 0.35, 7.35), (0.10, 1.35, 0.42), BANNER_RED, 0.01)


# ==============================================================================
# 11. FROST SHRINE — Nordic Runestone Save Obelisk (Điểm Lưu Đồng Tuyết)
# ==============================================================================
def frost_shrine():
    # Two-tier octagonal granite plinth extending -0.6m below ground
    cyl(-0.6, 0.36, 1.25, 1.12, STONE_DARK, 8)
    cyl(0.32, 0.68, 0.92, 0.82, STONE_MID, 8)
    cyl(0.64, 0.78, 0.85, 0.78, SNOW_TOP, 8, jit=0.02)
    # Twin carved Nordic stone horns cradling a glowing glacial crystal core
    for side in (-1, 1):
        block((side * 0.46, 0, 1.62), (0.34, 0.42, 1.85), STONE_LITE, 0.03, pitch=0.0, yaw=0.0)
        stick((side * 0.46, 0, 2.45), (side * 0.18, 0, 2.95), 0.15, STONE_MID, 6)
    # Brass runic halo ring + glowing cyan glacial diamond crystal
    add(harbor.ring(1.92, 0.52, 0.055, "Halo", BRASS, 18, 6))
    o = parts[-1]
    o.data.transform(Matrix.Translation((0, 0, 1.92)) @ Matrix.Rotation(pi / 2, 4, "X") @ Matrix.Translation((0, 0, -1.92)))
    crystal_shard((0, 0, 1.35), (0, 0, 2.45), 0.28, ICE_MID, ICE_BRIGHT, WARM_CORE, sides=6)
    # Corner frost crystals on plinth
    for a in (0.7, -2.3):
        crystal_shard((cos(a) * 0.82, sin(a) * 0.82, 0.3), (cos(a) * 1.05, sin(a) * 1.05, 1.15), 0.18)


# ==============================================================================
# 12. FROST SIGNPOST — Snow-Capped Nordic Waypost
# ==============================================================================
def frost_signpost():
    # Stone cairn base
    for i in range(5):
        a = tau * i / 5.0
        blob((cos(a) * 0.34, sin(a) * 0.34, 0.18), (0.28, 0.26, 0.24), STONE_MID, sub=1, n_amp=0.12)
    snow_drift_mound((0, 0, 0.12), 0.56, 0.52, 0.22)
    # Timber post & carved snow-capped sign board
    block((0, 0, 1.25), (0.22, 0.22, 2.75), TIMBER_DARK, 0.02)
    block((0, 0, 2.68), (0.34, 0.34, 0.18), SNOW_TOP, 0.04)
    block((0.10, -0.14, 1.98), (1.72, 0.14, 0.66), TIMBER_WARM, 0.02)
    block((0.10, -0.14, 2.36), (1.78, 0.20, 0.14), SNOW_TOP, 0.04, jit=0.02)
    # Warm mini way-lantern hanging off left arm
    block((-0.45, 0, 2.28), (0.78, 0.12, 0.12), TIMBER_DARK, 0.015)
    lantern_lamp(-0.76, 0, 1.88, 0.25)
    icicles_along((-0.65, -0.18, 1.65), (0.85, -0.18, 1.65), 4, 0.16, 0.34)


# ==============================================================================
# PREVIEW & EXPORT PIPELINE
# ==============================================================================
def preview(name):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_shadows = True
    sc.render.resolution_x = 960
    sc.render.resolution_y = 720
    if sc.world is None:
        sc.world = bpy.data.worlds.new("W")
    sc.world.use_nodes = False
    sc.world.color = (0.76, 0.84, 0.92)
    eye = Vector((14, -18, 11)) * (3.0 if name == "contact_sheet" else 1.0)
    bpy.ops.object.camera_add(location=eye)
    cam = bpy.context.active_object
    cam.data.type = "ORTHO"
    cam.data.clip_end = 300
    cam.rotation_euler = (-eye).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    pts = [inv @ (o.matrix_world @ Vector(c)) for o in bpy.data.objects if o.type == "MESH" for c in o.bound_box]
    bounds = [(min(p[i] for p in pts), max(p[i] for p in pts)) for i in (0, 1)]
    w, h = [b - a for a, b in bounds]
    cam.data.ortho_scale = max(w, h) * 1.15
    cam.location += cam.rotation_euler.to_matrix() @ Vector([(bounds[0][0] + bounds[0][1]) * 0.5, (bounds[1][0] + bounds[1][1]) * 0.5, 0.0])
    if name == "contact_sheet":
        sc.render.resolution_x = 2400
        sc.render.resolution_y = max(1200, round(2400 * h / max(w, 1.0)))
        cam.data.ortho_scale = w * 1.08
    kit.box((0, 0, -0.06), (220, 220, 0.12), "Ground", C("B8CCE0"))
    sc.render.filepath = str(audit / (name + ".png"))
    bpy.ops.render.render(write_still=True)


def build(fn):
    name = fn.__name__
    kit.reset()
    parts.clear()
    rng.seed(name)
    fn()
    mat = bpy.data.materials.new("Snowfield")
    if mat.node_tree is None:
        mat.use_nodes = True
    tree = mat.node_tree
    col = tree.nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    shader = tree.nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.86
    tree.links.new(col.outputs["Color"], shader.inputs["Base Color"])
    for o in parts:
        o.data.materials.append(mat)
    parts[0].name = name
    kit.finish(parts, (out / (name + ".glb")).as_posix(), 0.45, 0.0, weather=frost_weather)


def gallery():
    kit.reset()
    layout = [
        ("yeti_den_arch", -16, 9), ("ice_wall", -1, 9), ("ice_tower", 12, 9), ("frost_chapel", 21, 9),
        ("nordic_cottage_a", -16, -5), ("nordic_cottage_b", -8, -5), ("ruined_cottage", 0, -5),
        ("frost_pier", 9, -5), ("icebreaker_ship", 19, -5),
        ("ice_spire", -6, -15), ("frost_shrine", 1, -15), ("frost_signpost", 7, -15),
    ]
    ang = atan2(14, 18)
    for name, x, y in layout:
        p_file = out / (name + ".glb")
        if not p_file.exists():
            continue
        bpy.ops.import_scene.gltf(filepath=str(p_file))
        for obj in bpy.context.selected_objects:
            if obj.type == "MESH":
                obj.location = Vector((x * cos(ang) - y * sin(ang), x * sin(ang) + y * cos(ang), 0.0))
    # 1.7m red human scale marker
    kit.box((-11, -15, 0.85), (0.52, 0.44, 1.7), "Scale", C("D64935"))
    preview("contact_sheet")


ASSETS = [
    nordic_cottage_a, nordic_cottage_b, ruined_cottage, frost_chapel,
    ice_tower, ice_wall, yeti_den_arch, ice_spire,
    frost_pier, icebreaker_ship, frost_shrine, frost_signpost,
]
out.mkdir(parents=True, exist_ok=True)
audit.mkdir(parents=True, exist_ok=True)
names = sys.argv[sys.argv.index("--") + 2:]
for fn in ASSETS:
    if not names or fn.__name__ in names:
        build(fn)

if not names or "contact_sheet" in names:
    gallery()
