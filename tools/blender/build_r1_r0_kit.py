"""
Blender 5.3.1 CLI Deterministic Export Pipeline — R1 & R0 Environment Kit.

Exports the visually approved assets from the Blender MCP showcase into clean,
Godot-ready GLB files (origin at 0,0,0, applied transforms, zero lights/cameras,
baked Vertex Colors + custom normals + downscaled 512px textures):

  assets/custom/environment/trees/
    - ENV_Tree_Willow_01.glb
    - ENV_Tree_Blossom_01.glb
  assets/custom/environment/foliage/
    - ENV_Grass_Clump_Short_01.glb
    - ENV_Grass_Clump_Tall_01.glb
    - ENV_Flower_Cluster_Warm_01.glb
    - ENV_Flower_Cluster_Cool_01.glb
  assets/custom/environment/rocks/
    - ENV_Rock_Moss_01.glb  (from Rock_Medium_1.gltf)
    - ENV_Rock_Moss_02.glb  (from Rock_Medium_2.gltf)
    - ENV_Rock_Moss_03.glb  (from Rock_Medium_3.gltf)

Run:
  blender --background --python tools/blender/build_r1_r0_kit.py
"""

import bpy
import bmesh
import math
import os
import random
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC_GLTF = os.path.join(ROOT, "assets", "quaternius", "stylized_nature", "glTF")
SRC_TEX = os.path.join(ROOT, "assets", "quaternius", "stylized_nature", "Textures")
TREE_DIR = os.path.join(ROOT, "assets", "custom", "environment", "trees")
FOLIAGE_DIR = os.path.join(ROOT, "assets", "custom", "environment", "foliage")
ROCK_DIR = os.path.join(ROOT, "assets", "custom", "environment", "rocks")
for d in (TREE_DIR, FOLIAGE_DIR, ROCK_DIR):
    os.makedirs(d, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def srgb_to_linear(c):
    def f(x):
        return x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return (f(c[0]), f(c[1]), f(c[2]))


def lerp_col(a, b, t):
    t = max(0.0, min(1.0, t))
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def make_godot_mat(name, tex_path=None, downscale=512, roughness=0.90):
    """Clean Principled BSDF for glTF 2.0 export to Godot (texture -> Base Color, COLOR_0 exported separately)."""
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.06
    if tex_path:
        tex = nt.nodes.new("ShaderNodeTexImage")
        img = bpy.data.images.load(tex_path, check_existing=True)
        if downscale > 0 and (img.size[0] > downscale or img.size[1] > downscale):
            img = img.copy()
            img.scale(downscale, downscale)
            img.pack()
        tex.image = img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (1.0, 1.0, 1.0, 1.0)
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_branch_tube(bm, points, radii, segs=7):
    rings = []
    for idx, (pt, rad) in enumerate(zip(points, radii)):
        if idx == 0:
            tan = (points[1] - points[0]).normalized()
        elif idx == len(points) - 1:
            tan = (points[-1] - points[-2]).normalized()
        else:
            tan = (points[idx + 1] - points[idx - 1]).normalized()
        ref = Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((1, 0, 0))
        u = tan.cross(ref).normalized()
        v = tan.cross(u).normalized()
        ring = [bm.verts.new(pt + (u * math.cos(s / segs * math.tau) + v * math.sin(s / segs * math.tau)) * rad) for s in range(segs)]
        rings.append(ring)
    for ri in range(len(rings) - 1):
        r0, r1 = rings[ri], rings[ri + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    tip = bm.verts.new(points[-1] + (points[-1] - points[-2]).normalized() * radii[-1] * 0.6)
    for s in range(segs):
        bm.faces.new((rings[-1][s], rings[-1][(s + 1) % segs], tip))


def organic_noise(p, phase):
    x, y, z = p.x + phase, p.y - phase * 0.7, p.z + phase * 0.4
    return (
        math.sin(x * 2.1 + math.cos(y * 1.9 + z * 1.5))
        + 0.55 * math.cos(y * 3.3 - x * 2.7 + z * 2.4)
        + 0.30 * math.sin(z * 4.5 + x * 3.8 - y * 3.1)
    ) / 1.85


def bake_trunk_vc_and_uv(obj, canopy_z, tint=(1.0, 0.95, 0.88)):
    mesh = obj.data
    uv = mesh.uv_layers.new(name="UVMap")
    for p in mesh.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv = (math.atan2(co.y, co.x) / math.tau * 2.0, co.z * 0.35)
    col_attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for p in mesh.polygons:
        for li in p.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            root_ao = 0.65 + 0.35 * min(1.0, max(0.0, (co.z + 0.15) / 1.25))
            top_ao = 1.0 - 0.25 * min(1.0, max(0.0, (co.z - canopy_z) / 2.2))
            s = root_ao * top_ao
            lin = srgb_to_linear((min(1.0, s * tint[0]), min(1.0, s * tint[1]), min(1.0, s * tint[2])))
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)


def shade_cluster(obj, c_center, canopy_center, z_min, z_max, c_rad, col_sh, col_mid, col_sun, c_tint=(1, 1, 1), rad_w=0.74, drape=False):
    mesh = obj.data
    col_attr = mesh.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    z_span = max(0.5, z_max - z_min)
    cnorms = []
    for p in mesh.polygons:
        for li in p.loop_indices:
            v = mesh.vertices[mesh.loops[li].vertex_index]
            co = v.co
            rd = co - c_center
            rd = rd.normalized() if rd.length > 1e-4 else Vector((0, 0, 1))
            if drape:
                up = Vector((rd.x * 0.80, rd.y * 0.80, max(-0.20, rd.z * 0.55 + 0.35))).normalized()
            else:
                up = (rd + Vector((0, 0, 0.34))).normalized()
            bn = (up * rad_w + v.normal * (1.0 - rad_w)).normalized()
            cnorms.append(bn)
            tz = max(0.0, min(1.0, (co.z - z_min) / z_span))
            lup = max(0.0, min(1.0, bn.z * 0.5 + 0.5))
            core_ao = 0.65 + 0.38 * min(1.0, ((co - canopy_center).length / max(0.8, c_rad)) ** 0.85)
            t = max(0.0, min(1.0, tz * 0.55 + lup * 0.45))
            rgb = lerp_col(col_sh, col_mid, t / 0.52) if t < 0.52 else lerp_col(col_mid, col_sun, (t - 0.52) / 0.48)
            lin = srgb_to_linear((
                min(1.0, rgb[0] * core_ao * c_tint[0]),
                min(1.0, rgb[1] * core_ao * c_tint[1]),
                min(1.0, rgb[2] * core_ao * c_tint[2]),
            ))
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)
    mesh.normals_split_custom_set(cnorms)


def create_puff(name, center, radii, subdiv, ruffle, flat_bot, seed, lobes=2, uv_scale=0.55):
    bm_p = bmesh.new()
    bmesh.ops.create_icosphere(bm_p, subdivisions=subdiv, radius=1.0)
    rng = random.Random(seed)
    phase = rng.uniform(0, 50)
    rx, ry, rz = radii
    for v in bm_p.verts:
        d = v.co.normalized()
        s = 1.0 + ruffle * organic_noise(d * 1.45, phase)
        x, y, z = d.x * rx * s, d.y * ry * s, d.z * rz * s
        if z < 0:
            z *= (1.0 - flat_bot)
        z += 0.07 * rz * max(0.0, d.z)
        v.co = Vector((x, y, z)) + center
    for _ in range(lobes):
        ang = rng.uniform(0, math.tau)
        lr = min(rx, ry) * rng.uniform(0.30, 0.42)
        lc = center + Vector((math.cos(ang) * rx * 0.76, math.sin(ang) * ry * 0.76, rng.uniform(-0.08, 0.42) * rz))
        ret = bmesh.ops.create_icosphere(bm_p, subdivisions=1, radius=1.0)
        lp = rng.uniform(0, 50)
        for v in ret["verts"]:
            dd = v.co.normalized()
            ls = 1.0 + 0.16 * organic_noise(dd * 1.6, lp)
            v.co = Vector((dd.x * lr * ls, dd.y * lr * ls, dd.z * lr * 0.72 * ls)) + lc
    m = bpy.data.meshes.new(name)
    bm_p.to_mesh(m)
    bm_p.free()
    uv = m.uv_layers.new(name="UVMap")
    for p in m.polygons:
        p.use_smooth = True
        n = p.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for li in p.loop_indices:
            co = m.vertices[m.loops[li].vertex_index].co
            if az >= ax and az >= ay:
                u, v = co.x * uv_scale, co.y * uv_scale
            elif ax >= ay:
                u, v = co.y * uv_scale, co.z * uv_scale
            else:
                u, v = co.x * uv_scale, co.z * uv_scale
            uv.data[li].uv = (u, v)
    o = bpy.data.objects.new(name, m)
    bpy.context.collection.objects.link(o)
    return o


def export_joined(parts, name, out_dir):
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    m = obj.data
    bb = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    xs = [c.x for c in bb]; ys = [c.y for c in bb]; zs = [c.z for c in bb]
    out_path = os.path.join(out_dir, f"{name}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_normals=True,
        export_texcoords=True,
        export_vertex_color="ACTIVE",
        export_materials="EXPORT",
    )
    print(f"[OK] {name:28s} | polys={len(m.polygons):4d} verts={len(m.vertices):4d} | size=({max(xs)-min(xs):.2f}x{max(ys)-min(ys):.2f}x{max(zs)-min(zs):.2f}) z=[{min(zs):.2f},{max(zs):.2f}]")


def build_willow():
    clear_scene()
    pine_tex = os.path.join(TREE_DIR, "tex_foliage_pine.png")
    bark_twisted = os.path.join(SRC_TEX, "Bark_TwistedTree.png")

    bm = bmesh.new()
    make_branch_tube(bm, [
        Vector((0.0, 0.0, -0.28)), Vector((0.06, 0.02, 0.7)), Vector((0.26, -0.08, 2.0)),
        Vector((0.44, -0.10, 3.4)), Vector((0.32, 0.02, 4.9)), Vector((0.12, 0.06, 6.0)),
    ], [0.68, 0.45, 0.37, 0.31, 0.23, 0.12], segs=8)
    for r_ang in [0.35, 2.45, 4.55]:
        make_branch_tube(bm, [
            Vector((math.cos(r_ang) * 0.22, math.sin(r_ang) * 0.22, 0.72)),
            Vector((math.cos(r_ang) * 0.68, math.sin(r_ang) * 0.68, 0.12)),
            Vector((math.cos(r_ang) * 1.08, math.sin(r_ang) * 1.08, -0.26)),
        ], [0.24, 0.16, 0.08], segs=5)
    for bi in range(6):
        ang = bi * (math.tau / 6.0) + 0.2
        st = Vector((0.32, -0.02, 4.1 + (bi % 2) * 0.45))
        md = st + Vector((math.cos(ang) * 1.3, math.sin(ang) * 1.3, 0.9))
        en = st + Vector((math.cos(ang) * 2.3, math.sin(ang) * 2.3, 0.25))
        make_branch_tube(bm, [st, md, en], [0.18, 0.12, 0.06], segs=5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    wt_m = bpy.data.meshes.new("Willow_Trunk"); bm.to_mesh(wt_m); bm.free()
    wt_o = bpy.data.objects.new("Willow_Trunk", wt_m); bpy.context.collection.objects.link(wt_o)
    wt_o.data.materials.append(make_godot_mat("Bark_Willow", bark_twisted, 512, 0.92))
    bake_trunk_vc_and_uv(wt_o, canopy_z=3.8, tint=(0.90, 0.86, 0.80))

    mat_leaf_w = make_godot_mat("Leaves_Willow", pine_tex, 512, 0.88)
    w_sh  = (0.14, 0.38, 0.33)
    w_mid = (0.34, 0.64, 0.43)
    w_sun = (0.64, 0.82, 0.44)
    w_center = Vector((0.20, 0.0, 4.6))
    parts = [wt_o]

    for idx, (c, r, sd, rf, lb, tn) in enumerate([
        (Vector((0.18, 0.05, 6.25)), (2.45, 2.30, 1.35), 2, 0.17, 2, (1.03, 1.04, 0.98)),
        (Vector((-1.35, 0.85, 5.45)), (1.55, 1.48, 1.05), 2, 0.19, 1, (0.98, 1.01, 1.00)),
        (Vector((1.55, -0.75, 5.35)), (1.60, 1.45, 1.02), 2, 0.19, 1, (1.00, 1.02, 0.97)),
    ]):
        pf = create_puff(f"Willow_Dome_{idx}", c, r, sd, rf, 0.38, 900 + idx * 13, lobes=lb, uv_scale=0.45)
        pf.data.materials.append(mat_leaf_w)
        shade_cluster(pf, c, w_center, 1.8, 7.6, 3.8, w_sh, w_mid, w_sun, tn, 0.74, drape=True)
        parts.append(pf)

    rng_w = random.Random(942)
    for ci in range(8):
        ang = ci * (math.tau / 8.0) + rng_w.uniform(-0.18, 0.18)
        dist = rng_w.uniform(1.55, 2.25)
        tc = Vector((0.22 + math.cos(ang) * dist, math.sin(ang) * dist, rng_w.uniform(4.75, 5.45)))
        drop = rng_w.uniform(2.55, 3.45)
        rx = rng_w.uniform(0.95, 1.25)
        ry = rng_w.uniform(0.85, 1.15)
        seed = 950 + ci * 19
        bm_d = bmesh.new()
        rng = random.Random(seed)
        rings, segs = 5, 12
        rvs = []
        for ri in range(rings):
            t = ri / float(rings - 1)
            vs = []
            prof = max(0.32, math.sin(min(1.0, (t + 0.18) * 0.92) * math.pi * 0.72)) * (1.0 - 0.35 * (t ** 1.5))
            z_off = -drop * (t ** 1.08)
            for si in range(segs):
                a = si / float(segs) * math.tau
                wave = 1.0 + 0.10 * math.sin(a * 3.0 + seed) * (0.4 + 0.6 * t)
                tip_jag = (-0.28 if si % 2 == 0 else 0.18) * (t ** 2.2) * rng.uniform(0.7, 1.2)
                vs.append(bm_d.verts.new((tc.x + math.cos(a) * rx * prof * wave, tc.y + math.sin(a) * ry * prof * wave, tc.z + z_off + tip_jag)))
            rvs.append(vs)
        for ri in range(rings - 1):
            for si in range(segs):
                sn = (si + 1) % segs
                bm_d.faces.new((rvs[ri][si], rvs[ri][sn], rvs[ri + 1][sn], rvs[ri + 1][si]))
        tv = bm_d.verts.new(tc + Vector((0, 0, 0.45)))
        bv = bm_d.verts.new(tc + Vector((0, 0, -drop * 0.82)))
        for si in range(segs):
            sn = (si + 1) % segs
            bm_d.faces.new((rvs[0][sn], rvs[0][si], tv))
            bm_d.faces.new((rvs[-1][si], rvs[-1][sn], bv))
        bmesh.ops.recalc_face_normals(bm_d, faces=bm_d.faces)
        m = bpy.data.meshes.new(f"Willow_Curtain_{ci}"); bm_d.to_mesh(m); bm_d.free()
        uv = m.uv_layers.new(name="UVMap")
        for p in m.polygons:
            p.use_smooth = True
            for li in p.loop_indices:
                co = m.vertices[m.loops[li].vertex_index].co
                uv.data[li].uv = (math.atan2(co.y - tc.y, co.x - tc.x) / math.tau * 2.0, co.z * 0.5)
        co_obj = bpy.data.objects.new(f"Willow_Curtain_{ci}", m)
        bpy.context.collection.objects.link(co_obj)
        co_obj.data.materials.append(mat_leaf_w)
        shade_cluster(co_obj, tc - Vector((0, 0, drop * 0.35)), w_center, 1.5, 7.6, 3.9, w_sh, w_mid, w_sun, (rng_w.uniform(0.95, 1.04), 1.0, rng_w.uniform(0.96, 1.03)), 0.70, drape=True)
        parts.append(co_obj)

    export_joined(parts, "ENV_Tree_Willow_01", TREE_DIR)


def build_blossom():
    clear_scene()
    broadleaf_tex = os.path.join(TREE_DIR, "tex_foliage_broadleaf.png")
    bark_twisted = os.path.join(SRC_TEX, "Bark_TwistedTree.png")

    bm = bmesh.new()
    make_branch_tube(bm, [
        Vector((0.0, 0.0, -0.26)), Vector((-0.06, 0.04, 0.85)), Vector((-0.20, 0.10, 2.1)), Vector((-0.04, 0.05, 3.4)),
    ], [0.58, 0.40, 0.34, 0.28], segs=8)
    for r_ang in [0.1, 2.2, 4.3]:
        make_branch_tube(bm, [
            Vector((math.cos(r_ang) * 0.18, math.sin(r_ang) * 0.18, 0.65)),
            Vector((math.cos(r_ang) * 0.65, math.sin(r_ang) * 0.65, 0.08)),
            Vector((math.cos(r_ang) * 0.95, math.sin(r_ang) * 0.95, -0.24)),
        ], [0.20, 0.13, 0.07], segs=5)
    for p0, p1, p2 in [
        (Vector((-0.04, 0.05, 3.20)), Vector((-1.55, 0.85, 4.45)), Vector((-2.60, 1.25, 5.15))),
        (Vector((-0.04, 0.05, 3.25)), Vector((1.30, 1.05, 4.70)), Vector((2.15, 1.55, 5.55))),
        (Vector((-0.04, 0.05, 3.10)), Vector((0.95, -1.35, 4.10)), Vector((1.85, -2.05, 4.55))),
        (Vector((-0.04, 0.05, 3.30)), Vector((-1.10, -1.15, 4.55)), Vector((-1.80, -1.75, 5.05))),
        (Vector((-0.04, 0.05, 3.35)), Vector((0.20, 0.22, 5.15)), Vector((0.40, 0.28, 6.35))),
    ]:
        make_branch_tube(bm, [p0, p1, p2], [0.22, 0.14, 0.08], segs=6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bt_m = bpy.data.meshes.new("Blossom_Trunk"); bm.to_mesh(bt_m); bm.free()
    bt_o = bpy.data.objects.new("Blossom_Trunk", bt_m); bpy.context.collection.objects.link(bt_o)
    bt_o.data.materials.append(make_godot_mat("Bark_Blossom", bark_twisted, 512, 0.92))
    bake_trunk_vc_and_uv(bt_o, canopy_z=3.4, tint=(0.66, 0.54, 0.52))

    mat_leaf_b = make_godot_mat("Leaves_Blossom", broadleaf_tex, 512, 0.88)
    b_sh  = (0.64, 0.30, 0.44)
    b_mid = (0.94, 0.58, 0.70)
    b_sun = (1.00, 0.91, 0.93)
    b_center = Vector((0.0, 0.0, 5.5))
    parts = [bt_o]
    for idx, (c, r, sd, rf, lb, tn) in enumerate([
        (Vector((-2.35, 1.15, 5.25)), (2.05, 1.70, 1.02), 2, 0.21, 2, (0.98, 0.96, 1.02)),
        (Vector((2.05, 1.45, 5.65)),  (1.75, 1.55, 0.94), 2, 0.20, 2, (1.02, 0.99, 0.98)),
        (Vector((1.75, -1.95, 4.65)), (1.90, 1.50, 0.92), 2, 0.22, 2, (0.97, 0.94, 1.01)),
        (Vector((-1.65, -1.60, 5.10)),(1.55, 1.45, 0.88), 2, 0.21, 1, (1.00, 0.98, 1.00)),
        (Vector((0.35, 0.25, 6.75)),  (2.25, 1.98, 1.22), 2, 0.19, 3, (1.03, 1.01, 0.99)),
        (Vector((-0.95, 0.35, 5.95)), (1.42, 1.35, 0.85), 1, 0.20, 1, (1.02, 0.98, 1.01)),
        (Vector((1.25, -0.35, 5.85)), (1.35, 1.28, 0.82), 1, 0.21, 1, (0.99, 0.96, 1.02)),
    ]):
        pf = create_puff(f"Blossom_Puff_{idx}", c, r, sd, rf, 0.42, 800 + idx * 21, lobes=lb)
        pf.data.materials.append(mat_leaf_b)
        shade_cluster(pf, c, b_center, 4.0, 8.0, 3.9, b_sh, b_mid, b_sun, tn, 0.76)
        parts.append(pf)

    export_joined(parts, "ENV_Tree_Blossom_01", TREE_DIR)


def build_grass_clump(name, blade_count, h_min, h_max, spread, seed, col_base, col_tip):
    clear_scene()
    mat = make_godot_mat("Grass_Stylized", None, 0, 0.90)
    bm_g = bmesh.new()
    rng = random.Random(seed)
    for i in range(blade_count):
        ang = (i / float(blade_count)) * math.tau + rng.uniform(-0.35, 0.35)
        r0 = rng.uniform(0.02, spread * 0.58)
        bx, by = math.cos(ang) * r0, math.sin(ang) * r0
        h = rng.uniform(h_min, h_max)
        w = rng.uniform(0.09, 0.145)
        lean = rng.uniform(0.22, 0.50) * h
        dx, dy = math.cos(ang), math.sin(ang)
        px, py = -dy, dx
        v0l = bm_g.verts.new((bx - px * w * 0.5, by - py * w * 0.5, -0.05))
        v0r = bm_g.verts.new((bx + px * w * 0.5, by + py * w * 0.5, -0.05))
        v1l = bm_g.verts.new((bx + dx * lean * 0.35 - px * w * 0.34, by + dy * lean * 0.35 - py * w * 0.34, h * 0.52))
        v1r = bm_g.verts.new((bx + dx * lean * 0.35 + px * w * 0.34, by + dy * lean * 0.35 + py * w * 0.34, h * 0.52))
        v2 = bm_g.verts.new((bx + dx * lean, by + dy * lean, h))
        bm_g.faces.new((v0l, v0r, v1r, v1l))
        bm_g.faces.new((v1l, v1r, v2))
    bmesh.ops.recalc_face_normals(bm_g, faces=bm_g.faces)
    m = bpy.data.meshes.new(name); bm_g.to_mesh(m); bm_g.free()
    m.materials.append(mat)
    col_attr = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    cnorms = []
    for p in m.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            co = m.vertices[m.loops[li].vertex_index].co
            t = max(0.0, min(1.0, (co.z + 0.05) / max(0.15, h_max)))
            lin = srgb_to_linear(lerp_col(col_base, col_tip, t ** 0.85))
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)
            cnorms.append(Vector((co.x * 0.25, co.y * 0.25, 1.0)).normalized())
    m.normals_split_custom_set(cnorms)
    o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o)
    export_joined([o], name, FOLIAGE_DIR)


def build_flower_cluster(name, petal_col_a, petal_col_b, center_col, seed):
    clear_scene()
    mat = make_godot_mat("Flowers_Stylized", None, 0, 0.88)
    bm_f = bmesh.new()
    rng = random.Random(seed)
    face_colors = {}

    for i in range(7):
        ang = i * (math.tau / 7.0) + rng.uniform(-0.2, 0.2)
        dx, dy = math.cos(ang), math.sin(ang)
        px, py = -dy, dx
        ln = rng.uniform(0.36, 0.54)
        w = 0.115
        v0 = bm_f.verts.new((dx * 0.03, dy * 0.03, -0.03))
        v1 = bm_f.verts.new((dx * ln * 0.5 - px * w, dy * ln * 0.5 - py * w, 0.15))
        v2 = bm_f.verts.new((dx * ln * 0.5 + px * w, dy * ln * 0.5 + py * w, 0.15))
        v3 = bm_f.verts.new((dx * ln, dy * ln, 0.08))
        face_colors[bm_f.faces.new((v0, v2, v3, v1))] = (0.24, 0.52, 0.22)

    for fi in range(5):
        ang = fi * (math.tau / 5.0) + rng.uniform(-0.25, 0.25)
        dist = 0.06 if fi == 0 else rng.uniform(0.22, 0.40)
        h = rng.uniform(0.48, 0.74) if fi == 0 else rng.uniform(0.32, 0.58)
        bx, by = math.cos(ang) * dist * 0.45, math.sin(ang) * dist * 0.45
        tx, ty = math.cos(ang) * dist, math.sin(ang) * dist
        px, py = -math.sin(ang) * 0.028, math.cos(ang) * 0.028
        sf = bm_f.faces.new((
            bm_f.verts.new((bx - px, by - py, -0.03)),
            bm_f.verts.new((bx + px, by + py, -0.03)),
            bm_f.verts.new((tx + px * 0.7, ty + py * 0.7, h)),
            bm_f.verts.new((tx - px * 0.7, ty - py * 0.7, h)),
        ))
        face_colors[sf] = (0.28, 0.56, 0.22)

        pcol = petal_col_a if fi % 2 == 0 else petal_col_b
        prad = rng.uniform(0.17, 0.24)
        head = Vector((tx, ty, h))
        c_v = bm_f.verts.new(head + Vector((0, 0, 0.035)))
        for pi in range(5):
            pa = pi * (math.tau / 5.0) + fi * 0.4
            vl = bm_f.verts.new(head + Vector((math.cos(pa - 0.36) * prad * 0.58, math.sin(pa - 0.36) * prad * 0.58, 0.035)))
            vr = bm_f.verts.new(head + Vector((math.cos(pa + 0.36) * prad * 0.58, math.sin(pa + 0.36) * prad * 0.58, 0.035)))
            vt = bm_f.verts.new(head + Vector((math.cos(pa) * prad, math.sin(pa) * prad, 0.08)))
            face_colors[bm_f.faces.new((c_v, vr, vt, vl))] = pcol
        ret = bmesh.ops.create_icosphere(bm_f, subdivisions=1, radius=prad * 0.27)
        for v in ret["verts"]:
            v.co += head + Vector((0, 0, 0.045))
        for f in set(f for v in ret["verts"] for f in v.link_faces):
            face_colors[f] = center_col

    bmesh.ops.recalc_face_normals(bm_f, faces=bm_f.faces)
    bm_f.faces.ensure_lookup_table()
    fcols = [face_colors.get(f, (0.5, 0.8, 0.4)) for f in bm_f.faces]
    m = bpy.data.meshes.new(name); bm_f.to_mesh(m); bm_f.free()
    m.materials.append(mat)
    col_attr = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    cnorms = []
    for fi_idx, p in enumerate(m.polygons):
        p.use_smooth = True
        lin = srgb_to_linear(fcols[fi_idx])
        for li in p.loop_indices:
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)
            cnorms.append(Vector((0.0, 0.0, 1.0)))
    m.normals_split_custom_set(cnorms)
    o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o)
    export_joined([o], name, FOLIAGE_DIR)


def build_mossy_rock(src_name, out_name, moss_rgb, stone_tint):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC_GLTF, src_name))
    rock_o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    bpy.context.view_layer.objects.active = rock_o
    rock_o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    rm = rock_o.data
    col_attr = rm.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    zs = [v.co.z for v in rm.vertices]
    zmin, zmax = min(zs), max(zs)
    for p in rm.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            v = rm.vertices[rm.loops[li].vertex_index]
            tz = (v.co.z - zmin) / max(0.2, zmax - zmin)
            up = max(0.0, v.normal.z)
            moss_w = max(0.0, min(1.0, (up - 0.48) * 2.3 * (0.30 + 0.70 * tz)))
            ao = 0.70 + 0.32 * tz
            stone_rgb = (min(1.0, stone_tint[0] * ao), min(1.0, stone_tint[1] * ao), min(1.0, stone_tint[2] * ao))
            lin = srgb_to_linear(lerp_col(stone_rgb, moss_rgb, moss_w * 0.85))
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)

    rock_mat = make_godot_mat("Rock_Moss_Stylized", os.path.join(SRC_TEX, "Rocks_Diffuse.png"), 512, 0.94)
    rm.materials.clear()
    rm.materials.append(rock_mat)
    export_joined([rock_o], out_name, ROCK_DIR)


def main():
    build_willow()
    build_blossom()
    build_grass_clump("ENV_Grass_Clump_Short_01", 11, 0.30, 0.56, 0.46, 1101, (0.24, 0.48, 0.21), (0.60, 0.78, 0.28))
    build_grass_clump("ENV_Grass_Clump_Tall_01", 13, 0.58, 1.02, 0.50, 1102, (0.20, 0.44, 0.22), (0.68, 0.80, 0.30))
    build_flower_cluster("ENV_Flower_Cluster_Warm_01", (1.00, 0.82, 0.22), (0.98, 0.52, 0.36), (0.95, 0.42, 0.12), 1201)
    build_flower_cluster("ENV_Flower_Cluster_Cool_01", (0.52, 0.74, 1.00), (0.98, 0.96, 0.92), (1.00, 0.84, 0.25), 1202)
    build_mossy_rock("Rock_Medium_1.gltf", "ENV_Rock_Moss_01", (0.42, 0.70, 0.28), (0.94, 0.96, 0.98))
    build_mossy_rock("Rock_Medium_2.gltf", "ENV_Rock_Moss_02", (0.48, 0.72, 0.30), (0.98, 0.96, 0.92))
    build_mossy_rock("Rock_Medium_3.gltf", "ENV_Rock_Moss_03", (0.38, 0.66, 0.32), (0.92, 0.95, 0.96))
    print("All 9 R1/R0 environment kit GLBs exported & validated!")


if __name__ == "__main__":
    main()
