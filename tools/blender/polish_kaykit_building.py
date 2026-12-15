# Polish một công trình KayKit (low-poly, texture palette) sang dạng "polished stylized":
#   1. gộp đỉnh trùng (KayKit tách đỉnh theo mặt phẳng),
#   2. vát cạnh lồi chỉ ở nơi hai mặt kề cùng ô màu palette (tránh dải màu lem trên atlas),
#      harden normals để cạnh vát bắt sáng mềm thay vì gãy góc low-poly,
#   3. vertex color = AO (Cycles) * độ cong (cạnh lồi sáng, khe tối) * gradient chân tường;
#      shader toon nhân vào albedo (character_vertex_color) + surface_detail vẽ vân trong game.
# Mỗi mesh xử lý riêng, giữ hierarchy/tên node (vd. cánh quạt cối xay vẫn là node "*fan*").
# Không ghi đè asset gốc: xuất ra file mới.
#
# blender -b --factory-startup --python tools/blender/polish_kaykit_building.py -- <in.gltf> <out.gltf> [bevel_width]
import math
import sys

import bmesh
import bpy

argv = sys.argv[sys.argv.index("--") + 1:]
src, dst = argv[0], argv[1]
bevel_width = float(argv[2]) if len(argv) > 2 else 0.026

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
tris_before = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)


def activate(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj


def bevel(obj):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    uv = bm.loops.layers.uv.active
    weight = bm.edges.layers.float.get("bevel_weight_edge") or bm.edges.layers.float.new("bevel_weight_edge")
    for e in bm.edges:
        e[weight] = 0.0
        if len(e.link_faces) != 2 or not e.is_convex:
            continue
        f1, f2 = e.link_faces
        if f1.normal.angle(f2.normal, 0.0) < math.radians(30.0):
            continue
        if uv is not None:
            same = True
            for v in e.verts:
                a = next(l for l in f1.loops if l.vert == v)[uv].uv
                b = next(l for l in f2.loops if l.vert == v)[uv].uv
                if (a - b).length > 0.004:
                    same = False
                    break
            if not same:
                continue
        e[weight] = 1.0
    bm.to_mesh(obj.data)
    bm.free()
    activate(obj)
    mod = obj.modifiers.new("Bevel", "BEVEL")
    mod.width = bevel_width
    mod.segments = 1
    mod.limit_method = "WEIGHT"
    mod.harden_normals = True
    mod.miter_outer = "MITER_ARC"
    mod.use_clamp_overlap = True
    bpy.ops.object.modifier_apply(modifier="Bevel")
    bpy.ops.object.shade_smooth()
    wn = obj.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL")
    wn.keep_sharp = True
    wn.weight = 100
    bpy.ops.object.modifier_apply(modifier="WeightedNormal")


for obj in meshes:
    bevel(obj)

# --- AO: bake với mọi mesh + mặt đất giả cùng có mặt (che lẫn nhau, chân tường tối nhẹ) ---
ground_z = min((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
top_z = max((o.matrix_world @ v.co).z for o in meshes for v in o.data.vertices)
bpy.ops.mesh.primitive_plane_add(size=50.0, location=(0, 0, ground_z - 0.001))
ground = bpy.context.active_object
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 96
if scene.world is None:
    scene.world = bpy.data.worlds.new("W")
scene.world.light_settings.distance = 0.35

for obj in meshes:
    me = obj.data
    for attr in list(me.color_attributes):
        me.color_attributes.remove(attr)
    ao = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    me.color_attributes.active_color = ao
    activate(obj)
    bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
    ao_values = [item.color[0] for item in ao.data]

    # độ cong (Dirty Vertex Colors): cạnh lồi sáng kiểu "edge wear" vẽ tay, khe lõm tối
    dirt = me.color_attributes.new("Dirt", "BYTE_COLOR", "CORNER")
    me.color_attributes.active_color = dirt
    bpy.ops.object.mode_set(mode="VERTEX_PAINT")
    bpy.ops.paint.vertex_color_dirt(blur_strength=0.6, blur_iterations=1, clean_angle=3.14159,
        dirt_angle=0.0, dirt_only=False, normalize=True)
    bpy.ops.object.mode_set(mode="OBJECT")
    dirt_values = [item.color[0] for item in dirt.data]
    me.color_attributes.remove(dirt)
    ao = me.color_attributes["Color"]
    me.color_attributes.active_color = ao

    # Gộp: AO nén dải (không đen kịt) * độ cong * gradient chân tường.
    # Trung tính ~0.85; game bù bằng character_tint ~1.18 nên cạnh lồi sáng hơn gốc.
    height = max(0.001, (top_z - ground_z) * 0.28)
    world = obj.matrix_world
    loop_z = [(world @ me.vertices[l.vertex_index].co).z - ground_z for l in me.loops]
    for i, item in enumerate(ao.data):
        a = 0.45 + 0.55 * (ao_values[i] ** 0.8)
        curv = 0.74 + 0.26 * dirt_values[i]
        foot = 0.80 + 0.20 * min(1.0, loop_z[i] / height)
        v = max(0.0, min(1.0, a * curv * foot * 1.08))
        item.color = (v, v, v, 1.0)

bpy.data.objects.remove(ground)
tris_after = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLTF_SEPARATE", use_selection=False,
    export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_image_format="AUTO",
    export_texcoords=True, export_normals=True)
print("POLISHED %s tris %d -> %d" % (src.split("/")[-1], tris_before, tris_after))
