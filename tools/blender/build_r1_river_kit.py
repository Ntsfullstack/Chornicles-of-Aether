"""Procedural R1 River Glen Environment Kit Builder for Blender 5.3.

Generates and exports 10 single-mesh, single-material, vertex-colored (CORNER
FLOAT_COLOR linear) low-poly GLB assets under assets/custom/environment/river/.
Deterministic, zero external dependencies, preserves existing scene objects.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bpy

# ---------------------------------------------------------------------------
# Constants & Palette (sRGB authoring colors -> converted to linear at store)
# ---------------------------------------------------------------------------

SUN_DIR = (0.45, -0.35, 0.82)
KIT_TAG = "r1_river_kit_asset"
COLLECTION_NAME = "R1_River_Kit"
MATERIAL_NAME = "R1_River_White_Mat"

# Bark / Wood
C_BARK_AO = (0.14, 0.08, 0.08)
C_BARK_MID = (0.39, 0.21, 0.14)
C_BARK_HI = (0.58, 0.34, 0.21)
C_BARK_MOSS = (0.24, 0.37, 0.16)

# Foliage (dark jade underside -> luminous lime sunlit tips)
FOLIAGE_RAMP = (
    (0.00, (0.07, 0.23, 0.21)),
    (0.28, (0.13, 0.39, 0.24)),
    (0.56, (0.27, 0.57, 0.22)),
    (0.80, (0.54, 0.78, 0.22)),
    (1.00, (0.76, 0.89, 0.30)),
)

# Painterly tree/shrub canopy (deep cool jade -> lush jade green -> sunlit yellow tips)
CANOPY_RAMP = (
    (0.00, (0.05, 0.20, 0.21)),
    (0.24, (0.09, 0.35, 0.26)),
    (0.48, (0.19, 0.53, 0.25)),
    (0.72, (0.46, 0.76, 0.21)),
    (0.89, (0.76, 0.89, 0.23)),
    (1.00, (0.93, 0.95, 0.33)),
)

# Sedge
SEDGE_RAMP = (
    (0.00, (0.09, 0.24, 0.18)),
    (0.35, (0.22, 0.49, 0.23)),
    (0.72, (0.52, 0.74, 0.26)),
    (1.00, (0.77, 0.87, 0.37)),
)

# Wildflower Bells
BELL_BLUE = ((0.24, 0.20, 0.62), (0.45, 0.43, 0.89), (0.72, 0.74, 0.99))
BELL_PINK = ((0.60, 0.18, 0.36), (0.89, 0.39, 0.57), (0.99, 0.73, 0.77))
BELL_THROAT = (0.98, 0.90, 0.55)

# Warm Sandstone & Moss
STONE_RAMP = (
    (0.00, (0.28, 0.21, 0.19)),
    (0.32, (0.49, 0.37, 0.29)),
    (0.68, (0.70, 0.55, 0.40)),
    (1.00, (0.87, 0.75, 0.58)),
)
PEACH_STONE_RAMP = (
    (0.00, (0.30, 0.25, 0.37)),
    (0.26, (0.56, 0.41, 0.41)),
    (0.56, (0.81, 0.58, 0.44)),
    (0.82, (0.91, 0.72, 0.54)),
    (1.00, (0.97, 0.85, 0.65)),
)
C_LAVENDER_SHADOW = (0.31, 0.27, 0.46)
C_WARM_SAND_TOP = (0.98, 0.86, 0.65)
MOSS_RAMP = (
    (0.00, (0.12, 0.30, 0.16)),
    (0.45, (0.28, 0.55, 0.20)),
    (0.82, (0.50, 0.74, 0.23)),
    (1.00, (0.69, 0.85, 0.30)),
)

# Driftwood, Pebbles & Fallen Amber Leaves
PEBBLE_PALETTES = (
    ((0.20, 0.24, 0.27), (0.42, 0.47, 0.50), (0.64, 0.67, 0.68)),
    ((0.32, 0.25, 0.21), (0.63, 0.52, 0.41), (0.82, 0.72, 0.58)),
    ((0.35, 0.24, 0.23), (0.67, 0.49, 0.43), (0.85, 0.68, 0.60)),
    ((0.22, 0.28, 0.29), (0.37, 0.46, 0.47), (0.58, 0.66, 0.65)),
)
AMBER_RAMP = (
    (0.00, (0.54, 0.19, 0.08)),
    (0.45, (0.86, 0.44, 0.12)),
    (0.82, (0.95, 0.66, 0.18)),
    (1.00, (0.99, 0.80, 0.30)),
)

# ---------------------------------------------------------------------------
# Vector & Color Utilities
# ---------------------------------------------------------------------------


def clamp(x: float, lo: float = 0.0, hi: float = 1.0) -> float:
    return lo if x < lo else (hi if x > hi else x)


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_mul(a, s: float):
    return (a[0] * s, a[1] * s, a[2] * s)


def v_dot(a, b) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def v_cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def v_len(a) -> float:
    return math.sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2])


def v_norm(a, fallback=(0.0, 0.0, 1.0)):
    ln = v_len(a)
    if ln < 1e-10:
        return fallback
    inv = 1.0 / ln
    return (a[0] * inv, a[1] * inv, a[2] * inv)


def ortho_frame(tangent):
    t = v_norm(tangent)
    ref = (1.0, 0.0, 0.0) if abs(t[2]) > 0.92 else (0.0, 0.0, 1.0)
    right = v_norm(v_cross(ref, t), (1.0, 0.0, 0.0))
    fwd = v_norm(v_cross(t, right), (0.0, 1.0, 0.0))
    return right, fwd


def srgb_ch_to_linear(c: float) -> float:
    c = clamp(c)
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb_to_linear(rgb):
    return (
        srgb_ch_to_linear(rgb[0]),
        srgb_ch_to_linear(rgb[1]),
        srgb_ch_to_linear(rgb[2]),
        1.0,
    )


def mix_col(a, b, t: float):
    t = clamp(t)
    return (
        a[0] + (b[0] - a[0]) * t,
        a[1] + (b[1] - a[1]) * t,
        a[2] + (b[2] - a[2]) * t,
    )


def eval_ramp(ramp, t: float):
    t = clamp(t)
    for i in range(len(ramp) - 1):
        t0, c0 = ramp[i]
        t1, c1 = ramp[i + 1]
        if t <= t1:
            u = 0.0 if t1 <= t0 else (t - t0) / (t1 - t0)
            return mix_col(c0, c1, u)
    return ramp[-1][1]


def jitter_col(rgb, rng: random.Random, amt: float = 0.03):
    dr = rng.uniform(-amt, amt)
    dg = rng.uniform(-amt * 0.8, amt * 0.8)
    db = rng.uniform(-amt * 0.7, amt * 0.7)
    return (clamp(rgb[0] + dr), clamp(rgb[1] + dg), clamp(rgb[2] + db))


def foliage_color(rad, world_z: float, z_lo: float, z_hi: float, ao: float, rng: random.Random):
    sun = v_norm(SUN_DIR)
    local_h = clamp(rad[2] * 0.5 + 0.5)
    global_h = clamp((world_z - z_lo) / max(0.05, z_hi - z_lo))
    sun_f = clamp(v_dot(rad, sun) * 0.5 + 0.5)
    t = clamp(0.46 * local_h + 0.30 * global_h + 0.24 * sun_f - 0.22 * ao)
    return jitter_col(eval_ramp(FOLIAGE_RAMP, t), rng, 0.024)


def canopy_patch_color(
    p,
    rad,
    face_ctr,
    z_lo: float,
    z_hi: float,
    ao: float,
    rng: random.Random,
    tip_bias: float = 0.0,
    patch_seed: float = 0.0,
):
    """Irregular hand-painted jade-green to sunlit-yellow speckled patch color."""
    sun = v_norm(SUN_DIR)
    fx, fy, fz = face_ctr
    p_broad = math.sin(fx * 4.8 + fy * 3.7 + fz * 5.2 + patch_seed) * math.cos(fx * 3.4 - fy * 5.9 + fz * 4.1)
    p_fine = math.sin(fx * 11.4 - fy * 9.8 + fz * 10.6 - patch_seed * 1.6)
    field = 0.68 * p_broad + 0.42 * p_fine

    # Stepped irregular brush-dab contrast so corner colors read as hand-painted speckles
    dab = 0.095 * field
    if field > 0.36:
        dab += 0.055
    elif field < -0.34:
        dab -= 0.05

    local_h = clamp(rad[2] * 0.5 + 0.5)
    global_h = clamp((p[2] - z_lo) / max(0.05, z_hi - z_lo))
    sun_f = clamp(v_dot(rad, sun) * 0.5 + 0.5)
    corner_lift = clamp((p[2] - fz) * 0.19, -0.09, 0.09)
    t = clamp(0.36 * local_h + 0.26 * global_h + 0.24 * sun_f - 0.24 * ao + dab + corner_lift + tip_bias)
    col = eval_ramp(CANOPY_RAMP, t)
    # Subtle painterly hue split: cool jade shadows, warm sunlit yellow speckles
    if dab > 0.14:
        col = mix_col(col, (0.94, 0.94, 0.29), clamp((dab - 0.14) * 1.15, 0.0, 0.34))
    elif dab < -0.12:
        col = mix_col(col, (0.04, 0.22, 0.25), clamp((-dab - 0.12) * 1.10, 0.0, 0.30))
    return jitter_col(col, rng, 0.022)


# ---------------------------------------------------------------------------
# Array-Based Mesh Builder
# ---------------------------------------------------------------------------


class MeshBuilder:
    __slots__ = ("verts", "faces", "loop_colors", "loop_normals")

    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.faces: list[tuple[int, int, int]] = []
        self.loop_colors: list[tuple[float, float, float, float]] = []
        self.loop_normals: list[tuple[float, float, float]] = []

    def add_vert(self, p) -> int:
        idx = len(self.verts)
        self.verts.append((float(p[0]), float(p[1]), float(p[2])))
        return idx

    def add_tri(
        self,
        i0: int,
        i1: int,
        i2: int,
        c0,
        c1,
        c2,
        n0=None,
        n1=None,
        n2=None,
        outward_hint=None,
        flat_normal: bool = False,
    ) -> None:
        if i0 == i1 or i1 == i2 or i0 == i2:
            return
        v0, v1, v2 = self.verts[i0], self.verts[i1], self.verts[i2]
        geo = v_cross(v_sub(v1, v0), v_sub(v2, v0))
        if v_len(geo) < 1e-10:
            return
        if outward_hint is not None and v_dot(geo, outward_hint) < 0.0:
            i1, i2 = i2, i1
            c1, c2 = c2, c1
            n1, n2 = n2, n1
            geo = v_mul(geo, -1.0)
        fn = v_norm(geo)
        if flat_normal or n0 is None:
            rn0 = rn1 = rn2 = fn
        else:
            rn0 = v_norm(n0, fn)
            rn1 = v_norm(n1, fn)
            rn2 = v_norm(n2, fn)
        self.faces.append((i0, i1, i2))
        self.loop_colors.extend((srgb_to_linear(c0), srgb_to_linear(c1), srgb_to_linear(c2)))
        self.loop_normals.extend((rn0, rn1, rn2))

    def add_quad(
        self,
        i0: int,
        i1: int,
        i2: int,
        i3: int,
        c0,
        c1,
        c2,
        c3,
        n0=None,
        n1=None,
        n2=None,
        n3=None,
        outward_hint=None,
        flat_normal: bool = False,
    ) -> None:
        self.add_tri(i0, i1, i2, c0, c1, c2, n0, n1, n2, outward_hint, flat_normal)
        self.add_tri(i0, i2, i3, c0, c2, c3, n0, n2, n3, outward_hint, flat_normal)

    def ground_z(self, target_min_z: float = 0.0) -> None:
        if not self.verts:
            return
        min_z = min(v[2] for v in self.verts)
        dz = target_min_z - min_z
        if abs(dz) > 1e-7:
            self.verts = [(v[0], v[1], v[2] + dz) for v in self.verts]

    def center_xy_ground_and_fit(self, target_x: float, target_y: float, target_z: float) -> None:
        if not self.verts:
            return
        (min_x, min_y, min_z), (max_x, max_y, max_z) = self.bounds()
        cx = 0.5 * (min_x + max_x)
        cy = 0.5 * (min_y + max_y)
        sx = target_x / max(1e-5, max_x - min_x)
        sy = target_y / max(1e-5, max_y - min_y)
        sz = target_z / max(1e-5, max_z - min_z)
        self.verts = [
            ((v[0] - cx) * sx, (v[1] - cy) * sy, (v[2] - min_z) * sz)
            for v in self.verts
        ]
        inv_sx, inv_sy, inv_sz = 1.0 / sx, 1.0 / sy, 1.0 / sz
        self.loop_normals = [
            v_norm((n[0] * inv_sx, n[1] * inv_sy, n[2] * inv_sz), n)
            for n in self.loop_normals
        ]

    def bounds(self):
        xs = [v[0] for v in self.verts]
        ys = [v[1] for v in self.verts]
        zs = [v[2] for v in self.verts]
        return (min(xs), min(ys), min(zs)), (max(xs), max(ys), max(zs))


# ---------------------------------------------------------------------------
# Procedural Geometry Primitives
# ---------------------------------------------------------------------------


def add_tube(
    mb: MeshBuilder,
    path: list[tuple[float, float, float]],
    radii: list[float],
    sides: int,
    col_fn,
    cap_start: bool = False,
    cap_end: bool = True,
    twist: float = 0.0,
    flute_amp: float = 0.0,
    flute_freq: int = 3,
) -> None:
    n_pts = len(path)
    rings_idx: list[list[int]] = []
    rings_pos: list[list[tuple[float, float, float]]] = []
    rings_nrm: list[list[tuple[float, float, float]]] = []
    rings_col: list[list[tuple[float, float, float]]] = []

    prev_t = None
    right = fwd = (1.0, 0.0, 0.0)
    for k in range(n_pts):
        if k == 0:
            t = v_norm(v_sub(path[1], path[0]))
        elif k == n_pts - 1:
            t = v_norm(v_sub(path[k], path[k - 1]))
        else:
            t = v_norm(v_sub(path[k + 1], path[k - 1]))
        if prev_t is None:
            right, fwd = ortho_frame(t)
        else:
            proj = v_sub(right, v_mul(t, v_dot(right, t)))
            right = v_norm(proj, ortho_frame(t)[0])
            fwd = v_norm(v_cross(t, right))
        prev_t = t

        u = k / max(1, n_pts - 1)
        r_base = max(0.004, radii[k])
        idxs, poss, nrms, cols = [], [], [], []
        for s in range(sides):
            ang = 2.0 * math.pi * s / sides + twist * u
            flute = 1.0 + flute_amp * math.sin(flute_freq * ang + u * 2.5)
            r = r_base * flute
            dir_r = v_add(v_mul(right, math.cos(ang)), v_mul(fwd, math.sin(ang)))
            p = v_add(path[k], v_mul(dir_r, r))
            n = v_norm(dir_r)
            idxs.append(mb.add_vert(p))
            poss.append(p)
            nrms.append(n)
            cols.append(col_fn(p, n, u))
        rings_idx.append(idxs)
        rings_pos.append(poss)
        rings_nrm.append(nrms)
        rings_col.append(cols)

    for k in range(n_pts - 1):
        mid = v_mul(v_add(path[k], path[k + 1]), 0.5)
        for s in range(sides):
            sn = (s + 1) % sides
            p_avg = v_mul(
                v_add(v_add(rings_pos[k][s], rings_pos[k][sn]), v_add(rings_pos[k + 1][s], rings_pos[k + 1][sn])),
                0.25,
            )
            hint = v_sub(p_avg, mid)
            mb.add_quad(
                rings_idx[k][s],
                rings_idx[k][sn],
                rings_idx[k + 1][sn],
                rings_idx[k + 1][s],
                rings_col[k][s],
                rings_col[k][sn],
                rings_col[k + 1][sn],
                rings_col[k + 1][s],
                rings_nrm[k][s],
                rings_nrm[k][sn],
                rings_nrm[k + 1][sn],
                rings_nrm[k + 1][s],
                outward_hint=hint,
            )

    if cap_start:
        t0 = v_norm(v_sub(path[0], path[1]))
        c_idx = mb.add_vert(path[0])
        c_col = col_fn(path[0], t0, 0.0)
        for s in range(sides):
            sn = (s + 1) % sides
            mb.add_tri(
                c_idx,
                rings_idx[0][sn],
                rings_idx[0][s],
                c_col,
                rings_col[0][sn],
                rings_col[0][s],
                t0,
                rings_nrm[0][sn],
                rings_nrm[0][s],
                outward_hint=t0,
            )
    if cap_end:
        t1 = v_norm(v_sub(path[-1], path[-2]))
        c_idx = mb.add_vert(path[-1])
        c_col = col_fn(path[-1], t1, 1.0)
        last = n_pts - 1
        for s in range(sides):
            sn = (s + 1) % sides
            mb.add_tri(
                c_idx,
                rings_idx[last][s],
                rings_idx[last][sn],
                c_col,
                rings_col[last][s],
                rings_col[last][sn],
                t1,
                rings_nrm[last][s],
                rings_nrm[last][sn],
                outward_hint=t1,
            )


def add_foliage_lobe(
    mb: MeshBuilder,
    center,
    rx: float,
    ry: float,
    rz: float,
    sides: int,
    rings: int,
    rng: random.Random,
    z_range: tuple[float, float],
    canopy_core,
    tilt=(0.0, 0.0),
    squash_bot: float = 0.52,
) -> None:
    """Sculpted craggy foliage mass with irregular corner-colored speckled patches."""
    ph2 = rng.uniform(0.0, math.tau)
    ph3 = rng.uniform(0.0, math.tau)
    ph5 = rng.uniform(0.0, math.tau)
    patch_seed = rng.uniform(0.0, math.tau)
    z_lo, z_hi = z_range
    core_dist = v_len(v_sub(center, canopy_core))

    def make_pt(lat: float, ang: float, jag: float = 0.0):
        # lat in [-pi/2, +pi/2]; angular scalloped rim avoids smooth balloon look
        cl = math.cos(lat)
        sl = math.sin(lat)
        scallop = (
            1.0
            + 0.18 * math.cos(2.0 * ang + ph2) * cl
            + 0.13 * math.sin(3.0 * ang + ph3) * cl
            + 0.08 * math.cos(5.0 * ang + ph5) * cl
            + jag * cl
        )
        lx = rx * cl * math.cos(ang) * scallop
        ly = ry * cl * math.sin(ang) * scallop
        z_crag = (0.10 * math.sin(3.0 * ang + ph2) + 0.55 * jag) * cl
        lz = rz * (sl * (squash_bot if sl < 0.0 else 1.0) + z_crag)
        lx += tilt[0] * lz
        ly += tilt[1] * lz
        p = (center[0] + lx, center[1] + ly, center[2] + lz)
        rad = v_norm(v_sub(p, center))
        # Upward-biased painterly normals with gentle directional plane break
        nrm = v_norm(v_add(v_mul(rad, 0.52), (0.0, 0.0, 0.66)))
        ao = clamp(0.46 - 0.16 * core_dist) * (1.0 - clamp(sl * 0.5 + 0.5))
        return p, rad, nrm, ao

    bp, br, bn, bao = make_pt(-math.pi * 0.5, 0.0, 0.0)
    tp, tr, tn, tao = make_pt(math.pi * 0.5, 0.0, 0.0)
    bot_i = mb.add_vert(bp)
    top_i = mb.add_vert(tp)

    ring_i, ring_p, ring_r, ring_n, ring_ao = [], [], [], [], []
    for r in range(rings):
        lat = -math.pi * 0.34 + (r / max(1, rings - 1)) * (math.pi * 0.72) if rings > 1 else 0.05
        ri, rp, rr, rn, rao = [], [], [], [], []
        for s in range(sides):
            ang = math.tau * s / sides + (0.55 * math.pi / sides if r % 2 else 0.0)
            # Alternating serrated peaks and notches around perimeter
            jag = 0.11 if (s + r) % 2 == 0 else -0.09
            p, rad, n, ao = make_pt(lat, ang, jag)
            ri.append(mb.add_vert(p))
            rp.append(p)
            rr.append(rad)
            rn.append(n)
            rao.append(ao)
        ring_i.append(ri)
        ring_p.append(rp)
        ring_r.append(rr)
        ring_n.append(rn)
        ring_ao.append(rao)

    def emit_canopy_tri(ia, ib, ic, pa, pb, pc, ra, rb, rc, na, nb, nc, aoa, aob, aoc):
        f_ctr = v_mul(v_add(v_add(pa, pb), pc), 1.0 / 3.0)
        # Per-triangle irregular speckled patch + per-corner tip contrast
        f_bias = rng.uniform(-0.11, 0.12)
        ca = canopy_patch_color(pa, ra, f_ctr, z_lo, z_hi, aoa, rng, f_bias, patch_seed)
        cb = canopy_patch_color(pb, rb, f_ctr, z_lo, z_hi, aob, rng, f_bias, patch_seed)
        cc = canopy_patch_color(pc, rc, f_ctr, z_lo, z_hi, aoc, rng, f_bias, patch_seed)
        mb.add_tri(ia, ib, ic, ca, cb, cc, na, nb, nc, outward_hint=v_sub(f_ctr, center))

    # Bottom cap
    for s in range(sides):
        sn = (s + 1) % sides
        emit_canopy_tri(
            bot_i, ring_i[0][sn], ring_i[0][s],
            bp, ring_p[0][sn], ring_p[0][s],
            br, ring_r[0][sn], ring_r[0][s],
            bn, ring_n[0][sn], ring_n[0][s],
            bao, ring_ao[0][sn], ring_ao[0][s],
        )
    # Side bands (split into 2 independently patch-shaded tris per quad)
    for r in range(rings - 1):
        for s in range(sides):
            sn = (s + 1) % sides
            emit_canopy_tri(
                ring_i[r][s], ring_i[r][sn], ring_i[r + 1][sn],
                ring_p[r][s], ring_p[r][sn], ring_p[r + 1][sn],
                ring_r[r][s], ring_r[r][sn], ring_r[r + 1][sn],
                ring_n[r][s], ring_n[r][sn], ring_n[r + 1][sn],
                ring_ao[r][s], ring_ao[r][sn], ring_ao[r + 1][sn],
            )
            emit_canopy_tri(
                ring_i[r][s], ring_i[r + 1][sn], ring_i[r + 1][s],
                ring_p[r][s], ring_p[r + 1][sn], ring_p[r + 1][s],
                ring_r[r][s], ring_r[r + 1][sn], ring_r[r + 1][s],
                ring_n[r][s], ring_n[r + 1][sn], ring_n[r + 1][s],
                ring_ao[r][s], ring_ao[r + 1][sn], ring_ao[r + 1][s],
            )
    # Top cap
    last = rings - 1
    for s in range(sides):
        sn = (s + 1) % sides
        emit_canopy_tri(
            top_i, ring_i[last][s], ring_i[last][sn],
            tp, ring_p[last][s], ring_p[last][sn],
            tr, ring_r[last][s], ring_r[last][sn],
            tn, ring_n[last][s], ring_n[last][sn],
            tao, ring_ao[last][s], ring_ao[last][sn],
        )


def add_leaf_spray(
    mb: MeshBuilder,
    base,
    direction,
    length: float,
    width: float,
    thickness: float,
    rng: random.Random,
    z_range: tuple[float, float],
    blades: int = 3,
    spread: float = 0.62,
) -> None:
    """Closed jagged multi-frond 3D leaf spray (6 tris/blade) with yellow-tipped speckled corners."""
    d0 = v_norm(direction)
    right, up = ortho_frame(d0)
    if up[2] < 0.0:
        up = v_mul(up, -1.0)
    z_lo, z_hi = z_range
    patch_seed = rng.uniform(0.0, math.tau)

    if blades == 3:
        fan = (
            (-spread * rng.uniform(0.88, 1.12), rng.uniform(0.76, 0.88), rng.uniform(-0.14, 0.06), -0.28),
            (rng.uniform(-0.08, 0.08), rng.uniform(0.96, 1.08), rng.uniform(0.04, 0.22), 0.0),
            (spread * rng.uniform(0.88, 1.12), rng.uniform(0.74, 0.86), rng.uniform(-0.12, 0.08), 0.28),
        )
    else:
        fan = (
            (-spread * 0.65, rng.uniform(0.90, 1.04), rng.uniform(-0.06, 0.14), -0.22),
            (spread * 0.72, rng.uniform(0.76, 0.88), rng.uniform(-0.10, 0.10), 0.24),
        )

    for yaw_off, len_s, pitch_off, roll_amt in fan:
        bd = v_norm(v_add(v_add(d0, v_mul(right, yaw_off)), v_mul(up, pitch_off)))
        b_right, b_up = ortho_frame(bd)
        if b_up[2] < 0.0:
            b_up = v_mul(b_up, -1.0)
        # Subtle asymmetric roll so flanking blades fan organically in 3D
        cr, sr = math.cos(roll_amt), math.sin(roll_amt)
        r_vec = v_norm(v_add(v_mul(b_right, cr), v_mul(b_up, sr)))
        u_vec = v_norm(v_sub(v_mul(b_up, cr), v_mul(b_right, sr)))

        blen = length * len_s
        bwid = width * (0.86 + 0.18 * len_s)
        bthk = thickness * (0.85 + 0.15 * len_s)

        p_base = v_add(base, v_mul(right, yaw_off * width * 0.22))
        mid = v_add(p_base, v_mul(bd, blen * 0.36))
        p_tip = v_add(v_add(p_base, v_mul(bd, blen)), v_mul(u_vec, -blen * 0.08))
        p_left = v_sub(mid, v_mul(r_vec, bwid * 0.5))
        p_right = v_add(mid, v_mul(r_vec, bwid * 0.5))
        p_ridge = v_add(mid, v_mul(u_vec, bthk))

        ctr = v_mul(v_add(v_add(p_base, p_tip), v_add(v_add(p_left, p_right), p_ridge)), 0.2)
        n_top = v_norm(v_add(v_mul(bd, 0.28), (0.0, 0.0, 0.88)))
        n_bot = v_norm(v_add(v_mul(bd, 0.24), (0.0, 0.0, -0.78)))

        # Per-blade speckled jade-to-yellow tip variation via corner colors
        blade_var = rng.uniform(-0.14, 0.15)
        c_base = canopy_patch_color(p_base, bd, ctr, z_lo, z_hi, 0.38, rng, -0.24 + blade_var, patch_seed)
        c_left = canopy_patch_color(p_left, bd, ctr, z_lo, z_hi, 0.12, rng, 0.04 + blade_var, patch_seed)
        c_right = canopy_patch_color(p_right, bd, ctr, z_lo, z_hi, 0.10, rng, 0.08 + blade_var, patch_seed)
        c_ridge = canopy_patch_color(p_ridge, v_norm(v_add(bd, (0.0, 0.0, 0.45))), ctr, z_lo, z_hi, 0.02, rng, 0.18 + blade_var, patch_seed)
        c_tip = canopy_patch_color(p_tip, v_norm(v_add(bd, (0.0, 0.0, 0.65))), ctr, z_lo, z_hi, 0.0, rng, 0.42 + blade_var, patch_seed)
        c_bot_b = mix_col(c_base, (0.04, 0.19, 0.20), 0.35)
        c_bot_m = mix_col(c_left, (0.06, 0.25, 0.22), 0.28)

        ib = mb.add_vert(p_base)
        it = mb.add_vert(p_tip)
        il = mb.add_vert(p_left)
        ir = mb.add_vert(p_right)
        ik = mb.add_vert(p_ridge)

        pts = {ib: p_base, it: p_tip, il: p_left, ir: p_right, ik: p_ridge}
        top_cols = {ib: c_base, it: c_tip, il: c_left, ir: c_right, ik: c_ridge}
        bot_cols = {ib: c_bot_b, it: c_tip, il: c_bot_m, ir: c_bot_m}
        for a, b, c in ((ib, il, ik), (ib, ik, ir), (it, ik, il), (it, ir, ik)):
            tri_c = v_mul(v_add(v_add(pts[a], pts[b]), pts[c]), 1.0 / 3.0)
            mb.add_tri(a, b, c, top_cols[a], top_cols[b], top_cols[c], n_top, n_top, n_top, outward_hint=v_sub(tri_c, ctr))
        for a, b, c in ((ib, ir, il), (it, il, ir)):
            tri_c = v_mul(v_add(v_add(pts[a], pts[b]), pts[c]), 1.0 / 3.0)
            mb.add_tri(a, b, c, bot_cols[a], bot_cols[b], bot_cols[c], n_bot, n_bot, n_bot, outward_hint=v_sub(tri_c, ctr))


def add_leaf_tuft(
    mb: MeshBuilder,
    base,
    direction,
    length: float,
    width: float,
    thickness: float,
    col_base,
    col_tip,
) -> None:
    """Closed 6-triangle 3D leaf-tuft wedge with soft upward normals."""
    d = v_norm(direction)
    right, up = ortho_frame(d)
    if up[2] < 0.0:
        up = v_mul(up, -1.0)
    p_base = base
    p_tip = v_add(base, v_mul(d, length))
    mid = v_add(base, v_mul(d, length * 0.42))
    p_left = v_sub(mid, v_mul(right, width * 0.5))
    p_right = v_add(mid, v_mul(right, width * 0.5))
    p_ridge = v_add(mid, v_mul(up, thickness))

    ctr = v_mul(v_add(v_add(p_base, p_tip), v_add(v_add(p_left, p_right), p_ridge)), 0.2)
    n_soft = v_norm(v_add(v_mul(d, 0.32), (0.0, 0.0, 0.86)))
    col_mid = mix_col(col_base, col_tip, 0.55)

    ib = mb.add_vert(p_base)
    it = mb.add_vert(p_tip)
    il = mb.add_vert(p_left)
    ir = mb.add_vert(p_right)
    ik = mb.add_vert(p_ridge)

    verts_p = {ib: p_base, it: p_tip, il: p_left, ir: p_right, ik: p_ridge}
    verts_c = {ib: col_base, it: col_tip, il: col_mid, ir: col_mid, ik: mix_col(col_mid, col_tip, 0.3)}
    tris = (
        (ib, il, ik),
        (ib, ik, ir),
        (ib, ir, il),
        (it, ik, il),
        (it, ir, ik),
        (it, il, ir),
    )
    for a, b, c in tris:
        tri_c = v_mul(v_add(v_add(verts_p[a], verts_p[b]), verts_p[c]), 1.0 / 3.0)
        mb.add_tri(
            a, b, c,
            verts_c[a], verts_c[b], verts_c[c],
            n_soft, n_soft, n_soft,
            outward_hint=v_sub(tri_c, ctr),
        )


def add_tapered_blade(
    mb: MeshBuilder,
    path: list[tuple[float, float, float]],
    widths: list[float],
    keels: list[float],
    col_fn,
) -> None:
    """Closed triangular-cross-section arched grass/leaf blade tapering to a point."""
    n = len(path)
    rings_i = []
    rings_p = []
    rings_n = []
    rings_c = []
    base_dir = v_norm((path[-1][0] - path[0][0], path[-1][1] - path[0][1], 0.0), (1.0, 0.0, 0.0))
    side_axis = (-base_dir[1], base_dir[0], 0.0)

    for k in range(n - 1):
        t = v_norm(v_sub(path[k + 1], path[max(0, k - 1)]))
        out_n = v_norm(v_cross(side_axis, t), (0.0, 0.0, 1.0))
        if out_n[2] < 0.0:
            out_n = v_mul(out_n, -1.0)
        w = widths[k] * 0.5
        kl = keels[k]
        u = k / max(1, n - 1)
        p_l = v_sub(path[k], v_mul(side_axis, w))
        p_r = v_add(path[k], v_mul(side_axis, w))
        p_k = v_sub(path[k], v_mul(out_n, kl))
        n_l = v_norm(v_add(v_mul(out_n, 0.65), v_mul(side_axis, -0.45)))
        n_r = v_norm(v_add(v_mul(out_n, 0.65), v_mul(side_axis, 0.45)))
        n_k = v_norm(v_add(v_mul(out_n, -0.5), (0.0, 0.0, 0.4)))
        c = col_fn(u, path[k])
        rings_i.append((mb.add_vert(p_l), mb.add_vert(p_r), mb.add_vert(p_k)))
        rings_p.append((p_l, p_r, p_k))
        rings_n.append((n_l, n_r, n_k))
        rings_c.append((c, c, mix_col(c, (0.08, 0.22, 0.16), 0.18)))

    tip_p = path[-1]
    tip_i = mb.add_vert(tip_p)
    tip_n = v_norm(v_add(v_sub(path[-1], path[-2]), (0.0, 0.0, 0.8)))
    tip_c = col_fn(1.0, tip_p)

    for k in range(len(rings_i) - 1):
        mid = v_mul(v_add(path[k], path[k + 1]), 0.5)
        for s in range(3):
            sn = (s + 1) % 3
            p_avg = v_mul(
                v_add(v_add(rings_p[k][s], rings_p[k][sn]), v_add(rings_p[k + 1][s], rings_p[k + 1][sn])),
                0.25,
            )
            mb.add_quad(
                rings_i[k][s], rings_i[k][sn], rings_i[k + 1][sn], rings_i[k + 1][s],
                rings_c[k][s], rings_c[k][sn], rings_c[k + 1][sn], rings_c[k + 1][s],
                rings_n[k][s], rings_n[k][sn], rings_n[k + 1][sn], rings_n[k + 1][s],
                outward_hint=v_sub(p_avg, mid),
            )

    last = len(rings_i) - 1
    mid_tip = v_mul(v_add(path[-2], tip_p), 0.5)
    for s in range(3):
        sn = (s + 1) % 3
        tri_c = v_mul(v_add(v_add(rings_p[last][s], rings_p[last][sn]), tip_p), 1.0 / 3.0)
        mb.add_tri(
            rings_i[last][s], rings_i[last][sn], tip_i,
            rings_c[last][s], rings_c[last][sn], tip_c,
            rings_n[last][s], rings_n[last][sn], tip_n,
            outward_hint=v_sub(tri_c, mid_tip),
        )


def add_sandstone_slab(
    mb: MeshBuilder,
    center,
    rx: float,
    ry: float,
    height: float,
    sides: int,
    strata_rings: int,
    tilt_x: float,
    tilt_y: float,
    rng: random.Random,
    *,
    stone_ramp=STONE_RAMP,
    overhang: float = 0.0,
    cool_base_col=None,
    warm_top_col=None,
    base_ao_z: float | None = None,
    top_flat: bool = False,
) -> None:
    """Chipped, layered warm sandstone rock mass with crisp faceted normals."""
    sun = v_norm(SUN_DIR)
    ph1 = rng.uniform(0.0, math.tau)
    ph2 = rng.uniform(0.0, math.tau)
    chip_angles = [rng.uniform(0.0, math.tau) for _ in range(3)]
    # Pre-baked radii profile for stepped sandstone strata
    ring_i, ring_p = [], []
    base_z = center[2]
    vol_ctr = (center[0], center[1], base_z + height * 0.45)

    for r in range(strata_rings + 1):
        u = r / strata_rings
        if overhang == 0.0:
            # Taper slightly inward toward crown with horizontal geological ledges
            taper = 1.04 - 0.16 * (u ** 1.35) + (0.06 if r % 2 == 1 else -0.04) * (1.0 - 0.4 * u)
            if r == strata_rings:
                taper *= 0.84
        else:
            # Split-stone stepped strata with cantilevered overhanging upper ledges
            step = (0.09 if r % 2 == 1 else -0.06) * (0.65 + 0.35 * u)
            taper = (1.0 - 0.10 * overhang) + overhang * (u ** 1.25) + step
            if r == strata_rings:
                taper *= 0.94 if top_flat else 0.88
        ri, rp = [], []
        for s in range(sides):
            ang = math.tau * s / sides + 0.08 * math.sin(r * 1.9 + ph1)
            ca, sa = math.cos(ang), math.sin(ang)
            chip = 1.0 + 0.14 * math.cos(2.0 * ang + ph1) + 0.09 * math.sin(3.0 * ang + ph2)
            # Planar cleave cuts on 3 random faces for chipped rock look
            for ca_ang in chip_angles:
                d_ang = math.cos(ang - ca_ang)
                if d_ang > 0.72:
                    chip *= 1.0 - 0.19 * (d_ang - 0.72) / 0.28
            front_jut = 1.0 + overhang * 0.52 * (-sa) * (u ** 1.15) if (overhang > 0.0 and sa < 0.0) else 1.0
            lx = rx * taper * chip * ca * (1.0 + 0.25 * (front_jut - 1.0))
            ly = ry * taper * chip * sa * front_jut
            z_tilt = (tilt_x * lx + tilt_y * ly) * (u ** 1.15)
            z_step = height * u + z_tilt
            if r == 0:
                z_step = 0.0
            p = (center[0] + lx, center[1] + ly, base_z + max(0.0, z_step))
            ri.append(mb.add_vert(p))
            rp.append(p)
        ring_i.append(ri)
        ring_p.append(rp)

    bot_p = (center[0], center[1], base_z)
    top_p = (
        center[0] + tilt_x * (0.10 if top_flat else 0.12),
        center[1] + tilt_y * (0.10 if top_flat else 0.12),
        base_z + height * (1.01 if top_flat else 1.02),
    )
    bot_i = mb.add_vert(bot_p)
    top_i = mb.add_vert(top_p)

    def facet_col(p0, p1, p2, hint):
        tri_c = v_mul(v_add(v_add(p0, p1), p2), 1.0 / 3.0)
        fn = v_norm(v_cross(v_sub(p1, p0), v_sub(p2, p0)))
        if v_dot(fn, hint) < 0.0:
            fn = v_mul(fn, -1.0)
        h_norm = clamp((tri_c[2] - base_z) / max(0.1, height))
        # Stratified sandstone bands tilted along bedding plane
        strata_val = math.sin((tri_c[2] - 0.22 * tilt_x * tri_c[0]) * 11.5 + ph1) * 0.08
        sun_f = clamp(v_dot(fn, sun) * 0.5 + 0.5)
        ao_base = 0.26 * (1.0 - clamp(h_norm * 2.4))
        t = clamp(0.46 * sun_f + 0.36 * h_norm + strata_val - ao_base + 0.12)
        col = eval_ramp(stone_ramp, t)
        if cool_base_col is not None:
            ao_h = base_ao_z if base_ao_z is not None else max(0.35, height * 0.42)
            low_w = clamp(1.0 - tri_c[2] / max(0.15, ao_h)) ** 1.35
            under_w = clamp(-fn[2] * 1.35)
            shade_w = clamp((0.42 - sun_f) * 1.45)
            cool_w = clamp(0.62 * low_w + 0.55 * under_w + 0.24 * shade_w, 0.0, 0.78)
            col = mix_col(col, cool_base_col, cool_w)
        if warm_top_col is not None:
            top_w = clamp((fn[2] - 0.38) / 0.62)
            col = mix_col(col, warm_top_col, clamp(top_w * (0.48 + 0.34 * sun_f), 0.0, 0.72))
        return jitter_col(col, rng, 0.025)

    def emit_flat_tri(ia, ib, ic, pa, pb, pc, hint):
        col = facet_col(pa, pb, pc, hint)
        mb.add_tri(ia, ib, ic, col, col, col, outward_hint=hint, flat_normal=True)

    # Bottom cap
    for s in range(sides):
        sn = (s + 1) % sides
        emit_flat_tri(bot_i, ring_i[0][sn], ring_i[0][s], bot_p, ring_p[0][sn], ring_p[0][s], (0.0, 0.0, -1.0))
    # Side strata faces
    for r in range(strata_rings):
        for s in range(sides):
            sn = (s + 1) % sides
            p00, p01 = ring_p[r][s], ring_p[r][sn]
            p10, p11 = ring_p[r + 1][s], ring_p[r + 1][sn]
            mid = v_mul(v_add(v_add(p00, p01), v_add(p10, p11)), 0.25)
            hint = v_sub(mid, vol_ctr)
            emit_flat_tri(ring_i[r][s], ring_i[r][sn], ring_i[r + 1][sn], p00, p01, p11, hint)
            emit_flat_tri(ring_i[r][s], ring_i[r + 1][sn], ring_i[r + 1][s], p00, p11, p10, hint)
    # Top cap
    last = strata_rings
    for s in range(sides):
        sn = (s + 1) % sides
        emit_flat_tri(top_i, ring_i[last][s], ring_i[last][sn], top_p, ring_p[last][s], ring_p[last][sn], (0.0, 0.0, 1.0))


def add_moss_cap(
    mb: MeshBuilder,
    center,
    rx: float,
    ry: float,
    thickness: float,
    sides: int,
    tilt_x: float,
    tilt_y: float,
    rng: random.Random,
) -> None:
    """Lush organic velvety moss cap draping over sandstone ledges."""
    sun = v_norm(SUN_DIR)
    ph = rng.uniform(0.0, math.tau)
    ring_i, ring_p, ring_n, ring_c = [], [], [], []
    # 2 rings: draped rim skirt (r=0) and upper pillow shoulder (r=1)
    for r, (rad_s, z_off, drop) in enumerate(((1.0, -thickness * 0.28, 0.14), (0.64, thickness * 0.62, 0.04))):
        ri, rp, rn, rc = [], [], [], []
        for s in range(sides):
            ang = math.tau * s / sides + (0.25 if r else 0.0)
            lobe = 1.0 + 0.16 * math.cos(3.0 * ang + ph) + 0.10 * math.sin(2.0 * ang - ph)
            lx = rx * rad_s * lobe * math.cos(ang)
            ly = ry * rad_s * lobe * math.sin(ang)
            lz = z_off + tilt_x * lx + tilt_y * ly - drop * thickness * abs(math.sin(2.0 * ang + ph))
            p = (center[0] + lx, center[1] + ly, center[2] + lz)
            rad = v_norm((lx / max(0.05, rx), ly / max(0.05, ry), 0.25 if r == 0 else 0.85))
            n = v_norm(v_add(v_mul(rad, 0.38), (0.0, 0.0, 0.78)))
            t = clamp(0.18 + 0.56 * r + 0.26 * (v_dot(n, sun) * 0.5 + 0.5))
            ri.append(mb.add_vert(p))
            rp.append(p)
            rn.append(n)
            rc.append(jitter_col(eval_ramp(MOSS_RAMP, t), rng, 0.025))
        ring_i.append(ri)
        ring_p.append(rp)
        ring_n.append(rn)
        ring_c.append(rc)

    bot_p = (center[0], center[1], center[2] - thickness * 0.35)
    top_p = (center[0], center[1], center[2] + thickness * 0.96)
    bot_i = mb.add_vert(bot_p)
    top_i = mb.add_vert(top_p)
    bot_c = eval_ramp(MOSS_RAMP, 0.05)
    top_c = jitter_col(eval_ramp(MOSS_RAMP, 0.95), rng, 0.02)

    for s in range(sides):
        sn = (s + 1) % sides
        mb.add_tri(
            bot_i, ring_i[0][sn], ring_i[0][s],
            bot_c, ring_c[0][sn], ring_c[0][s],
            (0.0, 0.0, -1.0), ring_n[0][sn], ring_n[0][s],
            outward_hint=(0.0, 0.0, -1.0),
        )
        mid = v_mul(v_add(v_add(ring_p[0][s], ring_p[0][sn]), v_add(ring_p[1][s], ring_p[1][sn])), 0.25)
        mb.add_quad(
            ring_i[0][s], ring_i[0][sn], ring_i[1][sn], ring_i[1][s],
            ring_c[0][s], ring_c[0][sn], ring_c[1][sn], ring_c[1][s],
            ring_n[0][s], ring_n[0][sn], ring_n[1][sn], ring_n[1][s],
            outward_hint=v_sub(mid, center),
        )
        mb.add_tri(
            top_i, ring_i[1][s], ring_i[1][sn],
            top_c, ring_c[1][s], ring_c[1][sn],
            (0.0, 0.0, 1.0), ring_n[1][s], ring_n[1][sn],
            outward_hint=(0.0, 0.0, 1.0),
        )


def bark_col_fn(rng: random.Random, h_max: float):
    sun = v_norm(SUN_DIR)

    def _fn(p, n, u: float):
        sun_f = clamp(v_dot(n, sun) * 0.5 + 0.5)
        h_f = clamp(p[2] / max(0.2, h_max))
        base = mix_col(C_BARK_AO, C_BARK_MID, clamp(0.32 + 0.48 * sun_f + 0.25 * h_f))
        col = mix_col(base, C_BARK_HI, clamp((sun_f - 0.55) * 1.4))
        # Subtle mossy tint hugging ground roots
        if p[2] < 0.45:
            moss_w = clamp((0.45 - p[2]) / 0.45) * 0.32 * clamp(n[2] * 0.5 + 0.5)
            col = mix_col(col, C_BARK_MOSS, moss_w)
        return jitter_col(col, rng, 0.02)

    return _fn


# ---------------------------------------------------------------------------
# Asset Builders (10 Assets)
# ---------------------------------------------------------------------------


def build_alder() -> MeshBuilder:
    """6.0m sculptural river alder: russet flared trunk, 11 craggy leaf masses, jagged outer sprays."""
    rng = random.Random(101)
    mb = MeshBuilder()
    bcol = bark_col_fn(rng, 4.2)

    # Sculptural S-leaning main trunk (7 sides, 6 segs -> 91 tris)
    trunk_path = [
        (0.00, 0.00, 0.00),
        (0.04, -0.02, 0.65),
        (0.14, 0.05, 1.45),
        (0.22, 0.12, 2.25),
        (0.15, 0.16, 3.05),
        (0.04, 0.12, 3.75),
        (-0.08, 0.08, 4.35),
    ]
    trunk_rad = [0.34, 0.24, 0.195, 0.165, 0.135, 0.095, 0.045]
    add_tube(mb, trunk_path, trunk_rad, sides=7, col_fn=bcol, cap_start=False, cap_end=True, twist=0.7, flute_amp=0.10, flute_freq=4)

    # 5 flared buttress roots gripping Z=0 (4 sides, 3 segs + cap -> 140 tris)
    root_specs = [
        (0.20, 0.86, 0.16, 0.42),
        (1.42, 0.78, 0.14, 0.36),
        (2.65, 0.92, 0.17, 0.46),
        (3.98, 0.76, 0.14, 0.34),
        (5.15, 0.84, 0.15, 0.40),
    ]
    for ang, reach, r0, h_start in root_specs:
        ca, sa = math.cos(ang), math.sin(ang)
        r_path = [
            (ca * 0.16, sa * 0.16, h_start),
            (ca * reach * 0.46, sa * reach * 0.46, h_start * 0.46),
            (ca * reach * 0.80, sa * reach * 0.80, 0.09),
            (ca * reach, sa * reach, 0.02),
        ]
        add_tube(mb, r_path, [r0, r0 * 0.72, r0 * 0.42, 0.025], sides=4, col_fn=bcol, cap_start=False, cap_end=True)

    # 3 primary sculptural boughs (5 sides, 4 segs + cap -> 135 tris)
    boughs = (
        ([(0.20, 0.10, 2.20), (0.68, -0.18, 2.65), (1.22, -0.46, 2.98), (1.68, -0.64, 3.22), (1.96, -0.72, 3.34)], [0.11, 0.085, 0.062, 0.042, 0.024]),
        ([(0.16, 0.15, 2.85), (-0.42, 0.46, 3.35), (-0.98, 0.74, 3.76), (-1.42, 0.92, 4.02), (-1.68, 1.02, 4.16)], [0.10, 0.078, 0.056, 0.038, 0.022]),
        ([(0.06, 0.13, 3.45), (0.48, 0.56, 3.92), (0.86, 0.92, 4.34), (1.12, 1.12, 4.65), (1.28, 1.20, 4.86)], [0.088, 0.068, 0.048, 0.032, 0.018]),
    )
    for bp, br in boughs:
        add_tube(mb, bp, br, sides=5, col_fn=bcol, cap_start=False, cap_end=True)

    # 2 secondary branches (4 sides, 3 segs + cap -> 56 tris)
    sec_branches = (
        ([(0.14, 0.08, 2.65), (-0.36, -0.44, 3.08), (-0.82, -0.82, 3.42), (-1.12, -1.04, 3.60)], [0.075, 0.055, 0.036, 0.018]),
        ([(-0.04, 0.10, 3.98), (-0.42, -0.18, 4.46), (-0.68, -0.34, 4.84), (-0.82, -0.40, 5.08)], [0.065, 0.046, 0.030, 0.016]),
    )
    for bp, br in sec_branches:
        add_tube(mb, bp, br, sides=4, col_fn=bcol, cap_start=False, cap_end=True)

    # 11 overlapping tiered asymmetric craggy leaf masses (8 sides x 3 rings -> 48 tris each = 528 tris)
    canopy_core = (0.10, 0.08, 4.05)
    z_range = (2.75, 6.00)
    lobes = (
        # Lower overhanging river-bough tier
        ((1.72, -0.68, 3.38), 1.05, 0.92, 0.52, (0.20, -0.10)),
        ((0.88, -0.92, 3.62), 0.92, 0.84, 0.50, (0.10, -0.14)),
        ((-1.08, -0.96, 3.68), 0.96, 0.86, 0.52, (-0.16, -0.12)),
        # Broad asymmetric mid-canopy tier
        ((-1.48, 0.86, 4.18), 1.12, 0.98, 0.60, (-0.18, 0.12)),
        ((0.18, -0.22, 4.22), 1.16, 1.04, 0.62, (0.04, -0.05)),
        ((1.24, 0.58, 4.34), 1.08, 0.96, 0.58, (0.16, 0.08)),
        ((-0.42, 1.12, 4.46), 0.98, 0.92, 0.56, (-0.06, 0.16)),
        # Sculptural sunlit upper crown & asymmetric spire crest (reaches ~6.0m)
        ((0.92, 0.98, 4.92), 0.96, 0.88, 0.56, (0.12, 0.12)),
        ((-0.78, -0.32, 5.02), 1.02, 0.92, 0.58, (-0.10, -0.06)),
        ((0.18, 0.24, 5.26), 1.04, 0.94, 0.62, (0.05, 0.04)),
        ((-0.26, 0.42, 5.52), 0.72, 0.66, 0.42, (-0.06, 0.06)),
    )
    for ctr, rx, ry, rz, tlt in lobes:
        add_foliage_lobe(mb, ctr, rx, ry, rz, sides=8, rings=3, rng=rng, z_range=z_range, canopy_core=canopy_core, tilt=tlt)

    # 48 jagged 3-blade leaf sprays on outer clusters (18 tris each -> 864 tris; total ~1814 < 1900)
    for idx, (ctr, rx, ry, rz, _) in enumerate(lobes):
        n_sprays = 5 if idx < 4 else 4
        dx_c = ctr[0] - canopy_core[0]
        dy_c = ctr[1] - canopy_core[1]
        is_outer = (dx_c * dx_c + dy_c * dy_c) > 0.30
        base_ang = math.atan2(dy_c, dx_c) if is_outer else idx * 1.1
        for j in range(n_sprays):
            frac = (j / max(1, n_sprays - 1)) - 0.5 if (is_outer and n_sprays > 1) else (j / n_sprays)
            ang = (base_ang + frac * 3.8 + rng.uniform(-0.22, 0.22)) if is_outer else (math.tau * j / n_sprays + idx * 0.9 + rng.uniform(-0.18, 0.18))
            elev = rng.uniform(-0.12, 0.42) if j % 2 == 0 else rng.uniform(0.24, 0.74)
            if idx == 10:
                elev = rng.uniform(0.05, 0.42)
            ce, se = math.cos(elev), math.sin(elev)
            rad = v_norm((ce * math.cos(ang), ce * math.sin(ang), se))
            base = (
                ctr[0] + rx * 0.76 * rad[0],
                ctr[1] + ry * 0.76 * rad[1],
                ctr[2] + rz * 0.72 * rad[2],
            )
            s_dir = v_norm((rad[0], rad[1], rad[2] + (0.14 if idx < 10 else 0.06)))
            s_len = rng.uniform(0.32, 0.44) if idx == 10 else rng.uniform(0.44, 0.62)
            add_leaf_spray(
                mb,
                base,
                s_dir,
                length=s_len,
                width=rng.uniform(0.20, 0.28),
                thickness=rng.uniform(0.06, 0.095),
                rng=rng,
                z_range=z_range,
                blades=3,
                spread=0.64,
            )

    mb.ground_z(0.0)
    return mb


def build_sapling() -> MeshBuilder:
    """3.0m slender alder sapling variant: graceful bowed trunk, 5 airy clusters, jagged sprays."""
    rng = random.Random(202)
    mb = MeshBuilder()
    bcol = bark_col_fn(rng, 2.4)

    # Slender bowed trunk (5 sides, 5 segs + cap -> 55 tris)
    t_path = [
        (0.00, 0.00, 0.00),
        (0.03, -0.02, 0.45),
        (0.10, 0.02, 1.02),
        (0.14, 0.08, 1.62),
        (0.08, 0.10, 2.15),
        (-0.02, 0.06, 2.55),
    ]
    add_tube(mb, t_path, [0.12, 0.085, 0.068, 0.052, 0.036, 0.018], sides=5, col_fn=bcol, cap_start=False, cap_end=True, twist=0.45)

    # 3 delicate root toes at Z=0 (3 sides, 2 segs + cap -> 45 tris)
    for ang, reach in ((0.4, 0.34), (2.5, 0.30), (4.6, 0.32)):
        ca, sa = math.cos(ang), math.sin(ang)
        rp = [(ca * 0.06, sa * 0.06, 0.18), (ca * reach * 0.55, sa * reach * 0.55, 0.06), (ca * reach, sa * reach, 0.015)]
        add_tube(mb, rp, [0.055, 0.034, 0.014], sides=3, col_fn=bcol, cap_start=False, cap_end=True)

    # 2 slender upward forks (4 sides, 3 segs + cap -> 56 tris)
    for bp, br in (
        ([(0.12, 0.05, 1.38), (0.36, -0.14, 1.68), (0.58, -0.26, 1.94), (0.72, -0.32, 2.08)], [0.042, 0.032, 0.022, 0.012]),
        ([(0.10, 0.09, 1.78), (-0.22, 0.26, 2.08), (-0.44, 0.40, 2.34), (-0.56, 0.46, 2.48)], [0.038, 0.028, 0.018, 0.010]),
    ):
        add_tube(mb, bp, br, sides=4, col_fn=bcol, cap_start=False, cap_end=True)

    # 5 overlapping airy tiered craggy leaf masses (7 sides x 2 rings -> 28 tris each = 140 tris)
    canopy_core = (0.08, 0.06, 2.25)
    z_range = (1.62, 3.00)
    lobes = (
        ((0.64, -0.28, 1.98), 0.52, 0.46, 0.29, (0.14, -0.08)),
        ((-0.46, 0.40, 2.34), 0.54, 0.48, 0.30, (-0.12, 0.10)),
        ((0.26, 0.22, 2.42), 0.50, 0.46, 0.30, (0.08, 0.06)),
        ((-0.14, -0.18, 2.58), 0.48, 0.44, 0.30, (-0.06, -0.06)),
        ((0.02, 0.08, 2.72), 0.44, 0.40, 0.26, (0.04, 0.04)),
    )
    for ctr, rx, ry, rz, tlt in lobes:
        add_foliage_lobe(mb, ctr, rx, ry, rz, sides=7, rings=2, rng=rng, z_range=z_range, canopy_core=canopy_core, tilt=tlt)

    # 20 jagged 3-blade outer silhouette leaf sprays (18 tris each -> 360 tris; total ~656 < 700)
    for idx, (ctr, rx, ry, rz, _) in enumerate(lobes):
        n_sprays = 4
        dx_c = ctr[0] - canopy_core[0]
        dy_c = ctr[1] - canopy_core[1]
        is_outer = (dx_c * dx_c + dy_c * dy_c) > 0.08
        base_ang = math.atan2(dy_c, dx_c) if is_outer else idx * 1.2
        for j in range(n_sprays):
            frac = (j / (n_sprays - 1)) - 0.5 if is_outer else (j / n_sprays)
            ang = (base_ang + frac * 3.6 + rng.uniform(-0.20, 0.20)) if is_outer else (math.tau * j / n_sprays + idx * 0.95)
            elev = rng.uniform(-0.06, 0.38) if j % 2 == 0 else rng.uniform(0.26, 0.72)
            if idx == 4:
                elev = rng.uniform(0.06, 0.44)
            rad = v_norm((math.cos(elev) * math.cos(ang), math.cos(elev) * math.sin(ang), math.sin(elev)))
            base = (ctr[0] + rx * 0.75 * rad[0], ctr[1] + ry * 0.75 * rad[1], ctr[2] + rz * 0.72 * rad[2])
            s_dir = v_norm(v_add(rad, (0.0, 0.0, 0.16 if idx < 4 else 0.08)))
            s_len = rng.uniform(0.18, 0.25) if idx == 4 else rng.uniform(0.24, 0.36)
            add_leaf_spray(
                mb,
                base,
                s_dir,
                length=s_len,
                width=rng.uniform(0.12, 0.17),
                thickness=0.044,
                rng=rng,
                z_range=z_range,
                blades=3,
                spread=0.64,
            )

    mb.ground_z(0.0)
    return mb


def build_shrub() -> MeshBuilder:
    """~1.0m dense layered riverbank shrub: woody root stems, 6 craggy cushions, jagged sprays."""
    rng = random.Random(303)
    mb = MeshBuilder()
    bcol = bark_col_fn(rng, 0.6)

    # 3 peeking woody stems anchoring base (4 sides, 2 segs -> 48 tris)
    for ang, reach in ((0.3, 0.28), (2.3, 0.26), (4.4, 0.30)):
        ca, sa = math.cos(ang), math.sin(ang)
        sp = [(0.0, 0.0, 0.0), (ca * reach * 0.55, sa * reach * 0.55, 0.14), (ca * reach, sa * reach, 0.32)]
        add_tube(mb, sp, [0.048, 0.035, 0.022], sides=4, col_fn=bcol, cap_start=False, cap_end=False)

    # 6 dense overlapping layered craggy foliage cushions (7 sides x 2 rings -> 28 tris each = 168 tris)
    canopy_core = (0.02, 0.0, 0.42)
    z_range = (0.05, 1.02)
    lobes = (
        ((0.40, -0.18, 0.30), 0.40, 0.36, 0.27, (0.10, -0.06)),
        ((-0.38, -0.20, 0.32), 0.38, 0.36, 0.27, (-0.08, -0.06)),
        ((-0.12, 0.38, 0.36), 0.42, 0.38, 0.29, (-0.04, 0.10)),
        ((0.28, 0.26, 0.50), 0.38, 0.36, 0.27, (0.06, 0.06)),
        ((-0.24, 0.04, 0.56), 0.38, 0.35, 0.28, (-0.06, 0.02)),
        ((0.06, -0.02, 0.70), 0.36, 0.34, 0.26, (0.04, -0.02)),
    )
    for ctr, rx, ry, rz, tlt in lobes:
        add_foliage_lobe(mb, ctr, rx, ry, rz, sides=7, rings=2, rng=rng, z_range=z_range, canopy_core=canopy_core, tilt=tlt, squash_bot=0.64)

    # 18 jagged 3-blade outer silhouette leaf sprays (18 tris each -> 324 tris; total ~540 < 560)
    for idx, (ctr, rx, ry, rz, _) in enumerate(lobes):
        n_sprays = 3
        dx_c = ctr[0] - canopy_core[0]
        dy_c = ctr[1] - canopy_core[1]
        is_outer = (dx_c * dx_c + dy_c * dy_c) > 0.04
        base_ang = math.atan2(dy_c, dx_c) if is_outer else idx * 1.1
        for j in range(n_sprays):
            frac = (j / (n_sprays - 1)) - 0.5 if is_outer else (j / n_sprays)
            ang = (base_ang + frac * 3.1 + rng.uniform(-0.18, 0.18)) if is_outer else (math.tau * j / n_sprays + idx * 0.8)
            elev = rng.uniform(0.02, 0.36) if j != 1 else rng.uniform(0.32, 0.72)
            if idx == 5:
                elev = rng.uniform(0.08, 0.42)
            rad = v_norm((math.cos(elev) * math.cos(ang), math.cos(elev) * math.sin(ang), math.sin(elev)))
            base = (ctr[0] + rx * 0.74 * rad[0], ctr[1] + ry * 0.74 * rad[1], ctr[2] + rz * 0.70 * rad[2])
            s_dir = v_norm(v_add(rad, (0.0, 0.0, 0.18 if idx < 5 else 0.08)))
            s_len = rng.uniform(0.15, 0.21) if idx == 5 else rng.uniform(0.18, 0.27)
            add_leaf_spray(
                mb,
                base,
                s_dir,
                length=s_len,
                width=rng.uniform(0.095, 0.135),
                thickness=0.034,
                rng=rng,
                z_range=z_range,
                blades=3,
                spread=0.62,
            )

    mb.ground_z(0.0)
    return mb


def build_sedge() -> MeshBuilder:
    """0.65m graceful tapered river sedge clump: 14 arching 3D blades."""
    rng = random.Random(404)
    mb = MeshBuilder()

    def sedge_col(u: float, p):
        t = clamp(u * 0.85 + clamp(p[2] / 0.65) * 0.22)
        return jitter_col(eval_ramp(SEDGE_RAMP, t), rng, 0.022)

    # 8 tall fountain inner/mid blades (4 points = 15 tris each -> 120 tris)
    for i in range(8):
        ang = math.tau * i / 8.0 + rng.uniform(-0.18, 0.18)
        ca, sa = math.cos(ang), math.sin(ang)
        r0 = rng.uniform(0.01, 0.08)
        h = rng.uniform(0.48, 0.66)
        reach = rng.uniform(0.20, 0.34)
        droop = rng.uniform(0.04, 0.12)
        path = [
            (ca * r0, sa * r0, 0.0),
            (ca * (r0 + reach * 0.26), sa * (r0 + reach * 0.26), h * 0.46),
            (ca * (r0 + reach * 0.68), sa * (r0 + reach * 0.68), h * 0.90),
            (ca * (r0 + reach), sa * (r0 + reach), h - droop),
        ]
        w0 = rng.uniform(0.030, 0.042) * 1.35
        add_tapered_blade(mb, path, [w0, w0 * 0.78, w0 * 0.42], [0.012, 0.009, 0.005], sedge_col)

    # 6 shorter splayed outer skirt blades (3 points = 9 tris each -> 54 tris)
    for i in range(6):
        ang = math.tau * (i + 0.5) / 6.0 + rng.uniform(-0.20, 0.20)
        ca, sa = math.cos(ang), math.sin(ang)
        r0 = rng.uniform(0.05, 0.12)
        h = rng.uniform(0.24, 0.40)
        reach = rng.uniform(0.22, 0.34)
        path = [
            (ca * r0, sa * r0, 0.0),
            (ca * (r0 + reach * 0.52), sa * (r0 + reach * 0.52), h * 0.72),
            (ca * (r0 + reach), sa * (r0 + reach), h * 0.78),
        ]
        w0 = rng.uniform(0.028, 0.038) * 1.35
        add_tapered_blade(mb, path, [w0, w0 * 0.60], [0.011, 0.006], sedge_col)

    mb.ground_z(0.0)
    return mb


def add_bell_blossom(mb: MeshBuilder, attach_pos, hang_dir, scale: float, pal, rng: random.Random) -> None:
    """20-triangle closed 5-sided nodding wildflower bell with glowing inner throat."""
    d = v_norm(hang_dir)
    right, fwd = ortho_frame(d)
    c_base, c_mid, c_rim = pal
    c_base = jitter_col(c_base, rng, 0.02)
    c_mid = jitter_col(c_mid, rng, 0.025)
    c_rim = jitter_col(c_rim, rng, 0.02)

    p_top = attach_pos
    p_throat = v_add(attach_pos, v_mul(d, 0.48 * scale))
    top_i = mb.add_vert(p_top)
    thr_i = mb.add_vert(p_throat)
    top_n = v_mul(d, -1.0)

    r1_i, r1_p, r1_n = [], [], []
    r2_i, r2_p, r2_n = [], [], []
    sides = 5
    ctr = v_add(attach_pos, v_mul(d, 0.45 * scale))
    for s in range(sides):
        ang = math.tau * s / sides
        rad_v = v_add(v_mul(right, math.cos(ang)), v_mul(fwd, math.sin(ang)))
        p1 = v_add(v_add(attach_pos, v_mul(d, 0.28 * scale)), v_mul(rad_v, 0.40 * scale))
        scallop = (0.94 + 0.12 * (s % 2)) * scale
        p2 = v_add(v_add(attach_pos, v_mul(d, scallop)), v_mul(rad_v, 0.72 * scale))
        r1_i.append(mb.add_vert(p1))
        r1_p.append(p1)
        r1_n.append(v_norm(v_add(v_mul(rad_v, 0.8), v_mul(d, -0.3))))
        r2_i.append(mb.add_vert(p2))
        r2_p.append(p2)
        r2_n.append(v_norm(v_add(v_mul(rad_v, 0.85), v_mul(d, 0.2))))

    for s in range(sides):
        sn = (s + 1) % sides
        mid1 = v_mul(v_add(v_add(p_top, r1_p[s]), r1_p[sn]), 1.0 / 3.0)
        mb.add_tri(top_i, r1_i[s], r1_i[sn], c_base, c_mid, c_mid, top_n, r1_n[s], r1_n[sn], outward_hint=v_sub(mid1, ctr))
        mid2 = v_mul(v_add(v_add(r1_p[s], r1_p[sn]), v_add(r2_p[s], r2_p[sn])), 0.25)
        mb.add_quad(
            r1_i[s], r1_i[sn], r2_i[sn], r2_i[s],
            c_mid, c_mid, c_rim, c_rim,
            r1_n[s], r1_n[sn], r2_n[sn], r2_n[s],
            outward_hint=v_sub(mid2, ctr),
        )
        # Glowing recessed inner throat faces outward toward +d
        mb.add_tri(
            thr_i, r2_i[sn], r2_i[s],
            BELL_THROAT, c_rim, c_rim,
            d, d, d,
            outward_hint=d,
        )


def build_bells() -> MeshBuilder:
    """~0.65m wildflower bells clump: blue-violet & warm pink nodding blossoms."""
    rng = random.Random(505)
    mb = MeshBuilder()

    def leaf_col(u: float, p):
        return jitter_col(eval_ramp(FOLIAGE_RAMP, clamp(0.18 + 0.56 * u)), rng, 0.02)

    def stem_col(p, n, u: float):
        return jitter_col(mix_col((0.14, 0.34, 0.20), (0.44, 0.66, 0.25), u), rng, 0.015)

    # 7 arched basal leaves (9 tris each -> 63 tris)
    for i in range(7):
        ang = math.tau * i / 7.0 + rng.uniform(-0.2, 0.2)
        ca, sa = math.cos(ang), math.sin(ang)
        reach = rng.uniform(0.18, 0.27)
        h = rng.uniform(0.14, 0.22)
        path = [(ca * 0.03, sa * 0.03, 0.0), (ca * reach * 0.54, sa * reach * 0.54, h), (ca * reach, sa * reach, h * 0.65)]
        add_tapered_blade(mb, path, [0.056, 0.044], [0.014, 0.008], leaf_col)

    # 6 curving flower stalks (3 sides x 3 segs = 18 tris each -> 108 tris) + 10 nodding bells (200 tris)
    stalk_specs = (
        (0.25, 0.65, 0.22, BELL_BLUE, True),
        (1.30, 0.58, 0.24, BELL_PINK, True),
        (2.35, 0.62, 0.21, BELL_BLUE, True),
        (3.40, 0.50, 0.23, BELL_PINK, False),
        (4.45, 0.56, 0.22, BELL_BLUE, True),
        (5.50, 0.46, 0.20, BELL_PINK, False),
    )
    for ang, height, lean, pal, double_bell in stalk_specs:
        ca, sa = math.cos(ang), math.sin(ang)
        p0 = (ca * 0.025, sa * 0.025, 0.0)
        p1 = (ca * lean * 0.30, sa * lean * 0.30, height * 0.44)
        p2 = (ca * lean * 0.72, sa * lean * 0.72, height * 0.86)
        p3 = (ca * lean, sa * lean, height)
        add_tube(mb, [p0, p1, p2, p3], [0.014, 0.011, 0.008, 0.006], sides=3, col_fn=stem_col, cap_start=False, cap_end=False)

        # Primary nodding bell at stalk tip
        h_dir = v_norm((ca * 0.42, sa * 0.42, -0.92))
        add_bell_blossom(mb, p3, h_dir, rng.uniform(0.105, 0.125), pal, rng)

        # Secondary lower bell on taller stalks (total 4 secondary + 6 primary = 10 bells)
        if double_bell:
            attach2 = v_add(p2, (ca * 0.02, sa * 0.02, -0.02))
            pal2 = BELL_PINK if pal is BELL_BLUE and rng.random() < 0.25 else pal
            h_dir2 = v_norm((ca * 0.58 - sa * 0.22, sa * 0.58 + ca * 0.22, -0.82))
            add_bell_blossom(mb, attach2, h_dir2, rng.uniform(0.088, 0.105), pal2, rng)

    mb.ground_z(0.0)
    return mb


def build_shelf() -> MeshBuilder:
    """2.5m wide chipped layered warm sandstone river shelf with moss caps."""
    rng = random.Random(606)
    mb = MeshBuilder()

    # Broad horizontal lower bench slab (~2.5m X span) -> 80 tris
    add_sandstone_slab(mb, (0.00, 0.00, 0.00), rx=1.18, ry=0.72, height=0.52, sides=10, strata_rings=3, tilt_x=-0.06, tilt_y=0.04, rng=rng)
    # Stepped upper offset sandstone ledge -> 64 tris
    add_sandstone_slab(mb, (-0.34, 0.10, 0.36), rx=0.76, ry=0.52, height=0.54, sides=8, strata_rings=3, tilt_x=0.08, tilt_y=-0.05, rng=rng)
    # Flank chipped sandstone block extending right edge cleanly to ~2.5m total width -> 42 tris
    add_sandstone_slab(mb, (0.86, -0.14, 0.00), rx=0.44, ry=0.40, height=0.38, sides=7, strata_rings=2, tilt_x=-0.10, tilt_y=0.06, rng=rng)
    # Low front chipped sandstone toe -> 36 tris
    add_sandstone_slab(mb, (-0.82, -0.26, 0.00), rx=0.42, ry=0.34, height=0.30, sides=6, strata_rings=2, tilt_x=0.06, tilt_y=0.08, rng=rng)

    # 3 plush moss cushions draping upper & lower shelves (32 + 28 + 24 = 84 tris)
    add_moss_cap(mb, (-0.34, 0.10, 0.88), rx=0.66, ry=0.44, thickness=0.14, sides=8, tilt_x=0.08, tilt_y=-0.05, rng=rng)
    add_moss_cap(mb, (0.50, -0.04, 0.49), rx=0.52, ry=0.38, thickness=0.12, sides=7, tilt_x=-0.06, tilt_y=0.04, rng=rng)
    add_moss_cap(mb, (0.88, -0.14, 0.36), rx=0.32, ry=0.28, thickness=0.10, sides=6, tilt_x=-0.10, tilt_y=0.06, rng=rng)

    # 8 small mossy rim tufts (48 tris)
    tuft_pts = (
        (-0.82, 0.22, 0.86), (-0.10, 0.46, 0.88), (0.20, -0.12, 0.86), (-0.42, -0.28, 0.84),
        (0.18, -0.34, 0.48), (0.76, 0.24, 0.46), (1.06, -0.22, 0.34), (-0.98, -0.18, 0.28),
    )
    for tp in tuft_pts:
        d = v_norm((tp[0] * 0.45, tp[1] * 0.45, 0.72))
        add_leaf_tuft(mb, tp, d, rng.uniform(0.14, 0.22), rng.uniform(0.12, 0.18), 0.045, eval_ramp(MOSS_RAMP, 0.28), eval_ramp(MOSS_RAMP, 0.92))

    mb.ground_z(0.0)
    return mb


def build_outcrop() -> MeshBuilder:
    """3.0m wide sculpted tilted sandstone outcrop crag with moss caps."""
    rng = random.Random(707)
    mb = MeshBuilder()

    # Tall tilted main sandstone crag (~1.72m tall) -> 90 tris
    add_sandstone_slab(mb, (-0.28, 0.08, 0.00), rx=0.96, ry=0.82, height=1.62, sides=9, strata_rings=4, tilt_x=-0.24, tilt_y=0.10, rng=rng)
    # Stepped mid-shoulder leaning off the right flank -> 64 tris
    add_sandstone_slab(mb, (0.76, -0.12, 0.00), rx=0.78, ry=0.66, height=1.02, sides=8, strata_rings=3, tilt_x=-0.20, tilt_y=-0.08, rng=rng)
    # Opposite wedged flank boulder extending left edge to ~3.0m total width -> 42 tris
    add_sandstone_slab(mb, (-1.08, -0.18, 0.00), rx=0.52, ry=0.50, height=0.68, sides=7, strata_rings=2, tilt_x=0.16, tilt_y=0.06, rng=rng)
    # Front chipped anchor block -> 36 tris
    add_sandstone_slab(mb, (0.16, -0.58, 0.00), rx=0.56, ry=0.40, height=0.52, sides=6, strata_rings=2, tilt_x=-0.12, tilt_y=-0.12, rng=rng)

    # 3 lush moss cushions crowning the tilted crag, shoulder, and cleft (32 + 28 + 24 = 84 tris)
    add_moss_cap(mb, (-0.30, 0.08, 1.56), rx=0.72, ry=0.60, thickness=0.18, sides=8, tilt_x=-0.24, tilt_y=0.10, rng=rng)
    add_moss_cap(mb, (0.76, -0.12, 0.98), rx=0.60, ry=0.50, thickness=0.15, sides=7, tilt_x=-0.20, tilt_y=-0.08, rng=rng)
    add_moss_cap(mb, (-1.06, -0.18, 0.65), rx=0.40, ry=0.36, thickness=0.12, sides=6, tilt_x=0.16, tilt_y=0.06, rng=rng)

    # 8 mossy cleft & rim tufts (48 tris)
    tuft_pts = (
        (-0.78, 0.24, 1.64), (0.18, -0.22, 1.48), (-0.20, 0.56, 1.58),
        (0.42, 0.24, 1.02), (1.18, -0.20, 0.90), (0.72, -0.52, 0.96),
        (-1.32, -0.16, 0.62), (0.18, -0.80, 0.50),
    )
    for tp in tuft_pts:
        d = v_norm((tp[0] * 0.35, tp[1] * 0.35, 0.80))
        add_leaf_tuft(mb, tp, d, rng.uniform(0.16, 0.24), rng.uniform(0.13, 0.19), 0.052, eval_ramp(MOSS_RAMP, 0.25), eval_ramp(MOSS_RAMP, 0.94))

    mb.ground_z(0.0)
    return mb


def add_pebble(mb: MeshBuilder, center, rx: float, ry: float, rz: float, yaw: float, sides: int, rings: int, pal, rng: random.Random) -> None:
    """Water-worn river pebble (24 tris for 6x2, 12 tris for 6x1)."""
    sun = v_norm(SUN_DIR)
    cy, sy = math.cos(yaw), math.sin(yaw)
    c_dark, c_mid, c_hi = pal
    ph = rng.uniform(0.0, math.tau)

    def pt(lat: float, ang: float):
        cl, sl = math.cos(lat), math.sin(lat)
        wob = 1.0 + 0.08 * math.cos(2.0 * ang + ph)
        lx = rx * cl * math.cos(ang) * wob
        ly = ry * cl * math.sin(ang) * wob
        lz = rz * sl * (0.62 if sl < 0.0 else 1.0)
        wx = center[0] + lx * cy - ly * sy
        wy = center[1] + lx * sy + ly * cy
        wz = max(0.0, center[2] + lz)
        p = (wx, wy, wz)
        n = v_norm((wx - center[0], wy - center[1], (wz - center[2]) * 1.4 + 0.02))
        sf = clamp(v_dot(n, sun) * 0.5 + 0.5)
        col = mix_col(c_dark, c_mid, clamp(0.25 + 0.75 * (sl * 0.5 + 0.5)))
        col = mix_col(col, c_hi, clamp((sf - 0.48) * 1.5))
        return p, n, jitter_col(col, rng, 0.02)

    bp, bn, bc = pt(-math.pi * 0.5, 0.0)
    tp, tn, tc = pt(math.pi * 0.5, 0.0)
    bot_i, top_i = mb.add_vert(bp), mb.add_vert(tp)
    ri_list, rp_list, rn_list, rc_list = [], [], [], []
    for r in range(rings):
        lat = -0.35 + (r / max(1, rings - 1)) * 0.85 if rings > 1 else 0.05
        ri, rp, rn, rc = [], [], [], []
        for s in range(sides):
            ang = math.tau * s / sides + (0.35 if r % 2 else 0.0)
            p, n, c = pt(lat, ang)
            ri.append(mb.add_vert(p))
            rp.append(p)
            rn.append(n)
            rc.append(c)
        ri_list.append(ri)
        rp_list.append(rp)
        rn_list.append(rn)
        rc_list.append(rc)

    for s in range(sides):
        sn = (s + 1) % sides
        mb.add_tri(bot_i, ri_list[0][sn], ri_list[0][s], bc, rc_list[0][sn], rc_list[0][s], bn, rn_list[0][sn], rn_list[0][s], outward_hint=(0.0, 0.0, -1.0))
    for r in range(rings - 1):
        for s in range(sides):
            sn = (s + 1) % sides
            mid = v_mul(v_add(v_add(rp_list[r][s], rp_list[r][sn]), v_add(rp_list[r + 1][s], rp_list[r + 1][sn])), 0.25)
            mb.add_quad(
                ri_list[r][s], ri_list[r][sn], ri_list[r + 1][sn], ri_list[r + 1][s],
                rc_list[r][s], rc_list[r][sn], rc_list[r + 1][sn], rc_list[r + 1][s],
                rn_list[r][s], rn_list[r][sn], rn_list[r + 1][sn], rn_list[r + 1][s],
                outward_hint=v_sub(mid, center),
            )
    last = rings - 1
    for s in range(sides):
        sn = (s + 1) % sides
        mb.add_tri(top_i, ri_list[last][s], ri_list[last][sn], tc, rc_list[last][s], rc_list[last][sn], tn, rn_list[last][s], rn_list[last][sn], outward_hint=(0.0, 0.0, 1.0))


def add_fallen_leaf(mb: MeshBuilder, center, length: float, width: float, yaw: float, curl: float, rng: random.Random) -> None:
    """Closed 8-triangle curled amber fallen leaf."""
    cy, sy = math.cos(yaw), math.sin(yaw)

    def xform(lx: float, ly: float, lz: float):
        return (center[0] + lx * cy - ly * sy, center[1] + lx * sy + ly * cy, max(0.002, center[2] + lz))

    p_base = xform(0.0, -0.45 * length, curl * 0.35)
    p_tip = xform(0.0, 0.55 * length, curl * 0.72)
    p_left = xform(-0.5 * width, 0.04 * length, curl * 0.45)
    p_right = xform(0.5 * width, 0.04 * length, curl * 0.45)
    p_top = xform(0.0, 0.02 * length, 0.011)
    p_bot = xform(0.0, 0.02 * length, -0.006)

    ctr = v_mul(v_add(p_top, p_bot), 0.5)
    ib, it = mb.add_vert(p_base), mb.add_vert(p_tip)
    il, ir = mb.add_vert(p_left), mb.add_vert(p_right)
    iu, id_ = mb.add_vert(p_top), mb.add_vert(p_bot)

    tone = rng.uniform(-0.10, 0.10)
    c_base = jitter_col(eval_ramp(AMBER_RAMP, clamp(0.10 + tone)), rng, 0.02)
    c_mid = jitter_col(eval_ramp(AMBER_RAMP, clamp(0.52 + tone)), rng, 0.025)
    c_tip = jitter_col(eval_ramp(AMBER_RAMP, clamp(0.92 + tone)), rng, 0.02)
    n_up = v_norm((rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), 1.0))
    n_dn = (0.0, 0.0, -1.0)

    pts = {ib: p_base, it: p_tip, il: p_left, ir: p_right, iu: p_top, id_: p_bot}
    cols = {ib: c_base, it: c_tip, il: c_mid, ir: c_mid, iu: mix_col(c_mid, c_tip, 0.25), id_: c_base}
    for a, b, c in ((iu, ib, ir), (iu, ir, it), (iu, it, il), (iu, il, ib)):
        tri_c = v_mul(v_add(v_add(pts[a], pts[b]), pts[c]), 1.0 / 3.0)
        mb.add_tri(a, b, c, cols[a], cols[b], cols[c], n_up, n_up, n_up, outward_hint=v_sub(tri_c, ctr))
    for a, b, c in ((id_, ir, ib), (id_, it, ir), (id_, il, it), (id_, ib, il)):
        tri_c = v_mul(v_add(v_add(pts[a], pts[b]), pts[c]), 1.0 / 3.0)
        mb.add_tri(a, b, c, cols[a], cols[b], cols[c], n_dn, n_dn, n_dn, outward_hint=v_sub(tri_c, ctr))


def build_drift() -> MeshBuilder:
    """1.0m river drift: water-worn pebbles + curled amber fallen leaves + forked twig."""
    rng = random.Random(808)
    mb = MeshBuilder()

    # 5 hero river pebbles (24 tris each -> 120 tris)
    hero_pebbles = (
        ((-0.24, 0.12, 0.042), 0.135, 0.105, 0.068, 0.4, 0),
        ((0.18, -0.14, 0.038), 0.125, 0.092, 0.058, 1.3, 1),
        ((-0.02, -0.22, 0.032), 0.105, 0.088, 0.052, 2.2, 2),
        ((0.36, 0.06, 0.034), 0.112, 0.082, 0.054, 0.9, 3),
        ((-0.38, -0.06, 0.028), 0.095, 0.076, 0.046, 2.8, 1),
    )
    for ctr, rx, ry, rz, yaw, pi in hero_pebbles:
        add_pebble(mb, ctr, rx, ry, rz, yaw, sides=6, rings=2, pal=PEBBLE_PALETTES[pi], rng=rng)

    # 4 small river pebbles (12 tris each -> 48 tris)
    small_pebbles = (
        ((0.06, 0.24, 0.022), 0.075, 0.060, 0.036, 0.6, 3),
        ((-0.14, -0.04, 0.020), 0.068, 0.056, 0.034, 1.9, 0),
        ((0.26, 0.24, 0.018), 0.062, 0.048, 0.030, 2.5, 2),
        ((-0.32, 0.24, 0.018), 0.058, 0.050, 0.028, 0.2, 1),
    )
    for ctr, rx, ry, rz, yaw, pi in small_pebbles:
        add_pebble(mb, ctr, rx, ry, rz, yaw, sides=6, rings=1, pal=PEBBLE_PALETTES[pi], rng=rng)

    # 1 weathered forked driftwood twig (main: 4x4+caps=40 tris, 2 forks: 3x2+cap=30 tris -> 70 tris)
    def twig_col(p, n, u: float):
        sun_f = clamp(v_dot(n, v_norm(SUN_DIR)) * 0.5 + 0.5)
        return jitter_col(mix_col((0.28, 0.18, 0.13), (0.58, 0.43, 0.30), clamp(0.25 + 0.65 * sun_f + 0.15 * u)), rng, 0.02)

    twig_main = [
        (-0.44, -0.20, 0.022),
        (-0.18, -0.06, 0.030),
        (0.06, 0.04, 0.042),
        (0.28, 0.14, 0.034),
        (0.46, 0.18, 0.056),
    ]
    add_tube(mb, twig_main, [0.024, 0.020, 0.017, 0.013, 0.008], sides=4, col_fn=twig_col, cap_start=True, cap_end=True)
    add_tube(mb, [(0.04, 0.04, 0.040), (0.14, 0.18, 0.054), (0.22, 0.30, 0.072)], [0.013, 0.010, 0.006], sides=3, col_fn=twig_col, cap_start=False, cap_end=True)
    add_tube(mb, [(-0.18, -0.06, 0.028), (-0.12, -0.22, 0.038), (-0.06, -0.34, 0.052)], [0.013, 0.009, 0.005], sides=3, col_fn=twig_col, cap_start=False, cap_end=True)

    # 14 curled amber fallen leaves nestled across the drift (8 tris each -> 112 tris)
    leaf_specs = (
        ((-0.08, 0.14, 0.010), 0.14, 0.095, 0.4, 0.024),
        ((0.08, -0.06, 0.012), 0.13, 0.088, 1.5, 0.026),
        ((-0.26, -0.18, 0.010), 0.12, 0.082, 2.3, 0.022),
        ((0.32, -0.18, 0.008), 0.14, 0.092, 0.8, 0.025),
        ((0.18, 0.12, 0.014), 0.12, 0.085, 2.9, 0.024),
        ((-0.16, 0.28, 0.008), 0.13, 0.086, 1.1, 0.022),
        ((0.42, -0.06, 0.008), 0.11, 0.078, 2.0, 0.020),
        ((-0.44, 0.06, 0.008), 0.12, 0.082, 0.2, 0.022),
        ((0.02, -0.34, 0.008), 0.13, 0.088, 1.8, 0.024),
        ((-0.20, 0.04, 0.018), 0.11, 0.076, 2.6, 0.025),
        ((0.26, 0.02, 0.018), 0.12, 0.080, 0.5, 0.022),
        ((-0.04, 0.34, 0.008), 0.11, 0.078, 2.1, 0.020),
        ((0.14, -0.26, 0.010), 0.12, 0.082, 1.2, 0.022),
        ((-0.34, -0.28, 0.008), 0.11, 0.075, 0.7, 0.020),
    )
    for ctr, ln, wd, yaw, curl in leaf_specs:
        add_fallen_leaf(mb, ctr, ln, wd, yaw, curl, rng)

    mb.ground_z(0.0)
    return mb


def add_ledge_grass_tuft(
    mb: MeshBuilder,
    base,
    n_blades: int,
    scale: float,
    rng: random.Random,
    front_bias: float = -0.35,
) -> None:
    """Tiny arched grass tuft (9 tris/blade) sprouting from stone ledges and moss rims."""
    def grass_col(u: float, p):
        t = clamp(0.18 + 0.78 * u)
        return jitter_col(eval_ramp(SEDGE_RAMP, t), rng, 0.024)

    for i in range(n_blades):
        ang = math.tau * i / max(1, n_blades) + rng.uniform(-0.35, 0.35)
        ca, sa = math.cos(ang), math.sin(ang)
        h = scale * rng.uniform(0.80, 1.18)
        reach = scale * rng.uniform(0.45, 0.74)
        dx = ca * reach
        dy = sa * reach + front_bias * scale * 0.22
        p0 = (base[0] + ca * 0.025, base[1] + sa * 0.025, base[2] - 0.02)
        p1 = (p0[0] + dx * 0.50, p0[1] + dy * 0.50, base[2] + h * 0.76)
        p2 = (p0[0] + dx, p0[1] + dy, base[2] + h * 0.90)
        w0 = scale * rng.uniform(0.15, 0.21)
        add_tapered_blade(mb, [p0, p1, p2], [w0, w0 * 0.58], [w0 * 0.30, w0 * 0.16], grass_col)


def build_buttress() -> MeshBuilder:
    """4.6x2.5x3.8m tall broken vertical peach sandstone columns with overhangs, moss & tiny grass."""
    rng = random.Random(909)
    mb = MeshBuilder()
    stone_kw = dict(
        stone_ramp=PEACH_STONE_RAMP,
        cool_base_col=C_LAVENDER_SHADOW,
        warm_top_col=C_WARM_SAND_TOP,
        base_ao_z=1.25,
        top_flat=True,
    )

    # 8 interlocking broken vertical peach sandstone columns & overhanging split ledges (460 tris)
    add_sandstone_slab(mb, (-0.48, 0.22, 0.00), rx=0.78, ry=0.68, height=3.62, sides=8, strata_rings=4, tilt_x=-0.06, tilt_y=-0.05, rng=rng, overhang=0.14, **stone_kw)
    add_sandstone_slab(mb, (0.74, 0.06, 0.00), rx=0.74, ry=0.64, height=3.02, sides=8, strata_rings=4, tilt_x=0.07, tilt_y=-0.06, rng=rng, overhang=0.16, **stone_kw)
    add_sandstone_slab(mb, (-1.56, 0.10, 0.00), rx=0.70, ry=0.58, height=2.22, sides=7, strata_rings=3, tilt_x=-0.10, tilt_y=-0.04, rng=rng, overhang=0.15, **stone_kw)
    add_sandstone_slab(mb, (1.62, -0.04, 0.00), rx=0.66, ry=0.56, height=1.88, sides=7, strata_rings=3, tilt_x=0.09, tilt_y=-0.05, rng=rng, overhang=0.15, **stone_kw)
    add_sandstone_slab(mb, (-0.92, -0.62, 0.00), rx=0.68, ry=0.52, height=1.28, sides=7, strata_rings=3, tilt_x=-0.05, tilt_y=-0.09, rng=rng, overhang=0.22, **stone_kw)
    add_sandstone_slab(mb, (0.46, -0.74, 0.00), rx=0.66, ry=0.46, height=0.88, sides=7, strata_rings=2, tilt_x=0.06, tilt_y=-0.08, rng=rng, overhang=0.20, **stone_kw)
    # Cantilevered front-facing (-Y) split-stone overhang shelf mid-cliff
    add_sandstone_slab(mb, (-0.10, -0.34, 2.38), rx=0.78, ry=0.50, height=0.48, sides=7, strata_rings=2, tilt_x=-0.04, tilt_y=-0.08, rng=rng, overhang=0.24, **stone_kw)
    # Rear broken cliff spine backing (+Y)
    add_sandstone_slab(mb, (0.12, 0.68, 0.00), rx=0.82, ry=0.54, height=3.35, sides=6, strata_rings=3, tilt_x=0.03, tilt_y=0.06, rng=rng, overhang=0.10, **stone_kw)

    # 7 multi-level plush moss cushions draping broken column crowns & ledges (172 tris)
    add_moss_cap(mb, (-0.48, 0.20, 3.62), rx=0.66, ry=0.56, thickness=0.18, sides=7, tilt_x=-0.06, tilt_y=-0.05, rng=rng)
    add_moss_cap(mb, (0.74, 0.04, 3.02), rx=0.62, ry=0.52, thickness=0.16, sides=7, tilt_x=0.07, tilt_y=-0.06, rng=rng)
    add_moss_cap(mb, (-0.10, -0.36, 2.86), rx=0.64, ry=0.40, thickness=0.14, sides=6, tilt_x=-0.04, tilt_y=-0.08, rng=rng)
    add_moss_cap(mb, (-1.56, 0.08, 2.22), rx=0.58, ry=0.46, thickness=0.15, sides=6, tilt_x=-0.10, tilt_y=-0.04, rng=rng)
    add_moss_cap(mb, (1.62, -0.06, 1.88), rx=0.54, ry=0.44, thickness=0.14, sides=6, tilt_x=0.09, tilt_y=-0.05, rng=rng)
    add_moss_cap(mb, (-0.92, -0.64, 1.28), rx=0.56, ry=0.40, thickness=0.13, sides=6, tilt_x=-0.05, tilt_y=-0.09, rng=rng)
    add_moss_cap(mb, (0.46, -0.76, 0.88), rx=0.52, ry=0.34, thickness=0.12, sides=5, tilt_x=0.06, tilt_y=-0.08, rng=rng)

    # 16 tiny grass blades grouped across 7 ledge/crown tufts (144 tris; total ~776 < 800)
    grass_spots = (
        ((-0.78, -0.08, 3.64), 2, 0.16),
        ((0.46, -0.28, 3.04), 3, 0.20),
        ((-0.24, -0.64, 2.86), 3, 0.21),
        ((-1.72, -0.18, 2.24), 2, 0.22),
        ((1.44, -0.34, 1.90), 2, 0.22),
        ((-0.72, -0.88, 1.30), 2, 0.24),
        ((0.36, -0.94, 0.90), 2, 0.23),
    )
    for pt, n_b, sc in grass_spots:
        add_ledge_grass_tuft(mb, pt, n_b, sc, rng)

    mb.center_xy_ground_and_fit(4.6, 2.5, 3.8)
    return mb


def build_terrace() -> MeshBuilder:
    """4.0x2.4x2.1m asymmetrical stepped trio of split peach sandstone ledges, moss & tiny grass."""
    rng = random.Random(1010)
    mb = MeshBuilder()
    stone_kw = dict(
        stone_ramp=PEACH_STONE_RAMP,
        cool_base_col=C_LAVENDER_SHADOW,
        warm_top_col=C_WARM_SAND_TOP,
        base_ao_z=0.92,
        top_flat=True,
    )

    # 8 layered split peach sandstone slabs forming asymmetrical stepped trio facing -Y (398 tris)
    # Tier 1 (High left-rear terrace + cantilevered overhang cap)
    add_sandstone_slab(mb, (-0.82, 0.34, 0.00), rx=1.08, ry=0.76, height=1.50, sides=8, strata_rings=3, tilt_x=-0.06, tilt_y=-0.04, rng=rng, overhang=0.14, **stone_kw)
    add_sandstone_slab(mb, (-0.86, 0.16, 1.36), rx=1.06, ry=0.72, height=0.60, sides=8, strata_rings=2, tilt_x=-0.05, tilt_y=-0.06, rng=rng, overhang=0.22, **stone_kw)
    # Tier 2 (Mid right terrace + cantilevered overhang ledge)
    add_sandstone_slab(mb, (0.84, 0.24, 0.00), rx=1.04, ry=0.76, height=0.96, sides=8, strata_rings=3, tilt_x=0.05, tilt_y=-0.04, rng=rng, overhang=0.14, **stone_kw)
    add_sandstone_slab(mb, (0.94, 0.02, 0.86), rx=1.02, ry=0.66, height=0.48, sides=8, strata_rings=2, tilt_x=0.06, tilt_y=-0.06, rng=rng, overhang=0.24, **stone_kw)
    # Tier 3 (Low front-left/center stepped shelf + overhanging lip)
    add_sandstone_slab(mb, (-0.22, -0.58, 0.00), rx=1.18, ry=0.62, height=0.52, sides=8, strata_rings=2, tilt_x=-0.04, tilt_y=-0.05, rng=rng, overhang=0.16, **stone_kw)
    add_sandstone_slab(mb, (-0.34, -0.66, 0.44), rx=0.98, ry=0.54, height=0.32, sides=7, strata_rings=2, tilt_x=-0.03, tilt_y=-0.06, rng=rng, overhang=0.22, **stone_kw)
    # Flanking asymmetrical split-stone wings
    add_sandstone_slab(mb, (-1.46, -0.14, 0.00), rx=0.56, ry=0.52, height=1.02, sides=7, strata_rings=2, tilt_x=-0.08, tilt_y=-0.05, rng=rng, overhang=0.18, **stone_kw)
    add_sandstone_slab(mb, (1.12, -0.68, 0.00), rx=0.66, ry=0.46, height=0.46, sides=7, strata_rings=2, tilt_x=0.07, tilt_y=-0.05, rng=rng, overhang=0.18, **stone_kw)

    # 6 multi-level moss pillows across all terrace tiers and cleft (164 tris)
    add_moss_cap(mb, (-0.86, 0.14, 1.96), rx=0.88, ry=0.60, thickness=0.15, sides=8, tilt_x=-0.05, tilt_y=-0.06, rng=rng)
    add_moss_cap(mb, (0.94, 0.00, 1.34), rx=0.84, ry=0.54, thickness=0.14, sides=8, tilt_x=0.06, tilt_y=-0.06, rng=rng)
    add_moss_cap(mb, (-0.34, -0.66, 0.76), rx=0.80, ry=0.44, thickness=0.12, sides=7, tilt_x=-0.03, tilt_y=-0.06, rng=rng)
    add_moss_cap(mb, (-1.46, -0.16, 1.02), rx=0.44, ry=0.40, thickness=0.11, sides=6, tilt_x=-0.08, tilt_y=-0.05, rng=rng)
    add_moss_cap(mb, (1.12, -0.68, 0.46), rx=0.52, ry=0.36, thickness=0.10, sides=6, tilt_x=0.07, tilt_y=-0.05, rng=rng)
    add_moss_cap(mb, (0.04, 0.24, 1.42), rx=0.42, ry=0.36, thickness=0.12, sides=6, tilt_x=0.00, tilt_y=-0.05, rng=rng)

    # 22 tiny grass blades across 8 stepped ledge tufts (198 tris; total ~760 < 800)
    grass_spots = (
        ((-1.26, -0.26, 1.96), 2, 0.14),
        ((-0.42, -0.34, 1.96), 2, 0.14),
        ((0.08, 0.02, 1.44), 3, 0.19),
        ((0.68, -0.44, 1.34), 3, 0.20),
        ((1.48, -0.26, 1.34), 3, 0.19),
        ((-1.54, -0.44, 1.04), 3, 0.20),
        ((-0.68, -0.98, 0.76), 3, 0.21),
        ((0.96, -0.96, 0.48), 3, 0.20),
    )
    for pt, n_b, sc in grass_spots:
        add_ledge_grass_tuft(mb, pt, n_b, sc, rng)

    mb.center_xy_ground_and_fit(4.0, 2.4, 2.1)
    return mb


# ---------------------------------------------------------------------------
# Blender 5.3 Material, Mesh Construction & GLB Export
# ---------------------------------------------------------------------------


def get_or_create_white_material() -> bpy.types.Material:
    mat = bpy.data.materials.get(MATERIAL_NAME)
    if mat is None:
        mat = bpy.data.materials.new(name=MATERIAL_NAME)
    if getattr(mat, "use_nodes", True) is False:
        mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    out.location = (260, 0)
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (0, 0)
    bsdf.inputs["Base Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.86
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.22
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = 1.0
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mat.diffuse_color = (1.0, 1.0, 1.0, 1.0)
    return mat


def get_or_create_collection() -> bpy.types.Collection:
    col = bpy.data.collections.get(COLLECTION_NAME)
    if col is None:
        col = bpy.data.collections.new(COLLECTION_NAME)
        bpy.context.scene.collection.children.link(col)
    elif col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    return col


def remove_prior_own_object(asset_name: str) -> None:
    """Remove only previously generated objects tagged by this kit script."""
    for obj in list(bpy.data.objects):
        if obj.get(KIT_TAG) == asset_name:
            mesh_data = obj.data if obj.type == "MESH" else None
            bpy.data.objects.remove(obj, do_unlink=True)
            if mesh_data is not None and mesh_data.users == 0:
                bpy.data.meshes.remove(mesh_data)


def create_blender_object(name: str, mb: MeshBuilder, mat: bpy.types.Material, col: bpy.types.Collection) -> bpy.types.Object:
    remove_prior_own_object(name)
    mesh = bpy.data.meshes.new(f"{name}_mesh")
    mesh.from_pydata(mb.verts, [], mb.faces)
    mesh.update()

    n_loops = len(mesh.loops)
    if n_loops != len(mb.loop_colors) or n_loops != len(mb.loop_normals):
        raise RuntimeError(f"{name}: loop mismatch ({n_loops} vs {len(mb.loop_colors)}/{len(mb.loop_normals)})")

    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.normals_split_custom_set(mb.loop_normals)

    col_attr = mesh.color_attributes.new(name="Col", type="FLOAT_COLOR", domain="CORNER")
    flat_rgba = [ch for rgba in mb.loop_colors for ch in rgba]
    col_attr.data.foreach_set("color", flat_rgba)
    mesh.color_attributes.active_color = col_attr
    mesh.color_attributes.active_color_index = 0
    mesh.color_attributes.render_color_index = 0

    mesh.materials.append(mat)
    mesh.update()

    obj = bpy.data.objects.new(name, mesh)
    obj[KIT_TAG] = name
    obj.location = (0.0, 0.0, 0.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
    obj.scale = (1.0, 1.0, 1.0)
    col.objects.link(obj)
    return obj


def export_single_glb(obj: bpy.types.Object, filepath: Path) -> None:
    view_layer = bpy.context.view_layer
    for o in view_layer.objects:
        if o.select_get():
            o.select_set(False)
    obj.select_set(True)
    view_layer.objects.active = obj
    view_layer.update()

    bpy.ops.export_scene.gltf(
        filepath=str(filepath),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
    )


def build_all() -> None:
    script_path = Path(__file__).resolve()
    project_root = script_path.parents[2]
    out_dir = project_root / "assets" / "custom" / "environment" / "river"
    out_dir.mkdir(parents=True, exist_ok=True)

    specs = (
        ("alder", build_alder, 1900),
        ("sapling", build_sapling, 700),
        ("shrub", build_shrub, 560),
        ("sedge", build_sedge, 400),
        ("bells", build_bells, 400),
        ("shelf", build_shelf, 400),
        ("outcrop", build_outcrop, 400),
        ("drift", build_drift, 400),
        ("buttress", build_buttress, 800),
        ("terrace", build_terrace, 800),
    )

    view_layer = bpy.context.view_layer
    prev_active = view_layer.objects.active
    prev_selected = [o for o in view_layer.objects if o.select_get()]
    if prev_active is not None and prev_active.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")

    mat = get_or_create_white_material()
    col = get_or_create_collection()

    try:
        for name, builder_fn, tri_limit in specs:
            mb = builder_fn()
            tri_count = len(mb.faces)
            if tri_count >= tri_limit:
                raise ValueError(f"{name} exceeded triangle budget: {tri_count} >= {tri_limit}")
            bmin, bmax = mb.bounds()
            dx, dy, dz = bmax[0] - bmin[0], bmax[1] - bmin[1], bmax[2] - bmin[2]

            obj = create_blender_object(name, mb, mat, col)
            out_path = out_dir / f"{name}.glb"
            export_single_glb(obj, out_path)
            print(
                f"[R1 River Kit] {name}.glb | tris={tri_count}/{tri_limit} | "
                f"size=({dx:.2f}x{dy:.2f}x{dz:.2f}m) | minZ={bmin[2]:.4f} -> {out_path}"
            )
    finally:
        for o in view_layer.objects:
            if o.select_get():
                o.select_set(False)
        for o in prev_selected:
            if o.name in view_layer.objects:
                o.select_set(True)
        if prev_active is not None and prev_active.name in view_layer.objects:
            view_layer.objects.active = prev_active
        view_layer.update()


build_all()
