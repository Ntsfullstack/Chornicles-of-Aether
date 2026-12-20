"""Sculpted Stylized 3D VFX Meshes for Mage: Quả Cầu Lửa (fire_bolt) & Vòng Băng (frost_ring).

Run:
  blender -b --factory-startup --python tools/blender/build_mage_vfx.py -- assets/vfx/custom

Exports 6 clean single-surface vertex-colored + UV-mapped GLBs (Godot -Z forward, Y up):
  Fireball (Quả Cầu Lửa):
    - fireball_core.glb       (faceted molten magma core with glowing fissures)
    - fireball_flames.glb     (6 helical twisting flame ribbons + curled comet tail along +Z)
    - fireball_burst.glb      (12 radial stylized flame-crown petals for impact blast)
  Frost Ring (Vòng Băng):
    - frost_ring_crown.glb    (360° glacial ice-spike crown ring, normalized radius 1.0)
    - frost_ring_sigil.glb    (3D sculpted 6-pointed snowflake rune lattice, radius 1.0)
    - frost_shard_cluster.glb (faceted crystalline ice shard cluster for orbiting/burst)
"""
import math
import os
import random
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Matrix, Vector

argv = sys.argv
out_dir = Path(argv[argv.index("--") + 1] if "--" in argv and len(argv) > argv.index("--") + 1 else "assets/vfx/custom").resolve()
out_dir.mkdir(parents=True, exist_ok=True)
audit_dir = Path("C:/tmp/art-audit/vfx_mage")
audit_dir.mkdir(parents=True, exist_ok=True)


def srgb(hex_str):
    h = hex_str.lstrip("#")
    vals = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in vals)


def lerp3(a, b, t):
    t = max(0.0, min(1.0, t))
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name):
    mat = bpy.data.materials.new(name)
    if mat.node_tree is None:
        mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.4
    return mat


def finalize_and_export(bm, name, mat_name, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if "Col" in me.color_attributes:
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.find("Col")
    me.materials.append(make_mat(mat_name))
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    out_path = str(out_dir / f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_normals=True,
        export_texcoords=True,
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_materials="EXPORT",
    )
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    print(f"[VFX] {name:24s} | tris={tris:4d} verts={len(me.vertices):4d} -> {out_path}")
    return obj


def add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True):
    """Add a lofted strip/tube with explicit per-ring vertex colors and UVs."""
    n_u = len(rings_pts[0])
    ring_verts = []
    for pts in rings_pts:
        ring_verts.append([bm.verts.new(p) for p in pts])
    bm.verts.ensure_lookup_table()
    for r in range(len(ring_verts) - 1):
        v0 = rings_vs[r]
        v1 = rings_vs[r + 1]
        c0 = rings_cols[r]
        c1 = rings_cols[r + 1]
        u_count = n_u if closed_u else n_u - 1
        for i in range(u_count):
            j = (i + 1) % n_u
            u0 = i / max(1, u_count)
            u1 = (i + 1) / max(1, u_count)
            verts = (ring_verts[r][i], ring_verts[r][j], ring_verts[r + 1][j], ring_verts[r + 1][i])
            try:
                f = bm.faces.new(verts)
            except ValueError:
                continue
            loop_data = [(c0, (u0, v0)), (c0, (u1, v0)), (c1, (u1, v1)), (c1, (u0, v1))]
            for loop, (col, uv) in zip(f.loops, loop_data):
                loop[col_layer] = (*col, 1.0)
                loop[uv_layer].uv = uv


# ==============================================================================
# 1. FIREBALL CORE — Sculpted Volcanic Magma Sphere (radius ~1.0)
# ==============================================================================
def build_fireball_core():
    reset_scene()
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")
    hot_white = srgb("#FFFBE0")
    hot_gold = srgb("#FFD24C")
    hot_orange = srgb("#FF6A1A")
    # Displace vertices into jagged roaring magma ridges
    for v in bm.verts:
        p = v.co
        n1 = math.sin(p.x * 5.2 + p.y * 3.7) * math.cos(p.z * 4.9 - p.x * 2.8)
        n2 = math.sin(p.y * 8.1 - p.z * 6.3) * 0.5
        ridge = (n1 + n2) * 0.14
        # Slightly elongated forward (-Y in Blender = +Z in Godot, wait: glTF maps Blender -Y -> Godot +Z, Blender +Y -> Godot -Z!)
        # Keep core spherical with fiery lumps
        v.co = p * (1.0 + ridge)
    for f in bm.faces:
        for loop in f.loops:
            p = loop.vert.co
            r = p.length
            t = max(0.0, min(1.0, (r - 0.85) / 0.34))
            # Crevices = blazing white-gold plasma, raised ridges = fiery orange-gold
            c = lerp3(hot_white, lerp3(hot_gold, hot_orange, t), t)
            loop[col_layer] = (*c, 1.0)
            u = 0.5 + math.atan2(p.y, p.x) / math.tau
            v_uv = 0.5 + math.asin(max(-1.0, min(1.0, p.z / max(0.001, r)))) / math.pi
            loop[uv_layer].uv = (u, v_uv)
    finalize_and_export(bm, "fireball_core", "FireballCore", smooth=True)


# ==============================================================================
# 2. FIREBALL FLAMES — 6 Helical Twisting Flame Ribbons & Tapered Comet Tail
# Note: glTF exports Blender (X, Y, Z) -> Godot (X, Z, -Y).
# So Godot forward (-Z) = Blender (+Y), and Godot trailing tail (+Z) = Blender (-Y)!
# ==============================================================================
def build_fireball_flames():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_head = srgb("#FFF8B8")
    c_mid = srgb("#FF8A1F")
    c_tail = srgb("#C82008")

    # 6 sculpted helical flame tongues wrapping the orb and sweeping into a fiery comet tail along Blender -Y (= Godot +Z)
    num_tongues = 6
    segs = 11
    for k in range(num_tongues):
        base_ang = math.tau * k / num_tongues
        tail_len = 3.15 if k % 2 == 0 else 2.45
        twist_total = 1.45 if k % 2 == 0 else -1.25
        rings_pts = []
        rings_cols = []
        rings_vs = []
        for s in range(segs):
            u = s / (segs - 1)  # 0 = nose (+Y), 1 = trailing flame tip (-Y)
            # Spine runs from front of orb (+0.85 Y) back to tail tip (-tail_len Y)
            y = 0.88 - u * (0.88 + tail_len)
            # Radial envelope: hugs orb near u=0.18, flares slightly at u=0.35, tapers smoothly to flame tip
            env = math.sin(min(1.0, u * 1.35) * math.pi * 0.5) * (1.0 - u) ** 0.72
            r_center = 0.25 + 1.18 * env + 0.14 * math.sin(u * 9.0 + k)
            ang = base_ang + twist_total * (u ** 1.15)
            # Ribbon width & thickness taper to a sharp licking flame tip
            half_w = (0.42 if k % 2 == 0 else 0.34) * math.sin(max(0.05, min(0.98, u)) * math.pi) ** 0.65
            thick = 0.11 * (1.0 - u * 0.85)
            rad_dir = Vector((math.cos(ang), 0.0, math.sin(ang)))
            tan_dir = Vector((-math.sin(ang), 0.0, math.cos(ang)))
            center = rad_dir * r_center + Vector((0.0, y, 0.0))
            # 4-point diamond cross-section for volumetric stylized flame ribbon (readable from EVERY camera angle!)
            ring = [
                center + tan_dir * half_w,
                center + rad_dir * thick,
                center - tan_dir * half_w,
                center - rad_dir * (thick * 0.6),
            ]
            rings_pts.append(ring)
            c = lerp3(c_head, c_mid, min(1.0, u * 1.6)) if u < 0.55 else lerp3(c_mid, c_tail, (u - 0.55) / 0.45)
            rings_cols.append(c)
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Add 3 inner flame crown petals right around the blazing equator for rich silhouette
    for k in range(3):
        a0 = math.tau * k / 3.0 + 0.5
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(7):
            u = s / 6.0
            y = 0.65 - u * 2.1
            ang = a0 + u * 2.2
            r_c = 1.05 * (1.0 - 0.42 * u)
            hw = 0.32 * math.sin(max(0.05, min(0.98, u)) * math.pi)
            rd = Vector((math.cos(ang), 0.0, math.sin(ang)))
            td = Vector((-math.sin(ang), 0.0, math.cos(ang)))
            ctr = rd * r_c + Vector((0.0, y, 0.0))
            rings_pts.append([ctr + td * hw, ctr + rd * 0.09, ctr - td * hw, ctr - rd * 0.05])
            rings_cols.append(lerp3(c_head, c_mid, u))
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    finalize_and_export(bm, "fireball_flames", "FireballFlames", smooth=True)


# ==============================================================================
# 3. FIREBALL BURST — Sculpted 3-Tier 360° Stylized Fireball Detonation
# ==============================================================================
def build_fireball_burst():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_core = srgb("#FFF8B8")
    c_mid = srgb("#FF6A10")
    c_tip = srgb("#B81404")

    # Tier 1: 12 low outward-sweeping radial flame tongues (22°–30° elevation so FRONT + BACK petals read 360°!)
    for k in range(12):
        ang = math.tau * k / 12.0
        reach = 1.72 if k % 2 == 0 else 1.42
        tall = 0.68 if k % 2 == 0 else 0.50
        lean = 0.24 if k % 2 == 0 else -0.20
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(7):
            u = s / 6.0
            rad = 0.24 + reach * (u ** 0.78)
            z = 0.08 + tall * math.sin(u * math.pi * 0.68)
            curl_ang = ang + lean * u
            rd_u = Vector((math.cos(curl_ang), math.sin(curl_ang), 0.0))
            td_u = Vector((-math.sin(curl_ang), math.cos(curl_ang), 0.0))
            hw = (0.34 if k % 2 == 0 else 0.26) * math.sin(max(0.06, min(0.98, u)) * math.pi) ** 0.65
            th = 0.11 * (1.0 - u * 0.85)
            ctr = rd_u * rad + Vector((0.0, 0.0, z))
            rings_pts.append([
                ctr + td_u * hw,
                ctr + Vector((0, 0, th)),
                ctr - td_u * hw,
                ctr - Vector((0, 0, th * 0.6)),
            ])
            c = lerp3(c_core, c_mid, min(1.0, u * 1.5)) if u < 0.52 else lerp3(c_mid, c_tip, (u - 0.52) / 0.48)
            rings_cols.append(c)
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Tier 2: 8 steep roaring upward flame plumes spiraling skyward (70°+ elevation)
    for k in range(8):
        ang = math.tau * k / 8.0 + 0.22
        tall = 1.65 if k % 2 == 0 else 1.32
        reach = 0.72 if k % 2 == 0 else 0.56
        twist = 0.52 if k % 2 == 0 else -0.45
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(7):
            u = s / 6.0
            rad = 0.16 + reach * math.sin(u * math.pi * 0.65)
            z = 0.10 + tall * (u ** 0.92)
            ca = ang + twist * u
            rd_u = Vector((math.cos(ca), math.sin(ca), 0.0))
            td_u = Vector((-math.sin(ca), math.cos(ca), 0.0))
            hw = (0.32 if k % 2 == 0 else 0.25) * math.sin(max(0.06, min(0.98, u)) * math.pi) ** 0.65
            th = 0.10 * (1.0 - u * 0.85)
            ctr = rd_u * rad + Vector((0.0, 0.0, z))
            rings_pts.append([
                ctr + td_u * hw,
                ctr + rd_u * th,
                ctr - td_u * hw,
                ctr - rd_u * (th * 0.6),
            ])
            c = lerp3(c_core, c_mid, min(1.0, u * 1.45)) if u < 0.5 else lerp3(c_mid, c_tip, (u - 0.5) / 0.5)
            rings_cols.append(c)
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Tier 3: Central billowing plasma explosion core dome (fills center so it never looks hollow!)
    ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.62)
    core_verts = set(ret["verts"])
    for v in core_verts:
        p = v.co.normalized()
        bump = 0.16 * math.sin(p.x * 5.0 + p.z * 4.0) * math.cos(p.y * 5.0)
        v.co = Vector((v.co.x * (1.05 + bump), v.co.y * (1.05 + bump), max(0.04, (v.co.z + 0.45) * (0.95 + bump))))
    for f in bm.faces:
        if all(v in core_verts for v in f.verts):
            for loop in f.loops:
                z_norm = max(0.0, min(1.0, loop.vert.co.z / 1.05))
                c = lerp3(c_core, c_mid, z_norm * 0.65)
                loop[col_layer] = (*c, 1.0)
                loop[uv_layer].uv = (0.5, z_norm * 0.42)

    finalize_and_export(bm, "fireball_burst", "FireballBurst", smooth=True)


# ==============================================================================
# HELPER: Faceted Glacial Ice Crystal Spire (for Frost Ring meshes)
# ==============================================================================
def add_ice_crystal(bm, col_layer, uv_layer, base, tip, r_base, sides=5, twist=0.14):
    c_bot = srgb("#1D62AD")
    c_mid = srgb("#5FD8FF")
    c_top = srgb("#F0FDFF")
    v0, v1 = Vector(base), Vector(tip)
    axis = v1 - v0
    length = axis.length
    if length < 0.02:
        return
    u_dir = axis.normalized()
    ref = Vector((1, 0, 0)) if abs(u_dir.x) < 0.8 else Vector((0, 1, 0))
    t1 = u_dir.cross(ref).normalized()
    t2 = u_dir.cross(t1).normalized()
    specs = [
        (0.0, r_base * 0.90, c_bot),
        (0.28, r_base * 1.05, c_bot),
        (0.72, r_base * 0.66, c_mid),
        (1.0, 0.012, c_top),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    for frac, rad, c in specs:
        ctr = v0 + u_dir * (length * frac)
        pts = []
        for i in range(sides):
            a = math.tau * i / sides + twist * frac
            # Asymmetric crystalline bevels
            asym = 1.0 + 0.16 * math.sin(i * 2.1 + 0.7)
            pts.append(ctr + (t1 * math.cos(a) + t2 * math.sin(a)) * (rad * asym))
        rings_pts.append(pts)
        rings_cols.append(c)
        rings_vs.append(frac)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)


# ==============================================================================
# 4. FROST RING CROWN — 360° Sculpted Glacial Ice-Spike Ring (normalized radius 1.0)
# ==============================================================================
def build_frost_ring_crown():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")
    rng = random.Random(2026)

    c_deep = srgb("#206BB8")
    c_cyan = srgb("#7CE8FF")
    c_white = srgb("#EFFDFF")

    # Sculpted jagged crystalline ice rim connecting the ring at radius ~0.88..1.02
    n_rim = 36
    rim_specs = [
        (0.74, 0.01, c_deep),
        (0.86, 0.14, c_cyan),
        (0.95, 0.09, c_white),
        (1.06, 0.01, c_deep),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (rad, z_base, col) in enumerate(rim_specs):
        pts = []
        for i in range(n_rim):
            a = math.tau * i / n_rim
            jag = 1.0 + 0.06 * math.sin(a * 12.0) + 0.035 * math.cos(a * 6.0)
            z_jag = z_base * (1.0 + 0.35 * abs(math.sin(a * 6.0)))
            pts.append(Vector((math.cos(a) * rad * jag, math.sin(a) * rad * jag, z_jag)))
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # 12 Hero multi-crystal glacial spire clusters sweeping dramatically outward!
    for k in range(12):
        ang = math.tau * k / 12.0
        is_major = (k % 2 == 0)
        rd = Vector((math.cos(ang), math.sin(ang), 0.0))
        td = Vector((-math.sin(ang), math.cos(ang), 0.0))
        base_r = 0.87 if is_major else 0.91
        base = rd * base_r + Vector((0.0, 0.0, -0.04))
        # Tall primary glacial crystal blade leaning outward
        h_main = (0.58 if is_major else 0.42) + rng.uniform(-0.04, 0.05)
        out_lean = 0.24 if is_major else 0.18
        tip = base + rd * out_lean + td * rng.uniform(-0.04, 0.04) + Vector((0.0, 0.0, h_main))
        add_ice_crystal(bm, col_layer, uv_layer, base, tip, 0.095 if is_major else 0.072, sides=5, twist=0.22)
        # 2 flanking secondary shards per cluster for rich natural crystalline silhouette
        for side in (-1.0, 1.0):
            s_base = base + td * (side * 0.085) + rd * 0.02
            s_h = h_main * rng.uniform(0.48, 0.68)
            s_tip = s_base + rd * (out_lean * 0.85) + td * (side * 0.12) + Vector((0.0, 0.0, s_h))
            add_ice_crystal(bm, col_layer, uv_layer, s_base, s_tip, 0.056 if is_major else 0.044, sides=4, twist=-0.18 * side)
        # Inner frost tooth leaning slightly inward for layered depth
        if is_major:
            in_base = rd * 0.78 + Vector((0.0, 0.0, -0.02))
            in_tip = in_base - rd * 0.08 + Vector((0.0, 0.0, 0.24))
            add_ice_crystal(bm, col_layer, uv_layer, in_base, in_tip, 0.048, sides=4, twist=0.1)

    finalize_and_export(bm, "frost_ring_crown", "FrostRingCrown", smooth=False)


# ==============================================================================
# 5. FROST RING SIGIL — 3D Sculpted 6-Pointed Snowflake Rune Lattice (radius 1.0)
# ==============================================================================
def build_frost_ring_sigil():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_deep = srgb("#3BA8F0")
    c_mid = srgb("#9EEFFF")
    c_bright = srgb("#F5FEFF")

    def add_crystal_bar(p0, p1, half_w, h_z, c0, c1):
        v0, v1 = Vector((p0[0], p0[1], 0.02)), Vector((p1[0], p1[1], 0.02))
        d = v1 - v0
        if d.length < 0.01:
            return
        side = Vector((-d.y, d.x, 0.0)).normalized() * half_w
        # Raised ridged bar (4-point arch profile so it catches specular/rim light from top-down camera!)
        rings_pts = [
            [v0 + side, v0 + Vector((0, 0, h_z)), v0 - side],
            [v1 + side, v1 + Vector((0, 0, h_z * 0.85)), v1 - side],
        ]
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, [c0, c1], [0.0, 1.0], closed_u=False)

    # Inner & outer hexagonal rune rings
    for ring_r, hw, hz, col in [(0.34, 0.032, 0.055, c_bright), (0.68, 0.026, 0.045, c_mid), (0.94, 0.038, 0.062, c_deep)]:
        n_seg = 12 if ring_r > 0.5 else 6
        for i in range(n_seg):
            a0 = math.tau * i / n_seg
            a1 = math.tau * (i + 1) / n_seg
            add_crystal_bar((math.cos(a0) * ring_r, math.sin(a0) * ring_r),
                            (math.cos(a1) * ring_r, math.sin(a1) * ring_r), hw, hz, col, c_bright if i % 2 == 0 else col)

    # 6 primary snowflake arms + V-branches + outer crystal diamond tips
    for k in range(6):
        ang = math.tau * k / 6.0
        ca, sa = math.cos(ang), math.sin(ang)
        add_crystal_bar((0.0, 0.0), (ca * 0.96, sa * 0.96), 0.034, 0.068, c_bright, c_mid)
        # Two V-chevron branch pairs along each arm
        for frac, blen in [(0.48, 0.22), (0.74, 0.18)]:
            orig = (ca * frac, sa * frac)
            for sgn in (-1.0, 1.0):
                ba = ang + sgn * 0.82
                end = (orig[0] + math.cos(ba) * blen, orig[1] + math.sin(ba) * blen)
                add_crystal_bar(orig, end, 0.022, 0.048, c_mid, c_bright)
        # Small crystal gem right at the 6 outer snowflake points
        tip_base = Vector((ca * 0.94, sa * 0.94, 0.0))
        add_ice_crystal(bm, col_layer, uv_layer, tip_base, tip_base + Vector((ca * 0.05, sa * 0.05, 0.18)), 0.042, sides=4)

    # Central 6-facet frost star core
    add_ice_crystal(bm, col_layer, uv_layer, Vector((0, 0, 0.0)), Vector((0, 0, 0.16)), 0.12, sides=6)

    finalize_and_export(bm, "frost_ring_sigil", "FrostRingSigil", smooth=False)


# ==============================================================================
# 6. FROST SHARD CLUSTER — Orbiting / Bursting Faceted Ice Shards
# ==============================================================================
def build_frost_shard_cluster():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    # Central double-ended crystalline diamond shard + 2 mini companion shards
    add_ice_crystal(bm, col_layer, uv_layer, Vector((0, 0, 0.0)), Vector((0.04, 0.02, 0.85)), 0.16, sides=5, twist=0.2)
    add_ice_crystal(bm, col_layer, uv_layer, Vector((0, 0, 0.02)), Vector((-0.02, -0.02, -0.35)), 0.14, sides=5, twist=-0.15)
    add_ice_crystal(bm, col_layer, uv_layer, Vector((0.18, 0.08, 0.05)), Vector((0.36, 0.18, 0.52)), 0.085, sides=4, twist=0.18)
    add_ice_crystal(bm, col_layer, uv_layer, Vector((-0.16, -0.10, 0.10)), Vector((-0.34, -0.20, 0.48)), 0.075, sides=4, twist=-0.18)

    finalize_and_export(bm, "frost_shard_cluster", "FrostShardCluster", smooth=False)


def render_preview_plate():
    reset_scene()
    layout = [
        ("fireball_core", (-3.2, 0.0, 1.3), 1.0),
        ("fireball_flames", (0.2, 0.0, 1.3), 0.72),
        ("fireball_burst", (4.0, 0.0, 0.2), 1.0),
        ("frost_ring_crown", (-2.6, -4.4, 0.0), 1.8),
        ("frost_ring_sigil", (1.8, -4.4, 0.0), 1.8),
        ("frost_shard_cluster", (4.6, -4.4, 0.5), 1.4),
    ]
    for name, loc, sc in layout:
        bpy.ops.import_scene.gltf(filepath=str(out_dir / f"{name}.glb"))
        for o in bpy.context.selected_objects:
            if o.type == "MESH":
                o.location = Vector(loc)
                o.scale = Vector((sc, sc, sc))
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.display.shading.show_shadows = True
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 1000
    if sc.world is None:
        sc.world = bpy.data.worlds.new("W")
    sc.world.use_nodes = False
    sc.world.color = (0.12, 0.15, 0.22)
    eye = Vector((0.8, -11.5, 9.5))
    bpy.ops.object.camera_add(location=eye)
    cam = bpy.context.active_object
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 12.2
    cam.rotation_euler = (Vector((0.6, -2.0, 0.6)) - eye).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = str(audit_dir / "vfx_mage_plate.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build_fireball_core()
    build_fireball_flames()
    build_fireball_burst()
    build_frost_ring_crown()
    build_frost_ring_sigil()
    build_frost_shard_cluster()
    render_preview_plate()
