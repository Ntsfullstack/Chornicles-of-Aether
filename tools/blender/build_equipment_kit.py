"""
Stylized 3D Fantasy Equipment Kit Builder for Chronicles of Aether (Blender 5.3.1).
Rebuilds all 28 regional equipment set pieces (7 sets x 4 slots: armor, amulet, charm, ring)
plus 3 early-game pieces (cloak_moss, armor_bone, compass_aether) = 31 GLB assets.

Coordinate convention:
  Blender +Z -> Godot +Y (Up)
  Blender -Y -> Godot +Z (Front facing camera in 3/4 icon bake & 3D preview)
  Blender +X -> Godot +X (Right)

Outputs: assets/custom/items/<id>.glb
"""

import math
import os
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

OUT_DIR = Path(r"c:\Users\hotbo\.gemini\antigravity\scratch\Chornicles-of-Aether\assets\custom\items")
OUT_DIR.mkdir(parents=True, exist_ok=True)


# ---------------------------------------------------------------------------
# Scene & Material Helpers
# ---------------------------------------------------------------------------

def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        bpy.data.meshes.remove(m)


def hex_to_linear(hex_str: str):
    h = hex_str.lstrip("#")
    r = int(h[0:2], 16) / 255.0
    g = int(h[2:4], 16) / 255.0
    b = int(h[4:6], 16) / 255.0
    return (r ** 2.2, g ** 2.2, b ** 2.2, 1.0)


def make_mat(name: str, hex_col: str, metallic: float = 0.0, roughness: float = 0.55,
             emission_hex: str = None, emission_strength: float = 0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_to_linear(hex_col)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission_hex and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = hex_to_linear(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def new_mesh_obj(name: str, bm: bmesh.types.BMesh, mat, smooth: bool = True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if mat is not None:
        obj.data.materials.append(mat)
    return obj


def add_bevel(obj, width: float = 0.012, segments: int = 2):
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(32)


def export_glb(filename: str):
    # Apply all modifiers and smooth normals cleanly
    for obj in list(bpy.context.collection.objects):
        if obj.type == "MESH":
            bpy.context.view_layer.objects.active = obj
            for mod in list(obj.modifiers):
                try:
                    bpy.ops.object.modifier_apply(modifier=mod.name)
                except Exception:
                    pass

    # Normalize center & scale so longest axis is ~1.0m, centered around origin
    meshes = [o for o in bpy.context.collection.objects if o.type == "MESH"]
    min_v = Vector((1e9, 1e9, 1e9))
    max_v = Vector((-1e9, -1e9, -1e9))
    for o in meshes:
        for corner in o.bound_box:
            w = o.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, w.x)
            min_v.y = min(min_v.y, w.y)
            min_v.z = min(min_v.z, w.z)
            max_v.x = max(max_v.x, w.x)
            max_v.y = max(max_v.y, w.y)
            max_v.z = max(max_v.z, w.z)
    center = (min_v + max_v) * 0.5
    size = max_v - min_v
    longest = max(size.x, size.y, size.z, 0.001)
    scale = 1.0 / longest
    for o in meshes:
        o.location = (o.location - center) * scale
        o.scale = o.scale * scale

    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    out_path = str(OUT_DIR / f"{filename}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_normals=True,
        export_materials="EXPORT",
    )
    tris = sum(len(o.data.polygons) for o in meshes)
    print(f"[EXPORT] {filename:22s} -> {tris:4d} polys")


# ---------------------------------------------------------------------------
# Reusable Sculpting Primitives (Stylized Fantasy Forms)
# ---------------------------------------------------------------------------

def build_loft_tube(rings, cap_bottom=True, cap_top=True):
    """
    rings: list of list of Vector(x, y, z), each ring same length N.
    Creates a clean quad-lofted BMesh.
    """
    bm = bmesh.new()
    n = len(rings[0])
    v_rings = []
    for ring in rings:
        v_rings.append([bm.verts.new(p) for p in ring])
    bm.verts.ensure_lookup_table()
    for r in range(len(v_rings) - 1):
        for i in range(n):
            ni = (i + 1) % n
            bm.faces.new((v_rings[r][i], v_rings[r][ni], v_rings[r + 1][ni], v_rings[r + 1][i]))
    if cap_bottom:
        bm.faces.new(list(reversed(v_rings[0])))
    if cap_top:
        bm.faces.new(v_rings[-1])
    return bm


def make_faceted_gem(name: str, radius: float, height: float, sides: int, mat,
                     pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    """Sharp jewel-cut diamond / emerald / crystal with crisp flat facets."""
    bm = bmesh.new()
    top = bm.verts.new((0, 0, height * 0.5))
    bot = bm.verts.new((0, 0, -height * 0.5))
    upper = []
    mid = []
    lower = []
    for i in range(sides):
        a = (i / sides) * math.tau
        a2 = ((i + 0.5) / sides) * math.tau
        upper.append(bm.verts.new((math.cos(a) * radius * 0.65, math.sin(a) * radius * 0.65, height * 0.25)))
        mid.append(bm.verts.new((math.cos(a2) * radius, math.sin(a2) * radius, 0.0)))
        lower.append(bm.verts.new((math.cos(a) * radius * 0.60, math.sin(a) * radius * 0.60, -height * 0.28)))
    for i in range(sides):
        ni = (i + 1) % sides
        bm.faces.new((top, upper[i], upper[ni]))
        bm.faces.new((upper[i], mid[i], upper[ni]))
        bm.faces.new((upper[ni], mid[i], mid[ni]))
        bm.faces.new((mid[i], lower[ni], mid[ni]))
        bm.faces.new((mid[i], lower[i], lower[ni]))
        bm.faces.new((bot, lower[ni], lower[i]))
    obj = new_mesh_obj(name, bm, mat, smooth=False)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.scale = Vector(scale)
    return obj


def make_beveled_torus(name: str, major_r: float, minor_r: float, mat,
                       major_seg: int = 32, minor_seg: int = 12,
                       pos=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1),
                       taper_bottom: float = 1.0, aspect_z: float = 1.0):
    """Smooth sculpted ring/band with optional thickness taper (thicker at top for signet rings)."""
    rings = []
    for i in range(major_seg):
        theta = (i / major_seg) * math.tau
        # At theta = pi/2 (top +Z when rotated), full thickness; bottom tapers
        top_factor = 0.5 + 0.5 * math.sin(theta)
        r_local = minor_r * (taper_bottom + (1.0 - taper_bottom) * top_factor)
        cx = math.cos(theta) * major_r
        cy = math.sin(theta) * major_r
        radial = Vector((math.cos(theta), math.sin(theta), 0.0))
        ring = []
        for j in range(minor_seg):
            phi = (j / minor_seg) * math.tau
            p = Vector((cx, cy, 0.0)) + radial * (math.cos(phi) * r_local) + Vector((0, 0, math.sin(phi) * r_local * aspect_z))
            ring.append(p)
        rings.append(ring)
    bm = bmesh.new()
    v_rings = [[bm.verts.new(p) for p in ring] for ring in rings]
    for i in range(major_seg):
        ni = (i + 1) % major_seg
        for j in range(minor_seg):
            nj = (j + 1) % minor_seg
            bm.faces.new((v_rings[i][j], v_rings[ni][j], v_rings[ni][nj], v_rings[i][nj]))
    obj = new_mesh_obj(name, bm, mat, smooth=True)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    obj.scale = Vector(scale)
    return obj


def make_curved_plate(name: str, w: float, h: float, thickness: float, curve_r: float, mat,
                      seg_x: int = 8, seg_z: int = 5, taper_bot: float = 0.72,
                      pos=(0, 0, 0), rot=(0, 0, 0)):
    """Curved armored plate (for pauldrons, tassets, breastplate crests, dragon scales)."""
    bm = bmesh.new()
    front_grid = []
    back_grid = []
    for iz in range(seg_z + 1):
        vz = iz / seg_z  # 0 bottom -> 1 top
        z = (vz - 0.5) * h
        w_row = w * (taper_bot + (1.0 - taper_bot) * math.sin(vz * math.pi * 0.72 + 0.28))
        arch_z = math.sin(vz * math.pi) * (thickness * 0.65)
        f_row = []
        b_row = []
        for ix in range(seg_x + 1):
            vx = (ix / seg_x) - 0.5  # -0.5..0.5
            ang = vx * (w_row / max(curve_r, 0.05))
            x = math.sin(ang) * curve_r
            y_base = (math.cos(ang) - 1.0) * curve_r  # curves backward (+Y is back, -Y is front)
            # Invert sign so center bulges toward -Y (front)
            y_front = -y_base - thickness * 0.5 - arch_z
            y_back = -y_base + thickness * 0.5 - arch_z * 0.35
            f_row.append(bm.verts.new((x, y_front, z)))
            b_row.append(bm.verts.new((x, y_back, z)))
        front_grid.append(f_row)
        back_grid.append(b_row)

    for iz in range(seg_z):
        for ix in range(seg_x):
            bm.faces.new((front_grid[iz][ix], front_grid[iz][ix + 1], front_grid[iz + 1][ix + 1], front_grid[iz + 1][ix]))
            bm.faces.new((back_grid[iz][ix + 1], back_grid[iz][ix], back_grid[iz + 1][ix], back_grid[iz + 1][ix + 1]))
    # Stitch edges
    for ix in range(seg_x):
        bm.faces.new((back_grid[0][ix], back_grid[0][ix + 1], front_grid[0][ix + 1], front_grid[0][ix]))
        bm.faces.new((front_grid[seg_z][ix], front_grid[seg_z][ix + 1], back_grid[seg_z][ix + 1], back_grid[seg_z][ix]))
    for iz in range(seg_z):
        bm.faces.new((back_grid[iz][0], front_grid[iz][0], front_grid[iz + 1][0], back_grid[iz + 1][0]))
        bm.faces.new((front_grid[iz][seg_x], back_grid[iz][seg_x], back_grid[iz + 1][seg_x], front_grid[iz + 1][seg_x]))

    obj = new_mesh_obj(name, bm, mat, smooth=True)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    return obj


def make_leaf(name: str, length: float, width: float, thick: float, mat,
              pos=(0, 0, 0), rot=(0, 0, 0), curl: float = 0.08):
    """Stylized sculpted leaf / scale / feather with center spine & pointed tip."""
    bm = bmesh.new()
    segs = 6
    spine_f = []
    spine_b = []
    left_e = []
    right_e = []
    for i in range(segs + 1):
        t = i / segs  # 0 base -> 1 tip
        y = t * length
        w = math.sin(t * math.pi) ** 0.75 * width * 0.5
        z_arch = math.sin(t * math.pi) * curl - (t ** 2) * curl * 0.6
        if i == 0 or i == segs:
            v = bm.verts.new((0.0, y, z_arch))
            spine_f.append(v)
            spine_b.append(v)
            left_e.append(v)
            right_e.append(v)
        else:
            spine_f.append(bm.verts.new((0.0, y, z_arch + thick * 0.6)))
            spine_b.append(bm.verts.new((0.0, y, z_arch - thick * 0.4)))
            left_e.append(bm.verts.new((-w, y, z_arch)))
            right_e.append(bm.verts.new((w, y, z_arch)))
    for i in range(segs):
        if i == 0:
            bm.faces.new((spine_f[0], right_e[1], spine_f[1]))
            bm.faces.new((spine_f[0], spine_f[1], left_e[1]))
            bm.faces.new((spine_b[0], spine_b[1], right_e[1]))
            bm.faces.new((spine_b[0], left_e[1], spine_b[1]))
        elif i == segs - 1:
            bm.faces.new((spine_f[i], right_e[i], spine_f[i + 1]))
            bm.faces.new((spine_f[i], spine_f[i + 1], left_e[i]))
            bm.faces.new((spine_b[i], spine_b[i + 1], right_e[i]))
            bm.faces.new((spine_b[i], left_e[i], spine_b[i + 1]))
        else:
            bm.faces.new((spine_f[i], right_e[i], right_e[i + 1], spine_f[i + 1]))
            bm.faces.new((left_e[i], spine_f[i], spine_f[i + 1], left_e[i + 1]))
            bm.faces.new((right_e[i], spine_b[i], spine_b[i + 1], right_e[i + 1]))
            bm.faces.new((spine_b[i], left_e[i], left_e[i + 1], spine_b[i + 1]))
    obj = new_mesh_obj(name, bm, mat, smooth=True)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    return obj


def make_spike_horn(name: str, base_r: float, length: float, curve_x: float, curve_z: float, mat,
                    pos=(0, 0, 0), rot=(0, 0, 0), segs: int = 8, sides: int = 8):
    """Curved dragon horn / coral branch / stylized armor spike."""
    rings = []
    for i in range(segs + 1):
        t = i / segs
        r = base_r * ((1.0 - t) ** 0.85)
        cx = curve_x * (t ** 1.6)
        cy = 0.0
        cz = length * t + curve_z * (t ** 2)
        if i == segs:
            r = 0.002
        ring = []
        for j in range(sides):
            a = (j / sides) * math.tau
            ring.append(Vector((cx + math.cos(a) * r, cy + math.sin(a) * r, cz)))
        rings.append(ring)
    bm = build_loft_tube(rings, cap_bottom=True, cap_top=True)
    obj = new_mesh_obj(name, bm, mat, smooth=True)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    return obj


def make_box(name: str, size, mat, pos=(0, 0, 0), rot=(0, 0, 0), bevel: float = 0.01):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    obj = new_mesh_obj(name, bm, mat, smooth=False)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    if bevel > 0.0:
        add_bevel(obj, width=bevel, segments=2)
    return obj


def make_cyl(name: str, r1: float, r2: float, h: float, segs: int, mat,
             pos=(0, 0, 0), rot=(0, 0, 0), smooth: bool = True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=h)
    obj = new_mesh_obj(name, bm, mat, smooth=smooth)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    return obj


def make_sphere(name: str, radius: float, mat, pos=(0, 0, 0), scale=(1, 1, 1), segs: int = 16, rings: int = 10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    obj = new_mesh_obj(name, bm, mat, smooth=True)
    obj.location = Vector(pos)
    obj.scale = Vector(scale)
    return obj


def make_star_emblem(name: str, outer_r: float, inner_r: float, thickness: float, points: int, mat,
                     pos=(0, 0, 0), rot=(0, 0, 0)):
    """Crisp beveled 3D star / sunburst emblem facing -Y."""
    bm = bmesh.new()
    f_center = bm.verts.new((0, -thickness * 0.7, 0))
    b_center = bm.verts.new((0, thickness * 0.5, 0))
    ring_f = []
    ring_b = []
    n = points * 2
    for i in range(n):
        a = (i / n) * math.tau + math.pi * 0.5
        r = outer_r if i % 2 == 0 else inner_r
        x = math.cos(a) * r
        z = math.sin(a) * r
        ring_f.append(bm.verts.new((x, -thickness * 0.3, z)))
        ring_b.append(bm.verts.new((x, thickness * 0.3, z)))
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((f_center, ring_f[i], ring_f[ni]))
        bm.faces.new((b_center, ring_b[ni], ring_b[i]))
        bm.faces.new((ring_f[i], ring_b[i], ring_b[ni], ring_f[ni]))
    obj = new_mesh_obj(name, bm, mat, smooth=False)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    return obj


def make_crescent(name: str, radius: float, thickness: float, mat, pos=(0, 0, 0), rot=(0, 0, 0)):
    """Sculpted 3D crescent moon facing -Y."""
    bm = bmesh.new()
    segs = 22
    outer_f, outer_b, inner_f, inner_b = [], [], [], []
    for i in range(segs + 1):
        t = i / segs
        a = -math.pi * 0.62 + t * math.pi * 1.24
        # Outer arc on right (+X)
        ox = math.cos(a) * radius
        oz = math.sin(a) * radius
        # Inner arc shifted right so tips taper cleanly to sharp crescent horns
        pinch = math.sin(t * math.pi)
        ix = ox - pinch * radius * 0.44
        iz = oz * (1.0 - pinch * 0.05)
        outer_f.append(bm.verts.new((ox, -thickness * 0.5, oz)))
        outer_b.append(bm.verts.new((ox, thickness * 0.5, oz)))
        inner_f.append(bm.verts.new((ix, -thickness * 0.5, iz)))
        inner_b.append(bm.verts.new((ix, thickness * 0.5, iz)))
    for i in range(segs):
        bm.faces.new((outer_f[i], outer_f[i + 1], inner_f[i + 1], inner_f[i]))
        bm.faces.new((inner_b[i], inner_b[i + 1], outer_b[i + 1], outer_b[i]))
        bm.faces.new((outer_f[i], outer_b[i], outer_b[i + 1], outer_f[i + 1]))
        bm.faces.new((inner_b[i], inner_f[i], inner_f[i + 1], inner_b[i + 1]))
    obj = new_mesh_obj(name, bm, mat, smooth=True)
    obj.location = Vector(pos)
    obj.rotation_euler = Euler(rot, "XYZ")
    return obj


# ---------------------------------------------------------------------------
# 1. ARMOR CUIRASS BUILDER (Anatomical Sculpted Fantasy Breastplate!)
# ---------------------------------------------------------------------------

def make_hero_pauldron(name_prefix: str, sgn: float, mat_body, mat_trim, mat_sub):
    """
    True heroic sculpted fantasy pauldron hugging OVER and DOWN the shoulder:
    - Convex outer dome shell curving smoothly down over the deltoid (NEVER concave/cupped!)
    - Beveled outer metallic rim tracing the lower hem
    - Second overlapping lamellar arm plate tucked cleanly beneath!
    """
    # Upper main pauldron shell (parametric curved dome patch covering shoulder)
    u_segs = 10  # front-to-back arc (-75 deg .. +75 deg)
    v_segs = 7   # neck-to-arm drop (10 deg .. 82 deg from +Z)
    thick = 0.036
    rx, ry, rz = 0.24, 0.21, 0.22
    cx = sgn * 0.27
    cz = 0.14

    def build_shell(name, r_mul, v_min, v_max, mat, flare=0.0):
        bm = bmesh.new()
        outer, inner = [], []
        for iv in range(v_segs + 1):
            tv = iv / v_segs
            phi = math.radians(v_min + (v_max - v_min) * tv)
            f_out = 1.0 + flare * (tv ** 1.8)
            o_row, i_row = [], []
            for iu in range(u_segs + 1):
                tu = (iu / u_segs) - 0.5  # -0.5 front .. +0.5 back
                # Front-back sweep narrows slightly near collar, widens at lower edge
                theta = tu * math.radians(145.0 + 15.0 * tv)
                # Point on outer hemisphere pointing toward +sgn*X and +Z
                nx = math.sin(phi) * math.cos(theta) * sgn
                ny = math.sin(phi) * math.sin(theta)
                nz = math.cos(phi)
                px = cx + nx * rx * r_mul * f_out
                py = ny * ry * r_mul * f_out
                pz = cz + nz * rz * r_mul
                o_row.append(bm.verts.new((px, py, pz)))
                i_row.append(bm.verts.new((px - nx * thick, py - ny * thick, pz - nz * thick)))
            outer.append(o_row)
            inner.append(i_row)

        for iv in range(v_segs):
            for iu in range(u_segs):
                if sgn > 0:
                    bm.faces.new((outer[iv][iu], outer[iv][iu + 1], outer[iv + 1][iu + 1], outer[iv + 1][iu]))
                    bm.faces.new((inner[iv][iu + 1], inner[iv][iu], inner[iv + 1][iu], inner[iv + 1][iu + 1]))
                else:
                    bm.faces.new((outer[iv][iu + 1], outer[iv][iu], outer[iv + 1][iu], outer[iv + 1][iu + 1]))
                    bm.faces.new((inner[iv][iu], inner[iv][iu + 1], inner[iv + 1][iu + 1], inner[iv + 1][iu]))
        # Stitch all 4 border rims
        for iu in range(u_segs):
            bm.faces.new((inner[0][iu], inner[0][iu + 1], outer[0][iu + 1], outer[0][iu]))
            bm.faces.new((outer[v_segs][iu], outer[v_segs][iu + 1], inner[v_segs][iu + 1], inner[v_segs][iu]))
        for iv in range(v_segs):
            bm.faces.new((inner[iv][0], outer[iv][0], outer[iv + 1][0], inner[iv + 1][0]))
            bm.faces.new((outer[iv][u_segs], inner[iv][u_segs], inner[iv + 1][u_segs], outer[iv + 1][u_segs]))
        return new_mesh_obj(name, bm, mat, smooth=True)

    # 1. Main convex hero pauldron shell
    build_shell(f"{name_prefix}_Main_{sgn}", 1.0, 14.0, 74.0, mat_body, flare=0.06)
    # 2. Raised metallic rim along bottom & collar edge
    build_shell(f"{name_prefix}_Rim_{sgn}", 1.05, 62.0, 78.0, mat_trim, flare=0.09)
    build_shell(f"{name_prefix}_CollarRim_{sgn}", 1.04, 10.0, 24.0, mat_trim, flare=0.0)
    # 3. Lower overlapping lamellar shoulder plate tucked cleanly underneath
    build_shell(f"{name_prefix}_Lame_{sgn}", 0.90, 70.0, 106.0, mat_sub, flare=0.05)


def build_cuirass_base(mat_body, mat_trim, mat_cloth, mat_belt, mat_buckle,
                       shoulder_style="layered", waist_skirt=True, gorget=True):
    """
    Creates an anatomical, contoured Heroic Stylized Fantasy breastplate:
    - Sculpted V-taper chest & ribcage with hollow neck opening (NOT a closed jar!)
    - Raised pectoral ridge + sternum keel facing -Y (front)
    - Fitted beveled collar ring with dark inner lining
    - Snug fitted leather/metal waist belt with sculpted buckle
    - Flared armored hip skirt & heroic tabard (clean silhouette!)
    - True convex overlapping heroic pauldrons hugging smoothly OVER the shoulders!
    """
    # Contoured anatomical torso profile (z, rx, ry_front, ry_back, chest_keel)
    profile = [
        (-0.30, 0.24, 0.165, 0.145, 0.00),  # lower hip
        (-0.20, 0.205, 0.148, 0.132, 0.01), # sculpted narrow waist
        (-0.08, 0.245, 0.178, 0.152, 0.030),# mid ribcage
        ( 0.08, 0.315, 0.225, 0.175, 0.052),# broad heroic chest
        ( 0.21, 0.325, 0.208, 0.170, 0.032),# upper chest/clavicle
        ( 0.29, 0.215, 0.150, 0.142, 0.00), # shoulder slope
        ( 0.33, 0.145, 0.125, 0.125, 0.00), # neck rim outer
    ]
    segs = 22
    rings = []
    for z, rx, ryf, ryb, keel in profile:
        ring = []
        for i in range(segs):
            a = (i / segs) * math.tau
            ca = math.cos(a)
            sa = math.sin(a)
            x = ca * rx
            if sa < 0.0:
                y = sa * ryf - keel * ((-sa) ** 3)
            else:
                y = sa * ryb
            ring.append(Vector((x, y, z)))
        rings.append(ring)
    # Add inner recessed neck cavity ring so neck opening is HOLLOW, not a closed jar!
    rings.append([Vector((math.cos(i / segs * math.tau) * 0.115, math.sin(i / segs * math.tau) * 0.10, 0.305)) for i in range(segs)])
    rings.append([Vector((math.cos(i / segs * math.tau) * 0.105, math.sin(i / segs * math.tau) * 0.09, 0.22)) for i in range(segs)])
    bm = build_loft_tube(rings, cap_bottom=True, cap_top=True)
    cuirass = new_mesh_obj("Cuirass", bm, mat_body, smooth=True)

    # Dark interior collar lining so neck cavity reads deep & wearable
    m_cavity = make_mat("Armor_InnerCavity", "#16141C", 0.0, 0.92)
    make_cyl("NeckShadow", 0.112, 0.112, 0.04, 16, m_cavity, pos=(0, 0, 0.255))

    # Open sculpted gorget/collar rim hugging the neck opening
    if gorget:
        make_beveled_torus("GorgetRim", 0.142, 0.026, mat_trim, major_seg=24, minor_seg=10,
                           pos=(0, -0.005, 0.325), scale=(1.06, 0.92, 1.15))

    # Trim chevron ridge across upper chest (V-shaped hero armor line)
    for sgn in (-1.0, 1.0):
        make_curved_plate(
            f"ChestTrim_{sgn}", 0.22, 0.042, 0.024, 0.28, mat_trim,
            pos=(sgn * 0.11, -0.225, 0.155),
            rot=(0.0, sgn * 0.36, -sgn * 0.34),
        )

    # Snug fitted waist belt (hugs waist at z = -0.195)
    belt_rings = []
    for z, scale_r in [(-0.24, 1.05), (-0.195, 1.07), (-0.15, 1.05)]:
        ring = []
        for i in range(segs):
            a = (i / segs) * math.tau
            x = math.cos(a) * 0.215 * scale_r
            y = math.sin(a) * (0.160 if math.sin(a) < 0 else 0.144) * scale_r
            ring.append(Vector((x, y, z)))
        belt_rings.append(ring)
    new_mesh_obj("WaistBelt", build_loft_tube(belt_rings, True, True), mat_belt, smooth=True)

    # Ornate front belt buckle
    make_box("BeltBuckle", (0.115, 0.048, 0.098), mat_buckle, pos=(0.0, -0.18, -0.195), bevel=0.014)
    make_box("BeltBuckleCore", (0.056, 0.054, 0.046), mat_body, pos=(0.0, -0.186, -0.195), bevel=0.008)

    # Flared armored fauld skirt + center front tabard (clean heroic silhouette, NO bent knees!)
    if waist_skirt:
        fauld_rings = []
        for z, rx, ry in [(-0.22, 0.22, 0.158), (-0.31, 0.27, 0.192), (-0.39, 0.305, 0.215)]:
            fauld_rings.append([Vector((math.cos(i / segs * math.tau) * rx, math.sin(i / segs * math.tau) * ry, z)) for i in range(segs)])
        new_mesh_obj("FauldSkirt", build_loft_tube(fauld_rings, True, True), mat_body, smooth=True)
        # Beveled metallic lower trim around fauld hem
        make_beveled_torus("FauldHemTrim", 0.305, 0.019, mat_trim, major_seg=24, minor_seg=8,
                           pos=(0, 0, -0.39), scale=(1.0, 0.71, 1.0))
        # Center heroic front tabard draping neatly over the fauld
        make_curved_plate("FrontTabard", 0.18, 0.23, 0.032, 0.34, mat_cloth,
                          taper_bot=0.74, pos=(0.0, -0.205, -0.34), rot=(-0.14, 0.0, 0.0))
        make_curved_plate("FrontTabardTrim", 0.195, 0.034, 0.038, 0.34, mat_trim,
                          taper_bot=0.95, pos=(0.0, -0.222, -0.435), rot=(-0.14, 0.0, 0.0))

    # True convex layered heroic pauldrons hugging OVER the shoulders!
    for sgn in (-1.0, 1.0):
        make_hero_pauldron("Pauldron", sgn, mat_body, mat_trim,
                           mat_cloth if shoulder_style == "layered" else mat_trim)
    return cuirass


# ---------------------------------------------------------------------------
# 2. AMULET CHAIN BUILDER (Balanced Draped Necklace + Bold Hero Pendant!)
# ---------------------------------------------------------------------------

def build_necklace_chain(mat_chain, mat_bail):
    """Balanced draped necklace chain sized so the hero pendant fills 45%+ of the icon!"""
    segs = 32
    minor_seg = 10
    rings = []
    for i in range(segs):
        t = (i / segs) * math.tau
        # Compact graceful necklace arc (top at z=0.38, bottom at z=-0.04)
        x = math.sin(t) * (0.24 + 0.04 * math.cos(t))
        z = math.cos(t) * 0.21 + 0.17
        if z < 0.04:
            x *= 0.80
        y = -0.025 * max(0.0, -math.cos(t))
        center = Vector((x, y, z))
        t2 = t + 0.05
        x2 = math.sin(t2) * (0.24 + 0.04 * math.cos(t2))
        z2 = math.cos(t2) * 0.21 + 0.17
        if z2 < 0.04:
            x2 *= 0.80
        y2 = -0.025 * max(0.0, -math.cos(t2))
        tang = (Vector((x2, y2, z2)) - center).normalized()
        up = Vector((0, 1, 0))
        side = tang.cross(up).normalized()
        up2 = side.cross(tang).normalized()
        r = 0.022 + 0.005 * math.sin(i * math.pi)
        ring = []
        for j in range(minor_seg):
            phi = (j / minor_seg) * math.tau
            ring.append(center + side * (math.cos(phi) * r) + up2 * (math.sin(phi) * r))
        rings.append(ring)
    bm = bmesh.new()
    v_rings = [[bm.verts.new(p) for p in ring] for ring in rings]
    for i in range(segs):
        ni = (i + 1) % segs
        for j in range(minor_seg):
            nj = (j + 1) % minor_seg
            bm.faces.new((v_rings[i][j], v_rings[ni][j], v_rings[ni][nj], v_rings[i][nj]))
    new_mesh_obj("Chain", bm, mat_chain, smooth=True)

    # Bold sculpted bail clasp at z = -0.06
    make_beveled_torus("BailRing", 0.046, 0.017, mat_bail, pos=(0, -0.025, -0.06), rot=(0, math.pi * 0.5, 0))
    make_cyl("BailCollar", 0.032, 0.042, 0.055, 10, mat_bail, pos=(0, -0.025, -0.105))


# ---------------------------------------------------------------------------
# 3. RING BAND BUILDER (Sculpted Signet / Claw-Set Fantasy Ring!)
# ---------------------------------------------------------------------------

def build_ring_base(mat_band, mat_trim, mat_gem, prongs=4, band_style="ornate"):
    """
    Sculpted ring facing slightly 3/4 toward -Y with:
    - Thick tapered sculpted band (wide crown at top, comfortable narrow bottom)
    - Recessed crown bezel seated FIRMLY ON the band (ZERO floating!)
    - Claw prongs embracing a faceted hero gemstone!
    """
    # Main ring band in XZ plane (hole faces Y)
    make_beveled_torus(
        "RingBand", 0.28, 0.068, mat_band,
        major_seg=36, minor_seg=14,
        rot=(math.pi * 0.5, 0.0, 0.0),
        taper_bottom=0.58, aspect_z=1.35,
    )
    # Recessed twin trim rails flanking the band
    for sy in (-0.062, 0.062):
        make_beveled_torus(
            f"RingRail_{sy}", 0.285, 0.018, mat_trim,
            major_seg=32, minor_seg=8,
            pos=(0, sy, 0), rot=(math.pi * 0.5, 0.0, 0.0),
            taper_bottom=0.65,
        )
    # Sculpted crown bezel seated solidly into top of band (z = 0.31)
    make_cyl("BezelBase", 0.115, 0.145, 0.10, 12, mat_trim, pos=(0, 0, 0.325))
    # Faceted hero gemstone seated deep inside bezel (z = 0.40)
    make_faceted_gem("HeroGem", 0.135, 0.16, 8, mat_gem, pos=(0, 0, 0.40))
    # Curved claw prongs hugging the gemstone
    for i in range(prongs):
        a = (i / prongs) * math.tau + math.pi * 0.25
        px = math.cos(a) * 0.125
        py = math.sin(a) * 0.125
        make_spike_horn(
            f"Prong_{i}", 0.022, 0.12, -math.cos(a) * 0.03, 0.0, mat_trim,
            pos=(px, py, 0.34), rot=(0, 0, a), segs=5, sides=6,
        )


# ---------------------------------------------------------------------------
# 4. CHARM BASE BUILDER (Grounded Ornate Relic Stand / Medallion!)
# ---------------------------------------------------------------------------

def build_charm_pedestal(mat_base, mat_trim):
    """Solid stepped octagonal fantasy relic pedestal + stem so NOTHING floats!"""
    make_cyl("PedestalFoot", 0.24, 0.21, 0.065, 10, mat_base, pos=(0, 0, -0.34), smooth=False)
    make_cyl("PedestalMid", 0.19, 0.15, 0.055, 10, mat_trim, pos=(0, 0, -0.285), smooth=False)
    make_cyl("PedestalNeck", 0.085, 0.068, 0.11, 10, mat_base, pos=(0, 0, -0.21), smooth=True)
    make_cyl("PedestalCollar", 0.095, 0.082, 0.038, 10, mat_trim, pos=(0, 0, -0.145), smooth=False)


# ===========================================================================
# BUILD ALL 7 REGIONAL EQUIPMENT SETS (28 GLBs) + 3 STARTER GEAR (3 GLBs)
# ===========================================================================

# --- SET 1: GROVE (Bộ Lá Rừng Lam) -----------------------------------------

def build_grove_set():
    m_leaf_dk = make_mat("Grove_Leather", "#2F6B3E", 0.05, 0.62)
    m_leaf_lt = make_mat("Grove_Leaf", "#5CC452", 0.05, 0.48)
    m_gold = make_mat("Grove_Gold", "#E0B44A", 0.85, 0.28)
    m_bark = make_mat("Grove_Bark", "#6E482A", 0.05, 0.72)
    m_gem = make_mat("Grove_Gem", "#7CFFB2", 0.1, 0.15, "#5EFF98", 1.35)

    # 1. grove_armor
    clear_scene()
    build_cuirass_base(m_leaf_dk, m_gold, m_bark, m_bark, m_gold, shoulder_style="layered")
    # Overlapping sculpted leaf pauldrons + chest heartwood crest
    for sgn in (-1.0, 1.0):
        for k, (dy, dz, rx, rz) in enumerate([(-0.04, 0.28, -0.4, 0.25), (0.04, 0.23, -0.55, 0.55), (0.0, 0.16, -0.7, 0.85)]):
            make_leaf(f"ShoulderLeaf_{sgn}_{k}", 0.22, 0.13, 0.025, m_leaf_lt if k != 1 else m_leaf_dk,
                      pos=(sgn * 0.34, dy, dz), rot=(rx, sgn * 0.35, -sgn * (1.25 + rz * 0.25)))
    make_leaf("ChestLeafL", 0.17, 0.09, 0.022, m_leaf_lt, pos=(-0.03, -0.24, 0.02), rot=(0.1, -0.2, 2.35))
    make_leaf("ChestLeafR", 0.17, 0.09, 0.022, m_leaf_lt, pos=(0.03, -0.24, 0.02), rot=(0.1, 0.2, -2.35))
    make_faceted_gem("ChestHeart", 0.068, 0.14, 6, m_gem, pos=(0.0, -0.255, 0.06))
    export_glb("grove_armor")

    # 2. grove_amulet
    clear_scene()
    build_necklace_chain(m_gold, m_gold)
    # Bold bronze-gold leaf frame + sculpted emerald leaf + glowing dewdrop crystal
    make_leaf("FrameLeaf", 0.42, 0.29, 0.055, m_gold, pos=(0, -0.02, -0.10), rot=(-math.pi * 0.5, 0, 0), curl=0.025)
    make_leaf("InnerLeaf", 0.35, 0.23, 0.064, m_leaf_lt, pos=(0, -0.038, -0.13), rot=(-math.pi * 0.5, 0, 0), curl=0.025)
    make_faceted_gem("DewGem", 0.075, 0.145, 6, m_gem, pos=(0, -0.072, -0.29))
    export_glb("grove_amulet")

    # 3. grove_charm
    clear_scene()
    build_charm_pedestal(m_bark, m_gold)
    # Carved emerald-wood medallion encircled by golden vine ring & prominent leaves
    make_cyl("SealDisc", 0.22, 0.22, 0.08, 16, m_leaf_dk, pos=(0, 0, 0.08), rot=(math.pi * 0.5, 0, 0))
    make_beveled_torus("SealRim", 0.235, 0.034, m_gold, pos=(0, 0, 0.08), rot=(math.pi * 0.5, 0, 0))
    for i in range(4):
        a = (i / 4.0) * math.tau + math.pi * 0.25
        make_leaf(f"CharmLeaf_{i}", 0.20, 0.11, 0.028, m_leaf_lt,
                  pos=(math.cos(a) * 0.19, -0.035, 0.08 + math.sin(a) * 0.19),
                  rot=(-math.pi * 0.5, a - math.pi * 0.5, 0))
    make_faceted_gem("SealCore", 0.105, 0.19, 6, m_gem, pos=(0, -0.055, 0.08))
    export_glb("grove_charm")

    # 4. grove_ring
    clear_scene()
    build_ring_base(m_gold, m_bark, m_gem, prongs=4)
    for sgn in (-1.0, 1.0):
        make_leaf(f"RingLeaf_{sgn}", 0.16, 0.085, 0.022, m_leaf_lt,
                  pos=(sgn * 0.15, -0.02, 0.29), rot=(-0.2, sgn * 0.5, -sgn * 1.4))
    export_glb("grove_ring")


# --- SET 2: TIDE (Bộ Sóng Bạc) ---------------------------------------------

def build_tide_set():
    m_silver = make_mat("Tide_Silver", "#B8D0E4", 0.88, 0.22)
    m_navy = make_mat("Tide_Navy", "#234C72", 0.35, 0.45)
    m_aqua = make_mat("Tide_Aqua", "#38E6E8", 0.25, 0.20, "#38F0F0", 1.15)
    m_pearl = make_mat("Tide_Pearl", "#EEF8FF", 0.15, 0.12, "#C8F4FF", 0.65)

    # 1. tide_armor
    clear_scene()
    build_cuirass_base(m_silver, m_aqua, m_navy, m_navy, m_silver, shoulder_style="layered")
    # Sweeping silver wave fins on shoulders + pearl wave medallion on chest
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"WaveFin_{sgn}", 0.048, 0.24, sgn * 0.09, 0.04, m_aqua,
                        pos=(sgn * 0.36, 0.0, 0.26), rot=(0.0, sgn * 0.35, 0.0))
    make_star_emblem("ChestShell", 0.135, 0.085, 0.04, 6, m_aqua, pos=(0, -0.24, 0.06))
    make_sphere("ChestPearl", 0.062, m_pearl, pos=(0, -0.265, 0.06))
    export_glb("tide_armor")

    # 2. tide_amulet
    clear_scene()
    build_necklace_chain(m_silver, m_silver)
    # Bold fluted sculpted seashell pendant + luminous ocean pearl
    for k in range(-3, 4):
        ang = k * 0.24
        make_leaf(f"ShellRib_{k}", 0.34, 0.115, 0.044, m_silver if k % 2 == 0 else m_aqua,
                  pos=(0, -0.02, -0.44), rot=(math.pi * 0.5, ang, 0), curl=0.035)
    make_sphere("ShellPearl", 0.105, m_pearl, pos=(0, -0.075, -0.35))
    export_glb("tide_amulet")

    # 3. tide_charm
    clear_scene()
    build_charm_pedestal(m_navy, m_silver)
    # Silver wave-crest medallion framing a glowing tidal pearl & aqua wave ring
    make_beveled_torus("TideRing", 0.23, 0.038, m_silver, pos=(0, 0, 0.09), rot=(math.pi * 0.5, 0, 0))
    make_beveled_torus("TideInner", 0.16, 0.024, m_aqua, pos=(0, -0.015, 0.09), rot=(math.pi * 0.5, 0, 0))
    for i in range(6):
        a = (i / 6.0) * math.tau
        make_spike_horn(f"TideCrest_{i}", 0.032, 0.11, 0.03, 0.0, m_silver,
                        pos=(math.cos(a) * 0.23, 0, 0.09 + math.sin(a) * 0.23),
                        rot=(0, -a + math.pi * 0.5, 0), segs=5, sides=6)
    make_sphere("TideOrb", 0.105, m_pearl, pos=(0, 0, 0.09))
    export_glb("tide_charm")

    # 4. tide_ring
    clear_scene()
    build_ring_base(m_silver, m_aqua, m_pearl, prongs=4)
    make_sphere("TidePearlTop", 0.125, m_pearl, pos=(0, 0, 0.41))
    export_glb("tide_ring")


# --- SET 3: MIRE (Bộ Bùn Tối) ----------------------------------------------

def build_mire_set():
    m_iron = make_mat("Mire_Iron", "#3B463C", 0.72, 0.48)
    m_bronze = make_mat("Mire_Bronze", "#7C6440", 0.78, 0.38)
    m_leather = make_mat("Mire_Leather", "#4A3A2C", 0.05, 0.72)
    m_bone = make_mat("Mire_Bone", "#D8D0BA", 0.05, 0.55)
    m_venom = make_mat("Mire_Venom", "#68FF74", 0.1, 0.15, "#48FF58", 1.45)

    # 1. mire_armor
    clear_scene()
    build_cuirass_base(m_iron, m_bronze, m_leather, m_leather, m_bronze, shoulder_style="layered")
    # Curved ivory horn spikes emerging naturally from armored pauldrons + riveted venom core
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"BogHorn_{sgn}", 0.048, 0.24, -sgn * 0.05, 0.04, m_bone,
                        pos=(sgn * 0.36, 0.0, 0.27), rot=(0.0, sgn * 0.25, 0.0))
        make_cyl(f"HornCollar_{sgn}", 0.062, 0.054, 0.045, 8, m_bronze, pos=(sgn * 0.36, 0.0, 0.26), rot=(0, sgn * 0.25, 0))
    make_beveled_torus("CoreFrame", 0.095, 0.025, m_bronze, pos=(0, -0.235, 0.06), rot=(math.pi * 0.5, 0, 0))
    make_faceted_gem("VenomCore", 0.072, 0.12, 6, m_venom, pos=(0, -0.245, 0.06))
    export_glb("mire_armor")

    # 2. mire_amulet
    clear_scene()
    build_necklace_chain(m_bronze, m_bronze)
    # Bold wrought-iron gothic diamond frame housing glowing swamp venom crystal
    make_beveled_torus("MireFrame", 0.20, 0.044, m_iron, major_seg=8, pos=(0, -0.025, -0.31), rot=(math.pi * 0.5, 0, 0))
    make_faceted_gem("VenomDrop", 0.14, 0.28, 6, m_venom, pos=(0, -0.042, -0.31))
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"Fang_{sgn}", 0.034, 0.16, sgn * 0.05, -0.02, m_bone,
                        pos=(sgn * 0.16, -0.025, -0.21), rot=(0, sgn * 2.5, 0), segs=5, sides=6)
    export_glb("mire_amulet")

    # 3. mire_charm (Stylized Alchemist Swamp Phial!)
    clear_scene()
    # Sculpted faceted flask body + bronze harness straps + glowing jade core + cork + top ring
    flask_profile = [
        (-0.34, 0.16), (-0.28, 0.24), (-0.12, 0.26), (0.04, 0.18), (0.14, 0.095), (0.24, 0.095), (0.27, 0.125)
    ]
    segs = 14
    rings = []
    for z, r in flask_profile:
        rings.append([Vector((math.cos(i / segs * math.tau) * r, math.sin(i / segs * math.tau) * r, z)) for i in range(segs)])
    new_mesh_obj("PhialBody", build_loft_tube(rings, True, True), m_iron, smooth=True)
    # Glowing emerald potion band bulging cleanly around belly
    make_cyl("PotionBand", 0.268, 0.268, 0.11, 14, m_venom, pos=(0, 0, -0.18))
    # Riveted bronze belly straps
    for z in (-0.25, -0.11):
        make_beveled_torus(f"Strap_{z}", 0.265, 0.024, m_bronze, pos=(0, 0, z))
    # Cork stopper & brass carrying ring
    make_cyl("Cork", 0.075, 0.095, 0.11, 10, m_leather, pos=(0, 0, 0.31), smooth=False)
    make_beveled_torus("TopRing", 0.075, 0.022, m_bronze, pos=(0, 0, 0.42), rot=(math.pi * 0.5, 0, 0))
    export_glb("mire_charm")

    # 4. mire_ring
    clear_scene()
    build_ring_base(m_iron, m_bronze, m_venom, prongs=4)
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"MireThorn_{sgn}", 0.028, 0.12, sgn * 0.04, 0.02, m_bone,
                        pos=(sgn * 0.24, 0, 0.20), rot=(0, sgn * 0.9, 0), segs=5, sides=6)
    export_glb("mire_ring")


# --- SET 4: STAR (Bộ Đá Sao) -----------------------------------------------

def build_star_set():
    m_indigo = make_mat("Star_Indigo", "#2A3E78", 0.55, 0.34)
    m_gold = make_mat("Star_Gold", "#F2C654", 0.92, 0.20)
    m_silver = make_mat("Star_Silver", "#D0E2FA", 0.88, 0.22)
    m_gem = make_mat("Star_Gem", "#8AD8FF", 0.1, 0.12, "#6AC4FF", 1.35)

    # 1. star_armor
    clear_scene()
    build_cuirass_base(m_indigo, m_gold, m_indigo, m_gold, m_silver, shoulder_style="winged")
    # Sweeping starlight wing-fins on shoulders + radiant 4-point star emblem on chest
    for sgn in (-1.0, 1.0):
        make_leaf(f"StarWing_{sgn}", 0.28, 0.12, 0.028, m_gold,
                  pos=(sgn * 0.34, 0.02, 0.26), rot=(-0.3, sgn * 0.25, -sgn * 1.1))
    make_star_emblem("ChestStar", 0.155, 0.055, 0.045, 4, m_gold, pos=(0, -0.245, 0.06))
    make_faceted_gem("ChestStarGem", 0.058, 0.09, 8, m_gem, pos=(0, -0.27, 0.06))
    export_glb("star_armor")

    # 2. star_amulet
    clear_scene()
    build_necklace_chain(m_gold, m_gold)
    # Bold 8-point radiant golden star medallion with sapphire core
    make_beveled_torus("StarHalo", 0.215, 0.030, m_gold, pos=(0, -0.025, -0.32), rot=(math.pi * 0.5, 0, 0))
    make_star_emblem("StarPendant", 0.27, 0.11, 0.058, 8, m_gold, pos=(0, -0.032, -0.32))
    make_faceted_gem("StarGem", 0.105, 0.145, 8, m_gem, pos=(0, -0.068, -0.32))
    export_glb("star_amulet")

    # 3. star_charm (Grounded Brass & Lapis Celestial Astrolabe!)
    clear_scene()
    build_charm_pedestal(m_indigo, m_gold)
    # Three interlocking beveled golden meridian rings seated solidly on pedestal collar
    make_beveled_torus("AstroOuter", 0.24, 0.028, m_gold, pos=(0, 0, 0.10), rot=(math.pi * 0.5, 0, 0))
    make_beveled_torus("AstroTilt1", 0.21, 0.022, m_gold, pos=(0, 0, 0.10), rot=(math.pi * 0.5, 0.65, 0.45))
    make_beveled_torus("AstroTilt2", 0.185, 0.020, m_silver, pos=(0, 0, 0.10), rot=(math.pi * 0.5, -0.65, -0.45))
    # Star-shaped celestial finial on top
    make_star_emblem("AstroFinial", 0.095, 0.036, 0.03, 4, m_gold, pos=(0, 0, 0.39))
    # Glowing sapphire core crystal (NOT blown-out white!)
    make_faceted_gem("AstroCore", 0.105, 0.16, 8, m_gem, pos=(0, 0, 0.10))
    export_glb("star_charm")

    # 4. star_ring
    clear_scene()
    build_ring_base(m_gold, m_indigo, m_gem, prongs=4)
    make_star_emblem("RingStarFront", 0.10, 0.038, 0.03, 4, m_gold, pos=(0, -0.105, 0.32))
    export_glb("star_ring")


# --- SET 5: CORAL (Bộ San Hô Đỏ) -------------------------------------------

def build_coral_set():
    m_teal = make_mat("Coral_Teal", "#22687A", 0.52, 0.38)
    m_coral = make_mat("Coral_Red", "#F0564E", 0.12, 0.42, "#FF4A3A", 0.22)
    m_gold = make_mat("Coral_Gold", "#E8B64C", 0.88, 0.24)
    m_pearl = make_mat("Coral_Pearl", "#FFF4EA", 0.15, 0.14, "#FFE6CC", 0.45)
    m_aqua = make_mat("Coral_Aqua", "#46F2E0", 0.1, 0.14, "#3AECE0", 1.25)

    # 1. coral_armor
    clear_scene()
    build_cuirass_base(m_teal, m_gold, m_coral, m_gold, m_pearl, shoulder_style="layered")
    # Organic branching coral antlers rising smoothly from shoulder pauldrons
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"CoralMain_{sgn}", 0.044, 0.24, sgn * 0.07, 0.05, m_coral,
                        pos=(sgn * 0.35, 0.0, 0.26), rot=(0.0, sgn * 0.28, 0.0))
        make_spike_horn(f"CoralSub_{sgn}", 0.028, 0.15, sgn * 0.09, 0.02, m_coral,
                        pos=(sgn * 0.40, -0.02, 0.34), rot=(0.0, sgn * 0.65, 0.0))
    # Chest coral crest + glowing sea-aqua jewel
    make_star_emblem("CoralCrest", 0.13, 0.07, 0.042, 5, m_coral, pos=(0, -0.24, 0.06))
    make_faceted_gem("CoralGem", 0.065, 0.11, 6, m_aqua, pos=(0, -0.265, 0.06))
    export_glb("coral_armor")

    # 2. coral_amulet
    clear_scene()
    build_necklace_chain(m_gold, m_gold)
    # Bold coral reef frame + pearl & branching red-coral antlers
    make_beveled_torus("CoralBezel", 0.185, 0.040, m_gold, pos=(0, -0.025, -0.31), rot=(math.pi * 0.5, 0, 0))
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"AntlerA_{sgn}", 0.038, 0.22, sgn * 0.08, 0.02, m_coral,
                        pos=(sgn * 0.14, -0.02, -0.22), rot=(0, sgn * 0.45, 0), segs=6, sides=7)
        make_spike_horn(f"AntlerB_{sgn}", 0.026, 0.14, sgn * 0.07, 0.01, m_coral,
                        pos=(sgn * 0.21, -0.02, -0.12), rot=(0, sgn * 0.95, 0), segs=5, sides=6)
    make_sphere("CoralPearl", 0.128, m_pearl, pos=(0, -0.052, -0.31))
    export_glb("coral_amulet")

    # 3. coral_charm
    clear_scene()
    build_charm_pedestal(m_teal, m_gold)
    make_beveled_torus("ReefRing", 0.21, 0.036, m_gold, pos=(0, 0, 0.08), rot=(math.pi * 0.5, 0, 0))
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"ReefBranch_{sgn}", 0.038, 0.24, sgn * 0.09, 0.04, m_coral,
                        pos=(sgn * 0.17, 0, 0.16), rot=(0, sgn * 0.42, 0))
        make_spike_horn(f"ReefTwig_{sgn}", 0.024, 0.13, sgn * 0.07, 0.02, m_coral,
                        pos=(sgn * 0.23, 0, 0.28), rot=(0, sgn * 0.95, 0))
    make_faceted_gem("ReefHeart", 0.095, 0.16, 6, m_aqua, pos=(0, 0, 0.08))
    export_glb("coral_charm")

    # 4. coral_ring
    clear_scene()
    build_ring_base(m_gold, m_coral, m_pearl, prongs=4)
    make_sphere("CoralRingPearl", 0.125, m_pearl, pos=(0, 0, 0.41))
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"CoralCrown_{sgn}", 0.026, 0.15, sgn * 0.05, 0.02, m_coral,
                        pos=(sgn * 0.14, 0, 0.34), rot=(0, sgn * 0.45, 0), segs=5, sides=6)
    export_glb("coral_ring")


# --- SET 6: ECLIPSE (Bộ Nhật Nguyệt) ---------------------------------------

def build_eclipse_set():
    m_violet = make_mat("Eclipse_Violet", "#3B2662", 0.62, 0.30)
    m_gold = make_mat("Eclipse_Gold", "#F5C84C", 0.94, 0.18)
    m_silver = make_mat("Eclipse_Silver", "#D6E2F5", 0.92, 0.18)
    m_gem = make_mat("Eclipse_Gem", "#D478FF", 0.1, 0.12, "#C25CFF", 1.50)

    # 1. eclipse_armor
    clear_scene()
    build_cuirass_base(m_violet, m_gold, m_violet, m_gold, m_silver, shoulder_style="winged")
    # Asymmetric Sun (left) & Moon (right) shoulder ornaments + iconic Eclipse chest medallion
    make_star_emblem("SunPauldron", 0.14, 0.08, 0.036, 8, m_gold, pos=(-0.38, -0.02, 0.27), rot=(0, -0.55, 0.2))
    make_crescent("MoonPauldron", 0.125, 0.036, m_silver, pos=(0.38, -0.02, 0.27), rot=(0, 0.55, -0.2))
    make_star_emblem("ChestSun", 0.145, 0.095, 0.038, 12, m_gold, pos=(0, -0.242, 0.06))
    make_crescent("ChestMoon", 0.105, 0.044, m_silver, pos=(0.01, -0.258, 0.06))
    make_faceted_gem("ChestVoidGem", 0.052, 0.08, 8, m_gem, pos=(-0.025, -0.268, 0.06))
    export_glb("eclipse_armor")

    # 2. eclipse_amulet
    clear_scene()
    build_necklace_chain(m_gold, m_gold)
    make_star_emblem("AmSun", 0.26, 0.17, 0.050, 12, m_gold, pos=(0, -0.025, -0.33))
    make_crescent("AmMoon", 0.19, 0.064, m_silver, pos=(0.02, -0.052, -0.33))
    make_faceted_gem("AmVoidGem", 0.095, 0.145, 8, m_gem, pos=(-0.038, -0.072, -0.33))
    export_glb("eclipse_amulet")

    # 3. eclipse_charm (SOLIDLY CONNECTED pedestal -> golden pillar -> Eclipse Relic!)
    clear_scene()
    build_charm_pedestal(m_violet, m_gold)
    # Sturdy golden connecting stem from pedestal neck (-0.13) straight into sunburst (+0.08)
    make_cyl("EclipseStem", 0.055, 0.042, 0.16, 10, m_gold, pos=(0, 0, -0.08))
    make_star_emblem("CharmSun", 0.25, 0.165, 0.055, 12, m_gold, pos=(0, 0, 0.12))
    make_crescent("CharmMoon", 0.175, 0.068, m_silver, pos=(0.02, -0.02, 0.12))
    make_beveled_torus("CharmOrbit", 0.28, 0.022, m_silver, pos=(0, 0, 0.12), rot=(1.15, 0.35, 0.0))
    make_faceted_gem("CharmGem", 0.085, 0.13, 8, m_gem, pos=(-0.035, -0.035, 0.12))
    export_glb("eclipse_charm")

    # 4. eclipse_ring
    clear_scene()
    build_ring_base(m_gold, m_silver, m_gem, prongs=4)
    make_crescent("RingMoon", 0.14, 0.036, m_silver, pos=(0.02, 0, 0.39), rot=(0, 0, 0.2))
    export_glb("eclipse_ring")


# --- SET 7: DRAGONSCALE (Bộ Vảy Rồng — Endgame UR!) ------------------------

def build_dragonscale_set():
    m_crimson = make_mat("Dragon_Crimson", "#8E1E1E", 0.62, 0.32)
    m_obsidian = make_mat("Dragon_Obsidian", "#261E24", 0.75, 0.34)
    m_gold = make_mat("Dragon_Gold", "#F5B83E", 0.94, 0.20)
    m_magma = make_mat("Dragon_Magma", "#FF6820", 0.1, 0.14, "#FF5414", 1.75)

    # 1. dragonscale_armor
    clear_scene()
    build_cuirass_base(m_crimson, m_gold, m_obsidian, m_obsidian, m_gold, shoulder_style="winged")
    # Prominent gold-edged overlapping diamond dragon scales across front breastplate
    for row, (z, xs) in enumerate([(0.06, [-0.11, 0.0, 0.11]), (-0.04, [-0.075, 0.075]), (-0.13, [-0.08, 0.0, 0.08])]):
        for idx, x in enumerate(xs):
            y = -0.245 + abs(x) * 0.24
            make_leaf(f"Scale_{row}_{idx}", 0.135, 0.11, 0.034, m_gold if row == 1 else m_obsidian,
                      pos=(x, y, z), rot=(-math.pi * 0.52, 0, x * 1.2), curl=0.018)
    # Fierce curved black-steel dragon horns + gold ridges on shoulders
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"DragonHorn_{sgn}", 0.056, 0.30, sgn * 0.10, 0.06, m_obsidian,
                        pos=(sgn * 0.36, 0.0, 0.26), rot=(0.0, sgn * 0.32, 0.0))
        make_spike_horn(f"DragonSubHorn_{sgn}", 0.036, 0.18, sgn * 0.08, 0.02, m_gold,
                        pos=(sgn * 0.41, -0.04, 0.18), rot=(0.0, sgn * 0.85, 0.0))
    # Blazing dragon-heart crystal on upper sternum
    make_beveled_torus("HeartFrame", 0.095, 0.028, m_gold, major_seg=6, pos=(0, -0.245, 0.15), rot=(math.pi * 0.5, 0, 0))
    make_faceted_gem("DragonHeart", 0.078, 0.13, 6, m_magma, pos=(0, -0.262, 0.15))
    export_glb("dragonscale_armor")

    # 2. dragonscale_amulet
    clear_scene()
    build_necklace_chain(m_obsidian, m_gold)
    # Bold dragon-claw gold & obsidian crest gripping blazing magma heart
    make_beveled_torus("DragPendantRing", 0.22, 0.046, m_gold, pos=(0, -0.025, -0.32), rot=(math.pi * 0.5, 0, 0))
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"DragWing_{sgn}", 0.052, 0.28, sgn * 0.11, 0.04, m_crimson,
                        pos=(sgn * 0.17, -0.02, -0.32), rot=(0, sgn * 0.72, 0))
        make_spike_horn(f"DragClaw_{sgn}", 0.032, 0.16, -sgn * 0.06, 0.0, m_gold,
                        pos=(sgn * 0.15, -0.048, -0.45), rot=(0, -sgn * 0.35, 0))
    make_faceted_gem("DragRuby", 0.145, 0.26, 6, m_magma, pos=(0, -0.055, -0.32))
    export_glb("dragonscale_amulet")

    # 3. dragonscale_charm
    clear_scene()
    build_charm_pedestal(m_obsidian, m_gold)
    make_cyl("DragStem", 0.058, 0.046, 0.14, 10, m_gold, pos=(0, 0, -0.08))
    make_beveled_torus("DragCrestRing", 0.23, 0.042, m_crimson, pos=(0, 0, 0.11), rot=(math.pi * 0.5, 0, 0))
    make_beveled_torus("DragGoldTrim", 0.235, 0.020, m_gold, pos=(0, -0.028, 0.11), rot=(math.pi * 0.5, 0, 0))
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"CrestHorn_{sgn}", 0.046, 0.26, sgn * 0.10, 0.06, m_obsidian,
                        pos=(sgn * 0.16, 0, 0.24), rot=(0, sgn * 0.42, 0))
        make_leaf(f"CrestWing_{sgn}", 0.22, 0.11, 0.030, m_crimson,
                  pos=(sgn * 0.22, 0, 0.10), rot=(-math.pi * 0.5, -sgn * 0.3, -sgn * 1.4))
    make_faceted_gem("DragCharmCore", 0.11, 0.20, 6, m_magma, pos=(0, 0, 0.11))
    export_glb("dragonscale_charm")

    # 4. dragonscale_ring
    clear_scene()
    build_ring_base(m_crimson, m_gold, m_magma, prongs=4)
    # Sculpted obsidian dragon-scale ridges along ring shoulders (flush, NOT detached!)
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"DragRingHorn_{sgn}", 0.032, 0.14, -sgn * 0.04, 0.02, m_obsidian,
                        pos=(sgn * 0.22, 0, 0.24), rot=(0, sgn * 0.55, 0), segs=5, sides=6)
    export_glb("dragonscale_ring")


# --- EARLY-GAME UPGRADED GEAR (3 GLBs: cloak_moss, armor_bone, compass_aether) ---

def build_starter_gear():
    # 1. cloak_moss (Áo Choàng Rêu — cozy open-front sculpted hooded ranger cloak with shoulder mantle & leaf brooch!)
    clear_scene()
    m_moss = make_mat("Cloak_Moss", "#34723A", 0.02, 0.76)
    m_moss_lt = make_mat("Cloak_Trim", "#68BD54", 0.05, 0.62)
    m_tunic = make_mat("Cloak_Tunic", "#5C3E26", 0.05, 0.78)
    m_leather = make_mat("Cloak_Leather", "#3D291A", 0.05, 0.72)
    m_bronze = make_mat("Cloak_Bronze", "#E6B64A", 0.88, 0.25)
    m_gem = make_mat("Cloak_Gem", "#7CFFB2", 0.1, 0.15, "#5EFF98", 1.15)
    # Inner dark-brown leather ranger tunic visible through the open front V-split!
    make_cyl("InnerTunic", 0.21, 0.17, 0.66, 16, m_tunic, pos=(0, -0.01, -0.06))
    make_cyl("InnerBelt", 0.195, 0.195, 0.085, 16, m_leather, pos=(0, -0.01, -0.14))
    make_box("InnerBuckle", (0.09, 0.04, 0.075), m_bronze, pos=(0, -0.195, -0.14), bevel=0.01)
    # Open-front draped moss cloak wrapping around sides and back (leaves front V-opening!)
    u_segs = 18  # -145 deg .. +145 deg around back (+Y) leaving 70 deg front opening at -Y!
    v_segs = 7
    bm = bmesh.new()
    outer, inner = [], []
    thick = 0.032
    for iv in range(v_segs + 1):
        tv = iv / v_segs  # 0 bottom hem -> 1 collar
        z = -0.42 + tv * 0.72
        rx = 0.37 - tv * 0.14
        ry = 0.27 - tv * 0.10
        open_half = math.radians(38.0 - tv * 24.0)  # wide V-split at hem, meets at throat clasp
        o_row, i_row = [], []
        for iu in range(u_segs + 1):
            tu = iu / u_segs
            # Sweep from front-right (-pi/2 + open_half) around back (+pi/2) to front-left (3*pi/2 - open_half)
            a = (-math.pi * 0.5 + open_half) + tu * (math.tau - 2.0 * open_half)
            pleat = 0.024 * math.sin(tu * math.pi * 7.0) * (1.0 - tv * 0.8)
            nx, ny = math.cos(a), math.sin(a)
            px = nx * (rx + pleat)
            py = ny * (ry + pleat)
            o_row.append(bm.verts.new((px, py, z)))
            i_row.append(bm.verts.new((px - nx * thick, py - ny * thick, z)))
        outer.append(o_row)
        inner.append(i_row)
    for iv in range(v_segs):
        for iu in range(u_segs):
            bm.faces.new((outer[iv][iu], outer[iv][iu + 1], outer[iv + 1][iu + 1], outer[iv + 1][iu]))
            bm.faces.new((inner[iv][iu + 1], inner[iv][iu], inner[iv + 1][iu], inner[iv + 1][iu + 1]))
    for iu in range(u_segs):
        bm.faces.new((inner[0][iu], inner[0][iu + 1], outer[0][iu + 1], outer[0][iu]))
        bm.faces.new((outer[v_segs][iu], outer[v_segs][iu + 1], inner[v_segs][iu + 1], inner[v_segs][iu]))
    for iv in range(v_segs):
        bm.faces.new((inner[iv][0], outer[iv][0], outer[iv + 1][0], inner[iv + 1][0]))
        bm.faces.new((outer[iv][u_segs], inner[iv][u_segs], inner[iv + 1][u_segs], outer[iv + 1][u_segs]))
    new_mesh_obj("CloakBody", bm, m_moss, smooth=True)
    # Sculpted hollow open hood framing the dark shadow cavity
    hood_rings = []
    for z, rx, ry, y_off in [(0.28, 0.19, 0.17, 0.03), (0.40, 0.20, 0.19, 0.05), (0.52, 0.13, 0.16, 0.09), (0.56, 0.04, 0.06, 0.13)]:
        hood_rings.append([Vector((math.cos(i / 16 * math.tau) * rx, y_off + math.sin(i / 16 * math.tau) * ry, z)) for i in range(16)])
    new_mesh_obj("CloakHood", build_loft_tube(hood_rings, True, True), m_moss, smooth=True)
    m_hood_cav = make_mat("Cloak_Cavity", "#18241A", 0.0, 0.95)
    make_sphere("HoodShadow", 0.13, m_hood_cav, pos=(0, -0.05, 0.39), scale=(0.95, 0.65, 1.05))
    # Layered leafy shoulder capelet & gold-leaf clasp brooch at throat
    for sgn in (-1.0, 1.0):
        make_hero_pauldron("CloakMantle", sgn, m_moss_lt, m_moss, m_moss)
    make_box("ClaspStrap", (0.22, 0.045, 0.052), m_leather, pos=(0, -0.175, 0.24), bevel=0.012)
    make_beveled_torus("BroochRim", 0.062, 0.018, m_bronze, pos=(0, -0.205, 0.24), rot=(math.pi * 0.5, 0, 0))
    make_faceted_gem("BroochGem", 0.045, 0.075, 6, m_gem, pos=(0, -0.215, 0.24))
    export_glb("cloak_moss")

    # 2. armor_bone (Giáp Xương Cổ — sculpted dark leather cuirass reinforced with carved ancient bone ribs & pauldrons!)
    clear_scene()
    m_dark_l = make_mat("Bone_Leather", "#3A302E", 0.10, 0.68)
    m_bone = make_mat("Bone_Ivory", "#E6DEC8", 0.05, 0.48)
    m_iron = make_mat("Bone_Iron", "#5E626A", 0.78, 0.40)
    m_soul = make_mat("Bone_Soul", "#6CEEFF", 0.1, 0.15, "#5AE6FF", 1.30)
    build_cuirass_base(m_dark_l, m_bone, m_dark_l, m_iron, m_bone, shoulder_style="layered")
    # Sculpted curved ivory bone rib-plates hugging the chest
    for row, z in enumerate([0.11, 0.02, -0.07]):
        for sgn in (-1.0, 1.0):
            make_curved_plate(f"BoneRib_{row}_{sgn}", 0.17, 0.038, 0.032, 0.26, m_bone,
                              taper_bot=0.92, pos=(sgn * 0.10, -0.225, z),
                              rot=(0.0, sgn * 0.16, -sgn * 0.25))
    # Twin ivory bone spikes on shoulders + glowing pale soul-stone in sternum
    for sgn in (-1.0, 1.0):
        make_spike_horn(f"BoneSpike_{sgn}", 0.042, 0.21, sgn * 0.05, 0.03, m_bone,
                        pos=(sgn * 0.36, 0.0, 0.27), rot=(0, sgn * 0.35, 0))
    make_faceted_gem("SoulCore", 0.058, 0.105, 6, m_soul, pos=(0, -0.245, 0.07))
    export_glb("armor_bone")

    # 3. compass_aether (La Bàn Aether — tilted hero brass astrolabe-compass with razor-sharp glowing cyan needle!)
    clear_scene()
    m_brass = make_mat("Comp_Brass", "#E8B848", 0.90, 0.24)
    m_face = make_mat("Comp_Face", "#1D3252", 0.30, 0.26)
    m_needle = make_mat("Comp_Needle", "#58F2FF", 0.1, 0.12, "#46E8FF", 1.75)
    m_red = make_mat("Comp_Red", "#FF5244", 0.2, 0.25, "#FF3C2E", 0.85)
    tilt = math.radians(58)
    # Normal vector pointing OUT of the compass dial face: (0, -sin(tilt), cos(tilt))
    n_face = Vector((0.0, -math.sin(tilt), math.cos(tilt)))
    make_cyl("CompCase", 0.34, 0.34, 0.12, 24, m_brass, pos=(0, 0, 0), rot=(tilt, 0, 0))
    make_beveled_torus("CompRim", 0.33, 0.048, m_brass, pos=tuple(n_face * 0.055), rot=(tilt, 0, 0))
    make_cyl("CompDial", 0.288, 0.288, 0.02, 24, m_face, pos=tuple(n_face * 0.052), rot=(tilt, 0, 0))
    # Raised golden compass rose + glowing cyan/crimson needle floating cleanly above dial face
    make_star_emblem("CompRose", 0.23, 0.068, 0.022, 4, m_brass, pos=tuple(n_face * 0.072), rot=(tilt - math.pi * 0.5, 0, 0))
    make_leaf("NeedleN", 0.24, 0.072, 0.028, m_needle, pos=tuple(n_face * 0.095), rot=(tilt - math.pi * 0.5, 0, -0.45), curl=0.0)
    make_leaf("NeedleS", 0.20, 0.062, 0.024, m_red, pos=tuple(n_face * 0.095), rot=(tilt - math.pi * 0.5, 0, math.pi - 0.45), curl=0.0)
    make_sphere("CompPin", 0.046, m_brass, pos=tuple(n_face * 0.11))
    # Top hanging fob ring
    make_beveled_torus("CompFob", 0.088, 0.026, m_brass, pos=(0, 0.18, 0.31), rot=(math.pi * 0.5, 0, 0))
    export_glb("compass_aether")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    build_grove_set()
    build_tide_set()
    build_mire_set()
    build_star_set()
    build_coral_set()
    build_eclipse_set()
    build_dragonscale_set()
    build_starter_gear()
    print("[SUCCESS] Built and exported all 31 stylized 3D equipment GLBs!")


if __name__ == "__main__":
    main()
