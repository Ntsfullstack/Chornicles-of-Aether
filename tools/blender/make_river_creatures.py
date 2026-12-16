# Sinh vật sông R2 (Sông Cửa Biển), điêu khắc mềm kiểu "polished stylized", không dùng asset ngoài:
#   duck.glb     : vịt trời (đầu xanh ánh, vòng cổ trắng, ngực nâu, cánh có mảng speculum xanh)
#   duckling.glb : vịt con vàng
#   koi.glb      : cá koi Kohaku (mũ đỏ, đốm lưng), đuôi + vây xoè ngang cho camera nhìn từ trên
# Kỹ thuật: các ellipsoid chồng nhau -> join -> voxel remesh (hợp khối liền) -> Smooth -> decimate
# -> tô vertex color theo vùng (per-face cho vịt trời: ranh giới sắc; per-vertex cho vịt con, koi: mềm).
# Được chỉnh trực tiếp trong Blender qua MCP rồi chép về đây để dựng lại được.
#
# blender -b --factory-startup --python tools/blender/make_river_creatures.py -- <out_dir>
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

out_dir = sys.argv[sys.argv.index("--") + 1].rstrip("/\\")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

def srgb(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]

def meta_mesh(name, elements, resolution=0.012):
    """elements: (co, radius, (sx, sy, sz), type) - các ellipsoid chồng lên nhau, voxel remesh để hợp
    thành MỘT khối liền, rồi làm mượt chỗ nối (kiểu điêu khắc mềm)."""
    objs = []
    for co, radius, size, kind in elements:
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * radius * size[0], v.co.y * radius * size[1], v.co.z * radius * size[2])) + Vector(co)
        me = bpy.data.meshes.new(name + "_part")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(name + "_part", me)
        scene.collection.objects.link(o)
        objs.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    rm = obj.modifiers.new("Remesh", "REMESH")
    rm.mode = "VOXEL"
    rm.voxel_size = resolution
    sm = obj.modifiers.new("Smooth", "SMOOTH")
    sm.factor = 0.7
    sm.iterations = 10
    with bpy.context.temp_override(object=obj, active_object=obj):
        bpy.ops.object.modifier_apply(modifier="Remesh")
        bpy.ops.object.modifier_apply(modifier="Smooth")
    return obj
def decimate(obj, ratio):
    bpy.context.view_layer.objects.active = obj
    m = obj.modifiers.new("Dec", "DECIMATE")
    m.ratio = ratio
    with bpy.context.temp_override(object=obj, active_object=obj):
        bpy.ops.object.modifier_apply(modifier="Dec")

def paint(obj, fn, per_face=False):
    me = obj.data
    attr = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for poly in me.polygons:
        if per_face:
            c = fn(poly.center, poly.normal)
        for li in poly.loop_indices:
            if not per_face:
                v = me.vertices[me.loops[li].vertex_index]
                c = fn(v.co, v.normal)
            attr.data[li].color = (c[0], c[1], c[2], 1.0)
    me.color_attributes.active_color = attr
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))

def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return [a[i] + (b[i] - a[i]) * t for i in range(3)]

def smooth01(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)



# ---------------------------------------------------------------- vịt trời (mallard), +Y = trước
def build_duck(name, s, palette, baby=False):
    E = "ELLIPSOID"
    els = [
        ((0, -0.02 * s, 0.11 * s), 0.16 * s, (0.78, 1.25, 0.62), E),     # thân
        ((0, 0.1 * s, 0.13 * s), 0.12 * s, (0.85, 0.9, 0.8), E),         # ngực
        ((0, -0.2 * s, 0.15 * s), 0.08 * s, (0.6, 1.0, 0.55), E),        # đuôi vểnh
        ((0, -0.27 * s, 0.2 * s), 0.045 * s, (0.5, 1.0, 0.45), E),       # chóp đuôi
        ((0, 0.13 * s, 0.24 * s), 0.065 * s, (0.75, 0.75, 1.2), E),      # cổ
        ((0, 0.16 * s, 0.33 * s), 0.085 * s, (0.92, 1.08, 0.92), E),     # đầu
    ]
    if baby:
        els = [
            ((0, -0.01 * s, 0.12 * s), 0.17 * s, (0.88, 1.05, 0.78), E),
            ((0, -0.16 * s, 0.16 * s), 0.07 * s, (0.7, 0.9, 0.6), E),
            ((0, 0.12 * s, 0.3 * s), 0.12 * s, (0.95, 1.0, 0.95), E),
        ]
    body = meta_mesh(name + "_body", els, resolution=0.011 * s)
    # Đáy phẳng chìm nước, cánh khắc nhẹ hai bên (đẩy đỉnh vào trong theo dải cánh).
    for v in body.data.vertices:
        if v.co.z < 0.03 * s:
            v.co.z = 0.03 * s + (v.co.z - 0.03 * s) * 0.35
    head_c = Vector((0, 0.16 * s if not baby else 0.12 * s, 0.33 * s if not baby else 0.3 * s))

    def color(co, n):
        if baby:
            base = palette["body"]
            c = mix(base, palette["back"], smooth01(0.16 * s, 0.24 * s, co.z) * (1.0 if co.y < 0.06 * s else 0.0))
            return mix(c, palette["belly"], smooth01(0.08 * s, 0.03 * s, co.z))
        # vùng: đầu xanh (trên cổ), vòng cổ trắng, ngực nâu, thân xám, cánh nâu xám, đuôi đen/trắng
        if co.z > 0.255 * s:
            g = mix(palette["head"], palette["head_hi"], max(0.0, n.z) * 0.6)
            return g
        if co.z > 0.225 * s and co.y > 0.06 * s:
            return palette["ring"]
        if co.y > 0.04 * s and co.z > 0.06 * s:
            return palette["chest"]
        if co.y < -0.19 * s:
            return palette["tail"] if co.z > 0.14 * s else palette["tail_lo"]
        # cánh: mảng nâu xám gấp trên lưng, hai bên, từ vai tới gốc đuôi
        if co.z > 0.145 * s and -0.19 * s < co.y < 0.05 * s and (abs(co.x) > 0.035 * s or n.z > 0.7):
            if -0.15 * s < co.y < -0.09 * s and abs(co.x) > 0.075 * s and co.z < 0.19 * s:
                return palette["speculum"]
            return palette["wing"]
        if co.z < 0.06 * s:
            return palette["belly"]
        return palette["body"]
    decimate(body, 0.3 if not baby else 0.13)
    paint(body, color, per_face=not baby)
    parts = [body]
    # mỏ dẹt (ellipsoid) + mắt
    beak = meta_mesh(name + "_beak", [((0, head_c.y + (0.085 if not baby else 0.11) * s, head_c.z - 0.025 * s), (0.05 if not baby else 0.062) * s, (0.8, 1.15, 0.36), E)],
        resolution=0.008 * s)
    decimate(beak, 0.25)
    paint(beak, lambda co, n: mix(palette["beak"], palette["beak_tip"], smooth01(head_c.y + 0.12 * s, head_c.y + 0.16 * s, co.y)))
    parts.append(beak)
    for side in (-1, 1):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.013 * s)
        me = bpy.data.meshes.new(name + "_eye")
        bm.to_mesh(me)
        bm.free()
        eye = bpy.data.objects.new(name + "_eye", me)
        scene.collection.objects.link(eye)
        eye.location = (side * 0.066 * s * (1.0 if not baby else 1.32), head_c.y + 0.03 * s, head_c.z + 0.018 * s)
        bpy.context.view_layer.update()
        me.transform(eye.matrix_world)
        eye.location = (0, 0, 0)
        paint(eye, lambda co, n: srgb("#121212"))
        parts.append(eye)
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = name
    return body


def build_koi(name):
    E = "ELLIPSOID"
    els = []
    # thân thon dần liên tục (+Y = đầu), nội suy dày để không gợn eo
    kp = ((0.165, 0.045), (0.13, 0.062), (0.085, 0.074), (0.035, 0.08), (-0.02, 0.076),
          (-0.075, 0.065), (-0.125, 0.05), (-0.17, 0.036), (-0.205, 0.026))
    for i in range(len(kp) - 1):
        for k in range(3):
            t = k / 3.0
            els.append(((0, kp[i][0] + (kp[i + 1][0] - kp[i][0]) * t, 0.0),
                kp[i][1] + (kp[i + 1][1] - kp[i][1]) * t, (0.82, 0.9, 0.72), E))
    els.append(((0, -0.205, 0.0), 0.026, (0.82, 0.9, 0.72), E))
    for sx in (-1, 1):  # đuôi chữ V xoè ngang
        for k in range(5):
            t = k / 4.0
            els.append(((sx * (0.008 + 0.05 * t), -0.215 - 0.075 * t, 0.0), 0.022 + 0.014 * t, (0.8, 1.0, 0.12), E))
    for sx in (-1, 1):  # vây ngực, vây bụng
        els.append(((sx * 0.075, 0.07, -0.025), 0.042, (1.0, 0.75, 0.1), E))
        els.append(((sx * 0.05, -0.08, -0.03), 0.028, (1.0, 0.8, 0.1), E))
    els.append(((0, -0.03, 0.045), 0.07, (0.07, 1.4, 0.26), E))  # vây lưng thấp
    koi = meta_mesh(name, els, resolution=0.0045)
    decimate(koi, 0.1)

    def is_fin(co):
        body_r = 0.08 * max(0.0, 1.0 - ((co.y - 0.03) / 0.25) ** 2) ** 0.5
        return co.y < -0.215 or co.z > 0.06 or abs(co.x) > body_r * 0.85 + 0.012

    def color(co, n):
        white = srgb("#FBF6EE")
        red = mix(srgb("#E2452A"), srgb("#F07A32"), smooth01(0.1, -0.2, co.y))
        if is_fin(co):
            edge = smooth01(0.03, 0.09, abs(co.x)) if co.y > -0.22 else smooth01(-0.26, -0.33, co.y)
            return mix(srgb("#FCE9DA"), srgb("#F3A070"), 0.25 + 0.6 * edge)
        s = noise.noise(Vector((co.x * 5.5 + 1.7, co.y * 6.5, 0.4))) + 0.18
        s = max(s, 0.3 - math.hypot(co.x * 1.4, (co.y + 0.1) * 1.2) * 6.0)  # đốm lưng
        if co.y > 0.125:
            s = max(s, 0.35 - abs(co.x) * 4.0)  # mũ đỏ
        if co.y > 0.16:
            s = -1.0  # mõm trắng
        t = smooth01(-0.04, 0.06, s) * smooth01(-0.035, 0.02, co.z)
        return mix(mix(white, red, t), srgb("#FFFFFF"), smooth01(0.0, -0.05, co.z) * 0.6)

    paint(koi, color)
    for side in (-1, 1):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=8, radius=0.0105)
        me = bpy.data.meshes.new(name + "_eye")
        bm.to_mesh(me)
        bm.free()
        me.transform(Matrix.Translation((side * 0.038, 0.15, 0.018)))
        eye = bpy.data.objects.new(name + "_eye", me)
        scene.collection.objects.link(eye)
        paint(eye, lambda co, n: srgb("#151313"))
        bpy.ops.object.select_all(action="DESELECT")
        eye.select_set(True)
        koi.select_set(True)
        bpy.context.view_layer.objects.active = koi
        bpy.ops.object.join()
    return koi


def vc_material():
    m = bpy.data.materials.new("river_creature_vc")
    m.use_nodes = True
    nt = m.node_tree
    b = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if b is None:
        b = nt.nodes.new("ShaderNodeBsdfPrincipled")
        out = next((n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"), None) or nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(b.outputs[0], out.inputs[0])
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.75
    return m


def export(obj, path, mat):
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_vertex_color="ACTIVE",
        export_all_vertex_colors=False, export_normals=True, export_texcoords=False, export_materials="EXPORT")
    print("MADE %s tris %d" % (os.path.basename(path), sum(len(p.vertices) - 2 for p in obj.data.polygons)))


mat = vc_material()
mallard = {
    "head": srgb("#1F6B45"), "head_hi": srgb("#3FA06A"), "ring": srgb("#F4F1EA"), "chest": srgb("#7B4A33"),
    "body": srgb("#D5CEC2"), "wing": srgb("#8E8273"), "speculum": srgb("#3C4FA0"), "tail": srgb("#2B2B2B"),
    "tail_lo": srgb("#EDEBE6"), "belly": srgb("#E6E1D8"), "beak": srgb("#E7B640"), "beak_tip": srgb("#3A3A2E"),
}
chick = {"body": srgb("#F6D65E"), "back": srgb("#B99A3F"), "belly": srgb("#FBE89A"), "beak": srgb("#EE8F35"),
    "beak_tip": srgb("#C56C27")}
export(build_duck("duck", 1.0, mallard), os.path.join(out_dir, "duck.glb"), mat)
export(build_duck("duckling", 0.62, chick, baby=True), os.path.join(out_dir, "duckling.glb"), mat)
export(build_koi("koi"), os.path.join(out_dir, "koi.glb"), mat)
