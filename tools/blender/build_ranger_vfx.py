"""
Build 6 stylized 3D VFX GLB meshes for Ranger (Cung Thủ) skills in Blender 5.3.1:
  1. ranger_elven_arrow.glb   - Elven wind-arrow (+Y = Godot -Z, len 1.0) w/ leaf broadhead & swept fletching
  2. ranger_heavy_bolt.glb    - Cruciform war-crossbow bolt (+Y = Godot -Z, len 1.0) w/ flanged wings & amber core
  3. ranger_thorn_arrow.glb   - Wild forest briar arrow (+Y = Godot -Z, len 1.0) w/ spiraled emerald thorns
  4. ranger_rune_mine.glb     - Hexagonal bronze-stone hunter rune mine w/ 6 prongs & levitating crystal core
  5. ranger_bear_jaw.glb      - Curved serrated steel hunter bear-trap jaw half w/ 5 metallic fangs (+X side)
  6. ranger_thorn_spire.glb   - Twisted gnarled forest briar tusk / thorny root spire (z=0..1, +Z = Godot +Y)

Coordinate convention:
  Blender (X, Y, Z) -> Godot (X, Z, -Y)
  Blender +Y -> Godot -Z (forward); Blender +Z -> Godot +Y (up)
Run:
  blender --background --factory-startup --python tools/blender/build_ranger_vfx.py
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
    bsdf.inputs["Roughness"].default_value = 0.40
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
    print(f"[RANGER] {name:28s} | tris={tris:4d} verts={len(mesh.vertices):4d} -> {out_path}")


# ------------------------------------------------------------------------------
# 1. RANGER ELVEN ARROW (+Y = Godot -Z, length ~1.0 centered at 0)
# ------------------------------------------------------------------------------
def build_elven_arrow():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Shaft from y=-0.48 to y=+0.24
    s_specs = [
        (-0.48, 0.022, (0.36, 0.24, 0.14)),
        (-0.20, 0.024, (0.48, 0.34, 0.18)),
        ( 0.14, 0.026, (0.78, 0.62, 0.24)),
        ( 0.24, 0.036, (0.94, 0.80, 0.30)),
    ]
    s_rings = [[Vector((math.cos(a) * r, y, math.sin(a) * r)) for a in [i * math.tau / 6 for i in range(6)]] for y, r, _ in s_specs]
    add_loft(bm, vcol, s_rings, [c for _, _, c in s_specs])

    # Leaf-shaped elven emerald-gold broadhead from y=+0.20 to y=+0.56
    h_specs = [
        (0.20, 0.036, 0.024, (0.84, 0.68, 0.24)),
        (0.28, 0.125, 0.038, (0.24, 0.82, 0.42)),
        (0.40, 0.088, 0.028, (0.48, 0.96, 0.56)),
        (0.56, 0.004, 0.004, (0.92, 1.00, 0.82)),
    ]
    h_rings = [[Vector((wx, y, 0)), Vector((0, y, wz)), Vector((-wx, y, 0)), Vector((0, y, -wz))] for y, wx, wz, _ in h_specs]
    add_loft(bm, vcol, h_rings, [c for _, _, _, c in h_specs])

    # 3 swept feathered fletchings near tail (y=-0.48..-0.24)
    for k in range(3):
        ang = k * math.tau / 3.0
        rad = Vector((math.cos(ang), 0.0, math.sin(ang)))
        tan = Vector((-math.sin(ang), 0.0, math.cos(ang)))
        f_rings = [
            [rad * 0.02 + tan * 0.008 + Vector((0, -0.24, 0)), rad * 0.02 - tan * 0.008 + Vector((0, -0.24, 0)),
             rad * 0.02 - tan * 0.008 + Vector((0, -0.46, 0)), rad * 0.02 + tan * 0.008 + Vector((0, -0.46, 0))],
            [rad * 0.115 + tan * 0.005 + Vector((0, -0.34, 0)), rad * 0.115 - tan * 0.005 + Vector((0, -0.34, 0)),
             rad * 0.125 - tan * 0.005 + Vector((0, -0.52, 0)), rad * 0.125 + tan * 0.005 + Vector((0, -0.52, 0))],
        ]
        add_loft(bm, vcol, f_rings, [(0.26, 0.78, 0.44), (0.86, 1.00, 0.66)])

    finalize_and_export("ranger_elven_arrow", bm)


# ------------------------------------------------------------------------------
# 2. RANGER HEAVY CROSSBOW BOLT (+Y = Godot -Z, chunky steel-amber armor piercer)
# ------------------------------------------------------------------------------
def build_heavy_bolt():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Thick flanged shaft from y=-0.45 to y=+0.20
    s_specs = [
        (-0.45, 0.036, (0.28, 0.22, 0.20)),
        (-0.15, 0.042, (0.38, 0.32, 0.28)),
        ( 0.12, 0.046, (0.76, 0.56, 0.22)),
        ( 0.22, 0.062, (0.96, 0.74, 0.26)),
    ]
    s_rings = [[Vector((math.cos(a) * r, y, math.sin(a) * r)) for a in [i * math.tau / 6 for i in range(6)]] for y, r, _ in s_specs]
    add_loft(bm, vcol, s_rings, [c for _, _, c in s_specs])

    # Cruciform steel-amber piercer head from y=+0.18 to y=+0.58
    h_specs = [
        (0.18, 0.055, (0.64, 0.48, 0.22)),
        (0.28, 0.165, (0.92, 0.70, 0.24)),
        (0.42, 0.105, (1.00, 0.86, 0.42)),
        (0.58, 0.005, (1.00, 0.98, 0.84)),
    ]
    h_rings = [[Vector((w, y, 0)), Vector((0, y, w)), Vector((-w, y, 0)), Vector((0, y, -w))] for y, w, _ in h_specs]
    add_loft(bm, vcol, h_rings, [c for _, _, c in h_specs])

    # 4 heavy steel stabilizer fins at tail
    for k in range(4):
        ang = k * math.tau / 4.0 + math.pi * 0.25
        rad = Vector((math.cos(ang), 0.0, math.sin(ang)))
        tan = Vector((-math.sin(ang), 0.0, math.cos(ang)))
        f_rings = [
            [rad * 0.035 + tan * 0.012 + Vector((0, -0.22, 0)), rad * 0.035 - tan * 0.012 + Vector((0, -0.22, 0)),
             rad * 0.035 - tan * 0.012 + Vector((0, -0.44, 0)), rad * 0.035 + tan * 0.012 + Vector((0, -0.44, 0))],
            [rad * 0.14 + tan * 0.006 + Vector((0, -0.32, 0)), rad * 0.14 - tan * 0.006 + Vector((0, -0.32, 0)),
             rad * 0.15 - tan * 0.006 + Vector((0, -0.50, 0)), rad * 0.15 + tan * 0.006 + Vector((0, -0.50, 0))],
        ]
        add_loft(bm, vcol, f_rings, [(0.34, 0.36, 0.44), (0.94, 0.72, 0.28)])

    finalize_and_export("ranger_heavy_bolt", bm)


# ------------------------------------------------------------------------------
# 3. RANGER THORN ARROW (+Y = Godot -Z, wild forest briar arrow)
# ------------------------------------------------------------------------------
def build_thorn_arrow():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Organic twisted woody shaft
    s_specs = [
        (-0.46, 0.028, (0.28, 0.20, 0.10)),
        (-0.14, 0.032, (0.34, 0.26, 0.12)),
        ( 0.18, 0.038, (0.22, 0.54, 0.20)),
        ( 0.30, 0.135, (0.32, 0.84, 0.28)),
        ( 0.56, 0.004, (0.82, 1.00, 0.50)),
    ]
    s_rings = [[Vector((math.cos(a) * r, y, math.sin(a) * r)) for a in [i * math.tau / 6 for i in range(6)]] for y, r, _ in s_specs]
    add_loft(bm, vcol, s_rings, [c for _, _, c in s_specs])

    # 6 spiraled briar thorns jutting back along the shaft
    for i in range(6):
        y0 = -0.30 + i * 0.11
        ang = i * 1.15
        d = Vector((math.cos(ang), -0.35, math.sin(ang))).normalized()
        t = Vector((-math.sin(ang), 0.0, math.cos(ang)))
        up = d.cross(t).normalized()
        base = Vector((math.cos(ang) * 0.028, y0, math.sin(ang) * 0.028))
        tip = base + d * 0.18
        sp = [
            [base + t * 0.022, base + up * 0.022, base - t * 0.022, base - up * 0.022],
            [tip + t * 0.004, tip + up * 0.004, tip - t * 0.004, tip - up * 0.004],
        ]
        add_loft(bm, vcol, sp, [(0.30, 0.22, 0.10), (0.48, 0.96, 0.34)])

    finalize_and_export("ranger_thorn_arrow", bm)


# ------------------------------------------------------------------------------
# 4. RANGER RUNE MINE (hexagonal bronze-stone base + 6 prongs + crystal core)
# ------------------------------------------------------------------------------
def build_rune_mine():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Hexagonal beveled stone-bronze mine body (z=0.0..0.24, radius ~0.95)
    b_specs = [
        (0.00, 0.96, (0.24, 0.22, 0.20)),
        (0.14, 0.88, (0.42, 0.34, 0.24)),
        (0.22, 0.68, (0.76, 0.56, 0.24)),
        (0.25, 0.42, (0.30, 0.24, 0.18)),
    ]
    b_rings = [[Vector((math.cos(a) * r, math.sin(a) * r, z)) for a in [i * math.tau / 6 for i in range(6)]] for z, r, _ in b_specs]
    add_loft(bm, vcol, b_rings, [c for _, _, c in b_specs])

    # 6 angled bronze-glowing rune prongs around rim
    for i in range(6):
        ang = i * math.tau / 6.0
        rad = Vector((math.cos(ang), math.sin(ang), 0.0))
        tan = Vector((-math.sin(ang), math.cos(ang), 0.0))
        p0 = rad * 0.72 + Vector((0, 0, 0.14))
        p1 = rad * 1.04 + Vector((0, 0, 0.36))
        p_rings = [
            [p0 + tan * 0.12, p0 + Vector((0, 0, 0.10)), p0 - tan * 0.12, p0 - Vector((0, 0, 0.08))],
            [p1 + tan * 0.02, p1 + Vector((0, 0, 0.02)), p1 - tan * 0.02, p1 - Vector((0, 0, 0.02))],
        ]
        add_loft(bm, vcol, p_rings, [(0.62, 0.44, 0.20), (0.98, 0.82, 0.34)])

    # Levitating faceted crystal diamond core (z=0.28..0.95)
    c_specs = [
        (0.26, 0.02, (0.28, 0.78, 0.38)),
        (0.56, 0.28, (0.56, 1.00, 0.44)),
        (0.94, 0.01, (0.94, 1.00, 0.74)),
    ]
    c_rings = [[Vector((math.cos(a) * r, math.sin(a) * r, z)) for a in [i * math.tau / 6 for i in range(6)]] for z, r, _ in c_specs]
    add_loft(bm, vcol, c_rings, [c for _, _, c in c_specs])

    finalize_and_export("ranger_rune_mine", bm)


# ------------------------------------------------------------------------------
# 5. RANGER BEAR JAW (curved serrated steel jaw half extending +X, along Y=-0.75..+0.75)
# ------------------------------------------------------------------------------
def build_bear_jaw():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Curved steel jaw arc from y=-0.76 to y=+0.76 bowed out to x=+0.56
    n_arc = 7
    j_rings, j_cols = [], []
    for i in range(n_arc):
        u = i / (n_arc - 1)
        ang = -math.pi * 0.46 + u * math.pi * 0.92
        cx = math.cos(ang) * 0.56
        cy = math.sin(ang) * 0.76
        nx, ny = math.cos(ang), math.sin(ang)
        w = 0.085
        h = 0.075
        j_rings.append([
            Vector((cx + nx * w, cy + ny * w,  h)),
            Vector((cx - nx * w, cy - ny * w,  h)),
            Vector((cx - nx * w, cy - ny * w, -h)),
            Vector((cx + nx * w, cy + ny * w, -h)),
        ])
        j_cols.append((0.26, 0.30, 0.36) if i % 2 == 0 else (0.40, 0.46, 0.54))
    add_loft(bm, vcol, j_rings, j_cols)

    # 5 vicious beveled venom-tipped fangs pointing up (+Z) and slightly inward (-X)
    for i in range(5):
        u = (i + 0.5) / 5.0
        ang = -math.pi * 0.38 + u * math.pi * 0.76
        cx = math.cos(ang) * 0.54
        cy = math.sin(ang) * 0.72
        base = Vector((cx, cy, 0.06))
        tip = Vector((cx - 0.14, cy, 0.48))
        tx, ty = -math.sin(ang), math.cos(ang)
        t_rings = [
            [base + Vector((tx * 0.07, ty * 0.07, 0)), base + Vector((0.06, 0, 0)),
             base - Vector((tx * 0.07, ty * 0.07, 0)), base - Vector((0.06, 0, 0))],
            [tip + Vector((0.008, 0, 0)), tip + Vector((0, 0.008, 0)),
             tip - Vector((0.008, 0, 0)), tip - Vector((0, 0.008, 0))],
        ]
        add_loft(bm, vcol, t_rings, [(0.42, 0.48, 0.54), (0.58, 1.00, 0.38)])

    finalize_and_export("ranger_bear_jaw", bm)


# ------------------------------------------------------------------------------
# 6. RANGER THORN SPIRE (twisted gnarled root tusk z=0..1, +Z = Godot +Y)
# ------------------------------------------------------------------------------
def build_thorn_spire():
    clear_scene()
    bm = bmesh.new()
    vcol = bm.loops.layers.color.new("Col")

    # Twisted tapering organic briar spire
    n_seg = 6
    specs = [
        (0.00, 0.30,  0.00,  0.00, 0.0, (0.24, 0.16, 0.09)),
        (0.22, 0.24,  0.04,  0.02, 0.4, (0.34, 0.24, 0.12)),
        (0.48, 0.17,  0.07, -0.02, 0.9, (0.36, 0.34, 0.14)),
        (0.74, 0.10,  0.02, -0.05, 1.4, (0.26, 0.68, 0.24)),
        (1.02, 0.008, -0.05, -0.06, 1.9, (0.64, 1.00, 0.42)),
    ]
    rings, cols = [], []
    for z, r, ox, oy, twist, col in specs:
        rings.append([Vector((ox + math.cos(a + twist) * r * (1.0 + 0.18 * (i % 2)),
                              oy + math.sin(a + twist) * r * (1.0 + 0.18 * (i % 2)), z))
                      for i, a in enumerate([k * math.tau / n_seg for k in range(n_seg)])])
        cols.append(col)
    add_loft(bm, vcol, rings, cols)

    # 6 protruding forest thorns spiraling up the spire
    for i in range(6):
        frac = 0.18 + i * 0.12
        z0 = frac
        ang = i * 1.45
        r0 = 0.25 * (1.0 - frac * 0.65)
        base = Vector((math.cos(ang) * r0, math.sin(ang) * r0, z0))
        out = Vector((math.cos(ang), math.sin(ang), 0.55)).normalized()
        tan = Vector((-math.sin(ang), math.cos(ang), 0.0))
        up = out.cross(tan).normalized()
        tip = base + out * (0.30 * (1.0 - frac * 0.35))
        sp = [
            [base + tan * 0.045, base + up * 0.045, base - tan * 0.045, base - up * 0.045],
            [tip + tan * 0.006, tip + up * 0.006, tip - tan * 0.006, tip - up * 0.006],
        ]
        add_loft(bm, vcol, sp, [(0.30, 0.22, 0.10), (0.50, 0.96, 0.34)])

    finalize_and_export("ranger_thorn_spire", bm)


if __name__ == "__main__":
    build_elven_arrow()
    build_heavy_bolt()
    build_thorn_arrow()
    build_rune_mine()
    build_bear_jaw()
    build_thorn_spire()
    print("[RANGER] ALL 6 STYLIZED 3D VFX GLBS EXPORTED SUCCESSFULLY!")
