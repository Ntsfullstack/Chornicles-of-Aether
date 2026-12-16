# Dựng asset "polished stylized" cho Bến Hải Phong + Hải Đăng (R2), không dùng asset ngoài:
#   lighthouse.glb   : hải đăng - chân đá bát giác xếp khối, cửa vòm gỗ + bậc thềm, thân thon sọc
#                      trắng/đỏ có gờ chỉ, cửa sổ vòm, ban công trên công-xon + lan can sắt, buồng đèn
#                      (khung sắt; kính là đèn bật/tắt trong Godot ở tâm cao LANTERN_Z), mái vòm đỏ + chóp.
#   wooden_pier.glb  : cầu tàu gỗ - ván lát so le, dầm, cọc tròn + giằng chéo, cọc vượt mặt sàn làm
#                      trụ dây thừng (dây võng), sàn đầu cầu rộng có cọc buộc tàu quấn dây, đèn lồng,
#                      thang xuống nước, thùng gỗ + thùng phuy + cuộn dây.
# Dùng chung helper của make_river_assets.py (bevel, AO bake Cycles -> vertex color, lớp phong hoá).
# Trục: Blender +Y = Godot -Z. Gốc hải đăng: tâm mặt đất; gốc cầu tàu: mặt sàn ở đầu bờ, cầu chạy theo +X.
#
# blender -b --factory-startup --python tools/blender/make_harbor_assets.py -- <out_dir>
import math
import os
import sys

import bmesh
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_river_assets as kit  # noqa: E402

srgb, jitter, mix, smooth01 = kit.srgb, kit.jitter, kit.mix, kit.smooth01
box, hexa, blob, obj_from_bmesh = kit.box, kit.hexa, kit.blob, kit.obj_from_bmesh
rng = kit.rng
out_dir = kit.out_dir

LANTERN_Z = 18.6  # tâm kính buồng đèn (Godot đặt đèn ở base + UP * LANTERN_Z)


def cyl(z0, z1, r0, r1, name, color, seg=16, x=0.0, y=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=r0, radius2=r1,
        depth=z1 - z0, matrix=Matrix.Translation((x, y, (z0 + z1) * 0.5)))
    return obj_from_bmesh(bm, name, color)


def rod(p0, p1, radius, name, color, seg=8):
    p0, p1 = Vector(p0), Vector(p1)
    d = p1 - p0
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg, radius1=radius, radius2=radius,
        depth=d.length, matrix=Matrix.Translation((p0 + p1) * 0.5) @ rot)
    return obj_from_bmesh(bm, name, color)


def ring(z, major, minor, name, color, seg=32, minor_seg=6, x=0.0, y=0.0):
    bm = bmesh.new()
    rings = []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        c = Vector((math.cos(a), math.sin(a), 0))
        row = []
        for j in range(minor_seg):
            b = 2 * math.pi * j / minor_seg
            p = c * (major + minor * math.cos(b)) + Vector((x, y, z + minor * math.sin(b)))
            row.append(bm.verts.new(p))
        rings.append(row)
    for i in range(seg):
        a, b = rings[i], rings[(i + 1) % seg]
        for j in range(minor_seg):
            k = (j + 1) % minor_seg
            bm.faces.new((a[j], b[j], b[k], a[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bmesh(bm, name, color)


def arch_panel(center, width, height, arch_r, depth, yaw, name, color, arc_seg=10):
    """Tấm khung vòm (chữ nhật + bán nguyệt) đùn theo trục y cục bộ, xoay yaw quanh Z."""
    top = height / 2 - arch_r
    prof = [(-width / 2, -height / 2), (width / 2, -height / 2), (width / 2, top)]
    for k in range(1, arc_seg):
        t = math.pi * k / arc_seg
        prof.append((arch_r * math.cos(t) * (width / 2 / arch_r), top + arch_r * math.sin(t)))
    prof.append((-width / 2, top))
    m = Matrix.Translation(Vector(center)) @ Matrix.Rotation(yaw, 4, "Z")
    bm = bmesh.new()
    front = [bm.verts.new(m @ Vector((x, -depth / 2, z))) for x, z in prof]
    back = [bm.verts.new(m @ Vector((x, depth / 2, z))) for x, z in prof]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], front[j], back[j], back[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return obj_from_bmesh(bm, name, color)


def smooth(objs):
    for o in objs:
        o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))
    return objs


# ------------------------------------------------------------------ hải đăng
def lighthouse():
    kit.reset()
    objs = []
    soft = []          # khối tròn: shade smooth, không bevel
    stone = srgb("#CDBE9F")
    white = srgb("#F2ECDF")
    red = srgb("#C9473A")
    iron = srgb("#3B414B")

    # Chân đá bát giác: bệ móng, 4 hàng khối xếp so le, gờ đỉnh.
    R = 3.0
    oct_r = R / math.cos(math.pi / 8)

    def corner(i, r):
        a = math.radians(22.5 + 45.0 * i)
        return Vector((math.cos(a) * r, math.sin(a) * r, 0))

    def slab(z0, z1, r, name, color):
        pts = [corner(i, r / math.cos(math.pi / 8)) for i in range(8)]
        bm = bmesh.new()
        lo = [bm.verts.new(p + Vector((0, 0, z0))) for p in pts]
        hi = [bm.verts.new(p + Vector((0, 0, z1))) for p in pts]
        bm.faces.new(list(reversed(lo)))
        bm.faces.new(hi)
        for i in range(8):
            j = (i + 1) % 8
            bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return obj_from_bmesh(bm, name, color)

    objs.append(slab(-3.0, 0.28, 3.35, "Footing", srgb("#A89A80")))  # móng sâu: lộ ra ở phía dốc xuống
    objs.append(slab(0.25, 2.45, 2.82, "PlinthCore", srgb("#7F7360")))
    courses = 4
    for c in range(courses):
        z0 = 0.28 + c * 0.54
        z1 = z0 + 0.5
        for i in range(8):
            split = 0.5 + (0.17 if (c + i) % 2 else -0.17) + rng.uniform(-0.05, 0.05)
            for t0, t1 in ((0.0, split), (split, 1.0)):
                a0, a1 = corner(i, oct_r), corner(i + 1, oct_r)
                p0, p1 = a0.lerp(a1, t0 + 0.012), a0.lerp(a1, t1 - 0.012)
                inset = 0.93
                quad = [p0 * inset, p1 * inset, p1, p0]
                corners = [q + Vector((0, 0, z0)) for q in quad] + [q + Vector((0, 0, z1)) for q in quad]
                objs.append(hexa(corners, "Block", jitter(stone, 0.09)))
    objs.append(slab(2.45, 2.75, 3.2, "Cornice", srgb("#DCCFB4")))

    # Cửa vòm gỗ ở mặt -Y (hướng camera trong game) + khung đá + bậc thềm.
    face_y = -R - 0.02
    door_w, door_h, arch_r = 1.1, 1.45, 0.55
    for sx in (-1.0, 1.0):
        objs.append(box((sx * (door_w * 0.5 + 0.13), face_y - 0.06, 0.28 + door_h * 0.5),
            (0.26, 0.2, door_h), "Jamb", jitter(srgb("#E2D6BD"), 0.04)))
    n_arch = 7
    for i in range(n_arch):
        t0 = math.pi * i / n_arch + 0.02
        t1 = math.pi * (i + 1) / n_arch - 0.02
        zc = 0.28 + door_h
        inner = [(arch_r * math.cos(t), zc + arch_r * math.sin(t)) for t in (t0, t1)]
        outer = [((arch_r + 0.26) * math.cos(t), zc + (arch_r + 0.26) * math.sin(t)) for t in (t0, t1)]
        quad = [inner[0], inner[1], outer[1], outer[0]]
        corners = [Vector((x, face_y - 0.16, z)) for x, z in quad] + [Vector((x, face_y + 0.04, z)) for x, z in quad]
        objs.append(hexa(corners, "ArchStone", jitter(srgb("#E6DAC0") if i != n_arch // 2 else srgb("#EFE4CB"), 0.04)))
    plank_w = door_w / 3
    for i in range(3):
        x = -door_w / 2 + plank_w * (i + 0.5)
        objs.append(box((x, face_y - 0.02, 0.28 + door_h * 0.5), (plank_w - 0.03, 0.08, door_h), "Door",
            jitter(srgb("#9A5B36"), 0.06)))
    bm = bmesh.new()  # nửa đĩa đỉnh cửa
    zc = 0.28 + door_h
    pts = [(arch_r * math.cos(math.pi * k / 12), zc + arch_r * math.sin(math.pi * k / 12)) for k in range(13)]
    front = [bm.verts.new((x, face_y - 0.06, z)) for x, z in pts]
    back = [bm.verts.new((x, face_y + 0.02, z)) for x, z in pts]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for k in range(12):
        bm.faces.new((front[k], front[k + 1], back[k + 1], back[k]))
    bm.faces.new((front[12], front[0], back[0], back[12]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    objs.append(obj_from_bmesh(bm, "DoorTop", srgb("#8E5231")))
    for sx in (-1.0, 1.0):  # bản lề sắt
        for z in (0.6, 1.4):
            objs.append(box((sx * 0.25, face_y - 0.08, z), (0.36, 0.03, 0.07), "Hinge", iron))
    objs.append(blob((0.3, face_y - 0.1, 1.0), (0.05, 0.05, 0.05), "Knob", srgb("#C99A3B"), seg=(8, 6)))
    for k in range(4):  # bậc thềm đi xuống theo dốc (đế khối chìm sâu vào đất)
        y0, y1 = -3.35 - 0.42 * (k + 1), -3.2
        top_z = 0.03 - 0.25 * k
        objs.append(box((0, (y0 + y1) / 2, (top_z - 3.0) / 2), (2.0 - 0.1 * k, y1 - y0, top_z + 3.0),
            "Step", jitter(srgb("#BFB196"), 0.05)))

    # Thân tháp thon: 5 dải trắng/đỏ, giữa các dải có gờ chỉ đá sáng.
    z_base, z_top = 2.75, 16.5
    r_base, r_top = 2.3, 1.65
    radius = lambda z: r_base + (r_top - r_base) * (z - z_base) / (z_top - z_base)
    bands = 5
    for b in range(bands):
        z0 = z_base + (z_top - z_base) * b / bands
        z1 = z_base + (z_top - z_base) * (b + 1) / bands
        soft.append(cyl(z0, z1, radius(z0), radius(z1), "Band", white if b % 2 == 0 else red, seg=24))
        if b > 0:
            soft.append(cyl(z0 - 0.08, z0 + 0.08, radius(z0) + 0.07, radius(z0) + 0.07, "Molding",
                srgb("#E8DFCC"), seg=24))
    soft.append(cyl(z_base - 0.02, z_base + 0.22, r_base + 0.12, r_base + 0.1, "Molding", srgb("#E8DFCC"), seg=24))

    # Cửa sổ vòm: khung đá sáng + ô kính tối + bậu cửa.
    for z, ang in ((6.2, -90.0), (10.4, -90.0), (8.3, 0.0), (12.6, 180.0), (14.4, -90.0)):
        a = math.radians(ang)
        d = Vector((math.cos(a), math.sin(a), 0))
        r = radius(z)
        yaw = a + math.pi / 2
        c = d * r + Vector((0, 0, z))
        objs.append(arch_panel(c - d * 0.06, 0.62, 1.15, 0.31, 0.22, yaw, "WinFrame", jitter(srgb("#E9E1D0"), 0.03)))
        objs.append(arch_panel(c + d * 0.05, 0.42, 0.95, 0.21, 0.06, yaw, "WinGlass", srgb("#33435A")))
        objs.append(box(tuple(c + d * 0.1 + Vector((0, 0, -0.62))), (1.0, 0.24, 0.12), "WinSill",
            srgb("#DCD2BE"), yaw=yaw))
        objs.append(box(tuple(c + d * 0.09 + Vector((0, 0, -0.05))), (0.05, 0.04, 0.9), "WinBar",
            srgb("#E9E1D0"), yaw=yaw))

    # Ban công: công-xon loe ra, sàn, lan can sắt 2 tầng.
    soft.append(cyl(z_top, z_top + 0.65, r_top, 2.45, "Corbel", srgb("#E2D8C4"), seg=24))
    objs.append(cyl(z_top + 0.65, z_top + 0.85, 2.62, 2.62, "Gallery", srgb("#7D828A"), seg=24))
    gz = z_top + 0.85
    posts = 20
    for i in range(posts):
        a = 2 * math.pi * i / posts
        objs.append(box((math.cos(a) * 2.5, math.sin(a) * 2.5, gz + 0.45), (0.07, 0.07, 0.9), "Rail", iron, yaw=a))
    soft.append(ring(gz + 0.9, 2.5, 0.05, "RailTop", iron, seg=40))
    soft.append(ring(gz + 0.45, 2.5, 0.03, "RailMid", iron, seg=40))

    # Buồng đèn: chân tường đỏ, khung sắt 8 thanh quanh vùng kính (kính = đèn Godot), mái vòm đỏ + chóp.
    soft.append(cyl(gz, gz + 0.55, 1.35, 1.32, "LanternWall", red, seg=24))
    glass0, glass1 = LANTERN_Z - 0.7, LANTERN_Z + 0.7
    for i in range(8):
        a = 2 * math.pi * (i + 0.5) / 8
        objs.append(box((math.cos(a) * 1.2, math.sin(a) * 1.2, LANTERN_Z), (0.09, 0.09, glass1 - glass0), "Mullion",
            iron, yaw=a))
    soft.append(ring(glass0, 1.22, 0.06, "LanternRing", iron, seg=24))
    soft.append(ring(glass1, 1.22, 0.06, "LanternRing", iron, seg=24))
    soft.append(cyl(glass1, glass1 + 0.16, 1.5, 1.5, "Eave", iron, seg=24))
    bm = bmesh.new()  # mái vòm: biên dạng cong (kiểu chuông) quay quanh trục
    prof = [(1.48 * (1.0 - t) ** 0.85 + 0.12 * t, glass1 + 0.16 + 1.25 * math.sin(t * math.pi / 2)) for t in
        [k / 8 for k in range(9)]]
    seg = 24
    rows = []
    for r, z in prof:
        rows.append([bm.verts.new((math.cos(2 * math.pi * s / seg) * r, math.sin(2 * math.pi * s / seg) * r, z))
            for s in range(seg)])
    for k in range(len(rows) - 1):
        for s in range(seg):
            t = (s + 1) % seg
            bm.faces.new((rows[k][s], rows[k][t], rows[k + 1][t], rows[k + 1][s]))
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    soft.append(obj_from_bmesh(bm, "Dome", srgb("#B53F36")))
    top = glass1 + 0.16 + 1.25
    soft.append(blob((0, 0, top + 0.14), (0.18, 0.18, 0.18), "Finial", srgb("#D9A441"), seg=(14, 10)))
    soft.append(rod((0, 0, top + 0.25), (0, 0, top + 1.0), 0.035, "Spike", iron))
    objs.append(box((0.18, 0, top + 0.82), (0.36, 0.03, 0.18), "Vane", iron))

    for o in objs:
        width = 0.03 if o.name.startswith(("Block", "Jamb", "ArchStone", "Step", "Footing", "Cornice")) else 0.015
        kit.bevel_all([o], width, segments=2)
    smooth(soft)

    moss = srgb("#7A9050")

    def weather(co, nrm, c):
        k = 1.0 + 0.07 * noise.noise(co * 0.9) + 0.04 * noise.noise(co * 3.1 + Vector((3.0, 7.0, 1.0)))
        c = [min(1.0, x * k) for x in c]
        # chân đá: sẫm ẩm + rêu loang sát đất; vệt mưa xỉn nhẹ dưới mỗi gờ thân tháp
        low = smooth01(1.1, -0.2, co.z) * (0.75 + 0.25 * noise.noise(co * 2.2))
        c = mix(c, [x * 0.72 for x in c], low)
        m = smooth01(0.1, 0.45, noise.noise(co * 1.7 + Vector((9.0, 2.0, 4.0)))) * smooth01(0.9, 0.0, co.z)
        if nrm.z > 0.4 and co.z < 3.0:
            m = max(m, 0.6 * smooth01(0.0, 0.4, noise.noise(co * 2.3)))
        return mix(c, moss, m * 0.8)

    kit.finish(objs + soft, out_dir + "/lighthouse.glb", ao_strength=0.5, ground_z=-0.05, weather=weather)


# ------------------------------------------------------------------ cầu tàu gỗ
def wooden_pier():
    kit.reset()
    objs, soft = [], []
    L, W = 14.0, 3.0           # thân cầu
    PX0, PX1, PW = 14.0, 20.0, 6.0  # sàn đầu cầu
    WATER = -0.9
    DEEP = -6.0
    wood = srgb("#A87249")
    wood_dark = srgb("#7A4F33")
    rope = srgb("#D7BE88")
    iron = srgb("#3B414B")

    # Ván lát: thân cầu ván ngang, sàn đầu cầu ván dọc.
    x = 0.0
    while x < L - 0.05:
        w = 0.3
        objs.append(box((x + w / 2, rng.uniform(-0.04, 0.04), -0.05 + rng.uniform(-0.012, 0.012)),
            (w - 0.035, W - rng.uniform(0.0, 0.12), 0.1), "Plank", jitter(wood, 0.1), yaw=rng.uniform(-0.012, 0.012)))
        x += w
    y = -PW / 2
    while y < PW / 2 - 0.05:
        w = 0.3
        objs.append(box(((PX0 + PX1) / 2 + rng.uniform(-0.04, 0.04), y + w / 2, -0.05 + rng.uniform(-0.012, 0.012)),
            (PX1 - PX0 - rng.uniform(0.0, 0.1), w - 0.035, 0.1), "Plank", jitter(wood, 0.1)))
        y += w
    # Dầm + ván diềm.
    for yy in (-1.2, 1.2):
        objs.append(box((L / 2, yy, -0.24), (L, 0.18, 0.26), "Joist", wood_dark))
    for yy in (-2.6, -0.9, 0.9, 2.6):
        objs.append(box(((PX0 + PX1) / 2, yy, -0.24), (PX1 - PX0, 0.18, 0.26), "Joist", wood_dark))
    for yy in (-W / 2 - 0.03, W / 2 + 0.03):
        objs.append(box((L / 2, yy, -0.17), (L, 0.06, 0.22), "Fascia", jitter(wood_dark, 0.05)))
    for yy in (-PW / 2 - 0.03, PW / 2 + 0.03):
        objs.append(box(((PX0 + PX1) / 2, yy, -0.17), (PX1 - PX0, 0.06, 0.22), "Fascia", jitter(wood_dark, 0.05)))
    objs.append(box((PX1 + 0.03, 0, -0.17), (0.06, PW, 0.22), "Fascia", wood_dark))

    # Cọc: thân cầu (vượt mặt sàn làm trụ dây), đầu cầu (cọc buộc tàu thấp quấn dây).
    rail_x = [0.35, 3.75, 7.15, 10.55, 13.95]
    for px in rail_x:
        for py in (-W / 2 - 0.05, W / 2 + 0.05):
            soft.append(cyl(DEEP, 0.95, 0.15, 0.15, "Pile", jitter(wood_dark, 0.08), seg=10, x=px, y=py))
            soft.append(blob((px, py, 0.97), (0.15, 0.15, 0.06), "PileCap", wood_dark, seg=(10, 4)))
        # giằng chéo dưới sàn
        objs.append(rod((px, -W / 2, -0.4), (px, W / 2, -2.3), 0.06, "Brace", wood_dark, seg=6))
        objs.append(rod((px, W / 2, -0.4), (px, -W / 2, -2.3), 0.06, "Brace", wood_dark, seg=6))
    bollards = [(PX0 + 0.3, -PW / 2 + 0.25), (PX1 - 0.3, -PW / 2 + 0.25), (PX1 - 0.3, PW / 2 - 0.25),
                (PX0 + 0.3, PW / 2 - 0.25), (PX1 - 0.3, 0.0)]
    for px, py in bollards:
        soft.append(cyl(DEEP, 0.55, 0.19, 0.19, "Pile", jitter(wood_dark, 0.08), seg=12, x=px, y=py))
        soft.append(blob((px, py, 0.57), (0.2, 0.2, 0.08), "PileCap", wood_dark, seg=(12, 4)))
        for k in range(3):
            soft.append(ring(0.2 + 0.09 * k, 0.21, 0.045, "RopeCoil", jitter(rope, 0.05), seg=14, minor_seg=5,
                x=px, y=py))
    for px in (PX0 + 3.0,):
        for py in (-PW / 2 + 0.25, PW / 2 - 0.25):
            soft.append(cyl(DEEP, 0.0, 0.17, 0.17, "Pile", jitter(wood_dark, 0.08), seg=10, x=px, y=py))

    # Dây thừng võng giữa các trụ thân cầu.
    for py in (-W / 2 - 0.05, W / 2 + 0.05):
        for a, b in zip(rail_x[:-1], rail_x[1:]):
            n = 10
            pts = []
            for k in range(n + 1):
                t = k / n
                pts.append(Vector((a + (b - a) * t, py, 0.82 - 0.22 * math.sin(math.pi * t))))
            for k in range(n):
                soft.append(rod(pts[k] - (pts[k + 1] - pts[k]) * 0.08, pts[k + 1] + (pts[k + 1] - pts[k]) * 0.08, 0.035, "Rope", rope, seg=6))
            for z in (0.82,):
                soft.append(ring(z, 0.17, 0.04, "RopeWrap", rope, seg=12, minor_seg=5, x=a, y=py))

    # Đèn lồng ở hai góc ngoài.
    for py in (-PW / 2 + 0.25, PW / 2 - 0.25):
        px = PX0 + 3.0
        objs.append(box((px, py, 1.05), (0.14, 0.14, 2.1), "LampPost", wood_dark))
        objs.append(box((px, py * 0.93, 2.05), (0.1, 0.5, 0.1), "LampArm", iron, yaw=0.0))
        ly = py * 0.93 - math.copysign(0.22, py)
        objs.append(box((px, ly, 1.72), (0.3, 0.3, 0.38), "LampFrame", iron))
        objs.append(box((px, ly, 1.72), (0.33, 0.22, 0.3), "LampGlow", srgb("#FFD27A")))
        objs.append(box((px, ly, 1.72), (0.22, 0.33, 0.3), "LampGlow", srgb("#FFD27A")))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.27, radius2=0.02, depth=0.2,
            matrix=Matrix.Translation((px, ly, 2.0)) @ Matrix.Rotation(math.pi / 4, 4, "Z"))
        objs.append(obj_from_bmesh(bm, "LampRoof", iron))

    # Thang xuống nước ở mép ngoài.
    for py in (-0.35, 0.35):
        objs.append(box((PX1 + 0.12, py, -0.95), (0.08, 0.08, 1.9), "LadderRail", wood_dark))
    for k in range(5):
        objs.append(box((PX1 + 0.12, 0, -0.2 - 0.35 * k), (0.06, 0.7, 0.06), "Rung", wood))

    # Hàng hoá trên sàn đầu cầu: thùng gỗ, thùng phuy, cuộn dây.
    for cx, cy, s, yaw in ((15.0, -2.3, 0.75, 0.1), (15.85, -2.35, 0.6, -0.2), (15.3, -2.3, 0.55, 0.5)):
        z = s / 2 if cx != 15.3 else 0.75 + s / 2
        objs.append(box((cx, cy, z), (s, s, s), "Crate", jitter(srgb("#B98653"), 0.06), yaw=yaw))
        for dz in (-s * 0.32, s * 0.32):
            objs.append(box((cx, cy, z + dz), (s + 0.03, s + 0.03, 0.08), "CrateBand", wood_dark, yaw=yaw))
    for bx, by in ((17.0, 2.3), (17.6, 2.45)):
        soft.append(cyl(0.0, 0.85, 0.3, 0.3, "Barrel", jitter(srgb("#9C6A42"), 0.06), seg=14, x=bx, y=by))
        soft.append(blob((bx, by, 0.42), (0.34, 0.34, 0.3), "BarrelBelly", jitter(srgb("#A06D45"), 0.05),
            seg=(14, 8)))
        for z in (0.15, 0.7):
            soft.append(ring(z, 0.315, 0.025, "Hoop", iron, seg=16, minor_seg=4, x=bx, y=by))
    for k in range(4):
        soft.append(ring(0.05 + 0.07 * k, 0.32 - 0.02 * k, 0.045, "Coil", jitter(rope, 0.04), seg=16, minor_seg=5,
            x=18.6, y=-1.4))

    for o in objs:
        big = o.name.startswith(("Plank", "Crate", "Joist", "Fascia"))
        kit.bevel_all([o], 0.025 if big else 0.012, segments=1 if o.name.startswith(("Plank", "Joist", "Fascia")) else 2)
    smooth(soft)

    silver = srgb("#9A9488")
    algae = srgb("#4E6236")

    def weather(co, nrm, c):
        k = 1.0 + 0.1 * noise.noise(co * 1.3) + 0.05 * noise.noise(co * 4.0 + Vector((2.0, 5.0, 1.0)))
        c = [min(1.0, x * k) for x in c]
        # gỗ bạc nắng trên mặt sàn (vết loang), ẩm sẫm + rêu tảo sát nước dưới chân cọc
        if nrm.z > 0.6 and co.z > -0.2:
            g = smooth01(0.05, 0.4, noise.noise(co * 0.8 + Vector((4.0, 1.0, 0.0))))
            c = mix(c, silver, g * 0.4)
        wet = smooth01(WATER + 0.5, WATER - 0.2, co.z)
        c = mix(c, [x * 0.55 for x in c], wet)
        band = 1.0 - smooth01(0.0, 0.3, abs(co.z - (WATER + 0.05)))
        return mix(c, algae, band * 0.6)

    kit.finish(objs + soft, out_dir + "/wooden_pier.glb", ao_strength=0.55, ground_z=WATER, weather=weather)


if __name__ == "__main__":
    lighthouse()
    wooden_pier()
