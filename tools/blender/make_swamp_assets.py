"""Original R3 Ink-Mist Swamp ("Đầm Lầy Sương Mực") stylized environment assets.

blender -b --factory-startup --python tools/blender/make_swamp_assets.py -- assets/custom/environment/swamp [names...]

Conventions:
- Metres, real scale (player ~ 1.7 m, storey ~ 3 m, door ~ 1.2 x 2.2 m).
- Origin = footprint centre at ground (z = 0); front faces Blender -Y (= Godot +Z).
- Foundations / pilings extend >= 0.4 m below z = 0 (deeper for stilt huts / pier / boardwalk).
- Single joined mesh, single vertex-color material ("Swamp" bound to "Col"), no external textures, Cycles AO baked.
- Budgets: <= 6k tris per building/prop, <= 9k tris for landmark (swamp_ink_temple).
"""
import json
import os
import struct
import sys
from contextlib import contextmanager
from math import atan2, ceil, cos, hypot, pi, sin, tau
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_harbor_assets as harbor  # noqa: E402
import make_river_assets as kit  # noqa: E402

out = Path(kit.out_dir).resolve()
audit = Path(os.environ.get("SWAMP_PREVIEWS", "C:/tmp/art-audit/b03_r3_swamp/previews"))
sheet_dir = Path(os.environ.get("SWAMP_AUDIT", "C:/tmp/art-audit/b03_r3_swamp"))
rng = kit.rng
rand = rng.uniform
C, mix, ramp = kit.srgb, kit.mix, kit.smooth01

# Swamp palette: desaturated olive/teal-greens, dark wet wood, pale bone stone, purple-ink accents.
WOOD_DARK = C("342A23")
WOOD_WET = C("47392E")
WOOD_MID = C("5B4A3B")
WOOD_DRIFT = C("6D6354")

THATCH_DARK = C("4E4934")
THATCH_MID = C("675E43")
THATCH_LIGHT = C("7C7152")

MOSS_DARK = C("374A32")
MOSS_MID = C("4E633D")
MOSS_LIGHT = C("667B4C")
TEAL_ALGAE = C("2D4742")

BONE_LIGHT = C("C8C2B0")
BONE_STONE = C("B0AA98")
BONE_DARK = C("8D887A")
SLATE_DARK = C("545654")
MORTAR = C("605E55")

INK_DEEP = C("3C2854")
INK_MID = C("5B3F78")
INK_BRIGHT = C("7A5A9E")
INK_GLOW = C("A582D4")

CLOTH_MUD = C("5E5648")
IRON = C("2E3338")
AMBER_GLOW = C("E6B966")
ROPE = C("948260")
PLASTER = C("9B9480")
SCALE_RED = C("CD4B35")

SIDES = (-1, 1)
parts = []
frame = Matrix.Identity(4)


@contextmanager
def local(x=0.0, y=0.0, z=0.0, yaw=0.0, roll=0.0, pitch=0.0):
    global frame
    old = frame
    frame = (
        old
        @ Matrix.Translation((x, y, z))
        @ Matrix.Rotation(yaw, 4, "Z")
        @ Matrix.Rotation(roll, 4, "Y")
        @ Matrix.Rotation(pitch, 4, "X")
    )
    try:
        yield
    finally:
        frame = old


def add(o, bevel=0.0, smooth_shade=False):
    o.data.transform(frame)
    if bevel > 0.0:
        kit.bevel_all([o], bevel, segments=1)
    elif smooth_shade:
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
    parts.append(o)
    return o


def block(x, y, z, w, d, h, c=WOOD_WET, b=0.0, pitch=0.0, yaw=0.0, jit=0.065):
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(kit.box((x, y, z), (w, d, h), "Block", col, pitch, yaw), b)


def beam(a, b_pt, w=0.14, c=WOOD_WET, depth=None, b=0.015):
    va, vb = Vector(a), Vector(b_pt)
    v = vb - va
    with local(*((va + vb) * 0.5), yaw=atan2(v.y, v.x), roll=-atan2(v.z, hypot(v.x, v.y))):
        return block(0, 0, 0, v.length + 0.02, depth or w, w, c, b)


def rod(a, b_pt, r, c, n=8):
    return add(harbor.rod(a, b_pt, r, "Rod", kit.jitter(c, 0.05), n), smooth_shade=True)


def cone(x, y, z0, z1, r0, r1, c, n=10, b=0.0, jit=0.05):
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(harbor.cyl(z0, z1, r0, r1, "Cyl", col, n, x, y), b, smooth_shade=(b == 0.0))


def torus(z, major, minor, c, n=14, mn=5, x=0.0, y=0.0):
    return add(harbor.ring(z, major, minor, "Ring", kit.jitter(c, 0.04), n, mn, x, y), smooth_shade=True)


def ball(x, y, z, rx, ry, rz, c, subdiv=1, nse=0.07):
    return add(kit.blob((x, y, z), (rx, ry, rz), "Blob", kit.jitter(c, 0.06), subdiv=subdiv, noise=nse), smooth_shade=True)


def mesh_obj(points, faces, c, b=0.0, jit=0.06):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in points]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(kit.obj_from_bmesh(bm, "Mesh", col), b)


def panel(profile, y, d, c, b=0.0):
    n = len(profile)
    pts = [(x, j, z) for j in (y - d * 0.5, y + d * 0.5) for x, z in profile]
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))] + [
        (i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)
    ]
    return mesh_obj(pts, faces, c, b)


def rock_lump(x, y, z0, z1, sx, sy, c=BONE_DARK, n=7, inset=0.22):
    """Stylized faceted rock / rubble chunk."""
    h = z1 - z0
    phase = rand(0, tau)
    angs = [phase + tau * i / n + rand(-0.2, 0.2) for i in range(n)]
    rads = [rand(0.82, 1.04) for _ in range(n)]
    pts = []
    for t, k in ((0.0, 1.0), (0.48, 1.05), (1.0, 1.0 - inset)):
        for a, r in zip(angs, rads):
            pts.append((
                x + sx * 0.5 * r * k * cos(a),
                y + sy * 0.5 * r * k * sin(a),
                z0 + h * t + (rand(-0.08, 0.08) * h if t > 0 else 0.0),
            ))
    bm = bmesh.new()
    verts = [bm.verts.new(p) for p in pts]
    res = bmesh.ops.convex_hull(bm, input=verts)
    junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
    if junk:
        bmesh.ops.delete(bm, geom=junk, context="VERTS")
    bmesh.ops.dissolve_limit(bm, angle_limit=0.14, verts=bm.verts[:], edges=bm.edges[:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(kit.obj_from_bmesh(bm, "Rock", kit.jitter(c, 0.08)), bevel=0.03)


def swamp_lantern(x, y, z, glow_color=AMBER_GLOW, scale=1.0):
    """Hexagonal iron swamp lantern hanging from (x, y, z) downwards."""
    s = scale
    cone(x, y, z - 0.10 * s, z, 0.05 * s, 0.05 * s, IRON, 6, jit=0.0)
    cone(x, y, z - 0.24 * s, z - 0.10 * s, 0.22 * s, 0.06 * s, IRON, 6, jit=0.0)
    # Glowing core (vertex-color only, protected from weathering)
    cone(x, y, z - 0.54 * s, z - 0.24 * s, 0.13 * s, 0.16 * s, glow_color, 6, jit=0.0)
    cone(x, y, z - 0.62 * s, z - 0.54 * s, 0.08 * s, 0.16 * s, IRON, 6, jit=0.0)
    # 3 iron cage ribs
    for k in range(3):
        a = tau * k / 3.0 + 0.3
        dx, dy = cos(a) * 0.155 * s, sin(a) * 0.155 * s
        rod((x + dx, y + dy, z - 0.24 * s), (x + dx * 0.85, y + dy * 0.85, z - 0.56 * s), 0.016 * s, IRON, 4)


def thatch_roof(length, span, eave, rise, wall_w=0.0, rows=5, sag=0.14):
    """Layered shaggy marsh-reed thatch gable roof with deep overhangs and mossy ridge."""
    r = span * 0.5
    l = length * 0.5
    peak = eave + rise
    if wall_w > 0.0:
        with local(yaw=pi * 0.5):
            panel([(-r + 0.32, eave - 0.08), (r - 0.32, eave - 0.08), (0.0, peak - 0.06)], 0.0, wall_w, PLASTER)
            for s in SIDES:
                block(0, s * (wall_w * 0.5 + 0.03), eave + 0.02, span - 0.65, 0.14, 0.15, WOOD_DARK, 0.015)
                block(0, s * (wall_w * 0.5 + 0.03), eave + rise * 0.44, 0.14, 0.14, rise * 0.84, WOOD_DARK, 0.015)
    # Under-roof dark timber soffit & bargeboards
    for s in SIDES:
        ang = -s * atan2(rise, r)
        block(0, s * r * 0.5, eave + rise * 0.5 - 0.05, length - 0.08, hypot(r, rise) + 0.06, 0.13, WOOD_DARK, pitch=ang)
        for t in SIDES:
            block(t * (l - 0.04), s * r * 0.5, eave + rise * 0.5 - 0.02, 0.12, hypot(r, rise) + 0.26, 0.20, WOOD_WET, 0.016, pitch=ang)
        # Shaggy stepped reed bundles
        for j in range(rows):
            f0 = (j - 0.12) / rows
            f1 = (j + 1.06) / rows
            count = max(4, round(length / 0.68))
            cuts = [-l - 0.12] + [
                -l + (i - 0.35 * (j % 2)) * length / count + rand(-0.06, 0.06)
                for i in range(1, count + (j % 2))
            ] + [l + 0.12]
            for u, v in zip(cuts, cuts[1:]):
                if v - u < 0.18:
                    continue
                drop = rand(0.0, 0.05)
                base_col = THATCH_DARK if j == 0 else (THATCH_MID if j < rows - 1 else THATCH_LIGHT)
                if rng.random() < 0.24:
                    base_col = mix(base_col, MOSS_MID, 0.48)
                pts = []
                for f, dz, lip in ((f0, 0.03 - drop, 0.06), (f0, 0.22 - drop, 0.02), (f1, 0.15, 0.0)):
                    for x in (u + 0.012, v - 0.012):
                        sway = -sag * (1.0 - (x / l) ** 2) * (0.4 + 0.6 * f)
                        pts.append((
                            x,
                            s * (r * (1.0 - f) + lip),
                            eave + rise * f + dz + sway + rand(-0.015, 0.015),
                        ))
                faces = [(0, 1, 3, 2), (2, 3, 5, 4), (0, 2, 4), (1, 3, 5)]
                if s < 0:
                    faces = [tuple(reversed(f)) for f in faces]
                o = mesh_obj(pts, faces, base_col, jit=0.14)
                if o.data.polygons[1].normal.z < 0:
                    o.data.flip_normals()
    # Thick mossy thatch ridge cap + crossed wooden ridge poles at gables
    n_cap = max(4, round(length / 0.85))
    for k in range(n_cap):
        x0 = -l - 0.14 + (length + 0.28) * k / n_cap
        x1 = -l - 0.14 + (length + 0.28) * (k + 1) / n_cap
        xm = (x0 + x1) * 0.5
        sway = -sag * (1.0 - min(1.0, (xm / l) ** 2))
        col = mix(THATCH_DARK, MOSS_MID, 0.35 + 0.25 * (k % 2))
        block(xm, 0.0, peak + 0.14 + sway, x1 - x0 + 0.04, 0.44, 0.26, col, 0.05)
    # Crossed ridge finial poles at both gable ends
    for t in SIDES:
        gx = t * (l + 0.02)
        for s in SIDES:
            rod((gx, -s * 0.38, peak - 0.15), (gx, s * 0.36, peak + 0.52), 0.055, WOOD_DARK, 6)
        rod((gx, -0.1, peak + 0.22), (gx, 0.1, peak + 0.22), 0.075, ROPE, 6)


def rustic_door(x, y, z, w=1.18, h=2.15, paint=WOOD_MID):
    """Crooked swamp timber door with iron hinges, lintel, and dark frame."""
    with local(x, y, z):
        block(0, -0.04, h * 0.5, w + 0.28, 0.22, h + 0.18, WOOD_DARK, 0.02)
        block(0, -0.09, h + 0.11, w + 0.48, 0.28, 0.16, WOOD_WET, 0.02)
        for i in range(4):
            px = ((i + 0.5) / 4.0 - 0.5) * w
            block(px, -0.15, h * 0.5, w / 4.0 - 0.02, 0.07, h - 0.04, paint, 0.012)
        for hz in (0.45, 1.55):
            block(-w * 0.24, -0.19, hz, w * 0.48, 0.04, 0.09, IRON)
        ball(w * 0.32, -0.22, 1.0, 0.06, 0.06, 0.06, IRON)


def rustic_window(x, y, z, yaw=0.0, w=0.86, h=0.96, glow=AMBER_GLOW):
    with local(x, y, z, yaw):
        block(0, -0.05, 0, w + 0.20, 0.18, h + 0.20, WOOD_DARK, 0.015)
        block(0, -0.13, 0, w - 0.04, 0.05, h - 0.04, glow, jit=0.0)
        block(0, -0.16, 0, 0.06, 0.05, h, WOOD_DARK)
        block(0, -0.16, 0.05, w, 0.05, 0.06, WOOD_DARK)
        block(0, -0.13, -h * 0.5 - 0.09, w + 0.34, 0.28, 0.11, WOOD_WET, 0.015)
        # Crooked wooden shutters
        for s in SIDES:
            with local(s * (w * 0.64 + 0.08), -0.12, 0.0, -s * 0.16):
                block(0, 0, 0, w * 0.34, 0.07, h + 0.04, WOOD_MID, 0.01)


def swamp_crate(x, y, z, s=0.62, yaw=0.0):
    with local(x, y, z + s * 0.5, yaw):
        block(0, 0, 0, s, s, s, WOOD_MID, 0.018)
        for dz in (-s * 0.32, s * 0.32):
            block(0, 0, dz, s + 0.04, s + 0.04, 0.08, WOOD_DARK, 0.01)


def ink_jar(x, y, z, h=0.52, r=0.19):
    cone(x, y, z, z + h * 0.32, r * 0.72, r, BONE_DARK, 8)
    cone(x, y, z + h * 0.32, z + h * 0.78, r, r * 0.55, BONE_STONE, 8)
    cone(x, y, z + h * 0.78, z + h, r * 0.62, r * 0.68, INK_MID, 8)


def weather_swamp(p, n, c):
    """Heavy swamp dampness, bottom mud/algae gradient, and upward-facing olive moss."""
    r, g, b = c
    # Protect bright lantern / rune glow vertices from mud & moss darkening.
    is_amber_glow = r > 0.62 and g > 0.36 and b < 0.22
    is_ink_glow = b > 0.42 and r > 0.26 and b > g * 1.45
    if is_amber_glow or is_ink_glow:
        return c

    n1 = noise.noise(p * 1.35)
    n2 = noise.noise(p * 3.9 + Vector((4.2, 1.7, 2.9)))
    k = 1.0 + 0.11 * n1 + 0.05 * n2
    c = [min(1.0, max(0.0, v * k)) for v in c]

    # Heavy bottom dampness + dark mud stain near & below grade (z < 1.05 m).
    wet = ramp(1.15, -0.15, p.z) * (0.76 + 0.24 * n1)
    c = mix(c, [c[i] * 0.46 + TEAL_ALGAE[i] * 0.26 for i in range(3)], wet * 0.72)

    # Green-teal algae band right around water/mud line (z ~ -0.35..0.35).
    band = 1.0 - ramp(0.0, 0.45, abs(p.z - 0.08))
    c = mix(c, MOSS_DARK, band * 0.46 * (0.65 + 0.35 * n2))

    # Upward-facing moss patches on stone, thatch, and roofs.
    if n.z > 0.28:
        m = ramp(0.02, 0.44, noise.noise(p * 1.55 + Vector((9.0, 3.0, 5.0))))
        m *= ramp(0.28, 0.82, n.z)
        moss_col = mix(MOSS_DARK, MOSS_LIGHT, 0.5 + 0.5 * n2)
        c = mix(c, moss_col, m * 0.52)

    return [min(1.0, max(0.0, v)) for v in c]


# ==========================================================================
# 1. SWAMP STILT HUT A (Main elevated swamp refuge hut)
# ==========================================================================
def swamp_stilt_hut_a():
    deck_z = 1.05
    w, d, wall_h = 4.2, 3.6, 2.65
    # Deep pilings & cross-braces extending down to -1.5 m
    pxs = (-2.1, 0.0, 2.1)
    pys = (-2.45, -1.55, 0.25, 1.75)
    for px in pxs:
        for py in pys:
            # Middle front piling stops beneath deck so entry stairs & doorway are completely unobstructed!
            top = deck_z + (0.95 if (py < -2.0 and px != 0.0) else -0.05)
            cone(px + rand(-0.04, 0.04), py + rand(-0.04, 0.04), -1.5, top, 0.15, 0.13, WOOD_DARK, 8)
    # Cross-bracing under deck
    for py in (-2.45, -1.55, 1.75):
        rod((-2.05, py, -0.35), (0.0, py, deck_z - 0.15), 0.055, WOOD_DARK, 6)
        rod((2.05, py, -0.35), (0.0, py, deck_z - 0.15), 0.055, WOOD_DARK, 6)
    for px in (-2.1, 2.1):
        rod((px, -2.4, -0.25), (px, -1.55, deck_z - 0.15), 0.055, WOOD_DARK, 6)
        rod((px, 1.7, -0.25), (px, 0.25, deck_z - 0.15), 0.055, WOOD_DARK, 6)
    # Timber joists & irregular plank veranda deck
    for py in (-2.4, -1.55, 0.2, 1.7):
        block(0, py, deck_z - 0.12, 4.65, 0.18, 0.20, WOOD_DARK, 0.015)
    n_planks = 14
    for i in range(n_planks):
        py = -2.55 + (4.55 / n_planks) * (i + 0.5)
        block(rand(-0.05, 0.05), py, deck_z + 0.02 + rand(-0.01, 0.01),
              4.7 + rand(-0.1, 0.08), 4.55 / n_planks - 0.03, 0.10, WOOD_WET, 0.015, yaw=rand(-0.012, 0.012))
    # Front veranda railing (leaving central doorway gap for steps)
    for sx in SIDES:
        beam((sx * 2.1, -2.45, deck_z + 0.85), (sx * 0.78, -2.45, deck_z + 0.85), 0.10, WOOD_MID)
        beam((sx * 2.1, -2.45, deck_z + 0.45), (sx * 0.78, -2.45, deck_z + 0.45), 0.07, WOOD_WET)
        cone(sx * 0.78, -2.45, deck_z, deck_z + 0.96, 0.09, 0.08, WOOD_DARK, 8)
        # Side railings
        beam((sx * 2.1, -2.45, deck_z + 0.85), (sx * 2.1, -1.55, deck_z + 0.85), 0.10, WOOD_MID)
    # Wooden entry stairs down from veranda (-Y front)
    for k in range(4):
        sz = deck_z - 0.22 * (k + 1)
        sy = -2.68 - 0.34 * k
        block(0, sy, sz, 1.48, 0.30, 0.09, WOOD_MID, 0.015)
    for sx in SIDES:
        beam((sx * 0.68, -2.55, deck_z - 0.08), (sx * 0.68, -3.85, -0.15), 0.12, WOOD_DARK)
    # Cabin body (slightly offset back so front veranda is ~1.1 m deep)
    cy = 0.2
    block(0, cy, deck_z + wall_h * 0.5, w, d, wall_h, PLASTER, 0.03)
    # Timber corner posts, wall belt beams & diagonal half-timbering
    for sx in SIDES:
        for sy in SIDES:
            block(sx * w * 0.5, cy + sy * d * 0.5, deck_z + wall_h * 0.5, 0.22, 0.22, wall_h + 0.06, WOOD_DARK, 0.02)
    block(0, cy, deck_z + 0.32, w + 0.16, d + 0.16, 0.58, WOOD_WET, 0.02)  # wainscot skirt
    block(0, cy, deck_z + wall_h - 0.10, w + 0.22, d + 0.22, 0.20, WOOD_DARK, 0.02)
    for sx in SIDES:
        beam((sx * (w * 0.5 + 0.05), cy - d * 0.45, deck_z + 0.6), (sx * (w * 0.5 + 0.05), cy + d * 0.45, deck_z + wall_h - 0.18), 0.11, WOOD_WET)
    # Door, windows, front porch roof canopy + main shaggy thatch roof
    rustic_door(0.0, cy - d * 0.5, deck_z + 0.06, 1.15, 2.08, WOOD_MID)
    rustic_window(-1.35, cy - d * 0.5, deck_z + 1.42, 0.0, 0.72, 0.82)
    rustic_window(w * 0.5, cy, deck_z + 1.45, pi * 0.5, 0.82, 0.86)
    rustic_window(-w * 0.5, cy, deck_z + 1.45, -pi * 0.5, 0.82, 0.86)
    # Porch roof posts + overhang
    for sx in SIDES:
        cone(sx * 2.08, -2.42, deck_z + 0.85, deck_z + wall_h - 0.15, 0.09, 0.08, WOOD_DARK, 8)
    with local(0.0, -0.25, 0.0):
        thatch_roof(w + 1.35, d + 2.35, deck_z + wall_h - 0.12, 2.05, wall_w=w - 0.08, rows=5, sag=0.14)
    # Chimney pipe (crooked clay/stone flue on back-right roof)
    cone(1.25, 1.15, deck_z + wall_h + 0.4, deck_z + wall_h + 2.15, 0.28, 0.22, BONE_DARK, 8)
    cone(1.25, 1.15, deck_z + wall_h + 2.10, deck_z + wall_h + 2.30, 0.34, 0.30, BONE_STONE, 8)
    # Storytelling props: hanging lantern by entry, ink jars, woven basket/crate on veranda
    beam((2.08, -2.42, deck_z + 2.30), (2.48, -2.65, deck_z + 2.42), 0.07, WOOD_DARK)
    swamp_lantern(2.46, -2.64, deck_z + 2.38, AMBER_GLOW, 0.95)
    swamp_crate(-1.55, -2.0, deck_z + 0.06, 0.52, 0.22)
    ink_jar(1.48, -2.02, deck_z + 0.06, 0.50, 0.18)
    ink_jar(1.12, -2.14, deck_z + 0.06, 0.38, 0.15)
    # Hanging purple herb bundles on porch eave
    for hx in (-1.3, -0.95, 1.35):
        ball(hx, -2.35, deck_z + 2.02, 0.12, 0.10, 0.24, INK_MID)
    return (0.0, -3.9)


# ==========================================================================
# 2. SWAMP STILT HUT B (Ferryman's / Trader's compact elevated shack + awning)
# ==========================================================================
def swamp_stilt_hut_b():
    deck_z = 0.85
    w, d, wall_h = 3.5, 3.0, 2.45
    # Pilings down to -1.6 m (works on water edges and uneven banks)
    for px in (-1.85, 0.0, 1.85):
        for py in (-2.25, -1.15, 1.45):
            # Only outer front posts rise to support awning; middle piling stops beneath deck!
            top = deck_z + (2.25 if (py < -2.0 and px != 0.0) else -0.05)
            cone(px + rand(-0.04, 0.04), py + rand(-0.04, 0.04), -1.6, top, 0.14, 0.12, WOOD_DARK, 8)
    for py in (-2.25, 1.45):
        rod((-1.8, py, -0.45), (0.0, py, deck_z - 0.14), 0.05, WOOD_DARK, 6)
        rod((1.8, py, -0.45), (0.0, py, deck_z - 0.14), 0.05, WOOD_DARK, 6)
    # Deck joists & planks
    for py in (-2.2, -1.1, 0.2, 1.4):
        block(0, py, deck_z - 0.11, 4.1, 0.16, 0.18, WOOD_DARK, 0.012)
    for i in range(12):
        py = -2.35 + (4.05 / 12.0) * (i + 0.5)
        block(rand(-0.04, 0.04), py, deck_z + 0.02 + rand(-0.01, 0.01),
              4.15 + rand(-0.08, 0.08), 4.05 / 12.0 - 0.03, 0.09, WOOD_WET, 0.012)
    # Steps on front-left
    for k in range(3):
        block(-0.55, -2.48 - 0.34 * k, deck_z - 0.24 * (k + 1), 1.25, 0.28, 0.09, WOOD_MID, 0.012)
    for sx in (-1.15, 0.05):
        beam((sx, -2.35, deck_z - 0.05), (sx, -3.35, -0.15), 0.10, WOOD_DARK)
    # Cabin (dark timber plank walls instead of plaster for visual variety)
    cy = 0.22
    block(0, cy, deck_z + wall_h * 0.5, w, d, wall_h, WOOD_WET, 0.03)
    for sx in SIDES:
        for sy in SIDES:
            block(sx * w * 0.5, cy + sy * d * 0.5, deck_z + wall_h * 0.5, 0.20, 0.20, wall_h + 0.06, WOOD_DARK, 0.02)
    # Horizontal weatherboard battens
    for j in range(5):
        bz = deck_z + 0.35 + j * 0.44
        block(0, cy, bz, w + 0.09, d + 0.09, 0.08, WOOD_MID, 0.01)
    rustic_door(-0.55, cy - d * 0.5, deck_z + 0.05, 1.12, 2.02, WOOD_DARK)
    rustic_window(0.88, cy - d * 0.5, deck_z + 1.32, 0.0, 0.80, 0.78)
    rustic_window(w * 0.5, cy, deck_z + 1.32, pi * 0.5, 0.78, 0.78)
    # Main thatch roof + front ink-dyed cloth awning over counter
    with local(0.0, 0.15, 0.0):
        thatch_roof(w + 1.1, d + 1.45, deck_z + wall_h - 0.12, 1.75, wall_w=w - 0.1, rows=4, sag=0.11)
    # Front lean-to canopy cloth (dyed deep muted purple-ink!)
    beam((-1.85, -2.25, deck_z + 2.15), (1.85, -2.25, deck_z + 2.15), 0.10, WOOD_DARK)
    for i in range(6):
        u0 = -1.85 + 3.7 * i / 6.0
        u1 = -1.85 + 3.7 * (i + 1) / 6.0
        col = INK_MID if i % 2 == 0 else CLOTH_MUD
        pts = [
            (u0, -2.35, deck_z + 2.02 + rand(-0.02, 0.02)),
            (u1, -2.35, deck_z + 2.02 + rand(-0.02, 0.02)),
            (u1, -1.25, deck_z + 2.48),
            (u0, -1.25, deck_z + 2.48),
            (u0, -2.35, deck_z + 1.94),
            (u1, -2.35, deck_z + 1.94),
            (u1, -1.25, deck_z + 2.40),
            (u0, -1.25, deck_z + 2.40),
        ]
        mesh_obj(pts, [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (2, 6, 7, 3), (0, 3, 7, 4), (1, 5, 6, 2)], col)
    # Trader/Ferryman counter, crates, coiled rope, oar leaning on post, lantern
    block(1.05, -1.82, deck_z + 0.50, 1.25, 0.52, 0.88, WOOD_MID, 0.02)
    block(1.05, -1.82, deck_z + 0.96, 1.38, 0.62, 0.09, WOOD_DRIFT, 0.015)
    ink_jar(0.72, -1.80, deck_z + 1.0, 0.36, 0.13)
    ink_jar(1.22, -1.78, deck_z + 1.0, 0.44, 0.15)
    swamp_crate(1.52, -1.95, deck_z + 0.05, 0.48, -0.18)
    for k in range(3):
        torus(deck_z + 0.08 + k * 0.06, 0.22 - k * 0.01, 0.035, ROPE, 12, 4, x=-1.45, y=-1.85)
    # Wooden ferry oar leaning against right front post
    rod((1.72, -2.28, deck_z + 0.05), (1.95, -2.05, deck_z + 2.15), 0.035, WOOD_DRIFT, 6)
    block(1.98, -2.02, deck_z + 2.22, 0.22, 0.04, 0.58, WOOD_MID, 0.01, pitch=-0.12)
    swamp_lantern(-1.85, -2.55, deck_z + 2.20, AMBER_GLOW, 0.9)
    beam((-1.85, -2.25, deck_z + 2.22), (-1.85, -2.56, deck_z + 2.22), 0.07, WOOD_DARK)
    return (-0.55, -3.4)


# ==========================================================================
# 3. SWAMP FERRY PIER (Walkable landing dock extending into marsh channel)
# ==========================================================================
def swamp_ferry_pier():
    """Origin at footprint centre, deck top at z = 0, runs along Y (-Y shore to +Y water)."""
    L, W = 6.6, 3.0
    # Longitudinal timber stringers
    for sx in (-1.15, 0.0, 1.15):
        block(sx, 0.0, -0.18, 0.18, L, 0.22, WOOD_DARK, 0.015)
    for sx in SIDES:
        block(sx * (W * 0.5 + 0.03), 0.0, -0.14, 0.08, L + 0.06, 0.20, WOOD_WET, 0.012)
    # Irregular weathered deck planks
    n_planks = 21
    step = L / n_planks
    for i in range(n_planks):
        py = -L * 0.5 + (i + 0.5) * step
        block(rand(-0.05, 0.05), py, -0.04 + rand(-0.01, 0.01),
              W + rand(-0.10, 0.06), step - 0.035, 0.09, WOOD_WET, 0.014, yaw=rand(-0.014, 0.014))
    # Deep mossy round pilings + cross-braces + mooring bollards
    pile_ys = (-2.95, -0.95, 1.05, 3.0)
    for idx, py in enumerate(pile_ys):
        for sx in SIDES:
            px = sx * (W * 0.5 + 0.08)
            h_top = 0.72 if idx in (0, 3) else 0.52
            if idx == 3 and sx == 1:
                h_top = 2.45  # Tall lantern post on far water corner
            cone(px, py, -2.1, h_top, 0.16, 0.14, WOOD_DARK, 9)
            if h_top < 1.2:
                for k in range(3):
                    torus(0.16 + k * 0.075, 0.165, 0.032, ROPE, 12, 4, x=px, y=py)
        rod((-W * 0.5, py, -0.35), (W * 0.5, py, -1.55), 0.055, WOOD_DARK, 6)
        rod((W * 0.5, py, -0.35), (-W * 0.5, py, -1.55), 0.055, WOOD_DARK, 6)
    # Sagging rope railings on left & right sides (first two spans)
    for sx in SIDES:
        px = sx * (W * 0.5 + 0.08)
        for ya, yb in zip(pile_ys[:2], pile_ys[1:3]):
            for k in range(6):
                t0, t1 = k / 6.0, (k + 1) / 6.0
                p0 = (px, ya + (yb - ya) * t0, 0.52 - 0.15 * sin(pi * t0))
                p1 = (px, ya + (yb - ya) * t1, 0.52 - 0.15 * sin(pi * t1))
                rod(p0, p1, 0.03, ROPE, 5)
    # Lantern bracket & swamp lantern at water end (+Y)
    lx = W * 0.5 + 0.08
    beam((lx, 3.0, 2.35), (lx - 0.65, 3.0, 2.42), 0.08, WOOD_DARK)
    beam((lx, 3.0, 1.95), (lx - 0.35, 3.0, 2.38), 0.06, WOOD_WET)
    swamp_lantern(lx - 0.60, 3.0, 2.38, AMBER_GLOW, 1.05)
    # Dockside crates, ink jug & coiled rope on corner (leaving wide central walkway clear)
    swamp_crate(-1.05, 2.25, 0.0, 0.56, 0.18)
    ink_jar(-1.12, 1.55, 0.0, 0.45, 0.16)
    for k in range(4):
        torus(0.05 + k * 0.06, 0.26 - k * 0.015, 0.038, ROPE, 12, 4, x=1.02, y=2.22)
    return None


# ==========================================================================
# 4. SWAMP CULTIST TENT (Dyed ink-purple cloth over bent gnarled poles)
# ==========================================================================
def swamp_cultist_tent():
    # Raised uneven wooden pallet/stone floor ring + deep skirt
    block(0, 0.1, -0.22, 3.7, 3.3, 0.52, WOOD_DARK, 0.03)
    for i in range(7):
        block(-1.5 + i * 0.5, 0.1, 0.06, 0.44, 3.05, 0.07, WOOD_WET, 0.01)
    # Bent gnarled tent poles curving up to a crooked ridge
    ridge_z = 2.85
    # Back & front arched A-frame poles (crossing at peak!)
    for py, lean_y in ((-1.35, -0.25), (0.05, 0.0), (1.45, 0.20)):
        for sx in SIDES:
            p0 = Vector((sx * 1.95, py, -0.45))
            p1 = Vector((sx * 1.35, py + lean_y * 0.4, 1.55))
            p2 = Vector((-sx * 0.35, py + lean_y, ridge_z + 0.55))
            rod(p0, p1, 0.085, WOOD_DARK, 7)
            rod(p1, p2, 0.072, WOOD_DARK, 7)
    # Crooked ridge pole extending past front gable
    rod((0.0, -1.95, ridge_z - 0.08), (0.0, 1.85, ridge_z - 0.22), 0.085, WOOD_WET, 7)
    # Draped dyed ink-purple cloth canopy (segmented curved tarp panels with scalloped hem)
    segs_y = 6
    segs_u = 4  # from ridge down to eave
    for sx in SIDES:
        grid = []
        for iy in range(segs_y + 1):
            ty = iy / segs_y
            y = -1.55 + 3.15 * ty
            rz = ridge_z - 0.06 - 0.16 * ty
            row = []
            for iu in range(segs_u + 1):
                tu = iu / segs_u
                # Bell-curve drape sagging gently inward
                x = sx * (0.06 + 1.88 * (tu ** 0.88))
                z = rz * (1.0 - tu) + 0.18 * tu - 0.22 * sin(pi * tu) * (1.0 - 0.2 * ty)
                if iu == segs_u:
                    z += 0.08 * sin(iy * 2.1)
                row.append(Vector((x, y, z)))
            grid.append(row)
        for iy in range(segs_y):
            # Vertical dyed cloth strips with subtle weathering gradient (no checkerboard!)
            strip_base = INK_MID if iy in (1, 3, 4) else (INK_BRIGHT if iy == 2 else INK_DEEP)
            if iy == 5:
                strip_base = mix(INK_MID, CLOTH_MUD, 0.30)
            for iu in range(segs_u):
                # Darker damp hem near bottom (iu == segs_u - 1), slightly faded sun-bleached top (iu == 0)
                col = mix(strip_base, INK_DEEP, 0.42 * (iu / max(1, segs_u - 1)))
                if iu == 1 and iy == 3:
                    col = mix(col, CLOTH_MUD, 0.35)  # stitched cloth patch
                p00, p10 = grid[iy][iu], grid[iy + 1][iu]
                p11, p01 = grid[iy + 1][iu + 1], grid[iy][iu + 1]
                # Give cloth a thin 0.06 m thickness so no back-face holes
                nrm = ((p10 - p00).cross(p01 - p00)).normalized()
                if nrm.x * sx < 0:
                    nrm = -nrm
                t = nrm * 0.05
                pts = [p00, p10, p11, p01, p00 - t, p10 - t, p11 - t, p01 - t]
                faces = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
                mesh_obj(pts, faces, col, jit=0.07)
    # Rear closed cloth flap
    panel([(-1.75, 0.15), (1.75, 0.15), (0.0, ridge_z - 0.25)], 1.52, 0.10, INK_DEEP)
    # Tied-back front entrance flaps
    for sx in SIDES:
        pts = [
            (0.0, -1.52, ridge_z - 0.15),
            (sx * 1.75, -1.52, 0.20),
            (sx * 1.30, -1.68, 1.05),
            (sx * 0.55, -1.58, 2.05),
        ]
        t = Vector((0, 0.06, 0))
        mesh_obj(pts + [Vector(p) + t for p in pts],
                 [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)],
                 INK_BRIGHT)
    # Interior dark backing shadow curtain
    panel([(-1.1, 0.12), (1.1, 0.12), (0.0, 2.05)], 0.55, 0.12, INK_DEEP)
    # Hanging pale-bone charm & mystic lantern from extended front ridge pole
    rod((0.0, -1.85, ridge_z - 0.08), (0.0, -1.85, ridge_z - 0.42), 0.022, ROPE, 5)
    swamp_lantern(0.0, -1.85, ridge_z - 0.38, INK_GLOW, 0.85)
    # Ritual brazier bowl & wooden ink-scroll crate beside tent entrance
    cone(-1.45, -1.82, 0.0, 0.52, 0.26, 0.34, BONE_DARK, 8)
    ball(-1.45, -1.82, 0.54, 0.24, 0.24, 0.14, INK_GLOW, subdiv=1, nse=0.12)
    swamp_crate(1.48, -1.78, 0.0, 0.52, -0.25)
    ink_jar(1.52, -1.75, 0.52, 0.38, 0.14)
    # Ground anchor pegs & guy ropes
    for sx in SIDES:
        for py in (-1.2, 0.8):
            rod((sx * 1.85, py, 0.35), (sx * 2.35, py, -0.15), 0.025, ROPE, 5)
            cone(sx * 2.38, py, -0.35, 0.18, 0.06, 0.04, WOOD_DARK, 6)
    return (0.0, -1.9)


# ==========================================================================
# 5. SWAMP RITUAL TOTEM (Cultist camp focal marker)
# ==========================================================================
def swamp_ritual_totem():
    # Mossy cairn stone base extending -0.5 m
    cone(0, 0, -0.55, 0.22, 0.85, 0.72, BONE_DARK, 8)
    for k in range(5):
        a = tau * k / 5.0 + 0.2
        rock_lump(cos(a) * 0.55, sin(a) * 0.55, -0.15, 0.38 + rand(-0.08, 0.12), 0.52, 0.46, BONE_STONE, 6)
    # Twisted central dark wood trunk
    rod((0, 0, -0.3), (0.08, -0.05, 1.55), 0.16, WOOD_DARK, 8)
    rod((0.08, -0.05, 1.48), (-0.06, 0.04, 3.15), 0.13, WOOD_DARK, 8)
    # Cross-bar antlers / branches
    rod((-1.05, 0.05, 2.32), (1.08, -0.06, 2.48), 0.075, WOOD_WET, 7)
    for sx in SIDES:
        rod((sx * 0.92, 0.0, 2.38), (sx * 1.25, -0.12, 2.95), 0.055, WOOD_DARK, 6)
    # Rope lashings at cross junction
    for dz in (-0.08, 0.0, 0.08):
        torus(2.38 + dz, 0.17, 0.04, ROPE, 10, 4, x=0.0, y=0.0)
    # Pale-bone carved horned ritual mask & glowing purple-ink third-eye crystal
    panel([(-0.34, 1.88), (0.34, 1.88), (0.46, 2.38), (0.28, 2.86), (-0.28, 2.86), (-0.46, 2.38)], -0.15, 0.16, BONE_LIGHT, 0.025)
    # Recessed dark eye sockets & brow ridge
    block(0.0, -0.22, 2.66, 0.62, 0.10, 0.12, BONE_STONE, 0.015)
    for sx in SIDES:
        ball(sx * 0.18, -0.22, 2.46, 0.09, 0.06, 0.08, INK_DEEP, subdiv=1, nse=0.02)
    # Glowing ink-crystal embedded in forehead
    cone(0.0, -0.24, 2.15, 2.52, 0.09, 0.02, INK_GLOW, 6, jit=0.0)
    cone(0.0, -0.24, 1.96, 2.15, 0.02, 0.09, INK_GLOW, 6, jit=0.0)
    # Smooth curved bone horns atop pole (3-segment arc each side)
    for sx in SIDES:
        pts_h = [
            Vector((sx * 0.10, 0.0, 2.98)),
            Vector((sx * 0.44, -0.05, 3.28)),
            Vector((sx * 0.56, -0.08, 3.68)),
            Vector((sx * 0.34, -0.10, 4.02)),
        ]
        rads_h = (0.07, 0.055, 0.04)
        for k in range(3):
            rod(pts_h[k], pts_h[k + 1], rads_h[k], BONE_STONE if k < 2 else BONE_LIGHT, 7)
    # Tattered angled ink-purple cloth banners hanging from crossbar
    for sx, h_len, tilt in ((-0.78, 1.18, 0.08), (0.80, 1.02, -0.09), (-0.44, 0.88, -0.05)):
        with local(sx, -0.05, 2.36 - h_len * 0.5, yaw=tilt * 2.0, roll=tilt):
            panel([(-0.11, -h_len * 0.5), (0.04, -h_len * 0.38), (0.12, -h_len * 0.52), (0.12, h_len * 0.5), (-0.12, h_len * 0.5)],
                  0.0, 0.045, INK_MID if sx < 0 else INK_BRIGHT)
    swamp_lantern(1.18, -0.12, 2.88, INK_GLOW, 0.78)
    return None


# ==========================================================================
# 6. SWAMP LANTERN POST (Replaces KayKit Halloween post_lantern)
# ==========================================================================
def swamp_lantern_post():
    # Deep root-flanged stone/wood footing (-0.5 m)
    cone(0, 0, -0.5, 0.25, 0.36, 0.24, BONE_DARK, 7)
    rock_lump(-0.22, -0.18, -0.2, 0.26, 0.42, 0.38, BONE_STONE, 6)
    rock_lump(0.24, 0.16, -0.2, 0.22, 0.36, 0.34, BONE_DARK, 6)
    # Slightly crooked gnarled timber post with mid-joint rope wrap
    rod((0.0, 0.0, -0.3), (-0.05, 0.04, 1.65), 0.115, WOOD_DARK, 8)
    rod((-0.05, 0.04, 1.58), (0.04, -0.04, 3.05), 0.105, WOOD_WET, 8)
    torus(1.62, 0.12, 0.032, ROPE, 10, 4, x=-0.05, y=0.04)
    # Cantilevered arm facing -Y (front) + diagonal strut + rope wrap
    rod((0.02, -0.02, 2.85), (0.02, -0.88, 2.98), 0.075, WOOD_DARK, 7)
    rod((-0.02, 0.02, 2.28), (0.02, -0.52, 2.90), 0.055, WOOD_WET, 6)
    for k in range(3):
        torus(2.74 + k * 0.06, 0.12, 0.028, ROPE, 10, 4, x=0.02, y=-0.02)
    # Hanging ink-cloth tassel + glowing warm-amber lantern
    block(0.02, -0.34, 2.52, 0.16, 0.04, 0.48, INK_MID, 0.008)
    swamp_lantern(0.02, -0.82, 2.94, AMBER_GLOW, 1.05)
    return None


# ==========================================================================
# 7. SWAMP INK TEMPLE (Landmark <= 9k tris, replaces Quaternius modular temple)
# ==========================================================================
def swamp_ink_temple():
    """Ruined ink-veined stone sanctuary; south (+Z Godot / -Y Blender) kept open for camera."""
    # Stepped cracked pale-bone stone dais (extends to z = -0.65 m)
    block(0, 0, -0.35, 8.6, 8.2, 0.85, BONE_DARK, 0.05)
    block(0, 0.25, 0.24, 7.2, 6.8, 0.44, BONE_STONE, 0.04)
    # Irregular flagstone paving slabs on dais
    for ix in range(-3, 4):
        for iy in range(-2, 4):
            if (ix, iy) in ((-3, -2), (3, -2), (3, 3)):
                continue
            block(ix * 1.02 + rand(-0.04, 0.04), iy * 1.02 - 0.2 + rand(-0.04, 0.04),
                  0.48 + rand(-0.02, 0.02), 0.94, 0.94, 0.12, BONE_LIGHT if (ix + iy) % 2 == 0 else BONE_STONE, 0.02)
    # Broad cracked entrance steps on front (-Y)
    for k in range(2):
        block(0, -3.55 - k * 0.58, 0.22 - k * 0.20, 3.6 + k * 0.5, 0.56, 0.28, BONE_STONE, 0.03)
    # 6 Carved stone columns (tall intact/broken north & west framing, low broken east/south so camera stays clear!)
    col_specs = [
        # (x, y, height, intact_cap, tilt_pitch)
        (-2.85, 2.65, 4.9, True, 0.02),
        (2.85, 2.65, 4.9, True, -0.02),
        (-2.95, -0.20, 4.1, False, 0.04),
        (2.95, -0.20, 2.55, False, -0.05),
        (-2.85, -2.65, 1.95, False, 0.06),
        (2.85, -2.65, 1.35, False, -0.04),
    ]
    for cx, cy, ch, has_cap, tilt in col_specs:
        # Column plinth & moulded base
        block(cx, cy, 0.72, 1.12, 1.12, 0.42, BONE_DARK, 0.03)
        cone(cx, cy, 0.92, 1.15, 0.52, 0.44, BONE_STONE, 10)
        # Stacked column drums with subtle weathering and purple-ink rune bands
        n_drums = max(1, int((ch - 1.15) / 0.88))
        dz_step = (ch - 1.15) / n_drums
        for d_idx in range(n_drums):
            z0 = 1.15 + d_idx * dz_step
            z1 = z0 + dz_step - 0.02
            off_x = rand(-0.025, 0.025) + tilt * (z0 - 1.0)
            off_y = rand(-0.025, 0.025)
            r_bot = 0.41 - 0.015 * d_idx
            r_top = 0.40 - 0.015 * d_idx
            cone(cx + off_x, cy + off_y, z0, z1, r_bot, r_top, BONE_STONE, 10)
            if d_idx == 1:
                torus((z0 + z1) * 0.5, r_bot + 0.025, 0.045, INK_MID, 12, 4, x=cx + off_x, y=cy + off_y)
        if has_cap:
            cone(cx, cy, ch, ch + 0.28, 0.40, 0.56, BONE_LIGHT, 10)
            block(cx, cy, ch + 0.40, 1.18, 1.18, 0.24, BONE_LIGHT, 0.03)
        else:
            # Jagged snapped top crown
            rock_lump(cx, cy, ch - 0.05, ch + 0.34, 0.72, 0.68, BONE_DARK, 6)
    # Rear ruined arch & fractured purple-veined stone voussoirs curving cleanly off back capitals (y = +2.65)
    arch_r = 2.65
    arch_zc = 4.95
    for side in SIDES:
        for k in range(5):
            ang = (0.14 + k * 0.22) if side > 0 else (pi - 0.14 - k * 0.22)
            ax = cos(ang) * arch_r
            az = arch_zc + sin(ang) * 1.65
            tilt_roll = (pi * 0.5 - ang)
            col = INK_MID if k == 2 else (BONE_LIGHT if k % 2 == 0 else BONE_STONE)
            with local(ax, 2.65, az, roll=tilt_roll):
                block(0, 0, 0, 0.62, 0.88, 0.58, col, 0.03)
    # Side lintel blocks atop back columns
    block(-2.72, 2.65, 5.46, 1.48, 0.96, 0.36, BONE_STONE, 0.035, yaw=0.03)
    block(2.72, 2.65, 5.46, 1.44, 0.96, 0.36, BONE_STONE, 0.035, yaw=-0.03)
    # Rear carved ink-veined stele wall behind the altar
    block(0, 2.85, 2.25, 3.3, 0.68, 3.65, BONE_DARK, 0.05)
    block(0, 2.56, 2.20, 2.55, 0.22, 2.90, BONE_STONE, 0.03)
    # Carved glowing purple-ink sigil ring & veins lying FLUSH on stele face (-Y)
    with local(0.0, 2.45, 2.58, pitch=pi * 0.5):
        torus(0.0, 0.52, 0.065, INK_GLOW, 16, 4)
    block(0, 2.45, 2.22, 0.16, 0.07, 2.15, INK_GLOW, jit=0.0)
    block(0, 2.45, 2.58, 1.42, 0.07, 0.14, INK_BRIGHT, jit=0.0)
    block(0, 2.45, 1.68, 0.96, 0.07, 0.14, INK_MID, jit=0.0)
    for sx in SIDES:
        block(sx * 0.88, 2.45, 2.12, 0.10, 0.06, 0.85, INK_MID, jit=0.0)
    # Central Ink Altar Basin (focal centrepiece on dais)
    block(0, 0.55, 0.85, 1.85, 1.35, 0.72, BONE_STONE, 0.04)
    block(0, 0.55, 1.30, 2.15, 1.58, 0.22, BONE_LIGHT, 0.03)
    # Glowing purple-ink basin pool recessed in top
    block(0, 0.55, 1.41, 1.48, 0.95, 0.08, INK_GLOW, jit=0.0)
    # Fallen column drums & rubble flanking east/west sides
    with local(3.55, 0.95, 0.42, yaw=0.55, roll=pi * 0.5):
        cone(0, 0, -0.55, 0.55, 0.39, 0.39, BONE_STONE, 10)
    with local(3.85, -1.25, 0.35, yaw=-0.35, roll=pi * 0.48):
        cone(0, 0, -0.45, 0.45, 0.38, 0.38, BONE_DARK, 10)
    for rx, ry, rs in ((-3.8, 1.6, 0.85), (-3.5, -1.6, 0.72), (3.6, 2.3, 0.80), (1.8, 3.3, 0.95), (-1.9, 3.2, 0.78)):
        rock_lump(rx, ry, -0.1, rs, rs * 1.25, rs * 1.05, BONE_DARK, 6)
    # Twin weathered stone urns + glowing purple-ink offerings flanking rear stele
    for sx in SIDES:
        ink_jar(sx * 1.65, 1.95, 0.52, 0.72, 0.28)
    return (0.0, -4.2)


# ==========================================================================
# 8. SWAMP MAUSOLEUM (Graveyard focal crypt)
# ==========================================================================
def swamp_mausoleum():
    w, d, h = 4.0, 4.4, 2.85
    # Deep stone plinth (-0.6 m) + broad cracked front threshold steps
    block(0, 0, -0.15, w + 0.55, d + 0.55, 1.05, BONE_DARK, 0.04)
    block(0, 0, 0.42, w + 0.72, d + 0.72, 0.18, BONE_STONE, 0.03)
    for k in range(2):
        block(0, -d * 0.5 - 0.48 - k * 0.46, 0.24 - k * 0.16, 2.15 + k * 0.35, 0.46, 0.26, BONE_STONE, 0.025)
    # Main crypt walls with corner pilasters & ashlar blocks
    block(0, 0, 0.48 + h * 0.5, w, d, h, BONE_STONE, 0.04)
    for sx in SIDES:
        for sy in SIDES:
            block(sx * (w * 0.5 + 0.05), sy * (d * 0.5 + 0.05), 0.48 + h * 0.5, 0.52, 0.52, h + 0.12, BONE_LIGHT, 0.03)
    # Ashlar relief courses on sides
    for sx in SIDES:
        for row in range(4):
            bz = 0.78 + row * 0.62
            for k in range(3):
                by = -1.35 + k * 1.35 + (0.28 if row % 2 else -0.2)
                block(sx * (w * 0.5 + 0.04), by, bz, 0.10, 1.12, 0.48, BONE_LIGHT if (row + k) % 2 else BONE_DARK, 0.02)
    # Cornice moulding
    block(0, 0, 0.48 + h + 0.08, w + 0.65, d + 0.65, 0.24, BONE_LIGHT, 0.035)
    # Pitched mossy stone-slab roof (ridge along Y so pediment faces -Y front!)
    eave = 0.48 + h + 0.18
    rise = 1.65
    span = w + 0.85
    r = span * 0.5
    # Front & rear triangular stone pediments + raking cornice trim
    for sy in SIDES:
        panel([(-w * 0.5, eave - 0.1), (w * 0.5, eave - 0.1), (0.0, eave + rise - 0.05)], sy * (d * 0.5 - 0.12), 0.32, BONE_STONE, 0.02)
    # Framed recessed ink-purple medallion on front pediment
    panel([(-0.42, eave + 0.58), (0.0, eave + 0.16), (0.42, eave + 0.58), (0.0, eave + 1.04)], -d * 0.5 - 0.04, 0.12, BONE_DARK, 0.015)
    panel([(-0.26, eave + 0.58), (0.0, eave + 0.30), (0.26, eave + 0.58), (0.0, eave + 0.88)], -d * 0.5 - 0.10, 0.08, INK_GLOW)
    # Stepped overlapping stone roof slabs on both slopes
    ang = atan2(rise, r)
    slope_len = hypot(r, rise)
    for sx in SIDES:
        for row in range(3):
            t0, t1 = row / 3.0, (row + 1.04) / 3.0
            tm = (t0 + t1) * 0.5
            for k in range(4):
                by = -d * 0.5 - 0.28 + (d + 0.56) * (k + 0.5) / 4.0
                col = BONE_DARK if row == 0 else BONE_STONE
                if (row + k) % 3 == 0:
                    col = mix(col, MOSS_MID, 0.45)
                with local(sx * r * (1.0 - tm), by, eave + rise * tm + 0.06, roll=sx * ang):
                    block(0, 0, 0, slope_len / 3.0 + 0.10, (d + 0.56) / 4.0 - 0.04, 0.18, col, 0.025)
    # Heavy stone ridge cap + carved finial cross/crest at front peak
    block(0, 0, eave + rise + 0.12, 0.55, d + 0.85, 0.28, BONE_LIGHT, 0.04)
    block(0, -d * 0.5 - 0.12, eave + rise + 0.62, 0.24, 0.22, 0.82, BONE_LIGHT, 0.025)
    block(0, -d * 0.5 - 0.12, eave + rise + 0.72, 0.66, 0.20, 0.20, BONE_LIGHT, 0.025)
    # Recessed arched crypt doorway with dark void + iron gate bars
    add(harbor.arch_panel((0, -d * 0.5 - 0.04, 1.52), 1.65, 2.25, 0.78, 0.24, 0.0, "DoorArch", BONE_LIGHT, 10), 0.025)
    add(harbor.arch_panel((0, -d * 0.5 - 0.14, 1.48), 1.24, 1.98, 0.60, 0.10, 0.0, "DoorVoid", INK_DEEP, 10))
    for bx in (-0.42, -0.21, 0.0, 0.21, 0.42):
        rod((bx, -d * 0.5 - 0.18, 0.52), (bx, -d * 0.5 - 0.18, 2.28 - abs(bx) * 0.55), 0.03, IRON, 6)
    for bz in (1.05, 1.65):
        block(0, -d * 0.5 - 0.18, bz, 1.22, 0.05, 0.06, IRON)
    # Flanking mossy stones & twin iron wall lanterns
    for sx in SIDES:
        rock_lump(sx * (w * 0.5 + 0.52), -d * 0.5 + 0.4, -0.2, 0.65, 0.82, 0.75, BONE_DARK, 6)
        beam((sx * 1.18, -d * 0.5 - 0.02, 2.45), (sx * 1.18, -d * 0.5 - 0.42, 2.45), 0.06, IRON)
        swamp_lantern(sx * 1.18, -d * 0.5 - 0.40, 2.42, INK_GLOW, 0.75)
    return (0.0, -d * 0.5 - 1.1)


# ==========================================================================
# 9. SWAMP CEMETERY GATE (Replaces CementeryPack arch_001)
# ==========================================================================
def swamp_cemetery_gate():
    span = 3.2
    for sx in SIDES:
        px = sx * span * 0.5
        # Stepped stone gate piers (-0.5 m footing)
        block(px, 0, -0.05, 1.05, 1.05, 1.10, BONE_DARK, 0.04)
        block(px, 0, 1.55, 0.78, 0.78, 2.35, BONE_STONE, 0.035)
        block(px, 0, 2.82, 0.98, 0.98, 0.24, BONE_LIGHT, 0.03)
        with local(px, 0, 0, yaw=pi * 0.25):
            cone(0, 0, 2.94, 3.55, 0.44, 0.05, BONE_LIGHT, 4, b=0.02)
        # Broken low wing walls + wrought-iron fence pickets
        block(px + sx * 1.15, 0.05, 0.25, 1.55, 0.48, 1.15, BONE_DARK, 0.04)
        block(px + sx * 1.15, 0.05, 0.88, 1.65, 0.56, 0.16, BONE_STONE, 0.03)
        for k in range(3):
            fx = px + sx * (0.68 + k * 0.44)
            rod((fx, 0.05, 0.92), (fx, 0.05, 1.65 + (0.12 if k == 1 else 0.0)), 0.032, IRON, 5)
        beam((px + sx * 0.52, 0.05, 1.48), (px + sx * 1.72, 0.05, 1.48), 0.045, IRON)
        # Hanging iron lanterns on inner pier faces
        beam((px - sx * 0.38, -0.22, 2.48), (px - sx * 0.72, -0.22, 2.48), 0.055, IRON)
        swamp_lantern(px - sx * 0.68, -0.22, 2.45, INK_GLOW, 0.78)
    # Wrought-iron arched crest overhead (clear 2.9 m headroom for player!)
    n_arc = 10
    for k in range(n_arc):
        t0, t1 = pi * k / n_arc, pi * (k + 1) / n_arc
        p0 = (cos(t0) * (span * 0.5), 0.0, 2.75 + sin(t0) * 1.15)
        p1 = (cos(t1) * (span * 0.5), 0.0, 2.75 + sin(t1) * 1.15)
        rod(p0, p1, 0.055, IRON, 6)
        p0b = (cos(t0) * (span * 0.5), 0.0, 2.95 + sin(t0) * 1.32)
        p1b = (cos(t1) * (span * 0.5), 0.0, 2.95 + sin(t1) * 1.32)
        rod(p0b, p1b, 0.04, IRON, 6)
        if k % 2 == 1:
            rod(p0, p0b, 0.03, IRON, 5)
    # Purple-ink diamond crest at arch apex
    panel([(-0.24, 4.18), (0.0, 3.85), (0.24, 4.18), (0.0, 4.62)], 0.0, 0.12, INK_GLOW)
    return None


# ==========================================================================
# 10. SWAMP GRAVESTONE A (Crooked arched headstone + kerbstone + ink sigil)
# ==========================================================================
def swamp_grave_a():
    # Sunken stone kerb & mossy earth mound
    block(0, 0.45, -0.18, 1.12, 1.55, 0.54, BONE_DARK, 0.035)
    ball(0, 0.48, 0.12, 0.44, 0.62, 0.16, MOSS_DARK, subdiv=1, nse=0.14)
    # Slightly crooked arched pale-bone headstone
    with local(0.0, -0.32, 0.0, yaw=0.08, roll=0.07):
        block(0, 0, -0.12, 0.96, 0.34, 0.56, BONE_DARK, 0.03)
        add(harbor.arch_panel((0, 0, 0.85), 0.82, 1.48, 0.38, 0.22, 0.0, "Headstone", BONE_STONE, 8), 0.025)
        block(0, -0.11, 0.88, 0.10, 0.04, 0.62, INK_MID, jit=0.0)
        block(0, -0.11, 1.02, 0.38, 0.04, 0.10, INK_MID, jit=0.0)
    rock_lump(0.52, -0.18, -0.12, 0.28, 0.38, 0.34, BONE_DARK, 5)
    return None


# ==========================================================================
# 11. SWAMP GRAVESTONE B (Cracked stepped obelisk marker + fallen slab)
# ==========================================================================
def swamp_grave_b():
    block(0, 0, -0.18, 1.15, 1.15, 0.62, BONE_DARK, 0.04)
    block(0, 0, 0.22, 0.88, 0.88, 0.26, BONE_STONE, 0.03)
    with local(0.0, 0.0, 0.32, yaw=pi * 0.25, roll=-0.06, pitch=0.04):
        cone(0, 0, 0.0, 1.38, 0.34, 0.20, BONE_LIGHT, 4, b=0.025)
        cone(0, 0, 1.38, 1.72, 0.20, 0.02, BONE_STONE, 4, b=0.02)
        # Flush stone collar + carved purple-ink rune band hugging the 4-sided shaft
        cone(0, 0, 0.76, 0.92, 0.28, 0.26, INK_MID, 4, b=0.015, jit=0.0)
    # Cracked ledger stone leaning at base
    block(0.52, -0.45, 0.04, 0.72, 0.44, 0.14, BONE_STONE, 0.02, pitch=0.14, yaw=-0.35)
    return None


# ==========================================================================
# 12. SWAMP MONOLITH (Boss arena standing stone — replaces raw CylinderMesh cones)
# ==========================================================================
def swamp_monolith():
    """Sculpted fractured standing stone with recessed purple-ink rune veins (~800 tris)."""
    # Deep root-hugging stone base (-0.55 m)
    rock_lump(0, 0, -0.55, 0.45, 1.55, 1.48, BONE_DARK, 7, inset=0.18)
    rock_lump(-0.55, -0.35, -0.25, 0.42, 0.62, 0.55, SLATE_DARK, 5)
    rock_lump(0.52, 0.32, -0.25, 0.36, 0.54, 0.48, BONE_DARK, 5)
    # Main tapered faceted monolith shaft (7-sided chiseled stone with crooked top)
    n = 7
    rings = [
        (-0.35, 0.68, 0.0, 0.0),
        (0.55, 0.62, 0.03, -0.02),
        (1.45, 0.52, 0.06, -0.04),
        (2.35, 0.40, 0.02, 0.02),
        (2.82, 0.18, -0.04, 0.04),
    ]
    bm = bmesh.new()
    v_rings = []
    for rz, rad, ox, oy in rings:
        row = []
        for i in range(n):
            a = tau * i / n + 0.18
            rr = rad * (0.90 + 0.18 * ((i * 3) % 2))
            dz = (0.22 * sin(a * 1.5)) if rz > 2.5 else 0.0
            row.append(bm.verts.new((ox + cos(a) * rr, oy + sin(a) * rr, rz + dz)))
        v_rings.append(row)
    bm.faces.new(list(reversed(v_rings[0])))
    bm.faces.new(v_rings[-1])
    for r_i in range(len(v_rings) - 1):
        a_r, b_r = v_rings[r_i], v_rings[r_i + 1]
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a_r[i], a_r[j], b_r[j], b_r[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(kit.obj_from_bmesh(bm, "MonolithBody", mix(SLATE_DARK, BONE_DARK, 0.45)), bevel=0.045)
    # Embedded glowing purple-ink rune bands & flush vertical carved veins hugging the tapered stone!
    def _shaft_r(z):
        if z < 1.45:
            t = (z - 0.55) / 0.90
            return 0.62 * (1.0 - t) + 0.52 * t
        t = (z - 1.45) / 0.90
        return 0.52 * (1.0 - t) + 0.40 * t

    for bz, col_b in ((1.15, INK_GLOW), (1.82, INK_BRIGHT)):
        rb = _shaft_r(bz)
        cone(0.04, -0.02, bz - 0.055, bz + 0.055, rb * 0.96, rb * 0.94, col_b, n, jit=0.0)
    # Vertical carved rune veins embedded right inside the rock surface (protruding only ~3 cm)
    for idx in (0, 2, 5):
        a = tau * idx / n + 0.18
        r_mid = _shaft_r(1.50) * 0.88
        vx, vy = 0.04 + cos(a) * r_mid, -0.02 + sin(a) * r_mid
        block(vx, vy, 1.50, 0.09, 0.09, 0.95, INK_GLOW, yaw=a, jit=0.0)
    # Companion jagged rock splinter beside base for richer silhouette
    rock_lump(-0.62, 0.24, -0.35, 1.35, 0.62, 0.54, BONE_DARK, 6, inset=0.45)
    # Mossy cap chunk perched on slanted shoulder
    rock_lump(-0.04, 0.04, 2.52, 2.95, 0.54, 0.48, MOSS_MID, 6, inset=0.32)
    return None


# ==========================================================================
# 13. SWAMP WAYSTONE SHRINE (Save Point landmark for swamp_shrine_1 & 2)
# ==========================================================================
def swamp_waystone_shrine():
    # Deep stepped stone base (-0.85 m so it rises cleanly even from shallow marsh water!)
    block(0, 0, -0.35, 2.15, 2.15, 1.05, BONE_DARK, 0.04)
    block(0, 0, 0.28, 1.65, 1.65, 0.28, BONE_STONE, 0.03)
    # Carved stone shrine pedestal & hollowed lantern alcove
    block(0, 0, 0.92, 0.92, 0.92, 1.05, BONE_STONE, 0.03)
    for sx in SIDES:
        for sy in SIDES:
            block(sx * 0.36, sy * 0.36, 1.88, 0.20, 0.20, 0.95, BONE_LIGHT, 0.02)
    # Glowing purple-ink Aether waystone crystal floating inside alcove
    cone(0, 0, 1.90, 2.38, 0.24, 0.02, INK_GLOW, 6, jit=0.0)
    cone(0, 0, 1.46, 1.90, 0.02, 0.24, INK_GLOW, 6, jit=0.0)
    # Peaked mossy stone pagoda-style shrine roof cap (aligned flush to square eaves!)
    block(0, 0, 2.42, 1.56, 1.56, 0.18, BONE_LIGHT, 0.03)
    with local(0, 0, 0, yaw=pi * 0.25):
        cone(0, 0, 2.50, 3.16, 1.16, 0.20, BONE_STONE, 4, b=0.03)
    cone(0, 0, 3.16, 3.52, 0.18, 0.04, INK_MID, 6)
    # Flanking mossy stones + fluttering purple cloth talismans
    rock_lump(-0.92, -0.58, -0.3, 0.44, 0.62, 0.56, MOSS_DARK, 6)
    rock_lump(0.88, 0.55, -0.3, 0.38, 0.55, 0.52, BONE_DARK, 6)
    for sx in SIDES:
        block(sx * 0.62, -0.56, 2.02, 0.14, 0.04, 0.62, INK_BRIGHT, 0.008, yaw=sx * 0.25)
    return None


# ==========================================================================
# 14. SWAMP BOARDWALK SEGMENT (Lean instanced 2.8 m x 2.5 m walkway span)
# ==========================================================================
def swamp_boardwalk_segment():
    """Origin at top-centre of deck (z = 0), runs along Y (-1.42..+1.42 m), width 2.5 m.
    Kept <= 500 tris so ~95 instanced spans across R3 stay ultra-fast on Intel UHD 730!"""
    L = 2.86
    W = 2.48
    # Twin dark wet timber stringers underneath
    for sx in (-0.98, 0.98):
        block(sx, 0.0, -0.17, 0.16, L, 0.18, WOOD_DARK, 0.0)
    # 7 hand-hewn irregular beveled planks (slight random width, length, yaw & z-jitter)
    n_planks = 7
    step = L / n_planks
    for i in range(n_planks):
        py = -L * 0.5 + (i + 0.5) * step
        col = WOOD_WET if i % 3 != 0 else WOOD_MID
        if i in (1, 5):
            col = mix(col, MOSS_DARK, 0.22)
        block(
            rand(-0.04, 0.04),
            py,
            -0.04 + rand(-0.009, 0.009),
            W + rand(-0.10, 0.06),
            step - 0.038,
            0.09,
            col,
            b=0.014,
            yaw=rand(-0.015, 0.015),
        )
    # 2 deep round mossy pilings at y = 0 (extending down to -1.75 m so never floating!)
    # Left piling rises slightly above deck as a weathered bollard peg; right sits flush-capped.
    cone(-1.18, 0.0, -1.75, 0.34, 0.14, 0.125, WOOD_DARK, 7)
    cone(1.18, 0.0, -1.75, 0.12, 0.14, 0.125, WOOD_DARK, 7)
    return None


# ==========================================================================
# BUILD, VERIFY, PREVIEW & CONTACT SHEET
# ==========================================================================
BUILDERS = [
    swamp_stilt_hut_a,
    swamp_stilt_hut_b,
    swamp_ferry_pier,
    swamp_cultist_tent,
    swamp_ritual_totem,
    swamp_lantern_post,
    swamp_ink_temple,
    swamp_mausoleum,
    swamp_cemetery_gate,
    swamp_grave_a,
    swamp_grave_b,
    swamp_monolith,
    swamp_waystone_shrine,
    swamp_boardwalk_segment,
]

# Assets whose origin must NOT be recentered in X/Y or that have deck-at-0 semantics
NO_RECENTER = {"swamp_boardwalk_segment", "swamp_ferry_pier"}


def preview(name, h, sheet=False, target_dir=None):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.studio_light = "paint.sl"
    sh.show_object_outline = False
    sh.shadow_intensity = 0.28
    sc.view_settings.exposure = 0.42
    sh.color_type = "VERTEX"
    sh.show_shadows = sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_specular_highlight = False
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 920
    sc.render.resolution_percentage = 100
    sc.display.render_aa = "16"
    eye = Vector((8.0, -14.0, 11.0))
    bpy.ops.object.camera_add(location=Vector((0, 0, h * 0.5)) + eye)
    cam = sc.camera = bpy.context.object
    cam.rotation_euler = (-eye).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    bpy.context.view_layer.update()
    coords = [
        cam.matrix_world.inverted() @ o.matrix_world @ v.co
        for o in sc.objects
        if o.type == "MESH"
        for v in o.data.vertices
        if v.co.z + o.location.z >= -0.25
    ]
    bounds = [(min(p[k] for p in coords), max(p[k] for p in coords)) for k in range(2)]
    cam.data.ortho_scale = max(b - a for a, b in bounds) * 1.18
    cam.location += cam.rotation_euler.to_matrix() @ Vector([sum(pair) / 2.0 for pair in bounds] + [0.0])
    if sheet:
        w_s, h_s = [b - a for a, b in bounds]
        cam.data.ortho_scale = w_s + 3.0
        sc.render.resolution_x = 3600
        sc.render.resolution_y = round(3600 * (h_s + 3.0) / (w_s + 3.0))
    kit.box((0, 0, -0.07), (180, 180, 0.12), "MarshFloor", C("9EA8A0"))
    out_path = (target_dir or audit) / (name + ".png")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sc.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)


def build_asset(fn):
    name = fn.__name__
    kit.reset()
    parts.clear()
    rng.seed("r3_" + name)
    entry = fn()
    graph = bpy.context.evaluated_depsgraph_get()
    corners = [tuple(v) for o in parts for v in o.evaluated_get(graph).bound_box]
    axes = [[p[k] for p in corners] for k in (0, 1)]
    dx, dy = (0.0, 0.0) if name in NO_RECENTER else [-(max(a) + min(a)) * 0.5 for a in axes]
    for o in parts:
        o.data.transform(Matrix.Translation((dx, dy, 0.0)))
    if entry:
        entry = (entry[0] + dx, entry[1] + dy)
    mat = bpy.data.materials.new("Swamp")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    col_node = nodes.new("ShaderNodeVertexColor")
    col_node.layer_name = "Col"
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.88
    mat.node_tree.links.new(col_node.outputs["Color"], shader.inputs["Base Color"])
    for o in parts:
        o.data.materials.append(mat)
    ground_z = -0.35 if name in ("swamp_ferry_pier", "swamp_boardwalk_segment") else 0.0
    kit.finish(parts, (out / (name + ".glb")).as_posix(), ao_strength=0.56, ground_z=ground_z, weather=weather_swamp)
    me = bpy.context.active_object.data
    height = max(v.co.z for v in me.vertices)
    min_z = min(v.co.z for v in me.vertices)
    dims = [round(max(v.co[k] for v in me.vertices) - min(v.co[k] for v in me.vertices), 3) for k in (0, 1)]
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    info = dict(
        footprint=dims,
        height=round(height, 3),
        min_z=round(min_z, 3),
        door=[round(entry[0], 3), round(-entry[1], 3)] if entry else None,
        tris=tris,
    )
    print(name, info, flush=True)
    # Add temporary 1.7 m scale box in single preview
    kit.box((dims[0] * 0.5 + 0.85, -dims[1] * 0.5 - 0.35, 0.85), (0.45, 0.35, 1.7), "Scale17", SCALE_RED)
    preview(name, max(height, 1.8))
    return info


def verify(name, info):
    budget = 9000 if name == "swamp_ink_temple" else (1200 if name == "swamp_boardwalk_segment" else 6000)
    raw = (out / (name + ".glb")).read_bytes()
    doc = json.loads(raw[20 : 20 + struct.unpack_from("<I", raw, 12)[0]])
    assert len(doc["meshes"]) == len(doc["materials"]) == len(doc["nodes"]) == 1, f"{name}: mesh/mat/node count != 1"
    assert not doc.get("images") and not doc.get("textures"), f"{name}: unexpected textures"
    (prim,) = doc["meshes"][0]["primitives"]
    assert prim["material"] == 0 and set(prim["attributes"]) == {"POSITION", "NORMAL", "COLOR_0"}, f"{name}: attrs {prim['attributes']}"
    assert doc["accessors"][prim["indices"]]["count"] == 3 * info["tris"] <= 3 * budget, f"{name}: tris {info['tris']} > {budget}"
    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    lo = pos["min"]
    if name not in ("swamp_grave_a", "swamp_grave_b"):
        assert lo[1] <= -0.34, f"{name}: min_y={lo[1]} should extend below grade"
    print("Verified", name, f"({info['tris']} tris)", flush=True)


def load_glb(name, pos=(0, 0, 0)):
    bpy.ops.import_scene.gltf(filepath=str(out / (name + ".glb")))
    (o,) = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    o.location = pos
    return o


def render_contact_sheet(data):
    kit.reset()
    right = Vector((14.0, 8.0, 0.0)).normalized()
    back = Vector((-8.0, 14.0, 0.0)).normalized()
    rows = [
        [("swamp_ink_temple", -18), ("swamp_stilt_hut_a", -5), ("swamp_stilt_hut_b", 6), ("swamp_mausoleum", 17)],
        [("swamp_ferry_pier", -18), ("swamp_cultist_tent", -7), ("swamp_cemetery_gate", 4), ("swamp_boardwalk_segment", 15)],
        [
            ("swamp_ritual_totem", -16),
            ("swamp_lantern_post", -9),
            ("swamp_waystone_shrine", -1),
            ("swamp_monolith", 6),
            ("swamp_grave_a", 12),
            ("swamp_grave_b", 17),
        ],
    ]
    for row_i, items in enumerate(rows):
        for name, col in items:
            pos = right * col + back * (16.0 - 15.0 * row_i)
            z_off = 0.45 if name in ("swamp_ferry_pier", "swamp_boardwalk_segment") else 0.0
            load_glb(name, pos + Vector((0, 0, z_off)))
            dims = data[name + ".glb"]["footprint"]
            kit.box(pos + Vector((dims[0] * 0.45 + 0.55, -dims[1] * 0.45 - 0.55, 0.85)), (0.45, 0.35, 1.7), "1.7m", SCALE_RED)
    preview("contact_sheet", 7.0, sheet=True, target_dir=sheet_dir)


if __name__ == "__main__":
    out.mkdir(parents=True, exist_ok=True)
    audit.mkdir(parents=True, exist_ok=True)
    sheet_dir.mkdir(parents=True, exist_ok=True)
    args = sys.argv[sys.argv.index("--") + 2 :]
    names = [Path(s).stem for s in args]
    want_sheet = "sheet" in names
    names = [n for n in names if n != "sheet"]
    unknown = set(names) - {fn.__name__ for fn in BUILDERS}
    if unknown:
        raise ValueError("Unknown swamp asset names: " + str(unknown))
    manifest = out / "manifest.json"
    data = json.loads(manifest.read_text()) if (names or want_sheet) and manifest.exists() else {}
    for fn in BUILDERS:
        if (not names and not want_sheet) or fn.__name__ in names:
            data[fn.__name__ + ".glb"] = build_asset(fn)
            verify(fn.__name__, data[fn.__name__ + ".glb"])
            manifest.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
    if (not names or want_sheet) and all((out / (fn.__name__ + ".glb")).exists() and fn.__name__ + ".glb" in data for fn in BUILDERS):
        render_contact_sheet(data)
