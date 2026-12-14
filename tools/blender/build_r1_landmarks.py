"""Procedural stylized fantasy landmark kit (R1) for Blender 5.3.1 -> Godot GLB.

Exports comet.glb, tent.glb, hearth.glb, memorial.glb, overlook.glb under
assets/custom/environment/landmarks/. Single mesh, white material, linear CORNER
FLOAT_COLOR ACTIVE, ground pivot z=0, front Blender -Y (Godot +Z).
"""

from pathlib import Path
import math, random
import bpy, bmesh
from mathutils import Euler, Matrix, Vector

ROOT = Path(globals().get("__file__", "tools/blender/build_r1_landmarks.py")).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "custom" / "environment" / "landmarks"
TAU = math.tau

hx = lambda c: tuple(int(c.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
mix = lambda a, b, t: tuple(a[i] + (b[i] - a[i]) * max(0.0, min(1.0, t)) for i in range(3))
srgb_lin = lambda c: (lambda x: x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4)(max(0.0, min(1.0, c)))


def shade_corner(pos, nrm, spec):
    cb, ct, z0, z1, ao, glow, lit, fn = spec
    col = mix(cb, ct, (pos.z - z0) / max(z1 - z0, 1e-4))
    if fn is not None:
        col = fn(pos, nrm, col)
    if glow < 1.0:
        fac = ((1.0 + lit * (nrm.z * 0.85 - nrm.y * 0.22)) * (1.0 - ao * math.exp(-max(pos.z, 0.0) * 3.6))) * (1.0 - glow) + glow
        col = (col[0] * fac, col[1] * fac, col[2] * fac)
    return (srgb_lin(col[0]), srgb_lin(col[1]), srgb_lin(col[2]), 1.0)


class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.pid_layer = self.bm.faces.layers.int.new("pid")
        self.specs = []

    def spec(self, cb, ct=None, z0=0.0, z1=1.0, ao=0.30, glow=0.0, lit=0.14, fn=None):
        c0 = hx(cb) if isinstance(cb, str) else cb
        self.specs.append((c0, c0 if ct is None else (hx(ct) if isinstance(ct, str) else ct), z0, z1, ao, glow, lit, fn))
        return len(self.specs) - 1

    def _face(self, verts, pid, smooth=False):
        try:
            f = self.bm.faces.new(verts)
            f[self.pid_layer], f.smooth = pid, smooth
        except ValueError:
            pass

    def tapered_ring(self, rings, pid, caps=(True, True), closed_u=False, smooth=False,
                     side_pids=None, cap_pids=None, strip_caps=False):
        vr = [[self.bm.verts.new(Vector(p)) for p in r] for r in rings]
        m = len(vr)
        for idx in range(m if closed_u else m - 1):
            ra, rb = vr[idx], vr[(idx + 1) % m]
            rp, na, nb = (pid[idx] if isinstance(pid, (list, tuple)) else pid), len(ra), len(rb)
            if na == 1 and nb > 1:
                for j in range(nb):
                    self._face((ra[0], rb[j], rb[(j + 1) % nb]), side_pids[j] if side_pids else rp, smooth)
            elif nb == 1 and na > 1:
                for j in range(na):
                    self._face((ra[j], ra[(j + 1) % na], rb[0]), side_pids[j] if side_pids else rp, smooth)
            elif na == nb >= 3:
                for j in range(na):
                    jn = (j + 1) % na
                    self._face((ra[j], ra[jn], rb[jn], rb[j]), side_pids[j] if side_pids else rp, smooth)
        if not closed_u:
            cp0 = cap_pids[0] if cap_pids else (pid[0] if isinstance(pid, (list, tuple)) else pid)
            cp1 = cap_pids[1] if cap_pids else (pid[-1] if isinstance(pid, (list, tuple)) else pid)
            if strip_caps:
                for ring, cpid, flip in ((vr[0], cp0, False), (vr[-1], cp1, True)):
                    h = len(ring) // 2
                    for j in range(h - 1):
                        q = (ring[j], ring[j + 1], ring[2 * h - 2 - j], ring[2 * h - 1 - j])
                        self._face(list(reversed(q)) if flip else q, cpid)
            else:
                if caps[0] and len(vr[0]) >= 3:
                    self._face(list(reversed(vr[0])), cp0)
                if caps[1] and len(vr[-1]) >= 3:
                    self._face(vr[-1], cp1)

    def tube(self, pts, radii, pid, sides=6, caps=(True, True), smooth=False, phase=0.0, twist=0.0, r_mult=None):
        pts, n, rings, u_prev = [Vector(p) for p in pts], len(pts), [], None
        for i, p in enumerate(pts):
            t = ((pts[1] - pts[0]) if i == 0 else ((pts[-1] - pts[-2]) if i == n - 1 else
                 ((pts[i] - pts[i - 1]).normalized() + (pts[i + 1] - pts[i]).normalized()))).normalized()
            if t.length < 1e-6:
                t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
            ref = Vector((0, 0, 1)) if abs(t.z) < 0.92 else Vector((1, 0, 0))
            u = ref.cross(t).normalized() if u_prev is None else (u_prev - t * u_prev.dot(t))
            u = u.normalized() if u.length > 1e-4 else ref.cross(t).normalized()
            v, u_prev, rad = t.cross(u).normalized(), u, radii[i]
            if rad <= 1e-5:
                rings.append([p])
            else:
                a0 = phase + twist * (i / max(n - 1, 1))
                rings.append([p + (u * math.cos(a0 + TAU * s / sides) + v * math.sin(a0 + TAU * s / sides))
                              * (rad * (r_mult[s] if r_mult else 1.0)) for s in range(sides)])
        self.tapered_ring(rings, pid, caps=caps, smooth=smooth)

    def box(self, center, size, pid, rot=(0, 0, 0), taper=(1.0, 1.0)):
        hx_, hy_, hz_ = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        mat = Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        poly = [(-hx_, -hy_), (hx_, -hy_), (hx_, hy_), (-hx_, hy_)]
        sx, sy = taper if isinstance(taper, (tuple, list)) else (taper, taper)
        self.tapered_ring([[mat @ Vector((x, y, -hz_)) for x, y in poly],
                           [mat @ Vector((x * sx, y * sy, hz_)) for x, y in poly]], pid)

    def poly_plate(self, pts, offset_vec, pid):
        ov, r0 = Vector(offset_vec), [Vector(p) for p in pts]
        self.tapered_ring([r0, [p + ov for p in r0]], pid)

    def boulder(self, center, rx, ry, rz, pid, seed, rings=2, sides=6, rot=(0, 0, 0), flat_z0=True):
        rng, mat = random.Random(seed), Matrix.Translation(center) @ Euler(rot, "XYZ").to_matrix().to_4x4()
        clamp = lambda v: Vector((v.x, v.y, max(0.0, v.z))) if flat_z0 else v
        c_rings = []
        for i in range(rings + 2):
            phi = -math.pi * 0.5 + math.pi * i / (rings + 1)
            if i in (0, rings + 1):
                c_rings.append([clamp(mat @ Vector((0, 0, math.sin(phi) * rz * rng.uniform(0.86, 1.05))))])
            else:
                cr, ring = math.cos(phi), []
                for s in range(sides):
                    a, j = TAU * s / sides + rng.uniform(-0.14, 0.14), rng.uniform(0.82, 1.18)
                    ring.append(clamp(mat @ Vector((math.cos(a) * cr * rx * j, math.sin(a) * cr * ry * j,
                                                    math.sin(phi) * rz * rng.uniform(0.88, 1.10)))))
                c_rings.append(ring)
        self.tapered_ring(c_rings, pid, caps=(False, False))

    def crystal(self, base, direction, length, rad, pid, sides=6, seed=0, bevel=0.83):
        rng, d, b = random.Random(seed), Vector(direction).normalized(), Vector(base)
        rm = [rng.uniform(0.84, 1.16) for _ in range(sides)]
        pts = [b + d * (length * t) for t in (0.0, 0.14, bevel * 0.88, bevel, 1.0)]
        self.tube(pts, [rad * 0.86, rad * 1.02, rad * 0.84, rad * 0.42, 0.0],
                  pid, sides=sides, caps=(True, False), phase=rng.uniform(0, TAU), r_mult=rm)

    def to_mesh(self, name, mat):
        for v in self.bm.verts:
            if v.co.z < 0.0:
                v.co.z = 0.0
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.normal_update()
        mesh = bpy.data.meshes.new(name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.materials.append(mat)
        pid_attr = mesh.attributes["pid"]
        pids = [0] * len(mesh.polygons)
        pid_attr.data.foreach_get("value", pids)
        verts, loops, colors = mesh.vertices, mesh.loops, []
        for idx, poly in enumerate(mesh.polygons):
            sp, nrm = self.specs[pids[idx]], poly.normal
            for li in range(poly.loop_start, poly.loop_start + poly.loop_total):
                colors.extend(shade_corner(verts[loops[li].vertex_index].co, nrm, sp))
        mesh.attributes.remove(pid_attr)
        ca = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        ca.data.foreach_set("color", colors)
        mesh.color_attributes.active_color, mesh.color_attributes.active_color_index = ca, 0
        if hasattr(mesh.color_attributes, "render_color_index"):
            mesh.color_attributes.render_color_index = 0
        mesh.calc_loop_triangles()
        xs, ys, zs = [v.co.x for v in verts], [v.co.y for v in verts], [v.co.z for v in verts]
        return mesh, (len(mesh.loop_triangles), max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs), min(zs), max(zs))


def build_comet(b):
    cy = lambda p, n, c: mix(c, hx("#b8ffff"), max(0.0, n.z * 0.45 - n.y * 0.25) * min(1.0, p.z / 4.2))
    p_hero = b.spec("#0d355c", "#47e3f5", 0.2, 5.7, ao=0.22, glow=0.18, lit=0.18, fn=cy)
    p_sec = b.spec("#104470", "#5af0f8", 0.1, 4.1, ao=0.25, glow=0.15, lit=0.18, fn=cy)
    p_lav = b.spec("#4b307d", "#e3c2ff", 0.0, 2.2, ao=0.24, glow=0.20, lit=0.16)
    p_gold = b.spec("#9c6b17", "#ffe992", 0.0, 1.4, ao=0.18, glow=0.28, lit=0.20)
    p_rock = b.spec("#191e2b", "#404d66", 0.0, 1.1, ao=0.38, lit=0.16)
    b.crystal((0.05, 0.05, 0), (0.20, 0.14, 0.97), 6.18, 0.68, p_hero, sides=6, seed=11, bevel=0.83)
    for i, (base, d, ln, r) in enumerate([((-0.45, -0.18, 0), (-0.42, -0.18, 0.89), 4.45, 0.48),
        ((0.52, -0.22, 0), (0.50, -0.24, 0.83), 3.75, 0.44), ((-0.18, 0.42, 0), (-0.20, 0.45, 0.87), 4.05, 0.45),
        ((0.35, 0.40, 0), (0.48, 0.36, 0.80), 3.10, 0.38), ((-0.82, -0.05, 0), (-0.64, -0.12, 0.76), 2.55, 0.34)]):
        b.crystal(base, d, ln, r, p_sec, sides=6, seed=20 + i, bevel=0.82)
    for i, (base, d, ln, r) in enumerate([((-1.05, -0.58, 0), (-0.58, -0.45, 0.68), 2.05, 0.25),
        ((1.02, -0.62, 0), (0.62, -0.42, 0.66), 1.85, 0.24), ((-0.92, 0.68, 0), (-0.52, 0.52, 0.68), 1.95, 0.23),
        ((0.95, 0.64, 0), (0.56, 0.48, 0.67), 1.65, 0.22), ((0.02, -0.82, 0), (-0.08, -0.62, 0.78), 1.48, 0.21)]):
        b.crystal(base, d, ln, r, p_lav, sides=5, seed=40 + i, bevel=0.80)
    for i in range(7):
        a, r0 = i * TAU / 7.0 + 0.32, 0.72 + (i % 2) * 0.35
        b.crystal((math.cos(a) * r0, math.sin(a) * r0, 0), (math.cos(a) * 0.68, math.sin(a) * 0.68, 0.73),
                  0.78 + (i % 3) * 0.22, 0.13, p_gold, sides=5, seed=70 + i, bevel=0.76)
    rng = random.Random(101)
    for i in range(12):
        a, dist = i * TAU / 12.0 + rng.uniform(-0.10, 0.10), 1.28 + (i % 2) * 0.26
        rx, ry, rz = rng.uniform(0.34, 0.52), rng.uniform(0.28, 0.46), rng.uniform(0.32, 0.62)
        b.boulder((math.cos(a) * dist, math.sin(a) * dist, rz * 0.42), rx, ry, rz, p_rock, 120 + i,
                  rot=(math.sin(a) * 0.22, -math.cos(a) * 0.22, a))


def build_tent(b):
    p_crim, p_dark = b.spec("#8c1b29", "#df3d4e", 0, 2.7, 0.28, 0, 0.15), b.spec("#12090d", "#2c161e", 0, 2.6, 0.45, 0, 0.06)
    p_cream, p_gold = b.spec("#dfd0b4", "#fff7e6", 0, 2.7, 0.22, 0, 0.14), b.spec("#b57816", "#ffe78c", 0, 2.8, 0.14, 0.18, 0.18)
    p_wood, p_rope = b.spec("#4a2b18", "#855233", 0, 3.0, 0.30, 0, 0.14), b.spec("#ab8f66", "#e0cca6", 0, 1.2, 0.24, 0, 0.12)
    p_crate, p_strap = b.spec("#784b29", "#bd8352", 0, 0.9, 0.34, 0, 0.15), b.spec("#3b2416", "#5c3922", 0, 0.9, 0.34, 0, 0.12)
    outer = [(-1.54, 0.0), (-1.18, 0.82), (-0.65, 1.74), (0.0, 2.66), (0.65, 1.74), (1.18, 0.82), (1.54, 0.0)]
    inner = [(1.44, 0.0), (1.09, 0.80), (0.58, 1.68), (0.0, 2.57), (-0.58, 1.68), (-1.09, 0.80), (-1.44, 0.0)]
    prof, side_pids = outer + inner, [p_crim] * 6 + [p_cream] + [p_dark] * 6 + [p_cream]
    rings = [[(x * sg, y, z * (sg if z > 0.2 else 1.0)) for x, z in prof]
             for y, sg in ((-1.34, 1.0), (-0.45, 0.985), (0.55, 0.985), (1.54, 1.0))]
    b.tapered_ring(rings, p_crim, side_pids=side_pids, cap_pids=(p_cream, p_crim), strip_caps=True)
    back = [(-1.46, 0.0), (1.46, 0.0), (1.12, 0.80), (0.60, 1.70), (0.0, 2.60), (-0.60, 1.70), (-1.12, 0.80)]
    b.tapered_ring([[(x, 1.44, z) for x, z in back], [(x, 1.54, z) for x, z in back]], p_crim, cap_pids=(p_dark, p_crim))
    b.box((0, 0.14, 0.025), (2.55, 2.35, 0.05), p_dark)
    for s in (-1, 1):
        b.tapered_ring([[(s * 1.38, -1.36, 0), (s * 1.58, -1.36, 0), (s * 1.56, -1.48, 0), (s * 1.42, -1.46, 0)],
                        [(s * 1.10, -1.34, 0.92), (s * 1.28, -1.34, 0.90), (s * 1.25, -1.44, 0.90), (s * 1.12, -1.42, 0.92)],
                        [(s * 0.64, -1.34, 1.74), (s * 0.72, -1.34, 1.74), (s * 0.70, -1.40, 1.74), (s * 0.65, -1.40, 1.74)]], p_crim)
        b.box((s * 1.53, 0.10, 0.08), (0.09, 2.88, 0.16), p_cream)
        b.tube([(s * 1.52, -1.38, 0.02), (s * 1.16, -1.38, 0.84), (s * 0.64, -1.38, 1.76), (0, -1.38, 2.66)], [0.055] * 4, p_cream, sides=4)
        n_out = Vector((s * 0.92, 0, 0.53)).normalized() * 0.036
        for cy in (-0.76, 0.10, 0.96):
            b.poly_plate([(s * 0.766, cy, 1.538), (s * 0.915, cy - 0.22, 1.28),
                          (s * 1.063, cy, 1.022), (s * 0.915, cy + 0.22, 1.28)], n_out, p_gold)
        for cy in (-0.95, 0.10, 1.15):
            b.tube([(s * 1.24, cy, 0.80), (s * 1.94, cy, 0.18)], [0.016, 0.014], p_rope, sides=4)
            b.tube([(s * 1.90, cy, 0.0), (s * 2.00, cy, 0.28)], [0.032, 0.024], p_wood, sides=5)
        for yp in (-1.42, 1.60):
            b.tube([(s * 1.60, yp, 0.0), (-s * 0.16, yp, 2.92)], [0.065, 0.048], p_wood, sides=6)
    b.box((0, 0.10, 2.67), (0.14, 2.92, 0.08), p_cream)
    b.poly_plate([(0, -1.38, 2.50), (0.18, -1.38, 2.30), (0, -1.38, 2.10), (-0.18, -1.38, 2.30)], (0, -0.04, 0), p_gold)
    b.tube([(0, -1.66, 2.64), (0, 1.76, 2.64)], [0.065, 0.065], p_wood, sides=6)
    b.tube([(0, -1.52, 2.60), (0, -1.52, 3.10)], [0.032, 0.020], p_wood, sides=5)
    b.poly_plate([(0, -1.52, 3.07), (0.28, -1.42, 3.00), (0.58, -1.26, 3.04), (0.42, -1.34, 2.92),
                  (0.58, -1.26, 2.81), (0.28, -1.42, 2.84), (0, -1.52, 2.79)], (0, 0.03, 0), p_crim)
    b.poly_plate([(0.04, -1.50, 2.98), (0.22, -1.44, 2.93), (0.04, -1.50, 2.88)], (0, 0.04, 0), p_gold)
    for c, sz, rz in [((1.44, -1.54, 0.25), (0.52, 0.50, 0.50), 0.18), ((1.38, -1.50, 0.67), (0.36, 0.36, 0.34), -0.26),
                      ((-1.46, -1.50, 0.22), (0.48, 0.44, 0.44), -0.14)]:
        b.box(c, sz, p_crate, rot=(0, 0, rz))
        for dz in (-0.34, 0.34):
            b.box((c[0], c[1], c[2] + sz[2] * dz), (sz[0] * 1.05, sz[1] * 1.05, 0.06), p_strap, rot=(0, 0, rz))


def build_hearth(b):
    bounce = lambda p, n, c: mix(c, hx("#ff7a29"), max(0.0, n.dot(Vector((-p.x, -p.y, 0.15 - p.z)).normalized())) * max(0.0, 1.0 - p.xy.length / 1.05) * 0.62)
    char = lambda p, n, c: mix(hx("#ff5a14"), mix(hx("#171212"), c, min(1.0, max(0.0, (p.xy.length - 0.18) / 0.35))), min(1.0, p.xy.length / 0.24))
    p_stone, p_ash = b.spec("#45434a", "#837e7a", 0, 0.38, 0.38, 0, 0.14, bounce), b.spec("#211b1e", "#3d2620", 0, 0.12, 0.35, 0, 0.08)
    p_ember, p_log = b.spec("#d9320f", "#ffcf42", 0.02, 0.14, 0, 0.95), b.spec("#3d2517", "#613d26", 0, 0.44, 0.30, 0, 0.12, char)
    p_fire, p_spark = b.spec("#e83810", "#fff099", 0.12, 1.08, 0, 1.0), b.spec("#ff8a14", "#fff7bd", 0.85, 1.38, 0, 1.0)
    rng = random.Random(303)
    for i in range(12):
        a, r = i * TAU / 12.0 + rng.uniform(-0.08, 0.08), 0.74 + rng.uniform(-0.03, 0.03)
        rx, ry, rz = rng.uniform(0.19, 0.25), rng.uniform(0.14, 0.18), rng.uniform(0.14, 0.20)
        b.boulder((math.cos(a) * r, math.sin(a) * r, rz * 0.62), rx, ry, rz, p_stone, 320 + i,
                  rot=(rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), a + 1.57))
    b.tube([(0, 0, 0.0), (0, 0, 0.08), (0, 0, 0.11)], [0.66, 0.56, 0.34], p_ash, sides=10)
    b.tube([(0, 0, 0.09), (0, 0, 0.14), (0, 0, 0.16)], [0.36, 0.26, 0.0], p_ember, sides=8, caps=(True, False))
    for i in range(6):
        a = i * TAU / 6.0 + 0.28
        b.tube([(math.cos(a) * 0.58, math.sin(a) * 0.58, 0.07), (math.cos(a) * 0.28, math.sin(a) * 0.28, 0.22),
                (math.cos(a + 0.25) * 0.07, math.sin(a + 0.25) * 0.07, 0.38)], [0.068, 0.062, 0.048], p_log, sides=6)
    for i, (pts, rads) in enumerate([
        ([(0, 0, 0.12), (0.04, -0.03, 0.42), (-0.05, 0.02, 0.76), (0.02, -0.02, 1.12)], [0.22, 0.20, 0.11, 0.0]),
        ([(0.16, -0.10, 0.12), (0.24, -0.15, 0.38), (0.14, -0.08, 0.66), (0.20, -0.10, 0.86)], [0.13, 0.11, 0.06, 0.0]),
        ([(-0.18, -0.08, 0.12), (-0.25, -0.12, 0.36), (-0.15, -0.06, 0.62), (-0.22, -0.08, 0.82)], [0.13, 0.10, 0.06, 0.0]),
        ([(0.06, 0.18, 0.12), (0.10, 0.24, 0.38), (0.04, 0.14, 0.64), (0.08, 0.18, 0.84)], [0.13, 0.10, 0.05, 0.0]),
        ([(-0.12, 0.16, 0.12), (-0.18, 0.22, 0.34), (-0.09, 0.12, 0.56), (-0.14, 0.14, 0.72)], [0.11, 0.09, 0.05, 0.0]),
        ([(0.0, -0.20, 0.12), (0.02, -0.26, 0.30), (-0.02, -0.18, 0.52), (0.01, -0.22, 0.66)], [0.10, 0.08, 0.04, 0.0])]):
        b.tube(pts, rads, p_fire, sides=5, caps=(True, False), phase=i * 0.7, twist=0.8)
    for pt, h in [((0.12, -0.08, 1.14), 0.10), ((-0.10, 0.06, 1.24), 0.09), ((0.02, 0.12, 1.06), 0.08)]:
        b.tube([(pt[0], pt[1], pt[2] - h), pt, (pt[0], pt[1], pt[2] + h)], [0.0, 0.036, 0.0], p_spark, sides=4, caps=(False, False))


def build_memorial(b):
    p_base, p_stone = b.spec("#4c535c", "#8f969e", 0, 0.26, 0.38, 0, 0.14), b.spec("#5d666e", "#c9cfcc", 0.22, 1.35, 0.22, 0, 0.16)
    p_carve, p_sun = b.spec("#353c42", "#525c63", 0.4, 1.05, 0.18, 0, 0.10), b.spec("#c79b3c", "#fae394", 0.72, 1.08, 0.10, 0.15, 0.16)
    p_moss, p_stem = b.spec("#2c5928", "#8bd450", 0, 1.35, 0.28, 0, 0.16), b.spec("#366936", "#6eb056", 0, 0.28, 0.22, 0, 0.12)
    p_flw, p_cent = b.spec("#7852c9", "#f0deff", 0.08, 0.30, 0.06, 0.12, 0.14), b.spec("#f0b830", "#fff099", 0.08, 0.30, 0, 0.25)
    b.box((0, 0, 0.07), (0.86, 0.48, 0.14), p_base, taper=(0.94, 0.92))
    b.box((0, 0, 0.19), (0.72, 0.36, 0.10), p_base, taper=(0.92, 0.90))
    arch = [(-0.31, 0.22), (0.31, 0.22), (0.31, 0.94), (0.28, 1.08), (0.20, 1.21), (0.10, 1.31), (0.0, 1.35),
            (-0.10, 1.31), (-0.20, 1.21), (-0.28, 1.08), (-0.31, 0.94)]
    b.tapered_ring([[(x * sc, y, 0.22 + (z - 0.22) * zsc) for x, z in arch]
                    for y, sc, zsc in ((-0.11, 0.92, 0.985), (-0.09, 1.0, 1.0), (0.09, 1.0, 1.0), (0.11, 0.92, 0.985))], p_stone)
    cz = 0.90
    b.tube([(0, -0.105, cz), (0, -0.120, cz)], [0.165, 0.155], p_carve, sides=12)
    b.tube([(0, -0.118, cz), (0, -0.138, cz)], [0.088, 0.072], p_sun, sides=10)
    for i in range(8):
        a, r_out, da = i * TAU / 8.0, (0.205 if i % 2 == 0 else 0.168), (0.18 if i % 2 == 0 else 0.15)
        b.poly_plate([(math.cos(a - da) * 0.095, -0.112, cz + math.sin(a - da) * 0.095),
                      (math.cos(a + da) * 0.095, -0.112, cz + math.sin(a + da) * 0.095),
                      (math.cos(a) * r_out, -0.112, cz + math.sin(a) * r_out)], (0, -0.018, 0), p_sun)
    for lz, lw in ((0.58, 0.36), (0.48, 0.28), (0.39, 0.20)):
        b.box((0, -0.112, lz), (lw, 0.018, 0.026), p_carve)
    for i, (pos, rx, ry, rz) in enumerate([((-0.18, -0.02, 1.24), 0.14, 0.13, 0.07), ((0.25, 0.01, 0.98), 0.10, 0.12, 0.09),
        ((-0.34, -0.14, 0.16), 0.14, 0.11, 0.07), ((0.35, 0.12, 0.14), 0.15, 0.12, 0.08), ((0.12, -0.18, 0.15), 0.10, 0.08, 0.05)]):
        b.boulder(pos, rx, ry, rz, p_moss, 410 + i, flat_z0=False)
    for i, (fx, fy, fh, lean) in enumerate([(-0.28, -0.28, 0.24, -0.18), (-0.21, -0.33, 0.19, 0.12), (-0.35, -0.24, 0.16, -0.28),
        (0.24, -0.29, 0.25, 0.18), (0.32, -0.26, 0.19, 0.26), (0.18, -0.34, 0.16, -0.10), (-0.04, -0.31, 0.17, 0.05), (0.05, -0.33, 0.21, -0.08)]):
        tip = (fx + lean * 0.25, fy - 0.03, fh)
        b.tube([(fx, fy, 0.0), (fx + lean * 0.1, fy - 0.01, fh * 0.55), tip], [0.012, 0.009, 0.006], p_stem, sides=4)
        for s in (-1, 1):
            b.poly_plate([(fx, fy, 0.02), (fx + s * 0.05, fy - 0.02, 0.07), (fx + s * 0.02, fy - 0.01, 0.09)], (0, 0.012, 0), p_stem)
        b.tube([(tip[0], tip[1], tip[2] - 0.01), (tip[0], tip[1], tip[2] + 0.022)], [0.018, 0.014], p_cent, sides=5)
        for p in range(5):
            ca, sa = math.cos(p * TAU / 5.0 + i * 0.4), math.sin(p * TAU / 5.0 + i * 0.4)
            b.poly_plate([(tip[0] + ca * 0.01, tip[1] + sa * 0.01, tip[2]),
                          (tip[0] + ca * 0.046 - sa * 0.016, tip[1] + sa * 0.046 + ca * 0.016, tip[2] + 0.012),
                          (tip[0] + ca * 0.058, tip[1] + sa * 0.058, tip[2] + 0.006),
                          (tip[0] + ca * 0.046 + sa * 0.016, tip[1] + sa * 0.046 - ca * 0.016, tip[2] + 0.012)], (0, 0, 0.012), p_flw)
    for i, (px, py, r) in enumerate([(-0.42, -0.18, 0.07), (0.41, -0.22, 0.08)]):
        b.boulder((px, py, r * 0.55), r, r * 0.8, r * 0.6, p_base, 450 + i, rings=1, sides=5)


def build_overlook(b):
    p_stone, p_wood = b.spec("#535863", "#989da6", 0, 0.25, 0.38, 0, 0.14), b.spec("#4a2b1a", "#8f5a38", 0.2, 3.8, 0.28, 0, 0.15)
    p_trim, p_under = b.spec("#633b22", "#a86f44", 2.5, 4.4, 0.18, 0, 0.16), b.spec("#102c36", "#234a54", 2.5, 4.0, 0.22, 0, 0.08)
    p_ta, p_tb = b.spec("#165963", "#46c7cc", 2.6, 4.3, 0.12, 0, 0.18), b.spec("#1f747d", "#5ce0e0", 2.6, 4.3, 0.12, 0, 0.18)
    p_gold, p_iron, p_glow = b.spec("#b87c16", "#fff0a0", 2.5, 4.8, 0.08, 0.24, 0.20), b.spec("#262129", "#4f4654", 2.0, 2.8, 0.15, 0, 0.12), b.spec("#ff9421", "#fff7c2", 2.08, 2.38, 0, 1.0)
    pag = lambda hx_, hy_, z, lf=0.0: [(-hx_, -hy_, z + lf), (0, -hy_ * 0.97, z), (hx_, -hy_, z + lf), (hx_ * 0.97, 0, z),
                                       (hx_, hy_, z + lf), (0, hy_ * 0.97, z), (-hx_, hy_, z + lf), (-hx_ * 0.97, 0, z)]
    px, py = 1.92, 1.24  # 4 carved posts on stone pads (NO floor!)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y, lx, ly = sx * px, sy * py, sx * 2.24, sy * 1.48
            b.tube([(x, y, 0.0), (x, y, 0.14), (x, y, 0.22)], [0.23, 0.21, 0.17], p_stone, sides=8)
            b.tube([(x, y, z) for z in (0.20, 0.42, 0.56, 1.45, 1.56, 2.48, 2.64, 2.78)],
                   [0.15, 0.13, 0.16, 0.12, 0.145, 0.12, 0.165, 0.18], p_wood, sides=8)
            b.tube([(x, y, 2.52), (x, y, 2.60)], [0.165, 0.165], p_gold, sides=8)
            b.tube([(x, y, 2.04), (x - sx * 0.26, y, 2.48), (x - sx * 0.64, y, 2.68)], [0.058, 0.055, 0.058], p_wood, sides=5)
            b.tube([(x, y, 2.04), (x, y - sy * 0.24, 2.48), (x, y - sy * 0.56, 2.68)], [0.058, 0.055, 0.058], p_wood, sides=5)
            b.box((sx * 2.65, sy * 1.90, 2.82), (0.14, 0.14, 0.10), p_gold, rot=(0, 0, 0.78))
            b.tube([(lx, ly, 2.74), (lx, ly, 2.48)], [0.014, 0.014], p_iron, sides=4)
            b.tube([(lx, ly, 2.48), (lx, ly, 2.40), (lx, ly, 2.38)], [0.03, 0.14, 0.15], p_iron, sides=6)
            b.tube([(lx, ly, 2.38), (lx, ly, 2.25), (lx, ly, 2.12)], [0.105, 0.12, 0.085], p_glow, sides=6)
            b.tube([(lx, ly, 2.12), (lx, ly, 2.06), (lx, ly, 1.99)], [0.10, 0.06, 0.0], p_iron, sides=6, caps=(True, False))
    for sy in (-1, 1):
        b.box((0, sy * py, 2.76), (px * 2.0 + 0.52, 0.20, 0.20), p_wood)
    for sx in (-1, 1):
        b.box((sx * px, 0, 2.76), (0.20, py * 2.0 + 0.44, 0.20), p_wood)
        b.crystal((sx * 0.64, 0, 4.32), (sx * 0.55, 0, 0.84), 0.22, 0.06, p_gold, sides=4, seed=500 + sx)
    low = [(2.75, 2.00, 2.64, 0.14), (2.72, 1.98, 2.72, 0.14), (2.36, 1.68, 2.94, 0.08), (1.94, 1.36, 3.20, 0.04),
           (1.54, 1.06, 3.44, 0.02), (1.22, 0.82, 3.56, 0.0), (1.20, 0.80, 3.44, 0.0), (1.98, 1.38, 2.92, 0.03), (2.68, 1.94, 2.58, 0.12)]
    b.tapered_ring([pag(*s) for s in low], [p_trim, p_ta, p_tb, p_ta, p_tb, p_trim, p_under, p_under, p_trim], closed_u=True)
    b.box((0, 0, 3.63), (2.22, 1.46, 0.24), p_wood)
    b.box((0, 0, 3.63), (2.28, 1.52, 0.06), p_gold)
    up = [(1.66, 1.14, 3.70, 0.09), (1.64, 1.12, 3.76, 0.09), (1.28, 0.82, 3.96, 0.04), (0.92, 0.48, 4.16, 0.01),
          (0.58, 0.12, 4.30, 0.0), (0.56, 0.10, 4.20, 0.0), (1.58, 1.08, 3.66, 0.08)]
    b.tapered_ring([pag(*s) for s in up], [p_trim, p_tb, p_ta, p_tb, p_trim, p_under, p_trim], closed_u=True)
    b.box((0, 0, 4.33), (1.32, 0.16, 0.12), p_trim)
    b.tube([(0, 0, z) for z in (4.34, 4.42, 4.50, 4.58, 4.63, 4.80)],
           [0.14, 0.07, 0.125, 0.06, 0.085, 0.0], p_gold, sides=8, caps=(True, False))


def make_white_material(name):
    mat = bpy.data.materials.new(name=name)
    if not mat.node_tree:
        mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        nt.nodes.clear()
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        nt.links.new(bsdf.outputs["BSDF"], nt.nodes.new("ShaderNodeOutputMaterial").inputs["Surface"])
    bsdf.inputs["Base Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    bsdf.inputs["Metallic"].default_value, bsdf.inputs["Roughness"].default_value = 0.0, 0.72
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.35
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Color"
    nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def export_asset(name, build_fn):
    b = Builder()
    build_fn(b)
    mat = make_white_material(f"R1_{name}_White")
    mesh, stats = b.to_mesh(f"R1_{name}", mat)
    obj = bpy.data.objects.new(f"R1_{name}", mesh)
    bpy.context.scene.collection.objects.link(obj)
    try:
        for o in list(bpy.context.selected_objects):
            o.select_set(False)
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        out_path = OUT_DIR / f"{name}.glb"
        props = bpy.ops.export_scene.gltf.get_rna_type().properties
        kw = dict(filepath=str(out_path), export_format="GLB", use_selection=True,
                  export_apply=True, export_yup=True, export_materials="EXPORT", export_normals=True)
        kw["export_vertex_color" if "export_vertex_color" in props else "export_colors"] = "ACTIVE" if "export_vertex_color" in props else True
        bpy.ops.export_scene.gltf(**kw)
        tris, w, d, h, z0, z1 = stats
        assert tris < 2500, f"{name} exceeded 2500 tris ({tris})"
        print(f"[R1] {out_path.name}: {tris} tris | {w:.2f}x{d:.2f}x{h:.2f}m | z=[{z0:.2f},{z1:.2f}]")
    finally:
        bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.meshes.remove(mesh, do_unlink=True)
        bpy.data.materials.remove(mat, do_unlink=True)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    vl = bpy.context.view_layer
    prev_active, prev_sel = vl.objects.active, list(bpy.context.selected_objects)
    prev_mode = prev_active.mode if prev_active else "OBJECT"
    if prev_mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    try:
        for name, fn in (("comet", build_comet), ("tent", build_tent), ("hearth", build_hearth),
                         ("memorial", build_memorial), ("overlook", build_overlook)):
            export_asset(name, fn)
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


if globals().get("__name__") != "build_r1_landmarks":
    main()
