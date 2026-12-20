"""
Chronicles of Aether — Stylized 3D Mage VFX Batch 2 (Blender 5.3 CLI)
Builds & exports 7 clean, single-surface, UV-mapped, active vertex-colored GLB VFX meshes:
  1. aether_sigil_ring.glb      — 3D celestial arcane astrolabe focusing gate (faces Godot -Z)
  2. aether_beam_helix.glb      — 3 spiraling plasma ribbons + prism beam core (Godot 0 -> -Z length 1.0)
  3. meteor_boulder.glb         — craggy obsidian volcanic meteor with glowing magma crevices
  4. meteor_crater.glb          — 360° jagged upturned basalt impact crater + glowing lava fissures (r=1.0)
  5. ice_lance.glb              — razor-faceted crystalline glacial spear with swept crystal wings (Godot -Z)
  6. firewall_flame_pillar.glb  — 3 intertwined roaring volumetric 3D flame tongues (height 1.0, Godot +Y)
  7. arcane_crystal_bolt.glb    — faceted arcane diamond prism + twin runic crescent blades (Godot -Z)
"""

import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Matrix

PROJECT_ROOT = r"C:\Users\hotbo\.gemini\antigravity\scratch\Chornicles-of-Aether"
OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "vfx", "custom")
PREVIEW_DIR = r"C:\tmp\art-audit\vfx_mage2"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)


def srgb(hex_str):
    h = hex_str.lstrip("#")
    r, g, b = int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0
    return (r ** 2.2, g ** 2.2, b ** 2.2)


def lerp3(a, b, t):
    t = max(0.0, min(1.0, t))
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_vertex_color_material(name):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    bsdf.inputs["Roughness"].default_value = 0.35
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def finalize_and_export(bm, name, mat_name, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()

    if "Col" in me.color_attributes:
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.find("Col")

    if smooth:
        me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    else:
        me.polygons.foreach_set("use_smooth", [False] * len(me.polygons))

    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(make_vertex_color_material(mat_name))

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

    out_path = os.path.join(OUT_DIR, f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_texcoords=True,
        export_normals=True,
        export_vertex_color="ACTIVE",
        export_materials="EXPORT",
    )
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    print(f"[VFX2] {name:24s} | tris={tris:4d} verts={len(me.vertices):4d} -> {out_path}")
    return out_path


def add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True):
    """Connect ring vertex loops with clean quad faces, UVs, and vertex colors."""
    ring_verts = []
    for pts in rings_pts:
        ring_verts.append([bm.verts.new(p) for p in pts])
    n_rings = len(ring_verts)
    n_u = len(ring_verts[0])
    u_count = n_u if closed_u else (n_u - 1)
    for r in range(n_rings - 1):
        v0, v1 = rings_vs[r], rings_vs[r + 1]
        c0, c1 = rings_cols[r], rings_cols[r + 1]
        for i in range(u_count):
            j = (i + 1) % n_u
            u0 = i / max(1, u_count)
            u1 = (i + 1) / max(1, u_count)
            verts = (ring_verts[r][i], ring_verts[r][j], ring_verts[r + 1][j], ring_verts[r + 1][i])
            try:
                f = bm.faces.new(verts)
            except ValueError:
                continue
            uvs = ((u0, v0), (u1, v0), (u1, v1), (u0, v1))
            cols = (c0, c0, c1, c1)
            for loop, uv, col in zip(f.loops, uvs, cols):
                loop[uv_layer].uv = uv
                loop[col_layer] = (*col, 1.0)


def add_crystal_prism(bm, col_layer, uv_layer, p0, p1, r_base, r_mid, sides=5, c0=None, c1=None, c2=None, twist=0.0):
    v0, v1 = Vector(p0), Vector(p1)
    axis = v1 - v0
    L = axis.length
    if L < 0.005:
        return
    u_dir = axis.normalized()
    ref = Vector((1, 0, 0)) if abs(u_dir.x) < 0.8 else Vector((0, 1, 0))
    t1 = u_dir.cross(ref).normalized()
    t2 = u_dir.cross(t1).normalized()
    specs = [(0.0, r_base, c0), (0.35, r_mid, c1), (1.0, 0.008, c2)]
    rings_pts, rings_cols, rings_vs = [], [], []
    for frac, rad, col in specs:
        ctr = v0 + u_dir * (L * frac)
        pts = []
        for i in range(sides):
            a = math.tau * i / sides + twist * frac
            pts.append(ctr + (t1 * math.cos(a) + t2 * math.sin(a)) * rad)
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(frac)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)


# ==============================================================================
# 1. AETHER SIGIL RING — 3D Celestial Arcane Astrolabe Gate (Blender XZ -> faces Godot -Z)
# ==============================================================================
def build_aether_sigil_ring():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFE47A")
    c_cyan = srgb("#4CD8FF")
    c_royal = srgb("#3A6CFF")
    c_white = srgb("#F4FEFF")

    def add_xz_bar(a0, a1, r0, r1, hw, thick, col0, col1):
        p0 = Vector((math.cos(a0) * r0, 0.0, math.sin(a0) * r0))
        p1 = Vector((math.cos(a1) * r1, 0.0, math.sin(a1) * r1))
        d = p1 - p0
        if d.length < 0.01:
            return
        perp = Vector((-d.z, 0.0, d.x)).normalized() * hw
        fwd = Vector((0.0, thick, 0.0))
        rings_pts = [
            [p0 + perp, p0 + fwd, p0 - perp, p0 - fwd],
            [p1 + perp, p1 + fwd, p1 - perp, p1 - fwd],
        ]
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, [col0, col1], [0.0, 1.0], closed_u=True)

    # Outer 12-segment beveled arcane astrolabe ring + inner hexagonal ring
    for ring_r, n_seg, hw, th, ca, cb in [
        (0.98, 12, 0.055, 0.065, c_royal, c_cyan),
        (0.76, 12, 0.032, 0.045, c_gold, c_white),
        (0.42, 6, 0.034, 0.048, c_cyan, c_white),
    ]:
        for i in range(n_seg):
            a0 = math.tau * i / n_seg
            a1 = math.tau * (i + 1) / n_seg
            add_xz_bar(a0, a1, ring_r, ring_r, hw, th, ca, cb if i % 2 == 0 else ca)

    # Interlocking 6-pointed celestial star (two triangles)
    for offset in (0.0, math.pi / 3.0):
        for k in range(3):
            a0 = offset + math.tau * k / 3.0
            a1 = offset + math.tau * (k + 1) / 3.0
            add_xz_bar(a0, a1, 0.78, 0.78, 0.028, 0.04, c_gold, c_cyan)

    # 6 outward-pointing crystal focusing prongs around outer ring
    for k in range(6):
        ang = math.tau * k / 6.0
        base = Vector((math.cos(ang) * 0.96, 0.0, math.sin(ang) * 0.96))
        tip = Vector((math.cos(ang) * 1.38, 0.08, math.sin(ang) * 1.38))
        add_crystal_prism(bm, col_layer, uv_layer, base, tip, 0.065, 0.085, sides=4,
                          c0=c_royal, c1=c_cyan, c2=c_white)

    finalize_and_export(bm, "aether_sigil_ring", "AetherSigilRing", smooth=False)


# ==============================================================================
# 2. AETHER BEAM HELIX — 3 Spiraling 3D Plasma Ribbons + Core (Blender +Y 0..1 = Godot -Z)
# ==============================================================================
def build_aether_beam_helix():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_white = srgb("#FFFCE0")
    c_cyan = srgb("#5CE4FF")
    c_blue = srgb("#3464FF")
    c_gold = srgb("#FFD95C")

    # Central faceted energy core spear running from y=0.0 to y=1.0
    n_seg = 12
    core_pts, core_cols, core_vs = [], [], []
    for s in range(n_seg):
        u = s / (n_seg - 1)
        r = 0.20 * (1.0 - 0.15 * u) if u < 0.92 else 0.20 * (1.0 - (u - 0.92) / 0.08) + 0.02
        pts = [Vector((math.cos(math.tau * i / 8) * r, u, math.sin(math.tau * i / 8) * r)) for i in range(8)]
        core_pts.append(pts)
        core_cols.append(lerp3(c_white, c_cyan, u * 0.45))
        core_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, core_pts, core_cols, core_vs, closed_u=True)

    # 3 Helical spiraling Aether energy ribbons wrapping the core beam
    segs = 22
    for k in range(3):
        base_ang = math.tau * k / 3.0
        col_mid = c_gold if k == 0 else (c_cyan if k == 1 else c_blue)
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(segs):
            u = s / (segs - 1)
            ang = base_ang + u * math.tau * 2.25
            env = math.sin(min(1.0, u * 4.0) * math.pi * 0.5) * (1.0 - 0.18 * u)
            r_c = 0.42 * env + 0.08
            hw = 0.115 * (0.65 + 0.35 * math.sin(u * math.pi))
            th = 0.038
            rd = Vector((math.cos(ang), 0.0, math.sin(ang)))
            td = Vector((-math.sin(ang), 0.0, math.cos(ang)))
            ctr = rd * r_c + Vector((0.0, u, 0.0))
            rings_pts.append([ctr + td * hw, ctr + rd * th, ctr - td * hw, ctr - rd * th])
            rings_cols.append(lerp3(c_white, col_mid, 0.35 + 0.55 * u))
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    finalize_and_export(bm, "aether_beam_helix", "AetherBeamHelix", smooth=True)


# ==============================================================================
# 3. METEOR BOULDER — Craggy Obsidian Volcanic Asteroid w/ Molten Magma Crevices
# ==============================================================================
def build_meteor_boulder():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    rng = random.Random(77)

    c_crust = srgb("#2A1614")
    c_char = srgb("#6B220E")
    c_lava = srgb("#FF5A0A")
    c_core = srgb("#FFE45C")

    for v in bm.verts:
        p = v.co.normalized()
        # Deep jagged obsidian facets + sharp magma fissure trenches
        crater1 = abs(math.sin(p.x * 3.8 + p.y * 2.5) * math.cos(p.z * 3.4 - p.x * 1.8))
        crater2 = abs(math.cos(p.y * 4.6 - p.z * 3.1))
        fissure = min(crater1, crater2)
        chunk = 0.24 * math.sin(p.x * 2.7 + 0.5) * math.cos(p.y * 2.4) + 0.14 * math.sin(p.z * 5.1)
        # Elongate slightly nose-first along Blender +Y (= Godot -Z dive direction)
        r = 0.86 + chunk + (0.18 if fissure > 0.24 else -0.14)
        v.co = Vector((p.x * r * 0.96, p.y * r * 1.12, p.z * r * 0.96))

    for f in bm.faces:
        for loop in f.loops:
            p = loop.vert.co
            r = p.length
            # Deep crevices (small r) glow blazing lava gold-orange; raised facets are charred obsidian!
            t = max(0.0, min(1.0, (r - 0.74) / 0.36))
            if t < 0.35:
                c = lerp3(c_core, c_lava, t / 0.35)
            elif t < 0.65:
                c = lerp3(c_lava, c_char, (t - 0.35) / 0.30)
            else:
                c = lerp3(c_char, c_crust, (t - 0.65) / 0.35)
            loop[col_layer] = (*c, 1.0)
            u = 0.5 + math.atan2(p.y, p.x) / math.tau
            v_uv = 0.5 + math.asin(max(-1.0, min(1.0, p.z / max(0.001, r)))) / math.pi
            loop[uv_layer].uv = (u, v_uv)

    finalize_and_export(bm, "meteor_boulder", "MeteorBoulder", smooth=False)


# ==============================================================================
# 4. METEOR CRATER — 360° Jagged Upturned Basalt Slabs + Molten Magma Rim (r=1.0)
# ==============================================================================
def build_meteor_crater():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")
    rng = random.Random(404)

    c_lava = srgb("#FFE454")
    c_magma = srgb("#FF4D08")
    c_rock = srgb("#3A1F1A")
    c_dark = srgb("#1E1212")

    # Inner glowing magma crater dish + scorched rim (solid center at rad=0.01)
    n_rim = 24
    ring_specs = [
        (0.01, 0.03, c_lava),
        (0.32, 0.04, c_lava),
        (0.60, 0.06, c_magma),
        (0.84, 0.16, c_rock),
        (1.04, 0.02, c_dark),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (rad, z_b, col) in enumerate(ring_specs):
        pts = []
        for i in range(n_rim):
            a = math.tau * i / n_rim
            jag = 1.0 + 0.08 * math.sin(a * 7.0) + 0.05 * math.cos(a * 11.0)
            z_j = z_b * (1.0 + 0.35 * abs(math.sin(a * 5.0)))
            pts.append(Vector((math.cos(a) * rad * jag, math.sin(a) * rad * jag, z_j)))
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # 12 Upturned jagged basalt slabs tilted outward around the crater rim!
    for k in range(12):
        ang = math.tau * k / 12.0 + rng.uniform(-0.08, 0.08)
        rd = Vector((math.cos(ang), math.sin(ang), 0.0))
        base = rd * rng.uniform(0.76, 0.88) + Vector((0, 0, -0.02))
        h = rng.uniform(0.26, 0.44) if k % 2 == 0 else rng.uniform(0.18, 0.28)
        tip = base + rd * rng.uniform(0.16, 0.26) + Vector((0, 0, h))
        add_crystal_prism(bm, col_layer, uv_layer, base, tip, 0.13, 0.11, sides=5,
                          c0=c_magma, c1=c_rock, c2=c_dark, twist=rng.uniform(-0.2, 0.2))

    finalize_and_export(bm, "meteor_crater", "MeteorCrater", smooth=False)


# ==============================================================================
# 5. ICE LANCE — Faceted Crystalline Glacial Spear w/ Swept Crystal Wings (Blender +Y = Godot -Z)
# ==============================================================================
def build_ice_lance():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_deep = srgb("#1B56A8")
    c_mid = srgb("#5ED8FF")
    c_tip = srgb("#F4FEFF")

    # Main faceted hexagonal glacial lance blade + tapered shaft (Blender Y: -0.45 -> +0.55)
    profile = [
        (-0.45, 0.012, c_deep),
        (-0.22, 0.068, c_deep),
        (0.02, 0.118, c_mid),
        (0.18, 0.135, c_mid),
        (0.38, 0.072, c_tip),
        (0.55, 0.008, c_tip),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    sides = 6
    for idx, (y_val, rad, col) in enumerate(profile):
        pts = []
        for i in range(sides):
            a = math.tau * i / sides + 0.18 * (idx / (len(profile) - 1))
            # Slightly diamond-flattened vertically for aggressive spearhead silhouette
            sx = 1.18 if (i % 3 == 0) else 0.92
            sz = 0.85
            pts.append(Vector((math.cos(a) * rad * sx, y_val, math.sin(a) * rad * sz)))
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / (len(profile) - 1))
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Twin swept crystalline cross-guard wings (left & right) + top/bottom dorsal frost fins
    for sgn in (-1.0, 1.0):
        # Major swept lateral crystal blade wing
        add_crystal_prism(bm, col_layer, uv_layer,
                          Vector((sgn * 0.06, 0.16, 0.0)),
                          Vector((sgn * 0.38, -0.06, 0.0)),
                          0.055, 0.072, sides=4, c0=c_deep, c1=c_mid, c2=c_tip)
        # Secondary forward frost barb
        add_crystal_prism(bm, col_layer, uv_layer,
                          Vector((sgn * 0.05, 0.24, 0.0)),
                          Vector((sgn * 0.22, 0.14, 0.0)),
                          0.036, 0.042, sides=4, c0=c_mid, c1=c_mid, c2=c_tip)
        # Rear stabilizer fin
        add_crystal_prism(bm, col_layer, uv_layer,
                          Vector((0.0, -0.18, sgn * 0.04)),
                          Vector((0.0, -0.36, sgn * 0.19)),
                          0.038, 0.045, sides=4, c0=c_deep, c1=c_mid, c2=c_tip)

    finalize_and_export(bm, "ice_lance", "IceLance", smooth=False)


# ==============================================================================
# 6. FIREWALL FLAME PILLAR — 3 Intertwined Volumetric 3D Flame Tongues (Height 1.0, Blender +Z = Godot +Y)
# ==============================================================================
def build_firewall_flame_pillar():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_core = srgb("#FFF6A8")
    c_mid = srgb("#FF660C")
    c_tip = srgb("#B81404")

    # 3 swirling intertwined volumetric flame tongues rising from z=0 to z=1.0
    specs = [
        (0.0, 1.05, 0.22, 0.95, 0.30),
        (2.1, 0.86, 0.26, -1.15, 0.24),
        (4.2, 0.78, 0.24, 1.25, 0.22),
    ]
    segs = 9
    for base_ang, h_max, r_base, twist, hw_base in specs:
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(segs):
            u = s / (segs - 1)  # 0 = blazing ground base, 1 = curling crimson tip
            z = u * h_max
            ang = base_ang + twist * (u ** 1.1)
            r_c = r_base * (1.0 - 0.58 * u) + 0.06 * math.sin(u * math.pi * 2.0)
            hw = hw_base * math.sin(max(0.06, min(0.98, u)) * math.pi) ** 0.65
            th = 0.08 * (1.0 - u * 0.85)
            rd = Vector((math.cos(ang), math.sin(ang), 0.0))
            td = Vector((-math.sin(ang), math.cos(ang), 0.0))
            ctr = rd * r_c + Vector((0.0, 0.0, z))
            rings_pts.append([ctr + td * hw, ctr + rd * th, ctr - td * hw, ctr - rd * (th * 0.6)])
            c = lerp3(c_core, c_mid, min(1.0, u * 1.6)) if u < 0.5 else lerp3(c_mid, c_tip, (u - 0.5) / 0.5)
            rings_cols.append(c)
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    finalize_and_export(bm, "firewall_flame_pillar", "FirewallFlamePillar", smooth=True)


# ==============================================================================
# 7. ARCANE CRYSTAL BOLT — Faceted Rose-Gold Arcane Diamond + Twin Runic Crescents (Blender +Y = Godot -Z)
# ==============================================================================
def build_arcane_crystal_bolt():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFF0A6")
    c_rose = srgb("#FF48A4")
    c_violet = srgb("#7836F5")

    # Elongated faceted 6-sided arcane diamond core pointing toward +Y (= Godot -Z)
    prof = [(-0.85, 0.015, c_violet), (-0.15, 0.42, c_rose), (0.18, 0.48, c_gold), (0.95, 0.015, c_gold)]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (y_v, rad, col) in enumerate(prof):
        pts = [Vector((math.cos(math.tau * i / 6) * rad, y_v, math.sin(math.tau * i / 6) * rad)) for i in range(6)]
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # 2 Swept arcane crescent blade arcs orbiting around the crystal diamond
    for side in (-1.0, 1.0):
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(9):
            u = s / 8.0
            a = (u - 0.5) * 2.25 + (0.0 if side > 0 else math.pi)
            r_c = 0.72 + 0.14 * math.sin(u * math.pi)
            y_c = 0.35 - u * 1.15
            hw = 0.12 * math.sin(max(0.05, min(0.95, u)) * math.pi)
            th = 0.04
            rd = Vector((math.cos(a), 0.0, math.sin(a)))
            ctr = rd * r_c + Vector((0.0, y_c, 0.0))
            rings_pts.append([ctr + Vector((0, hw, 0)), ctr + rd * th, ctr - Vector((0, hw, 0)), ctr - rd * th])
            rings_cols.append(lerp3(c_gold, c_rose if side > 0 else c_violet, u))
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    finalize_and_export(bm, "arcane_crystal_bolt", "ArcaneCrystalBolt", smooth=False)


def render_preview_plate():
    reset_scene()
    layout = [
        ("aether_sigil_ring", (-4.2, 0.0, 1.5), 1.0),
        ("aether_beam_helix", (-1.4, -0.5, 1.4), 1.8),
        ("meteor_boulder", (1.6, 0.0, 1.5), 0.95),
        ("meteor_crater", (4.4, 0.0, 0.2), 1.35),
        ("ice_lance", (-3.2, -3.8, 1.0), 2.4),
        ("firewall_flame_pillar", (0.2, -3.8, 0.0), 1.9),
        ("arcane_crystal_bolt", (3.6, -3.8, 1.2), 1.15),
    ]
    for name, pos, sc in layout:
        glb = os.path.join(OUT_DIR, f"{name}.glb")
        bpy.ops.import_scene.gltf(filepath=glb)
        for obj in bpy.context.selected_objects:
            obj.location = Vector(pos)
            obj.scale = Vector((sc, sc, sc))
            if name in ("aether_beam_helix", "ice_lance", "arcane_crystal_bolt"):
                obj.rotation_euler = (0.0, 0.0, math.radians(-35.0))

    cam_data = bpy.data.cameras.new("Cam")
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector((0.2, -13.5, 8.2))
    cam_obj.rotation_euler = (math.radians(59.0), 0.0, 0.0)
    bpy.context.scene.camera = cam_obj

    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.world = bpy.data.worlds.new("W")
    sc.world.color = (0.14, 0.17, 0.24)
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 920
    sc.render.filepath = os.path.join(PREVIEW_DIR, "vfx_mage_batch2_plate.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build_aether_sigil_ring()
    build_aether_beam_helix()
    build_meteor_boulder()
    build_meteor_crater()
    build_ice_lance()
    build_firewall_flame_pillar()
    build_arcane_crystal_bolt()
    render_preview_plate()
