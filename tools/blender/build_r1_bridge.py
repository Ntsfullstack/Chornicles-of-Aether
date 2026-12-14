"""Standalone deterministic procedural Blender 5.3.1 builder for the R1 fantasy footbridge.

Outputs:
    assets/custom/environment/river/lam_bridge.glb

Design specs:
    - Single joined mesh, single white Principled BSDF material (no textures),
      linear FLOAT_COLOR CORNER vertex colors exported with export_vertex_color='ACTIVE'.
    - Exact Blender dimensions:
        X width  = 3.600  ([-1.800, +1.800])
        Y length = 11.600 ([-5.800, +5.800])
        Z walk   = 0.000  (flat centered top deck matching collision)
        Z posts  = [-2.100, +1.050]
    - 24 chamfered warm honey/cinnamon planks with bright bevel highlights,
      subtle wood-grain slivers, forged nail pins, dark supporting beams & braces,
      4 pairs of tapered octagonal timber posts with teal lacquer accents and
      antique gold caps on end posts, chunky cream rope lashings, and gently
      sagging double ropes along both sides.
    - Pure Python array construction, no addons, no external resources,
      exports only its own object without clearing the scene.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bpy


# ---------------------------------------------------------------------------
# Constants & Exact Dimensions
# ---------------------------------------------------------------------------

OBJ_NAME = "LamBridge"
MESH_NAME = "LamBridgeMesh"
MAT_NAME = "LamBridgeMat"
VCOL_NAME = "Color"

BRIDGE_WIDTH_X = 3.600
BRIDGE_HALF_X = BRIDGE_WIDTH_X * 0.5  # 1.800
BRIDGE_LENGTH_Y = 11.600
BRIDGE_HALF_Y = BRIDGE_LENGTH_Y * 0.5  # 5.800

POST_Z_MIN = -2.100
POST_Z_MAX_END = 1.050
POST_Z_MAX_INNER = 0.940

POST_CENTER_X = 1.675
POST_MAX_HALF_W = BRIDGE_HALF_X - POST_CENTER_X  # 0.125 -> outer flat face at +/-1.800
POST_YS = (-5.420, -1.810, 1.810, 5.420)

NUM_PLANKS = 24
PLANK_THICKNESS = 0.120
PLANK_CHAMFER = 0.024

OCT_SIDES = 8
OCT_COS = math.cos(math.pi / OCT_SIDES)  # converts flat half-width -> circumradius


# ---------------------------------------------------------------------------
# Color & Vector Utilities
# ---------------------------------------------------------------------------

def srgb_to_linear(c: float) -> float:
    c = 0.0 if c < 0.0 else (1.0 if c > 1.0 else c)
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def srgb_rgb_to_linear_rgba(rgb: tuple[float, float, float]) -> tuple[float, float, float, float]:
    return (
        srgb_to_linear(rgb[0]),
        srgb_to_linear(rgb[1]),
        srgb_to_linear(rgb[2]),
        1.0,
    )


def clamp_rgb(rgb: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        max(0.0, min(1.0, rgb[0])),
        max(0.0, min(1.0, rgb[1])),
        max(0.0, min(1.0, rgb[2])),
    )


def scale_rgb(rgb: tuple[float, float, float], factor: float, add: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> tuple[float, float, float]:
    return clamp_rgb((
        rgb[0] * factor + add[0],
        rgb[1] * factor + add[1],
        rgb[2] * factor + add[2],
    ))


def lerp_rgb(a: tuple[float, float, float], b: tuple[float, float, float], t: float) -> tuple[float, float, float]:
    u = 1.0 - t
    return clamp_rgb((
        a[0] * u + b[0] * t,
        a[1] * u + b[1] * t,
        a[2] * u + b[2] * t,
    ))


def v_sub(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_add(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_mul(a: tuple[float, float, float], s: float) -> tuple[float, float, float]:
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a: tuple[float, float, float], b: tuple[float, float, float]) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_norm(a: tuple[float, float, float]) -> tuple[float, float, float]:
    mag = math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])
    if mag < 1e-12:
        return (0.0, 0.0, 1.0)
    inv = 1.0 / mag
    return (a[0] * inv, a[1] * inv, a[2] * inv)


def _signed_volume(verts: list[tuple[float, float, float]], faces: list[tuple[int, ...]]) -> float:
    vol6 = 0.0
    for f in faces:
        v0 = verts[f[0]]
        for i in range(1, len(f) - 1):
            v1 = verts[f[i]]
            v2 = verts[f[i + 1]]
            vol6 += v_dot(v0, v_cross(v1, v2))
    return vol6 / 6.0


# ---------------------------------------------------------------------------
# Pure-Python Mesh Array Builder
# ---------------------------------------------------------------------------

class MeshArrayBuilder:
    """Accumulates vertices, faces, smooth flags, and linear corner RGBA colors."""

    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.faces: list[tuple[int, ...]] = []
        self.face_smooth: list[bool] = []
        self.loop_rgba: list[float] = []  # flat linear RGBA, 4 floats per face corner

    def add_closed_part(
        self,
        local_verts: list[tuple[float, float, float]],
        local_faces: list[tuple[int, ...]],
        face_corner_srgb: list[list[tuple[float, float, float]]],
        smooth: bool = False,
    ) -> None:
        """Append a closed manifold shell, auto-verifying outward winding via signed volume."""
        flip = _signed_volume(local_verts, local_faces) < 0.0
        base = len(self.verts)
        self.verts.extend(local_verts)
        for f, corners in zip(local_faces, face_corner_srgb):
            if flip:
                f = tuple(reversed(f))
                corners = list(reversed(corners))
            self.faces.append(tuple(base + idx for idx in f))
            self.face_smooth.append(smooth)
            for rgb in corners:
                self.loop_rgba.extend(srgb_rgb_to_linear_rgba(rgb))

    def add_open_faces(
        self,
        local_verts: list[tuple[float, float, float]],
        local_faces: list[tuple[int, ...]],
        face_corner_srgb: list[list[tuple[float, float, float]]],
        smooth: bool = False,
    ) -> None:
        """Append pre-verified outward-wound open-surface faces (e.g., tucked rope tubes)."""
        base = len(self.verts)
        self.verts.extend(local_verts)
        for f, corners in zip(local_faces, face_corner_srgb):
            self.faces.append(tuple(base + idx for idx in f))
            self.face_smooth.append(smooth)
            for rgb in corners:
                self.loop_rgba.extend(srgb_rgb_to_linear_rgba(rgb))

    def tri_count(self) -> int:
        return sum(len(f) - 2 for f in self.faces)

    def bounds(self) -> tuple[tuple[float, float, float], tuple[float, float, float]]:
        xs = [v[0] for v in self.verts]
        ys = [v[1] for v in self.verts]
        zs = [v[2] for v in self.verts]
        return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))


# ---------------------------------------------------------------------------
# Procedural Part Generators
# ---------------------------------------------------------------------------

def add_box(
    builder: MeshArrayBuilder,
    x0: float,
    x1: float,
    y0: float,
    y1: float,
    z0: float,
    z1: float,
    top_rgb: tuple[float, float, float],
    side_rgb: tuple[float, float, float],
    bot_rgb: tuple[float, float, float],
) -> None:
    verts = [
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),  # 0..3 bottom
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1),  # 4..7 top
    ]
    faces = [
        (0, 3, 2, 1),  # bottom
        (4, 5, 6, 7),  # top
        (0, 1, 5, 4),  # -Y
        (1, 2, 6, 5),  # +X
        (2, 3, 7, 6),  # +Y
        (3, 0, 4, 7),  # -X
    ]
    colors = [
        [bot_rgb] * 4,
        [top_rgb] * 4,
        [side_rgb] * 4,
        [side_rgb] * 4,
        [side_rgb] * 4,
        [side_rgb] * 4,
    ]
    builder.add_closed_part(verts, faces, colors, smooth=False)


def add_top_chamfered_box(
    builder: MeshArrayBuilder,
    x0: float,
    x1: float,
    y0: float,
    y1: float,
    z0: float,
    z1: float,
    ch_x: float,
    ch_y: float,
    ch_z: float,
    top_rgb: tuple[float, float, float],
    bevel_y_rgb: tuple[float, float, float],
    bevel_x_rgb: tuple[float, float, float],
    side_y_rgb: tuple[float, float, float],
    side_x_rgb: tuple[float, float, float],
    bot_rgb: tuple[float, float, float],
    top_end_tint: float = 0.94,
) -> None:
    """Closed 10-quad (20-tri) miter-chamfered board/beam with crisp top bevel highlights."""
    zm = z1 - ch_z
    verts = [
        # 0..3 bottom ring
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        # 4..7 upper-outer ring (at chamfer shoulder)
        (x0, y0, zm), (x1, y0, zm), (x1, y1, zm), (x0, y1, zm),
        # 8..11 top inner ring (at z1)
        (x0 + ch_x, y0 + ch_y, z1),
        (x1 - ch_x, y0 + ch_y, z1),
        (x1 - ch_x, y1 - ch_y, z1),
        (x0 + ch_x, y1 - ch_y, z1),
    ]
    faces = [
        (0, 3, 2, 1),    # bottom
        (0, 1, 5, 4),    # -Y wall
        (1, 2, 6, 5),    # +X wall
        (2, 3, 7, 6),    # +Y wall
        (3, 0, 4, 7),    # -X wall
        (4, 5, 9, 8),    # -Y top chamfer
        (5, 6, 10, 9),   # +X top chamfer
        (6, 7, 11, 10),  # +Y top chamfer
        (7, 4, 8, 11),   # -X top chamfer
        (8, 9, 10, 11),  # top flat walk surface
    ]
    # Subtle lengthwise warmth difference on top face corners
    top_l = scale_rgb(top_rgb, top_end_tint)
    top_r = scale_rgb(top_rgb, 1.0 + (1.0 - top_end_tint) * 0.45)
    colors = [
        [bot_rgb] * 4,
        [side_y_rgb] * 4,
        [side_x_rgb] * 4,
        [side_y_rgb] * 4,
        [side_x_rgb] * 4,
        [bevel_y_rgb] * 4,
        [bevel_x_rgb] * 4,
        [bevel_y_rgb] * 4,
        [bevel_x_rgb] * 4,
        [top_l, top_r, top_r, top_l],
    ]
    builder.add_closed_part(verts, faces, colors, smooth=False)


def add_grain_sliver(
    builder: MeshArrayBuilder,
    cx: float,
    cy: float,
    half_len_x: float,
    half_w_y: float,
    height_z: float,
    base_rgb: tuple[float, float, float],
) -> None:
    """Closed 8-tri low-profile elongated beveled wood-grain sliver sitting flush at z=0."""
    ridge_x = half_len_x * 0.58
    verts = [
        (cx - half_len_x, cy, 0.0),           # 0 left tip
        (cx, cy - half_w_y, 0.0),             # 1 front mid
        (cx + half_len_x, cy, 0.0),           # 2 right tip
        (cx, cy + half_w_y, 0.0),             # 3 back mid
        (cx - ridge_x, cy, height_z),         # 4 left crest
        (cx + ridge_x, cy, height_z),         # 5 right crest
    ]
    faces = [
        (0, 3, 2),     # bottom 1
        (0, 2, 1),     # bottom 2
        (0, 1, 4),     # front-left bevel
        (1, 5, 4),     # front-mid bevel
        (1, 2, 5),     # front-right bevel
        (2, 3, 5),     # back-right bevel
        (3, 4, 5),     # back-mid bevel
        (3, 0, 4),     # back-left bevel
    ]
    c_hi = scale_rgb(base_rgb, 1.06)
    c_lo = scale_rgb(base_rgb, 0.92)
    colors = [
        [c_lo] * 3,
        [c_lo] * 3,
        [c_hi] * 3,
        [c_hi] * 3,
        [c_hi] * 3,
        [c_lo] * 3,
        [c_lo] * 3,
        [c_lo] * 3,
    ]
    builder.add_closed_part(verts, faces, colors, smooth=False)


def add_forged_nail_pin(
    builder: MeshArrayBuilder,
    cx: float,
    cy: float,
    radius: float,
    height_z: float,
    yaw: float,
) -> None:
    """Closed 6-tri forged rose-head iron/bronze timber nail pin flush on z=0."""
    c = math.cos(yaw)
    s = math.sin(yaw)
    corners_2d = [(-radius, -radius), (radius, -radius), (radius, radius), (-radius, radius)]
    verts = [
        (cx + dx * c - dy * s, cy + dx * s + dy * c, 0.0)
        for dx, dy in corners_2d
    ]
    verts.append((cx, cy, height_z))  # 4 apex
    faces = [
        (0, 3, 2, 1),  # bottom (2 tris)
        (0, 1, 4),     # front facet
        (1, 2, 4),     # right facet
        (2, 3, 4),     # back facet
        (3, 0, 4),     # left facet
    ]
    iron_dark = (0.20, 0.16, 0.14)
    iron_mid = (0.28, 0.23, 0.20)
    iron_glint = (0.44, 0.37, 0.31)
    colors = [
        [iron_dark] * 4,
        [iron_mid, iron_mid, iron_glint],
        [iron_dark, iron_dark, iron_mid],
        [iron_dark, iron_dark, iron_mid],
        [iron_mid, iron_mid, iron_glint],
    ]
    builder.add_closed_part(verts, faces, colors, smooth=False)


def add_angled_brace(
    builder: MeshArrayBuilder,
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    half_w_y: float,
    half_thick: float,
    rgb_hi: tuple[float, float, float],
    rgb_mid: tuple[float, float, float],
    rgb_lo: tuple[float, float, float],
) -> None:
    """Closed 12-tri angled timber knee brace between p0 and p1 in the X-Z plane."""
    axis = v_norm(v_sub(p1, p0))
    # Brace lies in X-Z plane, so local Y is (0, 1, 0) and thickness perp is axis x Y
    side_y = (0.0, 1.0, 0.0)
    perp = v_norm(v_cross(axis, side_y))

    def ring(pt: tuple[float, float, float]) -> list[tuple[float, float, float]]:
        return [
            v_add(pt, v_add(v_mul(perp, -half_thick), v_mul(side_y, -half_w_y))),
            v_add(pt, v_add(v_mul(perp, +half_thick), v_mul(side_y, -half_w_y))),
            v_add(pt, v_add(v_mul(perp, +half_thick), v_mul(side_y, +half_w_y))),
            v_add(pt, v_add(v_mul(perp, -half_thick), v_mul(side_y, +half_w_y))),
        ]

    verts = ring(p0) + ring(p1)
    faces = [
        (0, 3, 2, 1),
        (4, 5, 6, 7),
        (0, 1, 5, 4),
        (1, 2, 6, 5),
        (2, 3, 7, 6),
        (3, 0, 4, 7),
    ]
    colors = [
        [rgb_lo] * 4,
        [rgb_lo] * 4,
        [rgb_mid] * 4,
        [rgb_hi] * 4,
        [rgb_mid] * 4,
        [rgb_lo] * 4,
    ]
    builder.add_closed_part(verts, faces, colors, smooth=False)


def add_tapered_post(
    builder: MeshArrayBuilder,
    cx: float,
    cy: float,
    is_end_post: bool,
) -> None:
    """Closed octagonal tapered timber post from z=-2.10 to +0.94 (inner) or +1.05 (end).

    Includes integrated lower cream lashing bulge, vibrant teal lacquer collar band,
    and gleaming antique gold eaves-cap + finial on the 4 end posts.
    """
    # Palette
    wet_piling = (0.16, 0.13, 0.10)
    dark_walnut = (0.31, 0.20, 0.13)
    warm_timber = (0.47, 0.30, 0.18)
    timber_cap_side = (0.58, 0.40, 0.24)
    timber_cap_top = (0.72, 0.53, 0.33)

    cream_lo = (0.60, 0.52, 0.39)
    cream_hi = (0.90, 0.84, 0.70)

    teal_lo = (0.07, 0.37, 0.39)
    teal_main = (0.12, 0.58, 0.58)
    teal_hi = (0.25, 0.76, 0.74)

    gold_under = (0.44, 0.30, 0.11)
    gold_rim = (0.80, 0.61, 0.23)
    gold_dome = (0.89, 0.71, 0.31)
    gold_tip = (0.97, 0.86, 0.50)

    # Ring specs: (z, flat_half_width)
    # Segment colors: (bottom_ring_rgb, top_ring_rgb) per band between rings[i] and rings[i+1]
    if is_end_post:
        rings = [
            (POST_Z_MIN, POST_MAX_HALF_W),  # 0: -2.100, exact hw=0.125 -> |x|=1.800
            (0.000, 0.112),                 # 1: deck level
            (0.235, 0.108),                 # 2: lower lashing start
            (0.280, 0.122),                 # 3: lower lashing crest
            (0.325, 0.106),                 # 4: lower lashing end
            (0.660, 0.100),                 # 5: upper shaft end
            (0.690, 0.110),                 # 6: teal collar lower bevel
            (0.815, 0.110),                 # 7: teal collar top
            (0.855, POST_MAX_HALF_W),       # 8: gold cap eaves, exact hw=0.125 -> |x|=1.800
            (0.945, 0.088),                 # 9: gold cap dome shoulder
            (POST_Z_MAX_END, 0.020),        # 10: +1.050 gold finial apex
        ]
        seg_colors = [
            (wet_piling, dark_walnut),      # 0..1 submerged -> deck
            (dark_walnut, warm_timber),     # 1..2 lower shaft
            (cream_lo, cream_lo),           # 2..3 lower lashing underside
            (cream_hi, cream_hi),           # 3..4 lower lashing sunlit top
            (warm_timber, warm_timber),     # 4..5 upper shaft
            (teal_lo, teal_main),           # 5..6 teal lower bevel
            (teal_main, teal_hi),           # 6..7 teal lacquer sleeve
            (gold_under, gold_rim),         # 7..8 gold cap flared eaves
            (gold_rim, gold_dome),          # 8..9 gold dome
            (gold_dome, gold_tip),          # 9..10 gold finial bud
        ]
        top_cap_rgb = gold_tip
    else:
        rings = [
            (POST_Z_MIN, POST_MAX_HALF_W),  # 0: -2.100, exact hw=0.125 -> |x|=1.800
            (0.000, 0.110),                 # 1: deck level
            (0.235, 0.106),                 # 2: lower lashing start
            (0.280, 0.121),                 # 3: lower lashing crest
            (0.325, 0.104),                 # 4: lower lashing end
            (0.690, 0.098),                 # 5: upper shaft end
            (0.720, 0.107),                 # 6: teal collar lower bevel
            (0.850, 0.107),                 # 7: teal collar top
            (POST_Z_MAX_INNER, 0.052),      # 8: +0.940 chamfered honey-wood cap
        ]
        seg_colors = [
            (wet_piling, dark_walnut),      # 0..1 submerged -> deck
            (dark_walnut, warm_timber),     # 1..2 lower shaft
            (cream_lo, cream_lo),           # 2..3 lower lashing underside
            (cream_hi, cream_hi),           # 3..4 lower lashing sunlit top
            (warm_timber, warm_timber),     # 4..5 upper shaft
            (teal_lo, teal_main),           # 5..6 teal lower bevel
            (teal_main, teal_hi),           # 6..7 teal lacquer sleeve
            (timber_cap_side, timber_cap_top),  # 7..8 chamfered wooden cap
        ]
        top_cap_rgb = timber_cap_top

    # Flat-sided octagon angles (22.5 deg + k*45 deg) so faces align cleanly to X and Y axes
    angles = [(k + 0.5) * (2.0 * math.pi / OCT_SIDES) for k in range(OCT_SIDES)]
    unit_xy = [(math.cos(a), math.sin(a)) for a in angles]

    verts: list[tuple[float, float, float]] = []
    for z, hw in rings:
        r = hw / OCT_COS
        for ux, uy in unit_xy:
            verts.append((cx + r * ux, cy + r * uy, z))

    faces: list[tuple[int, ...]] = []
    colors: list[list[tuple[float, float, float]]] = []

    # Bottom cap (ring 0, outward -Z)
    faces.append(tuple(reversed(range(OCT_SIDES))))
    colors.append([wet_piling] * OCT_SIDES)

    # Side ring segments with subtle directional warm-sun shading around the octagon
    for s_idx, (c_bot, c_top) in enumerate(seg_colors):
        r0 = s_idx * OCT_SIDES
        r1 = (s_idx + 1) * OCT_SIDES
        for k in range(OCT_SIDES):
            kn = (k + 1) % OCT_SIDES
            # Subtle directional facet highlight so octagonal bevels pop
            ang_mid = (k + 1.0) * (2.0 * math.pi / OCT_SIDES)
            sun = 0.96 + 0.07 * math.cos(ang_mid - 0.7)
            cb = scale_rgb(c_bot, sun)
            ct = scale_rgb(c_top, sun)
            faces.append((r0 + k, r0 + kn, r1 + kn, r1 + k))
            colors.append([cb, cb, ct, ct])

    # Top cap (last ring, outward +Z)
    top_start = (len(rings) - 1) * OCT_SIDES
    faces.append(tuple(top_start + k for k in range(OCT_SIDES)))
    colors.append([top_cap_rgb] * OCT_SIDES)

    builder.add_closed_part(verts, faces, colors, smooth=False)


def add_upper_rope_lashing(
    builder: MeshArrayBuilder,
    cx: float,
    cy: float,
    cz: float,
    tilt_x_rad: float,
) -> None:
    """Closed 48-tri chunky tilted cream rope lashing collar wrapped around upper post.

    Tilted around X-axis only so its X extent stays strictly within POST_CENTER_X +/- 0.124 (< 1.800).
    """
    hw_in = 0.092
    hw_out = 0.124
    half_h = 0.056

    r_in = hw_in / OCT_COS
    r_out = hw_out / OCT_COS

    profile = [
        (r_in, +half_h),   # 0 inner top
        (r_out, 0.0),      # 1 outer chunky ridge
        (r_in, -half_h),   # 2 inner bottom
    ]
    n_prof = len(profile)

    ct = math.cos(tilt_x_rad)
    st = math.sin(tilt_x_rad)

    angles = [(k + 0.5) * (2.0 * math.pi / OCT_SIDES) for k in range(OCT_SIDES)]
    verts: list[tuple[float, float, float]] = []
    for a in angles:
        ux = math.cos(a)
        uy = math.sin(a)
        for rad, dz in profile:
            lx = rad * ux
            ly = rad * uy
            lz = dz
            # Rotate around X axis only -> lx unchanged!
            ry = ly * ct - lz * st
            rz = ly * st + lz * ct
            verts.append((cx + lx, cy + ry, cz + rz))

    cream_top = (0.93, 0.87, 0.74)
    cream_mid = (0.83, 0.75, 0.60)
    cream_bot = (0.58, 0.50, 0.37)

    faces: list[tuple[int, ...]] = []
    colors: list[list[tuple[float, float, float]]] = []

    for k in range(OCT_SIDES):
        kn = (k + 1) % OCT_SIDES
        b0 = k * n_prof
        b1 = kn * n_prof
        # Subtle hemp twist brightness alternation around the collar
        twist = 1.03 if (k % 2 == 0) else 0.96
        for p in range(n_prof):
            pn = (p + 1) % n_prof
            faces.append((b0 + p, b0 + pn, b1 + pn, b1 + p))
            if p == 0:
                c0 = scale_rgb(cream_top, twist)
                c1 = scale_rgb(cream_mid, twist)
            elif p == 1:
                c0 = scale_rgb(cream_mid, twist)
                c1 = scale_rgb(cream_bot, twist)
            else:
                c0 = cream_bot
                c1 = cream_bot
            colors.append([c0, c1, c1, c0])

    builder.add_closed_part(verts, faces, colors, smooth=True)


def add_sagging_rope_span(
    builder: MeshArrayBuilder,
    x: float,
    y0: float,
    y1: float,
    z_attach: float,
    sag: float,
    radius: float,
    length_segs: int,
    radial_sides: int,
    angle_offset: float = 0.0,
) -> None:
    """Smooth-shaded gently sagging cream hemp rope span tucked into posts at y0 and y1."""
    points: list[tuple[float, float, float]] = []
    tangents: list[tuple[float, float, float]] = []

    dy = y1 - y0
    for i in range(length_segs + 1):
        t = i / length_segs
        y = y0 + dy * t
        z = z_attach - 4.0 * sag * t * (1.0 - t)
        dz_dt = -4.0 * sag * (1.0 - 2.0 * t)
        points.append((x, y, z))
        tangents.append(v_norm((0.0, dy, dz_dt)))

    verts: list[tuple[float, float, float]] = []
    ring_centers: list[tuple[float, float, float]] = []
    for pt, tan in zip(points, tangents):
        # Local frame: N = (+1, 0, 0), B = cross(N, tan) points roughly +Z
        n_vec = (1.0, 0.0, 0.0)
        b_vec = v_norm(v_cross(n_vec, tan))
        ring_centers.append(pt)
        for k in range(radial_sides):
            ang = angle_offset + k * (2.0 * math.pi / radial_sides)
            ca = math.cos(ang)
            sa = math.sin(ang)
            vx = pt[0] + radius * (ca * n_vec[0] + sa * b_vec[0])
            vy = pt[1] + radius * (ca * n_vec[1] + sa * b_vec[1])
            vz = pt[2] + radius * (ca * n_vec[2] + sa * b_vec[2])
            verts.append((vx, vy, vz))

    cream_top = (0.92, 0.86, 0.72)
    cream_mid = (0.80, 0.72, 0.57)
    cream_bot = (0.56, 0.48, 0.36)

    def rope_corner_rgb(ring_idx: int, side_idx: int) -> tuple[float, float, float]:
        ang = angle_offset + side_idx * (2.0 * math.pi / radial_sides)
        up = math.sin(ang)  # +1 at top of rope, -1 at underside
        if up >= 0.0:
            base = lerp_rgb(cream_mid, cream_top, up)
        else:
            base = lerp_rgb(cream_mid, cream_bot, -up)
        # Subtle braided twist modulation along span
        braid = 1.045 if ((ring_idx + side_idx) % 2 == 0) else 0.955
        return scale_rgb(base, braid)

    faces: list[tuple[int, ...]] = []
    colors: list[list[tuple[float, float, float]]] = []

    for i in range(length_segs):
        r0 = i * radial_sides
        r1 = (i + 1) * radial_sides
        mid_center = v_mul(v_add(ring_centers[i], ring_centers[i + 1]), 0.5)
        for k in range(radial_sides):
            kn = (k + 1) % radial_sides
            f = (r0 + k, r0 + kn, r1 + kn, r1 + k)
            # Explicitly verify outward radial normal
            v0, v1, v2, v3 = verts[f[0]], verts[f[1]], verts[f[2]], verts[f[3]]
            fc = v_mul(v_add(v_add(v0, v1), v_add(v2, v3)), 0.25)
            fn = v_cross(v_sub(v1, v0), v_sub(v2, v0))
            c_list = [
                rope_corner_rgb(i, k),
                rope_corner_rgb(i, kn),
                rope_corner_rgb(i + 1, kn),
                rope_corner_rgb(i + 1, k),
            ]
            if v_dot(fn, v_sub(fc, mid_center)) < 0.0:
                f = tuple(reversed(f))
                c_list = list(reversed(c_list))
            faces.append(f)
            colors.append(c_list)

    builder.add_open_faces(verts, faces, colors, smooth=True)


# ---------------------------------------------------------------------------
# Full Bridge Assembly
# ---------------------------------------------------------------------------

def build_bridge_arrays() -> MeshArrayBuilder:
    rng = random.Random(20261215)
    builder = MeshArrayBuilder()

    # 1. Cross Planks (24 planks spanning EXACTLY y = -5.800 to +5.800, flat top z = 0.000)
    wood_palette = [
        (0.76, 0.54, 0.30),  # sunlit honey
        (0.70, 0.46, 0.26),  # golden apricot oak
        (0.62, 0.38, 0.22),  # cinnamon cedar
        (0.57, 0.35, 0.21),  # toasted chestnut
        (0.67, 0.50, 0.33),  # weathered drift-honey
        (0.69, 0.43, 0.24),  # spiced amber
    ]
    warm_highlight_target = (0.96, 0.84, 0.62)

    raw_widths = [0.438 + rng.uniform(-0.022, 0.022) for _ in range(NUM_PLANKS)]
    raw_gaps = [0.044 + rng.uniform(-0.006, 0.007) for _ in range(NUM_PLANKS - 1)]
    raw_total = sum(raw_widths) + sum(raw_gaps)
    scale_y = BRIDGE_LENGTH_Y / raw_total
    plank_widths = [w * scale_y for w in raw_widths]
    plank_gaps = [g * scale_y for g in raw_gaps]

    plank_spans: list[tuple[float, float, tuple[float, float, float]]] = []
    cur_y = -BRIDGE_HALF_Y
    prev_palette_idx = -1

    for idx in range(NUM_PLANKS):
        y0 = -BRIDGE_HALF_Y if idx == 0 else cur_y
        y1 = BRIDGE_HALF_Y if idx == NUM_PLANKS - 1 else (cur_y + plank_widths[idx])
        cur_y = y1 + (plank_gaps[idx] if idx < NUM_PLANKS - 1 else 0.0)

        # Pick a varied wood color never repeating the adjacent plank
        p_idx = rng.randrange(len(wood_palette))
        if p_idx == prev_palette_idx:
            p_idx = (p_idx + 1 + rng.randrange(len(wood_palette) - 1)) % len(wood_palette)
        prev_palette_idx = p_idx
        base_wood = wood_palette[p_idx]
        # Subtle seeded warm/cool micro-variation
        base_wood = clamp_rgb((
            base_wood[0] + rng.uniform(-0.022, 0.022),
            base_wood[1] + rng.uniform(-0.018, 0.018),
            base_wood[2] + rng.uniform(-0.014, 0.014),
        ))

        # Subtle organic plank end variation, tucked neatly into side post line (|x| <= 1.69)
        x0 = -1.665 + rng.uniform(-0.022, 0.018)
        x1 = +1.665 + rng.uniform(-0.018, 0.022)
        ch_y = PLANK_CHAMFER + rng.uniform(-0.003, 0.003)
        ch_x = PLANK_CHAMFER + rng.uniform(-0.003, 0.003)

        top_rgb = scale_rgb(base_wood, 1.05, (0.01, 0.006, 0.0))
        bevel_y_rgb = lerp_rgb(base_wood, warm_highlight_target, 0.36)
        bevel_x_rgb = lerp_rgb(base_wood, warm_highlight_target, 0.24)
        side_y_rgb = scale_rgb(base_wood, 0.54)
        side_x_rgb = scale_rgb(base_wood, 0.70)
        bot_rgb = scale_rgb(base_wood, 0.40)

        add_top_chamfered_box(
            builder=builder,
            x0=x0,
            x1=x1,
            y0=y0,
            y1=y1,
            z0=-PLANK_THICKNESS,
            z1=0.0,
            ch_x=ch_x,
            ch_y=ch_y,
            ch_z=PLANK_CHAMFER,
            top_rgb=top_rgb,
            bevel_y_rgb=bevel_y_rgb,
            bevel_x_rgb=bevel_x_rgb,
            side_y_rgb=side_y_rgb,
            side_x_rgb=side_x_rgb,
            bot_rgb=bot_rgb,
            top_end_tint=0.95 if (idx % 2 == 0) else 1.04,
        )
        plank_spans.append((y0, y1, base_wood))

    # 2. Subtle Wood-Grain Slivers (18 slivers distributed cleanly across planks)
    sliver_indices = [0, 1, 2, 4, 5, 7, 8, 10, 11, 12, 14, 15, 17, 18, 19, 21, 22, 23]
    for s_i, p_idx in enumerate(sliver_indices):
        y0, y1, base_wood = plank_spans[p_idx]
        ymid = 0.5 * (y0 + y1)
        half_len = rng.uniform(0.38, 0.68)
        cx = rng.uniform(-0.72, 0.72)
        cy = ymid + rng.uniform(-0.085, 0.085)
        half_w = rng.uniform(0.018, 0.028)
        if s_i % 2 == 0:
            sliver_rgb = lerp_rgb(base_wood, warm_highlight_target, 0.28)
        else:
            sliver_rgb = scale_rgb(base_wood, 0.78)
        add_grain_sliver(
            builder=builder,
            cx=cx,
            cy=cy,
            half_len_x=half_len,
            half_w_y=half_w,
            height_z=0.0035,
            base_rgb=sliver_rgb,
        )

    # 3. Forged Nail Pins (48 pins: 2 per plank positioned over the dark supporting stringers)
    for idx, (y0, y1, _wood) in enumerate(plank_spans):
        ymid = 0.5 * (y0 + y1)
        for sign_x in (-1.0, 1.0):
            nx = sign_x * (1.12 + rng.uniform(-0.035, 0.035))
            ny = ymid + rng.uniform(-0.075, 0.075)
            yaw = rng.uniform(0.0, math.pi * 0.5)
            add_forged_nail_pin(
                builder=builder,
                cx=nx,
                cy=ny,
                radius=0.021,
                height_z=0.0085,
                yaw=yaw,
            )

    # 4. Dark Supporting Beams, Cross-Bearers & River-Pier Knee Braces
    beam_top = (0.28, 0.18, 0.12)
    beam_bevel = (0.34, 0.22, 0.15)
    beam_side = (0.20, 0.12, 0.08)
    beam_bot = (0.12, 0.08, 0.05)

    # 2 main longitudinal stringer beams under the planks at x = +/-1.12
    for sign_x in (-1.0, 1.0):
        bx = sign_x * 1.12
        add_box(
            builder,
            bx - 0.12, bx + 0.12,
            -5.74, 5.74,
            -0.34, -0.115,
            beam_top, beam_side, beam_bot,
        )

    # 1 central keel spine beam
    add_box(
        builder,
        -0.09, 0.09,
        -5.68, 5.68,
        -0.28, -0.115,
        beam_top, beam_side, beam_bot,
    )

    # 4 chamfered transverse cross-bearers linking each pair of posts under the stringers
    for py in POST_YS:
        add_top_chamfered_box(
            builder=builder,
            x0=-1.72,
            x1=1.72,
            y0=py - 0.12,
            y1=py + 0.12,
            z0=-0.54,
            z1=-0.32,
            ch_x=0.03,
            ch_y=0.025,
            ch_z=0.025,
            top_rgb=beam_top,
            bevel_y_rgb=beam_bevel,
            bevel_x_rgb=beam_bevel,
            side_y_rgb=beam_side,
            side_x_rgb=beam_side,
            bot_rgb=beam_bot,
            top_end_tint=0.96,
        )

    # 4 diagonal knee braces on the 2 central river piers (y = +/-1.81)
    for py in (POST_YS[1], POST_YS[2]):
        for sign_x in (-1.0, 1.0):
            add_angled_brace(
                builder=builder,
                p0=(sign_x * 1.58, py, -1.08),
                p1=(sign_x * 1.04, py, -0.46),
                half_w_y=0.065,
                half_thick=0.065,
                rgb_hi=beam_bevel,
                rgb_mid=beam_side,
                rgb_lo=beam_bot,
            )

    # 5. Four Pairs of Tapered Octagonal Timber Posts + Teal Lacquer + Gold End Caps
    for p_idx, py in enumerate(POST_YS):
        is_end = (p_idx == 0 or p_idx == len(POST_YS) - 1)
        for sign_x in (-1.0, 1.0):
            px = sign_x * POST_CENTER_X
            add_tapered_post(builder, cx=px, cy=py, is_end_post=is_end)

            # Thick chunky tilted cream rope lashing around upper handrail tie-point
            tilt_sign = 1.0 if ((p_idx + (0 if sign_x < 0 else 1)) % 2 == 0) else -1.0
            add_upper_rope_lashing(
                builder=builder,
                cx=px,
                cy=py,
                cz=0.585,
                tilt_x_rad=math.radians(7.0 * tilt_sign),
            )

    # 6. Gently Sagging Double Cream Ropes Along Both Sides (3 bays x 2 sides x 2 heights)
    for sign_x in (-1.0, 1.0):
        rx = sign_x * POST_CENTER_X
        for bay in range(len(POST_YS) - 1):
            y_start = POST_YS[bay]
            y_end = POST_YS[bay + 1]
            # Upper thick handrail rope (6-sided smooth-shaded, 6 lengthwise segments)
            add_sagging_rope_span(
                builder=builder,
                x=rx,
                y0=y_start,
                y1=y_end,
                z_attach=0.585,
                sag=0.145,
                radius=0.036,
                length_segs=6,
                radial_sides=6,
                angle_offset=math.pi / 6.0,
            )
            # Lower secondary guide rope (4-sided smooth-shaded diamond orientation, 5 segments)
            add_sagging_rope_span(
                builder=builder,
                x=rx,
                y0=y_start,
                y1=y_end,
                z_attach=0.280,
                sag=0.105,
                radius=0.024,
                length_segs=5,
                radial_sides=4,
                angle_offset=math.pi / 4.0,
            )

    return builder


# ---------------------------------------------------------------------------
# Blender Mesh, Material, and Safe GLB Export
# ---------------------------------------------------------------------------

def _resolve_output_path() -> Path:
    rel = Path("assets/custom/environment/river/lam_bridge.glb")
    candidates: list[Path] = []
    file_var = globals().get("__file__")
    if file_var:
        p = Path(str(file_var)).resolve()
        if len(p.parents) >= 3:
            candidates.append(p.parents[2])
        candidates.append(p.parent)
    candidates.append(Path.cwd())
    candidates.append(Path(r"C:\Users\hotbo\.gemini\antigravity\scratch\Chornicles-of-Aether"))
    for base in candidates:
        if (base / "assets").exists() or (base / "tools").exists():
            out = base / rel
            out.parent.mkdir(parents=True, exist_ok=True)
            return out
    out = candidates[0] / rel
    out.parent.mkdir(parents=True, exist_ok=True)
    return out


def _get_or_create_white_material() -> bpy.types.Material:
    mat = bpy.data.materials.get(MAT_NAME)
    if mat is not None:
        if not (mat.get("coa_generated_bridge") == True):
            raise RuntimeError(
                f"Existing material '{MAT_NAME}' is not tagged with 'coa_generated_bridge' == True; "
                "refusing to modify unrelated material."
            )
    else:
        mat = bpy.data.materials.new(name=MAT_NAME)
        mat["coa_generated_bridge"] = True
    if hasattr(mat, "use_nodes"):
        try:
            mat.use_nodes = True
        except Exception:
            pass

    nt = mat.node_tree
    nt.nodes.clear()

    out_node = nt.nodes.new("ShaderNodeOutputMaterial")
    out_node.location = (320.0, 0.0)

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (0.0, 0.0)
    bsdf.inputs["Base Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    if "Metallic" in bsdf.inputs:
        bsdf.inputs["Metallic"].default_value = 0.0
    if "Roughness" in bsdf.inputs:
        bsdf.inputs["Roughness"].default_value = 0.78
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.35

    try:
        vcol_node = nt.nodes.new("ShaderNodeVertexColor")
        vcol_node.layer_name = VCOL_NAME
        vcol_out = vcol_node.outputs["Color"]
    except Exception:
        vcol_node = nt.nodes.new("ShaderNodeAttribute")
        vcol_node.attribute_name = VCOL_NAME
        vcol_out = vcol_node.outputs["Color"]
    vcol_node.location = (-280.0, 0.0)

    nt.links.new(vcol_out, bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out_node.inputs["Surface"])
    return mat


def _replace_own_object(mesh: bpy.types.Mesh) -> bpy.types.Object:
    """Create or replace ONLY our own LamBridge object without touching other scene objects."""
    existing = bpy.data.objects.get(OBJ_NAME)
    if existing is not None:
        if not (existing.get("coa_generated_bridge") == True):
            raise RuntimeError(
                f"Existing object '{OBJ_NAME}' is not tagged with 'coa_generated_bridge' == True; "
                "refusing to overwrite unrelated object."
            )
        old_data = existing.data
        bpy.data.objects.remove(existing, do_unlink=True)
        if old_data is not None and old_data.users == 0 and isinstance(old_data, bpy.types.Mesh):
            bpy.data.meshes.remove(old_data)

    mesh.name = MESH_NAME
    obj = bpy.data.objects.new(OBJ_NAME, mesh)
    obj["coa_generated_bridge"] = True
    bpy.context.scene.collection.objects.link(obj)
    obj.location = (0.0, 0.0, 0.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    return obj


def _export_own_glb(obj: bpy.types.Object, output_path: Path) -> None:
    view_layer = bpy.context.view_layer

    # Ensure Object Mode if another object was left in an edit mode
    if bpy.context.mode != "OBJECT":
        try:
            bpy.ops.object.mode_set(mode="OBJECT")
        except Exception:
            pass

    prev_active = view_layer.objects.active
    prev_selected = [o for o in view_layer.objects if o.select_get()]

    try:
        for o in view_layer.objects:
            o.select_set(False)
        obj.select_set(True)
        view_layer.objects.active = obj

        desired_kwargs = {
            "filepath": str(output_path),
            "export_format": "GLB",
            "use_selection": True,
            "export_apply": True,
            "export_yup": True,
            "export_normals": True,
            "export_texcoords": False,
            "export_tangents": False,
            "export_materials": "EXPORT",
            "export_vertex_color": "ACTIVE",
            "export_all_vertex_colors": False,
            "export_active_vertex_color_when_no_material": True,
            "export_animations": False,
            "export_skins": False,
            "export_morph": False,
            "export_lights": False,
            "export_cameras": False,
        }
        valid_keys = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
        export_kwargs = {k: v for k, v in desired_kwargs.items() if k in valid_keys}
        bpy.ops.export_scene.gltf(**export_kwargs)
    finally:
        # Leave scene intact; keep our own object cleanly selected & active if nothing else was
        if prev_selected:
            for o in view_layer.objects:
                o.select_set(False)
            for o in prev_selected:
                if o.name in bpy.data.objects:
                    o.select_set(True)
            if prev_active is not None and prev_active.name in bpy.data.objects:
                view_layer.objects.active = prev_active
        else:
            obj.select_set(True)
            view_layer.objects.active = obj


def build_and_export() -> bpy.types.Object:
    existing = bpy.data.objects.get(OBJ_NAME)
    if existing is not None and not (existing.get("coa_generated_bridge") == True):
        raise RuntimeError(
            f"Existing object '{OBJ_NAME}' is not tagged with 'coa_generated_bridge' == True; "
            "refusing to overwrite unrelated object."
        )
    existing_mat = bpy.data.materials.get(MAT_NAME)
    if existing_mat is not None and not (existing_mat.get("coa_generated_bridge") == True):
        raise RuntimeError(
            f"Existing material '{MAT_NAME}' is not tagged with 'coa_generated_bridge' == True; "
            "refusing to modify unrelated material."
        )

    builder = build_bridge_arrays()

    # Validate exact dimensional constraints before creating Blender data
    bmin, bmax = builder.bounds()
    dim_x = bmax[0] - bmin[0]
    dim_y = bmax[1] - bmin[1]
    dim_z = bmax[2] - bmin[2]
    tris = builder.tri_count()

    assert abs(dim_x - BRIDGE_WIDTH_X) < 1e-4, f"Expected X width {BRIDGE_WIDTH_X}, got {dim_x:.6f}"
    assert abs(dim_y - BRIDGE_LENGTH_Y) < 1e-4, f"Expected Y length {BRIDGE_LENGTH_Y}, got {dim_y:.6f}"
    assert abs(bmin[2] - POST_Z_MIN) < 1e-4, f"Expected min Z {POST_Z_MIN}, got {bmin[2]:.6f}"
    assert abs(bmax[2] - POST_Z_MAX_END) < 1e-4, f"Expected max Z {POST_Z_MAX_END}, got {bmax[2]:.6f}"
    assert tris < 3500, f"Triangle count {tris} exceeded 3500 budget"

    # Build fresh Blender mesh from arrays
    mesh = bpy.data.meshes.new(MESH_NAME)
    mesh.from_pydata(builder.verts, [], builder.faces)
    mesh.update()

    # Apply per-polygon smooth/flat shading
    mesh.polygons.foreach_set("use_smooth", builder.face_smooth)

    # Create linear FLOAT_COLOR CORNER vertex color attribute and set ACTIVE
    vcol = mesh.color_attributes.new(name=VCOL_NAME, type="FLOAT_COLOR", domain="CORNER")
    expected_floats = len(mesh.loops) * 4
    assert len(builder.loop_rgba) == expected_floats, (
        f"Loop color float mismatch: {len(builder.loop_rgba)} vs {expected_floats}"
    )
    vcol.data.foreach_set("color", builder.loop_rgba)
    mesh.color_attributes.active_color = vcol
    mesh.color_attributes.active_color_index = 0
    mesh.color_attributes.render_color_index = 0

    # Assign single white Principled BSDF material (no textures)
    mat = _get_or_create_white_material()
    mesh.materials.clear()
    mesh.materials.append(mat)
    mesh.update()

    # Link into scene without clearing or altering other scene objects
    obj = _replace_own_object(mesh)

    # Export ONLY our own object to GLB
    output_path = _resolve_output_path()
    _export_own_glb(obj, output_path)

    print(
        f"[LamBridge] Exported {output_path} | "
        f"verts={len(mesh.vertices)} polys={len(mesh.polygons)} tris={tris} | "
        f"X=[{bmin[0]:.3f}, {bmax[0]:.3f}] (w={dim_x:.3f}) "
        f"Y=[{bmin[1]:.3f}, {bmax[1]:.3f}] (l={dim_y:.3f}) "
        f"Z=[{bmin[2]:.3f}, {bmax[2]:.3f}] (h={dim_z:.3f})"
    )
    return obj


build_and_export()
