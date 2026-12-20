"""
Build 6 stylized 3D VFX GLB meshes for Barbarian (Chiến Binh Rìu) skills in Blender 5.3.1:
  1. barb_war_axe.glb         - Brutal double-bladed Barbarian war-greataxe w/ molten crimson edges & spiked pommel
  2. barb_blood_moon.glb      - Blazing obsidian-crimson Blood Moon totem crest w/ forged solar horns
  3. barb_rage_horns.glb      - Swept twin berserker war-bull rage horns & iron brow crest (+Y = Godot -Z)
  4. barb_war_drum.glb        - Tribal Barbarian War Drum w/ iron-banded oak barrel, painted hide head & X-rack
  5. barb_earth_spire.glb     - Jagged tectonic basalt-and-magma rock spire w/ glowing lava seams (z=0..1)
  6. barb_beast_claw_arc.glb  - 3 curved sculpted crescent beast-claw slash blades fanning forward (+Y = Godot -Z)

Coordinate convention:
  Blender (X, Y, Z) -> Godot (X, Z, -Y)
  Blender +Y -> Godot -Z (forward); Blender +Z -> Godot +Y (up)
Run:
  blender --background --factory-startup --python tools/blender/build_barb_vfx.py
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


def add_loft(bm, vcol_layer, rings, colors, cap_start=True, cap_end=True):
    uv_layer = bm.loops.layers.uv.verify()
    n_rings = len(rings)
    n_seg = len(rings[0])
    ring_verts = [[bm.verts.new(p) for p in ring] for ring in rings]
    for r in range(n_rings - 1):
        v0 = r / max(1, n_rings - 1)
        v1 = (r + 1) / max(1, n_rings - 1)
        c0 = lin(colors[r])
        c1 = lin(colors[r + 1])
        for s in range(n_seg):
            sn = (s + 1) % n_seg
            vs = [ring_verts[r][s], ring_verts[r][sn], ring_verts[r + 1][sn], ring_verts[r + 1][s]]
            try:
                f = bm.faces.new(vs)
            except ValueError:
                continue
            u0, u1 = s / n_seg, (s + 1) / n_seg
            for loop, uv, c in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], [c0, c0, c1, c1]):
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


def finalize_and_export(name, bm):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    if "Col" in mesh.color_attributes:
        mesh.color_attributes.active_color = mesh.color_attributes["Col"]
        mesh.color_attributes.render_color_index = mesh.color_attributes.find("Col")
    mesh.polygons.foreach_set("use_smooth", [False] * len(mesh.polygons))

    mat = bpy.data.materials.new(name + "_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    vcol = nt.nodes.new("ShaderNodeVertexColor")
    vcol.layer_name = "Col"
    nt.links.new(vcol.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.38
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    mesh.materials.append(mat)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)

    tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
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
    print(f"[BARB]   {name:28s} | tris={tris:4d} verts={len(mesh.vertices):4d} -> {out_path}")


# ------------------------------------------------------------------------------
# 1. BARBARIAN WAR AXE (vertical haft along +Z, centered around 0, blades +-X)
# ------------------------------------------------------------------------------
def build_war_axe():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Heavy wrapped timber & iron haft from z=-0.62 to z=+0.58
    h_specs = [
        (-0.66, 0.008, (0.76, 0.46, 0.20)),
        (-0.54, 0.068, (0.58, 0.34, 0.16)),
        (-0.46, 0.044, (0.28, 0.16, 0.10)),
        ( 0.08, 0.048, (0.34, 0.20, 0.12)),
        ( 0.24, 0.072, (0.64, 0.38, 0.18)),
        ( 0.42, 0.064, (0.24, 0.22, 0.26)),
        ( 0.62, 0.006, (0.98, 0.42, 0.16)),
    ]
    h_rings = [[Vector((math.cos(a) * r, math.sin(a) * r, z)) for a in [i * math.tau / 6 for i in range(6)]] for z, r, _ in h_specs]
    add_loft(bm, vcol, h_rings, [c for _, _, c in h_specs])

    # Twin sweeping bearded axe blades extending +-X with molten crimson cutting arcs
    for sgn in (-1.0, 1.0):
        # Loft from collar (x=0.05) out to razor edge (x=0.52)
        b_specs = [
            (0.05, 0.24, 0.42, 0.048, (0.24, 0.22, 0.26)),
            (0.20, 0.18, 0.48, 0.052, (0.34, 0.26, 0.28)),
            (0.38, 0.08, 0.56, 0.036, (0.86, 0.24, 0.12)),
            (0.52, 0.02, 0.60, 0.006, (1.00, 0.68, 0.22)),
        ]
        b_rings, b_cols = [], []
        for x, z_lo, z_hi, ty, col in b_specs:
            zm = 0.5 * (z_lo + z_hi)
            b_rings.append([
                Vector((sgn * x,  0.0, z_hi)),
                Vector((sgn * x,   ty, zm)),
                Vector((sgn * x,  0.0, z_lo)),
                Vector((sgn * x,  -ty, zm)),
            ])
            b_cols.append(col)
        add_loft(bm, vcol, b_rings, b_cols)

    finalize_and_export("barb_war_axe", bm)


# ------------------------------------------------------------------------------
# 2. BARBARIAN BLOOD MOON (vertical disc in XZ plane facing -Y/+Y, radius ~1.0)
# ------------------------------------------------------------------------------
def build_blood_moon():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Faceted glowing crimson-obsidian Blood Moon disc in XZ plane (Blender Y = thickness)
    n_seg = 16
    r_core = 0.78
    m_rings = [
        [Vector((math.cos(a) * 0.01, -0.14, math.sin(a) * 0.01)) for a in [i * math.tau / n_seg for i in range(n_seg)]],
        [Vector((math.cos(a) * 0.52, -0.11, math.sin(a) * 0.52)) for a in [i * math.tau / n_seg for i in range(n_seg)]],
        [Vector((math.cos(a) * r_core, 0.0, math.sin(a) * r_core)) for a in [i * math.tau / n_seg for i in range(n_seg)]],
        [Vector((math.cos(a) * 0.52,  0.11, math.sin(a) * 0.52)) for a in [i * math.tau / n_seg for i in range(n_seg)]],
        [Vector((math.cos(a) * 0.01,  0.14, math.sin(a) * 0.01)) for a in [i * math.tau / n_seg for i in range(n_seg)]],
    ]
    m_cols = [(1.00, 0.46, 0.16), (0.86, 0.14, 0.12), (0.28, 0.06, 0.10), (0.86, 0.14, 0.12), (1.00, 0.46, 0.16)]
    add_loft(bm, vcol, m_rings, m_cols, cap_start=False, cap_end=False)

    # Forged obsidian-iron spiked halo ring + 12 jagged solar blood-horns
    r_in, r_out = 0.84, 0.98
    t_rings, t_cols = [], []
    for i in range(n_seg + 1):
        ang = (i % n_seg) * math.tau / n_seg
        ca, sa = math.cos(ang), math.sin(ang)
        rm = 0.5 * (r_in + r_out)
        t_rings.append([
            Vector((ca * r_out, 0.0,  sa * r_out)),
            Vector((ca * rm,    0.09, sa * rm)),
            Vector((ca * r_in,  0.0,  sa * r_in)),
            Vector((ca * rm,   -0.09, sa * rm)),
        ])
        t_cols.append((0.18, 0.10, 0.14) if i % 2 == 0 else (0.84, 0.20, 0.14))
    add_loft(bm, vcol, t_rings, t_cols, cap_start=False, cap_end=False)

    for i in range(12):
        ang = i * math.tau / 12.0
        rad = Vector((math.cos(ang), 0.0, math.sin(ang)))
        tan = Vector((-math.sin(ang), 0.0, math.cos(ang)))
        long_ray = (i % 3 == 0)
        p0 = rad * 0.94
        p1 = rad * (1.42 if long_ray else 1.22)
        w = 0.10 if long_ray else 0.075
        sp = [
            [p0 + tan * w, p0 + Vector((0, 0.07, 0)), p0 - tan * w, p0 - Vector((0, 0.07, 0))],
            [p1 + tan * 0.008, p1 + Vector((0, 0.008, 0)), p1 - tan * 0.008, p1 - Vector((0, 0.008, 0))],
        ]
        add_loft(bm, vcol, sp, [(0.30, 0.08, 0.10), (1.00, 0.52, 0.16) if long_ray else (0.92, 0.18, 0.14)])

    finalize_and_export("barb_blood_moon", bm)


# ------------------------------------------------------------------------------
# 3. BARBARIAN RAGE HORNS (swept war-bull horns curving forward +Y = Godot -Z)
# ------------------------------------------------------------------------------
def build_rage_horns():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Central iron-crimson brow crest
    c_specs = [
        (-0.18, 0.06, 0.12, (0.24, 0.14, 0.16)),
        ( 0.04, 0.24, 0.18, (0.58, 0.18, 0.14)),
        ( 0.22, 0.18, 0.12, (0.94, 0.34, 0.14)),
        ( 0.38, 0.01, 0.01, (1.00, 0.78, 0.32)),
    ]
    c_rings = [[Vector((wx, y, 0)), Vector((0, y, wz)), Vector((-wx, y, 0)), Vector((0, y, -wz))] for y, wx, wz, _ in c_specs]
    add_loft(bm, vcol, c_rings, [c for _, _, _, c in c_specs])

    # Swept twin berserker horns curving outward then forward (+Y) & upward (+Z)
    for sgn in (-1.0, 1.0):
        # (x, y, z, radius, col)
        pts = [
            (sgn * 0.16,  0.00, 0.02, 0.13, (0.22, 0.16, 0.14)),
            (sgn * 0.44, -0.06, 0.08, 0.11, (0.38, 0.22, 0.16)),
            (sgn * 0.72,  0.08, 0.20, 0.09, (0.76, 0.24, 0.14)),
            (sgn * 0.84,  0.34, 0.36, 0.065, (0.96, 0.42, 0.16)),
            (sgn * 0.74,  0.64, 0.50, 0.036, (1.00, 0.68, 0.24)),
            (sgn * 0.58,  0.86, 0.58, 0.006, (1.00, 0.92, 0.58)),
        ]
        h_rings, h_cols = [], []
        for idx, (px, py, pz, r, col) in enumerate(pts):
            c = Vector((px, py, pz))
            p_prev = Vector(pts[max(0, idx - 1)][:3])
            p_next = Vector(pts[min(len(pts) - 1, idx + 1)][:3])
            fwd = (p_next - p_prev).normalized()
            ref = Vector((0, 0, 1)) if abs(fwd.z) < 0.9 else Vector((1, 0, 0))
            u = fwd.cross(ref).normalized()
            v = fwd.cross(u).normalized()
            h_rings.append([c + (u * math.cos(a) + v * math.sin(a)) * r for a in [k * math.tau / 6 for k in range(6)]])
            h_cols.append(col)
        add_loft(bm, vcol, h_rings, h_cols)

    finalize_and_export("barb_rage_horns", bm)


# ------------------------------------------------------------------------------
# 4. BARBARIAN WAR DRUM (tribal barrel drum on X-rack, base z=0 -> top z=1.55)
# ------------------------------------------------------------------------------
def build_war_drum():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Bulging oak barrel drum body (z=0.35..1.42) with forged iron bands
    n_seg = 12
    d_specs = [
        (0.35, 0.62, (0.28, 0.16, 0.09)),
        (0.45, 0.72, (0.22, 0.22, 0.26)),  # bottom iron band
        (0.52, 0.70, (0.42, 0.24, 0.12)),
        (0.88, 0.84, (0.48, 0.26, 0.13)),  # belly
        (1.22, 0.78, (0.40, 0.22, 0.11)),
        (1.30, 0.84, (0.24, 0.24, 0.28)),  # top iron rim
        (1.42, 0.82, (0.72, 0.54, 0.30)),  # hide rim
        (1.45, 0.64, (0.90, 0.72, 0.42)),  # taut drumhead outer
        (1.47, 0.32, (0.94, 0.30, 0.14)),  # painted crimson war spiral
        (1.48, 0.02, (1.00, 0.66, 0.22)),  # glowing war totem center
    ]
    d_rings = [[Vector((math.cos(a) * r, math.sin(a) * r, z)) for a in [i * math.tau / n_seg for i in range(n_seg)]] for z, r, _ in d_specs]
    add_loft(bm, vcol, d_rings, [c for _, _, c in d_specs])

    # 4 heavy timber support legs + forged horn finials around barrel
    for k in range(4):
        ang = k * math.pi * 0.5 + math.pi * 0.25
        rad = Vector((math.cos(ang), math.sin(ang), 0.0))
        tan = Vector((-math.sin(ang), math.cos(ang), 0.0))
        l_pts = [
            (rad * 1.05 + Vector((0, 0, 0.00)), 0.09, (0.26, 0.15, 0.08)),
            (rad * 0.86 + Vector((0, 0, 0.72)), 0.08, (0.36, 0.20, 0.10)),
            (rad * 0.84 + Vector((0, 0, 1.38)), 0.075, (0.24, 0.24, 0.28)),
            (rad * 0.94 + Vector((0, 0, 1.66)), 0.015, (0.96, 0.58, 0.20)),
        ]
        l_rings, l_cols = [], []
        for c, r, col in l_pts:
            l_rings.append([c + (rad * math.cos(a) + tan * math.sin(a)) * r for a in [i * math.tau / 4 for i in range(4)]])
            l_cols.append(col)
        add_loft(bm, vcol, l_rings, l_cols)

    finalize_and_export("barb_war_drum", bm)


# ------------------------------------------------------------------------------
# 5. BARBARIAN EARTH SPIRE (jagged tectonic basalt-magma spire z=0..1)
# ------------------------------------------------------------------------------
def build_earth_spire():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Angular basalt-and-magma spire (z=0..1.0)
    n_seg = 6
    specs = [
        (0.00, 0.42,  0.00,  0.00, 0.0, (0.86, 0.26, 0.10)),
        (0.18, 0.38,  0.03, -0.02, 0.2, (0.32, 0.22, 0.18)),
        (0.46, 0.30, -0.04,  0.03, 0.5, (0.26, 0.20, 0.18)),
        (0.74, 0.18,  0.02,  0.04, 0.7, (0.58, 0.24, 0.14)),
        (1.02, 0.01,  0.00,  0.06, 0.9, (1.00, 0.58, 0.18)),
    ]
    rings, cols = [], []
    for z, r, ox, oy, twist, col in specs:
        rings.append([Vector((ox + math.cos(a + twist) * r * (1.18 if i % 2 == 0 else 0.82),
                              oy + math.sin(a + twist) * r * (1.18 if i % 2 == 0 else 0.82), z))
                      for i, a in enumerate([k * math.tau / n_seg for k in range(n_seg)])])
        cols.append(col)
    add_loft(bm, vcol, rings, cols)

    # 3 secondary magma-veined rock teeth at base
    for i in range(3):
        ang = i * math.tau / 3.0 + 0.4
        rad = Vector((math.cos(ang), math.sin(ang), 0.0))
        tan = Vector((-math.sin(ang), math.cos(ang), 0.0))
        b = rad * 0.26
        t = rad * 0.46 + Vector((0, 0, 0.54))
        s_rings = [
            [b + rad * 0.16, b + tan * 0.16, b - rad * 0.14, b - tan * 0.16],
            [t + rad * 0.01, t + tan * 0.01, t - rad * 0.01, t - tan * 0.01],
        ]
        add_loft(bm, vcol, s_rings, [(0.28, 0.20, 0.16), (0.98, 0.46, 0.16)])

    finalize_and_export("barb_earth_spire", bm)


# ------------------------------------------------------------------------------
# 6. BARBARIAN BEAST CLAW ARC (3 sculpted crescent claw slash blades in XY plane)
# ------------------------------------------------------------------------------
def build_beast_claw_arc():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # 3 parallel curved crescent claw trails arching across +Y (= Godot -Z)
    for idx, (r_arc, z_off, w_fac) in enumerate([
        (0.76, -0.14, 0.85),
        (1.00,  0.00, 1.12),
        (1.24,  0.14, 0.85),
    ]):
        n_steps = 8
        c_rings, c_cols = [], []
        for s in range(n_steps):
            u = s / (n_steps - 1)
            ang = -math.radians(66.0) + u * math.radians(132.0)
            sin_taper = math.sin(u * math.pi)
            hw = (0.11 * w_fac) * (0.18 + 0.82 * sin_taper)
            ht = (0.045 * w_fac) * (0.20 + 0.80 * sin_taper)
            rad = Vector((math.sin(ang), math.cos(ang), 0.0))
            c = rad * r_arc + Vector((0.0, 0.0, z_off))
            c_rings.append([
                c + rad * hw,
                c + Vector((0, 0, ht)),
                c - rad * hw,
                c - Vector((0, 0, ht)),
            ])
            # Crimson dark tail -> blazing molten orange-gold center -> razor bright tip
            if u < 0.25 or u > 0.82:
                c_cols.append((0.52, 0.08, 0.08))
            elif u < 0.55:
                c_cols.append((0.96, 0.24, 0.12))
            else:
                c_cols.append((1.00, 0.68, 0.22))
        add_loft(bm, vcol, c_rings, c_cols)

    finalize_and_export("barb_beast_claw_arc", bm)


if __name__ == "__main__":
    build_war_axe()
    build_blood_moon()
    build_rage_horns()
    build_war_drum()
    build_earth_spire()
    build_beast_claw_arc()
    print("[BARB] ALL 6 STYLIZED 3D VFX GLBS EXPORTED SUCCESSFULLY!")
