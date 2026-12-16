# Dựng asset "polished stylized" cho Sông Cửa Biển (R2), không dùng asset ngoài:
#   stone_bridge.glb : cầu vòm đá - viên vòm (voussoir), lan can xếp khối + đá ốp đầu tường,
#                      mặt cầu lát đá cong vồng, 4 trụ đầu cầu, đá chân vòm phủ rêu.
#   (vịt, vịt con, koi: tools/blender/make_river_creatures.py - điêu khắc voxel)
#   Lớp "phong hoá": loang đậm nhạt theo noise, vệt ẩm + rêu tảo sát mặt nước, rêu trên đá ốp.
# Mọi khối vát cạnh (bevel 2 segment, harden normals); màu nằm ở vertex color = màu gốc * AO (Cycles).
# Mỗi file gộp thành 1 mesh (1 draw call). Trục: Blender +Y = hướng tới (Godot -Z sau khi xuất glTF).
#
# blender -b --factory-startup --python tools/blender/make_river_assets.py -- <out_dir>
import math
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise

out_dir = sys.argv[sys.argv.index("--") + 1].rstrip("/\\")
rng = random.Random(20817)


def srgb(hex_color):
    h = hex_color.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def jitter(rgb, amount):
    k = 1.0 + rng.uniform(-amount, amount)
    return [min(1.0, max(0.0, c * k)) for c in rgb]


def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return [a[i] + (b[i] - a[i]) * t for i in range(3)]


def smooth01(e0, e1, x):
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def obj_from_bmesh(bm, name, color):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for item in attr.data:
        item.color = (color[0], color[1], color[2], 1.0)
    return obj


def hexa(corners, name, color):
    """Khối 8 đỉnh: corners = 4 đỉnh đáy + 4 đỉnh đỉnh (cùng thứ tự)."""
    bm = bmesh.new()
    v = [bm.verts.new(c) for c in corners]
    for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bmesh(bm, name, color)


def box(center, size, name, color, pitch=0.0, yaw=0.0):
    cx, cy, cz = center
    sx, sy, sz = (s * 0.5 for s in size)
    pts = []
    for z in (-sz, sz):
        for x, y in ((-sx, -sy), (sx, -sy), (sx, sy), (-sx, sy)):
            p = Vector((x, y, z))
            p.rotate(_euler(pitch, yaw))
            pts.append(Vector((cx, cy, cz)) + p)
    return hexa(pts, name, color)


def _euler(pitch, yaw):
    from mathutils import Euler
    return Euler((pitch, 0.0, yaw), "XYZ")


def blob(center, radii, name, color, subdiv=2, noise=0.0, seg=None):
    bm = bmesh.new()
    if seg:
        bmesh.ops.create_uvsphere(bm, u_segments=seg[0], v_segments=seg[1], radius=1.0)
    else:
        bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    for v in bm.verts:
        n = 1.0 + rng.uniform(-noise, noise)
        v.co = Vector((v.co.x * radii[0] * n, v.co.y * radii[1] * n, v.co.z * radii[2] * n)) + Vector(center)
    return obj_from_bmesh(bm, name, color)


def bevel_all(objs, width, segments=2, angle=30.0):
    for obj in objs:
        bpy.context.view_layer.objects.active = obj
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = width
        mod.segments = segments
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(angle)
        mod.harden_normals = True
        mod.use_clamp_overlap = True
        obj.data.polygons.foreach_set("use_smooth", [True] * len(obj.data.polygons))


def finish(objs, path, ao_strength=0.55, ground_z=None, smooth=False, weather=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    if smooth:
        obj.data.polygons.foreach_set("use_smooth", [True] * len(obj.data.polygons))
    me = obj.data
    col = me.color_attributes["Col"]
    if weather is not None:
        for loop in me.loops:
            c = col.data[loop.index].color
            v = me.vertices[loop.vertex_index]
            w = weather(v.co, v.normal, [c[0], c[1], c[2]])
            col.data[loop.index].color = (w[0], w[1], w[2], 1.0)
    if ao_strength > 0.0:
        gz = ground_z if ground_z is not None else min(v.co.z for v in me.vertices)
        bpy.ops.mesh.primitive_plane_add(size=60.0, location=(0, 0, gz))
        ground = bpy.context.active_object
        scene = bpy.context.scene
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 64
        if scene.world is None:
            scene.world = bpy.data.worlds.new("W")
        scene.world.light_settings.distance = 0.6
        ao = me.color_attributes.new("AO", "BYTE_COLOR", "CORNER")
        me.color_attributes.active_color = ao
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        values = [item.color[0] for item in ao.data]
        for i, item in enumerate(col.data):
            k = (1.0 - ao_strength) + ao_strength * (values[i] ** 0.85)
            c = item.color
            item.color = (c[0] * k, c[1] * k, c[2] * k, 1.0)
        me.color_attributes.remove(me.color_attributes["AO"])
        bpy.data.objects.remove(ground)
    me.color_attributes.active_color = me.color_attributes["Col"]
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_normals=True,
        export_texcoords=False, export_materials="EXPORT")
    tris = sum(len(p.vertices) - 2 for p in me.polygons)
    print("MADE %s tris %d" % (path.split("/")[-1], tris))


# ------------------------------------------------------------------ cầu vòm đá
def stone_bridge():
    reset()
    L = 11.6          # chiều dài nhịp (khớp Layout.BRIDGE_HALF_LENGTH * 2)
    W = 3.6           # bề rộng ngoài
    HUMP = 0.5        # độ vồng giữa cầu
    WATER = -0.9      # mặt nước so với mặt cầu ở hai đầu
    A = 3.9           # nửa khẩu độ vòm
    SPRING = -1.15    # chân vòm
    B = 1.05          # độ cao vòm
    BASE = -2.0
    top = lambda y: HUMP * (1.0 - (2.0 * y / L) ** 2)
    slope = lambda y: -8.0 * HUMP * y / (L * L)
    sand = srgb("#B39874")
    objs = []

    # Thân cầu: đa giác (y, z) đùn theo x.
    outline = []
    n = 28
    for i in range(n + 1):
        y = -L / 2 + L * i / n
        outline.append((y, top(y) - 0.14))
    outline += [(L / 2, BASE), (A, BASE)]
    for i in range(17):
        t = math.pi * i / 16
        outline.append((A * math.cos(t), SPRING + B * math.sin(t)))
    outline += [(-A, BASE), (-L / 2, BASE)]
    bm = bmesh.new()
    half = W * 0.5 - 0.06
    front = [bm.verts.new((-half, y, z)) for y, z in outline]
    back = [bm.verts.new((half, y, z)) for y, z in outline]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    k = len(outline)
    for i in range(k):
        j = (i + 1) % k
        bm.faces.new((front[i], front[j], back[j], back[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Cắt lưới 0.25 x 0.5 m để màu theo đỉnh (loang đậm nhạt, vệt ẩm chân cầu) có chỗ bám.
    z = BASE + 0.25
    while z < HUMP:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, z), plane_no=(0, 0, 1))
        z += 0.25
    y = -L / 2 + 0.5
    while y < L / 2:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, y, 0), plane_no=(0, 1, 0))
        y += 0.5
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    objs.append(obj_from_bmesh(bm, "Body", srgb("#87725A")))  # sẫm: vai trò mạch vữa sau đá ốp

    # Viên vòm (voussoir) hai mặt, nhô 7 cm; viên khóa lớn hơn.
    count = 15
    for side in (-1.0, 1.0):
        x0, x1 = side * (half - 0.25), side * (half + 0.07)
        for i in range(count):
            t0 = math.pi * i / count + 0.012
            t1 = math.pi * (i + 1) / count - 0.012
            depth = 0.5 if i == count // 2 else 0.4 + rng.uniform(-0.03, 0.05)
            pts = []
            for x in (x0, x1):
                pass
            inner = [(A * math.cos(t), SPRING + B * math.sin(t)) for t in (t0, t1)]
            outer = [((A + depth) * math.cos(t), SPRING + (B + depth) * math.sin(t)) for t in (t0, t1)]
            quad = [inner[0], inner[1], outer[1], outer[0]]
            corners = [Vector((x0, y, z)) for y, z in quad] + [Vector((x1, y, z)) for y, z in quad]
            color = jitter(srgb("#C0A27A") if i != count // 2 else srgb("#CDB089"), 0.07)
            objs.append(hexa(corners, "Voussoir", color))

    # Mặt cầu lát đá: 3 cột x 12 hàng, đi theo đường cong.
    rows = 12
    cols = 3
    inner_w = W - 0.74
    for r in range(rows):
        y0 = -L / 2 + L * r / rows
        y1 = -L / 2 + L * (r + 1) / rows
        ym = (y0 + y1) * 0.5
        pitch = math.atan(slope(ym))
        for c in range(cols):
            offset = 0.5 if r % 2 else 0.0
            x_a = -inner_w / 2 + inner_w * (c + offset * 0.5) / cols
            x_b = min(inner_w / 2, x_a + inner_w / cols)
            if x_b - x_a < 0.3:
                continue
            color = jitter(srgb("#9E8C70"), 0.08)
            objs.append(box(((x_a + x_b) / 2, ym, top(ym) - 0.07 + rng.uniform(-0.006, 0.006)),
                (x_b - x_a - 0.04, (y1 - y0) - 0.04, 0.16), "Slab", color, pitch=pitch))

    # Lan can xếp khối + đá ốp đầu tường, mỗi bên.
    blocks = 11
    span = L - 0.9
    for side in (-1.0, 1.0):
        x = side * (W * 0.5 - 0.19)
        for i in range(blocks):
            y0 = -span / 2 + span * i / blocks
            y1 = -span / 2 + span * (i + 1) / blocks
            ym = (y0 + y1) * 0.5
            pitch = math.atan(slope(ym))
            h = 0.5 + rng.uniform(-0.02, 0.02)
            objs.append(box((x, ym, top(ym) + h * 0.5 - 0.02), (0.34, (y1 - y0) - 0.03, h), "Parapet",
                jitter(sand, 0.07), pitch=pitch))
        cap_n = 10
        for i in range(cap_n):
            y0 = -span / 2 + span * i / cap_n
            y1 = -span / 2 + span * (i + 1) / cap_n
            ym = (y0 + y1) * 0.5
            pitch = math.atan(slope(ym))
            cap = box((x, ym, top(ym) + 0.55), (0.46, (y1 - y0) - 0.02, 0.12), "Coping",
                jitter(srgb("#C9B089"), 0.05), pitch=pitch)
            objs.append(cap)
        # Gờ chỉ (string course) dọc thân cầu dưới lan can.
        for i in range(6):
            y0 = -L / 2 + L * i / 6
            y1 = -L / 2 + L * (i + 1) / 6
            ym = (y0 + y1) * 0.5
            objs.append(box((side * (W * 0.5 - 0.02), ym, top(ym) - 0.18), (0.14, (y1 - y0) - 0.02, 0.12),
                "Course", jitter(srgb("#BBA07A"), 0.04), pitch=math.atan(slope(ym))))

    # Đá ốp tường má (ashlar) xếp so le trên hai mặt thân cầu. Viên sát vòng viên vòm / dưới gờ chỉ
    # được cắt thấp lại cho ôm theo (không bỏ), khe giữa các viên lộ thân cầu sẫm = mạch vữa.
    ring_a, ring_b = A + 0.58, B + 0.58

    def ring_z(yy):
        if abs(yy) >= ring_a:
            return -99.0
        return SPRING + ring_b * math.sqrt(max(0.0, 1.0 - (yy / ring_a) ** 2))

    row_h = 0.28
    for side in (-1.0, 1.0):
        z0 = WATER - 0.35
        row = 0
        while z0 < HUMP:
            z1 = z0 + row_h
            y = -L / 2 + 0.05 - (0.3 if row % 2 else 0.0)
            while y < L / 2 - 0.05:
                w = 0.56 + rng.uniform(-0.1, 0.14)
                ya, yb = max(y, -L / 2 + 0.05), min(y + w, L / 2 - 0.05)
                y += w
                if yb - ya < 0.22:
                    continue
                ym = (ya + yb) * 0.5
                lo = max(z0, ring_z(ya), ring_z(yb), ring_z(0.0) if ya < 0.0 < yb else -99.0)
                hi = min(z1, min(top(ya), top(yb), top(ym)) - 0.25)
                if hi - lo < 0.13:
                    continue
                objs.append(box((side * (half + 0.025), ym, (lo + hi) * 0.5), (0.07, yb - ya - 0.05, hi - lo - 0.05),
                    "Ashlar", jitter(srgb("#AD9069"), 0.11)))
            z0 = z1
            row += 1

    # Trụ đầu cầu (4 góc) + nắp trụ + chóp.
    for sy in (-1.0, 1.0):
        for sx in (-1.0, 1.0):
            px, py = sx * (W * 0.5 - 0.2), sy * (L / 2 - 0.15)
            objs.append(box((px, py, 0.42), (0.56, 0.56, 0.98), "Post", jitter(srgb("#B29873"), 0.05)))
            cap = box((px, py, 0.97), (0.7, 0.7, 0.14), "PostCap", jitter(srgb("#C8AF88"), 0.04))
            objs.append(cap)
            # Chóp trụ: cổ thấp + hạt cầu tròn mượt (thay khối icosphere lộ mặt).
            objs.append(blob((px, py, 1.07), (0.15, 0.15, 0.05), "PostTop", srgb("#BFA47C"), seg=(20, 8)))
            objs.append(blob((px, py, 1.2), (0.17, 0.17, 0.15), "PostTop", srgb("#C9AF87"), seg=(24, 14)))

    # Đá chân vòm phủ rêu (che chỗ thân cầu cắm xuống lòng sông).
    for sy in (-1.0, 1.0):
        for i in range(5):
            px = rng.uniform(-W * 0.55, W * 0.55)
            py = sy * (A + rng.uniform(-0.2, 0.5))
            r = rng.uniform(0.32, 0.55)
            rock = blob((px, py, WATER - 0.15 + rng.uniform(-0.1, 0.1)), (r * 1.2, r, r * 0.8), "Footing",
                srgb("#958A6C"), subdiv=1, noise=0.12)
            me = rock.data
            col = me.color_attributes["Col"]
            moss = srgb("#7E9150")
            for poly in me.polygons:
                if poly.normal.z > 0.45:
                    for li in poly.loop_indices:
                        col.data[li].color = (moss[0], moss[1], moss[2], 1.0)
            objs.append(rock)

    for o in objs:
        width = 0.05 if o.name.startswith(("Voussoir", "Parapet", "Post", "Coping")) else 0.03
        if o.name.startswith("Body"):
            width = 0.04
        if not o.name.startswith(("Footing", "PostTop")):
            bevel_all([o], width, segments=2)
        elif o.name.startswith("PostTop"):
            o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))

    damp_tint = srgb("#5E6A4C")
    algae = srgb("#55663A")

    moss_a, moss_b = srgb("#6C8743"), srgb("#93A55C")

    def weather(co, nrm, c):
        # Loang đậm nhạt 2 tầng noise, rêu loang trên mặt hướng lên (đá ốp, nắp trụ, đá chân),
        # rồi vệt ẩm sẫm + rêu tảo sát mặt nước.
        k = 1.0 + 0.13 * noise.noise(co * 1.1) + 0.06 * noise.noise(co * 3.7 + Vector((5.0, 1.0, 2.0)))
        c = [min(1.0, x * k) for x in c]
        if nrm.z > 0.5 and (abs(co.x) > 1.42 or co.z < -0.3):
            m = smooth01(0.0, 0.32, noise.noise(co * 1.6 + Vector((11.0, 3.0, 7.0))))
            m *= smooth01(0.5, 0.85, nrm.z)
            moss = mix(moss_a, moss_b, 0.5 + 0.5 * noise.noise(co * 4.0))
            c = mix(c, moss, m * 0.85)
        wet = smooth01(WATER + 1.1, WATER + 0.1, co.z) * (0.85 + 0.15 * noise.noise(co * 2.0))
        c = mix(c, [c[i] * 0.5 + damp_tint[i] * 0.3 for i in range(3)], wet * 0.8)
        band = 1.0 - smooth01(0.0, 0.28, abs(co.z - (WATER + 0.08)))
        return mix(c, algae, band * 0.55)

    finish(objs, out_dir + "/stone_bridge.glb", ao_strength=0.6, ground_z=WATER, weather=weather)


if __name__ == "__main__":
    stone_bridge()
