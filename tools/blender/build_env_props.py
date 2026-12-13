"""
Build stylized low-poly Fantasy environment props in Blender and export GLB for Godot 4.7.
Usage:
    blender --background --python tools/blender/build_env_props.py
Outputs into assets/custom/environment/:
    - fallen_log_moss.glb
    - mossy_stump.glb
    - lily_pad_cluster.glb
    - wooden_signpost.glb
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "custom", "environment"))
os.makedirs(OUT_DIR, exist_ok=True)


def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_mat(name, color, roughness=0.82, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.15
        if emission is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def create_mesh_obj(name, bm, mat, location=(0, 0, 0), rotation=(0, 0, 0), scale=(1, 1, 1)):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False  # crisp stylized low-poly shading
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    obj.rotation_euler = rotation
    obj.scale = scale
    obj.data.materials.append(mat)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.object.select_all(action='SELECT')
    objs = list(bpy.context.scene.collection.objects)
    if len(objs) > 0:
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objs) > 1:
        bpy.ops.object.join()
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format='GLB',
        use_selection=True,
        export_materials='EXPORT',
        export_yup=True,
    )
    print(f"[blender] Exported {path}")


def build_fallen_log_moss():
    reset_scene()
    bark_mat = make_mat("Bark", (0.28, 0.17, 0.10), roughness=0.88)
    wood_mat = make_mat("CutWood", (0.62, 0.45, 0.28), roughness=0.82)
    moss_mat = make_mat("Moss", (0.26, 0.50, 0.16), roughness=0.90)
    cap_mat = make_mat("MushCap", (0.85, 0.48, 0.18), roughness=0.65)
    stem_mat = make_mat("MushStem", (0.90, 0.85, 0.72), roughness=0.8)

    # Main tapered, slightly bent log lying along X
    bm = bmesh.new()
    segs = 9
    rings = 7
    length = 2.8
    ring_verts = []
    for r in range(rings):
        t = r / (rings - 1)
        x = (t - 0.5) * length
        rad = 0.34 * (1.0 - 0.22 * t)
        bend_z = math.sin(t * math.pi) * 0.12
        bend_y = math.sin(t * math.pi * 1.2) * 0.08
        rv = []
        for s in range(segs):
            ang = (s / segs) * math.tau
            ridge = 1.0 + 0.08 * math.sin(ang * 3.0 + r * 0.7)
            y = bend_y + math.cos(ang) * rad * ridge
            z = 0.28 + bend_z + math.sin(ang) * rad * ridge
            rv.append(bm.verts.new((x, y, max(0.0, z))))
        ring_verts.append(rv)
    for r in range(rings - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((ring_verts[r][s], ring_verts[r][s2], ring_verts[r + 1][s2], ring_verts[r + 1][s]))
    # Cap ends
    bm.faces.new(list(reversed(ring_verts[0])))
    bm.faces.new(ring_verts[-1])
    create_mesh_obj("FallenLog", bm, bark_mat)

    # Cut wood end discs
    for end_x, rad, rot_y in [(-length * 0.5 - 0.01, 0.29, math.pi * 0.5), (length * 0.5 + 0.01, 0.23, math.pi * 0.5)]:
        bm_c = bmesh.new()
        bmesh.ops.create_cone(bm_c, cap_ends=True, segments=9, radius1=rad, radius2=rad, depth=0.04)
        create_mesh_obj("CutEnd", bm_c, wood_mat, location=(end_x, 0.0, 0.28), rotation=(0.0, rot_y, 0.0))

    # Moss cushions draped along the top of the log
    for mx, my, mz, sx, sy, sz in [
        (-0.55, 0.02, 0.58, 0.55, 0.30, 0.14),
        (0.25, -0.04, 0.56, 0.65, 0.28, 0.13),
        (0.85, 0.05, 0.48, 0.38, 0.24, 0.11),
    ]:
        bm_m = bmesh.new()
        bmesh.ops.create_icosphere(bm_m, subdivisions=1, radius=1.0)
        create_mesh_obj("MossPatch", bm_m, moss_mat, location=(mx, my, mz), scale=(sx, sy, sz))

    # Cute cluster of forest mushrooms growing on the log
    for mx, my, mz, sc in [(-0.2, 0.18, 0.56, 1.0), (-0.05, 0.22, 0.52, 0.72), (0.45, -0.15, 0.54, 0.85)]:
        bm_s = bmesh.new()
        bmesh.ops.create_cone(bm_s, cap_ends=True, segments=6, radius1=0.045 * sc, radius2=0.03 * sc, depth=0.18 * sc)
        create_mesh_obj("MushStem", bm_s, stem_mat, location=(mx, my, mz + 0.08 * sc))
        bm_cap = bmesh.new()
        bmesh.ops.create_cone(bm_cap, cap_ends=True, segments=7, radius1=0.14 * sc, radius2=0.03 * sc, depth=0.10 * sc)
        create_mesh_obj("MushCap", bm_cap, cap_mat, location=(mx, my, mz + 0.19 * sc))

    export_glb("fallen_log_moss.glb")


def build_mossy_stump():
    reset_scene()
    bark_mat = make_mat("StumpBark", (0.30, 0.18, 0.11), roughness=0.88)
    top_mat = make_mat("StumpTop", (0.66, 0.49, 0.30), roughness=0.80)
    moss_mat = make_mat("StumpMoss", (0.28, 0.52, 0.18), roughness=0.90)

    # Flared trunk stump
    bm = bmesh.new()
    segs = 10
    heights = [0.0, 0.22, 0.55, 0.72]
    radii = [0.62, 0.44, 0.36, 0.34]
    rings = []
    for h, rad in zip(heights, radii):
        rv = []
        for s in range(segs):
            ang = (s / segs) * math.tau
            flare = 1.0 + (0.25 if h < 0.25 else 0.06) * math.sin(ang * 5.0)
            rv.append(bm.verts.new((math.cos(ang) * rad * flare, math.sin(ang) * rad * flare, h)))
        rings.append(rv)
    for r in range(len(rings) - 1):
        for s in range(segs):
            s2 = (s + 1) % segs
            bm.faces.new((rings[r][s], rings[r][s2], rings[r + 1][s2], rings[r + 1][s]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])
    create_mesh_obj("StumpBody", bm, bark_mat)

    # Cut ring top
    bm_t = bmesh.new()
    bmesh.ops.create_cone(bm_t, cap_ends=True, segments=10, radius1=0.31, radius2=0.31, depth=0.03)
    create_mesh_obj("StumpRing", bm_t, top_mat, location=(0.0, 0.0, 0.725))

    # Moss tuft on side
    bm_m = bmesh.new()
    bmesh.ops.create_icosphere(bm_m, subdivisions=1, radius=1.0)
    create_mesh_obj("StumpMoss", bm_m, moss_mat, location=(0.24, 0.16, 0.62), scale=(0.22, 0.18, 0.12))

    export_glb("mossy_stump.glb")


def build_lily_pad_cluster():
    reset_scene()
    pad_mat_a = make_mat("LilyPadA", (0.22, 0.56, 0.22), roughness=0.65)
    pad_mat_b = make_mat("LilyPadB", (0.30, 0.64, 0.24), roughness=0.65)
    petal_mat = make_mat("LotusPetal", (0.98, 0.68, 0.78), roughness=0.55)
    center_mat = make_mat("LotusCenter", (0.98, 0.84, 0.24), roughness=0.50)

    # 3 notched lily pads at y=0.03
    pads = [
        ((0.0, 0.0, 0.03), 0.44, 0.4, pad_mat_a),
        ((0.52, 0.34, 0.025), 0.32, 2.1, pad_mat_b),
        ((-0.44, 0.38, 0.025), 0.28, 4.3, pad_mat_a),
    ]
    for idx, (loc, rad, rot_z, mat) in enumerate(pads):
        bm = bmesh.new()
        segs = 11
        center_v = bm.verts.new((0.0, 0.0, 0.0))
        rim = []
        # Leave a V-notch (skip 1 wedge)
        for s in range(segs):
            ang = (s / segs) * math.tau * 0.88
            rim.append(bm.verts.new((math.cos(ang) * rad, math.sin(ang) * rad, 0.012)))
        for s in range(len(rim) - 1):
            bm.faces.new((center_v, rim[s], rim[s + 1]))
        create_mesh_obj(f"LilyPad_{idx}", bm, mat, location=loc, rotation=(0.0, 0.0, rot_z))

    # Lotus flower on the main pad
    for ring_idx, (count, r_dist, tilt, sc) in enumerate([(6, 0.10, 0.95, 1.0), (5, 0.06, 0.52, 0.72)]):
        for k in range(count):
            ang = (k / count) * math.tau + ring_idx * 0.4
            bm_p = bmesh.new()
            bmesh.ops.create_cone(bm_p, cap_ends=True, segments=4, radius1=0.065 * sc, radius2=0.01 * sc, depth=0.18 * sc)
            px = math.cos(ang) * r_dist
            py = math.sin(ang) * r_dist
            create_mesh_obj(
                f"LotusPetal_{ring_idx}_{k}",
                bm_p,
                petal_mat,
                location=(px, py, 0.10),
                rotation=(math.sin(ang) * tilt, -math.cos(ang) * tilt, ang),
            )
    bm_c = bmesh.new()
    bmesh.ops.create_icosphere(bm_c, subdivisions=1, radius=0.065)
    create_mesh_obj("LotusCore", bm_c, center_mat, location=(0.0, 0.0, 0.11), scale=(1.0, 1.0, 0.65))

    export_glb("lily_pad_cluster.glb")


def build_wooden_signpost():
    reset_scene()
    post_mat = make_mat("SignPost", (0.34, 0.21, 0.12), roughness=0.84)
    board_mat = make_mat("SignBoard", (0.56, 0.37, 0.20), roughness=0.78)
    iron_mat = make_mat("SignIron", (0.24, 0.26, 0.30), roughness=0.45)
    stone_mat = make_mat("SignStone", (0.48, 0.50, 0.47), roughness=0.88)

    # Vertical post
    bm_p = bmesh.new()
    bmesh.ops.create_cube(bm_p, size=1.0)
    create_mesh_obj("MainPost", bm_p, post_mat, location=(0.0, 0.0, 1.15), scale=(0.18, 0.18, 2.3))

    # Stone base collar
    for sx, sy, sz, rad in [(0.16, 0.12, 0.14, 0.22), (-0.18, 0.08, 0.12, 0.19), (0.02, -0.18, 0.13, 0.20)]:
        bm_st = bmesh.new()
        bmesh.ops.create_icosphere(bm_st, subdivisions=1, radius=rad)
        create_mesh_obj("BaseRock", bm_st, stone_mat, location=(sx, sy, sz), scale=(1.1, 1.0, 0.72))

    # Two directional arrow planks
    for idx, (z_h, rot_z, tilt_x) in enumerate([(1.92, 0.25, 0.04), (1.48, -0.45, -0.05)]):
        bm_b = bmesh.new()
        # Arrow shape: rectangle + pointed tip along +X
        w, h, t = 0.95, 0.28, 0.07
        v = [
            bm_b.verts.new((-w * 0.45, -t * 0.5, -h * 0.5)),
            bm_b.verts.new((w * 0.35, -t * 0.5, -h * 0.5)),
            bm_b.verts.new((w * 0.62, -t * 0.5, 0.0)),
            bm_b.verts.new((w * 0.35, -t * 0.5, h * 0.5)),
            bm_b.verts.new((-w * 0.45, -t * 0.5, h * 0.5)),
            bm_b.verts.new((-w * 0.45, t * 0.5, -h * 0.5)),
            bm_b.verts.new((w * 0.35, t * 0.5, -h * 0.5)),
            bm_b.verts.new((w * 0.62, t * 0.5, 0.0)),
            bm_b.verts.new((w * 0.35, t * 0.5, h * 0.5)),
            bm_b.verts.new((-w * 0.45, t * 0.5, h * 0.5)),
        ]
        bm_b.faces.new((v[0], v[1], v[2], v[3], v[4]))
        bm_b.faces.new((v[9], v[8], v[7], v[6], v[5]))
        for i in range(5):
            j = (i + 1) % 5
            bm_b.faces.new((v[i], v[i + 5], v[j + 5], v[j]))
        create_mesh_obj(f"SignBoard_{idx}", bm_b, board_mat, location=(0.12, 0.11, z_h), rotation=(tilt_x, 0.0, rot_z))

    # Iron cap on top of post
    bm_i = bmesh.new()
    bmesh.ops.create_cone(bm_i, cap_ends=True, segments=4, radius1=0.16, radius2=0.04, depth=0.16)
    create_mesh_obj("PostCap", bm_i, iron_mat, location=(0.0, 0.0, 2.36), rotation=(0.0, 0.0, math.pi * 0.25))

    export_glb("wooden_signpost.glb")


if __name__ == "__main__":
    build_fallen_log_moss()
    build_mossy_stump()
    build_lily_pad_cluster()
    build_wooden_signpost()
    print("[blender] All environment props built successfully.")
