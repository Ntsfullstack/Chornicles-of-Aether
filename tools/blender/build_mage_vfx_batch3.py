"""
Chronicles of Aether — Stylized 3D Mage VFX Batch 3 (Blender 5.3 CLI)
Builds & exports 8 clean, single-surface, UV-mapped, active vertex-colored GLB VFX meshes
covering ALL remaining Mage skills:
  1. ice_cage.glb            — 3D curved glacial crystal prison cage (Lồng Băng / Ngục Băng)
  2. ice_crescent_blade.glb  — 3D faceted glacial crescent-moon blade (Ba Lưỡi Trăng Băng)
  3. spirit_wisp.glb         — 3D stylized elemental flame/star spirit wisp w/ wings (Tinh Linh Lửa/Sao)
  4. phoenix_feather.glb     — 3D sculpted curved phoenix plume feather (Lông Vũ Phượng)
  5. star_crystal_3d.glb     — 3D faceted double-beveled celestial 5-point star crystal (Đạn Sao / Bảy Ngôi)
  6. time_clock_dial.glb     — 3D ornate golden-sapphire astral clockwork dial (Ngưng Đọng Thời Gian)
  7. storm_pylon.glb         — 3D floating thunder-crystal obelisk w/ twin electric rings (Ký Hiệu Bão)
  8. gravity_vortex_core.glb — 3D cosmic singularity orb + swirling accretion disk ribbons (Hố/Giếng Trọng Lực)
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector

PROJECT_ROOT = r"C:\Users\hotbo\.gemini\antigravity\scratch\Chornicles-of-Aether"
OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "vfx", "custom")
PREVIEW_DIR = r"C:\tmp\art-audit\vfx_mage3"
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
    print(f"[VFX3] {name:24s} | tris={tris:4d} verts={len(me.vertices):4d} -> {out_path}")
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
    for frac, rad, col in ((0.0, r0, c0), (0.35, r1, c1), (1.0, 0.01, c2)):
        ctr = v0 + u_dir * (L * frac)
        pts = [ctr + (t1 * math.cos(math.tau * i / sides + twist * frac) + t2 * math.sin(math.tau * i / sides + twist * frac)) * rad for i in range(sides)]
        rings_pts.append(pts)
        rings_cols.append(col)
        rings_vs.append(frac)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)


# ==============================================================================
# 1. ICE CAGE — 3D Curved Glacial Crystal Prison Dome (r=1.0, h=2.0)
# ==============================================================================
def build_ice_cage():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_deep = srgb("#1854A6")
    c_mid = srgb("#5ED8FF")
    c_top = srgb("#F2FEFF")

    # Frozen crystalline base collar ring
    n_ring = 18
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (rad, z_v, col) in enumerate([(0.80, 0.01, c_deep), (0.96, 0.16, c_mid), (1.08, 0.02, c_deep)]):
        rings_pts.append([Vector((math.cos(math.tau * i / n_ring) * rad, math.sin(math.tau * i / n_ring) * rad, z_v)) for i in range(n_ring)])
        rings_cols.append(col)
        rings_vs.append(idx / 2.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # 6 Tall curved crystal prison ribs arching inward to lock overhead!
    for k in range(6):
        ang = math.tau * k / 6.0
        rd = Vector((math.cos(ang), math.sin(ang), 0.0))
        td = Vector((-math.sin(ang), math.cos(ang), 0.0))
        segs = 8
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(segs):
            u = s / (segs - 1)
            # Bulges slightly outward at u=0.25, then curves sharply inward toward apex at z=2.05
            rad = 0.96 * math.cos(u * math.pi * 0.44) + 0.12 * math.sin(u * math.pi)
            z = 0.0 + 2.05 * (u ** 0.92)
            a_u = ang + 0.24 * u
            rd_u = Vector((math.cos(a_u), math.sin(a_u), 0.0))
            td_u = Vector((-math.sin(a_u), math.cos(a_u), 0.0))
            w_rad = (0.14 if k % 2 == 0 else 0.115) * (1.0 - 0.72 * (u ** 1.4))
            ctr = rd_u * rad + Vector((0.0, 0.0, z))
            pts = [
                ctr + rd_u * (w_rad * 1.15),
                ctr + td_u * w_rad,
                ctr - rd_u * (w_rad * 0.85),
                ctr - td_u * w_rad,
            ]
            rings_pts.append(pts)
            rings_cols.append(lerp3(c_deep, c_mid, min(1.0, u * 1.6)) if u < 0.58 else lerp3(c_mid, c_top, (u - 0.58) / 0.42))
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

        # Flanking jagged outer crystal spikes at base of each rib
        sa = ang + math.pi / 6.0
        srd = Vector((math.cos(sa), math.sin(sa), 0.0))
        add_prism(bm, col_layer, uv_layer, srd * 0.92, srd * 1.18 + Vector((0, 0, 0.85)), 0.11, 0.12, 4, c_deep, c_mid, c_top)

    # Crown hexagonal crystal lock ring at z=1.45
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (rad, z_v, col) in enumerate([(0.56, 1.38, c_mid), (0.64, 1.46, c_top), (0.56, 1.54, c_mid)]):
        rings_pts.append([Vector((math.cos(math.tau * i / 6) * rad, math.sin(math.tau * i / 6) * rad, z_v)) for i in range(6)])
        rings_cols.append(col)
        rings_vs.append(idx / 2.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    finalize_and_export(bm, "ice_cage", "IceCage", smooth=False)


# ==============================================================================
# 2. ICE CRESCENT BLADE — 3D Faceted Glacial Crescent Moon Wave (faces Godot -Z = Blender +Y)
# ==============================================================================
def build_ice_crescent_blade():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_deep = srgb("#1B60B8")
    c_mid = srgb("#5CD8FF")
    c_edge = srgb("#F4FEFF")

    # Sweeping 150° razor-beveled 3D ice crescent centered facing +Y (Godot -Z)
    segs = 17
    half_arc = math.radians(78.0)
    rings_pts, rings_cols, rings_vs = [], [], []
    for s in range(segs):
        u = s / (segs - 1)  # 0..1 across crescent arc
        ang = math.pi * 0.5 + (u - 0.5) * 2.0 * half_arc
        env = math.sin(max(0.03, min(0.97, u)) * math.pi) ** 0.72
        rd = Vector((math.cos(ang), math.sin(ang), 0.0))
        r_outer = 1.02
        r_inner = 1.02 - 0.44 * env
        r_mid = (r_outer + r_inner) * 0.52
        thick = 0.14 * env
        # 4-point diamond blade cross-section: razor leading edge, upper/lower faceted ridges, sharp trailing edge
        pts = [
            rd * r_outer,
            rd * r_mid + Vector((0, 0, thick)),
            rd * r_inner,
            rd * r_mid + Vector((0, 0, -thick * 0.65)),
        ]
        rings_pts.append(pts)
        rings_cols.append(lerp3(c_deep, c_mid, env) if env < 0.6 else lerp3(c_mid, c_edge, (env - 0.6) / 0.4))
        rings_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # 3 Swept crystalline frost-fin barbs along the inner concave spine
    for ang_deg, sc in ((-35.0, 0.8), (0.0, 1.0), (35.0, 0.8)):
        a = math.pi * 0.5 + math.radians(ang_deg)
        rd = Vector((math.cos(a), math.sin(a), 0.0))
        add_prism(bm, col_layer, uv_layer, rd * 0.68, rd * (0.28 * sc) + Vector((0, 0, 0.10)), 0.07 * sc, 0.08 * sc, 4, c_mid, c_deep, c_edge)

    finalize_and_export(bm, "ice_crescent_blade", "IceCrescentBlade", smooth=False)


# ==============================================================================
# 3. SPIRIT WISP — 3D Stylized Fantasy Elemental Sprite w/ Wings & Tail (Blender +Y = Godot -Z)
# ==============================================================================
def build_spirit_wisp():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_core = srgb("#FFF8BA")
    c_mid = srgb("#FF7A14")
    c_tip = srgb("#C41A08")

    # Plump stylized teardrop body + swept flame-crest crown curving backward (-Y)
    segs = 9
    rings_pts, rings_cols, rings_vs = [], [], []
    for s in range(segs):
        u = s / (segs - 1)
        z = -0.32 + u * 1.48
        y = -0.42 * (u ** 1.65)
        rad = 0.44 * math.sin(max(0.05, min(0.98, u)) * math.pi) ** 0.75 * (1.0 - 0.25 * u)
        pts = [Vector((math.cos(math.tau * i / 8) * rad, y + math.sin(math.tau * i / 8) * rad * 1.15, z)) for i in range(8)]
        rings_pts.append(pts)
        rings_cols.append(lerp3(c_core, c_mid, min(1.0, u * 1.5)) if u < 0.55 else lerp3(c_mid, c_tip, (u - 0.55) / 0.45))
        rings_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Twin swept fluttering stylized wings on left & right
    for sgn in (-1.0, 1.0):
        w_pts, w_cols, w_vs = [], [], []
        for s in range(6):
            u = s / 5.0
            x = sgn * (0.34 + u * 0.85)
            y = -0.05 - u * 0.55
            z = 0.16 + math.sin(u * math.pi * 0.8) * 0.45
            hw = 0.24 * math.sin(max(0.08, min(0.95, u)) * math.pi) ** 0.65
            th = 0.055 * (1.0 - u * 0.7)
            ctr = Vector((x, y, z))
            w_pts.append([ctr + Vector((0, hw, 0)), ctr + Vector((0, 0, th)), ctr + Vector((0, -hw, 0)), ctr + Vector((0, 0, -th))])
            w_cols.append(lerp3(c_core, c_mid, u * 0.8) if u < 0.6 else lerp3(c_mid, c_tip, (u - 0.6) / 0.4))
            w_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, w_pts, w_cols, w_vs, closed_u=True)

    # Trailing comet wisp tail along Blender -Y (= Godot +Z)
    t_pts, t_cols, t_vs = [], [], []
    for s in range(6):
        u = s / 5.0
        y = -0.25 - u * 1.35
        z = -0.08 + math.sin(u * math.pi) * 0.14
        r_t = 0.26 * (1.0 - u) ** 0.8 + 0.015
        t_pts.append([Vector((math.cos(math.tau * i / 6) * r_t, y, z + math.sin(math.tau * i / 6) * r_t)) for i in range(6)])
        t_cols.append(lerp3(c_mid, c_tip, u))
        t_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, t_pts, t_cols, t_vs, closed_u=True)

    finalize_and_export(bm, "spirit_wisp", "SpiritWisp", smooth=True)


# ==============================================================================
# 4. PHOENIX FEATHER — 3D Sculpted Curved Phoenix Plume (Blender +Y 0..1 = Godot -Z)
# ==============================================================================
def build_phoenix_feather():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFF6A4")
    c_orange = srgb("#FF660A")
    c_crimson = srgb("#B81204")

    # Graceful curved diamond-vane phoenix feather with serrated edges
    segs = 11
    rings_pts, rings_cols, rings_vs = [], [], []
    for s in range(segs):
        u = s / (segs - 1)
        y = u * 1.0
        z = math.sin(u * math.pi) * 0.12 + 0.06 * (u ** 2)
        notch = 1.0 - 0.22 * (1.0 if s in (4, 7) else 0.0)
        hw = 0.26 * math.sin(max(0.04, min(0.98, u)) * math.pi) ** 0.65 * notch
        th = 0.055 * (1.0 - 0.65 * u)
        ctr = Vector((0.0, y, z))
        # V-angled vane cross section catches light cleanly from top-down camera!
        rings_pts.append([
            ctr + Vector((hw, 0, th * 0.4)),
            ctr + Vector((0, 0, th)),
            ctr + Vector((-hw, 0, th * 0.4)),
            ctr + Vector((0, 0, -th * 0.6)),
        ])
        rings_cols.append(lerp3(c_gold, c_orange, min(1.0, u * 1.5)) if u < 0.55 else lerp3(c_orange, c_crimson, (u - 0.55) / 0.45))
        rings_vs.append(u)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    finalize_and_export(bm, "phoenix_feather", "PhoenixFeather", smooth=True)


# ==============================================================================
# 5. STAR CRYSTAL 3D — Faceted Double-Beveled 5-Point Celestial Star (XY facing camera)
# ==============================================================================
def build_star_crystal_3d():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_core = srgb("#FFFAC2")
    c_gold = srgb("#FFC436")
    c_violet = srgb("#8E58FF")

    # Double-pyramidal 5-pointed faceted star crystal in Blender XZ plane (faces Godot -Z!)
    v_front = bm.verts.new(Vector((0.0, 0.24, 0.0)))
    v_back = bm.verts.new(Vector((0.0, -0.24, 0.0)))
    ring_v = []
    for i in range(10):
        ang = math.pi * 0.5 + math.tau * i / 10.0
        r = 1.0 if i % 2 == 0 else 0.42
        ring_v.append(bm.verts.new(Vector((math.cos(ang) * r, 0.0, math.sin(ang) * r))))

    for i in range(10):
        j = (i + 1) % 10
        ci = c_violet if i % 2 == 0 else c_gold
        cj = c_violet if j % 2 == 0 else c_gold
        for apex, flip in ((v_front, False), (v_back, True)):
            verts = (apex, ring_v[j], ring_v[i]) if flip else (apex, ring_v[i], ring_v[j])
            f = bm.faces.new(verts)
            cols = (c_core, cj, ci) if flip else (c_core, ci, cj)
            uvs = ((0.5, 0.0), (1.0, 1.0), (0.0, 1.0))
            for loop, uv, col in zip(f.loops, uvs, cols):
                loop[uv_layer].uv = uv
                loop[col_layer] = (*col, 1.0)

    finalize_and_export(bm, "star_crystal_3d", "StarCrystal3D", smooth=False)


# ==============================================================================
# 6. TIME CLOCK DIAL — Ornate 3D Golden-Sapphire Astral Clockwork Dial (r=1.0)
# ==============================================================================
def build_time_clock_dial():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFD95A")
    c_brass = srgb("#C88A24")
    c_sapphire = srgb("#2878E8")
    c_cyan = srgb("#78E8FF")

    def add_flat_ring(r_in, r_out, z_h, n_seg, c_in, c_out):
        r_mid = (r_in + r_out) * 0.5
        rings_pts, rings_cols, rings_vs = [], [], []
        for idx, (r, z, col) in enumerate([(r_in, 0.01, c_in), (r_mid, z_h, c_out), (r_out, 0.01, c_in)]):
            rings_pts.append([Vector((math.cos(math.tau * i / n_seg) * r, math.sin(math.tau * i / n_seg) * r, z)) for i in range(n_seg)])
            rings_cols.append(col)
            rings_vs.append(idx / 2.0)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Ornate outer brass-gold bezel + sapphire rune track + inner golden gear ring
    add_flat_ring(0.88, 1.00, 0.075, 36, c_brass, c_gold)
    add_flat_ring(0.68, 0.76, 0.055, 24, c_sapphire, c_cyan)
    add_flat_ring(0.32, 0.42, 0.050, 24, c_brass, c_gold)

    # 12 Sculpted raised crystal hour markers (4 grand diamond markers at 12/3/6/9!)
    for i in range(12):
        ang = math.tau * i / 12.0
        rd = Vector((math.cos(ang), math.sin(ang), 0.0))
        is_card = (i % 3 == 0)
        p0 = rd * (0.74 if is_card else 0.78) + Vector((0, 0, 0.04))
        p1 = rd * (0.95 if is_card else 0.90) + Vector((0, 0, 0.07 if is_card else 0.04))
        add_prism(bm, col_layer, uv_layer, p0, p1, 0.048 if is_card else 0.028, 0.055 if is_card else 0.032, 4,
                  c_gold if is_card else c_cyan, c_cyan if is_card else c_sapphire, c_gold)

    # 16 Gear teeth radiating from inner clockwork ring
    for i in range(16):
        ang = math.tau * i / 16.0
        rd = Vector((math.cos(ang), math.sin(ang), 0.0))
        add_prism(bm, col_layer, uv_layer, rd * 0.40 + Vector((0, 0, 0.03)), rd * 0.54 + Vector((0, 0, 0.03)),
                  0.032, 0.028, 4, c_brass, c_gold, c_cyan)

    # Central raised astral compass crystal hub
    add_prism(bm, col_layer, uv_layer, Vector((0, 0, 0.01)), Vector((0, 0, 0.16)), 0.12, 0.10, 6, c_sapphire, c_cyan, c_gold)

    finalize_and_export(bm, "time_clock_dial", "TimeClockDial", smooth=False)


# ==============================================================================
# 7. STORM PYLON — Floating Faceted Thunder-Crystal Obelisk + Twin Electric Rings
# ==============================================================================
def build_storm_pylon():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_indigo = srgb("#2A3BC4")
    c_cyan = srgb("#54E4FF")
    c_white = srgb("#F4FEFF")

    # Main double-ended faceted storm crystal obelisk (z: -0.75 -> +1.15)
    prof = [(-0.75, 0.012, c_indigo), (-0.18, 0.28, c_indigo), (0.28, 0.34, c_cyan), (1.15, 0.012, c_white)]
    rings_pts, rings_cols, rings_vs = [], [], []
    for idx, (zv, rad, col) in enumerate(prof):
        rings_pts.append([Vector((math.cos(math.tau * i / 5) * rad, math.sin(math.tau * i / 5) * rad, zv)) for i in range(5)])
        rings_cols.append(col)
        rings_vs.append(idx / 3.0)
    add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Twin tilted conductor rings orbiting the obelisk waist
    for tilt, z_off, rad, col in ((0.42, 0.18, 0.54, c_cyan), (-0.42, -0.05, 0.46, c_white)):
        n_seg = 16
        r_pts, r_cols, r_vs = [], [], []
        for idx, (dr, dz) in enumerate([(-0.04, 0.0), (0.0, 0.045), (0.04, 0.0), (0.0, -0.045)]):
            pts = []
            for i in range(n_seg):
                a = math.tau * i / n_seg
                x = math.cos(a) * (rad + dr)
                y = math.sin(a) * (rad + dr)
                z = z_off + dz + x * math.sin(tilt)
                pts.append(Vector((x * math.cos(tilt), y, z)))
            r_pts.append(pts)
            r_cols.append(col if idx != 3 else c_indigo)
            r_vs.append(idx / 3.0)
        add_tube_ribbon(bm, col_layer, uv_layer, r_pts, r_cols, r_vs, closed_u=True)

    finalize_and_export(bm, "storm_pylon", "StormPylon", smooth=False)


# ==============================================================================
# 8. GRAVITY VORTEX CORE — Cosmic Singularity Orb + 3 Swirling Accretion Ribbons
# ==============================================================================
def build_gravity_vortex_core():
    reset_scene()
    bm = bmesh.new()
    col_layer = bm.loops.layers.color.new("Col")
    uv_layer = bm.loops.layers.uv.new("UVMap")

    c_gold = srgb("#FFE066")
    c_magenta = srgb("#D444FF")
    c_violet = srgb("#5420C8")
    c_abyss = srgb("#140628")

    # 3 Sweeping spiral accretion-disk ribbons swirling inward toward event horizon (r=1.05 -> 0.44)
    segs = 18
    for k in range(3):
        a0 = math.tau * k / 3.0
        rings_pts, rings_cols, rings_vs = [], [], []
        for s in range(segs):
            u = s / (segs - 1)  # 0 = inner event horizon (bright gold-magenta), 1 = outer violet spiral arm
            ang = a0 + u * math.tau * 1.15
            rad = 0.44 + u * 0.72
            z = math.sin(u * math.pi * 2.0 + k) * 0.08
            hw = 0.16 * math.sin(max(0.06, min(0.96, u)) * math.pi) ** 0.65
            th = 0.045 * (1.0 - 0.5 * u)
            rd = Vector((math.cos(ang), math.sin(ang), 0.0))
            ctr = rd * rad + Vector((0.0, 0.0, z))
            rings_pts.append([ctr + rd * hw, ctr + Vector((0, 0, th)), ctr - rd * hw, ctr + Vector((0, 0, -th))])
            c = lerp3(c_gold, c_magenta, min(1.0, u * 1.6)) if u < 0.5 else lerp3(c_magenta, c_violet, (u - 0.5) / 0.5)
            rings_cols.append(c)
            rings_vs.append(u)
        add_tube_ribbon(bm, col_layer, uv_layer, rings_pts, rings_cols, rings_vs, closed_u=True)

    # Central dark-matter singularity orb
    ret = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.40)
    core_v = set(ret["verts"])
    for f in bm.faces:
        if all(v in core_v for v in f.verts):
            for loop in f.loops:
                loop[col_layer] = (*c_abyss, 1.0)
                loop[uv_layer].uv = (0.5, 0.95)

    finalize_and_export(bm, "gravity_vortex_core", "GravityVortexCore", smooth=True)


def render_preview_plate():
    reset_scene()
    layout = [
        ("ice_cage", (-4.5, 0.5, 0.0), 1.05),
        ("ice_crescent_blade", (-1.5, 0.5, 0.8), 1.35),
        ("spirit_wisp", (1.6, 0.5, 0.8), 1.25),
        ("phoenix_feather", (4.5, 0.2, 0.8), 2.2),
        ("star_crystal_3d", (-4.5, -3.5, 1.1), 1.1),
        ("time_clock_dial", (-1.4, -3.5, 0.2), 1.35),
        ("storm_pylon", (1.8, -3.5, 1.0), 1.15),
        ("gravity_vortex_core", (4.6, -3.5, 0.9), 1.25),
    ]
    for name, pos, sc in layout:
        glb = os.path.join(OUT_DIR, f"{name}.glb")
        bpy.ops.import_scene.gltf(filepath=glb)
        for obj in bpy.context.selected_objects:
            obj.location = Vector(pos)
            obj.scale = Vector((sc, sc, sc))
            if name in ("phoenix_feather", "spirit_wisp"):
                obj.rotation_euler = (0.0, 0.0, math.radians(-40.0))

    cam_data = bpy.data.cameras.new("Cam")
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = Vector((0.0, -14.2, 8.8))
    cam_obj.rotation_euler = (math.radians(58.0), 0.0, 0.0)
    bpy.context.scene.camera = cam_obj

    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "VERTEX"
    sc.world = bpy.data.worlds.new("W")
    sc.world.color = (0.14, 0.17, 0.24)
    sc.render.resolution_x = 1600
    sc.render.resolution_y = 920
    sc.render.filepath = os.path.join(PREVIEW_DIR, "vfx_mage_batch3_plate.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    build_ice_cage()
    build_ice_crescent_blade()
    build_spirit_wisp()
    build_phoenix_feather()
    build_star_crystal_3d()
    build_time_clock_dial()
    build_storm_pylon()
    build_gravity_vortex_core()
    render_preview_plate()
