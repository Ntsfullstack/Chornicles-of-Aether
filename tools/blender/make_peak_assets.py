"""Original R4 Starlit Peak ("Đỉnh Tinh Tú") stylized environment assets.

blender -b --factory-startup --python tools/blender/make_peak_assets.py -- assets/custom/environment/peak [names...]

Conventions:
- Metres, real scale (player ~ 1.7 m, storey ~ 3 m, door ~ 1.2 x 2.2 m).
- Origin = footprint centre at ground (z = 0); front faces Blender -Y (= Godot +Z).
- Foundations extend >= 0.4 m below z = 0 (deeper for slope buildings/observatory).
- Single joined mesh, single vertex-color material ("Peak" bound to "Col"), no external textures, Cycles AO baked.
- Budgets: <= 6k tris per building/prop, <= 9k tris for landmark (peak_observatory).
"""
import json
import os
import struct
import sys
from contextlib import contextmanager
from math import atan2, cos, hypot, pi, sin, tau
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_harbor_assets as harbor  # noqa: E402
import make_river_assets as kit  # noqa: E402

out = Path(kit.out_dir).resolve()
audit = Path(os.environ.get("PEAK_PREVIEWS", "C:/tmp/art-audit/b04_r4_peak/previews"))
sheet_dir = Path(os.environ.get("PEAK_AUDIT", "C:/tmp/art-audit/b04_r4_peak"))
rng = kit.rng
rand = rng.uniform
C, mix, ramp = kit.srgb, kit.mix, kit.smooth01

# Starlit Peak palette: cool blue-grey granite, snow caps, midnight-blue & brass accents, pale-gold star inlays.
GRANITE_LIGHT = C("A0ABB8")
GRANITE_MID = C("7C8796")
GRANITE_DARK = C("5B6675")
GRANITE_DEEP = C("434B58")
MORTAR = C("464F5B")

SNOW_BRIGHT = C("EEF4FA")
SNOW_SHADE = C("CDDCEB")

MIDNIGHT_DEEP = C("1B2842")
MIDNIGHT_MID = C("2A3E66")
MIDNIGHT_LITE = C("3E5888")
SLATE_BLUE = C("495C76")

BRASS_DARK = C("866832")
BRASS_MID = C("B89248")
BRASS_BRIGHT = C("D6B260")
STAR_GOLD = C("F4E19F")

TIMBER_DARK = C("473B33")
TIMBER_MID = C("665649")
TIMBER_FROST = C("7F7266")

MIRROR_SILVER = C("D8ECFC")
GLASS_BLUE = C("5C87B2")
CLOTH_FROST = C("C8D3E0")
CLOTH_OCHRE = C("AB8E56")
IRON = C("333944")
LANTERN_WARM = C("F0C872")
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


def block(x, y, z, w, d, h, c=GRANITE_MID, b=0.0, pitch=0.0, yaw=0.0, jit=0.055):
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(kit.box((x, y, z), (w, d, h), "Block", col, pitch, yaw), b)


def beam(a, b_pt, w=0.14, c=TIMBER_MID, depth=None, b=0.015):
    va, vb = Vector(a), Vector(b_pt)
    v = vb - va
    with local(*((va + vb) * 0.5), yaw=atan2(v.y, v.x), roll=-atan2(v.z, hypot(v.x, v.y))):
        return block(0, 0, 0, v.length + 0.02, depth or w, w, c, b)


def rod(a, b_pt, r, c, n=8, jit=0.04):
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(harbor.rod(a, b_pt, r, "Rod", col, n), smooth_shade=True)


def cone(x, y, z0, z1, r0, r1, c, n=10, b=0.0, jit=0.045, yaw=0.0):
    col = kit.jitter(c, jit) if jit > 0.0 else c
    o = harbor.cyl(z0, z1, r0, r1, "Cyl", col, n, 0.0, 0.0)
    if yaw != 0.0:
        o.data.transform(Matrix.Rotation(yaw, 4, "Z"))
    o.data.transform(Matrix.Translation((x, y, 0.0)))
    return add(o, b, smooth_shade=(b == 0.0))


def torus_ring(z, major, minor, c, seg=24, minor_seg=6, x=0.0, y=0.0, jit=0.03):
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(harbor.ring(z, major, minor, "Ring", col, seg=seg, minor_seg=minor_seg, x=x, y=y), smooth_shade=True)


def poly_prism(pts_2d, z0, z1, c, b=0.02, jit=0.04):
    """Extrude a 2D polygon from z0 to z1."""
    bm = bmesh.new()
    lo = [bm.verts.new((x, y, z0)) for x, y in pts_2d]
    hi = [bm.verts.new((x, y, z1)) for x, y in pts_2d]
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)
    n = len(pts_2d)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(kit.obj_from_bmesh(bm, "Prism", col), b)


def oct_prism(x, y, z0, z1, r0, r1, c, n=8, b=0.025, phase=pi / 8, jit=0.045):
    """Tapered n-sided prism with crisp beveled edges."""
    bm = bmesh.new()
    lo = [bm.verts.new((x + cos(phase + tau * i / n) * r0, y + sin(phase + tau * i / n) * r0, z0)) for i in range(n)]
    hi = [bm.verts.new((x + cos(phase + tau * i / n) * r1, y + sin(phase + tau * i / n) * r1, z1)) for i in range(n)]
    bm.faces.new(list(reversed(lo)))
    bm.faces.new(hi)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    col = kit.jitter(c, jit) if jit > 0.0 else c
    return add(kit.obj_from_bmesh(bm, "Oct", col), b)


def star_inlay(x, y, z, r=0.14, thick=0.03, yaw=0.0, pitch=0.0, c=STAR_GOLD):
    """4-point stylized pale-gold star emblem (2 crossed diamond bars) facing local -Y or +Z."""
    with local(x, y, z, yaw=yaw, pitch=pitch):
        block(0, 0, 0, r * 2.0, thick, r * 0.42, c, b=0.0, jit=0.0)
        block(0, 0, 0, r * 0.42, thick, r * 2.0, c, b=0.0, jit=0.0)
        block(0, 0, 0, r * 0.72, thick * 1.15, r * 0.72, BRASS_BRIGHT, b=0.0, jit=0.0)


def arch_ring(radius, thick, depth, count, c_stone=GRANITE_LIGHT, c_key=STAR_GOLD, start_a=0.0, end_a=pi, b=0.02):
    """Build individual curved arch voussoirs in the local XZ plane (facing -Y/+Y)."""
    for i in range(count):
        t0 = start_a + (end_a - start_a) * i / count + 0.015
        t1 = start_a + (end_a - start_a) * (i + 1) / count - 0.015
        is_key = count >= 5 and i == count // 2 and abs((start_a + end_a) * 0.5 - pi * 0.5) < 0.2
        r_in = radius
        r_out = radius + thick * (1.26 if is_key else rand(0.95, 1.07))
        d_half = depth * (0.58 if is_key else 0.5)
        inner = [(r_in * cos(t), r_in * sin(t)) for t in (t0, t1)]
        outer = [(r_out * cos(t), r_out * sin(t)) for t in (t0, t1)]
        quad = [inner[0], inner[1], outer[1], outer[0]]
        corners = [Vector((px, -d_half, pz)) for px, pz in quad] + [Vector((px, d_half, pz)) for px, pz in quad]
        base_c = c_stone if not is_key else mix(c_stone, STAR_GOLD if c_stone[0] > c_stone[2] * 1.3 else SNOW_SHADE, 0.22)
        col = kit.jitter(base_c, 0.05)
        add(kit.hexa(corners, "Voussoir", col), b)
        if is_key and c_key is not None:
            tm = (t0 + t1) * 0.5
            rm = (r_in + r_out) * 0.5
            star_inlay(rm * cos(tm), -d_half - 0.015, rm * sin(tm), r=thick * 0.34, thick=0.03, c=c_key)


def stone_course_wall(w, d, z0, z1, courses, blocks_per_row, base_col=GRANITE_MID, b=0.018):
    """Box core mortar + staggered protruding granite ashlar blocks on front/back."""
    h = z1 - z0
    block(0, 0, (z0 + z1) * 0.5, w - 0.06, d - 0.06, h, MORTAR, b=0.01, jit=0.03)
    ch = h / courses
    for r in range(courses):
        cz = z0 + (r + 0.5) * ch
        off = 0.45 if r % 2 else 0.0
        step = w / blocks_per_row
        for k in range(blocks_per_row + 1):
            x0 = max(-w * 0.5, -w * 0.5 + (k - off) * step)
            x1 = min(w * 0.5, x0 + step)
            if x1 - x0 < 0.22:
                continue
            bw = (x1 - x0) - 0.04
            xm = (x0 + x1) * 0.5
            for sy in SIDES:
                block(xm, sy * (d * 0.5 - 0.04), cz, bw, 0.12 + rand(-0.015, 0.02), ch - 0.035,
                      kit.jitter(base_col, 0.08), b=b, jit=0.0)


def lantern(x, y, z, scale=1.0):
    """Small iron-and-brass mountain lantern with warm glow core."""
    with local(x, y, z):
        cone(0, 0, -0.22 * scale, -0.16 * scale, 0.09 * scale, 0.12 * scale, IRON, n=6, b=0.008)
        cone(0, 0, -0.16 * scale, 0.14 * scale, 0.10 * scale, 0.11 * scale, LANTERN_WARM, n=6, jit=0.0)
        for i in range(4):
            a = pi * 0.25 + tau * i / 4
            rod((cos(a) * 0.11 * scale, sin(a) * 0.11 * scale, -0.16 * scale),
                (cos(a) * 0.12 * scale, sin(a) * 0.12 * scale, 0.15 * scale), 0.015 * scale, IRON, n=5)
        cone(0, 0, 0.14 * scale, 0.28 * scale, 0.16 * scale, 0.03 * scale, IRON, n=6, b=0.008)
        cone(0, 0, 0.27 * scale, 0.33 * scale, 0.035 * scale, 0.02 * scale, BRASS_MID, n=6)


def rubble_pile(cx, cy, z0, count=5, spread=0.65, scale=1.0):
    for _ in range(count):
        a = rand(0, tau)
        dist = rand(0.08, spread)
        sx = rand(0.18, 0.36) * scale
        sy = rand(0.16, 0.32) * scale
        sz = rand(0.12, 0.26) * scale
        block(cx + cos(a) * dist, cy + sin(a) * dist, z0 + sz * 0.35, sx, sy, sz,
              mix(GRANITE_MID, GRANITE_DARK, rand(0, 0.6)), b=0.025,
              pitch=rand(-0.25, 0.25), yaw=rand(0, tau))


def weather_peak(snow_amount=0.85, preserve_mirror=False):
    """Cool granite mottling, subtle base frost/damp, crisp white snow caps on up-facing surfaces."""
    def _fn(co, nrm, c):
        # Preserve warm lantern cores, bright brass/pale-gold star inlays, deep blue lenses, and mirror glass
        is_gold = (c[0] > 0.28 and c[1] > 0.16 and c[0] > c[2] * 1.45)
        is_glass = (c[2] > 0.35 and c[2] > c[0] * 1.75)
        is_mirror = preserve_mirror and (c[2] > 0.62 and c[1] > 0.52 and c[0] > 0.45)
        if is_gold or is_glass or is_mirror:
            return c
        # Multi-scale cool stone/timber grain
        g1 = noise.noise(co * 0.85 + Vector((3.1, 7.4, 1.9)))
        g2 = noise.noise(co * 2.6 + Vector((11.2, 2.3, 5.7)))
        c = [min(1.0, max(0.0, x * (0.94 + 0.09 * g1 + 0.04 * g2))) for x in c]
        # Base ground contact darkening
        damp = 1.0 - ramp(-0.15, 0.55, co.z)
        c = mix(c, [x * 0.72 for x in c], damp * 0.45)
        # Up-facing snow caps: crisp white on ledges (nrm.z > 0.65), patchy wind-blown drifts on pitched roofs
        is_midnight = (c[2] > c[0] * 1.35 and c[2] < 0.35)
        if snow_amount > 0.0 and nrm.z > 0.52 and co.z > 0.05:
            drift = noise.noise(co * 1.25 + Vector((5.4, 9.1, 2.2)))
            thresh = 0.68 if is_midnight else 0.54
            up = ramp(thresh, 0.88, nrm.z + drift * 0.20)
            h_boost = 0.72 + 0.28 * ramp(0.4, 4.5, co.z)
            s_col = mix(SNOW_SHADE, SNOW_BRIGHT, 0.55 + 0.45 * ramp(0.60, 0.92, nrm.z))
            amt = snow_amount * (0.72 if is_midnight else 1.0)
            c = mix(c, s_col, up * amt * h_boost)
        return c
    return _fn


# ====================================================================
# 1. PEAK GUARDPOST (Abandoned mountain stone hut + timber watch platform)
# ====================================================================
def peak_guardpost():
    # Origin centered near footprint; stone hut on -X, timber watch platform on +X; front door faces -Y.
    # Deep foundation to -1.25 m to sit cleanly on the rocky slope near peak_guardpost.
    hut_cx, hut_cy = -1.35, 0.15
    hut_w, hut_d = 3.9, 3.7

    # Heavy granite plinth + deep skirt
    block(hut_cx, hut_cy, -0.45, hut_w + 0.42, hut_d + 0.42, 1.6, GRANITE_DARK, b=0.03)
    block(hut_cx, hut_cy, 0.36, hut_w + 0.52, hut_d + 0.52, 0.18, GRANITE_LIGHT, b=0.025)

    # Hut stone walls (core + corner quoins + stone courses)
    wall_h = 2.75
    wall_z0 = 0.42
    wall_z1 = wall_z0 + wall_h
    block(hut_cx, hut_cy, wall_z0 + wall_h * 0.5, hut_w, hut_d, wall_h, GRANITE_MID, b=0.025)

    # Corner granite quoins (4 alternating blocks per corner for crisp stylized silhouette)
    for sx in SIDES:
        for sy in SIDES:
            for r in range(4):
                qz = wall_z0 + 0.34 + r * 0.68
                qw = 0.56 if r % 2 == 0 else 0.38
                qd = 0.38 if r % 2 == 0 else 0.56
                block(hut_cx + sx * (hut_w * 0.5 - qw * 0.38),
                      hut_cy + sy * (hut_d * 0.5 - qd * 0.38),
                      qz, qw, qd, 0.54, GRANITE_LIGHT, b=0.018)

    # Recessed front doorway facing -Y with heavy granite lintel + canopy overhang (no clip!)
    door_x = hut_cx + 0.15
    door_y = hut_cy - hut_d * 0.5
    # Stone doorstep (2 steps)
    block(door_x, door_y - 0.36, 0.12, 1.65, 0.65, 0.32, GRANITE_LIGHT, b=0.022)
    block(door_x, door_y - 0.62, -0.02, 1.85, 0.42, 0.22, GRANITE_MID, b=0.022)
    # Stone jambs + lintel + wooden planks + iron straps + brass ring
    for sx in SIDES:
        block(door_x + sx * 0.64, door_y - 0.06, 1.34, 0.22, 0.28, 1.92, GRANITE_LIGHT, b=0.018)
    block(door_x, door_y - 0.08, 2.38, 1.62, 0.32, 0.26, GRANITE_LIGHT, b=0.02)
    # Recessed dark timber door panel + iron bands
    for p in range(3):
        px = door_x - 0.34 + p * 0.34
        block(px, door_y + 0.01, 1.36, 0.31, 0.12, 1.92, TIMBER_DARK, b=0.0)
    for hz in (0.95, 1.78):
        block(door_x, door_y - 0.06, hz, 1.04, 0.04, 0.08, IRON, b=0.0)
    block(door_x + 0.32, door_y - 0.09, 1.32, 0.1, 0.06, 0.1, BRASS_MID, b=0.0)
    # Porch canopy overhang sitting cleanly above lintel
    for sx in SIDES:
        beam((door_x + sx * 0.78, door_y - 0.02, 2.35), (door_x + sx * 0.78, door_y - 0.72, 2.66), 0.10, TIMBER_DARK, b=0.0)
    block(door_x, door_y - 0.42, 2.82, 1.98, 1.04, 0.14, MIDNIGHT_MID, b=0.018, pitch=0.30)
    lantern(door_x - 0.90, door_y - 0.26, 2.26, 0.85)

    # Shuttered slit windows on west (-X) face
    for wy_off in (-0.65, 0.65):
        wx = hut_cx - hut_w * 0.5
        block(wx - 0.04, hut_cy + wy_off, 1.85, 0.16, 0.86, 0.96, GRANITE_LIGHT, b=0.015)
        block(wx - 0.08, hut_cy + wy_off, 1.85, 0.12, 0.62, 0.72, MIDNIGHT_DEEP, b=0.0)
        block(wx - 0.11, hut_cy + wy_off, 1.85, 0.06, 0.64, 0.07, TIMBER_MID, b=0.0)
        block(wx - 0.11, hut_cy + wy_off, 1.85, 0.06, 0.07, 0.74, TIMBER_MID, b=0.0)
        block(wx - 0.12, hut_cy + wy_off, 1.32, 0.22, 0.94, 0.12, GRANITE_LIGHT, b=0.015)

    # Steep pitched slate/midnight-blue roof (ridge along Y so front gable faces -Y)
    eave_z = wall_z1 - 0.05
    ridge_z = eave_z + 1.95
    span_x = hut_w * 0.5 + 0.44
    roof_len = hut_d + 1.00
    slope_a = atan2(ridge_z - eave_z, span_x)
    # Front and back stone gables
    gable_pts = [(-hut_w * 0.49, eave_z - 0.1), (hut_w * 0.49, eave_z - 0.1), (0.0, ridge_z - 0.08)]
    for sy in SIDES:
        bm = bmesh.new()
        y0 = hut_cy + sy * (hut_d * 0.5 - 0.18)
        y1 = hut_cy + sy * (hut_d * 0.5 + 0.02)
        f0 = [bm.verts.new((hut_cx + px, y0, pz)) for px, pz in gable_pts]
        f1 = [bm.verts.new((hut_cx + px, y1, pz)) for px, pz in gable_pts]
        bm.faces.new(f0)
        bm.faces.new(list(reversed(f1)))
        for i in range(3):
            j = (i + 1) % 3
            bm.faces.new((f0[i], f0[j], f1[j], f1[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        add(kit.obj_from_bmesh(bm, "Gable", GRANITE_MID), 0.02)
        star_inlay(hut_cx, hut_cy + sy * (hut_d * 0.5 + 0.04), eave_z + 0.78, r=0.22, thick=0.04, c=STAR_GOLD)

    # Roof slopes: stepped overlapping midnight-blue slate courses (clean, low-tri, snow-dusted)
    slope_len = hypot(span_x, ridge_z - eave_z)
    for sx in SIDES:
        with local(hut_cx + sx * span_x * 0.5, hut_cy, (eave_z + ridge_z) * 0.5, roll=sx * slope_a):
            block(0, 0, -0.05, slope_len + 0.10, roof_len, 0.14, TIMBER_DARK, b=0.012)
            rows = 4
            for r in range(rows):
                tx = -slope_len * 0.5 + (r + 0.5) * (slope_len / rows)
                # 2 staggered long slate strips per row for rich stepped shingles without excess bevel tris
                for k in range(2):
                    ty = (-0.25 if k == 0 else 0.25) * roof_len + (0.08 if r % 2 else -0.08)
                    seg_len = roof_len * 0.48
                    block(tx, ty, 0.05 + r * 0.015, slope_len / rows + 0.08, seg_len, 0.08,
                          mix(MIDNIGHT_MID, SLATE_BLUE, 0.15 + 0.45 * ((r + k) % 2)), b=0.014, jit=0.05)
            # Bargeboards on front and back eaves
            for sy in SIDES:
                block(0, sy * (roof_len * 0.5 + 0.03), 0.0, slope_len + 0.16, 0.10, 0.18, TIMBER_MID, b=0.01)
    # Ridge beam + brass star finials
    block(hut_cx, hut_cy, ridge_z + 0.06, 0.24, roof_len + 0.24, 0.22, TIMBER_DARK, b=0.018)
    for sy in SIDES:
        cone(hut_cx, hut_cy + sy * (roof_len * 0.5 + 0.04), ridge_z + 0.14, ridge_z + 0.54, 0.06, 0.02, BRASS_MID, n=6)

    # Snow-dusted stone chimney on northwest roof slope
    ch_x, ch_y = hut_cx - 1.15, hut_cy + 1.05
    block(ch_x, ch_y, 3.6, 0.88, 0.88, 3.8, GRANITE_DARK, b=0.022)
    block(ch_x, ch_y, 5.55, 1.06, 1.06, 0.2, GRANITE_LIGHT, b=0.018)

    # --- Timber watch platform joined on the East (+X) side ---
    plat_cx, plat_cy = 2.15, 0.25
    plat_w, plat_d = 2.65, 3.1
    deck_z = 2.55

    # Stone footing pads & 4 heavy timber corner posts: west posts stop cleanly under deck_z (never poke roof!)
    post_coords = []
    for sx in SIDES:
        for sy in SIDES:
            px = plat_cx + sx * (plat_w * 0.5 - 0.18)
            py = plat_cy + sy * (plat_d * 0.5 - 0.18)
            post_coords.append((px, py))
            block(px, py, -0.38, 0.56, 0.56, 1.7, GRANITE_DARK, b=0.022)
            post_top = (deck_z + 1.22) if sx > 0 else (deck_z - 0.05)
            post_h = post_top + 0.12
            block(px, py, post_top - post_h * 0.5, 0.24, 0.24, post_h, TIMBER_MID, b=0.015)
            if sx > 0:
                block(px, py, deck_z + 1.24, 0.30, 0.30, 0.1, TIMBER_DARK, b=0.01)

    # Cross-braces between posts
    p_sw, p_nw, p_se, p_ne = post_coords[0], post_coords[1], post_coords[2], post_coords[3]
    beam((p_se[0], p_se[1], 0.45), (p_ne[0], p_ne[1], deck_z - 0.15), 0.12, TIMBER_DARK, b=0.0)
    beam((p_ne[0], p_ne[1], 0.45), (p_se[0], p_se[1], deck_z - 0.15), 0.12, TIMBER_DARK, b=0.0)
    beam((p_sw[0], p_sw[1], 0.45), (p_se[0], p_se[1], deck_z - 0.15), 0.12, TIMBER_DARK, b=0.0)
    beam((p_nw[0], p_nw[1], 0.45), (p_ne[0], p_ne[1], deck_z - 0.15), 0.12, TIMBER_DARK, b=0.0)

    # Joists + weathered deck planks (7 planks, crisp edge bevel on alternate/outer)
    for sy in SIDES:
        block(plat_cx, plat_cy + sy * (plat_d * 0.42), deck_z - 0.16, plat_w + 0.25, 0.2, 0.22, TIMBER_DARK, b=0.012)
    n_planks = 7
    for i in range(n_planks):
        py = plat_cy - plat_d * 0.48 + (i + 0.5) * (plat_d * 0.96 / n_planks)
        block(plat_cx + rand(-0.04, 0.04), py, deck_z, plat_w + 0.14 + rand(-0.06, 0.06),
              plat_d * 0.92 / n_planks - 0.03, 0.1, TIMBER_FROST, b=0.008, yaw=rand(-0.015, 0.015))

    # Timber parapet railings on east, north, and partial south (leaving ladder gap at front-left)
    rail_z = deck_z + 0.96
    mid_z = deck_z + 0.52
    block(plat_cx + plat_w * 0.5 - 0.18, plat_cy, rail_z, 0.14, plat_d - 0.1, 0.14, TIMBER_MID, b=0.01)
    block(plat_cx + plat_w * 0.5 - 0.18, plat_cy, mid_z, 0.1, plat_d - 0.2, 0.1, TIMBER_DARK, b=0.0)
    block(plat_cx + 0.15, plat_cy + plat_d * 0.5 - 0.18, rail_z, plat_w - 0.35, 0.14, 0.14, TIMBER_MID, b=0.01)
    block(plat_cx + 0.15, plat_cy + plat_d * 0.5 - 0.18, mid_z, plat_w - 0.45, 0.1, 0.1, TIMBER_DARK, b=0.0)
    block(plat_cx + 0.45, plat_cy - plat_d * 0.5 + 0.18, rail_z, 1.50, 0.14, 0.14, TIMBER_MID, b=0.01)
    block(plat_cx + 0.45, plat_cy - plat_d * 0.5 + 0.18, mid_z, 1.40, 0.1, 0.1, TIMBER_DARK, b=0.0)

    # Timber ladder leaning up to front-west opening of watch deck
    lad_x = plat_cx - 0.65
    for sx in SIDES:
        beam((lad_x + sx * 0.34, plat_cy - plat_d * 0.5 - 0.72, -0.05),
             (lad_x + sx * 0.34, plat_cy - plat_d * 0.5 + 0.14, deck_z + 0.12), 0.09, TIMBER_MID, b=0.0)
    for k in range(6):
        t = (k + 0.6) / 6.2
        ry = (plat_cy - plat_d * 0.5 - 0.72) * (1.0 - t) + (plat_cy - plat_d * 0.5 + 0.14) * t
        rz = -0.05 * (1.0 - t) + (deck_z + 0.12) * t
        block(lad_x, ry, rz, 0.68, 0.08, 0.07, TIMBER_FROST, b=0.0)

    # Watch beacon brazier + tattered midnight-blue watch banner on NE corner of deck
    cone(plat_cx + 0.65, plat_cy - 0.65, deck_z + 0.05, deck_z + 0.55, 0.22, 0.34, IRON, n=8, b=0.01)
    cone(plat_cx + 0.65, plat_cy - 0.65, deck_z + 0.48, deck_z + 0.62, 0.28, 0.22, GRANITE_DEEP, n=8)
    fp_x, fp_y = p_ne[0], p_ne[1]
    rod((fp_x, fp_y, deck_z + 1.2), (fp_x, fp_y, deck_z + 3.45), 0.055, TIMBER_DARK, n=7)
    cone(fp_x, fp_y, deck_z + 3.42, deck_z + 3.65, 0.07, 0.015, BRASS_MID, n=6)
    rod((fp_x, fp_y, deck_z + 3.25), (fp_x + 0.95, fp_y - 0.1, deck_z + 3.22), 0.032, TIMBER_MID, n=6)
    for i in range(3):
        bx = fp_x + 0.18 + i * 0.26
        by = fp_y - 0.03 * i - 0.05 * sin(i * 1.1)
        bh = 1.28 - i * 0.16
        block(bx, by, deck_z + 3.22 - bh * 0.5, 0.24, 0.04, bh,
              MIDNIGHT_MID if i % 2 == 0 else MIDNIGHT_LITE, b=0.0, yaw=-0.12 + 0.06 * sin(i))
    star_inlay(fp_x + 0.42, fp_y - 0.09, deck_z + 2.75, r=0.14, thick=0.05, c=STAR_GOLD)

    # Storytelling props tucked under the watch platform (crates, firewood stack, rubble)
    block(plat_cx + 0.45, plat_cy + 0.55, 0.36, 0.72, 0.72, 0.72, TIMBER_MID, b=0.015, yaw=0.22)
    block(plat_cx - 0.35, plat_cy + 0.72, 0.28, 0.56, 0.56, 0.56, TIMBER_DARK, b=0.015, yaw=-0.35)
    for k in range(3):
        rod((plat_cx + 0.85, plat_cy - 0.55 + k * 0.16, 0.10),
            (plat_cx + 0.15, plat_cy - 0.55 + k * 0.16, 0.10), 0.07, TIMBER_DARK, n=6)
    rubble_pile(hut_cx - hut_w * 0.5 - 0.45, hut_cy - 1.25, 0.0, count=3, spread=0.50)

    return (door_x, door_y - 0.65)


# ====================================================================
# 2. PEAK OBSERVATORY (Region landmark: domed stone observatory + brass telescope)
# ====================================================================
def peak_observatory():
    # Octagonal/12-sided stone tower with deep foundation (-2.2 m), buttresses, arched doorway facing -Y,
    # observation balcony, ribbed midnight-blue dome with open shutter slit, and brass refractor telescope.
    R_BASE = 3.55
    R_MID = 2.95
    R_BALC = 3.65

    # Deep battered cliff foundation (-2.2 to 0.5 m)
    oct_prism(0, 0, -2.2, 0.5, R_BASE + 0.65, R_BASE + 0.18, GRANITE_DEEP, n=8, b=0.04)
    # Stepped granite plinth (0.5 to 3.4 m)
    oct_prism(0, 0, 0.45, 3.4, R_BASE + 0.12, R_MID + 0.28, GRANITE_DARK, n=8, b=0.035)
    # Lower cornice belt
    oct_prism(0, 0, 3.35, 3.72, R_MID + 0.46, R_MID + 0.46, GRANITE_LIGHT, n=8, b=0.03)

    # 8 Heavy vertical stone buttresses at octagon corners
    for i in range(8):
        a = pi / 8 + tau * i / 8
        bx, by = cos(a) * (R_MID + 0.12), sin(a) * (R_MID + 0.12)
        with local(bx, by, 0.0, yaw=a):
            block(0.18, 0, 1.85, 0.62, 0.58, 3.1, GRANITE_MID, b=0.028)
            block(0.08, 0, 5.85, 0.44, 0.46, 5.2, GRANITE_MID, b=0.025)
            # Corbel cap supporting balcony
            block(0.28, 0, 8.25, 0.68, 0.52, 0.52, GRANITE_LIGHT, b=0.02)

    # Main upper stone drum (3.65 to 8.45 m)
    oct_prism(0, 0, 3.65, 8.45, R_MID + 0.04, R_MID - 0.04, GRANITE_MID, n=12, b=0.025, phase=pi / 12)
    # Brass meridian decorative band around drum
    torus_ring(5.95, R_MID + 0.07, 0.065, BRASS_MID, seg=18, minor_seg=5)

    # Grand arched double-door entrance facing -Y (Godot +Z)
    fy = -(R_BASE - 0.15)
    # 3 stone entry steps
    for s_i in range(3):
        block(0, fy - 0.42 - s_i * 0.36, 0.38 - s_i * 0.18, 2.3 + s_i * 0.36, 0.46, 0.28, GRANITE_LIGHT, b=0.02)
    # Door surround + voussoir arch
    for sx in SIDES:
        block(sx * 0.86, fy - 0.06, 1.55, 0.34, 0.44, 2.2, GRANITE_LIGHT, b=0.02)
    with local(0, fy - 0.12, 2.55):
        arch_ring(0.74, 0.30, 0.42, 7, GRANITE_LIGHT, STAR_GOLD, b=0.016)
    # Double midnight-blue timber doors with brass stud strips & star medallions
    for sx in SIDES:
        block(sx * 0.35, fy + 0.04, 1.62, 0.66, 0.14, 2.38, MIDNIGHT_DEEP, b=0.0)
        block(sx * 0.35, fy - 0.04, 1.22, 0.56, 0.04, 0.07, BRASS_MID, b=0.0)
        block(sx * 0.35, fy - 0.04, 2.08, 0.56, 0.04, 0.07, BRASS_MID, b=0.0)
        star_inlay(sx * 0.35, fy - 0.05, 1.65, r=0.14, thick=0.04, c=STAR_GOLD)
    lantern(-1.25, fy - 0.22, 2.45, 0.95)
    lantern(1.25, fy - 0.22, 2.45, 0.95)

    # Tall arched observatory windows around the drum (6 faces)
    for k in range(6):
        a = -pi * 0.5 + tau * k / 6
        with local(cos(a) * (R_MID + 0.02), sin(a) * (R_MID + 0.02), 5.95, yaw=a + pi * 0.5):
            block(0, -0.04, 0, 0.92, 0.22, 1.75, GRANITE_LIGHT, b=0.015)
            block(0, -0.09, 0, 0.66, 0.14, 1.48, GLASS_BLUE, b=0.0)
            block(0, -0.14, 0, 0.06, 0.06, 1.48, BRASS_MID, b=0.0)
            block(0, -0.14, 0.12, 0.66, 0.06, 0.06, BRASS_MID, b=0.0)
            star_inlay(0, -0.16, 0.12, r=0.13, thick=0.03, c=STAR_GOLD)
            block(0, -0.14, -0.92, 1.06, 0.32, 0.14, GRANITE_LIGHT, b=0.015)

    # Observation balcony slab + brass-and-granite balustrade (z = 8.45 to 9.55 m)
    oct_prism(0, 0, 8.38, 8.76, R_BALC, R_BALC + 0.08, GRANITE_LIGHT, n=12, b=0.025, phase=pi / 12)
    torus_ring(9.52, R_BALC - 0.14, 0.06, BRASS_MID, seg=18, minor_seg=5)
    torus_ring(9.12, R_BALC - 0.14, 0.035, IRON, seg=18, minor_seg=4)
    for i in range(12):
        a = pi / 12 + tau * i / 12
        px, py = cos(a) * (R_BALC - 0.14), sin(a) * (R_BALC - 0.14)
        if i % 2 == 0:
            block(px, py, 9.22, 0.24, 0.24, 0.96, GRANITE_MID, b=0.015, yaw=a)
            cone(px, py, 9.70, 9.94, 0.10, 0.02, BRASS_BRIGHT, n=6)
        else:
            rod((px, py, 8.74), (px, py, 9.54), 0.04, IRON, n=5)

    # Dome drum ring (8.75 to 9.45 m)
    oct_prism(0, 0, 8.72, 9.45, R_MID + 0.08, R_MID + 0.02, GRANITE_DARK, n=12, b=0.018, phase=pi / 12)
    torus_ring(9.45, R_MID + 0.10, 0.09, BRASS_MID, seg=18, minor_seg=5)

    # Ribbed midnight-blue observatory dome (hemisphere built as 4 latitude bands x 12 panels,
    # leaving an open shutter slit facing SW across the gameplay camera for dramatic telescope silhouette!)
    dome_z0 = 9.45
    dome_r = R_MID - 0.02
    n_seg = 12
    n_lat = 4
    slit_i = 7  # angle ~ -135° (south-west: full 3/4 profile across (+8,-14,+11) camera!)
    bm = bmesh.new()
    rings_v = []
    for li in range(n_lat + 1):
        phi = (pi * 0.5) * (li / n_lat)
        rr = dome_r * cos(phi)
        zz = dome_z0 + dome_r * 1.06 * sin(phi)
        row = []
        for si in range(n_seg):
            a = tau * si / n_seg
            row.append(bm.verts.new((cos(a) * rr, sin(a) * rr, zz)))
        rings_v.append(row)
    for li in range(n_lat):
        for si in range(n_seg):
            if si == slit_i and li < n_lat - 1:
                continue  # open dome shutter slit for telescope!
            sj = (si + 1) % n_seg
            bm.faces.new((rings_v[li][si], rings_v[li][sj], rings_v[li + 1][sj], rings_v[li + 1][si]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    dome_obj = kit.obj_from_bmesh(bm, "Dome", MIDNIGHT_MID)
    add(dome_obj, smooth_shade=True)

    # Inner dark dome cavity backing behind slit so it never looks hollow
    cone(0, 0, dome_z0, dome_z0 + dome_r * 0.78, dome_r * 0.72, dome_r * 0.25, MIDNIGHT_DEEP, n=10)

    # Raised brass meridian ribs along the dome seams + star bosses
    for si in range(n_seg):
        a = tau * si / n_seg
        pts = []
        for li in range(n_lat + 1):
            phi = (pi * 0.5) * (li / n_lat)
            rr = (dome_r + 0.06) * cos(phi)
            zz = dome_z0 + (dome_r + 0.06) * 1.06 * sin(phi)
            pts.append((cos(a) * rr, sin(a) * rr, zz))
        for li in range(n_lat):
            rod(pts[li], pts[li + 1], 0.055 if si in (slit_i, (slit_i + 1) % n_seg) else 0.04, BRASS_MID, n=5)
        if si not in (slit_i, (slit_i + 1) % n_seg) and si % 2 == 0:
            phi = pi * 0.22
            sr = (dome_r + 0.05) * cos(phi)
            sz = dome_z0 + (dome_r + 0.05) * 1.06 * sin(phi)
            star_inlay(cos(a + pi / n_seg) * sr, sin(a + pi / n_seg) * sr, sz,
                       r=0.18, thick=0.05, yaw=a + pi / n_seg + pi * 0.5, pitch=-phi, c=STAR_GOLD)

    # Brass cupola finial cap at dome apex (z = 12.6 to 14.0 m)
    apex_z = dome_z0 + dome_r * 1.06
    cone(0, 0, apex_z - 0.12, apex_z + 0.16, 0.52, 0.36, BRASS_DARK, n=10)
    cone(0, 0, apex_z + 0.15, apex_z + 0.42, 0.34, 0.12, BRASS_MID, n=10)
    rod((0, 0, apex_z + 0.38), (0, 0, apex_z + 1.42), 0.045, BRASS_BRIGHT, n=6)
    with local(0, 0, apex_z + 0.92, pitch=pi * 0.5):
        torus_ring(0, 0.32, 0.038, STAR_GOLD, seg=12, minor_seg=4)

    # --- Hero Brass Refractor Telescope projecting boldly through the shutter slit ---
    slit_a = tau * (slit_i + 0.5) / n_seg
    with local(0.0, 0.0, dome_z0 + 0.85, yaw=slit_a):
        block(0.35, 0, -0.35, 0.7, 0.7, 0.85, IRON, b=0.0)
        # Stepped telescope barrel tilted upward 36 degrees along local +X
        with local(0.55, 0, 0.25, roll=-0.62):
            with local(0, 0, 0, roll=pi * 0.5):
                cone(0, 0, -1.15, -0.55, 0.18, 0.24, IRON, n=8)
                cone(0, 0, -0.55, 1.35, 0.44, 0.38, BRASS_MID, n=12)
                cone(0, 0, 1.35, 3.15, 0.38, 0.33, BRASS_BRIGHT, n=12)
                cone(0, 0, 3.15, 3.88, 0.42, 0.46, BRASS_DARK, n=12)
                # Deep midnight-blue objective lens recessed in brass dew shield
                cone(0, 0, 3.68, 3.85, 0.37, 0.37, GLASS_BLUE, n=12, jit=0.0)
                for rz, rr in ((-0.45, 0.47), (0.45, 0.45), (1.35, 0.43), (2.30, 0.39), (3.18, 0.47), (3.80, 0.49)):
                    torus_ring(rz, rr, 0.045, STAR_GOLD if rz > 2.8 else BRASS_DARK, seg=12, minor_seg=4)
                # Side brass finder scope mounted parallel
                cone(0, 0.48, 0.2, 2.45, 0.09, 0.08, BRASS_MID, n=8)
                for rz in (0.55, 1.85):
                    rod((0, 0.34, rz), (0, 0.48, rz), 0.035, IRON, n=5)

    return (0.0, fy - 1.1)


# ====================================================================
# 3. PEAK RUINS DAIS (Circular broken star-compass paving platform)
# ====================================================================
def peak_ruins_dais():
    # Low circular stepped granite paving platform (r ~ 5.4 m, top at z = 0.12 m, skirt to -0.45 m).
    # Solid center with inlaid midnight-blue & brass 8-point star compass (no awkward center hole!).
    oct_prism(0, 0, -0.45, 0.04, 5.55, 5.38, GRANITE_DARK, n=16, b=0.03, phase=pi / 16)
    # Recessed midnight-blue celestial center disk
    cone(0, 0, 0.02, 0.11, 2.35, 2.35, MIDNIGHT_DEEP, n=24, jit=0.02)
    # Concentric brass astrolabe rings inlaid flush in floor
    torus_ring(0.115, 2.32, 0.045, BRASS_MID, seg=28, minor_seg=5)
    torus_ring(0.115, 1.38, 0.038, BRASS_BRIGHT, seg=24, minor_seg=5)
    torus_ring(0.115, 0.52, 0.035, STAR_GOLD, seg=16, minor_seg=5)
    # 8-point pale-gold compass rays radiating across the midnight-blue disk
    for i in range(8):
        a = tau * i / 8
        r_len = 2.24 if i % 2 == 0 else 1.55
        with local(cos(a) * r_len * 0.5, sin(a) * r_len * 0.5, 0.12, yaw=a):
            block(0, 0, 0, r_len, 0.11 if i % 2 == 0 else 0.07, 0.025,
                  STAR_GOLD if i % 2 == 0 else BRASS_MID, b=0.005, jit=0.0)

    # Outer fitted granite flagstone ring (2 rings of trapezoidal slabs, some weathered/chipped on rim)
    for ring_i, (r0, r1, n_slabs) in enumerate(((2.42, 3.85, 14), (3.92, 5.28, 18))):
        for i in range(n_slabs):
            if ring_i == 1 and i in (2, 7, 13):
                continue  # broken outer rim slabs for ruin silhouette
            a0 = tau * i / n_slabs + 0.018
            a1 = tau * (i + 1) / n_slabs - 0.018
            zt = 0.12 + rand(-0.012, 0.014)
            pts = [
                (cos(a0) * r0, sin(a0) * r0),
                (cos(a0) * r1, sin(a0) * r1),
                (cos(a1) * r1, sin(a1) * r1),
                (cos(a1) * r0, sin(a1) * r0),
            ]
            poly_prism(pts, -0.02, zt, mix(GRANITE_MID, GRANITE_LIGHT, rand(0.1, 0.75)), b=0.018)

    # Small brass cardinal markers around the outer ring
    for i in range(4):
        a = tau * i / 4
        block(cos(a) * 4.55, sin(a) * 4.55, 0.145, 0.36, 0.36, 0.05, BRASS_MID, b=0.008, yaw=a + pi * 0.25)

    return None


# ====================================================================
# 4. PEAK RUIN ARCH (Grand Star Gate archway with brass keystone)
# ====================================================================
def peak_ruin_arch():
    span = 3.2
    pier_x = span * 0.5
    # Stepped granite pier plinths (extend to -0.6 m)
    for sx in SIDES:
        px = sx * pier_x
        block(px, 0, -0.22, 1.38, 1.38, 0.88, GRANITE_DARK, b=0.03)
        block(px, 0, 0.30, 1.18, 1.18, 0.24, GRANITE_LIGHT, b=0.025)
        # Fluted pier body with recessed midnight-blue panel + brass star
        block(px, 0, 1.72, 0.92, 0.92, 2.65, GRANITE_MID, b=0.025)
        for fy in SIDES:
            block(px, fy * 0.44, 1.72, 0.48, 0.08, 1.85, MIDNIGHT_DEEP, b=0.01)
            star_inlay(px, fy * 0.48, 1.95, r=0.14, thick=0.03, c=STAR_GOLD)
        # Capital cornice
        block(px, 0, 3.12, 1.24, 1.22, 0.28, GRANITE_LIGHT, b=0.025)
        block(px, 0, 3.32, 1.08, 1.06, 0.16, BRASS_DARK, b=0.015)

    # Semicircular stone voussoir arch + keystone star emblem
    with local(0, 0, 3.28):
        arch_ring(1.22, 0.46, 0.84, 11, GRANITE_LIGHT, STAR_GOLD, b=0.022)
        # Brass inner arch trim ring
        for i in range(9):
            t0 = pi * i / 9
            t1 = pi * (i + 1) / 9
            rod((cos(t0) * 1.18, -0.42, sin(t0) * 1.18),
                (cos(t1) * 1.18, -0.42, sin(t1) * 1.18), 0.04, BRASS_MID, n=6)
            rod((cos(t0) * 1.18, 0.42, sin(t0) * 1.18),
                (cos(t1) * 1.18, 0.42, sin(t1) * 1.18), 0.04, BRASS_MID, n=6)

    # Weathered crown cornice stones atop the arch shoulders
    for sx in SIDES:
        block(sx * 1.52, 0, 3.85, 1.15, 0.96, 0.72, GRANITE_MID, b=0.025)
        block(sx * 1.52, 0, 4.30, 1.28, 1.08, 0.20, GRANITE_LIGHT, b=0.022)
    # Central upright celestial star hoop atop keystone
    cone(0, 0, 4.98, 5.34, 0.16, 0.06, BRASS_MID, n=8)
    with local(0, 0, 5.66, pitch=pi * 0.5):
        torus_ring(0, 0.34, 0.045, STAR_GOLD, seg=14, minor_seg=5)
    star_inlay(0, 0, 5.66, r=0.18, thick=0.04, c=STAR_GOLD)

    rubble_pile(-pier_x - 0.75, -0.35, 0.0, count=3, spread=0.45)
    return (0.0, -0.8)


# ====================================================================
# 5. PEAK RUIN ARCH BROKEN (Half-collapsed astronomy ruin arch)
# ====================================================================
def peak_ruin_arch_broken():
    pier_x = 1.6
    # Left (-X) tall pier + partial overhanging arch arc
    px = -pier_x
    block(px, 0, -0.22, 1.32, 1.32, 0.88, GRANITE_DARK, b=0.03)
    block(px, 0, 0.28, 1.12, 1.12, 0.22, GRANITE_LIGHT, b=0.022)
    block(px, 0, 1.65, 0.88, 0.88, 2.55, GRANITE_MID, b=0.025)
    block(px, -0.42, 1.65, 0.44, 0.08, 1.72, MIDNIGHT_DEEP, b=0.01)
    star_inlay(px, -0.46, 1.85, r=0.13, thick=0.03, c=STAR_GOLD)
    block(px, 0, 3.00, 1.18, 1.16, 0.26, GRANITE_LIGHT, b=0.022)
    # Half cantilevered arch (angles from pi down to 0.46 * pi)
    with local(0, 0, 3.12):
        arch_ring(1.22, 0.44, 0.80, 6, GRANITE_LIGHT, None, start_a=pi * 0.44, end_a=pi, b=0.022)
    block(px, 0, 3.52, 1.08, 0.90, 0.78, GRANITE_MID, b=0.025)

    # Right (+X) snapped low stub pier
    rx = pier_x
    block(rx, 0, -0.22, 1.32, 1.32, 0.88, GRANITE_DARK, b=0.03)
    block(rx, 0, 0.28, 1.12, 1.12, 0.22, GRANITE_LIGHT, b=0.022)
    block(rx, 0, 0.92, 0.88, 0.88, 1.12, GRANITE_MID, b=0.025)
    # Jagged snapped top stone
    block(rx - 0.14, 0.05, 1.56, 0.56, 0.64, 0.34, GRANITE_LIGHT, b=0.022, pitch=0.14, yaw=0.18)

    # Fallen arch voussoir chunks resting between / beside piers
    block(0.55, -0.25, 0.26, 0.72, 0.58, 0.48, GRANITE_MID, b=0.025, pitch=0.22, yaw=0.45)
    block(0.15, 0.32, 0.20, 0.54, 0.46, 0.38, GRANITE_LIGHT, b=0.022, pitch=-0.18, yaw=-0.6)
    rubble_pile(0.85, 0.35, 0.0, count=5, spread=0.75)
    return None


# ====================================================================
# 6. PEAK RUIN PILLAR (Tall fluted broken astronomy column)
# ====================================================================
def peak_ruin_pillar():
    # Octagonal stepped granite plinth (-0.55 to 0.45 m)
    oct_prism(0, 0, -0.55, 0.22, 0.78, 0.72, GRANITE_DARK, n=8, b=0.025)
    oct_prism(0, 0, 0.20, 0.48, 0.64, 0.56, GRANITE_LIGHT, n=8, b=0.022)
    # 3 stacked weathered column drums with flush midnight-blue plaques & brass band
    oct_prism(0, 0, 0.46, 1.62, 0.44, 0.43, GRANITE_MID, n=8, b=0.022, phase=pi / 8)
    torus_ring(1.64, 0.45, 0.045, BRASS_MID, seg=16, minor_seg=5)
    oct_prism(0.0, 0.0, 1.64, 2.86, 0.43, 0.41, GRANITE_MID, n=8, b=0.022, phase=pi / 8)
    # Recessed midnight-blue star bands sitting flush on the 4 flat cardinal octagon faces
    for i in range(4):
        a = tau * i / 4
        with local(cos(a) * 0.39, sin(a) * 0.39, 2.25, yaw=a + pi * 0.5):
            block(0, 0, 0, 0.24, 0.06, 0.76, MIDNIGHT_DEEP, b=0.0)
            star_inlay(0, -0.04, 0.04, r=0.09, thick=0.025, c=STAR_GOLD)
    # Upper broken angled drum
    oct_prism(-0.02, 0.02, 2.84, 3.85, 0.41, 0.39, GRANITE_LIGHT, n=8, b=0.022, phase=0.05)
    block(-0.14, 0.08, 4.02, 0.44, 0.46, 0.46, GRANITE_LIGHT, b=0.025, pitch=0.22, yaw=0.35)
    rubble_pile(0.52, -0.35, 0.0, count=3, spread=0.35, scale=0.8)
    return None


# ====================================================================
# 7. PEAK RUIN PILLAR SHORT (Low broken column / summit arena plinth)
# ====================================================================
def peak_ruin_pillar_short():
    oct_prism(0, 0, -0.55, 0.24, 0.76, 0.68, GRANITE_DARK, n=8, b=0.025)
    oct_prism(0, 0, 0.22, 0.48, 0.60, 0.52, GRANITE_LIGHT, n=8, b=0.022)
    oct_prism(0, 0, 0.46, 1.62, 0.44, 0.41, GRANITE_MID, n=8, b=0.022, phase=pi / 8)
    torus_ring(1.18, 0.44, 0.04, BRASS_MID, seg=16, minor_seg=5)
    # Midnight-blue + pale-gold star plaque on front (-Y) and back (+Y)
    for sy in SIDES:
        block(0, sy * 0.40, 0.88, 0.28, 0.06, 0.44, MIDNIGHT_DEEP, b=0.008)
        star_inlay(0, sy * 0.43, 0.88, r=0.09, thick=0.025, c=STAR_GOLD)
    # Chipped diagonal snow-catching top
    block(0.08, -0.06, 1.76, 0.54, 0.52, 0.34, GRANITE_LIGHT, b=0.025, pitch=-0.20, yaw=0.28)
    block(-0.18, 0.14, 1.66, 0.34, 0.36, 0.22, GRANITE_MID, b=0.02, pitch=0.16, yaw=-0.4)
    return None


# ====================================================================
# 8. PEAK RING DIAL (Ancient brass armillary ring-dial on granite plinth)
# ====================================================================
def peak_ring_dial():
    # Stepped octagonal granite pedestal (-0.55 to 1.35 m)
    oct_prism(0, 0, -0.55, 0.26, 1.32, 1.24, GRANITE_DARK, n=8, b=0.03)
    oct_prism(0, 0, 0.24, 0.56, 1.06, 0.96, GRANITE_MID, n=8, b=0.025)
    oct_prism(0, 0, 0.54, 1.24, 0.74, 0.66, GRANITE_MID, n=8, b=0.025)
    oct_prism(0, 0, 1.22, 1.44, 0.84, 0.80, GRANITE_LIGHT, n=8, b=0.022)
    # Midnight-blue zodiac plaques with gold stars around pedestal
    for i in range(4):
        a = tau * i / 4
        with local(cos(a) * 0.66, sin(a) * 0.66, 0.88, yaw=a + pi * 0.5):
            block(0, 0, 0, 0.42, 0.07, 0.48, MIDNIGHT_DEEP, b=0.008)
            star_inlay(0, -0.04, 0.0, r=0.11, thick=0.03, c=STAR_GOLD)

    # Brass cradle forks supporting the armillary sphere
    cone(0, 0, 1.42, 1.68, 0.32, 0.18, BRASS_DARK, n=10)
    for sx in SIDES:
        beam((0, 0, 1.62), (sx * 0.92, 0, 2.25), 0.09, BRASS_DARK, b=0.01)

    # Interlocking tilted brass armillary rings (center at z = 2.52 m)
    with local(0, 0, 2.52):
        # Outer meridian ring (vertical in XZ plane)
        with local(pitch=pi * 0.5):
            torus_ring(0, 0.98, 0.062, BRASS_MID, seg=28, minor_seg=6)
        # Equatorial ring tilted 32 degrees
        with local(pitch=0.56, roll=0.18):
            torus_ring(0, 0.86, 0.052, BRASS_BRIGHT, seg=24, minor_seg=6)
        # Ecliptic band tilted opposite with pale-gold star bosses
        with local(pitch=-0.64, roll=-0.28):
            torus_ring(0, 0.72, 0.048, MIDNIGHT_LITE, seg=24, minor_seg=6)
            for k in range(6):
                a = tau * k / 6
                block(cos(a) * 0.72, sin(a) * 0.72, 0, 0.12, 0.12, 0.12, STAR_GOLD, b=0.012, yaw=a)
        # Polar gnomon spear piercing center at tilt
        with local(pitch=0.56, roll=0.18):
            rod((0, 0, -1.06), (0, 0, 1.24), 0.032, BRASS_BRIGHT, n=6)
            cone(0, 0, 1.18, 1.46, 0.08, 0.01, STAR_GOLD, n=6)
        # Central celestial orb
        add(kit.blob((0, 0, 0), (0.18, 0.18, 0.18), "Orb", MIDNIGHT_MID, seg=(14, 8)), smooth_shade=True)
        torus_ring(0, 0.21, 0.024, STAR_GOLD, seg=14, minor_seg=5)

    return None


# ====================================================================
# 9. PEAK STARCHART PLINTH (Carved granite star-chart stele & save-point monument)
# ====================================================================
def peak_starchart_plinth():
    # Stepped granite base (-0.65 to 0.36 m)
    block(0, 0, -0.22, 1.72, 1.48, 0.92, GRANITE_DARK, b=0.03)
    block(0, 0, 0.30, 1.44, 1.22, 0.22, GRANITE_LIGHT, b=0.025)
    # Carved pedestal column + side scroll buttresses
    block(0, 0.06, 0.86, 0.96, 0.72, 0.96, GRANITE_MID, b=0.025)
    for sx in SIDES:
        block(sx * 0.56, 0.06, 0.78, 0.24, 0.84, 0.84, GRANITE_LIGHT, b=0.022)
    # Upright carved stele backplate with recessed midnight-blue star medallion & arched crown
    block(0, 0.26, 1.80, 1.12, 0.30, 1.24, GRANITE_MID, b=0.025)
    block(0, 0.10, 2.18, 0.74, 0.06, 0.52, MIDNIGHT_DEEP, b=0.0)
    star_inlay(0, 0.06, 2.18, r=0.16, thick=0.03, c=STAR_GOLD)
    with local(0, 0.26, 2.38):
        arch_ring(0.32, 0.26, 0.34, 7, GRANITE_LIGHT, STAR_GOLD, b=0.015)

    # Canted midnight-blue celestial star-chart lectern facing upward & forward toward -Y
    with local(0, -0.18, 1.56, pitch=-0.52):
        block(0, 0, 0, 1.12, 0.14, 0.88, GRANITE_LIGHT, b=0.018)
        block(0, -0.06, 0, 0.92, 0.06, 0.70, MIDNIGHT_DEEP, b=0.0)
        # Inlaid brass constellation rings & pale-gold star dots
        with local(0, -0.095, 0, pitch=pi * 0.5):
            torus_ring(0, 0.26, 0.018, BRASS_MID, seg=18, minor_seg=5)
            torus_ring(0, 0.13, 0.014, BRASS_BRIGHT, seg=14, minor_seg=5)
        for sx, sz in ((0.0, 0.0), (-0.24, 0.14), (0.25, 0.16), (-0.18, -0.18), (0.20, -0.12), (0.04, 0.24)):
            block(sx, -0.10, sz, 0.07, 0.03, 0.07, STAR_GOLD, b=0.0, jit=0.0)
        rod((-0.24, -0.095, 0.14), (0.0, -0.095, 0.0), 0.012, BRASS_MID, n=5)
        rod((0.0, -0.095, 0.0), (0.25, -0.095, 0.16), 0.012, BRASS_MID, n=5)
        rod((0.0, -0.095, 0.0), (-0.18, -0.095, -0.18), 0.012, BRASS_MID, n=5)

    # Small brass star finial on top of stele
    cone(0, 0.26, 2.92, 3.20, 0.10, 0.02, BRASS_BRIGHT, n=6)
    return (0.0, -0.75)


# ====================================================================
# 10. PEAK MIRROR PEDESTAL (Carved octagonal pedestal with 8-way brass compass)
# ====================================================================
def peak_mirror_pedestal():
    # Origin at z = 0; top turntable collar at z = 0.58 m (matches Mirror pivot at y = 0.55 m).
    # Extends down to -0.48 m so zero gaps on uneven terrain.
    oct_prism(0, 0, -0.48, 0.16, 0.74, 0.66, GRANITE_DARK, n=8, b=0.025)
    oct_prism(0, 0, 0.14, 0.44, 0.56, 0.52, GRANITE_MID, n=8, b=0.022)
    oct_prism(0, 0, 0.42, 0.56, 0.62, 0.58, GRANITE_LIGHT, n=8, b=0.02)
    # 4 corner scroll buttresses
    for i in range(4):
        a = pi * 0.25 + tau * i / 4
        with local(cos(a) * 0.52, sin(a) * 0.52, 0.28, yaw=a):
            block(0, 0, 0, 0.26, 0.20, 0.34, GRANITE_LIGHT, b=0.018)
    # Midnight-blue recessed compass collar + 8 pale-gold directional ticks (for 8x45° mirror puzzle!)
    cone(0, 0, 0.52, 0.58, 0.48, 0.48, MIDNIGHT_DEEP, n=16, jit=0.02)
    torus_ring(0.58, 0.49, 0.032, BRASS_MID, seg=20, minor_seg=5)
    for i in range(8):
        a = tau * i / 8
        with local(cos(a) * 0.40, sin(a) * 0.40, 0.59, yaw=a):
            block(0, 0, 0, 0.13, 0.045, 0.025, STAR_GOLD if i % 2 == 0 else BRASS_BRIGHT, b=0.004, jit=0.0)
    # Central brass turntable hub
    cone(0, 0, 0.56, 0.62, 0.20, 0.18, BRASS_DARK, n=12)
    return None


# ====================================================================
# 11. PEAK STAR MIRROR (Rotating ornate brass mirror; pivot at z=0, center z=0.80, face -Y)
# ====================================================================
def peak_star_mirror():
    # Origin = rotation pivot at top of pedestal (y = 0.55 m in Godot).
    # Mirror optical center at z = 0.80 m (= BEAM_HEIGHT 1.35 - 0.55).
    # Reflective silver face points toward Blender -Y (= Godot +Z) to match _mirror_yaw().
    center_z = 0.80
    # Turned brass pivot base & U-yoke cradle
    cone(0, 0, -0.04, 0.14, 0.22, 0.16, BRASS_DARK, n=12)
    block(0, 0, 0.16, 1.48, 0.18, 0.12, BRASS_MID, b=0.015)
    for sx in SIDES:
        block(sx * 0.70, 0, 0.56, 0.12, 0.16, 0.82, BRASS_MID, b=0.012)
        # Brass trunnion pin holding mirror frame
        with local(sx * 0.66, 0, center_z, roll=pi * 0.5):
            cone(0, 0, -0.10, 0.10, 0.08, 0.08, BRASS_BRIGHT, n=8)

    # Ornate arched midnight-blue & brass mirror frame (width ~1.24, height ~1.36)
    fw, fh = 1.18, 1.24
    # Frame perimeter bars (left, right, bottom, top)
    for sx in SIDES:
        block(sx * (fw * 0.5), 0.0, center_z, 0.13, 0.16, fh, BRASS_MID, b=0.015)
    block(0, 0.0, center_z - fh * 0.5, fw + 0.14, 0.16, 0.13, BRASS_MID, b=0.015)
    block(0, 0.0, center_z + fh * 0.5, fw + 0.14, 0.16, 0.13, BRASS_MID, b=0.015)
    # Corner pale-gold star bosses
    for sx in SIDES:
        for sz in SIDES:
            block(sx * (fw * 0.52), -0.02, center_z + sz * (fh * 0.52), 0.16, 0.18, 0.16,
                  BRASS_BRIGHT, b=0.015)
    # Top celestial crest arch & star finial (gives distinct silhouette!)
    with local(0, 0.0, center_z + fh * 0.5 + 0.04):
        arch_ring(0.32, 0.12, 0.12, 7, BRASS_MID, STAR_GOLD, b=0.01)
    cone(0, 0, center_z + fh * 0.5 + 0.44, center_z + fh * 0.5 + 0.72, 0.07, 0.015, STAR_GOLD, n=6)

    # Thick midnight-blue carved backplate (on +Y side = Godot -Z, clearly non-reflective!)
    block(0, 0.05, center_z, fw - 0.08, 0.07, fh - 0.08, MIDNIGHT_DEEP, b=0.01, jit=0.02)
    # Decorative back sun/compass relief on +Y so players immediately recognize the back of the mirror
    with local(0, 0.095, center_z, pitch=pi * 0.5):
        torus_ring(0, 0.34, 0.025, BRASS_DARK, seg=16, minor_seg=5)
    star_inlay(0, 0.095, center_z, r=0.22, thick=0.03, c=BRASS_DARK)

    # Bright gleaming silver-blue reflective mirror glass on -Y side (= Godot +Z)
    block(0, -0.055, center_z, fw - 0.16, 0.045, fh - 0.16, MIRROR_SILVER, b=0.006, jit=0.0)
    # Subtle bevelled inner ice rim
    for sx in SIDES:
        block(sx * (fw * 0.5 - 0.09), -0.07, center_z, 0.04, 0.03, fh - 0.14, STAR_GOLD, b=0.004, jit=0.0)
    for sz in SIDES:
        block(0, -0.07, center_z + sz * (fh * 0.5 - 0.09), fw - 0.14, 0.03, 0.04, STAR_GOLD, b=0.004, jit=0.0)

    return None


# ====================================================================
# 12. PEAK PRAYER FLAGS (Twin wind-worn posts + sagging prayer pennant cords)
# ====================================================================
def peak_prayer_flags():
    span = 3.8
    # Twin leaning timber posts anchored in stone cairns (extends to -0.65 m)
    tops = []
    mids = []
    for sx in SIDES:
        px = sx * (span * 0.5)
        lean_x = sx * 0.14 + 0.08
        lean_y = -0.10
        h = 3.45 if sx < 0 else 3.25
        # Stone cairn footing around post base
        oct_prism(px, 0, -0.65, 0.24, 0.56, 0.44, GRANITE_DARK, n=7, b=0.025)
        oct_prism(px + sx * 0.04, 0.02, 0.20, 0.46, 0.40, 0.28, GRANITE_LIGHT, n=7, b=0.02)
        # Leaning timber post + brass finial + rope lashings
        rod((px, 0, -0.45), (px + lean_x, lean_y, h), 0.085, TIMBER_MID, n=8)
        cone(px + lean_x, lean_y, h - 0.04, h + 0.26, 0.075, 0.015, BRASS_MID, n=6)
        for rz in (h - 0.28, h - 1.02):
            t = (rz + 0.45) / (h + 0.45)
            torus_ring(rz, 0.095, 0.024, CLOTH_OCHRE, seg=10, minor_seg=4,
                       x=px + lean_x * t, y=lean_y * t)
        tops.append(Vector((px + lean_x, lean_y, h - 0.26)))
        mids.append(Vector((px + lean_x * 0.72, lean_y * 0.72, h - 1.00)))

    # Two sagging rope cords with wind-blown prayer pennants
    flag_cols = [MIDNIGHT_MID, CLOTH_FROST, MIDNIGHT_LITE, CLOTH_OCHRE, SLATE_BLUE]
    for line_i, (p0, p1, sag, n_flags) in enumerate(((tops[0], tops[1], 0.44, 7), (mids[0], mids[1], 0.36, 6))):
        prev = p0
        segs = 10
        for s in range(1, segs + 1):
            t = s / segs
            cur = p0.lerp(p1, t) + Vector((0, -0.08 * sin(pi * t), -sag * 4.0 * t * (1.0 - t)))
            rod(prev, cur, 0.018, CLOTH_OCHRE, n=5)
            prev = cur
        # Hanging wind-blown cloth pennants
        for k in range(n_flags):
            t = (k + 0.6) / (n_flags + 0.2)
            pos = p0.lerp(p1, t) + Vector((0, -0.08 * sin(pi * t), -sag * 4.0 * t * (1.0 - t)))
            col = flag_cols[(k + line_i * 2) % len(flag_cols)]
            fh = rand(0.42, 0.58)
            fw = rand(0.28, 0.36)
            wind_pitch = rand(0.18, 0.42)
            wind_yaw = rand(-0.18, 0.18)
            with local(pos.x, pos.y, pos.z, yaw=wind_yaw, pitch=wind_pitch):
                block(0, 0, -fh * 0.5, fw, 0.028, fh, col, b=0.004, jit=0.06)
                if k % 2 == 0:
                    block(0, -0.018, -fh * 0.45, 0.08, 0.018, 0.08, STAR_GOLD, b=0.002, jit=0.0)

    return None


# ====================================================================
# 13. PEAK PRAYER POST (Single cairn prayer-flag mast for narrow mountain passes)
# ====================================================================
def peak_prayer_post():
    # Compact granite cairn (-0.6 to 0.55 m) + tall leaning timber mast + cross-arm + tattered banner
    oct_prism(0, 0, -0.60, 0.26, 0.62, 0.50, GRANITE_DARK, n=7, b=0.028)
    oct_prism(0.03, -0.02, 0.24, 0.52, 0.44, 0.32, GRANITE_LIGHT, n=7, b=0.022)
    block(-0.28, -0.22, 0.16, 0.36, 0.32, 0.28, GRANITE_MID, b=0.022, yaw=0.4)
    block(0.32, 0.18, 0.14, 0.32, 0.28, 0.24, GRANITE_MID, b=0.022, yaw=-0.5)

    # Leaning mountain pine mast
    top = Vector((0.14, -0.10, 3.65))
    rod((0, 0, -0.40), top, 0.085, TIMBER_MID, n=8)
    cone(top.x, top.y, top.z - 0.04, top.z + 0.34, 0.08, 0.015, BRASS_BRIGHT, n=6)
    torus_ring(top.z - 0.24, 0.095, 0.025, CLOTH_OCHRE, seg=10, minor_seg=4, x=top.x * 0.92, y=top.y * 0.92)

    # Cross-arm jutting to +X with vertical tattered midnight-blue & pale-gold star banner snugly hung
    arm_base = Vector((top.x * 0.88, top.y * 0.88, top.z - 0.36))
    arm_end = arm_base + Vector((1.02, -0.06, -0.04))
    rod(arm_base - Vector((0.36, 0, 0)), arm_end, 0.038, TIMBER_DARK, n=6)
    # 3 fluttering cloth strips hung right from the cross-arm with brass rings
    for i in range(3):
        bx = arm_base.x + 0.22 + i * 0.25
        by = arm_base.y - 0.02 * i
        bz_top = arm_base.z - 0.01 * i
        torus_ring(bz_top, 0.052, 0.014, BRASS_MID, seg=8, minor_seg=4, x=bx, y=by)
        bh = 1.52 - i * 0.24
        col = MIDNIGHT_MID if i < 2 else MIDNIGHT_LITE
        with local(bx, by, bz_top, yaw=-0.06 * i, pitch=0.16 + i * 0.06):
            block(0, 0, -bh * 0.5, 0.22, 0.03, bh, col, b=0.0)
            if i == 0:
                star_inlay(0.11, -0.025, -0.52, r=0.13, thick=0.03, c=STAR_GOLD)
    # Small fluttering side ribbons hung cleanly from left stub of cross-arm
    for k, col in enumerate((CLOTH_FROST, CLOTH_OCHRE)):
        rx = arm_base.x - 0.18 - k * 0.14
        rh = 0.66 - k * 0.12
        with local(rx, arm_base.y, arm_base.z, yaw=0.15, pitch=0.26):
            block(0, 0, -rh * 0.5, 0.11, 0.025, rh, col, b=0.0)
    # Small hanging trail lantern on short bracket
    rod((top.x * 0.65, top.y * 0.65, 2.38), (top.x * 0.65 - 0.42, top.y * 0.65 - 0.08, 2.42), 0.03, IRON, n=6)
    lantern(top.x * 0.65 - 0.40, top.y * 0.65 - 0.08, 2.16, 0.72)
    return None


BUILDERS = [
    peak_guardpost,
    peak_observatory,
    peak_ruins_dais,
    peak_ruin_arch,
    peak_ruin_arch_broken,
    peak_ruin_pillar,
    peak_ruin_pillar_short,
    peak_ring_dial,
    peak_starchart_plinth,
    peak_mirror_pedestal,
    peak_star_mirror,
    peak_prayer_flags,
    peak_prayer_post,
]

NO_RECENTER = {"peak_star_mirror", "peak_mirror_pedestal", "peak_observatory", "peak_ruins_dais"}

SNOW_LEVEL = {
    "peak_guardpost": 0.72,
    "peak_observatory": 0.88,
    "peak_ruins_dais": 0.42,
    "peak_ruin_arch": 0.75,
    "peak_ruin_arch_broken": 0.75,
    "peak_ruin_pillar": 0.80,
    "peak_ruin_pillar_short": 0.85,
    "peak_ring_dial": 0.62,
    "peak_starchart_plinth": 0.68,
    "peak_mirror_pedestal": 0.45,
    "peak_star_mirror": 0.0,
    "peak_prayer_flags": 0.65,
    "peak_prayer_post": 0.65,
}


def preview(name, h, sheet=False, target_dir=None):
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light = "STUDIO"
    sh.studio_light = "paint.sl"
    sh.show_object_outline = False
    sh.shadow_intensity = 0.28
    sc.view_settings.exposure = 0.36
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
    kit.box((0, 0, -0.07), (180, 180, 0.12), "PeakFloor", C("9EA8B5"))
    out_path = (target_dir or audit) / (name + ".png")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sc.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)


def build_asset(fn):
    name = fn.__name__
    kit.reset()
    parts.clear()
    rng.seed("r4_" + name)
    entry = fn()
    graph = bpy.context.evaluated_depsgraph_get()
    corners = [tuple(v) for o in parts for v in o.evaluated_get(graph).bound_box]
    axes = [[p[k] for p in corners] for k in (0, 1)]
    dx, dy = (0.0, 0.0) if name in NO_RECENTER else [-(max(a) + min(a)) * 0.5 for a in axes]
    for o in parts:
        o.data.transform(Matrix.Translation((dx, dy, 0.0)))
    if entry:
        entry = (entry[0] + dx, entry[1] + dy)
    mat = bpy.data.materials.new("Peak")
    if mat.node_tree is None:
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    col_node = nodes.new("ShaderNodeVertexColor")
    col_node.layer_name = "Col"
    shader = nodes.get("Principled BSDF")
    shader.inputs["Roughness"].default_value = 0.85
    mat.node_tree.links.new(col_node.outputs["Color"], shader.inputs["Base Color"])
    for o in parts:
        o.data.materials.append(mat)
    ground_z = -0.15 if name == "peak_star_mirror" else 0.0
    w_cb = weather_peak(SNOW_LEVEL.get(name, 0.7), preserve_mirror=(name == "peak_star_mirror"))
    kit.finish(parts, (out / (name + ".glb")).as_posix(), ao_strength=0.54, ground_z=ground_z, weather=w_cb)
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
    kit.box((dims[0] * 0.5 + 0.85, -dims[1] * 0.5 - 0.35, 0.85), (0.45, 0.35, 1.7), "Scale17", SCALE_RED)
    preview(name, max(height, 1.8))
    return info


def verify(name, info):
    budget = 9000 if name == "peak_observatory" else 6000
    raw = (out / (name + ".glb")).read_bytes()
    doc = json.loads(raw[20 : 20 + struct.unpack_from("<I", raw, 12)[0]])
    assert len(doc["meshes"]) == len(doc["materials"]) == len(doc["nodes"]) == 1, f"{name}: mesh/mat/node count != 1"
    assert not doc.get("images") and not doc.get("textures"), f"{name}: unexpected textures"
    (prim,) = doc["meshes"][0]["primitives"]
    assert prim["material"] == 0 and set(prim["attributes"]) == {"POSITION", "NORMAL", "COLOR_0"}, f"{name}: attrs {prim['attributes']}"
    assert doc["accessors"][prim["indices"]]["count"] == 3 * info["tris"] <= 3 * budget, f"{name}: tris {info['tris']} > {budget}"
    pos = doc["accessors"][prim["attributes"]["POSITION"]]
    lo = pos["min"]
    if name != "peak_star_mirror":
        assert lo[1] <= -0.35, f"{name}: min_y={lo[1]} should extend below grade"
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
        [("peak_observatory", -16), ("peak_guardpost", -2), ("peak_ruins_dais", 14)],
        [("peak_ruin_arch", -16), ("peak_ruin_arch_broken", -6), ("peak_ring_dial", 4), ("peak_starchart_plinth", 13)],
        [
            ("peak_ruin_pillar", -16),
            ("peak_ruin_pillar_short", -10),
            ("peak_mirror_pedestal", -4),
            ("peak_star_mirror", 2),
            ("peak_prayer_flags", 9),
            ("peak_prayer_post", 17),
        ],
    ]
    for row_i, items in enumerate(rows):
        for name, col in items:
            pos = right * col + back * (17.0 - 16.0 * row_i)
            z_off = 0.55 if name == "peak_star_mirror" else 0.0
            if name == "peak_star_mirror":
                load_glb("peak_mirror_pedestal", pos)
            load_glb(name, pos + Vector((0, 0, z_off)))
            dims = data[name + ".glb"]["footprint"]
            kit.box(pos + Vector((dims[0] * 0.45 + 0.65, -dims[1] * 0.45 - 0.55, 0.85)), (0.45, 0.35, 1.7), "1.7m", SCALE_RED)
    preview("contact_sheet", 9.0, sheet=True, target_dir=sheet_dir)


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
        raise ValueError("Unknown peak asset names: " + str(unknown))
    manifest = out / "manifest.json"
    data = json.loads(manifest.read_text()) if (names or want_sheet) and manifest.exists() else {}
    for fn in BUILDERS:
        if (not names and not want_sheet) or fn.__name__ in names:
            data[fn.__name__ + ".glb"] = build_asset(fn)
            verify(fn.__name__, data[fn.__name__ + ".glb"])
            manifest.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
    if (not names or want_sheet) and all((out / (fn.__name__ + ".glb")).exists() and fn.__name__ + ".glb" in data for fn in BUILDERS):
        render_contact_sheet(data)
