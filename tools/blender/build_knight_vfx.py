"""
Chronicles of Aether — Stylized 3D Knight VFX Kit (Blender 5.3 CLI)
Builds & exports 9 clean, single-surface, UV-mapped, active vertex-colored GLB VFX meshes
upgrading ALL 36 Knight active skills (Tường Thép, Giáo Bão, Rạng Đông, Wave 14, Base Skills):
  1. knight_heraldic_shield.glb   — Ornate 3D curved gothic kite shield w/ raised golden cross crest (faces Godot -Z)
  2. knight_storm_spear.glb       — Sleek 3D storm-lance w/ swept crystal wings & fluted shaft (Godot 0 -> -Z, len 1.0)
  3. knight_wind_dragon_head.glb  — Fierce stylized 3D wind-dragon head w/ swept horns & mane fins (faces Godot -Z)
  4. knight_citadel_tower.glb     — 360° octagonal stone-and-gold bastion fortress ring w/ 8 turrets (r=1.0)
  5. knight_holy_mace.glb         — Iconic Paladin 3D flanged warhammer/mace (handle y=0 -> head y=1.0)
  6. knight_angel_wing.glb        — 3D layered seraph angel wing (right side, mirrorable for left)
  7. knight_holy_sun.glb          — 3D celestial blazing sun orb + astrolabe ring + 12 wavy solar rays
  8. knight_oathbreaker_sword.glb — Giant 3D Judgment Greatsword pointing straight down (y: -0.5 -> +0.5)
  9. knight_earth_claw.glb        — Curved 3D faceted basalt-and-gold runic earth talon (h=1.0, curves inward)
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector

PROJECT_ROOT = r"C:\Users\hotbo\.gemini\antigravity\scratch\Chornicles-of-Aether"
OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "vfx", "custom")
PREVIEW_DIR = r"C:\tmp\art-audit\vfx_knight"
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


def finalize_and_export(bm, name, mat_name, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()

    if "Col" in me.color_attributes:
        me.color_attributes.active_color = me.color_attributes["Col"]
        me.color_attributes.render_color_index = me.color_attributes.find("Col")

    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))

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
    print(f"[KNIGHT] {name:28s} | tris={tris:4d} verts={len(me.vertices):4d} -> {out_path}")
    return out_path


def add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True):
    ring_verts = [[bm.verts.new(p) for p in pts] for pts in rings_pts]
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
            for loop, uv, col in zip(f.loops, ((u0, v0), (u1, v0), (u1, v1), (u0, v1)), (c0, c0, c1, c1)):
                loop[uv_layer].uv = uv
                loop[col_layer] = (*col, 1.0)


def add_box_beveled(bm, col_layer, uv_layer, center, size, col_bot, col_top):
    cx, cy, cz = center
    hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
    rings_pts = [
        [Vector((cx - hx, cy - hy, cz - hz)), Vector((cx + hx, cy - hy, cz - hz)),
         Vector((cx + hx, cy + hy, cz - hz)), Vector((cx - hx, cy + hy, cz - hz))],
        [Vector((cx - hx, cy - hy, cz + hz)), Vector((cx + hx, cy - hy, cz + hz)),
         Vector((cx + hx, cy + hy, cz + hz)), Vector((cx - hx, cy + hy, cz + hz))],
    ]
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, [col_bot, col_top], [0.0, 1.0], closed_u=True)
    # Top cap
    top_v = [bm.verts.new(p) for p in rings_pts[1]]
    try:
        f = bm.faces.new(top_v)
        for loop in f.loops:
            loop[col_layer] = (*col_top, 1.0)
            loop[uv_layer].uv = (0.5, 1.0)
    except ValueError:
        pass


def add_prism(bm, col_layer, uv_layer, p0, p1, r0, r1, sides, c0, c1, c2, twist=0.0):
    v0, v1 = Vector(p0), Vector(p1)
    axis = v1 - v0
    L = axis.length
    if L < 0.005:
        return
    u_dir = axis.normalized()
    ref = Vector((1, 0, 0)) if abs(u_dir.x) < 0.8 else Vector((0, 1, 0))
    t1 = u_dir.cross(ref).normalized()
    t2 = u_dir.cross(t1).normalized()
    rings_pts, rings_cols, rings_vs = [], [], []
    for frac, rad, col in ((0.0, r0, c0), (0.35, r1, c1), (1.0, 0.008, c2)):
        ctr = v0 + u_dir * (L * frac)
        pts = [ctr + (t1 * math.cos(math.tau * i / sides + twist * frac) + t2 * math.sin(math.tau * i / sides + twist * frac)) * rad for i in range(sides)]
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(frac)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)


# ==============================================================================
# 1. KNIGHT HERALDIC SHIELD — Curved 3D Gothic Kite Shield w/ Raised Gold Cross
#    Faces Blender +Y (= Godot -Z), normalized width ~1.0, height ~1.28
# ==============================================================================
def build_knight_heraldic_shield():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFD452")
    c_gold_hi = srgb("#FFF6B8")
    c_steel = srgb("#3A78D8")
    c_deep = srgb("#1A3F8A")

    # Curved kite shield contour (8 symmetric points in X, Z)
    outline = [
        (0.0, 0.64), (0.34, 0.56), (0.52, 0.42), (0.46, 0.02),
        (0.30, -0.34), (0.0, -0.64),
        (-0.30, -0.34), (-0.46, 0.02), (-0.52, 0.42), (-0.34, 0.56),
    ]
    # 3 concentric rings for curved beveled front face + thick gold rim + back face
    def curved_y(x, base_y):
        return base_y - (x * x) * 0.36

    r_center = [Vector((0.0, 0.14, 0.04)) for _ in outline]
    r_inner = [Vector((x * 0.78, curved_y(x * 0.78, 0.10), z * 0.78)) for x, z in outline]
    r_rim_f = [Vector((x * 1.00, curved_y(x, 0.12), z * 1.00)) for x, z in outline]
    r_rim_o = [Vector((x * 1.08, curved_y(x * 1.08, 0.04), z * 1.08)) for x, z in outline]
    r_back = [Vector((x * 0.92, curved_y(x * 0.92, -0.05), z * 0.92)) for x, z in outline]

    add_tube_ribbon(bm, col_layer, uv_layer,
                    [r_center, r_inner, r_rim_f, r_rim_o, r_back],
                    [c_steel, c_deep, c_gold, c_gold_hi, c_deep],
                    [0.0, 0.35, 0.65, 0.85, 1.0], closed_u=True)

    # Raised 3D beveled golden Paladin Cross embossed proudly on the front (+Y) face!
    # Vertical bar
    v_bar = [
        [Vector((-0.09, 0.16, -0.46)), Vector((0.09, 0.16, -0.46)), Vector((0.055, 0.24, -0.42)), Vector((-0.055, 0.24, -0.42))],
        [Vector((-0.095, 0.18, 0.44)), Vector((0.095, 0.18, 0.44)), Vector((0.06, 0.25, 0.42)), Vector((-0.06, 0.25, 0.42))],
    ]
    add_tube_ribbon(bm, col_layer, uv_layer, v_bar, [c_gold, c_gold_hi], [0.0, 1.0], closed_u=True)
    # Horizontal bar
    h_bar = [
        [Vector((-0.38, 0.14, 0.05)), Vector((-0.38, 0.14, 0.21)), Vector((-0.34, 0.22, 0.18)), Vector((-0.34, 0.22, 0.08))],
        [Vector((0.38, 0.14, 0.05)), Vector((0.38, 0.14, 0.21)), Vector((0.34, 0.22, 0.18)), Vector((0.34, 0.22, 0.08))],
    ]
    add_tube_ribbon(bm, col_layer, uv_layer, h_bar, [c_gold_hi, c_gold], [0.0, 1.0], closed_u=True)
    # Central glowing diamond boss
    add_prism(bm, col_layer, uv_layer, Vector((0, 0.20, 0.13)), Vector((0, 0.34, 0.13)), 0.13, 0.11, 4, c_gold, c_gold_hi, c_gold_hi)

    finalize_and_export(bm, "knight_heraldic_shield", "KnightHeraldicShield", smooth=False)


# ==============================================================================
# 2. KNIGHT STORM SPEAR — Sleek 3D Stylized Lance w/ Swept Wings (Blender +Y 0..1 = Godot -Z)
# ==============================================================================
def build_knight_storm_spear():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_shaft = srgb("#3A5A8C")
    c_gold = srgb("#FFD658")
    c_cyan = srgb("#60E8FF")
    c_tip = srgb("#F4FEFF")

    # Fluted lance shaft + tapered storm-crystal spearhead (Blender Y: 0.0 -> 1.0)
    prof = [
        (0.00, 0.015, c_gold),
        (0.06, 0.042, c_gold),
        (0.54, 0.036, c_shaft),
        (0.62, 0.065, c_gold),
        (0.72, 0.085, c_cyan),
        (0.86, 0.052, c_tip),
        (1.00, 0.006, c_tip),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (yv, rad, col) in enumerate(prof):
        sx = 1.45 if yv > 0.65 else 1.0
        sz = 0.68 if yv > 0.65 else 1.0
        pts = [Vector((math.cos(math.tau * i / 6) * rad * sx, yv, math.sin(math.tau * i / 6) * rad * sz)) for i in range(6)]
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / (len(prof) - 1))
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Swept golden-cyan cross-guard wings
    for sgn in (-1.0, 1.0):
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.04, 0.64, 0.0)),
                  Vector((sgn * 0.24, 0.50, 0.0)),
                  0.032, 0.042, 4, c_gold, c_cyan, c_tip)
        # Spiraling wind ribbon fin near tip
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.04, 0.70, 0.0)),
                  Vector((sgn * 0.14, 0.80, 0.0)),
                  0.022, 0.028, 4, c_cyan, c_tip, c_tip)

    finalize_and_export(bm, "knight_storm_spear", "KnightStormSpear", smooth=False)


# ==============================================================================
# 3. KNIGHT WIND DRAGON HEAD — Fierce Stylized 3D Dragon Head (faces Blender +Y = Godot -Z)
# ==============================================================================
def build_knight_wind_dragon_head():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_deep = srgb("#1B8A72")
    c_jade = srgb("#48F0C0")
    c_gold = srgb("#FFE478")
    c_white = srgb("#F0FFFA")

    # Angular sculpted dragon skull & snout running along Blender Y: -0.6 -> +1.0
    # 6-point hexagonal snout profile (top crest, upper cheeks, lower jaw, chin)
    snout_prof = [
        (-0.55, 0.42, 0.36, 0.02, c_deep),
        (-0.15, 0.56, 0.44, 0.06, c_jade),
        (0.25, 0.44, 0.34, 0.04, c_jade),
        (0.68, 0.28, 0.22, -0.02, c_white),
        (0.98, 0.12, 0.10, -0.04, c_gold),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (yv, w, h, zc, col) in enumerate(snout_prof):
        pts = [
            Vector((0.0, yv, zc + h)),
            Vector((w * 0.85, yv, zc + h * 0.45)),
            Vector((w, yv, zc - h * 0.2)),
            Vector((0.0, yv, zc - h * 0.65)),
            Vector((-w, yv, zc - h * 0.2)),
            Vector((-w * 0.85, yv, zc + h * 0.45)),
        ]
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / (len(snout_prof) - 1))
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Twin sweeping dragon horns + cheek wind-whiskers + dorsal crest spines
    for sgn in (-1.0, 1.0):
        # Swept-back major dragon horn
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.30, -0.05, 0.32)),
                  Vector((sgn * 0.72, -0.95, 0.78)),
                  0.13, 0.11, 5, c_gold, c_white, c_jade, twist=0.35)
        # Cheek wind-mane fin
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.44, -0.15, 0.0)),
                  Vector((sgn * 0.92, -0.72, -0.08)),
                  0.10, 0.12, 4, c_deep, c_jade, c_white)
        # Glowing dragon fang
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.20, 0.62, -0.08)),
                  Vector((sgn * 0.22, 0.70, -0.34)),
                  0.06, 0.05, 4, c_white, c_white, c_gold)

    # Dorsal wind crest blade
    add_prism(bm, col_layer, uv_layer, Vector((0, 0.05, 0.40)), Vector((0, -0.75, 0.68)), 0.09, 0.11, 4, c_gold, c_jade, c_white)

    finalize_and_export(bm, "knight_wind_dragon_head", "KnightWindDragonHead", smooth=False)


# ==============================================================================
# 4. KNIGHT CITADEL TOWER — 360° Octagonal Stone-and-Gold Bastion Ring (r=1.0)
# ==============================================================================
def build_knight_citadel_tower():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_stone = srgb("#5D7699")
    c_stone_hi = srgb("#8CB4E0")
    c_gold = srgb("#FFD654")
    c_glow = srgb("#FFF6BA")

    # Continuous octagonal crenellated fortress wall ring (r=0.90..1.00, z=0..0.34)
    n_seg = 16
    wall_specs = [
        (0.86, 0.00, c_stone),
        (0.88, 0.34, c_stone_hi),
        (0.94, 0.38, c_gold),
        (1.00, 0.34, c_stone_hi),
        (1.03, 0.00, c_stone),
    ]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (rad, zv, col) in enumerate(wall_specs):
        pts = []
        for i in range(n_seg):
            a = math.tau * i / n_seg
            cren = 0.05 if (zv > 0.30 and i % 2 == 0) else 0.0
            pts.append(Vector((math.cos(a) * rad, math.sin(a) * rad, zv + cren)))
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(idx / (len(wall_specs) - 1))
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # 8 Beveled bastion corner watchtowers with pointed golden spire roofs!
    for k in range(8):
        ang = math.tau * k / 8.0
        cx, cy = math.cos(ang) * 0.96, math.sin(ang) * 0.96
        is_main = (k % 2 == 0)
        tw_h = 0.58 if is_main else 0.44
        tw_r = 0.14 if is_main else 0.11
        # Tower octagonal body
        t_pts, t_cols, t_vs = [], [], []
        for idx, (zv, r_f, col) in enumerate([(0.0, tw_r * 1.15, c_stone), (tw_h * 0.85, tw_r, c_stone_hi), (tw_h, tw_r * 1.18, c_gold)]):
            t_pts.append([Vector((cx + math.cos(math.tau * i / 6) * r_f, cy + math.sin(math.tau * i / 6) * r_f, zv)) for i in range(6)])
            t_cols.append(col)
            t_vs.append(idx / 2.0)
        add_tube_ribbon(bm, col_layer, uv_layer, t_pts, t_cols, t_vs, closed_u=True)
        # Golden turret spire roof
        add_prism(bm, col_layer, uv_layer, Vector((cx, cy, tw_h)), Vector((cx, cy, tw_h + (0.28 if is_main else 0.18))),
                  tw_r * 1.12, tw_r * 0.65, 6, c_gold, c_gold, c_glow)

    finalize_and_export(bm, "knight_citadel_tower", "KnightCitadelTower", smooth=False)


# ==============================================================================
# 5. KNIGHT HOLY MACE — Sculpted Paladin Flanged Radiant Warhammer (handle z=0 -> head z=1.0)
# ==============================================================================
def build_knight_holy_mace():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_haft = srgb("#8C6424")
    c_gold = srgb("#FFD648")
    c_glow = srgb("#FFFCE0")

    # Ornate fluted haft + pommel (Blender Z: 0.0 -> 0.86)
    shaft = [(0.0, 0.06, c_gold), (0.08, 0.038, c_haft), (0.72, 0.048, c_gold), (0.86, 0.085, c_glow)]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (zv, rad, col) in enumerate(shaft):
        rings_pts.append([Vector((math.cos(math.tau * i / 6) * rad, math.sin(math.tau * i / 6) * rad, zv)) for i in range(6)])
        rings_cols.append(col)
        rings_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Heavy beveled Paladin Warhammer head oriented along X (-0.42 -> +0.42 at z=0.88)
    head_prof = [
        (-0.44, 0.17, c_glow),
        (-0.32, 0.24, c_gold),
        (0.00, 0.20, c_haft),
        (0.32, 0.24, c_gold),
        (0.44, 0.17, c_glow),
    ]
    h_pts, h_cols, h_vs = [], [], []
    for idx, (xv, rad, col) in enumerate(head_prof):
        pts = [Vector((xv, math.cos(math.tau * i / 6) * rad, 0.88 + math.sin(math.tau * i / 6) * rad)) for i in range(6)]
        h_pts.append(pts)
        h_cols.append(col)
        h_vs.append(idx / 4.0)
    add_tube_ribbon(bm, col_layer, uv_layer, h_pts, h_cols, h_vs, closed_u=True)

    # Top radiant crown spike + twin collar wings
    add_prism(bm, col_layer, uv_layer, Vector((0, 0, 1.04)), Vector((0, 0, 1.32)), 0.09, 0.08, 4, c_gold, c_glow, c_glow)
    for sgn in (-1.0, 1.0):
        add_prism(bm, col_layer, uv_layer, Vector((sgn * 0.16, 0, 0.72)), Vector((sgn * 0.36, 0, 0.62)), 0.05, 0.04, 4, c_gold, c_glow, c_glow)

    finalize_and_export(bm, "knight_holy_mace", "KnightHolyMace", smooth=False)


# ==============================================================================
# 6. KNIGHT ANGEL WING — 3D Layered Seraph Wing (Right Side +X, mirror X for Left)
# ==============================================================================
def build_knight_angel_wing():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFD650")
    c_cream = srgb("#FFF6D2")
    c_white = srgb("#FFFFFF")

    # Swept golden armored wing pinion arch (+X outward, +Z arch upward, -Y slight sweep back)
    arch_pts, arch_cols, arch_vs = [], [], []
    for s in range(7):
        u = s / 6.0
        x = 0.08 + u * 1.35
        z = 0.08 + math.sin(u * math.pi * 0.75) * 0.62
        y = -0.05 - u * 0.35
        r = 0.085 * (1.0 - 0.55 * u)
        ctr = Vector((x, y, z))
        arch_pts.append([ctr + Vector((0, r, 0)), ctr + Vector((0, 0, r)), ctr + Vector((0, -r, 0)), ctr + Vector((0, 0, -r))])
        arch_cols.append(lerp3(c_gold, c_cream, u * 0.6))
        arch_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, arch_pts, arch_cols, arch_vs, closed_u=True)

    # 8 Layered sweeping primary & secondary 3D angel feathers fanning gracefully from the pinion!
    for i in range(8):
        frac = i / 7.0
        root_x = 0.18 + frac * 1.18
        root_z = 0.12 + math.sin(frac * math.pi * 0.75) * 0.58
        root_y = -0.06 - frac * 0.32
        f_len = 0.78 + 0.62 * math.sin((0.25 + frac * 0.75) * math.pi)
        ang_out = math.radians(18.0 - frac * 52.0)  # upper feathers fan up-out, lower sweep down-out
        f_pts, f_cols, f_vs = [], [], []
        for s in range(6):
            u = s / 5.0
            dx = math.cos(ang_out) * f_len * u
            dz = math.sin(ang_out) * f_len * u - 0.14 * (u ** 2)
            dy = -0.18 * u
            hw = (0.14 if i % 2 == 0 else 0.12) * math.sin(max(0.06, min(0.96, u)) * math.pi) ** 0.65
            th = 0.032 * (1.0 - 0.7 * u)
            ctr = Vector((root_x + dx, root_y + dy, root_z + dz))
            f_pts.append([ctr + Vector((0, 0, hw)), ctr + Vector((0, th, 0)), ctr + Vector((0, 0, -hw)), ctr + Vector((0, -th, 0))])
            c_base = c_gold if u < 0.25 else lerp3(c_cream, c_white, (u - 0.25) / 0.75)
            f_cols.append(c_base)
            f_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, f_pts, f_cols, f_vs, closed_u=True)

    finalize_and_export(bm, "knight_angel_wing", "KnightAngelWing", smooth=True)


# ==============================================================================
# 7. KNIGHT HOLY SUN — Blazing 3D Solar Orb + Celestial Ring + 12 Wavy Solar Rays
# ==============================================================================
def build_knight_holy_sun():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_white = srgb("#FFFCE0")
    c_gold = srgb("#FFD038")
    c_amber = srgb("#FF7A14")

    # Central sculpted glowing solar orb
    ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.46)
    orb_v = set(ret["verts"])
    for f in bm.faces:
        if all(v in orb_v for v in f.verts):
            for loop in f.loops:
                loop[col_layer] = (*c_white, 1.0)
                loop[uv_layer].uv = (0.5, 0.1)

    # Ornate golden celestial halo ring around equator (XY plane)
    n_ring = 24
    r_pts, r_cols, r_vs = [], [], []
    for idx, (r, z, col) in enumerate([(0.62, 0.0, c_gold), (0.68, 0.05, c_white), (0.74, 0.0, c_amber), (0.68, -0.05, c_gold)]):
        r_pts.append([Vector((math.cos(math.tau * i / n_ring) * r, math.sin(math.tau * i / n_ring) * r, z)) for i in range(n_ring)])
        r_cols.append(col)
        r_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, r_pts, r_cols, r_vs, closed_u=True)

    # 12 Alternating long curved flame rays & short straight diamond rays
    for k in range(12):
        ang = math.tau * k / 12.0
        is_long = (k % 2 == 0)
        elev = 0.22 if is_long else -0.22
        r_end = 1.28 if is_long else 0.98
        rd = Vector((math.cos(ang) * math.cos(elev), math.sin(ang) * math.cos(elev), math.sin(elev))).normalized()
        td = Vector((-math.sin(ang), math.cos(ang), 0.0))
        p0 = rd * 0.44
        p1 = rd * r_end + td * (0.14 if is_long else -0.06)
        add_prism(bm, col_layer, uv_layer, p0, p1, 0.12 if is_long else 0.09, 0.10 if is_long else 0.08, 4,
                  c_white, c_gold, c_amber, twist=0.45 if is_long else 0.0)

    finalize_and_export(bm, "knight_holy_sun", "KnightHolySun", smooth=False)


# ==============================================================================
# 8. KNIGHT OATHBREAKER SWORD — Massive 3D Judgment Greatsword pointing DOWN (Z: -0.5 -> +0.5)
# ==============================================================================
def build_knight_oathbreaker_sword():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_white = srgb("#FFF8CC")
    c_gold = srgb("#FFC832")
    c_crim = srgb("#E82818")
    c_dark = srgb("#3E1418")

    # Wide double-beveled greatsword blade pointing straight DOWN (-Z = tip at -0.50, guard at +0.22)
    blade_prof = [
        (-0.50, 0.008, 0.006, c_white),
        (-0.34, 0.105, 0.036, c_white),
        (0.00, 0.125, 0.044, c_gold),
        (0.20, 0.135, 0.048, c_crim),
    ]
    b_pts, b_cols, b_vs = [], [], []
    for idx, (zv, hw, th, col) in enumerate(blade_prof):
        pts = [Vector((hw, 0, zv)), Vector((0, th, zv)), Vector((-hw, 0, zv)), Vector((0, -th, zv))]
        b_pts.append(pts)
        b_cols.append(col)
        b_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, b_pts, b_cols, b_vs, closed_u=True)

    # Swept winged golden-crimson cross-guard at z = +0.22
    for sgn in (-1.0, 1.0):
        add_prism(bm, col_layer, uv_layer,
                  Vector((0.0, 0.0, 0.22)),
                  Vector((sgn * 0.38, 0.0, 0.28)),
                  0.062, 0.072, 4, c_gold, c_crim, c_gold)
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.16, 0.0, 0.20)),
                  Vector((sgn * 0.26, 0.0, 0.08)),
                  0.035, 0.038, 4, c_crim, c_gold, c_white)

    # Fluted grip & diamond pommel (z: +0.24 -> +0.50)
    add_prism(bm, col_layer, uv_layer, Vector((0, 0, 0.23)), Vector((0, 0, 0.44)), 0.045, 0.036, 6, c_dark, c_dark, c_gold)
    add_prism(bm, col_layer, uv_layer, Vector((0, 0, 0.42)), Vector((0, 0, 0.54)), 0.078, 0.068, 4, c_gold, c_crim, c_white)

    finalize_and_export(bm, "knight_oathbreaker_sword", "KnightOathbreakerSword", smooth=False)


# ==============================================================================
# 9. KNIGHT EARTH CLAW — Curved 3D Runic Basalt & Gold Talon (h=1.0, curves inward +Y = Godot -Z)
# ==============================================================================
def build_knight_earth_claw():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_rock = srgb("#5A3B1E")
    c_ochre = srgb("#A8702C")
    c_gold = srgb("#FFD854")
    c_glow = srgb("#FFF6B8")

    # Main curved faceted earth-gold talon arcing upward & inward (+Y = Godot -Z)
    segs = 8
    rings_pts, rings_cols, rings_vs = [], [], []
    for s in range(segs):
        u = s / (segs - 1)
        z = u * 1.02
        y = 0.42 * (u ** 1.65)  # curves sharply inward toward the clamped target!
        rad = 0.22 * (1.0 - 0.88 * (u ** 1.2)) + 0.012
        pts = [
            Vector((0.0, y + rad * 1.25, z)),
            Vector((rad * 0.95, y, z)),
            Vector((0.0, y - rad * 0.85, z)),
            Vector((-rad * 0.95, y, z)),
        ]
        rings_pts.append(pts)
        c = lerp3(c_rock, c_ochre, min(1.0, u * 1.5)) if u < 0.55 else lerp3(c_gold, c_glow, (u - 0.55) / 0.45)
        rings_cols.append(c)
        rings_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Flanking golden crystal rock spurs at the claw base
    for sgn in (-1.0, 1.0):
        add_prism(bm, col_layer, uv_layer,
                  Vector((sgn * 0.14, -0.04, 0.0)),
                  Vector((sgn * 0.26, 0.10, 0.46)),
                  0.09, 0.08, 4, c_rock, c_gold, c_glow)

    finalize_and_export(bm, "knight_earth_claw", "KnightEarthClaw", smooth=False)


def render_preview_plate():
    reset_scene()
    layout = [
        ("knight_heraldic_shield", (-5.0, 0.8, 1.0), 1.35),
        ("knight_storm_spear", (-2.2, 0.2, 1.1), 2.2),
        ("knight_wind_dragon_head", (0.8, 0.8, 1.1), 1.1),
        ("knight_citadel_tower", (4.2, 0.8, 0.2), 1.5),
        ("knight_holy_mace", (-4.8, -3.6, 0.2), 1.65),
        ("knight_angel_wing", (-1.8, -3.6, 0.8), 1.25),
        ("knight_holy_sun", (1.2, -3.6, 1.2), 1.05),
        ("knight_oathbreaker_sword", (3.6, -3.6, 1.2), 2.2),
        ("knight_earth_claw", (5.5, -3.6, 0.2), 1.55),
    ]
    for name, pos, sc in layout:
        glb = os.path.join(OUT_DIR, f"{name}.glb")
        bpy.ops.import_scene.gltf(filepath=glb)
        for obj in bpy.context.selected_objects:
            obj.location = Vector(pos)
            obj.scale = Vector((sc, sc, sc))
            if name in ("knight_heraldic_shield", "knight_wind_dragon_head"):
                obj.rotation_euler = (0.0, 0.0, math.radians(150.0))
            elif name == "knight_storm_spear":
                obj.rotation_euler = (0.0, 0.0, math.radians(-35.0))

    cam_data = bpy.data.cameras.new("Cam")
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector((0.3, -15.5, 9.2))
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
    sc.render.filepath = os.path.join(PREVIEW_DIR, "vfx_knight_plate.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build_knight_heraldic_shield()
    build_knight_storm_spear()
    build_knight_wind_dragon_head()
    build_knight_citadel_tower()
    build_knight_holy_mace()
    build_knight_angel_wing()
    build_knight_holy_sun()
    build_knight_oathbreaker_sword()
    build_knight_earth_claw()
    render_preview_plate()
