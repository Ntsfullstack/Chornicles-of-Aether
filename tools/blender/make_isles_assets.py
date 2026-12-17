"""Original R5 Pirate Isles ("Quần Đảo Hải Tặc") stylized assets.

blender -b --factory-startup --python tools/blender/make_isles_assets.py -- assets/custom/environment/isles [names...]

Dimensions in metres. Geometry uses Blender coordinates (+Z up, main door facing -Y = Godot +Z).
Origin = footprint centre at ground (z = 0); piers/plinths/stilts extend >= 0.45 m below grade.
Each GLB is 1 joined mesh, 1 vertex-color material (Col, Cycles AO baked), 0 external textures.
Set ISLES_PREVIEWS to override the audit directory (default C:/tmp/art-audit/b05_r5_isles/previews).
"""
import json
import math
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
import make_river_assets as kit
import make_harbor_assets as harbor

out = Path(kit.out_dir).resolve()
audit = Path(os.environ.get("ISLES_PREVIEWS", "C:/tmp/art-audit/b05_r5_isles/previews"))
rng = kit.rng
rand = rng.uniform
C, mix, ramp = kit.srgb, kit.mix, kit.smooth01

# Palette: sun-bleached driftwood, tar-black timber, sand-gold stone, teal-turquoise, faded red sailcloth
drift_lt, drift, drift_dk = map(C, ("B8A689", "988469", "7A6851"))
tar, tar_mid, oak, pine = map(C, ("2E2B2A", "413934", "6B4D38", "A47B4E"))
sand_lt, sand, stone_dk, basalt = map(C, ("D5BF93", "B69E75", "857458", "5B5449"))
teal, teal_dk, crystal_glow = map(C, ("2E8E95", "1D5E68", "72DFEA"))
sail_red, sail_ochre, linen = map(C, ("BA493B", "CA7B52", "E5D4B6"))
thatch_lt, thatch, thatch_dk = map(C, ("C9A958", "A48842", "7B6935"))
iron, brass, rope, lamp_glow, glass = map(C, ("343B43", "D2A34C", "C1A270", "FFD076", "28434E"))
algae, lichen = map(C, ("376659", "74844C"))
red_ref = C("CD4B35")

sides = (-1, 1)
parts = []
frame = Matrix.Identity(4)


@contextmanager
def local(x=0.0, y=0.0, z=0.0, yaw=0.0, roll=0.0, pitch=0.0):
    """Local transform frame (-Y = exterior front facing Godot +Z)."""
    global frame
    old = frame
    frame = (old @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(yaw, 4, "Z")
             @ Matrix.Rotation(roll, 4, "Y") @ Matrix.Rotation(pitch, 4, "X"))
    try:
        yield
    finally:
        frame = old


def add(o, bevel=0.0):
    o.data.transform(frame)
    if bevel > 0.0:
        kit.bevel_all([o], bevel, segments=1)
    parts.append(o)
    return o


def block(x, y, z, w, d, h, c=drift, b=0.0, pitch=0.0, yaw=0.0):
    return add(kit.box((x, y, z), (w, d, h), "Block", kit.jitter(c, 0.065), pitch, yaw), b)


def beam(a, b, w=0.14, c=tar_mid, depth=None):
    v = Vector(b) - Vector(a)
    if v.length < 1e-4:
        return None
    with local(*((Vector(a) + Vector(b)) * 0.5), yaw=atan2(v.y, v.x), roll=-atan2(v.z, hypot(v.x, v.y))):
        return block(0, 0, 0, v.length + 0.025, depth or w, w, c)


def rod(a, b, r, c=drift, n=7):
    return add(harbor.rod(a, b, r, "Spar", kit.jitter(c, 0.06), n))


def cone(x, y, z0, z1, r0, r1, c=drift, n=10, b=0.0):
    return add(harbor.cyl(z0, z1, r0, r1, "Turned", kit.jitter(c, 0.06), n, x, y), b)


def ball(x, y, z, rx, ry, rz, c, subdiv=1, n=0.06):
    return add(kit.blob((x, y, z), (rx, ry, rz), "Blob", kit.jitter(c, 0.05), subdiv=subdiv, noise=n))


def mesh(points, faces, c):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in points]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(kit.obj_from_bmesh(bm, "Joinery", kit.jitter(c, 0.04)))


def panel(profile, y, d, c):
    n = len(profile)
    return mesh([(x, j, z) for j in (y - d / 2, y + d / 2) for x, z in profile],
                [range(n), range(n, 2 * n)] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)], c)


def quad_slab(a0, a1, b1, b0, thick_vec, c):
    """Create a 3D slab from 4 coplanar/twisted quad corners extruded by thick_vec."""
    tv = Vector(thick_vec)
    pts = [Vector(a0), Vector(a1), Vector(b1), Vector(b0),
           Vector(a0) + tv, Vector(a1) + tv, Vector(b1) + tv, Vector(b0) + tv]
    return add(kit.hexa(pts, "Slab", kit.jitter(c, 0.08)))


def rock_chunk(x, y, z, rx, ry, rz, c=sand, subdiv=2, roughness=0.22, flat_top=False, seed_off=0.0):
    """Faceted coastal limestone/sea-stack boulder with stratified horizontal erosion."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    for v in bm.verts:
        p = v.co.copy()
        n1 = noise.noise(Vector((p.x * 1.8 + seed_off, p.y * 1.8 - seed_off, p.z * 2.4)))
        n2 = noise.noise(Vector((p.x * 3.7, p.y * 3.7, p.z * 5.2 + seed_off)))
        # Horizontal coastal strata notches
        strata = 0.08 * sin(p.z * 7.5 + n1 * 2.0)
        k = 1.0 + roughness * (0.72 * n1 + 0.28 * n2) + strata
        vx, vy, vz = p.x * rx * k, p.y * ry * k, p.z * rz * k
        if flat_top and vz > rz * 0.55:
            vz = rz * 0.55 + (vz - rz * 0.55) * 0.25
        v.co = Vector((vx + x, vy + y, vz + z))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return add(kit.obj_from_bmesh(bm, "Rock", kit.jitter(c, 0.07)))


# --- Shared coastal weathering callback -------------------------------------
def weather_isles(p, n, c):
    a = noise.noise(p * 1.35)
    b = noise.noise(p * 3.8 + Vector((4.1, -2.3, 1.7)))
    k = 1.0 + 0.095 * a + 0.045 * b
    # Preserve emissive crystal/lantern bright tones
    lum = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2]
    if c[0] > 0.85 and c[1] > 0.55 and c[2] < 0.35:
        return [min(1.0, v * (0.96 + 0.04 * a)) for v in c]
    if c[2] > 0.72 and c[1] > 0.65 and c[0] < 0.35:
        return [min(1.0, v * (0.97 + 0.03 * a)) for v in c]
    # Sea-spray & tidal algae near water/ground line
    if p.z < 0.78:
        tide = ramp(0.78, -0.15, p.z)
        k *= 0.62 + 0.38 * ramp(-0.25, 0.65, p.z)
        c = mix(c, algae, tide * 0.52 * ramp(0.05, 0.48, a))
    # Sun-bleached salt dust on upper sunlit surfaces
    elif p.z > 2.2 and n.z > 0.25 and lum > 0.08:
        c = mix(c, sand_lt, 0.14 * ramp(0.25, 0.85, n.z) * (0.5 + 0.5 * a))
        # Subtle coastal moss/lichen on shaded north slopes
        if n.y > 0.15:
            c = mix(c, lichen, 0.22 * ramp(0.15, 0.65, n.y) * ramp(0.05, 0.45, a))
    return [min(1.0, max(0.0, v * k)) for v in c]


# --- Reusable Pirate Isles architectural helpers ----------------------------
def barrel(x, y, z, r=0.28, h=0.66, c=oak):
    cone(x, y, z, z + h * 0.3, r * 0.86, r, c, 9)
    cone(x, y, z + h * 0.3, z + h * 0.72, r, r, c, 9)
    cone(x, y, z + h * 0.72, z + h, r, r * 0.86, c, 9)
    for hz in (z + h * 0.22, z + h * 0.78):
        add(harbor.ring(hz, r * 0.99, 0.025, "Hoop", iron, 10, 4, x, y))


def crate(x, y, z, s=0.62, yaw=0.0, c=drift):
    with local(x, y, z + s * 0.5, yaw=yaw):
        block(0, 0, 0, s, s, s, c, 0.015)
        for sz in (-s * 0.43, s * 0.43):
            block(0, 0, sz, s + 0.05, s + 0.05, 0.075, tar_mid)
        for sx in (-s * 0.43, s * 0.43):
            for sy in (-s * 0.43, s * 0.43):
                block(sx, sy, 0, 0.08, 0.08, s + 0.03, tar_mid)


def rope_coil(x, y, z, r=0.32, turns=3):
    for k in range(turns):
        add(harbor.ring(z + 0.045 + k * 0.08, r - k * 0.025, 0.045, "Coil", rope, 10, 4, x, y))


def lantern(x, y, z, arm=0.28, yaw=0.0):
    """Hanging pirate brass & iron lantern on a curved bracket."""
    with local(x, y, z, yaw=yaw):
        if arm > 0.0:
            block(0, -arm * 0.5, 0.14, 0.06, arm + 0.08, 0.06, iron)
            beam((0, 0, -0.08), (0, -arm * 0.85, 0.12), 0.045, iron)
        ly = -arm
        cone(0, ly, -0.14, 0.04, 0.10, 0.12, lamp_glow, 6)
        cone(0, ly, 0.04, 0.13, 0.16, 0.04, iron, 6)
        cone(0, ly, -0.19, -0.14, 0.05, 0.13, iron, 6)
        for k in range(4):
            a = k * pi * 0.5 + pi * 0.25
            rod((cos(a) * 0.11, ly + sin(a) * 0.11, -0.15),
                (cos(a) * 0.13, ly + sin(a) * 0.13, 0.05), 0.015, iron, 4)


def pennant(x, y, z, length=0.95, h=0.42, yaw=0.0, c=sail_red):
    """Swallowtail faded pirate pennant."""
    with local(x, y, z, yaw=yaw):
        panel([(0, 0), (length, -0.06), (length * 0.72, -h * 0.5),
               (length * 0.96, -h), (0, -h * 1.05)], 0, 0.035, c)


def pirate_door(x, y, z_floor, w=1.18, h=2.12, paint=teal, trim=tar, double=False):
    """Weathered plank door with iron bands and brass handle, facing -Y."""
    with local(x, y, z_floor):
        block(0, -0.02, h * 0.5, w + 0.24, 0.14, h + 0.14, trim, 0.015)
        block(0, -0.055, h * 0.5, w, 0.10, h, paint)
        # Plank seams & iron strap hinges
        if double:
            block(0, -0.11, h * 0.5, 0.05, 0.04, h - 0.04, trim)
            for sx in (-0.16, 0.16):
                ball(sx, -0.135, h * 0.45, 0.055, 0.055, 0.055, brass)
        else:
            ball(w * 0.32, -0.135, h * 0.46, 0.055, 0.055, 0.055, brass)
        for hz in (h * 0.24, h * 0.74):
            block(0, -0.11, hz, w * 0.88, 0.035, 0.08, iron)
        block(0, -0.09, h + 0.09, w + 0.34, 0.24, 0.14, tar_mid, 0.015)
    return x, y - 0.35


def shutter_window(x, y, z, yaw=0.0, w=0.86, h=1.02, paint=teal, shutters=True):
    with local(x, y, z, yaw=yaw):
        block(0, -0.04, 0, w + 0.18, 0.15, h + 0.18, tar, 0.015)
        block(0, -0.06, 0, w, 0.10, h, glass)
        block(0, -0.11, 0, 0.055, 0.04, h, drift_lt)
        block(0, -0.11, 0, w, 0.04, 0.055, drift_lt)
        block(0, -0.10, -h * 0.54, w + 0.28, 0.20, 0.10, tar_mid, 0.012)
        if shutters:
            for s in sides:
                block(s * (w * 0.5 + 0.22), -0.09, 0, 0.34, 0.07, h + 0.04, paint, 0.01)


def porthole(x, y, z, yaw=0.0, r=0.40):
    with local(x, y, z, yaw=yaw):
        for dy, rad, col in ((0.0, r, brass), (-0.06, r * 0.76, glass)):
            rod((0, dy, 0), (0, dy - 0.09, 0), rad, col, 12)
        block(0, -0.16, 0, 0.05, 0.04, r * 1.48, brass)
        block(0, -0.16, 0, r * 1.48, 0.04, 0.05, brass)


def timber_roof(length, span, eave_z, rise, color=tar, ridge_c=teal_dk, rows=5, tile_w=0.68, gable_c=drift):
    """Weathered overlapping timber-shingle gable roof with local X ridge."""
    r = span * 0.5
    l = length * 0.5
    peak = eave_z + rise
    # Solid soffit backing
    slope_len = hypot(r, rise)
    pitch_ang = atan2(rise, r)
    for s in sides:
        with local(0, s * r * 0.5, eave_z + rise * 0.5 - 0.08, pitch=-s * pitch_ang):
            block(0, 0, 0, length - 0.16, slope_len + 0.08, 0.12, tar_mid)
    # Shingle courses
    for s in sides:
        for row in range(rows):
            t0 = row / rows
            t1 = (row + 1.06) / rows
            y0, z0 = s * r * (1.0 - t0), eave_z + rise * t0
            y1, z1 = s * r * (1.0 - t1), eave_z + rise * t1
            n_tiles = max(3, int(round(length / tile_w)))
            dx = length / n_tiles
            for i in range(n_tiles):
                x0 = -l + i * dx + (0.015 if i > 0 else 0.0)
                x1 = -l + (i + 1) * dx - (0.015 if i < n_tiles - 1 else 0.0)
                dz = rand(-0.02, 0.025)
                off = Vector((0, s * 0.045, 0.095 + dz))
                col = kit.jitter(color if (i + row) % 3 else tar_mid, 0.12)
                quad_slab((x0, y0, z0), (x1, y0, z0), (x1, y1, z1), (x0, y1, z1), off, col)
    # Ridge beam & turquoise ridge tiles + finial caps
    block(0, 0, peak + 0.08, length + 0.24, 0.24, 0.22, ridge_c, 0.02)
    for sx in sides:
        block(sx * (l + 0.06), 0, peak + 0.18, 0.22, 0.26, 0.24, brass, 0.015)
        # Bargeboards along gable rake
        for s in sides:
            beam((sx * (l - 0.04), s * r, eave_z), (sx * (l - 0.04), 0, peak + 0.08), 0.15, tar, 0.18)
    # Optional enclosed gable triangles
    if gable_c is not None:
        in_x = l - 0.38
        for sx in sides:
            with local(sx * in_x, 0, 0, yaw=pi * 0.5):
                panel([(-r + 0.35, eave_z - 0.04), (r - 0.35, eave_z - 0.04), (0, peak - 0.02)], 0, 0.18, gable_c)


def sail_awning(x0, x1, y_back, y_front, z_back, z_front, stripes=4):
    """Sloped faded-red & linen striped sailcloth awning with driftwood support rail."""
    dx = (x1 - x0) / stripes
    for i in range(stripes):
        xa, xb = x0 + i * dx, x0 + (i + 0.96) * dx
        col = sail_red if i % 2 == 0 else (linen if i % 4 == 1 else sail_ochre)
        quad_slab((xa, y_back, z_back), (xb, y_back, z_back),
                  (xb, y_front, z_front), (xa, y_front, z_front), (0, 0, 0.065), col)
    rod((x0 - 0.08, y_front, z_front - 0.04), (x1 + 0.08, y_front, z_front - 0.04), 0.065, drift, 6)


def stilt_deck(w, d, deck_z, depth_below=-1.35, cols_x=3, cols_y=2, brace=True):
    """Weathered tar-black pilings with cross-bracing and sun-bleached driftwood plank deck."""
    xs = [-w * 0.46 + i * (w * 0.92 / max(1, cols_x - 1)) for i in range(cols_x)]
    ys = [-d * 0.46 + j * (d * 0.92 / max(1, cols_y - 1)) for j in range(cols_y)]
    for x in xs:
        for y in ys:
            cone(x, y, depth_below, deck_z + 0.04, 0.16, 0.14, tar, 7)
    # Longitudinal & transverse stringers
    for y in ys:
        block(0, y, deck_z - 0.12, w + 0.12, 0.18, 0.22, tar_mid, 0.015)
    for x in xs:
        block(x, 0, deck_z - 0.18, 0.18, d + 0.10, 0.20, tar, 0.015)
    if brace and deck_z >= 0.75:
        for i in range(len(xs) - 1):
            for y in (ys[0], ys[-1]):
                beam((xs[i], y, 0.05), (xs[i + 1], y, deck_z - 0.18), 0.10, drift_dk)
                beam((xs[i + 1], y, 0.05), (xs[i], y, deck_z - 0.18), 0.10, drift_dk)
    # Uneven driftwood deck planks
    n_planks = max(5, int(round(d / 0.38)))
    dy = d / n_planks
    for k in range(n_planks):
        py = -d * 0.5 + (k + 0.5) * dy
        col = drift_lt if k % 2 == 0 else drift
        block(rand(-0.04, 0.04), py, deck_z + 0.04 + rand(-0.01, 0.01),
              w + 0.16 + rand(-0.08, 0.08), dy - 0.035, 0.09, col, 0.01)


def stairs(x, y_top, z_top, y_bot, z_bot, w=1.28, steps=4):
    """Wooden stair flight descending toward -Y (front)."""
    for s in sides:
        beam((x + s * (w * 0.5 - 0.07), y_top, z_top - 0.06),
             (x + s * (w * 0.5 - 0.07), y_bot, z_bot - 0.08), 0.12, tar_mid, 0.16)
    for k in range(steps):
        t = (k + 0.5) / steps
        sy = y_top + (y_bot - y_top) * t
        sz = z_top + (z_bot - z_top) * t
        block(x, sy, sz, w, (abs(y_top - y_bot) / steps) + 0.06, 0.08, drift_lt if k % 2 else drift, 0.01)


# ============================================================================
# 1. SALT-WIND PORT: HARBOUR OFFICE (replaces PortHouse1)
# ============================================================================
def isles_harbour_office():
    """Salt-Wind Port Harbour Master's Office: tarred timber on coral-stone/stilt base,
    verandah deck, teal shutters, bell cupola, nautical chart table & red pennant."""
    deck_z = 0.85
    # Raised sand-gold coral-stone plinth beneath main hall + heavy tarred stilts under front verandah
    block(0, 0.35, (deck_z - 1.15) * 0.5, 4.95, 3.65, deck_z + 1.15, stone_dk, 0.03)
    # Stone quoins/courses around base
    for s in sides:
        for row in range(2):
            rz = 0.12 + row * 0.36
            for i in range(4):
                block(-1.8 + i * 1.2, 0.35 + s * 1.84, rz, 1.12, 0.14, 0.31, sand if (i + row) % 2 else sand_lt)
    # Front driftwood verandah on stilts (-Y side)
    with local(0, -1.78, 0):
        stilt_deck(5.2, 1.45, deck_z, depth_below=-1.25, cols_x=4, cols_y=2, brace=False)
    # Main timber cabin walls (z = deck_z .. deck_z + 2.85)
    wall_h = 2.80
    wall_z = deck_z + wall_h * 0.5
    with local(0, 0.35, 0):
        block(0, 0, wall_z, 4.75, 3.45, wall_h, drift, 0.025)
        # Exterior weathered horizontal clapboards on front & sides
        for k in range(6):
            pz = deck_z + 0.25 + k * 0.43
            c_pl = drift_lt if k % 2 == 0 else drift
            block(0, -1.74, pz, 4.82, 0.08, 0.36, c_pl)
            block(0, 1.74, pz, 4.82, 0.08, 0.36, c_pl)
            for s in sides:
                block(s * 2.39, 0, pz, 0.08, 3.50, 0.36, c_pl)
        # Heavy tar-black corner posts, sill beam & top frieze
        for s in sides:
            for t in sides:
                block(s * 2.38, t * 1.72, wall_z, 0.24, 0.24, wall_h + 0.12, tar, 0.02)
        block(0, 0, deck_z + wall_h - 0.08, 5.05, 3.72, 0.24, tar, 0.02)
        # Main double teal door + shuttered windows + side porthole
        pirate_door(-0.62, -1.74, deck_z + 0.05, w=1.34, h=2.14, paint=teal, trim=tar, double=True)
        shutter_window(1.25, -1.74, deck_z + 1.46, yaw=0.0, w=0.88, h=1.02, paint=teal)
        shutter_window(2.40, 0.05, deck_z + 1.46, yaw=pi * 0.5, w=0.88, h=1.02, paint=teal)
        shutter_window(-2.40, 0.05, deck_z + 1.46, yaw=-pi * 0.5, w=0.88, h=1.02, paint=teal)
        porthole(0.0, 1.74, deck_z + 1.48, yaw=pi, r=0.42)
        # Main pitched tar-shingle roof with deep overhangs
        timber_roof(5.75, 4.45, deck_z + wall_h - 0.04, 1.88, color=tar, ridge_c=teal, rows=4, tile_w=0.72)
        # Bell cupola / harbour watch turret centered on roof ridge
        cup_z = deck_z + wall_h + 1.45
        block(0, 0, cup_z + 0.18, 1.48, 1.48, 0.55, tar_mid, 0.02)
        for s in sides:
            for t in sides:
                block(s * 0.62, t * 0.62, cup_z + 0.96, 0.15, 0.15, 1.15, tar, 0.015)
        # Hanging brass harbour bell inside open cupola
        cone(0, 0, cup_z + 0.72, cup_z + 1.24, 0.30, 0.12, brass, 10)
        rod((-0.62, 0, cup_z + 1.28), (0.62, 0, cup_z + 1.28), 0.045, iron, 6)
        # Four-sided teal pagoda cap aligned square with the 4 posts (yaw = pi/4) + red pennant mast
        with local(0, 0, 0, yaw=pi * 0.25):
            cone(0, 0, cup_z + 1.48, cup_z + 2.28, 1.36, 0.08, teal_dk, 4)
        rod((0, 0, cup_z + 2.20), (0, 0, cup_z + 3.25), 0.045, drift_lt, 6)
        pennant(0, 0, cup_z + 3.12, length=1.05, h=0.42, yaw=-0.18, c=sail_red)
    # Front verandah posts, rope railings & faded-red sail awning
    for px in (-2.42, -1.35, 0.28, 2.42):
        cone(px, -2.38, deck_z, deck_z + 2.28, 0.11, 0.10, tar, 7)
    lantern(0.28, -2.44, deck_z + 1.86, arm=0.22)
    block(0, -2.38, deck_z + 2.26, 5.12, 0.16, 0.16, tar_mid, 0.015)
    sail_awning(-2.52, 2.52, -1.36, -2.56, deck_z + 2.74, deck_z + 2.24, stripes=6)
    # Verandah rail (leave stair gap from x = -1.35 .. +0.25)
    for x0, x1 in ((-2.42, -1.35), (0.28, 2.42)):
        rod((x0, -2.38, deck_z + 0.88), (x1, -2.38, deck_z + 0.88), 0.055, drift, 6)
        rod((x0, -2.38, deck_z + 0.48), (x1, -2.38, deck_z + 0.48), 0.035, rope, 5)
    # Wooden stairs descending from doorway to ground
    stairs(-0.54, -2.42, deck_z, -3.28, 0.06, w=1.42, steps=4)
    # Porch storytelling props: map/chart table on right verandah, barrels & coiled rope
    with local(1.48, -1.86, deck_z + 0.08):
        block(0, 0, 0.68, 1.18, 0.66, 0.08, pine, 0.01)
        block(0.05, -0.02, 0.74, 0.78, 0.46, 0.025, linen, yaw=0.14)
        for sx in (-0.48, 0.48):
            for sy in (-0.24, 0.24):
                block(sx, sy, 0.34, 0.09, 0.09, 0.68, tar_mid)
    barrel(-1.95, -1.86, deck_z + 0.08, 0.26, 0.62, oak)
    rope_coil(-2.12, -2.72, 0.0, 0.30, 3)
    crate(2.05, -2.75, 0.0, 0.58, 0.22, drift)
    return -0.54, -3.35


# ============================================================================
# 2. SALT-WIND PORT: TARRED TIMBER STILT HOUSE A (replaces PortHouse2)
# ============================================================================
def isles_stilt_house_a():
    """Tall seaside tarred-timber pirate house raised on braced driftwood stilts,
    with porch awning, porthole, hanging fishing net & stowed barrels underneath."""
    deck_z = 1.25
    stilt_deck(4.65, 4.45, deck_z, depth_below=-1.35, cols_x=3, cols_y=3, brace=True)
    wall_h = 2.45
    wall_z = deck_z + wall_h * 0.5
    with local(0, 0.45, 0):
        block(0, 0, wall_z, 4.15, 3.15, wall_h, tar_mid, 0.025)
        # Weathered driftwood horizontal siding planks (irregular tones)
        for k in range(5):
            pz = deck_z + 0.26 + k * 0.45
            col = drift if k % 2 == 0 else tar_mid
            block(0, -1.59, pz, 4.22, 0.08, 0.38, col)
            block(0, 1.59, pz, 4.22, 0.08, 0.38, col)
            for s in sides:
                block(s * 2.09, 0, pz, 0.08, 3.20, 0.38, col)
        for s in sides:
            for t in sides:
                block(s * 2.08, t * 1.58, wall_z, 0.22, 0.22, wall_h + 0.10, tar, 0.018)
        block(0, 0, deck_z + wall_h - 0.06, 4.42, 3.42, 0.20, tar, 0.018)
        pirate_door(-0.78, -1.59, deck_z + 0.05, w=1.12, h=2.02, paint=sail_red, trim=tar)
        lantern(0.08, -1.62, deck_z + 1.92, arm=0.25)
        shutter_window(1.02, -1.59, deck_z + 1.32, yaw=0.0, w=0.82, h=0.92, paint=teal)
        porthole(2.09, 0.0, deck_z + 1.32, yaw=pi * 0.5, r=0.38)
        shutter_window(-2.09, 0.0, deck_z + 1.32, yaw=-pi * 0.5, w=0.78, h=0.90, paint=teal)
        # Steep tar-black timber shingle roof with teal ridge & stubby iron stovepipe
        timber_roof(5.05, 4.05, deck_z + wall_h - 0.04, 1.72, color=tar, ridge_c=teal_dk, rows=4, tile_w=0.68)
        cone(1.32, 0.55, deck_z + wall_h + 0.9, deck_z + wall_h + 2.35, 0.16, 0.14, iron, 8)
        cone(1.32, 0.55, deck_z + wall_h + 2.32, deck_z + wall_h + 2.52, 0.26, 0.06, iron, 8)
    # Front balcony posts (right awning bay + low corner bollard on far left), rope handrail & sail awning
    for px in (-0.15, 2.12):
        cone(px, -2.08, deck_z, deck_z + 1.94, 0.10, 0.09, drift_dk, 7)
    cone(-2.12, -2.08, deck_z, deck_z + 0.98, 0.11, 0.095, tar, 7)
    cone(-1.62, -2.08, deck_z, deck_z + 0.96, 0.10, 0.09, tar, 7)
    rod((-2.12, -2.08, deck_z + 0.85), (-1.62, -2.08, deck_z + 0.85), 0.05, drift_lt, 6)
    rod((-2.12, -2.08, deck_z + 0.45), (-1.62, -2.08, deck_z + 0.45), 0.032, rope, 5)
    sail_awning(-0.15, 2.25, -1.12, -2.28, deck_z + 2.35, deck_z + 1.92, stripes=4)
    rod((-0.15, -2.08, deck_z + 0.85), (2.12, -2.08, deck_z + 0.85), 0.05, drift_lt, 6)
    rod((-0.15, -2.08, deck_z + 0.45), (2.12, -2.08, deck_z + 0.45), 0.032, rope, 5)
    # Stairway up to front-left doorway
    stairs(-0.95, -2.14, deck_z, -3.12, 0.06, w=1.24, steps=5)
    # Cargo stowed beneath the stilts (gives real lived-in fishing/pirate-port story!)
    barrel(1.18, -0.75, 0.0, 0.28, 0.66, oak)
    barrel(1.62, -0.35, 0.0, 0.26, 0.62, drift_dk)
    crate(0.58, -1.25, 0.0, 0.56, 0.35, pine)
    rope_coil(1.65, -1.38, 0.0, 0.28, 3)
    # Hanging driftwood drying frame with faded-red & ochre sail strips on +X side
    rod((2.32, -0.95, deck_z + 0.15), (2.78, -0.95, deck_z + 1.85), 0.055, drift, 6)
    rod((2.32, 0.75, deck_z + 0.15), (2.78, 0.75, deck_z + 1.85), 0.055, drift, 6)
    rod((2.76, -1.05, deck_z + 1.78), (2.76, 0.85, deck_z + 1.78), 0.05, drift_lt, 6)
    for k, (ya, yb, col) in enumerate(((-0.82, -0.10, sail_ochre), (-0.06, 0.68, sail_red))):
        quad_slab((2.74, ya, deck_z + 1.74), (2.74, yb, deck_z + 1.74),
                  (2.55, yb - 0.04, deck_z + 0.54), (2.55, ya + 0.04, deck_z + 0.58), (0.045, 0, 0), col)
    return -0.95, -3.20


# ============================================================================
# 3. SALT-WIND PORT: STILT BOATWRIGHT / NET SHED B (low profile, replaces PortHouse3 & Sawmill)
# ============================================================================
def isles_stilt_house_b():
    """Low-slung tarred-timber boatwright & timber shed on short stilts with open workbench bay
    and lumber stack. Designed compact/low (<4.3 m) so it never blocks the gameplay camera."""
    deck_z = 0.62
    stilt_deck(5.25, 3.65, deck_z, depth_below=-1.05, cols_x=4, cols_y=2, brace=False)
    # Enclosed left store-room (-X half)
    wall_h = 2.28
    wall_z = deck_z + wall_h * 0.5
    with local(-1.12, 0.12, 0):
        block(0, 0, wall_z, 2.65, 3.05, wall_h, drift, 0.025)
        for k in range(5):
            pz = deck_z + 0.22 + k * 0.42
            col = drift_lt if k % 2 else drift_dk
            block(0, -1.54, pz, 2.70, 0.07, 0.34, col)
            block(-1.34, 0, pz, 0.07, 3.10, 0.34, col)
        for s in sides:
            for t in sides:
                block(s * 1.33, t * 1.52, wall_z, 0.19, 0.19, wall_h + 0.08, tar, 0.015)
        pirate_door(-0.08, -1.54, deck_z + 0.04, w=1.08, h=1.96, paint=teal, trim=tar)
        lantern(0.72, -1.56, deck_z + 1.82, arm=0.22)
        porthole(-1.35, 0.05, deck_z + 1.24, yaw=-pi * 0.5, r=0.35)
    # Open right timber-work / net-repair bay (+X half)
    for py in (-1.40, 1.54):
        cone(2.36, py, deck_z, deck_z + wall_h + 0.05, 0.12, 0.11, tar, 7)
        beam((2.36, py, deck_z + 1.75), (1.72, py, deck_z + wall_h), 0.10, drift_dk)
    block(1.25, -1.40, deck_z + wall_h, 2.45, 0.18, 0.18, tar_mid, 0.015)
    block(1.25, 1.54, deck_z + wall_h, 2.45, 0.18, 0.18, tar_mid, 0.015)
    block(2.36, 0.07, deck_z + wall_h, 0.18, 3.10, 0.18, tar_mid, 0.015)
    # Shared low-pitched tar-timber & faded-red patched roof spanning both bays
    with local(0.05, 0.08, 0):
        timber_roof(5.85, 3.85, deck_z + wall_h - 0.04, 1.38, color=tar, ridge_c=sail_red, rows=4, tile_w=0.74, gable_c=None)
        # Closed left gable only, open truss on right gable
        with local(-2.46, 0, 0, yaw=pi * 0.5):
            panel([(-1.52, deck_z + wall_h - 0.02), (1.52, deck_z + wall_h - 0.02), (0, deck_z + wall_h + 1.34)], 0, 0.16, drift)
        with local(2.32, 0, 0, yaw=pi * 0.5):
            block(0, 0, deck_z + wall_h + 0.02, 3.05, 0.16, 0.16, tar)
            block(0, 0, deck_z + wall_h + 0.68, 0.15, 0.15, 1.25, tar_mid)
    # Sawhorse, stacked driftwood logs & workbench inside open bay (echoes old sawmill with real craft!)
    with local(1.25, 0.25, deck_z + 0.06):
        # Workbench against rear
        block(0.0, 0.82, 0.72, 1.85, 0.62, 0.09, pine, 0.012)
        for sx in (-0.78, 0.78):
            block(sx, 0.82, 0.36, 0.12, 0.52, 0.72, tar_mid)
        # Stacked driftwood/oak logs
        for lx, lz in ((-0.25, 0.18), (0.18, 0.18), (0.58, 0.18), (-0.04, 0.48), (0.38, 0.48)):
            rod((lx, -0.78, lz), (lx, 0.32, lz), 0.15, oak if lz < 0.3 else drift, 7)
    stairs(-1.20, -1.84, deck_z, -2.42, 0.04, w=1.22, steps=3)
    barrel(2.02, -1.05, deck_z + 0.06, 0.26, 0.60, oak)
    rope_coil(0.45, -1.52, deck_z + 0.06, 0.26, 3)
    return -1.20, -2.50


# ============================================================================
# 4. SALT-WIND PORT: TARRED TIMBER PIER (replaces PortDock_0..5 + poles)
# ============================================================================
def isles_port_pier():
    """Salt-Wind Port pier: 13.6 m x 3.4 m driftwood deck on tar-black pilings with X-bracing,
    rope bollards, lantern post with teal & red pennant, cargo crates at shore end.
    Centered at origin along X (-6.8 .. +6.8); shore at +X, ferry head at -X; deck top at z = 0."""
    L = 13.4
    W = 3.25
    # Heavy tarred pilings extending 2.6 m deep into seafloor
    n_bents = 6
    for i in range(n_bents):
        x = -L * 0.47 + i * (L * 0.94 / (n_bents - 1))
        for s in sides:
            y = s * (W * 0.44)
            # Outer posts rise above deck as mooring bollards on head & mid bents
            top_z = 0.82 if i in (0, 2, 5) else 0.02
            cone(x, y, -2.6, top_z, 0.17, 0.145, tar, 8)
            if top_z > 0.3:
                add(harbor.ring(0.42, 0.17, 0.04, "Wrap", rope, 10, 4, x, y))
                add(harbor.ring(0.52, 0.17, 0.04, "Wrap", rope, 10, 4, x, y))
        # Transverse tie beam + underwater diagonal brace
        block(x, 0, -0.18, 0.22, W + 0.16, 0.22, tar_mid, 0.015)
        if i in (0, 1, 2, 3):
            beam((x, -W * 0.42, -1.45), (x, W * 0.42, -0.22), 0.11, drift_dk)
    # Longitudinal stringer rails
    for y in (-W * 0.40, 0.0, W * 0.40):
        block(0, y, -0.10, L + 0.12, 0.18, 0.18, tar, 0.012)
    # Uneven sun-bleached driftwood deck planks
    n_planks = 28
    dx = L / n_planks
    for k in range(n_planks):
        px = -L * 0.5 + (k + 0.5) * dx
        col = drift_lt if k % 3 == 0 else (drift if k % 3 == 1 else drift_dk)
        block(px, rand(-0.04, 0.04), -0.02 + rand(-0.012, 0.012),
              dx - 0.035, W + 0.18 + rand(-0.12, 0.12), 0.10, col, 0.01)
    # Draped mooring ropes along north (-Y in Godot = +Y in Blender) edge bollards
    for xa, xb in ((-L * 0.47, -L * 0.094), (-L * 0.094, L * 0.47)):
        for s in sides:
            y = s * (W * 0.44)
            segs = 6
            for j in range(segs):
                t0, t1 = j / segs, (j + 1) / segs
                x0, x1 = xa + (xb - xa) * t0, xa + (xb - xa) * t1
                z0 = 0.58 - 0.26 * sin(pi * t0)
                z1 = 0.58 - 0.26 * sin(pi * t1)
                rod((x0, y, z0), (x1, y, z1), 0.038, rope, 5)
    # Harbour lantern post + pennant on pier head north corner (-X, +Y) so ferry side (-X, -Y) stays open!
    hx, hy = -L * 0.47, W * 0.44
    cone(hx, hy, 0.5, 3.15, 0.13, 0.095, tar, 8)
    block(hx + 0.36, hy, 2.96, 0.88, 0.10, 0.10, tar_mid, 0.01)
    beam((hx + 0.05, hy, 2.45), (hx + 0.55, hy, 2.94), 0.07, drift)
    with local(hx + 0.72, hy, 2.74, yaw=pi * 0.5):
        lantern(0, 0, 0, arm=0.0)
    pennant(hx, hy, 3.06, length=0.95, h=0.38, yaw=0.12, c=teal)
    pennant(hx, hy, 2.58, length=0.72, h=0.28, yaw=-0.08, c=sail_red)
    # Cargo props neatly tucked at shore-north edge (+X, +Y), leaving center walkable
    barrel(L * 0.38, W * 0.30, 0.03, 0.26, 0.62, oak)
    rope_coil(-L * 0.38, W * 0.26, 0.03, 0.28, 3)
    return None


# ============================================================================
# 5. ROPE SUSPENSION BRIDGE (spans wet sandbar channels)
# ============================================================================
def isles_rope_bridge():
    """Pirate driftwood & hemp-rope suspension bridge (9.6 m long along X, 2.3 m clear walkway).
    Low coastal arch/catenary deck rising from z = 0.05 at ends to z = 0.38 mid-span so players
    can walk smoothly onto it from wet sandbars. Heavy tarred pylons buried -1.35 m."""
    L = 9.6
    W = 2.35
    pylon_x = L * 0.46
    pylon_y = W * 0.5 + 0.22

    def deck_z(x):
        # Gentle low camber rising slightly above shallow waves (0.10 at ends -> 0.42 center)
        u = x / (L * 0.5)
        return 0.10 + 0.32 * (1.0 - min(1.0, u * u))

    # Four sturdy end pylons on sand-gold stone cairn footings
    for sx in sides:
        for sy in sides:
            px, py = sx * pylon_x, sy * pylon_y
            rock_chunk(px, py, -0.35, 0.56, 0.54, 0.65, sand, subdiv=1, roughness=0.18, seed_off=px + py)
            cone(px, py, -1.35, 2.35, 0.18, 0.14, tar, 8)
            add(harbor.ring(1.92, 0.18, 0.045, "Lash", rope, 10, 4, px, py))
            add(harbor.ring(1.15, 0.18, 0.04, "Lash", rope, 10, 4, px, py))
            # Anchoring back-stay guy rope aimed cleanly into the stake head
            ax, ay = px + sx * 1.05, py + sy * 0.22
            rod((px, py, 2.02), (ax, ay, 0.16), 0.045, rope, 5)
            cone(ax, ay, -0.75, 0.26, 0.095, 0.08, tar_mid, 6)
        # End threshold sill beam under planks
        block(sx * pylon_x, 0, deck_z(sx * pylon_x) - 0.12, 0.24, W + 0.5, 0.20, tar_mid, 0.015)
    # Intermediate stub tidal pilings under deck so bridge feels anchored in the shoal
    for mx in (-2.2, 2.2):
        for sy in sides:
            cone(mx, sy * (W * 0.44), -1.45, deck_z(mx) - 0.08, 0.13, 0.11, tar, 7)
        block(mx, 0, deck_z(mx) - 0.12, 0.18, W + 0.10, 0.16, tar_mid)
    # Dual bottom cable stringers & uneven weathered driftwood deck planks
    n_planks = 22
    dx = L / n_planks
    for k in range(n_planks):
        px = -L * 0.5 + (k + 0.5) * dx
        pz = deck_z(px)
        # Local slope pitch along X -> rotation around Y
        dz_dx = (deck_z(px + 0.15) - deck_z(px - 0.15)) / 0.30
        col = drift_lt if k % 3 == 0 else (drift if k % 3 == 1 else drift_dk)
        with local(px, rand(-0.03, 0.03), pz + rand(-0.01, 0.01), roll=-atan2(dz_dx, 1.0)):
            block(0, 0, 0, dx - 0.045, W + rand(-0.10, 0.10), 0.095, col, 0.01)
    # Catenary upper hand-ropes, mid guide-ropes & vertical rope hangers
    segs = 10
    for sy in sides:
        ry = sy * pylon_y
        for j in range(segs):
            t0, t1 = j / segs, (j + 1) / segs
            x0 = -pylon_x + 2 * pylon_x * t0
            x1 = -pylon_x + 2 * pylon_x * t1
            z0 = 1.92 - 0.62 * sin(pi * t0)
            z1 = 1.92 - 0.62 * sin(pi * t1)
            rod((x0, ry, z0), (x1, ry, z1), 0.052, rope, 6)
            # Lower side-cable following plank edge
            rod((x0, ry * 0.92, deck_z(x0) + 0.12), (x1, ry * 0.92, deck_z(x1) + 0.12), 0.042, rope, 5)
            # Vertical rope hangers every segment
            if 0 < j < segs:
                rod((x0, ry, z0), (x0, ry * 0.92, deck_z(x0) + 0.06), 0.028, rope, 4)
    # Hanging lanterns & faded-red pennants on opposite entrance pylons
    for sx, sy, c_flag in ((-1, 1, sail_red), (1, -1, teal)):
        px, py = sx * pylon_x, sy * pylon_y
        with local(px, py - sy * 0.22, 1.78, yaw=0.0):
            lantern(0, 0, 0, arm=0.0)
        pennant(px, py, 2.28, length=0.78, h=0.32, yaw=0.18 if sx < 0 else pi - 0.18, c=c_flag)
    return None


# ============================================================================
# 6. SKULL-ROCK FORTRESS (HERO LANDMARK — replaces FortHouse + FortSkulls)
# ============================================================================
def _cannon(x, y, z, yaw=0.0, scale=1.0):
    """Stubby wrought-iron pirate fortress cannon pointing along local -Y."""
    with local(x, y, z, yaw=yaw):
        # Breech knob & tapered barrel along -Y
        rod((0, 0.35 * scale, 0), (0, -0.95 * scale, 0.04 * scale), 0.19 * scale, iron, 8)
        ball(0, 0.42 * scale, 0, 0.14 * scale, 0.14 * scale, 0.14 * scale, iron, subdiv=1, n=0.02)
        # Muzzle ring & mid reinforcing band
        with local(0, -0.92 * scale, 0.04 * scale, pitch=pi * 0.5):
            add(harbor.ring(0, 0.22 * scale, 0.045 * scale, "Muzzle", iron, 10, 4))
        with local(0, -0.15 * scale, 0.01 * scale, pitch=pi * 0.5):
            add(harbor.ring(0, 0.22 * scale, 0.035 * scale, "Band", brass, 10, 4))
        # Dark wooden naval carriage cheek
        block(0, 0.05 * scale, -0.22 * scale, 0.44 * scale, 0.72 * scale, 0.28 * scale, tar_mid)


def isles_skull_fortress():
    """Hero Landmark: Skull-Rock Fortress — stone bastion walls grown out of a craggy sea stack,
    an original sea-carved skull rock face facing -Y (Godot +Z), cannon embrasures, wooden
    pirate hoardings, captain's lookout turret & tattered war-pennant. Budget <= 9000 tris."""
    # 1. Sea-stack rock foundation & craggy shoulders (kept behind y = -1.35 so skull mouth stays open!)
    rock_chunk(0.0, 1.65, 1.35, 4.85, 2.35, 3.65, sand, subdiv=2, roughness=0.20, seed_off=1.3)
    rock_chunk(-3.85, 0.55, 0.95, 2.35, 2.45, 3.25, stone_dk, subdiv=2, roughness=0.24, seed_off=2.7)
    rock_chunk(3.85, 0.55, 0.95, 2.35, 2.45, 3.25, stone_dk, subdiv=2, roughness=0.24, seed_off=4.1)
    # Dark wet tidal basalt base boulders around front flanks (clear of central mouth doorway!)
    for bx, by, rx, ry, rz, s in (
        (-4.55, -1.05, 1.55, 1.35, 1.85, 5.1), (4.55, -1.05, 1.55, 1.35, 1.85, 6.2),
        (-2.55, -1.85, 0.95, 0.88, 1.25, 7.3), (2.55, -1.85, 0.95, 0.88, 1.25, 8.4),
        (0.0, 2.95, 3.65, 1.55, 2.85, 9.5),
    ):
        rock_chunk(bx, by, -0.35, rx, ry, rz, basalt, subdiv=1, roughness=0.22, seed_off=s)

    # 2. ORIGINAL SEA-CARVED SKULL ROCK FACE (facing -Y toward courtyard & camera!)
    # High weathered limestone cranium dome rising above the cliff face + sea-eroded crown ledges
    rock_chunk(0.0, 0.05, 5.25, 2.95, 2.15, 2.08, sand_lt, subdiv=2, roughness=0.17, flat_top=True, seed_off=11.0)
    rock_chunk(-1.35, -0.35, 5.55, 1.25, 1.35, 1.15, sand, subdiv=2, roughness=0.20, seed_off=12.2)
    rock_chunk(1.35, -0.35, 5.55, 1.25, 1.35, 1.15, sand, subdiv=2, roughness=0.20, seed_off=13.4)
    # Heavy overhanging sculpted brow ridge across forehead (casts strong shadow into eye caves!)
    for bx, bz, bw, bd, bh, yaw in (
        (0.0, 4.78, 3.85, 1.05, 0.68, 0.0),
        (-1.45, 4.62, 1.65, 1.12, 0.62, 0.16),
        (1.45, 4.62, 1.65, 1.12, 0.62, -0.16),
    ):
        block(bx, -2.02, bz, bw, bd, bh, sand_lt, 0.08, yaw=yaw)
    # Central nasal bridge column between the two eye caves
    block(0.0, -2.08, 3.72, 0.72, 0.95, 1.48, sand, 0.06)
    # Cheekbone & temple rock buttresses framing the eye sockets cleanly
    for s in sides:
        # Outer temple pillar
        block(s * 2.25, -1.88, 3.65, 0.85, 1.15, 1.95, sand, 0.08, yaw=-s * 0.22)
        # Sculpted zygomatic cheekbone ledge curving under each eye socket
        block(s * 1.48, -2.06, 2.72, 1.55, 0.96, 0.68, sand_lt, 0.07, yaw=-s * 0.18)
        # Jaw side cheek wall descending to ground flanking the arched sally-port
        block(s * 1.72, -1.86, 1.25, 1.15, 1.25, 2.65, sand, 0.07, yaw=-s * 0.12)
        # Deep dark shadowed recessed eye socket cavities!
        block(s * 1.18, -1.78, 3.72, 1.22, 0.88, 1.18, basalt)
        block(s * 1.18, -1.42, 3.72, 1.05, 0.45, 1.02, tar)
    # Pirate lookout wooden sill + glowing warm brazier inside the east (+X) eye cave!
    block(1.18, -2.18, 3.12, 1.18, 0.42, 0.14, tar_mid, 0.015)
    cone(1.18, -2.12, 3.18, 3.42, 0.22, 0.30, iron, 7)
    ball(1.18, -2.12, 3.52, 0.22, 0.22, 0.26, lamp_glow, subdiv=1, n=0.08)
    # Crossed timber lookout bar inside west (-X) eye cave
    rod((-1.62, -2.08, 3.22), (-0.75, -2.08, 4.18), 0.065, drift_dk, 6)
    # Eroded inverted-V nasal cavern below nasal bridge
    block(0.0, -1.82, 2.55, 0.78, 0.72, 0.86, tar)
    with local(0.0, -2.12, 2.92):
        for s in sides:
            beam((0, 0, 0.26), (s * 0.48, 0, -0.45), 0.28, sand, 0.42)
    # Shadowed arched fortress gateway (skull mouth) + jagged stalactite stone teeth above!
    block(0.0, -1.48, 1.08, 2.25, 1.05, 2.25, tar)
    pirate_door(0.0, -1.78, 0.0, w=1.68, h=1.98, paint=teal_dk, trim=tar, double=True)
    # Stone threshold steps leading out from gateway
    block(0.0, -2.42, -0.02, 2.55, 0.95, 0.56, stone_dk, 0.03)
    block(0.0, -2.75, -0.18, 2.35, 0.55, 0.42, sand, 0.025)
    # Five jagged carved stone teeth overhanging the mouth arch!
    for tx, th, tw in ((-0.88, 0.52, 0.32), (-0.44, 0.64, 0.34), (0.0, 0.56, 0.36), (0.44, 0.66, 0.34), (0.88, 0.50, 0.32)):
        block(tx, -2.18, 2.22 - th * 0.35, tw, 0.44, th, sand_lt, 0.03)

    # 3. STONE FORTRESS CURTAIN WALLS & CANNON EMBRASURES (grown out of left & right rock shoulders)
    for s in sides:
        wx = s * 3.72
        # Main dressed ashlar curtain wall + angled corner bastion buttress
        block(wx, -0.92, 2.75, 2.45, 2.15, 3.85, sand, 0.04)
        block(s * 4.78, -0.52, 2.45, 1.15, 2.45, 3.65, stone_dk, 0.05)
        # Decorative stone string course & battlements (merlons) along top z = 4.75
        block(wx, -0.92, 4.68, 2.65, 2.32, 0.22, sand_lt, 0.025)
        for mx in (-0.82, 0.0, 0.82):
            block(wx + mx, -1.96, 5.14, 0.56, 0.34, 0.72, sand_lt, 0.025)
        # Recessed dark cannon embrasure opening + iron pirate cannon poking out!
        block(wx, -1.98, 3.15, 1.05, 0.32, 0.95, tar)
        block(wx, -2.06, 3.68, 1.24, 0.34, 0.20, sand_lt, 0.02)
        block(wx, -2.06, 2.62, 1.24, 0.34, 0.20, sand_lt, 0.02)
        _cannon(wx, -2.08, 3.06, yaw=-s * 0.14, scale=0.88)

    # 4. WOODEN PIRATE HOARDINGS (cantilevered tar-black fighting galleries over battlements!)
    # West (-X) overhanging timber hoarding gallery
    with local(-3.72, -1.15, 4.95):
        # Cantilevered diagonal corbel beams under gallery floor
        for cx in (-1.05, 0.0, 1.05):
            beam((cx, -0.65, -0.78), (cx, -1.42, 0.05), 0.14, tar)
        block(0, -0.35, 0.08, 2.78, 2.35, 0.18, drift, 0.015)
        # Tar-black plank hoarding wall with narrow embrasure slits
        block(0, -1.42, 0.68, 2.74, 0.14, 1.12, tar_mid, 0.015)
        for sx in (-1.34, 1.34):
            block(sx, -0.35, 0.68, 0.14, 2.25, 1.12, tar_mid, 0.015)
        for px in (-1.28, -0.42, 0.42, 1.28):
            block(px, -1.42, 1.00, 0.15, 0.15, 1.84, tar)
        # Teal trim board & sloped faded-red patched shed roof
        block(0, -1.48, 0.18, 2.82, 0.10, 0.22, teal)
        sail_awning(-1.46, 1.46, 0.85, -1.62, 2.48, 1.94, stripes=4)
        lantern(-1.28, -1.52, 1.56, arm=0.22)

    # East (+X) elevated Captain's Timber Watch-Hoarding Tower crowning the sea stack!
    with local(3.55, -0.45, 4.95):
        for cx in (-0.95, 0.0, 0.95):
            beam((cx, -0.95, -0.75), (cx, -1.55, 0.05), 0.14, tar)
        block(0, -0.25, 0.08, 2.55, 2.45, 0.20, drift, 0.015)
        # Timber cabin turret walls
        block(0, -0.20, 1.18, 2.28, 2.18, 2.05, tar_mid, 0.02)
        for s in sides:
            for t in sides:
                block(s * 1.14, -0.20 + t * 1.09, 1.18, 0.18, 0.18, 2.12, tar, 0.015)
        shutter_window(0.0, -1.30, 1.28, yaw=0.0, w=0.86, h=0.88, paint=teal)
        porthole(1.16, -0.20, 1.28, yaw=pi * 0.5, r=0.34)
        lantern(-0.88, -1.35, 1.65, arm=0.22)
        # Pitched tar-shingle roof over watch turret
        with local(0, -0.20, 0):
            timber_roof(2.95, 2.75, 2.18, 1.28, color=tar, ridge_c=sail_red, rows=3, tile_w=0.72)
        # Tall crooked pirate war-mast + tattered faded-red swallowtail banner!
        rod((0.75, 0.55, 2.85), (0.88, 0.62, 5.15), 0.085, drift_dk, 7)
        pennant(0.86, 0.62, 5.02, length=1.65, h=0.68, yaw=-0.28, c=sail_red)
        pennant(0.84, 0.60, 4.22, length=1.12, h=0.42, yaw=-0.12, c=teal)

    # 5. Upper wooden catwalk bridge linking west hoarding across the skull crown to east turret!
    for k in range(8):
        px = -2.25 + k * 0.64
        block(px, 0.25, 6.22, 0.54, 1.35, 0.10, drift if k % 2 else drift_lt)
    rod((-2.35, -0.35, 6.95), (2.25, -0.35, 6.95), 0.055, rope, 5)
    for px in (-2.25, -0.75, 0.75, 2.25):
        cone(px, -0.35, 6.10, 7.12, 0.075, 0.065, tar, 6)

    # Barrels & crate flanking the skull mouth steps
    barrel(-2.05, -2.42, 0.0, 0.27, 0.64, oak)
    barrel(2.08, -2.35, 0.0, 0.25, 0.58, tar_mid)
    return 0.0, -3.15


# ============================================================================
# 7. FORT BASTION WALL SEGMENT (replaces smooth grey FortCliff ring)
# ============================================================================
def isles_fort_bastion():
    """Sea-stack stone curtain wall segment with cannon embrasure, merlons & timber hoarding.
    Hugs steep Skull Island cliff edges (buried -2.0 m)."""
    # Craggy sand-gold rock base supporting the bastion
    rock_chunk(-1.25, 0.15, 0.35, 2.25, 1.85, 2.35, sand, subdiv=2, roughness=0.22, seed_off=14.0)
    rock_chunk(1.35, 0.20, 0.25, 2.15, 1.78, 2.25, stone_dk, subdiv=2, roughness=0.24, seed_off=15.5)
    # Stone parapet wall grown out of the rock
    block(0.0, 0.0, 1.95, 5.15, 1.75, 2.65, sand, 0.04)
    block(0.0, 0.0, 3.28, 5.38, 1.92, 0.20, sand_lt, 0.025)
    # Left stone merlons & dark cannon embrasure
    for mx in (-2.05, -0.45, 2.05):
        block(mx, -0.78, 3.74, 0.85, 0.36, 0.76, sand_lt, 0.025)
    block(-1.25, -0.82, 2.38, 0.96, 0.34, 0.88, tar)
    _cannon(-1.25, -0.92, 2.30, yaw=0.08, scale=0.82)
    # Right cantilevered wooden hoarding bay with faded-red awning roof
    with local(1.18, -0.15, 3.38):
        for cx in (-0.92, 0.0, 0.92):
            beam((cx, -0.42, -0.68), (cx, -1.18, 0.05), 0.12, tar)
        block(0, -0.15, 0.06, 2.35, 1.95, 0.14, drift, 0.015)
        block(0, -1.12, 0.56, 2.32, 0.12, 0.96, tar_mid, 0.015)
        block(0, -1.18, 0.14, 2.38, 0.08, 0.18, teal)
        for px in (-1.08, 0.0, 1.08):
            block(px, -1.12, 0.86, 0.14, 0.14, 1.58, tar)
        sail_awning(-1.22, 1.22, 0.72, -1.32, 2.15, 1.68, stripes=3)
    barrel(0.25, 0.12, 3.38, 0.24, 0.56, oak)
    return None


# ============================================================================
# 8. COASTAL SEA-STACK ROCK OUTCROP (replaces generic smooth cliff/atoll rocks)
# ============================================================================
def isles_sea_stack():
    """Layered, sea-eroded sand-gold limestone & wet tidal basalt sea-stack spire cluster."""
    # Main craggy angular limestone spire + upper strata cap
    rock_chunk(0.0, 0.15, 1.65, 1.68, 1.45, 2.75, sand, subdiv=2, roughness=0.28, flat_top=True, seed_off=21.0)
    rock_chunk(0.18, 0.22, 3.25, 1.38, 1.18, 1.25, sand_lt, subdiv=2, roughness=0.25, flat_top=True, seed_off=26.3)
    # Flanking sea-worn buttress crags & undercut wet basalt tidal skirt
    rock_chunk(-1.52, -0.28, 0.65, 1.28, 1.15, 1.95, stone_dk, subdiv=2, roughness=0.28, seed_off=22.4)
    rock_chunk(1.48, 0.35, 0.82, 1.32, 1.22, 2.15, sand, subdiv=2, roughness=0.26, seed_off=23.8)
    rock_chunk(-0.55, -1.12, -0.25, 1.35, 1.02, 1.38, basalt, subdiv=2, roughness=0.24, seed_off=25.1)
    rock_chunk(0.95, -0.95, -0.35, 1.15, 0.95, 1.25, basalt, subdiv=1, roughness=0.24, seed_off=27.7)
    # Small weathered timber wreck-spar wedged into the top rock cleft for coastal scale
    rod((0.45, 0.05, 3.65), (1.15, -0.45, 4.65), 0.065, drift_dk, 6)
    return None


# ============================================================================
# 9. PALM-THATCH BEACH HUT (for Đảo Dừa Gãy camp & shipwreck cove)
# ============================================================================
def _thatch_hip_roof(w, d, eave_z, rise, tiers=4):
    """Thick layered golden palm-thatch hipped roof with overhanging jagged frond skirts."""
    ridge_l = max(0.8, w - d * 0.72)
    for k in range(tiers):
        t0 = k / tiers
        t1 = (k + 1.08) / tiers
        z0 = eave_z + rise * t0
        z1 = eave_z + rise * min(1.0, t1)
        wx0 = w * 0.5 * (1.0 - t0) + ridge_l * 0.5 * t0
        wy0 = d * 0.5 * (1.0 - t0) + 0.14 * t0
        wx1 = w * 0.5 * (1.0 - min(1.0, t1)) + ridge_l * 0.5 * min(1.0, t1)
        wy1 = d * 0.5 * (1.0 - min(1.0, t1)) + 0.12 * min(1.0, t1)
        col = thatch_lt if k == tiers - 1 else (thatch if k % 2 else thatch_dk)
        # Main faceted hip tier shell
        pts = [
            (-wx0, -wy0, z0), (wx0, -wy0, z0), (wx0, wy0, z0), (-wx0, wy0, z0),
            (-wx1, -wy1, z1), (wx1, -wy1, z1), (wx1, wy1, z1), (-wx1, wy1, z1),
        ]
        add(kit.hexa(pts, "ThatchTier", kit.jitter(col, 0.08)))
        # Overlapping ragged palm-frond tufts sticking out along lower lip of each tier
        n_x = max(3, int(round(wx0 * 2.4)))
        for s in sides:
            for i in range(n_x):
                u = -1.0 + 2.0 * (i + 0.5) / n_x
                fx = u * (wx0 - 0.18)
                fy = s * (wy0 + 0.04)
                block(fx, fy, z0 - 0.02 + rand(-0.04, 0.04),
                      (wx0 * 1.9 / n_x) + 0.06, 0.28, 0.14,
                      kit.jitter(thatch_lt if i % 2 else thatch, 0.10),
                      pitch=-s * 0.42 + rand(-0.08, 0.08), yaw=rand(-0.06, 0.06))
        n_y = max(2, int(round(wy0 * 2.2)))
        for s in sides:
            for i in range(n_y):
                u = -1.0 + 2.0 * (i + 0.5) / n_y
                fx = s * (wx0 + 0.04)
                fy = u * (wy0 - 0.18)
                with local(fx, fy, z0 - 0.02 + rand(-0.04, 0.04), roll=s * 0.44 + rand(-0.08, 0.08), yaw=rand(-0.06, 0.06)):
                    block(0, 0, 0, 0.30, (wy0 * 1.9 / n_y) + 0.06, 0.14,
                          kit.jitter(thatch if i % 2 else thatch_lt, 0.10))
    # Crossed driftwood ridge pole & lashed thatch cap
    rod((-ridge_l * 0.5 - 0.42, 0, eave_z + rise + 0.04),
        (ridge_l * 0.5 + 0.42, 0, eave_z + rise + 0.04), 0.09, drift_dk, 7)
    for sx in sides:
        for sy in sides:
            rod((sx * (ridge_l * 0.5 + 0.08), sy * 0.42, eave_z + rise - 0.22),
                (sx * (ridge_l * 0.5 + 0.08), -sy * 0.26, eave_z + rise + 0.42), 0.055, drift, 5)


def isles_beach_hut():
    """Breezy tropical palm-thatch pirate beach hut on driftwood stilts, woven half-walls,
    sailcloth side flap, hanging lantern, rum barrels & teal loot chest."""
    deck_z = 0.62
    stilt_deck(4.45, 3.85, deck_z, depth_below=-1.15, cols_x=3, cols_y=3, brace=False)
    # Crooked driftwood corner & mid posts supporting the heavy palm-thatch roof
    post_h = 2.28
    for sx in sides:
        for sy in sides:
            rod((sx * 1.98, sy * 1.65, deck_z - 0.05),
                (sx * 1.92 + rand(-0.04, 0.04), sy * 1.60, deck_z + post_h + 0.08), 0.115, drift_dk, 7)
            add(harbor.ring(deck_z + post_h - 0.06, 0.13, 0.035, "Lash", rope, 8, 4, sx * 1.92, sy * 1.60))
    # Eave timber beams
    for sy in sides:
        rod((-2.15, sy * 1.60, deck_z + post_h), (2.15, sy * 1.60, deck_z + post_h), 0.095, drift, 7)
    for sx in sides:
        rod((sx * 1.92, -1.80, deck_z + post_h), (sx * 1.92, 1.80, deck_z + post_h), 0.095, drift, 7)
    # Rear woven-reed / bamboo wall + half-height side walls (keeps hut airy & open to camera!)
    for k in range(11):
        rx = -1.82 + k * 0.364
        rod((rx, 1.60, deck_z + 0.04), (rx, 1.60, deck_z + post_h - 0.04), 0.075,
            thatch_lt if k % 2 else drift_lt, 6)
    block(0, 1.60, deck_z + 1.15, 3.88, 0.08, 0.12, tar_mid)
    for sx in sides:
        for k in range(8):
            ry = -1.35 + k * 0.40
            rod((sx * 1.92, ry, deck_z + 0.04), (sx * 1.92, ry, deck_z + 1.02), 0.07,
                drift_lt if k % 2 else thatch, 6)
        rod((sx * 1.92, -1.55, deck_z + 1.04), (sx * 1.92, 1.60, deck_z + 1.04), 0.065, tar_mid, 6)
    # Thick golden palm-thatch hipped roof with deep tropical eaves
    _thatch_hip_roof(5.45, 4.75, deck_z + post_h - 0.14, 1.85, tiers=4)
    # Faded-red & ochre sailcloth sun-canopy projecting cleanly forward past the front-right eave!
    for px in (0.45, 2.15):
        rod((px, -2.95, -0.45), (px + 0.05, -2.92, deck_z + 1.74), 0.075, drift_dk, 6)
    sail_awning(0.38, 2.22, -2.18, -3.02, deck_z + 2.12, deck_z + 1.76, stripes=3)
    # Front plank stairs
    stairs(-0.65, -1.94, deck_z, -2.55, 0.04, w=1.35, steps=3)
    # Hanging lantern under front-left eave + pirate interior storytelling props
    lantern(-1.25, -1.62, deck_z + post_h - 0.25, arm=0.18)
    barrel(-1.28, 0.85, deck_z + 0.06, 0.27, 0.64, oak)
    barrel(-0.72, 1.05, deck_z + 0.06, 0.25, 0.58, drift_dk)
    # Teal painted sea-chest on right side of deck
    with local(0.95, 0.82, deck_z + 0.06, yaw=-0.22):
        block(0, 0, 0.28, 1.02, 0.58, 0.52, teal, 0.02)
        block(0, 0, 0.56, 1.06, 0.60, 0.14, teal_dk, 0.02)
        for sx in (-0.36, 0.36):
            block(sx, 0, 0.34, 0.08, 0.64, 0.64, brass)
    rope_coil(1.32, -0.78, deck_z + 0.06, 0.28, 3)
    return -0.65, -2.62


# ============================================================================
# 10. SHIPWRECK BOW HULL PIECE (replaces intact WreckLarge in Vịnh Xác Tàu)
# ============================================================================
def isles_wreck_bow():
    """Shattered listing pirate galleon bow half-hull: curved tar-black & driftwood strakes,
    jagged broken ribs at midships snap, bowsprit with shredded red sailcloth & stub foremast."""
    # Roll listing 18 deg and pitch prow dramatically up out of the lagoon water
    with local(0, 0, 0.95, roll=-0.16, pitch=0.26):
        # Hull stations from prow (-X = -4.3) to jagged midships tear (+X = +2.8)
        # (x, half_beam, keel_z, deck_z)
        stations = [
            (-4.35, 0.14, 0.15, 2.85),
            (-3.25, 1.18, -0.95, 2.48),
            (-1.95, 1.96, -1.55, 2.15),
            (-0.45, 2.34, -1.85, 1.98),
            (1.15, 2.38, -1.92, 1.92),
            (2.65, 2.22, -1.88, 1.95),
        ]

        def hull_pt(idx, side, t):
            x, hb, kz, dz = stations[idx]
            # t = 0 at keel, t = 1 at gunwale
            y = side * hb * (t ** 0.56)
            z = kz + (dz - kz) * (t ** 1.15)
            return Vector((x, y, z))

        # Heavy tar-black keel timber extending into seabed
        for i in range(1, len(stations)):
            beam(hull_pt(i - 1, 1, 0), hull_pt(i, 1, 0), 0.30, tar, 0.34)
        # Clinker hull strakes (skip some rear-upper strakes to create jagged shipwreck tear!)
        n_strakes = 6
        for i in range(1, len(stations)):
            for s in sides:
                for j in range(n_strakes):
                    if i == len(stations) - 1 and ((s > 0 and j >= 3) or (s < 0 and j == 4)):
                        continue
                    t0, t1 = j / n_strakes, (j + 0.96) / n_strakes
                    a0, a1 = hull_pt(i - 1, s, t0), hull_pt(i, s, t0)
                    b1, b0 = hull_pt(i, s, t1), hull_pt(i - 1, s, t1)
                    off = Vector((0, s * 0.09, -0.04))
                    col = teal_dk if j == n_strakes - 1 else (tar if j < 3 else (drift_dk if j % 2 else tar_mid))
                    quad_slab(a0, a1, b1, b0, off, col)
        # Raised brass-trimmed forecastle gunports on port & starboard sides
        for s in sides:
            for gx in (-1.65, -0.15):
                block(gx, s * 2.24, 1.42, 0.56, 0.22, 0.52, tar)
                block(gx, s * 2.32, 1.72, 0.62, 0.14, 0.10, brass)
        # Exposed curved driftwood ribs inside hull & poking jaggedly past the broken +X end!
        for i in range(1, len(stations)):
            for s in sides:
                for j in range(4):
                    t0, t1 = j / 4.0, (j + 1) / 4.0
                    p0, p1 = hull_pt(i, s, t0), hull_pt(i, s, t1)
                    beam(p0 + Vector((0, -s * 0.10, 0.04)), p1 + Vector((0, -s * 0.10, 0.04)), 0.15, drift)
        for rx_off, s, z_top in ((0.48, -1, 2.05), (0.92, -1, 1.25), (0.38, 1, 2.25), (0.98, 1, 1.02)):
            beam((2.55, s * 0.45, -1.65), (2.65 + rx_off, s * 1.98, z_top), 0.15, drift_lt)
        # Partially collapsed forecastle deck planks
        for k in range(10):
            px = -3.15 + k * 0.56
            if k >= 8 and k % 2 == 0:
                continue
            half_w = 1.72 if px > -1.5 else 1.02
            block(px, rand(-0.08, 0.08), 1.82 + (0.34 if px < -1.8 else 0.0),
                  0.48, half_w * 1.85, 0.11, drift if k % 2 else drift_dk, yaw=rand(-0.05, 0.05))
        # Dramatic jutting bowsprit spar + tattered faded-red & linen jib sail rags!
        rod((-3.25, 0, 2.35), (-7.15, 0, 4.35), 0.15, drift_dk, 8)
        rod((-5.45, -1.35, 3.45), (-5.45, 1.35, 3.55), 0.07, drift, 6)
        for sy, w_rag, h_rag, col in ((-0.78, 0.68, 1.55, sail_red), (0.05, 0.58, 1.25, linen), (0.76, 0.62, 1.65, sail_ochre)):
            quad_slab((-5.45, sy - w_rag * 0.5, 3.48), (-5.45, sy + w_rag * 0.5, 3.48),
                      (-5.25, sy + w_rag * 0.35, 3.48 - h_rag), (-5.62, sy - w_rag * 0.4, 3.48 - h_rag * 0.85),
                      (0.055, 0, 0), col)
        # Snapped splintered foremast + crooked yardarm + big tattered red mainsail remnant!
        cone(-0.85, 0, 1.55, 5.85, 0.24, 0.16, tar_mid, 8)
        rod((-0.85, -1.95, 4.95), (-0.85, 2.15, 4.05), 0.10, drift, 7)
        quad_slab((-0.82, -1.75, 4.85), (-0.82, 0.95, 4.32),
                  (-0.58, 0.72, 2.55), (-1.12, -1.48, 3.05), (0.06, 0, 0), sail_red)
        quad_slab((-0.80, 1.02, 4.30), (-0.80, 1.92, 4.10),
                  (-0.62, 1.75, 2.85), (-0.98, 0.95, 3.15), (0.055, 0, 0), sail_ochre)
        # Rigging lines from snapped mast to bowsprit & gunwales
        rod((-0.85, 0, 5.55), (-6.45, 0, 4.05), 0.035, rope, 5)
        rod((-0.85, 0, 5.25), (-2.45, -1.75, 2.25), 0.032, rope, 5)
        rod((-0.85, 0, 5.25), (-2.45, 1.75, 2.25), 0.032, rope, 5)
        # Brass prow figurehead/trim scroll
        block(-4.38, 0, 2.68, 0.58, 0.34, 0.72, brass, 0.04)
    # Submerged dark timber footing anchor to guarantee min_z <= -1.8 m
    cone(0, 0, -2.15, -0.35, 0.30, 0.24, tar, 6)
    return None


# ============================================================================
# 11. SHIPWRECK STERN CASTLE PIECE (replaces intact WreckSmall in Vịnh Xác Tàu)
# ============================================================================
def isles_wreck_stern():
    """Shattered listing pirate galleon stern castle: weathered tar-black hull with torn ribs,
    teal & brass stern gallery windows, crooked rudder, snapped mizzen mast & red pennant."""
    with local(0, 0, 0.15, roll=0.14, pitch=-0.28):
        # Stations from broken midships tear (-X = -2.6) to high transom stern (+X = +3.3)
        stations = [
            (-2.55, 2.12, -1.55, 1.38),
            (-1.15, 2.22, -1.58, 1.52),
            (0.35, 2.08, -1.45, 1.95),
            (1.85, 1.82, -1.18, 2.58),
            (3.15, 1.52, -0.78, 3.08),
        ]

        def stern_pt(idx, side, t):
            x, hb, kz, dz = stations[idx]
            y = side * hb * (t ** 0.55)
            z = kz + (dz - kz) * (t ** 1.15)
            return Vector((x, y, z))

        for i in range(1, len(stations)):
            beam(stern_pt(i - 1, 1, 0), stern_pt(i, 1, 0), 0.26, tar, 0.30)
        n_strakes = 6
        for i in range(1, len(stations)):
            for s in sides:
                for j in range(n_strakes):
                    # Torn planking on -X broken end
                    if i == 1 and ((s < 0 and j >= 3) or (s > 0 and j in (2, 4))):
                        continue
                    t0, t1 = j / n_strakes, (j + 0.96) / n_strakes
                    a0, a1 = stern_pt(i - 1, s, t0), stern_pt(i, s, t0)
                    b1, b0 = stern_pt(i, s, t1), stern_pt(i - 1, s, t1)
                    off = Vector((0, s * 0.08, -0.04))
                    col = teal_dk if j == n_strakes - 1 else (tar if j < 3 else (drift_dk if j % 2 else tar_mid))
                    quad_slab(a0, a1, b1, b0, off, col)
        # Exposed broken ribs sticking out of the torn -X bow-ward break
        for i in range(len(stations) - 1):
            for s in sides:
                for j in range(4):
                    p0, p1 = stern_pt(i, s, j / 4.0), stern_pt(i, s, (j + 1) / 4.0)
                    beam(p0 + Vector((0, -s * 0.09, 0.04)), p1 + Vector((0, -s * 0.09, 0.04)), 0.13, drift)
        for dx, s, zt in ((-0.55, -1, 1.55), (-0.88, 1, 1.15), (-0.42, 1, 1.72)):
            beam((-2.48, s * 0.55, -1.35), (-2.55 + dx, s * 1.85, zt), 0.13, drift_lt)
        # Transom stern wall + ornate teal & brass stern gallery windows!
        with local(3.12, 0, 0, yaw=pi * 0.5):
            panel([(-1.48, 0.25), (1.48, 0.25), (1.58, 3.08), (-1.58, 3.08)], 0, 0.24, tar_mid)
            block(0, -0.14, 3.08, 3.35, 0.26, 0.22, brass, 0.02)
            block(0, -0.14, 1.65, 3.18, 0.22, 0.18, teal, 0.015)
            # Three quarter-gallery windows (center broken dark, sides glazed)
            for wx, broken in ((-0.88, False), (0.0, True), (0.88, False)):
                block(wx, -0.15, 2.38, 0.66, 0.16, 0.88, brass, 0.015)
                block(wx, -0.18, 2.38, 0.52, 0.10, 0.74, tar if broken else glass)
            # Tilted brass stern lantern atop taffrail
            lantern(0.0, -0.35, 3.45, arm=0.22)
        # Crooked timber rudder hanging off sternpost
        block(3.48, 0.0, -0.25, 0.72, 0.14, 2.25, drift_dk, 0.02, yaw=0.28)
        # Quarterdeck planks & captain's helm wheel
        for k in range(7):
            px = -0.55 + k * 0.56
            block(px, 0, 1.98 + k * 0.14, 0.48, 3.15 - k * 0.10, 0.10, drift if k % 2 else drift_lt)
        # Broken mizzen mast stump + tattered pennant
        cone(0.55, 0, 1.85, 4.75, 0.18, 0.13, tar_mid, 8)
        pennant(0.55, 0, 4.58, length=1.35, h=0.52, yaw=0.25, c=sail_red)
        # Side gunwale rail & barrels sliding against tilted deck
        for s in sides:
            beam((0.35, s * 1.98, 2.42), (3.12, s * 1.52, 3.25), 0.14, tar)
        barrel(1.25, -0.95, 2.35, 0.26, 0.60, oak)
    cone(0, 0, -2.05, -0.45, 0.26, 0.20, tar, 6)
    return None


# ============================================================================
# 12. BEACH SHIPWRECK RIBCAGE (frames Vịnh Xác Tàu beach & replaces buried LagoonDock)
# ============================================================================
def isles_wreck_ribs():
    """Half-buried driftwood ship ribcage & broken keel timber embedded in beach sand,
    with clinging hull strakes, rusted iron anchor fluke & rope coil."""
    # Heavy curved tar-black keel timber half-sunk in sand
    for i in range(6):
        x = -2.35 + i * 0.94
        block(x, 0.0, -0.22 + 0.06 * abs(x), 0.98, 0.36, 0.78, tar, 0.025, yaw=0.05 * sin(i))
    # 7 sweeping curved driftwood ribs arcing upward like a ship skeleton
    for i in range(7):
        x = -2.25 + i * 0.75
        w_rib = 1.48 - 0.10 * abs(i - 3)
        h_rib = 1.85 - 0.14 * abs(i - 3)
        for s in sides:
            # Break a couple ribs short for organic wrecked silhouette
            segs = 3 if (i in (1, 5) and s < 0) else 4
            prev = Vector((x, s * 0.14, -0.35))
            for k in range(1, segs + 1):
                t = k / 4.0
                ny = s * w_rib * sin(t * pi * 0.62)
                nz = -0.30 + h_rib * (t ** 1.15) + rand(-0.04, 0.04)
                nxt = Vector((x + rand(-0.04, 0.04), ny, nz))
                beam(prev, nxt, 0.13, drift_lt if i % 2 else drift)
                prev = nxt
    # Clinging outer hull plank remnants along the +Y side ribs
    for rz, x0, x1, col in ((0.42, -2.15, 1.85, tar_mid), (0.86, -1.65, 1.35, drift_dk), (1.32, -0.95, 0.85, teal_dk)):
        block((x0 + x1) * 0.5, 1.32, rz, x1 - x0, 0.10, 0.32, col, 0.015, pitch=0.18)
    # Rusted iron anchor half-buried beside the ribs + weathered barrel & rope
    with local(-1.55, -1.15, 0.18, yaw=0.55, pitch=0.35):
        rod((0, 0, -0.2), (0, 0, 1.35), 0.075, iron, 6)
        rod((-0.52, 0, 1.12), (0.52, 0, 1.12), 0.06, drift_dk, 6)
        for s in sides:
            beam((0, 0, 0.05), (s * 0.58, 0, 0.42), 0.09, iron)
    rope_coil(1.35, -0.85, 0.0, 0.30, 3)
    barrel(0.62, -0.52, 0.0, 0.26, 0.60, oak)
    return None


# ============================================================================
# 13. ISLAND WAYSTONE SHRINE BEACON (replaces bare grey CylinderMesh at all 3 shrines)
# ============================================================================
def isles_shrine_beacon():
    """Carved sand-gold coral-stone maritime waystone shrine with teal compass band,
    wrought-iron ship-lantern housing & glowing faceted turquoise Aether crystal spire."""
    # Deep octagonal stepped coral-stone plinth (buried -0.85 m)
    cone(0, 0, -0.85, 0.24, 1.05, 0.98, stone_dk, 8)
    cone(0, 0, 0.24, 0.52, 0.86, 0.78, sand, 8)
    # Carved octagonal stone pedestal shaft with teal nautical inlay band & brass collars
    cone(0, 0, 0.52, 1.56, 0.54, 0.46, sand_lt, 8)
    cone(0, 0, 0.92, 1.18, 0.53, 0.51, teal, 8)
    add(harbor.ring(0.88, 0.53, 0.038, "BandLo", brass, 12, 4))
    add(harbor.ring(1.22, 0.51, 0.038, "BandHi", brass, 12, 4))
    # Four stone corner fins & rope-wrapped base cleats
    for k in range(4):
        a = k * pi * 0.5 + pi * 0.25
        with local(0, 0, 0, yaw=a):
            block(0.54, 0, 0.76, 0.26, 0.16, 0.62, sand, 0.02)
            block(0.76, 0, 0.36, 0.24, 0.18, 0.28, tar_mid, 0.015)
    # Heavy stone lantern table cap
    cone(0, 0, 1.56, 1.74, 0.62, 0.66, sand, 8)
    # Open wrought-iron maritime beacon cage (4 curved ribs + bronze top cap)
    for k in range(4):
        a = k * pi * 0.5
        rod((cos(a) * 0.44, sin(a) * 0.44, 1.72), (cos(a) * 0.38, sin(a) * 0.38, 2.48), 0.038, iron, 6)
    add(harbor.ring(2.48, 0.40, 0.042, "Crown", brass, 12, 4))
    cone(0, 0, 2.48, 2.86, 0.52, 0.06, teal_dk, 8)
    ball(0, 0, 2.90, 0.09, 0.09, 0.09, brass, subdiv=1, n=0.02)
    # Faceted glowing turquoise Aether crystal spire inside the lantern cage!
    cone(0, 0, 1.82, 2.12, 0.08, 0.23, crystal_glow, 6)
    cone(0, 0, 2.12, 2.44, 0.23, 0.05, crystal_glow, 6)
    # Coiled mooring rope tucked cleanly beside stone plinth step
    rope_coil(1.06, -0.86, 0.0, 0.24, 2)
    return None


# ============================================================================
# Build, verify, preview & contact sheet
# ============================================================================
builders = [
    isles_harbour_office,
    isles_stilt_house_a,
    isles_stilt_house_b,
    isles_port_pier,
    isles_rope_bridge,
    isles_skull_fortress,
    isles_fort_bastion,
    isles_sea_stack,
    isles_beach_hut,
    isles_wreck_bow,
    isles_wreck_stern,
    isles_wreck_ribs,
    isles_shrine_beacon,
]

BUDGETS = {
    "isles_skull_fortress": 9000,
}


def load_glb(name, pos=(0, 0, 0)):
    bpy.ops.import_scene.gltf(filepath=str(out / (name + ".glb")))
    o, = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    o.location = pos
    return o


def gallery(data):
    """Render full contact sheet of all 13 R5 Pirate Isles assets with 1.7 m red scale box."""
    kit.reset()
    right = Vector((14, 8, 0)).normalized()
    back = Vector((-8, 14, 0)).normalized()
    rows = [
        [("isles_harbour_office", -24), ("isles_stilt_house_a", -13), ("isles_stilt_house_b", -2),
         ("isles_beach_hut", 9), ("isles_shrine_beacon", 18)],
        [("isles_skull_fortress", -20), ("isles_fort_bastion", -5), ("isles_sea_stack", 6),
         ("isles_rope_bridge", 19)],
        [("isles_port_pier", -20), ("isles_wreck_bow", -4), ("isles_wreck_stern", 10),
         ("isles_wreck_ribs", 22)],
    ]
    for row, items in enumerate(rows):
        for name, col in items:
            z_lift = 1.05 if name == "isles_port_pier" else (0.75 if name in ("isles_wreck_bow", "isles_wreck_stern") else 0.0)
            pos = right * col + back * (16 - 17 * row) + Vector((0, 0, z_lift))
            load_glb(name, pos)
            info = data[name + ".glb"]
            if info["door"]:
                dx, dz = info["door"]
                kit.box(pos + Vector((dx - 0.15, -dz - 0.85, 0.85 - z_lift)), (0.48, 0.36, 1.7), "1.7m", red_ref)
            else:
                fw, fd = info["footprint"]
                kit.box(pos + Vector((-fw * 0.45, -fd * 0.5 - 0.85, 0.85 - z_lift)), (0.48, 0.36, 1.7), "1.7m", red_ref)
    # Render contact sheet directly into parent audit folder (C:/tmp/art-audit/b05_r5_isles/contact_sheet.png)
    old_audit = globals()["audit"]
    globals()["audit"] = audit.parent
    try:
        preview("contact_sheet", 9.0, True)
    finally:
        globals()["audit"] = old_audit


def preview(name, h, sheet=False):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.studio_light = "paint.sl"
    sh.show_object_outline = False
    sh.shadow_intensity = 0.27
    sc.view_settings.exposure = 0.43
    sh.color_type = "VERTEX"
    sh.show_shadows = sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.show_specular_highlight = False
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x = sc.render.resolution_y = 920
    sc.render.resolution_percentage = 100
    sc.display.render_aa = "16"
    eye = Vector((8, -14, 11))
    bpy.ops.object.camera_add(location=Vector((0, 0, h * 0.5)) + eye)
    cam = sc.camera = bpy.context.object
    cam.rotation_euler = (-eye).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    bpy.context.view_layer.update()
    coords = [cam.matrix_world.inverted() @ o.matrix_world @ v.co
              for o in sc.objects if o.type == "MESH" for v in o.data.vertices if v.co.z + o.location.z >= -0.2]
    bounds = [(min(p[k] for p in coords), max(p[k] for p in coords)) for k in range(2)]
    cam.data.ortho_scale = max(b - a for a, b in bounds) * 1.18
    cam.location += cam.rotation_euler.to_matrix() @ Vector([sum(pair) / 2 for pair in bounds] + [0])
    if sheet:
        w, hh = [b - a for a, b in bounds]
        cam.data.ortho_scale = w + 3.5
        sc.render.resolution_x = 3600
        sc.render.resolution_y = round(3600 * (hh + 3.5) / (w + 3.5))
    kit.box((0, 0, -0.06), (180, 180, 0.115), "Sand", C("C7BEA7"))
    sc.render.filepath = str(audit / (name + ".png"))
    bpy.ops.render.render(write_still=True)


def build(fn):
    name = fn.__name__
    kit.reset()
    parts.clear()
    rng.seed(name)
    entry = fn()
    # Center footprint X/Y cleanly unless pier/bridge already symmetric
    graph = bpy.context.evaluated_depsgraph_get()
    corners = [tuple(v) for o in parts for v in o.evaluated_get(graph).bound_box]
    axes = [[p[k] for p in corners] for k in (0, 1)]
    dx, dy = [-(max(a) + min(a)) * 0.5 for a in axes]
    for o in parts:
        o.data.transform(Matrix.Translation((dx, dy, 0)))
    if entry:
        entry = (entry[0] + dx, entry[1] + dy)
    mat = bpy.data.materials.new("Isles")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    col = nodes.new("ShaderNodeVertexColor")
    col.layer_name = "Col"
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.88
    mat.node_tree.links.new(col.outputs["Color"], shader.inputs["Base Color"])
    for o in parts:
        o.data.materials.append(mat)
    kit.finish(parts, (out / (name + ".glb")).as_posix(), ao_strength=0.52,
               ground_z=0.0, weather=weather_isles)
    me = bpy.context.active_object.data
    height = max(v.co.z for v in me.vertices)
    min_z = min(v.co.z for v in me.vertices)
    dims = [round(max(v.co[k] for v in me.vertices) - min(v.co[k] for v in me.vertices), 3) for k in (0, 1)]
    info = dict(
        footprint=dims,
        height=round(height, 3),
        min_z=round(min_z, 3),
        door=[round(entry[0], 3), round(-entry[1], 3)] if entry else None,
        tris=sum(len(p.vertices) - 2 for p in me.polygons),
    )
    print(name, info, flush=True)
    # Add 1.7 m scale box to individual preview for visual sanity check (not exported)
    ref_x = entry[0] - 0.15 if entry else -dims[0] * 0.5 - 0.8
    ref_y = entry[1] - 0.85 if entry else -dims[1] * 0.5 - 0.8
    kit.box((ref_x, ref_y, 0.85), (0.48, 0.36, 1.7), "1.7m", red_ref)
    preview(name, height)
    return info


def verify(name, info):
    budget = BUDGETS.get(name, 6000)
    raw = (out / (name + ".glb")).read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    assert len(doc["meshes"]) == len(doc["materials"]) == len(doc["nodes"]) == 1, f"{name}: mesh/mat/node count != 1"
    assert not doc.get("images") and not doc.get("textures"), f"{name}: unexpected textures"
    prim, = doc["meshes"][0]["primitives"]
    assert prim["material"] == 0 and set(prim["attributes"]) == {"POSITION", "NORMAL", "COLOR_0"}, f"{name}: attrs {prim['attributes']}"
    assert doc["accessors"][prim["indices"]]["count"] == 3 * info["tris"] <= 3 * budget, f"{name}: tris {info['tris']} > {budget}"
    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    lo, hi = pos["min"], pos["max"]
    assert lo[1] <= -0.35, f"{name}: plinth/stilts not buried enough (lo[1]={lo[1]})"
    print(f"Verified {name}: {info['tris']} tris (budget {budget}), footprint {info['footprint']}, h={info['height']}, min_z={info['min_z']}", flush=True)


if __name__ == "__main__":
    out.mkdir(parents=True, exist_ok=True)
    audit.mkdir(parents=True, exist_ok=True)
    names = [Path(s).stem for s in sys.argv[sys.argv.index("--") + 2:]]
    want_sheet = "sheet" in names
    names = [n for n in names if n != "sheet"]
    unknown = set(names) - {fn.__name__ for fn in builders}
    if unknown:
        raise ValueError("Unknown asset names: " + str(unknown))
    manifest = out / "manifest.json"
    data = json.loads(manifest.read_text()) if (names or want_sheet) and manifest.exists() else {}
    for fn in builders:
        if (not names and not want_sheet) or fn.__name__ in names:
            data[fn.__name__ + ".glb"] = build(fn)
            verify(fn.__name__, data[fn.__name__ + ".glb"])
            manifest.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
    if (want_sheet or not names) and all((out / (fn.__name__ + ".glb")).exists() and fn.__name__ + ".glb" in data for fn in builders):
        gallery(data)
