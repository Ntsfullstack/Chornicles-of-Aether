"""
Build 6 stylized 3D VFX GLB meshes for Rogue (Sát Thủ) skills in Blender 5.3.1:
  1. rogue_wind_kunai.glb       - Sleek silver-cyan wind throwing kunai w/ beveled fuller & ring pommel
  2. rogue_shadow_dagger.glb    - Wicked curved obsidian-violet assassin kukri w/ crescent guard & rune gem
  3. rogue_viper_fang.glb       - Curved twin-barbed emerald-violet viper fang / venom dart
  4. rogue_shadow_shackle.glb   - Octagonal dark-obsidian & amethyst shadow shackle collar w/ inward spikes
  5. rogue_plague_petal.glb     - Cupped 3D exotic plague-lotus petal w/ midrib vein & spiked curl tip
  6. rogue_snare_stake.glb      - Faceted iron & cyan-crystal assassin trap anchor stake

Coordinate convention:
  Blender (X, Y, Z) -> Godot (X, Z, -Y)
  Blender +Y -> Godot -Z (forward); Blender +Z -> Godot +Y (up)
Run:
  blender --background --factory-startup --python tools/blender/build_rogue_vfx.py
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(PROJECT_ROOT, "assets", "vfx", "custom")
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def lin(col):
    return (col[0] ** 2.2, col[1] ** 2.2, col[2] ** 2.2)


def set_vcol(bm, layer, face, col):
    lc = lin(col)
    rgba = (lc[0], lc[1], lc[2], 1.0)
    for loop in face.loops:
        loop[layer] = rgba


def add_loft(bm, vcol_layer, rings, colors, cap_start=True, cap_end=True, uv_v_start=0.0, uv_v_end=1.0):
    uv_layer = bm.loops.layers.uv.verify()
    n_rings = len(rings)
    n_seg = len(rings[0])
    ring_verts = [[bm.verts.new(p) for p in ring] for ring in rings]
    for r in range(n_rings - 1):
        v0 = uv_v_start + (uv_v_end - uv_v_start) * (r / max(1, n_rings - 1))
        v1 = uv_v_start + (uv_v_end - uv_v_start) * ((r + 1) / max(1, n_rings - 1))
        c0 = lin(colors[r])
        c1 = lin(colors[r + 1])
        for s in range(n_seg):
            sn = (s + 1) % n_seg
            vs = [ring_verts[r][s], ring_verts[r][sn], ring_verts[r + 1][sn], ring_verts[r + 1][s]]
            try:
                f = bm.faces.new(vs)
            except ValueError:
                continue
            u0 = s / n_seg
            u1 = (s + 1) / n_seg
            uvs = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
            cs = [c0, c0, c1, c1]
            for loop, uv, c in zip(f.loops, uvs, cs):
                loop[uv_layer].uv = uv
                loop[vcol_layer] = (c[0], c[1], c[2], 1.0)
    if cap_start and n_seg >= 3:
        try:
            f = bm.faces.new(list(reversed(ring_verts[0])))
            set_vcol(bm, vcol_layer, f, colors[0])
        except ValueError:
            pass
    if cap_end and n_seg >= 3:
        try:
            f = bm.faces.new(ring_verts[-1])
            set_vcol(bm, vcol_layer, f, colors[-1])
        except ValueError:
            pass


def add_box(bm, vcol_layer, center, size, col, rot_euler=(0.0, 0.0, 0.0)):
    uv_layer = bm.loops.layers.uv.verify()
    mat = Matrix.Translation(Vector(center)) @ Euler(rot_euler, 'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = set(res["verts"])
    for f in bm.faces:
        if all(v in verts for v in f.verts):
            set_vcol(bm, vcol_layer, f, col)
            for idx, loop in enumerate(f.loops):
                loop[uv_layer].uv = ((idx in (1, 2)) * 1.0, (idx >= 2) * 1.0)


def finalize_and_export(name, bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    mat = bpy.data.materials.new(name + "_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.35
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mesh.materials.append(mat)
    if "Col" in mesh.color_attributes:
        mesh.color_attributes.active_color = mesh.color_attributes["Col"]
        mesh.color_attributes.render_color_index = mesh.color_attributes.find("Col")
    mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
    verts = len(mesh.vertices)
    out_path = os.path.join(OUT_DIR, f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_texcoords=True,
        export_normals=True,
    )
    print(f"[ROGUE] {name:28s} | tris={tris:4d} verts={verts:4d} -> {out_path}")


# ------------------------------------------------------------------------------
# 1. ROGUE WIND KUNAI (pointing +Y = Godot -Z, length ~1.0, centered at origin)
# ------------------------------------------------------------------------------
def build_wind_kunai():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Diamond-profile kunai blade from y=-0.12 to y=+0.58 (tip)
    blade_profile = [
        (-0.12, 0.055, 0.032, (0.28, 0.44, 0.62)),
        ( 0.00, 0.145, 0.048, (0.52, 0.84, 0.96)),
        ( 0.14, 0.185, 0.052, (0.72, 0.96, 1.00)),
        ( 0.34, 0.115, 0.036, (0.86, 0.99, 1.00)),
        ( 0.56, 0.004, 0.004, (1.00, 1.00, 1.00)),
    ]
    rings, cols = [], []
    for y, wx, wz, col in blade_profile:
        rings.append([
            Vector(( wx, y, 0.0)),
            Vector(( 0.0, y,  wz)),
            Vector((-wx, y, 0.0)),
            Vector(( 0.0, y, -wz)),
        ])
        cols.append(col)
    add_loft(bm, vcol, rings, cols, cap_start=True, cap_end=True)

    # Swept silver-gold twin guard wings at y=-0.10
    for sgn in (-1.0, 1.0):
        w_rings = [
            [Vector((sgn * 0.04, -0.06,  0.03)), Vector((sgn * 0.04, -0.14,  0.03)),
             Vector((sgn * 0.04, -0.14, -0.03)), Vector((sgn * 0.04, -0.06, -0.03))],
            [Vector((sgn * 0.17, -0.09,  0.02)), Vector((sgn * 0.17, -0.17,  0.02)),
             Vector((sgn * 0.17, -0.17, -0.02)), Vector((sgn * 0.17, -0.09, -0.02))],
            [Vector((sgn * 0.25, -0.18,  0.006)), Vector((sgn * 0.24, -0.21,  0.006)),
             Vector((sgn * 0.24, -0.21, -0.006)), Vector((sgn * 0.25, -0.18, -0.006))],
        ]
        add_loft(bm, vcol, w_rings, [(0.24, 0.34, 0.48), (0.42, 0.72, 0.90), (0.85, 0.98, 1.00)])

    # Handle shaft from y=-0.12 to y=-0.36
    h_rings = []
    h_cols = []
    for y, r, col in [
        (-0.12, 0.042, (0.20, 0.26, 0.36)),
        (-0.24, 0.034, (0.15, 0.20, 0.30)),
        (-0.36, 0.040, (0.26, 0.38, 0.52)),
    ]:
        h_rings.append([Vector((math.cos(a) * r, y, math.sin(a) * r)) for a in [i * math.tau / 6 for i in range(6)]])
        h_cols.append(col)
    add_loft(bm, vcol, h_rings, h_cols)

    # Octagonal ring pommel at y=-0.46
    ring_c = Vector((0.0, -0.45, 0.0))
    n_seg = 8
    r_maj, r_min = 0.095, 0.024
    torus_rings = []
    torus_cols = []
    for i in range(n_seg + 1):
        ang = (i % n_seg) * math.tau / n_seg
        radial = Vector((math.cos(ang), math.sin(ang), 0.0))
        c = ring_c + radial * r_maj
        sec = []
        for j in range(4):
            a2 = j * math.tau / 4.0 + math.pi * 0.25
            off = radial * (math.cos(a2) * r_min) + Vector((0.0, 0.0, math.sin(a2) * r_min))
            sec.append(c + off)
        torus_rings.append(sec)
        torus_cols.append((0.46, 0.80, 0.96) if i % 2 == 0 else (0.30, 0.52, 0.72))
    add_loft(bm, vcol, torus_rings, torus_cols, cap_start=False, cap_end=False)

    finalize_and_export("rogue_wind_kunai", bm)


# ------------------------------------------------------------------------------
# 2. ROGUE SHADOW DAGGER (curved obsidian-violet assassin kukri, +Y = Godot -Z)
# ------------------------------------------------------------------------------
def build_shadow_dagger():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Wicked curved kukri blade with razor violet edge & obsidian spine
    # (y, x_center, half_width, half_thick, col)
    specs = [
        (-0.10,  0.00, 0.075, 0.036, (0.14, 0.08, 0.24)),
        ( 0.04,  0.02, 0.135, 0.046, (0.28, 0.12, 0.48)),
        ( 0.18,  0.07, 0.175, 0.048, (0.50, 0.20, 0.82)),
        ( 0.34,  0.06, 0.155, 0.042, (0.74, 0.34, 1.00)),
        ( 0.48, -0.02, 0.082, 0.026, (0.90, 0.56, 1.00)),
        ( 0.60, -0.10, 0.005, 0.005, (1.00, 0.86, 1.00)),
    ]
    rings, cols = [], []
    for y, xc, wx, wz, col in specs:
        # Asymmetric diamond: cutting edge toward -X (brighter curve), thick spine toward +X
        rings.append([
            Vector((xc + wx * 0.65, y,  0.0)),
            Vector((xc + wx * 0.15, y,  wz)),
            Vector((xc - wx * 1.15, y,  0.0)),
            Vector((xc + wx * 0.15, y, -wz)),
        ])
        cols.append(col)
    add_loft(bm, vcol, rings, cols, cap_start=True, cap_end=True)

    # Dorsal notch hook on spine
    h_rings = [
        [Vector((0.12, 0.22,  0.022)), Vector((0.12, 0.30,  0.022)),
         Vector((0.12, 0.30, -0.022)), Vector((0.12, 0.22, -0.022))],
        [Vector((0.24, 0.18,  0.006)), Vector((0.24, 0.22,  0.006)),
         Vector((0.24, 0.22, -0.006)), Vector((0.24, 0.18, -0.006))],
    ]
    add_loft(bm, vcol, h_rings, [(0.36, 0.14, 0.62), (0.86, 0.44, 1.00)])

    # Twin-horned crescent handguard at y=-0.10
    for sgn in (-1.0, 1.0):
        g_rings = [
            [Vector((0.0, -0.08,  0.036)), Vector((0.0, -0.15,  0.036)),
             Vector((0.0, -0.15, -0.036)), Vector((0.0, -0.08, -0.036))],
            [Vector((sgn * 0.16, -0.08,  0.026)), Vector((sgn * 0.16, -0.14,  0.026)),
             Vector((sgn * 0.16, -0.14, -0.026)), Vector((sgn * 0.16, -0.08, -0.026))],
            [Vector((sgn * 0.26,  0.00,  0.008)), Vector((sgn * 0.25, -0.04,  0.008)),
             Vector((sgn * 0.25, -0.04, -0.008)), Vector((sgn * 0.26,  0.00, -0.008))],
        ]
        add_loft(bm, vcol, g_rings, [(0.16, 0.08, 0.28), (0.44, 0.18, 0.72), (0.88, 0.52, 1.00)])

    # Handle + amethyst pommel gem
    p_specs = [
        (-0.12, 0.044, (0.14, 0.08, 0.24)),
        (-0.28, 0.036, (0.10, 0.06, 0.18)),
        (-0.36, 0.068, (0.64, 0.26, 0.96)),
        (-0.46, 0.006, (1.00, 0.76, 1.00)),
    ]
    p_rings = [[Vector((math.cos(a) * r, y, math.sin(a) * r)) for a in [i * math.tau / 6 for i in range(6)]] for y, r, _ in p_specs]
    add_loft(bm, vcol, p_rings, [c for _, _, c in p_specs])

    finalize_and_export("rogue_shadow_dagger", bm)


# ------------------------------------------------------------------------------
# 3. ROGUE VIPER FANG (serrated emerald-purple venom dart/fang, +Y = Godot -Z)
# ------------------------------------------------------------------------------
def build_viper_fang():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Curved toxic fang body from y=-0.42 to y=+0.58
    specs = [
        (-0.42,  0.00, 0.015, 0.015, (0.20, 0.10, 0.34)),
        (-0.22,  0.00, 0.085, 0.044, (0.28, 0.16, 0.46)),
        (-0.02,  0.02, 0.145, 0.056, (0.20, 0.58, 0.26)),
        ( 0.18,  0.05, 0.130, 0.048, (0.34, 0.88, 0.24)),
        ( 0.38,  0.01, 0.075, 0.032, (0.62, 1.00, 0.30)),
        ( 0.58, -0.07, 0.004, 0.004, (0.90, 1.00, 0.62)),
    ]
    rings, cols = [], []
    for y, xc, wx, wz, col in specs:
        rings.append([
            Vector((xc + wx, y, 0.0)),
            Vector((xc,      y,  wz)),
            Vector((xc - wx, y, 0.0)),
            Vector((xc,      y, -wz)),
        ])
        cols.append(col)
    add_loft(bm, vcol, rings, cols, cap_start=True, cap_end=True)

    # Twin swept viper barbs near base
    for sgn in (-1.0, 1.0):
        b_rings = [
            [Vector((sgn * 0.06, -0.02,  0.026)), Vector((sgn * 0.06, -0.14,  0.026)),
             Vector((sgn * 0.06, -0.14, -0.026)), Vector((sgn * 0.06, -0.02, -0.026))],
            [Vector((sgn * 0.22, -0.18,  0.016)), Vector((sgn * 0.20, -0.26,  0.016)),
             Vector((sgn * 0.20, -0.26, -0.016)), Vector((sgn * 0.22, -0.18, -0.016))],
            [Vector((sgn * 0.30, -0.34,  0.005)), Vector((sgn * 0.28, -0.38,  0.005)),
             Vector((sgn * 0.28, -0.38, -0.005)), Vector((sgn * 0.30, -0.34, -0.005))],
        ]
        add_loft(bm, vcol, b_rings, [(0.34, 0.16, 0.54), (0.36, 0.84, 0.26), (0.76, 1.00, 0.42)])

    finalize_and_export("rogue_viper_fang", bm)


# ------------------------------------------------------------------------------
# 4. ROGUE SHADOW SHACKLE (octagonal spiked collar in XY plane, radius ~1.0)
# ------------------------------------------------------------------------------
def build_shadow_shackle():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Octagonal beveled collar ring (radius 0.88..1.06, height z=-0.16..+0.16)
    n_seg = 16
    r_in, r_out, hz = 0.84, 1.04, 0.16
    torus_rings, torus_cols = [], []
    for i in range(n_seg + 1):
        ang = (i % n_seg) * math.tau / n_seg
        ca, sa = math.cos(ang), math.sin(ang)
        rm = 0.5 * (r_in + r_out)
        # Beveled hexagon-ish cross section
        sec = [
            Vector((ca * r_out, sa * r_out,  0.0)),
            Vector((ca * rm,    sa * rm,     hz)),
            Vector((ca * r_in,  sa * r_in,   hz * 0.55)),
            Vector((ca * r_in,  sa * r_in,  -hz * 0.55)),
            Vector((ca * rm,    sa * rm,    -hz)),
        ]
        torus_rings.append(sec)
        torus_cols.append((0.18, 0.10, 0.30) if i % 2 == 0 else (0.58, 0.24, 0.94))
    add_loft(bm, vcol, torus_rings, torus_cols, cap_start=False, cap_end=False)

    # 8 inward-pointing amethyst locking spikes + 4 outer chain lugs
    for i in range(8):
        ang = i * math.tau / 8.0
        rad_dir = Vector((math.cos(ang), math.sin(ang), 0.0))
        tan_dir = Vector((-math.sin(ang), math.cos(ang), 0.0))
        # Inward spike
        base_c = rad_dir * (r_in + 0.03)
        tip_c = rad_dir * (r_in - 0.30)
        sp_rings = [
            [base_c + tan_dir * 0.09, base_c + Vector((0, 0, 0.09)),
             base_c - tan_dir * 0.09, base_c - Vector((0, 0, 0.09))],
            [tip_c + tan_dir * 0.008, tip_c + Vector((0, 0, 0.008)),
             tip_c - tan_dir * 0.008, tip_c - Vector((0, 0, 0.008))],
        ]
        add_loft(bm, vcol, sp_rings, [(0.42, 0.16, 0.74), (0.92, 0.56, 1.00)])
        # Outer armored lug on every second segment
        if i % 2 == 0:
            lug_c = rad_dir * (r_out + 0.10)
            add_box(bm, vcol, lug_c, (0.24, 0.24, 0.28), (0.30, 0.14, 0.52), (0.0, 0.0, ang))

    finalize_and_export("rogue_shadow_shackle", bm)


# ------------------------------------------------------------------------------
# 5. ROGUE PLAGUE PETAL (base at 0, extends along +Y = Godot -Z, length 1.0)
# ------------------------------------------------------------------------------
def build_plague_petal():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Cupped 3D exotic toxic lotus petal with raised midrib & curled spiked tip
    # (y, half_w, z_center, z_edge, thick, col)
    rows = [
        (0.00, 0.09, 0.00, 0.03, 0.036, (0.22, 0.08, 0.36)),
        (0.22, 0.22, 0.06, 0.13, 0.034, (0.44, 0.14, 0.66)),
        (0.50, 0.28, 0.10, 0.18, 0.030, (0.68, 0.22, 0.86)),
        (0.76, 0.20, 0.08, 0.14, 0.022, (0.42, 0.86, 0.36)),
        (0.92, 0.08, 0.02, 0.05, 0.014, (0.68, 1.00, 0.36)),
        (1.04, 0.006, -0.05, -0.05, 0.005, (0.92, 1.00, 0.62)),
    ]
    rings, cols = [], []
    for y, hw, zc, ze, th, col in rows:
        rings.append([
            Vector(( hw, y, ze)),
            Vector(( 0.0, y, zc + th)),
            Vector((-hw, y, ze)),
            Vector(( 0.0, y, zc - th)),
        ])
        cols.append(col)
    add_loft(bm, vcol, rings, cols, cap_start=True, cap_end=True)

    finalize_and_export("rogue_plague_petal", bm)


# ------------------------------------------------------------------------------
# 6. ROGUE SNARE STAKE (base z=0 -> top z=1.0, Blender +Z = Godot +Y up)
# ------------------------------------------------------------------------------
def build_snare_stake():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Faceted dark-iron stake body + glowing cyan crystal crown
    specs = [
        (0.00, 0.16, (0.14, 0.18, 0.26)),
        (0.18, 0.13, (0.20, 0.26, 0.36)),
        (0.52, 0.09, (0.24, 0.34, 0.46)),
        (0.62, 0.15, (0.34, 0.72, 0.90)),
        (0.78, 0.12, (0.56, 0.94, 1.00)),
        (1.02, 0.006, (0.94, 1.00, 1.00)),
    ]
    rings = [[Vector((math.cos(a) * r, math.sin(a) * r, z)) for a in [i * math.tau / 6 for i in range(6)]] for z, r, _ in specs]
    add_loft(bm, vcol, rings, [c for _, _, c in specs], cap_start=True, cap_end=True)

    # 3 iron anchor fins at base
    for i in range(3):
        ang = i * math.tau / 3.0
        d = Vector((math.cos(ang), math.sin(ang), 0.0))
        t = Vector((-math.sin(ang), math.cos(ang), 0.0))
        f_rings = [
            [d * 0.10 + t * 0.03 + Vector((0, 0, 0.02)), d * 0.10 - t * 0.03 + Vector((0, 0, 0.02)),
             d * 0.10 - t * 0.03 + Vector((0, 0, 0.32)), d * 0.10 + t * 0.03 + Vector((0, 0, 0.32))],
            [d * 0.26 + t * 0.01 + Vector((0, 0, 0.00)), d * 0.26 - t * 0.01 + Vector((0, 0, 0.00)),
             d * 0.22 - t * 0.01 + Vector((0, 0, 0.12)), d * 0.22 + t * 0.01 + Vector((0, 0, 0.12))],
        ]
        add_loft(bm, vcol, f_rings, [(0.18, 0.24, 0.34), (0.38, 0.74, 0.92)])

    finalize_and_export("rogue_snare_stake", bm)


if __name__ == "__main__":
    build_wind_kunai()
    build_shadow_dagger()
    build_viper_fang()
    build_shadow_shackle()
    build_plague_petal()
    build_snare_stake()
    print("[ROGUE] ALL 6 STYLIZED 3D VFX GLBS EXPORTED SUCCESSFULLY!")
