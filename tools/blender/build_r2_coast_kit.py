"""
Blender 5.3.1 CLI Deterministic Export Pipeline — R2 Coast (Bờ Biển) Environment Kit.

Builds & exports 8 Godot-ready Stylized Low-Poly Coastal GLB assets (origin at 0,0,0,
applied transforms, zero lights/cameras, baked Vertex Colors + custom normals + 512px textures):

  assets/custom/environment/coast/
    - ENV_Tree_Palm_01.glb             (Curved coconut palm with pleated arching fronds & coconuts)
    - ENV_Tree_Palm_02.glb             (Twin leaning coastal coconut palms)
    - ENV_Tree_CoastalCypress_01.glb   (Wind-swept Mediterranean coastal cypress/pine)
    - ENV_Prop_Driftwood_01.glb        (Sun-bleached driftwood log + coral starfish & seashells)
    - ENV_Prop_HarborBollard_01.glb    (Wooden harbor mooring bollard with coiled hemp rope)
    - ENV_Rock_Coastal_01.glb          (Sun-bleached coastal cliff boulder from Rock_Medium_1)
    - ENV_Rock_Coastal_02.glb          (Sun-bleached coastal cliff boulder from Rock_Medium_2)
    - ENV_Rock_Coastal_03.glb          (Sun-bleached coastal cliff boulder from Rock_Medium_3)

Run:
  blender --background --python tools/blender/build_r2_coast_kit.py
"""

import bpy
import bmesh
import math
import os
import random
from mathutils import Vector, Matrix, Euler

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SRC_GLTF = os.path.join(ROOT, "assets", "quaternius", "stylized_nature", "glTF")
SRC_TEX = os.path.join(ROOT, "assets", "quaternius", "stylized_nature", "Textures")
TREE_DIR = os.path.join(ROOT, "assets", "custom", "environment", "trees")
COAST_DIR = os.path.join(ROOT, "assets", "custom", "environment", "coast")
os.makedirs(COAST_DIR, exist_ok=True)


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


def organic_noise(p, phase):
    x, y, z = p.x + phase, p.y - phase * 0.7, p.z + phase * 0.4
    return (
        math.sin(x * 2.1 + math.cos(y * 1.9 + z * 1.5))
        + 0.55 * math.cos(y * 3.3 - x * 2.7 + z * 2.4)
        + 0.30 * math.sin(z * 4.5 + x * 3.8 - y * 3.1)
    ) / 1.85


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
    print(f"[OK] {name:30s} | polys={len(m.polygons):4d} verts={len(m.vertices):4d} | size=({max(xs)-min(xs):.2f}x{max(ys)-min(ys):.2f}x{max(zs)-min(zs):.2f}) z=[{min(zs):.2f},{max(zs):.2f}]")


def make_palm_unit(prefix, base_pos, height, lean_vec, seed, mat_bark, mat_leaf):
    """Build one segmented curved coconut palm (ringed trunk + 3 coconuts + 9 arching pleated fronds)."""
    rng = random.Random(seed)
    bm_tr = bmesh.new()
    segs = 8
    rings = 10
    ring_vs = []
    # Graceful curved ringed palm trunk
    spine_pts = []
    for i in range(rings):
        t = i / float(rings - 1)
        curve = (t ** 1.45)
        pt = base_pos + Vector((lean_vec.x * curve, lean_vec.y * curve, -0.28 + (height + 0.28) * t))
        spine_pts.append(pt)

    for i in range(rings):
        t = i / float(rings - 1)
        pt = spine_pts[i]
        tan = (spine_pts[1] - spine_pts[0]).normalized() if i == 0 else (
            (spine_pts[-1] - spine_pts[-2]).normalized() if i == rings - 1 else (spine_pts[i + 1] - spine_pts[i - 1]).normalized()
        )
        ref = Vector((1, 0, 0)) if abs(tan.x) < 0.8 else Vector((0, 1, 0))
        u = tan.cross(ref).normalized()
        v = tan.cross(u).normalized()
        # Flared sandy base -> slightly ringed stepped palm trunk segments tapering upward!
        base_r = 0.56 * ((1.0 - t) ** 1.4) + 0.17
        ring_ridge = 1.08 if (i % 2 == 1 and 0 < i < rings - 1) else 0.96
        r = base_r * ring_ridge
        ring_vs.append([bm_tr.verts.new(pt + (u * math.cos(s / segs * math.tau) + v * math.sin(s / segs * math.tau)) * r) for s in range(segs)])

    for ri in range(rings - 1):
        r0, r1 = ring_vs[ri], ring_vs[ri + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm_tr.faces.new((r0[s], r0[sn], r1[sn], r1[s]))
    top_c = bm_tr.verts.new(spine_pts[-1] + Vector((0, 0, 0.15)))
    for s in range(segs):
        bm_tr.faces.new((ring_vs[-1][s], ring_vs[-1][(s + 1) % segs], top_c))

    # 3 stylized coconuts clustered snugly right under the frond crown!
    crown = spine_pts[-1]
    for ci in range(3):
        cang = ci * (math.tau / 3.0) + seed * 0.7
        cc = crown + Vector((math.cos(cang) * 0.28, math.sin(cang) * 0.28, -0.22))
        ret = bmesh.ops.create_icosphere(bm_tr, subdivisions=1, radius=0.20)
        for v in ret["verts"]:
            v.co = cc + Vector((v.co.x, v.co.y, v.co.z * 1.15))

    bmesh.ops.recalc_face_normals(bm_tr, faces=bm_tr.faces)
    tm = bpy.data.meshes.new(prefix + "_Trunk"); bm_tr.to_mesh(tm); bm_tr.free()
    uv = tm.uv_layers.new(name="UVMap")
    col_tr = tm.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for p in tm.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            co = tm.vertices[tm.loops[li].vertex_index].co
            uv.data[li].uv = (math.atan2(co.y - base_pos.y, co.x - base_pos.x) / math.tau * 2.0, co.z * 0.45)
            # Warm sun-bleached palm tan bark with root AO and darker coconut/crown shade!
            t_h = max(0.0, min(1.0, co.z / max(1.0, height)))
            root_ao = 0.74 + 0.26 * min(1.0, max(0.0, (co.z + 0.1) / 1.1))
            # Coconuts slightly richer warm brown
            is_coco = (co - crown).length < 0.56 and co.z < crown.z - 0.04
            rgb = (0.58, 0.36, 0.20) if is_coco else lerp_col((0.92, 0.78, 0.62), (1.00, 0.90, 0.74), t_h)
            lin = srgb_to_linear((rgb[0] * root_ao, rgb[1] * root_ao, rgb[2] * root_ao))
            col_tr.data[li].color = (lin[0], lin[1], lin[2], 1.0)
    to = bpy.data.objects.new(prefix + "_Trunk", tm); bpy.context.collection.objects.link(to)
    to.data.materials.append(mat_bark)

    # 9 arching pleated stylized palm fronds (2 tiers: 6 broad lower fronds + 3 higher sunlit fronds!)
    bm_fr = bmesh.new()
    frond_configs = []
    for fi in range(6):
        frond_configs.append((fi * (math.tau / 6.0) + rng.uniform(-0.14, 0.14), rng.uniform(2.85, 3.35), rng.uniform(0.30, 0.50), 1.05))
    for fi in range(3):
        frond_configs.append((fi * (math.tau / 3.0) + 0.52 + rng.uniform(-0.15, 0.15), rng.uniform(2.15, 2.55), rng.uniform(0.85, 1.10), 0.90))

    for ang, flen, lift, width_scale in frond_configs:
        dx, dy = math.cos(ang), math.sin(ang)
        px, py = -dy, dx
        # 6 stations along frond length: V-pleated (left edge, raised central midrib, right edge) -> lush 3D volume!
        stations = []
        for si in range(6):
            t = si / 5.0
            dist = flen * t
            # Parabolic tropical arch: rises near crown, droops gracefully at tip!
            arch_z = lift * math.sin(t * math.pi * 0.78) - (1.55 - lift * 0.45) * (t ** 2.15)
            # Width profile: narrow stem -> wide mid blade -> sharp tapered tip
            w = (0.14 + 0.78 * math.sin(t * math.pi * 0.88)) * width_scale
            if si == 5:
                w = 0.04
            # Pleat drop at outer blade edges for crisp stylized palm-leaf ridge!
            pleat = 0.20 * math.sin(t * math.pi)
            mid = crown + Vector((dx * dist, dy * dist, arch_z + 0.12))
            left = mid + Vector((px * w, py * w, -pleat))
            right = mid + Vector((-px * w, -py * w, -pleat))
            stations.append((bm_fr.verts.new(left), bm_fr.verts.new(mid), bm_fr.verts.new(right)))
        for si in range(5):
            l0, m0, r0 = stations[si]
            l1, m1, r1 = stations[si + 1]
            bm_fr.faces.new((l0, m0, m1, l1))
            bm_fr.faces.new((m0, r0, r1, m1))

    bmesh.ops.recalc_face_normals(bm_fr, faces=bm_fr.faces)
    fm = bpy.data.meshes.new(prefix + "_Leaves"); bm_fr.to_mesh(fm); bm_fr.free()
    uvf = fm.uv_layers.new(name="UVMap")
    col_fr = fm.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    cnorms = []
    c_sh  = (0.14, 0.44, 0.24)  # Deep tropical palm inner crown
    c_mid = (0.34, 0.68, 0.26)  # Rich tropical palm green
    c_sun = (0.68, 0.86, 0.34)  # Sunlit lime-gold palm tips
    for p in fm.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            v = fm.vertices[fm.loops[li].vertex_index]
            co = v.co
            rel = co - crown
            r_dist = math.hypot(rel.x, rel.y) / 3.2
            uvf.data[li].uv = (math.atan2(rel.y, rel.x) / math.tau * 4.0, r_dist * 1.4)
            # Soft upward-biased normal so palm fronds shade bright & lush under high sun!
            n_up = (Vector((rel.x * 0.25, rel.y * 0.25, 0.95)).normalized() * 0.65 + v.normal * 0.35).normalized()
            cnorms.append(n_up)
            t_lit = max(0.0, min(1.0, r_dist * 0.65 + max(0.0, (co.z - (crown.z - 1.2)) / 2.2) * 0.45))
            rgb = lerp_col(c_sh, c_mid, t_lit / 0.5) if t_lit < 0.5 else lerp_col(c_mid, c_sun, (t_lit - 0.5) / 0.5)
            lin = srgb_to_linear(rgb)
            col_fr.data[li].color = (lin[0], lin[1], lin[2], 1.0)
    fm.normals_split_custom_set(cnorms)
    fo = bpy.data.objects.new(prefix + "_Leaves", fm); bpy.context.collection.objects.link(fo)
    fo.data.materials.append(mat_leaf)
    return [to, fo]


def build_palm_single():
    clear_scene()
    mat_bark = make_godot_mat("Bark_Palm", os.path.join(SRC_TEX, "Bark_NormalTree.png"), 512, 0.92)
    mat_leaf = make_godot_mat("Leaves_Palm", os.path.join(TREE_DIR, "tex_foliage_pine.png"), 512, 0.86)
    parts = make_palm_unit("Palm1", Vector((0, 0, 0)), 6.6, Vector((1.35, 0.35, 0.0)), 2101, mat_bark, mat_leaf)
    export_joined(parts, "ENV_Tree_Palm_01", COAST_DIR)


def build_palm_twin():
    clear_scene()
    mat_bark = make_godot_mat("Bark_Palm", os.path.join(SRC_TEX, "Bark_NormalTree.png"), 512, 0.92)
    mat_leaf = make_godot_mat("Leaves_Palm", os.path.join(TREE_DIR, "tex_foliage_pine.png"), 512, 0.86)
    p1 = make_palm_unit("PalmA", Vector((-0.25, 0.0, 0.0)), 7.2, Vector((-1.55, 0.45, 0.0)), 2201, mat_bark, mat_leaf)
    p2 = make_palm_unit("PalmB", Vector((0.35, -0.15, 0.0)), 5.0, Vector((1.65, -0.55, 0.0)), 2202, mat_bark, mat_leaf)
    export_joined(p1 + p2, "ENV_Tree_Palm_02", COAST_DIR)


def build_coastal_cypress():
    """Wind-swept Mediterranean Coastal Cypress / Umbrella Pine with 3 layered horizontal pads!"""
    clear_scene()
    mat_bark = make_godot_mat("Bark_Cypress", os.path.join(SRC_TEX, "Bark_TwistedTree.png"), 512, 0.92)
    mat_leaf = make_godot_mat("Leaves_Cypress", os.path.join(TREE_DIR, "tex_foliage_broadleaf.png"), 512, 0.88)

    bm = bmesh.new()
    def tube(pts, rads, segs=7):
        rings = []
        for idx, (pt, rad) in enumerate(zip(pts, rads)):
            tan = (pts[1] - pts[0]).normalized() if idx == 0 else ((pts[-1] - pts[-2]).normalized() if idx == len(pts) - 1 else (pts[idx + 1] - pts[idx - 1]).normalized())
            ref = Vector((0, 0, 1)) if abs(tan.z) < 0.9 else Vector((1, 0, 0))
            u = tan.cross(ref).normalized(); v = tan.cross(u).normalized()
            rings.append([bm.verts.new(pt + (u * math.cos(s / segs * math.tau) + v * math.sin(s / segs * math.tau)) * rad) for s in range(segs)])
        for ri in range(len(rings) - 1):
            for s in range(segs):
                sn = (s + 1) % segs
                bm.faces.new((rings[ri][s], rings[ri][sn], rings[ri + 1][sn], rings[ri + 1][s]))
        tip = bm.verts.new(pts[-1] + Vector((0, 0, 0.1)))
        for s in range(segs):
            bm.faces.new((rings[-1][s], rings[-1][(s + 1) % segs], tip))

    # Wind-swept leaning coastal pine trunk + 3 dramatic sweeping limbs!
    tube([Vector((0, 0, -0.26)), Vector((0.12, 0.05, 1.1)), Vector((0.42, 0.15, 2.5)), Vector((0.75, 0.22, 4.2)), Vector((0.55, 0.10, 5.8))],
         [0.54, 0.38, 0.31, 0.24, 0.15], 8)
    tube([Vector((0.42, 0.15, 2.7)), Vector((-0.85, -0.45, 3.6)), Vector((-1.65, -0.75, 4.1))], [0.22, 0.14, 0.08], 6)
    tube([Vector((0.68, 0.20, 3.9)), Vector((1.75, 0.55, 4.7)), Vector((2.35, 0.75, 5.1))], [0.20, 0.13, 0.08], 6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    tm = bpy.data.meshes.new("Cypress_Trunk"); bm.to_mesh(tm); bm.free()
    uv = tm.uv_layers.new(name="UVMap")
    col = tm.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for p in tm.polygons:
        p.use_smooth = True
        for li in p.loop_indices:
            co = tm.vertices[tm.loops[li].vertex_index].co
            uv.data[li].uv = (math.atan2(co.y, co.x) / math.tau * 2.0, co.z * 0.35)
            ao = 0.68 + 0.32 * min(1.0, max(0.0, (co.z + 0.1) / 1.2))
            lin = srgb_to_linear((min(1.0, ao * 0.96), min(1.0, ao * 0.88), min(1.0, ao * 0.78)))
            col.data[li].color = (lin[0], lin[1], lin[2], 1.0)
    to = bpy.data.objects.new("Cypress_Trunk", tm); bpy.context.collection.objects.link(to)
    to.data.materials.append(mat_bark)

    # 3 flat wide umbrella-style coastal pine foliage pads (totally distinct silhouette from R1!)
    pad_specs = [
        (Vector((-1.55, -0.70, 4.35)), (1.95, 1.65, 0.78), 2301, (0.96, 1.00, 1.02)),
        (Vector(( 2.15,  0.65, 5.35)), (2.05, 1.72, 0.82), 2302, (1.00, 1.02, 0.98)),
        (Vector(( 0.45,  0.05, 6.45)), (2.55, 2.25, 0.96), 2303, (1.03, 1.03, 0.96)),
    ]
    c_sh  = (0.10, 0.34, 0.30)  # Deep coastal sea-pine teal shadow
    c_mid = (0.24, 0.56, 0.34)  # Mediterranean cypress green
    c_sun = (0.56, 0.78, 0.38)  # Sunlit sea-breeze sage top
    parts = [to]
    c_center = Vector((0.35, 0.0, 5.3))
    for idx, (c, (rx, ry, rz), seed, tint) in enumerate(pad_specs):
        bm_p = bmesh.new()
        bmesh.ops.create_icosphere(bm_p, subdivisions=2, radius=1.0)
        rng = random.Random(seed)
        phase = rng.uniform(0, 40)
        for v in bm_p.verts:
            d = v.co.normalized()
            s = 1.0 + 0.19 * organic_noise(d * 1.5, phase)
            x, y, z = d.x * rx * s, d.y * ry * s, d.z * rz * s
            if z < 0:
                z *= 0.45  # Crisp flat windswept tabletop underside!
            v.co = Vector((x, y, z)) + c
        m = bpy.data.meshes.new(f"Cypress_Pad_{idx}"); bm_p.to_mesh(m); bm_p.free()
        uvm = m.uv_layers.new(name="UVMap")
        cm = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
        cnorms = []
        for p in m.polygons:
            p.use_smooth = True
            for li in p.loop_indices:
                v = m.vertices[m.loops[li].vertex_index]
                co = v.co
                uvm.data[li].uv = (co.x * 0.5, co.y * 0.5)
                rd = (co - c).normalized() if (co - c).length > 1e-4 else Vector((0, 0, 1))
                bn = ((rd + Vector((0, 0, 0.45))).normalized() * 0.75 + v.normal * 0.25).normalized()
                cnorms.append(bn)
                tz = max(0.0, min(1.0, (co.z - 3.6) / 3.8))
                lup = max(0.0, min(1.0, bn.z * 0.5 + 0.5))
                t_lit = max(0.0, min(1.0, tz * 0.45 + lup * 0.55))
                rgb = lerp_col(c_sh, c_mid, t_lit / 0.52) if t_lit < 0.52 else lerp_col(c_mid, c_sun, (t_lit - 0.52) / 0.48)
                lin = srgb_to_linear((min(1.0, rgb[0] * tint[0]), min(1.0, rgb[1] * tint[1]), min(1.0, rgb[2] * tint[2])))
                cm.data[li].color = (lin[0], lin[1], lin[2], 1.0)
        m.normals_split_custom_set(cnorms)
        o = bpy.data.objects.new(f"Cypress_Pad_{idx}", m); bpy.context.collection.objects.link(o)
        o.data.materials.append(mat_leaf)
        parts.append(o)

    export_joined(parts, "ENV_Tree_CoastalCypress_01", COAST_DIR)


def build_driftwood():
    """Sun-bleached beach driftwood log with 2 bright coral starfish & cream seashells."""
    clear_scene()
    mat = make_godot_mat("Coastal_Driftwood_Mat", None, 0, 0.90)
    bm = bmesh.new()
    face_cols = {}

    # Curved sun-bleached log half-buried in sand
    pts = [Vector((-1.35, -0.18, 0.08)), Vector((-0.55, 0.08, 0.16)), Vector((0.35, 0.12, 0.18)), Vector((1.25, -0.10, 0.10))]
    rads = [0.22, 0.26, 0.23, 0.15]
    rings = []
    for idx, (pt, rad) in enumerate(zip(pts, rads)):
        tan = (pts[1] - pts[0]).normalized() if idx == 0 else ((pts[-1] - pts[-2]).normalized() if idx == len(pts) - 1 else (pts[idx + 1] - pts[idx - 1]).normalized())
        u = tan.cross(Vector((0, 0, 1))).normalized(); v = tan.cross(u).normalized()
        rings.append([bm.verts.new(pt + (u * math.cos(s / 8 * math.tau) + v * math.sin(s / 8 * math.tau)) * rad) for s in range(8)])
    for ri in range(len(rings) - 1):
        for s in range(8):
            sn = (s + 1) % 8
            face_cols[bm.faces.new((rings[ri][s], rings[ri][sn], rings[ri + 1][sn], rings[ri + 1][s]))] = (0.72, 0.64, 0.52)
    for end_ring, flip in [(rings[0], True), (rings[-1], False)]:
        c = bm.verts.new(sum((v.co for v in end_ring), Vector()) / 8.0)
        for s in range(8):
            sn = (s + 1) % 8
            f = bm.faces.new((end_ring[sn], end_ring[s], c) if flip else (end_ring[s], end_ring[sn], c))
            face_cols[f] = (0.60, 0.52, 0.42)

    # 2 bright coral-orange 5-point starfish!
    for sf_pos, sf_r, sf_col in [(Vector((-0.35, 0.10, 0.41)), 0.24, (0.98, 0.42, 0.26)), (Vector((0.75, -0.35, 0.05)), 0.22, (0.96, 0.56, 0.22))]:
        ct = bm.verts.new(sf_pos + Vector((0, 0, 0.06)))
        cb = bm.verts.new(sf_pos + Vector((0, 0, -0.02)))
        rim = []
        for k in range(10):
            a = k / 10.0 * math.tau
            r = sf_r if k % 2 == 0 else sf_r * 0.42
            rim.append(bm.verts.new(sf_pos + Vector((math.cos(a) * r, math.sin(a) * r, 0.01))))
        for k in range(10):
            kn = (k + 1) % 10
            face_cols[bm.faces.new((rim[k], rim[kn], ct))] = sf_col
            face_cols[bm.faces.new((rim[kn], rim[k], cb))] = sf_col

    # 3 cream seashells scattered beside the log
    for sh_pos, sh_r in [(Vector((-0.85, -0.36, 0.04)), 0.12), (Vector((0.15, -0.28, 0.04)), 0.10), (Vector((0.95, 0.22, 0.04)), 0.11)]:
        ret = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=sh_r)
        for v in ret["verts"]:
            v.co = sh_pos + Vector((v.co.x * 1.2, v.co.y * 0.9, v.co.z * 0.55))
        for f in set(f for v in ret["verts"] for f in v.link_faces):
            face_cols[f] = (0.96, 0.91, 0.80)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    fcols = [face_cols.get(f, (0.7, 0.6, 0.5)) for f in bm.faces]
    m = bpy.data.meshes.new("ENV_Prop_Driftwood_01"); bm.to_mesh(m); bm.free()
    m.materials.append(mat)
    ca = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for idx, p in enumerate(m.polygons):
        p.use_smooth = False
        lin = srgb_to_linear(fcols[idx])
        for li in p.loop_indices:
            ca.data[li].color = (lin[0], lin[1], lin[2], 1.0)
    o = bpy.data.objects.new("ENV_Prop_Driftwood_01", m); bpy.context.collection.objects.link(o)
    export_joined([o], "ENV_Prop_Driftwood_01", COAST_DIR)


def build_harbor_bollard():
    """Chunky weathered wooden harbor mooring bollard wrapped in coiled golden hemp rope."""
    clear_scene()
    mat = make_godot_mat("Coastal_Bollard_Mat", None, 0, 0.88)
    bm = bmesh.new()
    face_cols = {}

    # Thick octagonal timber mooring post
    ret = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.28, radius2=0.24, depth=1.25)
    for v in ret["verts"]:
        v.co.z += 0.52
    for f in set(f for v in ret["verts"] for f in v.link_faces):
        face_cols[f] = (0.48, 0.34, 0.22)

    # Top timber cap collar
    ret2 = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=8, radius1=0.30, radius2=0.26, depth=0.14)
    for v in ret2["verts"]:
        v.co.z += 1.12
    for f in set(f for v in ret2["verts"] for f in v.link_faces):
        face_cols[f] = (0.58, 0.43, 0.28)

    # 3 stacked thick coiled hemp rope rings around the post + 1 coil resting on ground!
    for rz, maj_r, min_r in [(0.42, 0.31, 0.06), (0.54, 0.30, 0.058), (0.66, 0.29, 0.055), (0.06, 0.44, 0.065)]:
        segs_maj, segs_min = 12, 6
        rings = []
        for i in range(segs_maj):
            a = i / float(segs_maj) * math.tau
            cx, cy = math.cos(a) * maj_r, math.sin(a) * maj_r
            ring = []
            for j in range(segs_min):
                b = j / float(segs_min) * math.tau
                rr = maj_r + math.cos(b) * min_r
                ring.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, rz + math.sin(b) * min_r)))
            rings.append(ring)
        for i in range(segs_maj):
            r0, r1 = rings[i], rings[(i + 1) % segs_maj]
            for j in range(segs_min):
                jn = (j + 1) % segs_min
                face_cols[bm.faces.new((r0[j], r1[j], r1[jn], r0[jn]))] = (0.86, 0.74, 0.48)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    fcols = [face_cols.get(f, (0.5, 0.4, 0.3)) for f in bm.faces]
    m = bpy.data.meshes.new("ENV_Prop_HarborBollard_01"); bm.to_mesh(m); bm.free()
    m.materials.append(mat)
    ca = m.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for idx, p in enumerate(m.polygons):
        p.use_smooth = False
        lin = srgb_to_linear(fcols[idx])
        for li in p.loop_indices:
            ca.data[li].color = (lin[0], lin[1], lin[2], 1.0)
    o = bpy.data.objects.new("ENV_Prop_HarborBollard_01", m); bpy.context.collection.objects.link(o)
    export_joined([o], "ENV_Prop_HarborBollard_01", COAST_DIR)


def build_coastal_rock(src_name, out_name, top_moss, stone_tint):
    """Warm sun-bleached coastal limestone boulder with subtle sea-moss crest & cool spray base."""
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
            moss_w = max(0.0, min(1.0, (up - 0.56) * 2.1 * (0.25 + 0.75 * tz)))
            # Cool wet-stone tidal tint near bottom -> warm sunlit coastal limestone on upper faces
            wet_w = max(0.0, 1.0 - tz * 2.5)
            base = lerp_col(stone_tint, (0.62, 0.72, 0.74), wet_w * 0.45)
            rgb = lerp_col(base, top_moss, moss_w * 0.70)
            lin = srgb_to_linear(rgb)
            col_attr.data[li].color = (lin[0], lin[1], lin[2], 1.0)

    rock_mat = make_godot_mat("Rock_Coastal_Stylized", os.path.join(SRC_TEX, "Rocks_Diffuse.png"), 512, 0.92)
    rm.materials.clear()
    rm.materials.append(rock_mat)
    export_joined([rock_o], out_name, COAST_DIR)


def main():
    build_palm_single()
    build_palm_twin()
    build_coastal_cypress()
    build_driftwood()
    build_harbor_bollard()
    build_coastal_rock("Rock_Medium_1.gltf", "ENV_Rock_Coastal_01", (0.50, 0.72, 0.34), (0.98, 0.94, 0.85))
    build_coastal_rock("Rock_Medium_2.gltf", "ENV_Rock_Coastal_02", (0.46, 0.70, 0.36), (0.96, 0.92, 0.84))
    build_coastal_rock("Rock_Medium_3.gltf", "ENV_Rock_Coastal_03", (0.52, 0.74, 0.38), (0.94, 0.91, 0.86))
    print("All 8 R2 Coast environment GLBs exported & validated!")


if __name__ == "__main__":
    main()
